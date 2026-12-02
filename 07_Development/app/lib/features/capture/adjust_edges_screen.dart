import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/page_edit.dart';
import '../../ui/plix_app_theme.dart';
import '../../ui/plix_snack.dart';
import '../../ui/plix_state.dart';

/// What Edit page hands back. [path] is the page to use from now on: the edited copy, or the picture it was given
/// when nothing is changed ([PageEdit.isNone]).
class EditedPage {
  const EditedPage({required this.path, required this.edit});
  final String path;
  final PageEdit edit;
}

/// Runs the edit; tests swap it for one that only records.
typedef PageEditApply = Future<void> Function(String src, String dst, PageEdit edit);

enum _Tab { crop, filter, adjust }

/// Edit page (Mikky, 2026-12-01: "drag what they want it to capture", "edit themselves after snapping").
///
/// The page on the scanner's dark ground (S20 `.s1-cam`, grey-950, light chrome). Crop: four round corners and four
/// edge grips; what's left out is dimmed. A held corner shows a 2.5× loupe above the finger, and a tick when it lands
/// on the page edge or squares up with its neighbours. Rotate turns a quarter. Filter: Original, Greyscale, Text
/// (Text mode's look) and Bright, as live thumbnails. Adjust: Brightness, Contrast, Sharpness, Shadows and Warmth
/// sliders, previewed live from a ≤ 1200 px copy in a background isolate. Done crops, turns, filters and adjusts in one
/// pass at full size, off the UI isolate.
///
/// The scanner has already cropped, so it opens on the whole page. The selected-border Orchid marks only what's held
/// and the chosen filter; everything else is ink on the dark ground.
class EditPageScreen extends StatefulWidget {
  const EditPageScreen({
    super.key,
    required this.imagePath,
    required this.outputPath,
    this.initial = PageEdit.none,
    this.apply,
    @visibleForTesting this.image,
    @visibleForTesting this.thumb,
  });

  /// The page as it was captured (never an earlier edit, so every edit starts from the full picture).
  final String imagePath;

  /// Where Done writes the edited page (a JPEG).
  final String outputPath;
  final PageEdit initial;
  final PageEditApply? apply;

  /// Already-decoded pictures (tests and renders). Otherwise read from [imagePath].
  final ui.Image? image;
  final ui.Image? thumb;

  /// Opens Edit page over everything. Null when the student cancels.
  static Future<EditedPage?> open(
    BuildContext context, {
    required String imagePath,
    required String outputPath,
    PageEdit initial = PageEdit.none,
  }) =>
      Navigator.of(context, rootNavigator: true).push<EditedPage>(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => EditPageScreen(imagePath: imagePath, outputPath: outputPath, initial: initial),
      ));

  @override
  State<EditPageScreen> createState() => EditPageScreenState();
}

@visibleForTesting
class EditPageScreenState extends State<EditPageScreen> with SingleTickerProviderStateMixin {
  /// Room around the page so a corner on the page's edge still has its whole 48 dp target.
  static const double _gutter = PlixSpace.touchTarget / 2;
  static const double _hitRadius = PlixSpace.touchTarget / 2;
  static const double _snap = PlixSpace.s5; // 12 dp
  static const double _minGap = PlixSpace.s9; // corners never closer than 32 dp
  static const double _loupeRadius = (PlixSpace.s14 + PlixSpace.s9) / 2; // 112 dp across
  static const double _zoom = 2.5;

  static const _cornerNames = ['top-left corner', 'top-right corner', 'bottom-right corner', 'bottom-left corner'];
  static const _edgeNames = ['top edge', 'right edge', 'bottom edge', 'left edge'];

  ui.Image? _image;
  ui.Image? _thumb;
  bool _owns = false;
  bool _failed = false;

  late PageQuad _quad = widget.initial.quad;
  late int _turns = widget.initial.quad.turns;
  late PageFilter _filter = widget.initial.filter;
  List<double>? _levels; // Bright, from the thumbnail, inside the crop
  Uint8List? _thumbPx;
  PageQuad? _levelsFor;
  bool _scannedGrey = false;
  _Tab _tab = _Tab.crop;
  bool _busy = false;

  // Adjust: the sliders, and a live preview of filter + adjustments drawn from a ≤ 1200 px copy in a background
  // isolate (one job at a time; the latest values run next). Full size happens only on Done.
  late PageAdjust _adjust = widget.initial.adjust;
  Uint8List? _midPx;
  int _midW = 0, _midH = 0;
  ui.Image? _preview;
  bool _previewing = false, _previewDirty = false;
  static const _previewLong = 1200;

  // The drag: handle 0–3 corners (tl, tr, br, bl), 4–7 edges (top, right, bottom, left).
  int? _active;
  Offset _grab = Offset.zero;
  Offset _finger = Offset.zero;
  List<Offset> _startPts = const [];
  Set<String> _snaps = const {};
  Rect _rect = Rect.zero;
  Size _area = Size.zero;

  late final AnimationController _loupeIn = AnimationController(vsync: this, duration: PlixMotion.stateChange.duration);

  @visibleForTesting
  PageQuad get quad => _quad;
  @visibleForTesting
  int get turns => _turns;
  @visibleForTesting
  PageFilter get filter => _filter;
  @visibleForTesting
  int? get activeHandle => _active;
  @visibleForTesting
  PageAdjust get adjust => _adjust;

  final GlobalKey _canvasKey = GlobalKey();

  /// Where handle [h] (0–3 corners tl, tr, br, bl; 4–7 edges top, right, bottom, left) is on screen.
  @visibleForTesting
  Offset handleGlobal(int h) {
    final box = _canvasKey.currentContext!.findRenderObject()! as RenderBox;
    return box.localToGlobal(_handleAt(_screenPts, h));
  }

  /// The page's place on screen, in the canvas's own coordinates.
  @visibleForTesting
  Rect get pageRect => _rect;

  @override
  void initState() {
    super.initState();
    _levels = widget.initial.levels;
    if (widget.image != null) {
      _image = widget.image;
      _thumb = widget.thumb ?? widget.image;
      _study();
      _readMid(widget.image!, dispose: false);
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    _loupeIn.dispose();
    _preview?.dispose();
    if (_owns) {
      _image?.dispose();
      _thumb?.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final bytes = await File(widget.imagePath).readAsBytes();
      final big = await _decode(bytes, 2400);
      final small = await _decode(bytes, 240);
      final mid = await _decode(bytes, _previewLong);
      if (!mounted) {
        big.dispose();
        small.dispose();
        mid.dispose();
        return;
      }
      _readMid(mid, dispose: true);
      setState(() {
        _image = big;
        _thumb = small;
        _owns = true;
      });
      _study();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  static Future<ui.Image> _decode(Uint8List bytes, int maxLong) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (w, h) => w >= h ? ui.TargetImageSize(width: math.min(w, maxLong)) : ui.TargetImageSize(height: math.min(h, maxLong)),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  /// The preview's source pixels (the whole picture, ≤ 1200 px).
  Future<void> _readMid(ui.Image mid, {required bool dispose}) async {
    try {
      final data = await mid.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return;
      _midPx = data.buffer.asUint8List();
      _midW = mid.width;
      _midH = mid.height;
      if (mounted) _schedulePreview();
    } catch (_) {
    } finally {
      if (dispose) mid.dispose();
    }
  }

  /// Draws filter + adjustments again from the preview copy, off the UI isolate.
  void _schedulePreview() {
    if (_adjust.isNeutral || _midPx == null || !mounted) return;
    if (_previewing) {
      _previewDirty = true;
      return;
    }
    _previewing = true;
    final px = _midPx!, w = _midW, h = _midH, m = PageEditor.matrix(_filter, levels: _levels), a = _adjust;
    Isolate.run(() => PageEditor.previewRgba(px, w, h, m, a)).then((out) async {
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(out, w, h, ui.PixelFormat.rgba8888, done.complete);
      final image = await done.future;
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() {
        _preview?.dispose();
        _preview = image;
      });
    }).catchError((Object e) {
      debugPrint('Edit page preview: $e');
    }).whenComplete(() {
      _previewing = false;
      if (_previewDirty) {
        _previewDirty = false;
        _schedulePreview();
      }
    });
  }

  void _setAdjust(PageAdjust a) {
    if (a == _adjust) return;
    setState(() => _adjust = a);
    _schedulePreview();
  }

  /// Bright's levels and "came in black and white", from the small picture.
  Future<void> _study() async {
    final t = _thumb;
    if (t == null) return;
    try {
      final data = await t.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null || !mounted) return;
      final px = data.buffer.asUint8List();
      var spread = 0;
      var n = 0;
      for (var i = 0; i + 3 < px.length; i += 4 * 7) {
        spread += (px[i] - px[i + 1]).abs() + (px[i + 1] - px[i + 2]).abs();
        n++;
      }
      _thumbPx = px;
      if (widget.initial.levels != null) _levelsFor = _quad;
      setState(() {
        _refreshLevels();
        _scannedGrey = n > 0 && spread / n < 3;
      });
    } catch (_) {}
  }

  /// Bright's black and white points come from the part being kept, so the desk around a page doesn't skew them.
  /// Worked out again when the crop has changed since.
  void _refreshLevels() {
    final px = _thumbPx, t = _thumb;
    if (px == null || t == null || _levelsFor == _quad) return;
    _levels = PageEditor.brightLevels(px, 4, width: t.width, within: _quad);
    _levelsFor = _quad;
  }

  // ---------- geometry: source fractions ↔ the page on screen ----------

  Size get _imageSize => Size(_image!.width.toDouble(), _image!.height.toDouble());

  Rect _fit(Size area) {
    final s = _imageSize;
    final rw = _turns.isOdd ? s.height : s.width;
    final rh = _turns.isOdd ? s.width : s.height;
    final k = math.min((area.width - 2 * _gutter) / rw, (area.height - 2 * _gutter) / rh);
    return Rect.fromCenter(center: area.center(Offset.zero), width: rw * k, height: rh * k);
  }

  Offset _toScreen(Offset n) {
    final r = switch (_turns) {
      1 => Offset(1 - n.dy, n.dx),
      2 => Offset(1 - n.dx, 1 - n.dy),
      3 => Offset(n.dy, 1 - n.dx),
      _ => n,
    };
    return Offset(_rect.left + r.dx * _rect.width, _rect.top + r.dy * _rect.height);
  }

  Offset _toSource(Offset d) {
    final r = Offset((d.dx - _rect.left) / _rect.width, (d.dy - _rect.top) / _rect.height);
    final n = switch (_turns) {
      1 => Offset(r.dy, 1 - r.dx),
      2 => Offset(1 - r.dx, 1 - r.dy),
      3 => Offset(1 - r.dy, r.dx),
      _ => r,
    };
    return Offset(n.dx.clamp(0.0, 1.0), n.dy.clamp(0.0, 1.0));
  }

  List<Offset> get _screenPts => [for (final p in _quad.points) _toScreen(p)];

  Offset _handleAt(List<Offset> pts, int h) => h < 4 ? pts[h] : Offset.lerp(pts[h - 4], pts[(h - 3) % 4], 0.5)!;

  /// The nearest corner within reach of [p], else the nearest edge grip (corners are what people reach for).
  int? _hit(Offset p) {
    final pts = _screenPts;
    int? nearest(Iterable<int> hs) {
      int? best;
      var bestD = _hitRadius;
      for (final h in hs) {
        final d = (_handleAt(pts, h) - p).distance;
        if (d <= bestD) {
          best = h;
          bestD = d;
        }
      }
      return best;
    }

    return nearest([0, 1, 2, 3]) ?? nearest([4, 5, 6, 7]);
  }

  // ---------- moving ----------

  /// Moves handle [h] by [delta] from [start] (screen points), with snapping. Returns false when the move would fold
  /// the shape or squeeze it under 32 dp; nothing changes then.
  bool _move(int h, List<Offset> start, Offset delta, {bool snap = true}) {
    final pts = [...start];
    final snaps = <String>{};
    Offset clampIn(Offset p) => Offset(p.dx.clamp(_rect.left, _rect.right), p.dy.clamp(_rect.top, _rect.bottom));
    Offset edgeSnap(Offset p, String tag) {
      if (!snap) return p;
      var x = p.dx, y = p.dy;
      if ((x - _rect.left).abs() < _snap) {
        x = _rect.left;
        snaps.add('$tag:x-edge');
      } else if ((x - _rect.right).abs() < _snap) {
        x = _rect.right;
        snaps.add('$tag:x-edge');
      }
      if ((y - _rect.top).abs() < _snap) {
        y = _rect.top;
        snaps.add('$tag:y-edge');
      } else if ((y - _rect.bottom).abs() < _snap) {
        y = _rect.bottom;
        snaps.add('$tag:y-edge');
      }
      return Offset(x, y);
    }

    if (h < 4) {
      var p = edgeSnap(clampIn(start[h] + delta), 'c');
      // Square up with the neighbours: tl and br share x with the corner before them, y with the one after; tr and
      // bl the other way round.
      final prev = start[(h + 3) % 4], next = start[(h + 1) % 4];
      final xMate = h.isEven ? prev : next, yMate = h.isEven ? next : prev;
      if (snap && !snaps.contains('c:x-edge') && (p.dx - xMate.dx).abs() < _snap) {
        p = Offset(xMate.dx, p.dy);
        snaps.add('c:x-square');
      }
      if (snap && !snaps.contains('c:y-edge') && (p.dy - yMate.dy).abs() < _snap) {
        p = Offset(p.dx, yMate.dy);
        snaps.add('c:y-square');
      }
      pts[h] = p;
    } else {
      final a = h - 4, b = (h - 3) % 4;
      final along = start[b] - start[a];
      if (along.distance == 0) return false;
      final normal = Offset(-along.dy, along.dx) / along.distance;
      final step = normal * (delta.dx * normal.dx + delta.dy * normal.dy);
      pts[a] = edgeSnap(clampIn(start[a] + step), 'a');
      pts[b] = edgeSnap(clampIn(start[b] + step), 'b');
    }

    if (!PageQuad.isConvex(pts)) return false;
    for (var i = 0; i < 4; i++) {
      for (var j = i + 1; j < 4; j++) {
        if ((pts[i] - pts[j]).distance < _minGap) return false;
      }
    }
    if (snaps.difference(_snaps).isNotEmpty) plixHaptic(PlixHaptics.reorderSlot); // the tick: it landed on something
    _snaps = snaps;
    setState(() => _quad = PageQuad.fromPoints([for (final p in pts) _toSource(p)]));
    return true;
  }

  void _start(Offset p) {
    if (_tab != _Tab.crop || _busy || _image == null) return;
    final h = _hit(p);
    if (h == null) return;
    _grab = p;
    _finger = p;
    _startPts = _screenPts;
    _snaps = const {};
    setState(() => _active = h);
    if (h < 4) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _loupeIn.value = 1; // Remove animations: the loupe is just there
      } else {
        _loupeIn.forward(from: 0);
      }
    }
  }

  void _update(Offset p) {
    final h = _active;
    if (h == null) return;
    _finger = p;
    if (!_move(h, _startPts, p - _grab)) setState(() {}); // keep the loupe with the finger
  }

  void _end() {
    if (_active == null) return;
    _snaps = const {};
    _loupeIn.value = 0;
    setState(() => _active = null);
  }

  /// Screen readers: one nudge, 2 % of the page (no snapping, or a nudge off the edge would land back on it).
  void _nudge(int h, Offset dir) {
    _snaps = const {};
    _move(h, _screenPts, dir * (_rect.shortestSide * 0.02), snap: false);
  }

  void _rotate() {
    setState(() {
      _turns = (_turns + 1) % 4;
      _quad = _quad.rotatedCw();
    });
  }

  void _reset() => setState(() => _quad = PageQuad.fullTurned(_turns));

  PageEdit get _edit {
    _refreshLevels();
    return _editNow;
  }

  PageEdit get _editNow => PageEdit(quad: _quad, filter: _filter, levels: _filter == PageFilter.bright ? _levels : null, adjust: _adjust);

  Future<void> _done() async {
    if (_busy) return;
    final edit = _edit;
    final nav = Navigator.of(context);
    if (edit.isNone) {
      nav.pop(EditedPage(path: widget.imagePath, edit: edit));
      return;
    }
    setState(() => _busy = true);
    try {
      final run = widget.apply ?? (src, dst, e) => PageEditor.apply(src: src, dst: dst, edit: e);
      await run(widget.imagePath, widget.outputPath, edit);
      if (!mounted) return;
      nav.pop(EditedPage(path: widget.outputPath, edit: edit));
    } catch (e) {
      debugPrint('Edit page: $e');
      if (!mounted) return;
      setState(() => _busy = false);
      showPlixSnack(context, 'We couldn’t edit that page. Try again.');
    }
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    // Always the dark ground: the page reads best on it, as in the scanner.
    return Theme(
      data: plixAppTheme(Brightness.dark),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Builder(builder: _scaffold),
      ),
    );
  }

  Widget _scaffold(BuildContext context) {
    final px = PlixTheme.of(context);
    return Scaffold(
      backgroundColor: PlixPalette.grey950,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(context, px),
            Expanded(child: _canvas(context, px)),
            SizedBox(
              // 104 for Crop and Filter; Adjust's five 48 dp sliders and Reset all need 288
              height: _tab == _Tab.adjust ? PlixSpace.touchTarget * 6 : PlixSpace.s13 + PlixSpace.s9 + PlixSpace.s4,
              child: _tools(context, px),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, PlixSpace.s6),
              child: Row(
                children: [
                  Expanded(
                    child: PlixSegmented<_Tab>(
                      segments: const [
                        PlixSegment(value: _Tab.crop, label: 'Crop'),
                        PlixSegment(value: _Tab.filter, label: 'Filter'),
                        PlixSegment(value: _Tab.adjust, label: 'Adjust'),
                      ],
                      selected: _tab,
                      onChanged: _busy
                          ? null
                          : (t) {
                              setState(() {
                                _tab = t;
                                _refreshLevels();
                              });
                              _schedulePreview();
                            },
                    ),
                  ),
                  const SizedBox(width: PlixSpace.s5),
                  PlixQuietButton(
                    dark: true,
                    label: 'Done',
                    onTap: _image == null ? null : _done,
                    child: _busy
                        ? SizedBox.square(
                            dimension: PlixC.buttonIconSize,
                            child: CircularProgressIndicator(strokeWidth: PlixC.checkboxBorderWidth, color: Theme.of(context).colorScheme.onInverseSurface),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, PlixThemeData px) => SizedBox(
        height: PlixSpace.appBar,
        child: Row(
          children: [
            const SizedBox(width: PlixSpace.s2),
            IconButton(
              tooltip: 'Cancel',
              icon: Icon(PlixIcons.close, color: px.ink),
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Text('Edit page', textAlign: TextAlign.center, style: PlixType.titleMedium.copyWith(color: px.ink)),
            ),
            TextButton(
              onPressed: _busy || _image == null || _quad.isFullPage ? null : _reset,
              style: TextButton.styleFrom(
                foregroundColor: px.ink,
                disabledForegroundColor: px.ink.withValues(alpha: PlixOpacity.disabledContent),
                minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget),
                textStyle: PlixType.labelLarge,
              ),
              child: const Text('Reset'),
            ),
            const SizedBox(width: PlixSpace.s2),
          ],
        ),
      );

  Widget _canvas(BuildContext context, PlixThemeData px) {
    final image = _image;
    if (image == null) {
      return Center(
        child: _failed
            ? Text('We couldn’t open that page.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted))
            : SizedBox.square(dimension: PlixSpace.s8, child: CircularProgressIndicator(strokeWidth: PlixC.checkboxBorderWidth, color: px.ink)),
      );
    }
    return LayoutBuilder(builder: (context, c) {
      _area = c.biggest;
      _rect = _fit(_area);
      final pts = _screenPts;
      final crop = _tab == _Tab.crop;
      // With adjustments the preview already carries the filter; without, the filter is a colour matrix on the GPU.
      final preview = _adjust.isNeutral ? null : _preview;
      final active = _active;
      final corner = active != null && active < 4 ? pts[active] : null;
      return GestureDetector(
        key: _canvasKey,
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (d) => _start(d.localPosition),
        onPanUpdate: (d) => _update(d.localPosition),
        onPanEnd: (_) => _end(),
        onPanCancel: _end,
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _loupeIn,
                builder: (context, _) => CustomPaint(
                  painter: EditPagePainter(
                    image: preview ?? image,
                    rect: _rect,
                    turns: _turns,
                    quad: pts,
                    filter: PageEditor.matrix(preview == null ? _filter : PageFilter.original, levels: _levels),
                    handles: crop,
                    active: active,
                    stroke: px.ink,
                    selected: px.selectedBorder,
                    ground: PlixPalette.grey950,
                    loupeAt: corner,
                    loupeCenter: corner == null ? null : _loupeCenter(_finger),
                    loupeScale: Curves.easeOut.transform(_loupeIn.value),
                    loupeRadius: _loupeRadius,
                    zoom: _zoom,
                  ),
                ),
              ),
            ),
            if (crop) ..._handleSemantics(pts),
          ],
        ),
      );
    });
  }

  /// Above the finger, clear of it; under it when there's no room above.
  Offset _loupeCenter(Offset finger) {
    const lift = _loupeRadius + PlixSpace.s10; // the fingertip covers ~40 dp
    var y = finger.dy - lift;
    if (y - _loupeRadius < 0) y = finger.dy + lift;
    final x = finger.dx.clamp(_loupeRadius + PlixSpace.s2, math.max(_loupeRadius + PlixSpace.s2, _area.width - _loupeRadius - PlixSpace.s2)).toDouble();
    return Offset(x, y);
  }

  List<Widget> _handleSemantics(List<Offset> pts) {
    Widget node(int h, String name, Map<String, Offset> dirs) {
      final c = _handleAt(pts, h);
      return Positioned(
        left: c.dx - PlixSpace.touchTarget / 2,
        top: c.dy - PlixSpace.touchTarget / 2,
        width: PlixSpace.touchTarget,
        height: PlixSpace.touchTarget,
        child: Semantics(
          label: name[0].toUpperCase() + name.substring(1),
          hint: 'Drag to move',
          customSemanticsActions: {
            for (final e in dirs.entries) CustomSemanticsAction(label: 'Move $name ${e.key}'): () => _nudge(h, e.value),
          },
          child: const SizedBox.expand(),
        ),
      );
    }

    const all = {'left': Offset(-1, 0), 'right': Offset(1, 0), 'up': Offset(0, -1), 'down': Offset(0, 1)};
    const vertical = {'up': Offset(0, -1), 'down': Offset(0, 1)};
    const horizontal = {'left': Offset(-1, 0), 'right': Offset(1, 0)};
    return [
      for (var i = 0; i < 4; i++) node(i, _cornerNames[i], all),
      for (var i = 0; i < 4; i++) node(4 + i, _edgeNames[i], i.isEven ? vertical : horizontal),
    ];
  }

  Widget _tools(BuildContext context, PlixThemeData px) {
    final note = PlixType.bodySmall.copyWith(color: px.inkMuted);
    if (_tab == _Tab.crop) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Drag the corners to the page’s edges', style: note, textAlign: TextAlign.center),
          const SizedBox(height: PlixSpace.s4),
          PlixQuietButton(
            label: 'Rotate',
            icon: PhosphorIconsRegular.arrowClockwise,
            color: px.surfaceContainer,
            onTap: _busy || _image == null ? null : _rotate,
          ),
        ],
      );
    }
    if (_tab == _Tab.adjust) return _adjustPanel(px);
    final thumb = _thumb;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final f in PageFilter.values)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s2),
                child: _filterTile(px, f, thumb),
              ),
          ],
        ),
        if (_scannedGrey) ...[
          const SizedBox(height: PlixSpace.s2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
            child: Text('This page came from the scanner in black and white.', style: note, textAlign: TextAlign.center, maxLines: 2),
          ),
        ],
      ],
    );
  }

  Widget _adjustPanel(PlixThemeData px) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
        child: Column(
          children: [
            SizedBox(
              height: PlixSpace.touchTarget,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: _busy || _adjust.isNeutral ? null : () => _setAdjust(PageAdjust.neutral),
                  style: TextButton.styleFrom(
                    foregroundColor: px.ink,
                    disabledForegroundColor: px.ink.withValues(alpha: PlixOpacity.disabledContent),
                    minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget),
                    textStyle: PlixType.labelLarge,
                  ),
                  child: const Text('Reset all'),
                ),
              ),
            ),
            for (final a in PageAdjustment.values)
              _AdjustSlider(
                label: a.label,
                value: _adjust[a],
                enabled: !_busy && _image != null,
                onChanged: (v) => _setAdjust(_adjust.withValue(a, v)),
              ),
          ],
        ),
      );

  Widget _filterTile(PlixThemeData px, PageFilter f, ui.Image? thumb) {
    final on = _filter == f;
    const w = PlixSpace.s12; // 56
    const h = PlixSpace.s12; // square: it shows the look, not the page shape
    return Semantics(
      button: true,
      selected: on,
      inMutuallyExclusiveGroup: true,
      label: '${f.label} filter',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _busy
            ? null
            : () {
                setState(() => _filter = f);
                _schedulePreview();
              },
        child: SizedBox(
          width: w + PlixSpace.s4,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: w,
                height: h,
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                  border: Border.all(
                    color: on ? px.selectedBorder : px.line,
                    width: on ? PlixSpace.s1 : PlixC.inputBorderWidth,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  ),
                ),
                decoration: BoxDecoration(color: PlixPalette.grey0, borderRadius: BorderRadius.circular(PlixRadius.thumbnail)),
                clipBehavior: Clip.antiAlias,
                child: thumb == null
                    ? null
                    : RotatedBox(
                        quarterTurns: _turns,
                        child: ColorFiltered(
                          colorFilter: ColorFilter.matrix(PageEditor.matrix(f, levels: _levels)),
                          child: RawImage(image: thumb, fit: BoxFit.cover, filterQuality: FilterQuality.medium),
                        ),
                      ),
              ),
              const SizedBox(height: PlixSpace.s3),
              Text(
                f.label,
                maxLines: 1,
                overflow: TextOverflow.visible,
                softWrap: false,
                style: PlixType.labelMedium.copyWith(color: on ? px.ink : px.inkMuted, fontWeight: on ? PlixType.titleSmall.fontWeight : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Formats a slider value (−1…1) as the whole number shown: "+20", "−35", "0".
String _signed(double v) {
  final n = (v * 100).round();
  return n > 0 ? '+$n' : (n < 0 ? '−${-n}' : '0');
}

/// One Adjust slider (Mikky, 2026-12-01: "edit how they want it, like contrast"). Quiet: a hairline track, a centre
/// mark, the stretch from the centre in ink, an ink thumb that turns selected-border Orchid only while held. It rests
/// on 0 (a detent with a tick when the value lands on or crosses it), shows its number while dragged or when moved off
/// 0, and a double tap puts it back to 0. Screen readers get it as an adjustable slider in steps of 10.
class _AdjustSlider extends StatefulWidget {
  const _AdjustSlider({required this.label, required this.value, required this.onChanged, required this.enabled});

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final bool enabled;

  @override
  State<_AdjustSlider> createState() => _AdjustSliderState();
}

class _AdjustSliderState extends State<_AdjustSlider> {
  static const double _thumb = PlixSpace.s7 / 2; // 20 dp across
  static const double _detent = 0.05;
  bool _held = false;
  double _width = 1;

  void _set(double raw, {bool tick = true}) {
    var v = (raw.clamp(-1.0, 1.0) * 100).round() / 100;
    if (v.abs() < _detent) v = 0;
    final was = widget.value;
    if (v == was) return;
    final landed = v == 0 || (was != 0 && v.sign != was.sign);
    if (tick && landed) plixHaptic(PlixHaptics.reorderSlot);
    widget.onChanged(v);
  }

  double _at(double x) => ((x - _thumb) / math.max(1, _width - 2 * _thumb)) * 2 - 1;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final v = widget.value;
    final showValue = _held || v != 0;
    return Semantics(
      slider: true,
      label: widget.label,
      value: _signed(v),
      increasedValue: _signed((v + 0.1).clamp(-1.0, 1.0)),
      decreasedValue: _signed((v - 0.1).clamp(-1.0, 1.0)),
      onIncrease: widget.enabled ? () => _set(v + 0.1) : null,
      onDecrease: widget.enabled ? () => _set(v - 0.1) : null,
      excludeSemantics: true,
      child: SizedBox(
        height: PlixSpace.touchTarget,
        child: Row(
          children: [
            SizedBox(
              width: PlixSpace.s14 + PlixSpace.s4, // 88: "Brightness" at body-medium
              child: Text(widget.label, maxLines: 1, style: PlixType.bodyMedium.copyWith(color: _held ? px.ink : px.inkMuted)),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, c) {
                _width = c.maxWidth;
                return GestureDetector(
                  key: ValueKey('slider-${widget.label}'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: widget.enabled
                      ? (d) {
                          setState(() => _held = true);
                          _set(_at(d.localPosition.dx));
                        }
                      : null,
                  onHorizontalDragUpdate: widget.enabled ? (d) => _set(_at(d.localPosition.dx)) : null,
                  onHorizontalDragEnd: widget.enabled ? (_) => setState(() => _held = false) : null,
                  onHorizontalDragCancel: widget.enabled ? () => setState(() => _held = false) : null,
                  onDoubleTap: widget.enabled && v != 0 ? () => _set(0) : null,
                  child: CustomPaint(
                    size: Size(c.maxWidth, PlixSpace.touchTarget),
                    painter: _SliderPainter(
                      value: v,
                      thumb: _thumb,
                      track: px.line,
                      mark: px.inkMuted,
                      fill: px.ink,
                      thumbColor: _held ? px.selectedBorder : px.ink,
                      ground: PlixPalette.grey950,
                    ),
                  ),
                );
              }),
            ),
            SizedBox(
              width: PlixSpace.s10, // 40
              child: Text(
                showValue ? _signed(v) : '',
                textAlign: TextAlign.end,
                style: PlixType.labelMedium.copyWith(color: _held ? px.ink : px.inkMuted, fontFeatures: PlixType.tabular),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderPainter extends CustomPainter {
  const _SliderPainter({required this.value, required this.thumb, required this.track, required this.mark, required this.fill, required this.thumbColor, required this.ground});

  final double value;
  final double thumb;
  final Color track, mark, fill, thumbColor, ground;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final left = thumb, right = size.width - thumb;
    final mid = (left + right) / 2;
    final x = mid + value * (right - left) / 2;
    final line = Paint()
      ..strokeWidth = PlixSpace.s1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(left, y), Offset(right, y), line..color = track);
    canvas.drawLine(Offset(mid, y - PlixSpace.s3), Offset(mid, y + PlixSpace.s3), line..color = mark);
    if (value != 0) canvas.drawLine(Offset(mid, y), Offset(x, y), line..color = fill);
    canvas.drawCircle(Offset(x, y), thumb + PlixSpace.s1 / 2, Paint()..color = ground);
    canvas.drawCircle(Offset(x, y), thumb, Paint()..color = thumbColor);
  }

  @override
  bool shouldRepaint(_SliderPainter old) =>
      old.value != value || old.thumbColor != thumbColor || old.track != track || old.fill != fill;
}

/// The page, the dimmed outside, the kept shape, its grips and the loupe. Public for the render tests.
class EditPagePainter extends CustomPainter {
  EditPagePainter({
    required this.image,
    required this.rect,
    required this.turns,
    required this.quad,
    required this.filter,
    required this.handles,
    required this.active,
    required this.stroke,
    required this.selected,
    required this.ground,
    required this.loupeAt,
    required this.loupeCenter,
    required this.loupeScale,
    required this.loupeRadius,
    required this.zoom,
  });

  final ui.Image image;
  final Rect rect;
  final int turns;
  final List<Offset> quad;
  final List<double> filter;
  final bool handles;
  final int? active;
  final Color stroke;
  final Color selected;
  final Color ground;
  final Offset? loupeAt;
  final Offset? loupeCenter;
  final double loupeScale;
  final double loupeRadius;
  final double zoom;

  static const double _corner = PlixSpace.s7 / 2; // 20 dp across
  static const double _line = PlixSpace.s1; // 2 dp
  /// The outside of the crop: the scanner hint's ground mix (s1.css `.s1-cam__hint`, grey-950 at 72 %).
  static const double _dim = 0.72;

  void _scene(Canvas canvas, {double scale = 1}) {
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(turns * math.pi / 2);
    final w = turns.isOdd ? rect.height : rect.width;
    final h = turns.isOdd ? rect.width : rect.height;
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.matrix(filter);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromCenter(center: Offset.zero, width: w, height: h),
      paint,
    );
    canvas.restore();

    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect)
      ..addPolygon(quad, true);
    canvas.drawPath(outside, Paint()..color = ground.withValues(alpha: _dim));
    canvas.drawPath(
      Path()..addPolygon(quad, true),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _line / scale
        ..strokeJoin = StrokeJoin.round
        ..color = active != null ? selected : stroke,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    _scene(canvas);
    if (handles) {
      for (var i = 0; i < 4; i++) {
        final a = quad[i], b = quad[(i + 1) % 4];
        final on = active == 4 + i;
        canvas.save();
        canvas.translate((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
        canvas.rotate(math.atan2(b.dy - a.dy, b.dx - a.dx));
        final grip = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: PlixSpace.s8, height: PlixSpace.s3),
          const Radius.circular(PlixSpace.s3 / 2),
        );
        canvas.drawRRect(grip.inflate(PlixSpace.s1 / 2), Paint()..color = ground);
        canvas.drawRRect(grip, Paint()..color = on ? selected : stroke);
        canvas.restore();
      }
      for (var i = 0; i < 4; i++) {
        final on = active == i;
        canvas.drawCircle(quad[i], _corner + PlixSpace.s1 / 2, Paint()..color = ground);
        canvas.drawCircle(quad[i], _corner, Paint()..color = on ? selected : stroke);
      }
    }

    final at = loupeAt, c = loupeCenter;
    if (at != null && c != null && loupeScale > 0) {
      final r = loupeRadius * loupeScale;
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
      canvas.drawRect(Rect.fromCircle(center: c, radius: r), Paint()..color = ground);
      canvas.translate(c.dx, c.dy);
      canvas.scale(zoom * loupeScale);
      canvas.translate(-at.dx, -at.dy);
      _scene(canvas, scale: zoom);
      canvas.restore();
      // The exact corner: a small ring at the loupe's centre.
      canvas.drawCircle(c, PlixSpace.s3, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _line
        ..color = selected);
      canvas.drawCircle(c, r, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _line
        ..color = stroke);
    }
  }

  @override
  bool shouldRepaint(EditPagePainter old) => true;
}

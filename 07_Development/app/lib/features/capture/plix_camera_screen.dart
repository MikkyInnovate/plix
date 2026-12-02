import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../annotate/annotate.dart' show annotateLog;
import '../../core/services/document_files.dart';
import '../../core/services/pdf_engine.dart' show DocLimits;
import '../../core/services/scanner_service.dart';
import '../../ui/plix_snack.dart';
import 'widgets/camera_controls.dart';

/// Pages the Plix camera hands on: JPEGs in their own `plix_inbox/<id>/` folder, in the order they were taken.
typedef CameraPagesDone = void Function(String inboxDir, List<String> jpegPaths);

/// S20 · the Plix camera (Mikky, 2026-12-01: "I don't know the zoom while snapping, and when it snaps it looks like
/// a different angle … not exactly what I snapped").
///
/// Then (same day): "the UI you added in the camera, I don't like it — let's have what we have (the old scanner), just
/// add the functionality there so they can zoom and all." So it wears the iOS document camera's (VisionKit's) layout
/// and quiet chrome ([CameraLayout]), with what VisionKit can't do: zoom, tap to focus, and a still that matches the
/// screen.
///
/// What you see is what you keep. The live view fills the space between the bars (cover: the frame's edges are
/// trimmed on screen), and each still is trimmed the same way: first to the preview's shape ([CameraFraming], when a
/// phone hands back a different one), then to the view's shape, both centred, as the screen trims the preview.
/// Nothing is auto-cropped or straightened; that happens, if the student wants it, in Edit page after S21.
///
/// Zoom: pinch anywhere on the view (a thin dial shows the value), or tap the "1×" disc to step 0.5 → 1 → 2. 0.5 is
/// the ultra-wide lens where the phone has one (its zoom × 0.5 is what's shown); pinching past a lens's range
/// switches lens when the fingers lift.
///
/// "Manual" (top right) is this camera. Tapping it switches to "Auto": the system scanner, for students who like
/// auto-crop.
class PlixCameraScreen extends StatefulWidget {
  const PlixCameraScreen({
    super.key,
    required this.onDone,
    required this.onClose,
    required this.onFailure,
    required this.onAutoEdges,
    this.pageLimit = DocLimits.maxPages,
  });

  final CameraPagesDone onDone;

  /// Leave with nothing saved (anything taken has already been deleted).
  final VoidCallback onClose;

  /// The camera can't run: [ScanOutcome.cameraDenied] or [ScanOutcome.unavailable].
  final ValueChanged<ScanOutcome> onFailure;

  /// Runs the system scanner (VisionKit / ML Kit) for up to `limit` pages.
  final Future<ScanResult> Function(int limit) onAutoEdges;
  final int pageLimit;

  @override
  State<PlixCameraScreen> createState() => _PlixCameraScreenState();
}

class _Page {
  _Page(this.path, {this.done = false}) : shot = path;

  /// The camera's still as it came. Left in the inbox until the pages are saved or discarded (the inbox goes then),
  /// so a thumbnail that's still loading it never finds it gone.
  final String shot;

  /// The page's file. Starts as the camera's still (shown at once); becomes the trimmed page once [ready] completes.
  String path;

  /// Completes once the still has been matched to what the screen showed.
  Future<void> ready = Future.value();

  /// True once [path] is final (the hand-off and Delete wait for it; the thumbnail doesn't).
  bool done;
}

class _PlixCameraScreenState extends State<PlixCameraScreen> with WidgetsBindingObserver {
  static const _ultraFactor = 0.5; // the ultra-wide lens at its own 1.0 is "0.5×"
  static const _maxShown = 10.0; // past this, digital zoom only softens text

  CameraController? _ctrl;
  List<CameraDescription> _lenses = const [];
  CameraDescription? _wide;
  CameraDescription? _ultra;
  bool _onUltra = false;

  double _minLevel = 1, _maxLevel = 1, _level = 1;
  FlashMode _flash = FlashMode.off;

  bool _starting = false;
  bool _switching = false;
  bool _shooting = false;
  bool _autoOpen = false;
  bool _leaving = false;

  // Zoom calls go to the camera one at a time; the latest wins.
  bool _zoomBusy = false;
  double? _zoomNext;

  double _pinchBase = 1;
  double? _pinchWanted;

  bool _pinching = false;
  Timer? _dialOff;

  /// The live view's size on screen, the shape every still is trimmed to.
  Size? _viewSize;

  Offset? _focusAt;
  int _focusKey = 0;
  int _blink = 0;

  Directory? _inbox;
  int _seq = 0;
  final List<_Page> _pages = [];
  Future<void> _framing = Future.value();

  double get _factor => _onUltra ? _ultraFactor : 1;
  double get _shown => _level * _factor;

  // ---------------------------------------------------------------- lifecycle

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dialOff?.cancel();
    final c = _ctrl;
    _ctrl = null;
    c?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_autoOpen || _leaving) return;
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        // The iOS permission alert makes the app inactive mid-start: let that start finish.
        if (!_starting) _release();
      case AppLifecycleState.resumed:
        if (_ctrl == null) _start();
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _release() async {
    final c = _ctrl;
    if (c == null) return;
    if (mounted) setState(() => _ctrl = null);
    await c.dispose();
  }

  Future<void> _start() async {
    if (_starting || !mounted) return;
    _starting = true;
    try {
      if (_lenses.isEmpty) {
        final all = await availableCameras();
        final back = all.where((c) => c.lensDirection == CameraLensDirection.back).toList();
        _lenses = back.isNotEmpty ? back : all;
        if (_lenses.isEmpty) {
          widget.onFailure(ScanOutcome.unavailable);
          return;
        }
        _wide = _lenses.firstWhere((c) => c.lensType == CameraLensType.wide, orElse: () => _lenses.first);
        final ultra = _lenses.where((c) => c.lensType == CameraLensType.ultraWide);
        _ultra = ultra.isEmpty ? null : ultra.first;
      }
      final lens = _onUltra && _ultra != null ? _ultra! : _wide!;
      // max: the sensor's largest format, 4:3 on iPhone. Photos of text need the pixels.
      final c = CameraController(lens, ResolutionPreset.max, enableAudio: false);
      await c.initialize();
      if (!mounted || _autoOpen || _leaving) {
        await c.dispose();
        return;
      }
      await _configure(c);
      if (!mounted || _autoOpen || _leaving) {
        await c.dispose(); // closed (or backgrounded into Auto edges) while the lens was being set up
        return;
      }
      setState(() => _ctrl = c);
    } on CameraException catch (e) {
      debugPrint('Plix camera: ${e.code} ${e.description}');
      if (!mounted) return;
      const denied = {'CameraAccessDenied', 'CameraAccessDeniedWithoutPrompt', 'CameraAccessRestricted'};
      widget.onFailure(denied.contains(e.code) ? ScanOutcome.cameraDenied : ScanOutcome.unavailable);
    } on PlatformException catch (e) {
      debugPrint('Plix camera: ${e.code} ${e.message}');
      if (mounted) widget.onFailure(ScanOutcome.unavailable);
    } on MissingPluginException {
      if (mounted) widget.onFailure(ScanOutcome.unavailable);
    } finally {
      _starting = false;
    }
  }

  /// Portrait capture (the app is portrait-only, so the still matches the preview), flash, zoom range.
  Future<void> _configure(CameraController c) async {
    await c.lockCaptureOrientation(DeviceOrientation.portraitUp);
    try {
      await c.setFlashMode(_flash);
    } on CameraException {
      _flash = FlashMode.off; // this lens has no light
    }
    _minLevel = await c.getMinZoomLevel();
    _maxLevel = await c.getMaxZoomLevel();
    _level = _level.clamp(_minLevel, _levelCap);
    await c.setZoomLevel(_level);
  }

  double get _levelCap {
    // On the ultra-wide, stop at 0.9×: from 1× the wide lens takes over (sharper, and it focuses close).
    final cap = _onUltra && _wide != null ? 0.9 / _ultraFactor : _maxShown / _factor;
    return cap < _maxLevel ? cap : _maxLevel;
  }

  // ---------------------------------------------------------------- zoom

  List<double> get _stops {
    final hasHalf = _ultra != null || (!_onUltra && _minLevel <= 0.6);
    final wideMax = _onUltra ? double.infinity : _maxLevel; // the wide lens always reaches 2× on phones with an ultra-wide
    return [if (hasHalf) 0.5, 1, if (wideMax >= 2) 2];
  }

  Future<void> _zoomTo(double shown, {bool haptic = true}) async {
    if (_ctrl == null || _switching) return;
    if (haptic) plixHaptic(PlixHaptic.tick);
    final wantUltra = _ultra != null && shown < 1 - 0.05;
    if (_ultra != null && wantUltra != _onUltra) {
      await _switchLens(ultra: wantUltra, shown: shown);
      return;
    }
    _setLevel(shown / _factor);
  }

  void _setLevel(double level) {
    final l = level.clamp(_minLevel, _levelCap).toDouble();
    if (l == _level) return;
    setState(() => _level = l);
    _zoomNext = l;
    if (!_zoomBusy) _pumpZoom();
  }

  Future<void> _pumpZoom() async {
    _zoomBusy = true;
    while (_zoomNext != null) {
      final z = _zoomNext!;
      _zoomNext = null;
      try {
        await _ctrl?.setZoomLevel(z);
      } on CameraException catch (e) {
        debugPrint('Plix camera zoom: ${e.code}');
      }
    }
    _zoomBusy = false;
  }

  Future<void> _switchLens({required bool ultra, required double shown}) async {
    final c = _ctrl;
    final lens = ultra ? _ultra : _wide;
    if (c == null || lens == null) return;
    setState(() => _switching = true);
    try {
      await c.setDescription(lens);
      _onUltra = ultra;
      _level = shown / _factor;
      await _configure(c);
    } on CameraException catch (e) {
      debugPrint('Plix camera lens: ${e.code}');
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  void _onScaleStart(ScaleStartDetails d) {
    _pinchBase = _shown;
    _pinchWanted = null;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount < 2 || _switching) return;
    if (!_pinching) {
      _dialOff?.cancel();
      setState(() => _pinching = true);
    }
    final wanted = (_pinchBase * d.scale).clamp(_ultraFactor, _maxShown).toDouble();
    _pinchWanted = wanted;
    _setLevel(wanted / _factor);
  }

  void _onScaleEnd(ScaleEndDetails d) {
    final wanted = _pinchWanted;
    _pinchWanted = null;
    if (_pinching) {
      // Keep the dial up a moment so the value can be read, then back to the disc.
      _dialOff?.cancel();
      _dialOff = Timer(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _pinching = false);
      });
    }
    if (wanted == null || _ultra == null) return;
    // Pinched past this lens: hand over to the other one when the fingers lift.
    if (!_onUltra && wanted < 1 - 0.05) _zoomTo(wanted < 0.75 ? 0.5 : wanted, haptic: false);
    if (_onUltra && wanted >= 1) _zoomTo(wanted, haptic: false);
  }

  // ---------------------------------------------------------------- focus, light

  /// The preview's upright (portrait) shape, width ÷ height; 3:4 until the camera reports one.
  static double _previewAspect(CameraController c) {
    final ps = c.value.previewSize;
    if (ps == null || ps.isEmpty) return 3 / 4;
    return ps.width < ps.height ? ps.width / ps.height : ps.height / ps.width;
  }

  Future<void> _focus(Offset local, Size size) async {
    final c = _ctrl;
    if (c == null || !c.value.isInitialized) return;
    // The view cover-fills the preview, so map the tap back through the same scale and centring.
    final a = _previewAspect(c);
    final wide = size.width / size.height > a;
    final dw = wide ? size.width : size.height * a;
    final dh = wide ? size.width / a : size.height;
    final p = Offset(
      ((local.dx - (size.width - dw) / 2) / dw).clamp(0.0, 1.0),
      ((local.dy - (size.height - dh) / 2) / dh).clamp(0.0, 1.0),
    );
    setState(() {
      _focusAt = local;
      _focusKey++;
    });
    try {
      if (c.value.focusPointSupported) {
        await c.setFocusMode(FocusMode.auto);
        await c.setFocusPoint(p);
      }
      if (c.value.exposurePointSupported) {
        await c.setExposureMode(ExposureMode.auto);
        await c.setExposurePoint(p);
      }
    } on CameraException catch (e) {
      debugPrint('Plix camera focus: ${e.code}'); // fixed-focus lenses (older ultra-wides)
    }
  }

  static const _flashOrder = [FlashMode.off, FlashMode.auto, FlashMode.torch];

  Future<void> _cycleFlash() async {
    final c = _ctrl;
    if (c == null) return;
    final next = _flashOrder[(_flashOrder.indexOf(_flash) + 1) % _flashOrder.length];
    try {
      await c.setFlashMode(next);
      if (!mounted) return;
      setState(() => _flash = next);
      plixHaptic(PlixHaptic.tick);
    } on CameraException {
      if (mounted) showPlixSnack(context, 'This lens has no light. Try 1×.');
    }
  }

  // ---------------------------------------------------------------- pages

  Future<Directory> _ensureInbox() async => _inbox ??= await DocumentFiles.newInbox();

  String _nextName(Directory inbox) => '${inbox.path}/raw_${(++_seq).toString().padLeft(3, '0')}.jpg';

  Future<void> _shoot() async {
    final c = _ctrl;
    // _leaving: Done / close are handing the pages on or deleting them; a shot now would be lost or orphaned
    if (c == null || !c.value.isInitialized || c.value.isTakingPicture || _shooting || _switching || _leaving) return;
    if (_pages.length >= widget.pageLimit) {
      showPlixSnack(context, 'That’s ${widget.pageLimit} pages, the most one document holds.');
      return;
    }
    _shooting = true;
    final tap = Stopwatch()..start();
    plixHaptic(PlixHaptics.pageAdded);
    setState(() => _blink++);
    try {
      final shot = await c.takePicture();
      final inbox = await _ensureInbox();
      final dst = _nextName(inbox);
      await DocumentFiles.move(shot.path, dst);
      // Trim it as the screen trims the preview: to the preview's shape, then to the view's (both centred).
      final previewAspect = c.value.previewSize == null ? 0.0 : _previewAspect(c);
      final view = _viewSize;
      final viewAspect = view == null || view.isEmpty ? 0.0 : view.width / view.height;
      // The thumbnail shows the camera's still straight away; the trimmed page is written beside it (a new name, so
      // no cached picture of the untrimmed still is ever reused for it) and swapped in when it's ready.
      final page = _Page(dst);
      final framed = dst.replaceFirstMapped(RegExp(r'raw_(\d+)\.jpg$'), (m) => 'page_${m[1]}.jpg');
      // One still trimmed at a time: each holds a full-size picture in memory, and fast snapping would run several
      // at once (a memory spike iOS can kill the app for). The shutter never waits for this.
      page.ready = _framing = _framing.then((_) async {
        final t = Stopwatch()..start();
        final out = await CameraFraming.frame(dst, framed, previewAspect: previewAspect, viewAspect: viewAspect);
        if (out != dst) page.path = out;
        annotateLog('perf snap framing ${out == dst ? 'kept as shot' : 'trimmed'} ${t.elapsedMilliseconds} ms');
      }).catchError((Object e) {
        debugPrint('Plix camera framing: $e'); // keep the photo as far as it got
      }).whenComplete(() {
        page.done = true;
        if (mounted) setState(() {});
      });
      if (!mounted) return;
      setState(() => _pages.add(page));
      annotateLog('perf snap→thumbnail ${tap.elapsedMilliseconds} ms');
    } on CameraException catch (e) {
      debugPrint('Plix camera shot: ${e.code} ${e.description}');
      if (mounted) showPlixSnack(context, 'That page didn’t take. Try again.');
    } on FileSystemException catch (e) {
      debugPrint('Plix camera shot: $e'); // the still couldn't be moved into the inbox (a full phone, most likely)
      if (mounted) showPlixSnack(context, 'That page didn’t take. Try again.');
    } finally {
      _shooting = false;
    }
  }

  Future<void> _deletePage(_Page p) async {
    setState(() => _pages.remove(p));
    plixHaptic(PlixHaptic.tick);
    await p.ready;
    await DocumentFiles.deleteQuietly(p.path);
    if (p.shot != p.path) await DocumentFiles.deleteQuietly(p.shot);
  }

  Future<void> _done() async {
    if (_pages.isEmpty || _leaving) return;
    _leaving = true;
    await Future.wait([for (final p in _pages) p.ready]);
    await _release();
    widget.onDone(_inbox!.path, [for (final p in _pages) p.path]);
  }

  Future<void> _close() async {
    if (_leaving) return;
    if (_pages.isNotEmpty) {
      final n = _pages.length;
      final ok = await showPlixConfirmDialog(
        context,
        title: n == 1 ? 'Discard this page?' : 'Discard $n pages?',
        body: 'They haven’t been saved yet.',
        confirmLabel: 'Discard',
        cancelLabel: 'Keep scanning',
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    _leaving = true;
    await Future.wait([for (final p in _pages) p.ready]);
    await DocumentFiles.deleteQuietly(_inbox?.path);
    await _release();
    widget.onClose();
  }

  Future<void> _autoEdges() async {
    if (_autoOpen) return;
    setState(() => _autoOpen = true);
    await _release(); // one camera session at a time
    final r = await widget.onAutoEdges(widget.pageLimit - _pages.length);
    if (!mounted) return;
    switch (r.outcome) {
      case ScanOutcome.scanned:
        if (_pages.isEmpty) {
          _leaving = true;
          widget.onDone(r.inboxDir!, r.jpegPaths);
          return;
        }
        try {
          final inbox = await _ensureInbox();
          for (final src in r.jpegPaths) {
            final dst = _nextName(inbox);
            await DocumentFiles.move(src, dst);
            _pages.add(_Page(dst, done: true));
          }
        } on FileSystemException catch (e) {
          debugPrint('Plix camera auto edges: $e'); // keep what moved; the camera must still come back
          if (mounted) showPlixSnack(context, 'Some pages didn’t come through. Try again.');
        }
        await DocumentFiles.deleteQuietly(r.inboxDir);
      case ScanOutcome.cameraDenied:
        widget.onFailure(ScanOutcome.cameraDenied);
        return;
      case ScanOutcome.unavailable:
        showPlixSnack(context, 'Auto edges isn’t available on this phone.');
      case ScanOutcome.cancelled:
        break;
    }
    if (!mounted) return;
    setState(() => _autoOpen = false);
    _start();
  }

  void _showTray() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: PlixPalette.grey900,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => _PageTray(
          pages: [for (final p in _pages) p.path],
          onDelete: (i) async {
            if (i >= _pages.length) return;
            // the tray redraws at once, so a second tap can't land on the next page by its old index
            final gone = _deletePage(_pages[i]);
            if (ctx.mounted) setSheet(() {});
            await gone;
            if (_pages.isEmpty && ctx.mounted) Navigator.of(ctx).pop();
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- build

  /// Where a tap on the zoom disc goes: the stop after the one in use, round to the first.
  double? get _nextStop {
    final stops = _stops;
    if (stops.length < 2) return null;
    var active = 0;
    for (var i = 0; i < stops.length; i++) {
      if (_shown >= stops[i] - 0.05) active = i;
    }
    return stops[(active + 1) % stops.length];
  }

  /// The top of the pinch dial, in shown zoom.
  double get _dialMax => _onUltra ? _maxShown : math.min(_maxShown, _maxLevel);

  /// The live view, cover-filled: the camera frame scaled to fill the view and centred, edges trimmed.
  Widget _liveView(CameraController c) {
    final a = _previewAspect(c);
    const h = 1000.0; // any size; FittedBox scales it
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: h * a, height: h, child: CameraPreview(c)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _ctrl;
    final ready = c != null && c.value.isInitialized && !_switching;
    final n = _pages.length;
    final lastPage = _pages.isEmpty ? null : _pages.last.path;
    final next = _nextStop;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _close();
        },
        child: Scaffold(
          backgroundColor: kCamGround,
          body: CameraLayout(
            view: c != null && c.value.isInitialized
                ? _liveView(c)
                : const Center(
                    child: SizedBox.square(
                      dimension: PlixSpace.s8,
                      child: CircularProgressIndicator(color: kCamInk, strokeWidth: 2),
                    ),
                  ),
            onCancel: _close,
            flashIcon: switch (_flash) {
              FlashMode.auto => PhosphorIconsRegular.lightningA,
              FlashMode.torch => PhosphorIconsFill.lightning,
              _ => PhosphorIconsRegular.lightningSlash,
            },
            flashLabel: switch (_flash) {
              FlashMode.auto => 'Flash: auto',
              FlashMode.torch => 'Light: on',
              _ => 'Flash: off',
            },
            onFlash: ready ? _cycleFlash : null,
            auto: _autoOpen,
            onMode: _autoOpen || _leaving ? null : _autoEdges,
            count: n,
            lastPage: lastPage == null ? null : ResizeImage(FileImage(File(lastPage)), width: 144),
            onTray: _showTray,
            onShutter: ready && !_autoOpen ? _shoot : null,
            onSave: n > 0 && !_leaving ? _done : null,
            zoom: _shown,
            nextStop: next,
            onZoomTap: ready && next != null ? () => _zoomTo(next) : null,
            pinching: _pinching,
            dialMin: _stops.first,
            dialMax: _dialMax,
            dialStops: _stops,
            focusAt: _focusAt,
            focusKey: _focusKey,
            blink: _blink,
            onViewSize: (s) => _viewSize = s,
            onViewTap: ready ? _focus : null,
            onScaleStart: ready ? _onScaleStart : null,
            onScaleUpdate: ready ? _onScaleUpdate : null,
            onScaleEnd: ready ? _onScaleEnd : null,
          ),
        ),
      ),
    );
  }
}

/// The tray: every page taken so far, numbered, each with Delete.
class _PageTray extends StatelessWidget {
  const _PageTray({required this.pages, required this.onDelete});

  /// Paths in order (the camera's still until the trimmed page is ready).
  final List<String> pages;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    final n = pages.length;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(PlixSpace.insetSheet, 0, PlixSpace.insetSheet, PlixSpace.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(n == 1 ? '1 page' : '$n pages', style: PlixType.titleLarge.copyWith(color: kCamInk)),
            ),
            const SizedBox(height: PlixSpace.s2),
            Text('They go to the next step in this order.', style: PlixType.bodyMedium.copyWith(color: kCamInkMuted)),
            const SizedBox(height: PlixSpace.s6),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.55),
              child: GridView.builder(
                shrinkWrap: true,
                itemCount: n,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: PlixSpace.s5,
                  crossAxisSpacing: PlixSpace.s5,
                  childAspectRatio: 3 / 4,
                ),
                itemBuilder: (context, i) => Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                      child: ColoredBox(
                        color: PlixPalette.grey800,
                        child: Image.file(File(pages[i]), fit: BoxFit.cover, cacheWidth: 300, gaplessPlayback: true),
                      ),
                    ),
                    Positioned(
                      left: PlixSpace.s3,
                      bottom: PlixSpace.s3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s3, vertical: PlixSpace.s1),
                        decoration: BoxDecoration(
                          color: kCamGround.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(PlixRadius.small),
                        ),
                        child: Text(
                          '${i + 1}',
                          style: PlixType.labelMedium.copyWith(color: kCamInk, fontFeatures: PlixType.tabular),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Material(
                        type: MaterialType.transparency,
                        child: IconButton(
                          tooltip: 'Delete page ${i + 1}',
                          onPressed: () => onDelete(i),
                          constraints: const BoxConstraints.tightFor(
                            width: PlixSpace.touchTarget,
                            height: PlixSpace.touchTarget,
                          ),
                          icon: Container(
                            width: PlixSpace.s9 - PlixSpace.s2,
                            height: PlixSpace.s9 - PlixSpace.s2,
                            decoration: BoxDecoration(color: kCamGround.withValues(alpha: 0.72), shape: BoxShape.circle),
                            child: const Icon(PhosphorIconsRegular.trash, size: PlixIcon.sm, color: kCamInk),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

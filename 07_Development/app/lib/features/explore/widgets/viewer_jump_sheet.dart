import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../annotate/annotate.dart';
import '../../../router/sheet_page.dart' show plixSheetMotion, plixSheetScrim;
import '../../../ui/plix_sheet_frame.dart' show PlixSheetButton;
import '../../../ui/plix_snack.dart';

/// One small picture of page [pageNumber] (from 1). Kept for callers that only have a thumbnail (a stub in tests).
typedef ViewerJumpThumb = Widget Function(BuildContext context, int pageNumber);

/// Page [pageNumber] (from 1) drawn no sharper than [maxDpi]: small in a grid, larger in a preview.
typedef ViewerJumpPage = Widget Function(BuildContext context, int pageNumber, double maxDpi);

/// The three "go to page" sheets on trial (Mikky, 2026-12-01: "Another style, this is too basic, give me three, I will
/// pick"). A is the default; test builds (`annotateOn`) cycle A → B → C with a long-press on the sheet's header, and
/// the choice is kept across launches. Release builds always show A.
enum JumpLook {
  /// A big live preview over a full-width scrub track; the number rides the thumb; letting go opens the page.
  a('A', 'Scrubber'),

  /// Every page, small, in tens ("101–110") with sticky headers and a magnifying rail on the right; tap one.
  b('B', 'Contact sheet'),

  /// A snapping wheel of page numbers under a medium preview, with Start · Middle · End · Last read.
  c('C', 'Page wheel');

  const JumpLook(this.letter, this.label);
  final String letter;
  final String label;

  JumpLook get next => JumpLook.values[(index + 1) % JumpLook.values.length];
}

/// The look on trial. Only the test-build picker changes it.
final ValueNotifier<JumpLook> jumpLook = ValueNotifier(JumpLook.a);

const String _lookKey = 'viewer_jump_look';
bool _lookRestored = false;

/// Test builds: reads the look picked last time (once per launch). Release: nothing.
Future<void> restoreJumpLook() async {
  if (!annotateOn || _lookRestored) return;
  _lookRestored = true;
  try {
    final saved = (await SharedPreferences.getInstance()).getString(_lookKey);
    jumpLook.value = JumpLook.values.firstWhere((l) => l.name == saved, orElse: () => jumpLook.value);
  } catch (_) {}
}

/// Test builds only: moves to the next look, keeps it, and says so. Returns false (and does nothing) in release.
bool cycleJumpLook(BuildContext context) {
  if (!annotateOn) return false;
  jumpLook.value = jumpLook.value.next;
  HapticFeedback.selectionClick();
  showPlixSnack(context, 'Jump ${jumpLook.value.letter} · ${jumpLook.value.label}');
  SharedPreferences.getInstance().then((p) => p.setString(_lookKey, jumpLook.value.name)).ignore();
  return true;
}

/// Opens the jump sheet over the viewer. Resolves to the chosen page (from 1), or null if dismissed. The pages come
/// from [thumbBuilder] when given, else from the PDF at [pdfPath] (pdfrx shares the document the viewer has open).
/// [lastRead]: where the reader was before their last jump (C's "Last read").
Future<int?> showViewerJumpSheet(
  BuildContext context, {
  required int current,
  required int total,
  String noun = 'Page',
  String? pdfPath,
  ViewerJumpThumb? thumbBuilder,
  String? Function(int pageNumber)? titleOf,
  int? lastRead,
}) async {
  await restoreJumpLook();
  if (!context.mounted) return null;
  return showModalBottomSheet<int>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false, // the sheet draws its own
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: plixSheetScrim(context),
    sheetAnimationStyle: plixSheetMotion(context),
    builder: (context) {
      Widget sheet(ViewerJumpPage? page, double aspect) => ViewerJumpSheet(
            current: current,
            total: total,
            noun: noun,
            page: page,
            titleOf: titleOf,
            pageAspect: aspect,
            lastRead: lastRead,
            onPick: (n) => Navigator.of(context).pop(n),
          );
      final thumbs = thumbBuilder;
      if (thumbs != null || pdfPath == null) {
        return sheet(thumbs == null ? null : (context, n, _) => thumbs(context, n), ViewerJumpSheet.portrait);
      }
      return PdfDocumentViewBuilder.file(
        pdfPath,
        builder: (context, document) {
          if (document == null || document.pages.isEmpty) return sheet(null, ViewerJumpSheet.portrait);
          final first = document.pages.first;
          return sheet(
            (context, n, dpi) => n > document.pages.length
                ? const SizedBox.expand()
                : PdfPageView(
                    key: ValueKey('jump-page-$n-$dpi'),
                    document: document,
                    pageNumber: n,
                    maximumDpi: dpi,
                    decoration: const BoxDecoration(color: PlixPalette.grey0), // paper is white in both themes
                  ),
            first.width / first.height,
          );
        },
      );
    },
  );
}

/// The floating "5 / 19" counter as a button: the DS chip, a 48 dp target around it, a small press. Null [onTap] =
/// just the counter. [onDown] fires as a pointer lands on it (S33 uses it so the tap isn't also "go full screen").
class ViewerJumpCounter extends StatefulWidget {
  const ViewerJumpCounter({super.key, required this.current, required this.total, this.onTap, this.onDown});

  final int current;
  final int total;
  final VoidCallback? onTap;
  final VoidCallback? onDown;

  @override
  State<ViewerJumpCounter> createState() => _ViewerJumpCounterState();
}

class _ViewerJumpCounterState extends State<ViewerJumpCounter> {
  bool _down = false;

  void _press(bool down) {
    if (mounted && down != _down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final chip = PlixPageCounter(current: widget.current, total: widget.total);
    final onTap = widget.onTap;
    if (onTap == null) return IgnorePointer(child: chip);
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: 'Page ${widget.current} of ${widget.total}',
      hint: 'Go to page',
      excludeSemantics: true,
      onTap: onTap,
      child: Listener(
        onPointerDown: (_) {
          widget.onDown?.call();
          _press(true);
        },
        onPointerUp: (_) => _press(false),
        onPointerCancel: (_) => _press(false),
        child: PlixHitArea(
          onTap: onTap,
          child: AnimatedScale(
            key: const Key('jump-counter'),
            scale: _down && !reduce ? PlixC.navCapsulePressScale : 1,
            duration: PlixDurations.instant,
            child: chip,
          ),
        ),
      ),
    );
  }
}

/// The sheet: its frame (handle, header, a snackbar of its own for the picker) and the look in use.
class ViewerJumpSheet extends StatefulWidget {
  const ViewerJumpSheet({
    super.key,
    required this.current,
    required this.total,
    required this.onPick,
    this.noun = 'Page',
    this.page,
    this.titleOf,
    this.pageAspect = portrait,
    this.lastRead,
    this.look,
  });

  final int current;
  final int total;
  final ValueChanged<int> onPick;

  /// "Page" or "Slide".
  final String noun;

  /// The real page. Without one (the PDF still opening), a page shows its title, or stays blank paper.
  final ViewerJumpPage? page;
  final String? Function(int pageNumber)? titleOf;

  /// Width over height of a page.
  final double pageAspect;
  final int? lastRead;

  /// Forces a look (tests, renders). Null: [jumpLook] in test builds, A in release.
  final JumpLook? look;

  static const double portrait = 1 / PlixC.pageGridTileRatio;

  @override
  State<ViewerJumpSheet> createState() => _ViewerJumpSheetState();
}

class _ViewerJumpSheetState extends State<ViewerJumpSheet> {
  JumpLook get _look => widget.look ?? (annotateOn ? jumpLook.value : JumpLook.a);

  /// Each look's height, as a share of the room above the keyboard.
  static double _share(JumpLook l) => switch (l) {
        JumpLook.a => 0.72,
        JumpLook.b => 0.9,
        JumpLook.c => 0.7,
      };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<JumpLook>(
      valueListenable: jumpLook,
      builder: (context, _, __) {
        final look = _look;
        final px = PlixTheme.of(context);
        final total = math.max(1, widget.total);
        final pages = _Pages(widget.page, widget.titleOf, widget.pageAspect, widget.noun);
        final Widget body = switch (look) {
          JumpLook.a => _ScrubberLook(key: const ValueKey('jump-a'), current: widget.current, total: total, pages: pages, onPick: widget.onPick),
          JumpLook.b => _ContactLook(key: const ValueKey('jump-b'), current: widget.current, total: total, pages: pages, onPick: widget.onPick),
          JumpLook.c => _WheelLook(
              key: const ValueKey('jump-c'),
              current: widget.current,
              total: total,
              pages: pages,
              lastRead: widget.lastRead,
              onPick: widget.onPick,
            ),
        };
        final lower = widget.noun.toLowerCase();
        return LayoutBuilder(builder: (context, box) {
          final inset = MediaQuery.viewInsetsOf(context).bottom;
          final room = box.maxHeight.isFinite ? box.maxHeight : MediaQuery.sizeOf(context).height;
          final h = math.max(0.0, math.min(room * _share(look), room - inset));
          return Padding(
            padding: EdgeInsets.only(bottom: inset),
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: 1,
              child: SizedBox(
                height: h,
                // its own messenger, so the picker's snackbar shows on the sheet, not under the scrim
                child: ScaffoldMessenger(
                  child: Scaffold(
                    backgroundColor: Colors.transparent,
                    resizeToAvoidBottomInset: false,
                    body: Material(
                      color: px.surfaceContainerLow,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
                      clipBehavior: Clip.antiAlias,
                      child: SafeArea(
                        top: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Builder(
                              builder: (context) => _Header(
                                title: 'Go to $lower',
                                trailing: '$total $lower${total == 1 ? '' : 's'}',
                                onLongPress: () => cycleJumpLook(context),
                              ),
                            ),
                            Expanded(child: body),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        });
      },
    );
  }
}

/// Handle, then "Go to page" and the count, small and on one line (the old oversized number box is gone).
class _Header extends StatelessWidget {
  const _Header({required this.title, required this.trailing, required this.onLongPress});

  final String title;
  final String trailing;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return GestureDetector(
      key: const Key('jump-header'),
      behavior: HitTestBehavior.opaque,
      onLongPress: annotateOn ? onLongPress : null,
      child: Column(
        children: [
          Container(
            width: PlixC.sheetHandleWidth,
            height: PlixC.sheetHandleHeight,
            margin: const EdgeInsets.only(top: PlixC.sheetHandleTop, bottom: PlixSpace.s4),
            decoration: ShapeDecoration(color: px.lineStrong, shape: const StadiumBorder()),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetSheet, PlixSpace.s2, PlixSpace.insetSheet, PlixSpace.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Semantics(header: true, child: Text(title, style: PlixType.titleMedium.copyWith(color: px.ink))),
                ),
                Text(trailing, style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How each look draws a page.
class _Pages {
  const _Pages(this.page, this.titleOf, this.aspect, this.noun);

  final ViewerJumpPage? page;
  final String? Function(int pageNumber)? titleOf;
  final double aspect;
  final String noun;

  /// Thumbnails: small and cheap (a 4-up tile is ~80 dp wide).
  static const double gridDpi = 48;

  /// Previews: sharp enough for a ~220 dp page at 3x, no more.
  static const double previewDpi = 96;

  String get lower => noun.toLowerCase();

  Widget face(BuildContext context, int n, double dpi) {
    final p = page;
    if (p != null) return p(context, n, dpi);
    final t = titleOf?.call(n);
    if (t == null || t.isEmpty) return const SizedBox.expand();
    return Padding(
      padding: const EdgeInsets.all(PlixSpace.s4),
      child: Text(t, maxLines: 4, overflow: TextOverflow.ellipsis, style: PlixType.labelSmall.copyWith(color: PlixPalette.neutral500)),
    );
  }
}

/// A page on its paper: white in both themes, the viewer's own drop (scrim at 10%, space-1 blur), thumbnail corners.
class _Paper extends StatelessWidget {
  const _Paper({super.key, required this.child, this.ring});

  final Widget child;

  /// A selection ring around the paper.
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final r = ring;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PlixPalette.grey0,
        borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
        border: Border.all(
          color: r ?? px.line,
          width: r != null ? PlixC.pageGridSelectedBorderWidth : PlixC.pageGridTileBorderWidth,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
        boxShadow: [BoxShadow(color: cs.scrim.withValues(alpha: PlixOpacity.focus), blurRadius: PlixSpace.s1, offset: const Offset(0, PlixSpace.s1 / 2))],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(PlixRadius.thumbnail), child: SizedBox.expand(child: child)),
    );
  }
}

// ─────────────────────────────────────────── A · Scrubber ───────────────────────────────────────────

/// A: the page you'd land on, big and real, with its neighbours tucked behind either side, over a full-width track
/// with a tick every 10 pages (every page in a short PDF). The number rides the thumb on a stem, in the same black
/// chip as the viewer's counter; tap it to type. Letting go opens the page; the preview is a button too.
class _ScrubberLook extends StatefulWidget {
  const _ScrubberLook({super.key, required this.current, required this.total, required this.pages, required this.onPick});

  final int current;
  final int total;
  final _Pages pages;
  final ValueChanged<int> onPick;

  @override
  State<_ScrubberLook> createState() => _ScrubberLookState();
}

class _ScrubberLookState extends State<_ScrubberLook> {
  late int _value = widget.current.clamp(1, widget.total);
  bool _typing = false;
  bool _dragging = false;
  late final TextEditingController _field = TextEditingController();
  final FocusNode _focus = FocusNode();

  // the scrub zone, top to bottom: room for the pill's 48 dp target, the pill, its stem, the 48 dp track band
  static const double _pillTop = PlixSpace.s5;
  static const double _pillH = PlixC.pageCounterHeight;
  static const double _pillW = PlixSpace.s12;
  static const double _trackTop = _pillTop + _pillH + PlixSpace.s2;
  static const double _trackH = PlixSpace.s11;
  static const double _thumbHalf = PlixSpace.s5;

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Pages per tick: every page up to 40, then tens, then wider so ticks stay at least 6 dp apart.
  int _step(double width) {
    if (widget.total <= 40) return 1;
    for (final s in const [10, 20, 50, 100, 200, 500, 1000]) {
      if ((widget.total - 1) / s * PlixSpace.s3 <= width) return s;
    }
    return 1000;
  }

  int _pageAt(double x, double width) {
    if (widget.total <= 1 || width <= 0) return 1;
    final t = (x / width).clamp(0.0, 1.0);
    return 1 + (t * (widget.total - 1)).round();
  }

  void _set(int n, {required int step}) {
    n = n.clamp(1, widget.total);
    if (n == _value) return;
    // a tick per tick mark crossed (every page when every page has one), and at the ends
    final crossed = step == 1 || (n - 1) ~/ step != (_value - 1) ~/ step || n == 1 || n == widget.total;
    setState(() => _value = n);
    if (crossed) plixHaptic(PlixHaptic.tick);
  }

  void _commit() {
    if (_value != widget.current) widget.onPick(_value);
  }

  void _startTyping() {
    setState(() => _typing = true);
    _field.value = TextEditingValue(text: '$_value', selection: TextSelection(baseOffset: 0, extentOffset: '$_value'.length));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  void _submit(String s) {
    final n = int.tryParse(s.trim());
    if (n == null || n < 1 || n > widget.total) {
      setState(() => _typing = false);
      return;
    }
    setState(() => _value = n);
    widget.onPick(n);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final total = widget.total;
    final noun = widget.pages.noun;
    final lower = widget.pages.lower;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: 'Open $lower $_value',
            excludeSemantics: true,
            onTap: () => widget.onPick(_value),
            child: GestureDetector(
              key: const Key('jump-preview'),
              onTap: () => widget.onPick(_value),
              child: _Spread(value: _value, total: total, pages: widget.pages),
            ),
          ),
        ),
        const SizedBox(height: PlixSpace.s4),
        if (total > 1)
          LayoutBuilder(builder: (context, box) {
            const pad = PlixSpace.insetSheet;
            final width = box.maxWidth - pad * 2;
            final step = _step(width);
            final x = pad + (_value - 1) / (total - 1) * width;
            final pillLeft = (x - _pillW / 2).clamp(PlixSpace.s4, box.maxWidth - PlixSpace.s4 - _pillW);
            return Semantics(
              container: true,
              slider: true,
              label: 'Choose a $lower',
              value: '$noun $_value of $total',
              increasedValue: _value < total ? '$noun ${_value + 1} of $total' : null,
              decreasedValue: _value > 1 ? '$noun ${_value - 1} of $total' : null,
              onIncrease: _value < total ? () => _set(_value + 1, step: 1) : null,
              onDecrease: _value > 1 ? () => _set(_value - 1, step: 1) : null,
              child: SizedBox(
                height: _trackTop + _trackH,
                child: Stack(
                  children: [
                    // the track: drag anywhere on it; letting go opens the page
                    Positioned(
                      left: 0,
                      right: 0,
                      top: _trackTop,
                      height: _trackH,
                      child: GestureDetector(
                        key: const Key('jump-track'),
                        behavior: HitTestBehavior.opaque,
                        excludeFromSemantics: true,
                        onHorizontalDragStart: (d) {
                          setState(() => _dragging = true);
                          _set(_pageAt(d.localPosition.dx - pad, width), step: step);
                        },
                        onHorizontalDragUpdate: (d) => _set(_pageAt(d.localPosition.dx - pad, width), step: step),
                        onHorizontalDragEnd: (_) {
                          setState(() => _dragging = false);
                          _commit();
                        },
                        onHorizontalDragCancel: () => setState(() => _dragging = false),
                        onTapUp: (d) {
                          _set(_pageAt(d.localPosition.dx - pad, width), step: step);
                          _commit();
                        },
                        child: ExcludeSemantics(
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _TrackPainter(
                              value: _value,
                              total: total,
                              step: step,
                              pad: pad,
                              line: px.line,
                              strong: px.lineStrong,
                              fill: cs.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // the stem from the pill down to the thumb
                    Positioned(
                      left: x - PlixSpace.s1 / 2,
                      top: _pillTop + _pillH,
                      width: PlixSpace.s1,
                      height: _trackTop + _trackH / 2 - _thumbHalf - _pillTop - _pillH,
                      child: IgnorePointer(child: ColoredBox(color: cs.primary)),
                    ),
                    // the number, riding the thumb; tap it to type one
                    Positioned(
                      left: pillLeft,
                      top: _pillTop,
                      width: _pillW,
                      height: _pillH,
                      child: _typing
                          ? _PillField(
                              controller: _field,
                              focus: _focus,
                              total: total,
                              onSubmit: _submit,
                              onCancel: () => setState(() => _typing = false),
                            )
                          : AnimatedScale(
                              scale: _dragging && !reduce ? 1.08 : 1,
                              duration: PlixDurations.instant,
                              child: _Pill(text: '$_value'),
                            ),
                    ),
                    // the pill's 48 dp target (over the pill and the gap above it)
                    if (!_typing)
                      Positioned(
                        left: pillLeft + _pillW / 2 - PlixC.hitAreaMin / 2,
                        top: 0,
                        width: PlixC.hitAreaMin,
                        height: PlixC.hitAreaMin,
                        child: Semantics(
                          button: true,
                          label: 'Type a $lower number',
                          excludeSemantics: true,
                          onTap: _startTyping,
                          child: GestureDetector(key: const Key('jump-pill'), behavior: HitTestBehavior.opaque, onTap: _startTyping),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetSheet, 0, PlixSpace.insetSheet, PlixSpace.s6),
          child: Row(
            children: [
              if (total > 1) Text('1', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
              Expanded(
                child: Text(
                  total > 1 ? 'Drag, let go to open · tap the number to type' : 'Tap the $lower to open it',
                  textAlign: TextAlign.center,
                  style: PlixType.labelSmall.copyWith(color: px.inkMuted),
                ),
              ),
              if (total > 1) Text('$total', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The page in the middle, its neighbours tucked behind either side, smaller and quieter: where you are, at a glance.
class _Spread extends StatelessWidget {
  const _Spread({required this.value, required this.total, required this.pages});

  final int value;
  final int total;
  final _Pages pages;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return LayoutBuilder(builder: (context, box) {
      final maxW = box.maxWidth * (pages.aspect > 1 ? 0.78 : 0.56);
      var h = box.maxHeight - PlixSpace.s4;
      var w = h * pages.aspect;
      if (w > maxW) {
        w = maxW;
        h = w / pages.aspect;
      }
      final cx = box.maxWidth / 2;
      final top = (box.maxHeight - h) / 2;
      const side = 0.84;
      final off = w * 0.64;
      Widget at(int n, double dx) => Positioned(
            left: cx - w / 2 + dx,
            top: top,
            width: w,
            height: h,
            child: Transform.scale(
              scale: side,
              // dimmed flat by the sheet's own colour, so they sit behind without turning to grey smudges
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Paper(child: KeyedSubtree(key: ValueKey(n), child: pages.face(context, n, _Pages.gridDpi))),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                    child: ColoredBox(color: px.surfaceContainerLow.withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ),
          );
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          if (value > 1) at(value - 1, -off),
          if (value < total) at(value + 1, off),
          Positioned(
            left: cx - w / 2,
            top: top,
            width: w,
            height: h,
            child: _Paper(child: KeyedSubtree(key: ValueKey('main-$value'), child: pages.face(context, value, _Pages.previewDpi))),
          ),
        ],
      );
    });
  }
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter({
    required this.value,
    required this.total,
    required this.step,
    required this.pad,
    required this.line,
    required this.strong,
    required this.fill,
  });

  final int value;
  final int total;
  final int step;
  final double pad;
  final Color line;
  final Color strong;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - pad * 2;
    final y = size.height / 2;
    double xOf(int n) => pad + (n - 1) / (total - 1) * w;
    final thin = Paint()
      ..color = strong
      ..strokeWidth = PlixC.pageGridTileBorderWidth;
    final major = Paint()
      ..color = strong
      ..strokeWidth = PlixC.pageGridTileBorderWidth * 1.5;
    // ticks: a short one per step, a taller one every fifth (every 50 pages in a long PDF), centred on the rail
    final count = (total - 1) ~/ step;
    for (var i = 0; i <= count; i++) {
      final n = 1 + i * step;
      final big = i % 5 == 0;
      final half = big ? PlixSpace.s4 : PlixSpace.s3 / 2 + 1;
      canvas.drawLine(Offset(xOf(n), y - half), Offset(xOf(n), y + half), big ? major : thin);
    }
    // the rail, and the part already passed in Orchid
    final rail = Paint()
      ..strokeWidth = PlixSpace.s1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(pad, y), Offset(pad + w, y), rail..color = line);
    final x = xOf(value);
    canvas.drawLine(Offset(pad, y), Offset(x, y), rail..color = fill);
    // the thumb: a short upright bar where the stem lands
    canvas.drawLine(
      Offset(x, y - _ScrubberLookState._thumbHalf),
      Offset(x, y + _ScrubberLookState._thumbHalf),
      Paint()
        ..color = fill
        ..strokeWidth = PlixSpace.s2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.value != value || old.total != total || old.step != step || old.line != line || old.strong != strong || old.fill != fill;
}

/// The counter's own chip, with just the number.
class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(color: cs.inverseSurface, borderRadius: BorderRadius.circular(PlixC.pageCounterRadius)),
      child: Text(text, maxLines: 1, style: PlixType.labelMedium.copyWith(color: cs.onInverseSurface, fontFeatures: PlixType.tabular)),
    );
  }
}

/// The pill while typing: the same size and place, an Orchid outline instead of the fill.
class _PillField extends StatelessWidget {
  const _PillField({required this.controller, required this.focus, required this.total, required this.onSubmit, required this.onCancel});

  final TextEditingController controller;
  final FocusNode focus;
  final int total;
  final ValueChanged<String> onSubmit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(PlixC.pageCounterRadius),
      borderSide: BorderSide(color: cs.primary, width: PlixC.inputFocusedBorderWidth),
    );
    return TextField(
      key: const Key('jump-field'),
      controller: controller,
      focusNode: focus,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.go,
      textAlign: TextAlign.center,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter('$total'.length)],
      style: PlixType.labelMedium.copyWith(color: px.ink, fontFeatures: PlixType.tabular),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: px.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: PlixSpace.s3),
        enabledBorder: border,
        focusedBorder: border,
        semanticCounterText: '',
      ),
      onSubmitted: onSubmit,
      onTapOutside: (_) => onCancel(),
    );
  }
}

// ─────────────────────────────────────────── B · Contact sheet ───────────────────────────────────────────

/// B: the whole document as a contact sheet. Four small pages a row (two for slides), in tens under sticky "101–110"
/// headers, the page you're on ringed in Orchid. A rail on the right edge (S04's magnifier, in numbers) scrubs
/// through the tens: the numbers near the finger swell and arc out, a glass bubble names the range, a tick per ten.
class _ContactLook extends StatefulWidget {
  const _ContactLook({super.key, required this.current, required this.total, required this.pages, required this.onPick});

  final int current;
  final int total;
  final _Pages pages;
  final ValueChanged<int> onPick;

  @override
  State<_ContactLook> createState() => _ContactLookState();
}

class _ContactLookState extends State<_ContactLook> {
  static const int _per = 10;
  static const double _headerH = PlixSpace.s9;
  static const double _gap = PlixC.pageGridGap;
  static const double _numberH = PlixSpace.s6;
  static const double _railW = PlixSpace.s9;
  static const double _railHit = PlixSpace.s9 + PlixSpace.s5;

  ScrollController? _scroll;
  List<double> _offsets = const [];
  int _inView = 0;

  // the rail
  double? _fingerY;
  int _railAt = -1;

  int get _sections => (widget.total + _per - 1) ~/ _per;
  bool get _grouped => widget.total > _per;
  int get _currentSection => (widget.current.clamp(1, widget.total) - 1) ~/ _per;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  String _range(int s) {
    final from = s * _per + 1;
    final to = math.min(widget.total, from + _per - 1);
    return from == to ? '$from' : '$from–$to';
  }

  void _spy() {
    final c = _scroll;
    if (c == null || !c.hasClients || _offsets.isEmpty) return;
    final y = c.offset + _headerH;
    var s = 0;
    while (s + 1 < _offsets.length && _offsets[s + 1] <= y) {
      s++;
    }
    if (s != _inView) setState(() => _inView = s);
  }

  void _goSection(int s) {
    final c = _scroll;
    if (c == null || !c.hasClients) return;
    c.jumpTo(math.min(_offsets[s], c.position.maxScrollExtent));
  }

  // rail geometry, in the list area's coordinates
  ({double top, double slot}) _railGeom(double height) {
    final avail = height - PlixSpace.s4 * 2;
    final slot = math.min(PlixSpace.s6, avail / _sections);
    return (top: (height - slot * _sections) / 2, slot: slot);
  }

  void _railMove(double y, double height) {
    final g = _railGeom(height);
    final s = ((y - g.top) / g.slot).floor().clamp(0, _sections - 1);
    setState(() => _fingerY = y.clamp(g.top, g.top + g.slot * _sections));
    if (s != _railAt) {
      _railAt = s;
      plixHaptic(PlixHaptic.tick);
      _goSection(s);
    }
  }

  /// The glass bubble (S04's), as wide as its range plus its padding; the glass needs a width.
  Widget _bubble(PlixThemeData px, String text, double y) {
    final style = PlixType.titleMedium.copyWith(color: px.ink, fontFeatures: PlixType.tabular);
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr, maxLines: 1)..layout();
    final w = tp.width + PlixSpace.s6 * 2;
    tp.dispose();
    return Positioned(
      right: _railHit + _RailPainter._bulge,
      top: y - PlixSpace.s10 / 2,
      width: w,
      height: PlixSpace.s10,
      child: IgnorePointer(
        child: PlixNavGlass(
          height: PlixSpace.s10,
          width: w,
          child: Center(child: Text(text, textScaler: TextScaler.noScaling, maxLines: 1, style: style)),
        ),
      ),
    );
  }

  void _railUp() => setState(() {
        _fingerY = null;
        _railAt = -1;
      });

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final total = widget.total;
    final wide = widget.pages.aspect > 1;
    final cols = wide ? 2 : PlixC.pageGridColumnsWide;
    return LayoutBuilder(builder: (context, box) {
      const padL = PlixSpace.insetScreen;
      final padR = _grouped ? _railW + PlixSpace.s2 : PlixSpace.insetScreen;
      final tileW = (box.maxWidth - padL - padR - _gap * (cols - 1)) / cols;
      final tileH = tileW / widget.pages.aspect + PlixSpace.s2 + _numberH;
      // where each ten starts, so the rail and the opening position can go straight to it
      final offsets = <double>[];
      var y = 0.0;
      for (var s = 0; s < _sections; s++) {
        offsets.add(y);
        final count = math.min(_per, total - s * _per);
        final rows = (count + cols - 1) ~/ cols;
        y += (_grouped ? _headerH : PlixSpace.s4) + rows * tileH + (rows - 1) * _gap + PlixSpace.s5;
      }
      _offsets = offsets;
      final extent = y + PlixSpace.s6;
      if (_scroll == null) {
        // open with the current page's row a third of the way down
        final s = _currentSection;
        final row = ((widget.current.clamp(1, total) - 1) % _per) ~/ cols;
        final target = offsets[s] + (_grouped ? _headerH : 0) + row * (tileH + _gap) - box.maxHeight * 0.3 + tileH / 2;
        final c = ScrollController(initialScrollOffset: target.clamp(0.0, math.max(0.0, extent - box.maxHeight)));
        c.addListener(_spy);
        _scroll = c;
        _inView = s;
      }

      Widget tile(int n) {
        final on = n == widget.current;
        return Semantics(
          button: true,
          selected: on,
          label: '${widget.pages.noun} $n',
          excludeSemantics: true,
          onTap: () => widget.onPick(n),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onPick(n),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: widget.pages.aspect,
                  child: _Paper(ring: on ? cs.primary : null, child: widget.pages.face(context, n, _Pages.gridDpi)),
                ),
                const SizedBox(height: PlixSpace.s2),
                SizedBox(
                  height: _numberH,
                  child: Text(
                    '$n',
                    style: PlixType.labelSmall.copyWith(
                      color: on ? cs.primary : px.inkMuted,
                      fontWeight: on ? FontWeight.w700 : null,
                      fontFeatures: PlixType.tabular,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      Widget grid(int s) {
        final from = s * _per + 1;
        final count = math.min(_per, total - s * _per);
        return SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisExtent: tileH,
            crossAxisSpacing: _gap,
            mainAxisSpacing: _gap,
          ),
          delegate: SliverChildBuilderDelegate((context, i) => tile(from + i), childCount: count),
        );
      }

      final list = CustomScrollView(
        key: const Key('jump-contact'),
        controller: _scroll,
        slivers: [
          for (var s = 0; s < _sections; s++)
            SliverMainAxisGroup(
              slivers: [
                if (_grouped)
                  PinnedHeaderSliver(
                    child: Container(
                      height: _headerH,
                      color: px.surfaceContainerLow,
                      padding: EdgeInsets.only(left: padL, right: padR),
                      alignment: AlignmentDirectional.centerStart,
                      child: Semantics(
                        header: true,
                        child: Text(
                          _range(s),
                          style: PlixType.labelMedium.copyWith(color: s == _currentSection ? px.ink : px.inkMuted, fontFeatures: PlixType.tabular),
                        ),
                      ),
                    ),
                  )
                else
                  const SliverToBoxAdapter(child: SizedBox(height: PlixSpace.s4)),
                SliverPadding(padding: EdgeInsets.fromLTRB(padL, 0, padR, PlixSpace.s5), sliver: grid(s)),
              ],
            ),
          const SliverToBoxAdapter(child: SizedBox(height: PlixSpace.s6)),
        ],
      );
      if (!_grouped) return list;

      final h = box.maxHeight;
      final g = _railGeom(h);
      final shown = _railAt >= 0 ? _railAt : _inView;
      final reduce = MediaQuery.disableAnimationsOf(context);
      final finger = _fingerY;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: list),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _RailPainter(
                  sections: _sections,
                  per: _per,
                  top: g.top,
                  slot: g.slot,
                  railW: _railW,
                  fingerY: reduce ? null : finger,
                  active: shown,
                  mark: _currentSection,
                  muted: px.inkMuted,
                  ink: px.ink,
                  markColor: cs.primary,
                  knock: px.surfaceContainerLow,
                  scaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                ),
              ),
            ),
          ),
          // the glass bubble naming the ten under the finger (Remove animations: fixed beside its ten)
          if (finger != null && _railAt >= 0) _bubble(px, _range(_railAt), (reduce ? g.top + (_railAt + 0.5) * g.slot : finger)),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: _railHit,
            child: Semantics(
              container: true,
              slider: true,
              label: 'Jump through ${widget.pages.lower}s by tens',
              value: _range(shown),
              increasedValue: shown + 1 < _sections ? _range(shown + 1) : null,
              decreasedValue: shown > 0 ? _range(shown - 1) : null,
              onIncrease: shown + 1 < _sections ? () => _goSection(shown + 1) : null,
              onDecrease: shown > 0 ? () => _goSection(shown - 1) : null,
              child: Listener(
                key: const Key('jump-rail'),
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => _railMove(e.localPosition.dy, h),
                onPointerMove: (e) => _railMove(e.localPosition.dy, h),
                onPointerUp: (_) => _railUp(),
                onPointerCancel: (_) => _railUp(),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// The rail's numbers: each ten's first page, quiet; the ten in view in ink; an Orchid dot by the ten you're reading.
/// While a finger is on it, the numbers near it swell (to 1.6x, a Gaussian over ~1 slot) and arc out from the edge,
/// as S04's A–Z rail does. Too many tens for the height: every k-th number, dots between.
class _RailPainter extends CustomPainter {
  _RailPainter({
    required this.sections,
    required this.per,
    required this.top,
    required this.slot,
    required this.railW,
    required this.fingerY,
    required this.active,
    required this.mark,
    required this.muted,
    required this.ink,
    required this.markColor,
    required this.knock,
    required this.scaler,
  });

  final int sections;
  final int per;
  final double top;
  final double slot;
  final double railW;
  final double? fingerY;
  final int active;
  final int mark;
  final Color muted;
  final Color ink;
  final Color markColor;
  final Color knock;
  final TextScaler scaler;

  static const double _big = 1.6;
  static const double _sigma = 1.1;
  static const double _bulge = PlixSpace.s9;

  @override
  void paint(Canvas canvas, Size size) {
    final every = math.max(1, (PlixSpace.s5 / slot).ceil());
    final cx = size.width - railW / 2;
    final f = fingerY;
    for (var s = 0; s < sections; s++) {
      final cy = top + (s + 0.5) * slot;
      var scale = 1.0;
      var dx = 0.0;
      if (f != null) {
        final d = (cy - f) / slot;
        final g = math.exp(-(d * d) / (2 * _sigma * _sigma));
        scale = 1 + (_big - 1) * g;
        dx = -_bulge * g;
      }
      final labelled = s % every == 0 || s == active || (f != null && scale > 1.3);
      if (!labelled) {
        canvas.drawCircle(Offset(cx + dx, cy), PlixSpace.s1 / 2 + 0.5, Paint()..color = muted);
        continue;
      }
      final on = s == active;
      final tp = TextPainter(
        text: TextSpan(
          text: '${s * per + 1}',
          style: PlixType.labelSmall.copyWith(
            height: 1,
            color: on ? ink : muted,
            fontWeight: on ? FontWeight.w700 : null,
            fontFeatures: PlixType.tabular,
            shadows: f != null ? [Shadow(color: knock, blurRadius: PlixSpace.s2)] : null,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      canvas
        ..save()
        ..translate(cx + dx, cy)
        ..scale(scale);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
      if (s == mark && f == null) {
        canvas.drawCircle(Offset(cx - tp.width / 2 - PlixSpace.s3, cy), PlixSpace.s1, Paint()..color = markColor);
      }
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.fingerY != fingerY ||
      old.active != active ||
      old.top != top ||
      old.slot != slot ||
      old.ink != ink ||
      old.muted != muted ||
      old.sections != sections;
}

// ─────────────────────────────────────────── C · Page wheel ───────────────────────────────────────────

/// C: a horizontal wheel of page numbers (the iOS picker, on its side) that snaps with a tick per number, under a
/// medium preview of the page it's on. Start · Middle · End · Last read spin it there. "Go to page N" opens it; so
/// does a tap on the middle number or on the preview.
class _WheelLook extends StatefulWidget {
  const _WheelLook({
    super.key,
    required this.current,
    required this.total,
    required this.pages,
    required this.onPick,
    this.lastRead,
  });

  final int current;
  final int total;
  final _Pages pages;
  final int? lastRead;
  final ValueChanged<int> onPick;

  @override
  State<_WheelLook> createState() => _WheelLookState();
}

class _WheelLookState extends State<_WheelLook> {
  late int _value = widget.current.clamp(1, widget.total);
  late final FixedExtentScrollController _wheel = FixedExtentScrollController(initialItem: _value - 1);

  /// While a chip spins the wheel: no tick per number passed, one when it lands.
  bool _spinning = false;

  static const double _item = PlixSpace.s12; // one number's width on the wheel
  static const double _wheelH = PlixSpace.s12;

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  Future<void> _to(int n) async {
    n = n.clamp(1, widget.total);
    if (n == _value || !_wheel.hasClients) return;
    _spinning = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _wheel.jumpToItem(n - 1);
    } else {
      await _wheel.animateToItem(n - 1, duration: PlixMotion.container.duration, curve: PlixMotion.container.curve);
    }
    _spinning = false;
    if (mounted) plixHaptic(PlixHaptic.tick);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final total = widget.total;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final noun = widget.pages.noun;
    final lower = widget.pages.lower;
    final last = widget.lastRead;
    final mid = (total + 1) ~/ 2;
    final chips = <(String, int, String)>[
      if (total > 2) ('Start', 1, 'Start, $lower 1'),
      if (total > 2) ('Middle', mid, 'Middle, $lower $mid'),
      if (total > 2) ('End', total, 'End, $lower $total'),
      if (last != null && last >= 1 && last <= total) ('Last read · $last', last, 'Last read, $lower $last'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // the preview
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetSheet, vertical: PlixSpace.s2),
            child: Semantics(
              button: true,
              label: 'Open $lower $_value',
              excludeSemantics: true,
              onTap: () => widget.onPick(_value),
              child: GestureDetector(
                key: const Key('jump-preview'),
                onTap: () => widget.onPick(_value),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: widget.pages.aspect,
                    child: AnimatedSwitcher(
                      duration: reduce ? Duration.zero : PlixMotion.stateChange.duration,
                      switchInCurve: PlixMotion.stateChange.curve,
                      switchOutCurve: PlixMotion.stateChange.curve,
                      child: _Paper(key: ValueKey(_value), child: widget.pages.face(context, _value, _Pages.previewDpi)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: PlixSpace.s5),
        // the wheel
        Semantics(
          container: true,
          slider: true,
          label: 'Choose a $lower',
          value: '$noun $_value of $total',
          increasedValue: _value < total ? '$noun ${_value + 1} of $total' : null,
          decreasedValue: _value > 1 ? '$noun ${_value - 1} of $total' : null,
          onIncrease: _value < total ? () => _to(_value + 1) : null,
          onDecrease: _value > 1 ? () => _to(_value - 1) : null,
          child: ExcludeSemantics(
            child: SizedBox(
              height: _wheelH,
              child: LayoutBuilder(builder: (context, box) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // a tap on a side number spins to it; on the middle one, opens it
                  onTapUp: (d) {
                    final steps = ((d.localPosition.dx - box.maxWidth / 2) / _item).round();
                    if (steps == 0) {
                      widget.onPick(_value);
                    } else {
                      _to(_value + steps);
                    }
                  },
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // the window the middle number sits in
                      Container(
                        width: _item,
                        height: PlixSpace.s10,
                        decoration: BoxDecoration(color: px.surfaceContainerHigh, borderRadius: BorderRadius.circular(PlixC.chipRadius)),
                      ),
                      ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (r) => const LinearGradient(
                          colors: [Color(0x00FFFFFF), Colors.white, Colors.white, Color(0x00FFFFFF)],
                          stops: [0, 0.24, 0.76, 1],
                        ).createShader(r),
                        child: RotatedBox(
                          quarterTurns: 3,
                          child: ListWheelScrollView.useDelegate(
                            key: const Key('jump-wheel'),
                            controller: _wheel,
                            itemExtent: _item,
                            diameterRatio: 2.4,
                            perspective: 0.004,
                            overAndUnderCenterOpacity: 0.5,
                            physics: const FixedExtentScrollPhysics(),
                            onSelectedItemChanged: (i) {
                              setState(() => _value = i + 1);
                              if (!_spinning) plixHaptic(PlixHaptic.tick);
                            },
                            childDelegate: ListWheelChildBuilderDelegate(
                              childCount: total,
                              builder: (context, i) => RotatedBox(
                                quarterTurns: 1,
                                child: Center(
                                  child: Text(
                                    '${i + 1}',
                                    maxLines: 1,
                                    style: (i + 1 == _value ? PlixType.titleMedium : PlixType.bodyMedium).copyWith(
                                      color: i + 1 == _value ? px.ink : px.inkMuted,
                                      fontFeatures: PlixType.tabular,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // a short Orchid tick under the window: the pointer
                      Positioned(
                        bottom: 0,
                        child: Container(
                          width: PlixSpace.s6,
                          height: PlixSpace.s1,
                          decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(PlixRadius.full)),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ),
        if (chips.isNotEmpty)
          SizedBox(
            height: PlixC.chipTouchTarget,
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, c) in chips.indexed) ...[
                      if (i > 0) const SizedBox(width: PlixC.chipGap),
                      _QuickChip(label: c.$1, semantics: c.$3, on: c.$2 == _value, onTap: () => _to(c.$2)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetSheet, PlixSpace.s4, PlixSpace.insetSheet, PlixSpace.s5),
          child: PlixSheetButton(label: 'Go to $lower $_value', onTap: () => widget.onPick(_value)),
        ),
      ],
    );
  }
}

/// A quiet outlined chip; the one matching the wheel fills in (ink on the high surface, no Orchid).
class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.semantics, required this.on, required this.onTap});

  final String label;
  final String semantics;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      button: true,
      selected: on,
      label: semantics,
      excludeSemantics: true,
      onTap: onTap,
      child: PlixHitArea(
        onTap: onTap,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : PlixDurations.fast,
          height: PlixC.chipHeight,
          padding: const EdgeInsets.symmetric(horizontal: PlixC.chipPaddingX),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? px.surfaceContainerHigh : Colors.transparent,
            borderRadius: BorderRadius.circular(PlixC.chipRadius),
            border: Border.all(color: on ? px.lineStrong : px.line, width: PlixC.chipRestBorderWidth),
          ),
          child: Text(label, style: PlixType.labelLarge.copyWith(color: on ? px.ink : px.inkMuted, fontFeatures: PlixType.tabular)),
        ),
      ),
    );
  }
}

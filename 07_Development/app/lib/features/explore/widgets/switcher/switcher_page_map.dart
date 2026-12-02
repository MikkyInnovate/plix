import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'switcher_kit.dart';

/// Switcher C · Page map. The whole document at a glance: a slot for every page, packed as large as the room allows
/// (28 pages are two rows of fifteen; 300 become a fine texture). The preview's pages are real tiny thumbnails, the
/// one on show ringed; the rest are outlines. Tap or drag across it: a bubble names the page under the finger; a
/// preview page jumps, a page past the preview nudges Download. The bar is one adjustable control for screen readers,
/// and taps land on the nearest preview page within 24 dp, so the small slots stay easy to hit.
class PageMapSwitcher extends StatefulWidget {
  const PageMapSwitcher({super.key, required this.model});

  final SwitcherModel model;

  @override
  State<PageMapSwitcher> createState() => _PageMapSwitcherState();
}

/// How the slots sit in the room.
class _Grid {
  _Grid(this.n, Size room) {
    for (double s = PlixSpace.s8; s >= 2.5; s -= 0.5) {
      final double g = math.max(1.5, s * 0.22);
      final int c = math.max(1, ((room.width + g) / (s + g)).floor());
      final int r = (n / c).ceil();
      final double h = r * s * PlixC.cardThumbnailRatio + (r - 1) * g;
      if (h <= room.height || s <= 2.5) {
        side = s;
        gap = g;
        cols = math.min(c, n);
        rows = r;
        break;
      }
    }
    final double w = cols * side + (cols - 1) * gap;
    final double h = rows * side * PlixC.cardThumbnailRatio + (rows - 1) * gap;
    origin = Offset((room.width - w) / 2, (room.height - h) / 2);
  }

  final int n;
  double side = 4, gap = 2;
  int cols = 1, rows = 1;
  Offset origin = Offset.zero;

  double get tall => side * PlixC.cardThumbnailRatio;

  Rect slot(int i) => Rect.fromLTWH(origin.dx + (i % cols) * (side + gap), origin.dy + (i ~/ cols) * (tall + gap), side, tall);

  int nearest(Offset p) {
    final int c = ((p.dx - origin.dx + gap / 2) / (side + gap)).floor().clamp(0, cols - 1);
    final int r = ((p.dy - origin.dy + gap / 2) / (tall + gap)).floor().clamp(0, rows - 1);
    return math.min(n - 1, r * cols + c);
  }
}

class _PageMapSwitcherState extends State<PageMapSwitcher> {
  /// The page under the finger, or the locked page just tapped (the bubble names it); null when nothing is.
  final ValueNotifier<int?> _pointed = ValueNotifier(null);
  bool _held = false;
  Timer? _clear;

  SwitcherModel get _m => widget.model;
  int get _last => _m.shown + (_m.more > 0 ? 1 : 0) - 1;

  @override
  void dispose() {
    _clear?.cancel();
    _pointed.dispose();
    super.dispose();
  }

  /// The slot a touch at [p] means: the nearest preview page if one is within 24 dp, else the page under it.
  int _resolve(_Grid g, Offset p) {
    int best = -1;
    double bestD = PlixSpace.touchTarget / 2;
    for (var i = 0; i < math.min(_m.shown, g.n); i++) {
      final double d = (g.slot(i).center - p).distance;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best >= 0 ? best : g.nearest(p);
  }

  void _point(int i) {
    if (_pointed.value == i) return;
    _pointed.value = i;
    plixHaptic(PlixHaptics.reorderSlot);
  }

  void _act(int i, {required bool tap}) {
    if (i < _m.shown) {
      tap ? _m.onPick(i) : _m.onShow(i);
      _pointed.value = null;
      return;
    }
    // Past the preview: the bubble says so for a moment and Download swells once.
    _pointed.value = i;
    _m.onLocked(i);
    _clear?.cancel();
    _clear = Timer(const Duration(milliseconds: 1600), () {
      if (mounted && !_held) _pointed.value = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final quiet = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    final strong = PlixType.labelMedium.copyWith(color: px.ink, fontFeatures: PlixType.tabular);
    const double capH = PlixSpace.s7;

    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.s6, PlixSpace.s2, PlixSpace.s6, PlixSpace.s4),
      child: ValueListenableBuilder<int>(
        valueListenable: _m.current,
        builder: (context, cur, _) {
          final bool atEnd = cur >= _m.shown;
          return Semantics(
            container: true,
            label: 'Page map, ${_m.shown} of ${_m.total} pages in the preview',
            value: _m.slideValue(cur),
            increasedValue: cur < _last ? _m.slideValue(cur + 1) : null,
            decreasedValue: cur > 0 ? _m.slideValue(cur - 1) : null,
            onIncrease: cur < _last ? () => _m.onShow(cur + 1) : null,
            onDecrease: cur > 0 ? () => _m.onShow(cur - 1) : null,
            child: ExcludeSemantics(
              child: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(builder: (context, box) {
                      final g = _Grid(_m.total, box.biggest);
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (d) => _act(_resolve(g, d.localPosition), tap: true),
                        onPanStart: (d) {
                          _held = true;
                          _clear?.cancel();
                          _point(g.nearest(d.localPosition));
                        },
                        onPanUpdate: (d) => _point(g.nearest(d.localPosition)),
                        onPanEnd: (_) {
                          _held = false;
                          final i = _pointed.value;
                          if (i != null) _act(i, tap: false);
                        },
                        onPanCancel: () {
                          _held = false;
                          _pointed.value = null;
                        },
                        child: ValueListenableBuilder<int?>(
                          valueListenable: _pointed,
                          builder: (context, pointed, _) => Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _SlotsPainter(
                                    grid: g,
                                    from: _m.shown,
                                    stroke: atEnd ? px.lineStrong : px.line,
                                    fill: px.surfaceContainer,
                                    pointed: pointed,
                                    pointedFill: px.lineStrong,
                                  ),
                                ),
                              ),
                              for (var i = 0; i < math.min(_m.shown, g.n); i++) _thumb(context, g, i, i == cur, pointed == i, reduce),
                              if (pointed != null) _bubble(context, cs, g, pointed, box.maxWidth),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                  SizedBox(
                    height: capH,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(atEnd ? 'After page ${_m.shown}' : 'Page ${cur + 1} of ${_m.total}', style: strong),
                        const Spacer(),
                        if (_m.more > 0)
                          Flexible(
                            child: Text(
                              _m.more == 1 ? 'Page ${_m.total} after download' : '${_m.shown + 1}–${_m.total} after download',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: quiet,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _thumb(BuildContext context, _Grid g, int i, bool on, bool pressed, bool reduce) {
    final px = PlixTheme.of(context);
    final r = g.slot(i);
    final double radius = math.min(PlixRadius.small, g.side / 5);
    return Positioned.fromRect(
      rect: r,
      child: AnimatedScale(
        scale: pressed && !reduce ? 1.2 : 1,
        duration: PlixMotion.stickerSettle.duration,
        curve: PlixMotion.stickerSettle.curve,
        child: AnimatedContainer(
          duration: reduce ? PlixMotion.reduced.duration : PlixMotion.stateChange.duration,
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: on ? px.selectedBorder : paperEdge(context),
              width: on ? PlixSpace.s1 : PlixC.cardBorderWidth,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(radius), child: _m.thumb(context, i)),
        ),
      ),
    );
  }

  Widget _bubble(BuildContext context, ColorScheme cs, _Grid g, int i, double width) {
    final bool locked = i >= _m.shown;
    final r = g.slot(i);
    final String text = locked ? 'Page ${i + 1} comes with the download' : 'Page ${i + 1}';
    final style = PlixType.labelMedium.copyWith(color: cs.onInverseSurface, fontFeatures: PlixType.tabular);
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
    final double bw = tp.width + PlixSpace.s4 * 2 + (locked ? PlixIcon.sm : 0);
    final double left = (r.center.dx - bw / 2).clamp(-PlixSpace.s4, width - bw + PlixSpace.s4);
    const double bh = PlixSpace.s8 + PlixSpace.s1;
    return Positioned(
      left: left,
      top: r.top - bh - PlixSpace.s3,
      child: IgnorePointer(
        child: Container(
          height: bh,
          width: bw,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: cs.inverseSurface, borderRadius: BorderRadius.circular(PlixRadius.chip)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (locked) ...[
                Icon(PhosphorIconsFill.lockSimple, size: PlixIcon.sm - 4, color: cs.onInverseSurface),
                const SizedBox(width: PlixSpace.s1 + 2),
              ],
              Text(text, style: style),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotsPainter extends CustomPainter {
  const _SlotsPainter({
    required this.grid,
    required this.from,
    required this.stroke,
    required this.fill,
    required this.pointed,
    required this.pointedFill,
  });

  final _Grid grid;
  final int from;
  final Color stroke, fill, pointedFill;
  final int? pointed;

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = math.min(PlixRadius.small, grid.side / 5);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grid.side < 8 ? 0.75 : PlixC.cardBorderWidth
      ..color = stroke;
    for (var i = from; i < grid.n; i++) {
      final rr = RRect.fromRectAndRadius(grid.slot(i).deflate(line.strokeWidth / 2), Radius.circular(radius));
      if (i == pointed) {
        canvas.drawRRect(rr, Paint()..color = pointedFill);
      } else if (grid.side < 8) {
        canvas.drawRRect(rr, Paint()..color = fill); // too small for a readable outline: a quiet tile
      }
      canvas.drawRRect(rr, line);
    }
  }

  @override
  bool shouldRepaint(_SlotsPainter old) =>
      old.grid.side != grid.side || old.grid.origin != grid.origin || old.grid.n != grid.n || old.from != from || old.stroke != stroke || old.pointed != pointed || old.fill != fill;
}

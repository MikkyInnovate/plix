import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// A small picture of page [pageNumber] (from 1) for the strip. A real one draws the PDF page at low DPI.
typedef ViewerStripThumb = Widget Function(BuildContext context, int pageNumber);

/// S33 focus mode's page slider, "A · Thumbnail scrubber" (Mikky picked it, 2026-12-01; the study is
/// 09_Launch/picks/page-slider.html): a frosted strip of tiny pages along the bottom of the black reader. Drag along it
/// and the pages near the finger swell (Photos-style), the big page follows live, and a "Page 8 of 13" bubble rides
/// above the finger; letting go lands. The current page's thumb is lifted, brighter and ringed in white. A small
/// "2 / 13" at the strip's end opens the jump sheet ([onLabelTap]).
///
/// Long documents: the strip holds as many thumbs as fit (one per [minCell] dp), each standing for a run of pages, and
/// the finger still maps to a page linearly across the whole row, so every page can be reached. Magnification is
/// visual only; it never changes the mapping.
///
/// To screen readers it is one adjustable slider, "Page 2 of 13".
class ViewerPageStrip extends StatefulWidget {
  const ViewerPageStrip({
    super.key,
    required this.current,
    required this.total,
    required this.onScrub,
    this.thumb,
    this.pageAspect = 1 / 1.414,
    this.onScrubStart,
    this.onScrubEnd,
    this.onLabelTap,
  });

  /// From 1.
  final int current;
  final int total;

  /// The page under the finger (or a screen reader's step) changed: show it now (jump, don't animate).
  final ValueChanged<int> onScrub;
  final ViewerStripThumb? thumb;

  /// Width over height of a page.
  final double pageAspect;
  final VoidCallback? onScrubStart;
  final VoidCallback? onScrubEnd;

  /// The "2 / 13" label: go to a page (the jump sheet). Null: the label is just a label.
  final VoidCallback? onLabelTap;

  /// The bar (HTML `.A .strip`): 64 tall, 22 round.
  static const double height = 64;
  static const double radius = 22;

  /// The longest the strip gets (landscape, tablets), so thumbs stay a strip, not a filmstrip.
  static const double maxWidth = 600;

  /// Narrowest a thumb's cell may be; more pages than fit at this and thumbs start standing for runs of pages.
  static const double minCell = 20;

  /// Widest a cell gets (a 3-page document doesn't spread three thumbs across the screen).
  static const double maxCell = 40;

  /// A thumb at rest: 30 tall (21 wide for A4 portrait).
  static const double thumbHeight = 30;

  /// Peak magnification under the finger (1 + 1.15), and how far it reaches either side, in cells.
  static const double peak = 1.15;
  static const double reachCells = 2;

  /// The current page's thumb at rest.
  static const double restLift = 1.22;

  /// Reduce motion: no magnify field, the page under the finger just sits at this size.
  static const double reducedLift = 1.6;

  @override
  State<ViewerPageStrip> createState() => _ViewerPageStripState();
}

/// The glass of the study: `rgba(38,36,40,.56)` under a 24 px blur at saturate 1.7, a .5 px light rim and a 1 px top
/// highlight inside, a soft drop below. Increase Contrast: the same colour, opaque, no blur.
class ViewerGlass extends StatelessWidget {
  const ViewerGlass({super.key, required this.radius, this.child});

  final double radius;
  final Widget? child;

  static const Color fill = Color(0x8F262428);
  static const Color fillOpaque = Color(0xFF262428);
  static const Color rim = Color(0x29FFFFFF);
  static const Color highlight = Color(0x1AFFFFFF);
  static const BoxShadow drop = BoxShadow(color: Color(0x59000000), offset: Offset(0, 10), blurRadius: 30);

  // saturate(1.7) as a colour matrix (the CSS filter's luminance weights)
  static const double _s = 1.7;
  static const List<double> _saturate = [
    0.213 + 0.787 * _s, 0.715 - 0.715 * _s, 0.072 - 0.072 * _s, 0, 0, //
    0.213 - 0.213 * _s, 0.715 + 0.285 * _s, 0.072 - 0.072 * _s, 0, 0, //
    0.213 - 0.213 * _s, 0.715 - 0.715 * _s, 0.072 + 0.928 * _s, 0, 0, //
    0, 0, 0, 1, 0,
  ];

  @override
  Widget build(BuildContext context) {
    final hc = MediaQuery.highContrastOf(context);
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: const [drop]),
      child: ClipRRect(
        borderRadius: r,
        child: CustomPaint(
          foregroundPainter: _RimPainter(radius),
          child: hc
              ? ColoredBox(color: fillOpaque, child: child)
              : BackdropFilter(
                  filter: ui.ImageFilter.compose(
                    outer: const ColorFilter.matrix(_saturate),
                    inner: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  ),
                  child: ColoredBox(color: fill, child: child),
                ),
        ),
      ),
    );
  }
}

class _RimPainter extends CustomPainter {
  const _RimPainter(this.radius);
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    // inset 0 1px 0: a 1 px crescent along the top, inside the curve
    canvas.drawPath(
      Path.combine(PathOperation.difference, Path()..addRRect(rr), Path()..addRRect(rr.shift(const Offset(0, 1)))),
      Paint()..color = ViewerGlass.highlight,
    );
    // inset 0 0 0 .5px: the hairline rim
    canvas.drawRRect(
      rr.deflate(0.25),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = ViewerGlass.rim,
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.radius != radius;
}

class _ViewerPageStripState extends State<ViewerPageStrip> {
  /// The finger, in the thumbs row's own coordinates; null when not scrubbing.
  double? _x;

  /// The page the finger is on (shown at once in the bubble, before the pager catches up).
  int? _scrubPage;

  /// The bubble's x in the thumbs row (the last finger position; it's hidden when not scrubbing).
  double _bubbleX = 0;

  /// Thumbs row geometry from the last layout.
  _Row? _row;

  static const double _inset = PlixSpace.s5; // thumbs sit 12 in from the bar's ends

  int _pageAt(_Row row, double x) {
    final t = ((x - row.x0) / row.width).clamp(0.0, 0.999999);
    return (t * widget.total).floor() + 1;
  }

  void _down(double x) {
    final row = _row;
    if (row == null || widget.total < 2) return;
    widget.onScrubStart?.call();
    setState(() => _x = x);
    _move(x);
  }

  void _move(double x) {
    final row = _row;
    if (row == null || _x == null) return;
    final p = _pageAt(row, x);
    setState(() {
      _x = x;
      _bubbleX = x;
    });
    if (p != _scrubPage) {
      _scrubPage = p;
      if (p != widget.current) widget.onScrub(p);
    }
  }

  void _up() {
    if (_x == null) return;
    setState(() {
      _x = null;
      _scrubPage = null;
    });
    widget.onScrubEnd?.call();
  }

  void _step(int by) {
    final n = (widget.current + by).clamp(1, widget.total);
    if (n != widget.current) widget.onScrub(n);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final total = widget.total;
    final current = widget.current.clamp(1, math.max(1, total)).toInt();
    final scrubbing = _x != null;
    final shown = _scrubPage ?? current;
    final white = PlixPalette.grey0;

    final labelStyle = PlixType.labelMedium.copyWith(fontFeatures: PlixType.tabular);
    final label = Text.rich(
      TextSpan(children: [
        TextSpan(text: '$current', style: TextStyle(color: white)),
        TextSpan(text: ' / $total', style: TextStyle(color: white.withValues(alpha: 0.6))),
      ]),
      key: const Key('strip-label'),
      textScaler: scaler,
      maxLines: 1,
      style: labelStyle,
    );

    return Semantics(
      slider: true,
      label: 'Page',
      value: 'Page $current of $total',
      increasedValue: current < total ? 'Page ${current + 1} of $total' : null,
      decreasedValue: current > 1 ? 'Page ${current - 1} of $total' : null,
      hint: widget.onLabelTap != null ? 'Double tap to go to a page' : null,
      onIncrease: current < total ? () => _step(1) : null,
      onDecrease: current > 1 ? () => _step(-1) : null,
      onTap: widget.onLabelTap,
      excludeSemantics: true,
      child: SizedBox(
        height: ViewerPageStrip.height,
        child: LayoutBuilder(
            builder: (context, box) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Positioned.fill(child: ViewerGlass(radius: ViewerPageStrip.radius)),
                    Positioned.fill(
                      child: Row(
                        children: [
                          const SizedBox(width: _inset),
                          Expanded(child: _thumbs(context, reduce, current, shown)),
                          // the end: a hairline, then "2 / 13" (the jump sheet)
                          Container(width: 0.5, height: PlixSpace.s8, color: ViewerGlass.rim),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.onLabelTap,
                            child: AnimatedOpacity(
                              opacity: scrubbing ? 0.35 : 1,
                              duration: reduce ? Duration.zero : PlixDurations.short,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(PlixSpace.s5, 0, PlixSpace.s6, 0),
                                // as wide as "13 / 13" whatever the page (tabular figures), so the row never shifts mid-scrub
                                child: Center(
                                  widthFactor: 1,
                                  child: Stack(
                                    alignment: Alignment.centerRight,
                                    children: [
                                      Visibility(
                                        visible: false,
                                        maintainSize: true,
                                        maintainAnimation: true,
                                        maintainState: true,
                                        child:
                                            Text('${'0' * '$total'.length} / $total', textScaler: scaler, maxLines: 1, style: labelStyle),
                                      ),
                                      label,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // the bubble, riding above the finger (HTML: its bottom 62 above the bar's top)
                    _bubble(box.maxWidth, reduce, scaler, shown, total, scrubbing),
                  ],
                )),
      ),
    );
  }

  Widget _bubble(double barWidth, bool reduce, TextScaler scaler, int shown, int total, bool scrubbing) {
    final white = PlixPalette.grey0;
    // HTML: the bubble's centre stays 64 from the screen's edges, i.e. 52 inside the bar
    final x = (_inset + _bubbleX).clamp(52.0, math.max(52.0, barWidth - 52)).toDouble();
    final spring = reduce ? Duration.zero : PlixDurations.medium;
    return Positioned(
      left: x,
      bottom: ViewerPageStrip.height + 62,
      child: FractionalTranslation(
        translation: const Offset(-0.5, 0),
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: scrubbing ? 1 : 0,
            duration: reduce ? Duration.zero : PlixDurations.short,
            curve: PlixEasing.standard,
            child: AnimatedSlide(
              offset: scrubbing ? Offset.zero : const Offset(0, 0.2),
              duration: spring,
              curve: PlixEasing.settle,
              child: AnimatedScale(
                scale: scrubbing ? 1 : 0.9,
                duration: spring,
                curve: PlixEasing.settle,
                child: ViewerGlass(
                  radius: PlixSpace.s7,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 9, PlixSpace.s6, 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(color: PlixPalette.orchid400, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Page $shown',
                          key: const Key('strip-bubble'),
                          textScaler: scaler,
                          style: PlixType.titleLarge.copyWith(
                              color: white, fontWeight: FontWeight.w700, height: 1.2, fontFeatures: PlixType.tabular),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'of $total',
                          textScaler: scaler,
                          style: PlixType.bodyMedium.copyWith(
                              color: white.withValues(alpha: 0.6), height: 1.2, fontFeatures: PlixType.tabular),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _thumbs(BuildContext context, bool reduce, int current, int shown) {
    final total = widget.total;
    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth;
      final slots = math.max(1, math.min(total, (width / ViewerPageStrip.minCell).floor()));
      final cell = math.min(width / slots, ViewerPageStrip.maxCell);
      final rowW = cell * slots;
      final x0 = (width - rowW) / 2;
      _row = _Row(x0: x0, width: rowW);

      // thumb box: fits the page's aspect in (cell - gap) x 30
      final maxW = math.max(4.0, cell - 2.5);
      var tw = ViewerPageStrip.thumbHeight * widget.pageAspect;
      var th = ViewerPageStrip.thumbHeight;
      if (tw > maxW) {
        tw = maxW;
        th = tw / widget.pageAspect;
      }

      // slot j stands for pages floor(j·total/slots)+1 … floor((j+1)·total/slots); it shows page 1 first, the last page
      // last, evenly between (always inside its own run)
      int faceOf(int j) => slots == 1 ? 1 : (j * (total - 1) / (slots - 1)).round() + 1;
      int slotOf(int page) => ((page - 1) * slots / total).floor().clamp(0, slots - 1);

      final onSlot = slotOf(current);
      final x = _x;
      final reach = cell * ViewerPageStrip.reachCells;
      final underFinger = x == null ? -1 : slotOf(_pageAt(_row!, x));

      final items = <({int j, double s, Widget w})>[];
      for (var j = 0; j < slots; j++) {
        final c = x0 + cell * (j + 0.5);
        double s;
        if (x == null) {
          s = j == onSlot ? ViewerPageStrip.restLift : 1;
        } else if (reduce) {
          s = j == underFinger ? ViewerPageStrip.reducedLift : 1;
        } else {
          final d = (x - c) / reach;
          s = 1 + ViewerPageStrip.peak * math.max(0, 1 - d * d);
        }
        items.add((
          j: j,
          s: s,
          w: Positioned(
            key: ValueKey('slot-$j'),
            left: c - tw / 2,
            top: (ViewerPageStrip.height - th) / 2,
            width: tw,
            height: th,
            child: _Thumb(
              scale: s,
              on: j == onSlot,
              scrubbing: x != null,
              reduce: reduce,
              child: _face(context, faceOf(j), tw, th),
            ),
          ),
        ));
      }
      // bigger thumbs over smaller ones (HTML: z-index by scale)
      items.sort((a, b) => a.s == b.s ? (a.j == onSlot ? 1 : (b.j == onSlot ? -1 : 0)) : a.s.compareTo(b.s));

      return GestureDetector(
        key: const Key('strip-row'),
        behavior: HitTestBehavior.opaque,
        onHorizontalDragDown: (d) => _down(d.localPosition.dx),
        onHorizontalDragUpdate: (d) => _move(d.localPosition.dx),
        onHorizontalDragEnd: (_) => _up(),
        onHorizontalDragCancel: _up,
        child: Stack(clipBehavior: Clip.none, children: [for (final i in items) i.w]),
      );
    });
  }

  /// The page, laid out at its peak size and scaled down, so the magnified thumb is drawn from enough pixels.
  Widget _face(BuildContext context, int page, double tw, double th) {
    final k = 1 + ViewerPageStrip.peak;
    final t = widget.thumb;
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: tw * k,
        height: th * k,
        child: t == null
            ? const ColoredBox(color: PlixPalette.grey0)
            : KeyedSubtree(key: ValueKey('thumb-$page'), child: t(context, page)),
      ),
    );
  }
}

class _Row {
  const _Row({required this.x0, required this.width});
  final double x0;
  final double width;
}

/// One thumb: its paper, the swell (translate up as it grows, from 85% down its height), and the white ring when it's
/// the current page. Following a finger it eases quickly (140 ms); let go, it springs back (450 ms).
class _Thumb extends StatelessWidget {
  const _Thumb(
      {required this.scale, required this.on, required this.scrubbing, required this.reduce, required this.child});

  final double scale;
  final bool on;
  final bool scrubbing;
  final bool reduce;
  final Widget child;

  static const Duration _follow = Duration(milliseconds: 140);
  static const Duration _settle = Duration(milliseconds: 450);

  @override
  Widget build(BuildContext context) {
    final white = PlixPalette.grey0;
    final duration = reduce ? Duration.zero : (scrubbing ? _follow : _settle);
    final curve = scrubbing ? PlixEasing.standard : PlixEasing.settle;
    final fade = reduce ? Duration.zero : (scrubbing ? _follow : PlixDurations.short);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: scale),
      duration: duration,
      curve: curve,
      builder: (context, s, child) => Transform(
        alignment: const Alignment(0, 0.7),
        transform: Matrix4.translationValues(0, -(s - 1) * 14, 0)..scaleByDouble(s, s, 1, 1),
        child: child,
      ),
      child: AnimatedOpacity(
        opacity: on ? 1 : (scrubbing ? 0.8 : 0.78),
        duration: fade,
        child: AnimatedContainer(
          duration: fade,
          decoration: BoxDecoration(
            color: const Color(0xFFDDDDDD),
            borderRadius: BorderRadius.circular(PlixSpace.s2),
            boxShadow: on
                ? [
                    // painted in order: the drop, then the white ring over it
                    BoxShadow(
                      color: Colors.black.withValues(alpha: scrubbing ? 0.6 : 0.5),
                      offset: Offset(0, scrubbing ? 8 : 3),
                      blurRadius: scrubbing ? 22 : 10,
                    ),
                    BoxShadow(color: white, spreadRadius: 1.5),
                  ]
                : [BoxShadow(color: Colors.black.withValues(alpha: 0.4), offset: const Offset(0, 1), blurRadius: 3)],
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(PlixSpace.s2), child: child),
        ),
      ),
    );
  }
}

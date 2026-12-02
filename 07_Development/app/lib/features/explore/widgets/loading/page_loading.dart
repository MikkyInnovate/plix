import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'loading_kit.dart';

/// An S32 preview page while its PDF comes, in the look on trial. Paper is white in both themes (the page itself is),
/// so these are drawn in the fixed paper greys, not the theme's.
class PageLoading extends StatelessWidget {
  const PageLoading({super.key, required this.look, required this.page, this.progress});

  final LoadingLook look;

  /// From 0.
  final int page;

  /// Bytes in and bytes expected while the file downloads (C shows it); null when unknown or already here.
  final ValueListenable<(int, int)?>? progress;

  @override
  Widget build(BuildContext context) {
    // On the white light-theme screen the sheet needs its edge, or only its grey lines would show.
    final bool edge = Theme.of(context).brightness == Brightness.light;
    Widget edged(Widget w) => !edge
        ? w
        : DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(border: Border.all(color: _edge), borderRadius: BorderRadius.circular(PlixRadius.thumbnail)),
            child: w,
          );
    final Widget face = switch (look) {
      LoadingLook.a => edged(const LoadSweep(onPaper: true, child: _RuledPaper())),
      LoadingLook.b => _PeelingPaper(edge: edge),
      LoadingLook.c => edged(_CountingPaper(page: page, progress: progress)),
    };
    return Semantics(label: 'Loading page ${page + 1}', child: face);
  }
}

const Color _paper = PlixPalette.grey0;
const Color _bar = PlixPalette.grey100;
const Color _rule = PlixPalette.grey50;
const Color _edge = PlixPalette.grey200;

/// A: a page of notes in waiting: faint rules, a heading and a few lines of grey.
class _RuledPaper extends StatelessWidget {
  const _RuledPaper();

  @override
  Widget build(BuildContext context) => ColoredBox(color: _paper, child: CustomPaint(painter: const _RulePainter(), child: const SizedBox.expand()));
}

class _RulePainter extends CustomPainter {
  const _RulePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double m = size.width * 0.1, step = size.height / 20;
    final rule = Paint()
      ..color = _rule
      ..strokeWidth = 1;
    final bar = Paint()..color = _bar;
    for (double y = m + step * 2; y < size.height - m; y += step) {
      canvas.drawLine(Offset(m, y), Offset(size.width - m, y), rule);
    }
    final double h = step * 0.32, w = size.width - 2 * m;
    RRect line(double y, double f, [double hh = 0]) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(m, y - (hh > 0 ? hh : h) - 2, w * f, hh > 0 ? hh : h), Radius.circular(h / 2));
    canvas.drawRRect(line(m + step, 0.55, step * 0.5), bar); // the heading
    const widths = [0.92, 0.86, 0.95, 0.6, 0.0, 0.9, 0.82, 0.94, 0.7, 0.0, 0.88, 0.9, 0.5];
    for (var i = 0; i < widths.length; i++) {
      if (widths[i] == 0) continue;
      final double y = m + step * (3 + i);
      if (y > size.height - m) break;
      canvas.drawRRect(line(y, widths[i]), bar);
    }
  }

  @override
  bool shouldRepaint(_RulePainter old) => false;
}

/// B: the sheet is being peeled off the pad: its bottom corner lifts on the sticker settle, rests, and lifts again.
/// The lifted flap throws the sticker book's orchid shadow. Remove animations: a still dog-ear.
class _PeelingPaper extends StatefulWidget {
  const _PeelingPaper({required this.edge});
  final bool edge;

  @override
  State<_PeelingPaper> createState() => _PeelingPaperState();
}

class _PeelingPaperState extends State<_PeelingPaper> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
      _c.value = 0.3;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// 0 → 1: lift on the settle curve (0.6 s), hold, ease back down, rest.
  double get _lift {
    final double v = _c.value;
    if (MediaQuery.disableAnimationsOf(context)) return 0.4;
    if (v < 0.3) return PlixMotion.stickerSettle.curve.transform(v / 0.3);
    if (v < 0.55) return 1;
    if (v < 0.8) return 1 - Curves.easeInOut.transform((v - 0.55) / 0.25);
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => CustomPaint(
        painter: _PeelPainter(lift: _lift, shadow: px.stickerShadow, edge: widget.edge),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PeelPainter extends CustomPainter {
  const _PeelPainter({required this.lift, required this.shadow, required this.edge});
  final double lift;
  final Color shadow;
  final bool edge;

  @override
  void paint(Canvas canvas, Size size) {
    // The fold runs across the bottom-end corner; it grows from a small dog-ear to a fifth of the page width.
    final double f = size.width * (0.07 + 0.13 * lift.clamp(-0.2, 1.2));
    final corner = Offset(size.width, size.height);
    final a = Offset(size.width - f, size.height), b = Offset(size.width, size.height - f);
    final sheet = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(b.dx, b.dy)
      ..lineTo(a.dx, a.dy)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(sheet, Paint()..color = _paper);
    final stroke = Paint()
      ..color = _edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    if (edge) canvas.drawPath(sheet, stroke);
    // A few grey lines, so it reads as a page of notes, not a blank card.
    final double m = size.width * 0.1, step = size.height / 20;
    final bar = Paint()..color = _bar;
    const widths = [0.55, 0.0, 0.92, 0.86, 0.95, 0.6, 0.0, 0.9, 0.82, 0.94, 0.7];
    for (var i = 0; i < widths.length; i++) {
      if (widths[i] == 0) continue;
      final double h = i == 0 ? step * 0.5 : step * 0.32;
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(m, m + step * i, (size.width - 2 * m) * widths[i], h), Radius.circular(step * 0.16)), bar);
    }
    // The flap: the corner mirrored over the fold, lying on the page.
    final mirrored = a + b - corner;
    final flap = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(mirrored.dx, mirrored.dy)
      ..close();
    final double blur = 3 + 6 * lift.clamp(0.0, 1.0);
    canvas.drawPath(
      flap.shift(Offset(-blur * 0.4, -blur * 0.4)),
      Paint()
        ..color = shadow.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );
    canvas.drawPath(
      flap,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [PlixPalette.grey50, PlixPalette.grey0],
        ).createShader(Rect.fromPoints(mirrored, corner)),
    );
    if (edge) canvas.drawPath(flap, stroke);
  }

  @override
  bool shouldRepaint(_PeelPainter old) => old.lift != lift || old.shadow != shadow || old.edge != edge;
}

/// C: plain paper with the real download on it: how much of the file is here, on a hairline at the foot of the page.
/// Unknown size, or already here and being drawn: the hairline glides.
class _CountingPaper extends StatelessWidget {
  const _CountingPaper({required this.page, this.progress});

  final int page;
  final ValueListenable<(int, int)?>? progress;

  static String _mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final style = PlixType.bodySmall.copyWith(color: PlixPalette.grey500, fontFeatures: PlixType.tabular);
    Widget foot((int, int)? p) {
      final bool known = p != null && p.$2 > 0 && p.$1 < p.$2;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(known ? '${_mb(p.$1)} of ${_mb(p.$2)} MB' : 'Page ${page + 1}', style: style),
          const SizedBox(height: PlixSpace.s3),
          LayoutBuilder(
            builder: (context, box) => InlineGlide(
              width: math.min(box.maxWidth, PlixSpace.s14 + PlixSpace.s9),
              value: known ? p.$1 / p.$2 : null,
              color: PlixPalette.grey500,
              track: _bar,
            ),
          ),
        ],
      );
    }

    final p = progress;
    return ColoredBox(
      color: _paper,
      child: Align(
        alignment: const Alignment(0, 0.82),
        child: p == null ? foot(null) : ValueListenableBuilder<(int, int)?>(valueListenable: p, builder: (context, v, _) => foot(v)),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// The tutorial's props, drawn in the picks file's px (a 310 x 330 stage, scaled to the phone as one piece).

/// A believable scanned page, like `_shared/pages.js` in the picks: handwritten notes on ruled paper, or a printed
/// past-question sheet. Drawn on a 210 x 297 sheet and cropped to fill the box (SVG `slice`).
class TutorialPage extends StatelessWidget {
  const TutorialPage({super.key, this.exam = false, this.seed = 1, this.black = false, this.inkWidth = 1.3, this.radius = 5});

  final bool exam;
  final int seed;

  /// Black pen (chemistry pages in the picks); otherwise blue.
  final bool black;
  final double inkWidth;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CustomPaint(painter: _PagePainter(exam: exam, seed: seed, black: black, inkWidth: inkWidth), child: const SizedBox.expand()),
      );
}

class _PagePainter extends CustomPainter {
  _PagePainter({required this.exam, required this.seed, required this.black, required this.inkWidth});

  final bool exam;
  final int seed;
  final bool black;
  final double inkWidth;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 210.0, h = 297.0;
    final k = math.max(size.width / w, size.height / h);
    canvas.save();
    canvas.translate((size.width - w * k) / 2, (size.height - h * k) / 2);
    canvas.scale(k);
    exam ? _exam(canvas) : _notes(canvas);
    canvas.restore();
  }

  void _notes(Canvas canvas) {
    final r = math.Random(seed * 31 + 7);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 210, 297), Paint()..color = PlixPalette.grey0);
    final rule = Paint()
      ..color = PlixTagColors.sky.bg
      ..strokeWidth = 0.4;
    for (var y = 26.0; y < 290; y += 8.2) {
      canvas.drawLine(Offset(0, y), Offset(210, y), rule);
    }
    canvas.drawLine(
        const Offset(25, 0),
        const Offset(25, 297),
        Paint()
          ..color = PlixTagColors.coral.bg.withValues(alpha: 0.75)
          ..strokeWidth = 0.5);
    final ink = Paint()
      ..color = black ? PlixPalette.grey900 : PlixTagColors.night.bg
      ..style = PaintingStyle.stroke
      ..strokeWidth = inkWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final hl = Paint()
      ..color = PlixTagColors.butter.bg.withValues(alpha: 0.7)
      ..strokeWidth = 6.4;
    final path = Path();
    // the course code and date at the top
    _scribble(path, r, 30, 20, 30 + 26, 1.4);
    _scribble(path, r, 160, 20, 160 + 30, 1.3);
    var y = 26 + 8.2 - 1.6;
    var row = 0;
    while (y < 288) {
      if (row == 0 || (r.nextDouble() < 0.12 && y < 250)) {
        // a heading, underlined
        final end = 30 + 60 + r.nextDouble() * 60;
        _scribble(path, r, 30, y, end, 2.0);
        path
          ..moveTo(30, y + 2)
          ..lineTo(end, y + 2.4);
        y += 8.2 * 2;
        row += 2;
        continue;
      }
      if (r.nextDouble() < 0.1) {
        y += 8.2;
        row++;
        continue;
      }
      final indent = 30 + (r.nextDouble() < 0.3 ? 8.0 : 0.0);
      final end = math.min(196.0, indent + 70 + r.nextDouble() * 100);
      if (r.nextDouble() < 0.1) canvas.drawLine(Offset(indent - 1, y - 2), Offset(math.min(end + 1, 200), y - 2), hl);
      _scribble(path, r, indent, y, end, 1.6);
      y += 8.2;
      row++;
    }
    canvas.drawPath(path, ink);
  }

  /// Joined-up "words" along a ruled line: small loops that read as handwriting at thumbnail size.
  static void _scribble(Path p, math.Random r, double x0, double y, double x1, double amp) {
    var x = x0;
    while (x < x1 - 4) {
      final word = math.min(x1 - x, 8 + r.nextDouble() * 18);
      p.moveTo(x, y);
      var px = x;
      var up = true;
      while (px < x + word) {
        final step = 1.1 + r.nextDouble() * 0.9;
        final top = y - amp * (0.6 + r.nextDouble() * (r.nextDouble() < 0.15 ? 1.8 : 0.8));
        p.quadraticBezierTo(px + step / 2, up ? top : y + 0.3, px + step, y - amp * 0.2);
        px += step;
        up = !up;
      }
      x += word + 2.4 + r.nextDouble() * 2;
    }
  }

  void _exam(Canvas canvas) {
    final r = math.Random(seed * 17 + 3);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 210, 297), Paint()..color = Color.lerp(PlixPalette.grey0, PlixTagColors.sand.bg, 0.09)!);
    canvas.drawRect(const Rect.fromLTWH(203, 0, 7, 297), Paint()..color = PlixPalette.grey400.withValues(alpha: 0.3));
    canvas.drawLine(
        const Offset(10, 8),
        const Offset(19, 5),
        Paint()
          ..color = PlixPalette.grey500
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round);
    final print = Paint()..color = PlixPalette.grey900.withValues(alpha: 0.78);
    void bar(double x, double y, double w, double hgt) => canvas.drawRect(Rect.fromLTWH(x, y - hgt, w, hgt), print);
    var y = 22.0;
    bar(105 - 50, y, 100, 4.6); // the university
    y += 8;
    bar(105 - 36, y, 72, 3.2);
    y += 6.4;
    bar(105 - 14, y, 28, 3.4);
    y += 6.4;
    bar(105 - 56, y, 112, 2.8);
    y += 6;
    bar(105 - 50, y, 100, 2.6);
    y += 4;
    canvas.drawLine(
        Offset(18, y),
        Offset(192, y),
        Paint()
          ..color = PlixPalette.grey700
          ..strokeWidth = 0.45);
    y += 10;
    while (y < 270) {
      final lines = 1 + r.nextInt(3);
      for (var i = 0; i < lines && y < 270; i++) {
        final x = i == 0 ? 18.0 : 22.0;
        bar(x, y, (i == lines - 1 ? 60 + r.nextDouble() * 100 : 170.0) - (x - 18), 2.8);
        y += 5.6;
      }
      if (r.nextDouble() < 0.45) {
        for (var i = 0; i < 2 && y < 270; i++) {
          bar(26, y, 80 + r.nextDouble() * 80, 2.6);
          y += 5.4;
        }
      }
      y += 4.6;
    }
    bar(92, 290, 26, 2.4);
  }

  @override
  bool shouldRepaint(_PagePainter old) => old.seed != seed || old.exam != exam || old.black != black || old.inkWidth != inkWidth;
}

/// The die-cut sticker edge the 05b art has: a white cut and an offset Orchid shadow (`.pgs`, `.mph`, `.lock`).
List<BoxShadow> stickerCut(PlixTheme px, {double cut = 5, Offset offset = const Offset(6, 8)}) => [
      BoxShadow(color: px.stickerShadow, offset: offset, spreadRadius: cut),
      BoxShadow(color: px.stickerCut, spreadRadius: cut),
    ];

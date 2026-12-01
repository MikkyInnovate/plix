// Renders for Edit page (crop mid-drag with the loupe, and the Filter tab). Not part of the normal run.
//   flutter test test/parity/edit_page_shots.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/capture/adjust_edges_screen.dart';
import 'package:plix/ui/plix_app_theme.dart';

import 'parity_harness.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-shots');

/// A phone photo of a page of notes on a desk: warm, slightly yellowed paper, a little skewed.
Future<ui.Image> _photo() async {
  const w = 900.0, h = 1200.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF5B4A3C));
  final paper = [const Offset(96, 70), const Offset(832, 118), const Offset(858, 1146), const Offset(58, 1104)];
  c.drawPath(Path()..addPolygon(paper, true), Paint()..color = const Color(0xFFEDE3C6));
  final rnd = math.Random(4);
  Offset at(double u, double v) {
    final top = Offset.lerp(paper[0], paper[1], u)!, bottom = Offset.lerp(paper[3], paper[2], u)!;
    return Offset.lerp(top, bottom, v)!;
  }

  final rule = Paint()
    ..color = const Color(0xFF9FB4D0)
    ..strokeWidth = 2;
  for (var v = 0.08; v < 0.97; v += 0.045) {
    c.drawLine(at(0.04, v), at(0.96, v), rule);
  }
  final ink = Paint()
    ..color = const Color(0xFF1F2A55)
    ..strokeWidth = 3.2
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  for (var v = 0.115; v < 0.9; v += 0.045) {
    var u = 0.08 + rnd.nextDouble() * 0.04;
    final end = 0.55 + rnd.nextDouble() * 0.38;
    while (u < end) {
      final word = 0.03 + rnd.nextDouble() * 0.08;
      final p = Path()..moveTo(at(u, v).dx, at(u, v).dy);
      for (var k = u; k < u + word; k += 0.006) {
        final q = at(k, v - 0.012 * (rnd.nextDouble()));
        p.lineTo(q.dx, q.dy);
      }
      c.drawPath(p, ink);
      u += word + 0.02;
    }
  }
  c.drawCircle(at(0.86, 0.06), 18, Paint()..color = const Color(0xFFC0392B)); // a red margin mark (shows colour)
  return rec.endRecording().toImage(w.toInt(), h.toInt());
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadPlixFonts();
  });

  for (final dark in [false, true]) {
    final theme = dark ? 'dark' : 'light';
    testWidgets('edit page $theme', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      final image = (await t.runAsync(_photo))!;
      final thumb = (await t.runAsync(() async {
        final r = ui.PictureRecorder();
        Canvas(r).drawImageRect(image, const Rect.fromLTWH(0, 0, 900, 1200), const Rect.fromLTWH(0, 0, 180, 240), Paint()..filterQuality = FilterQuality.medium);
        return r.endRecording().toImage(180, 240);
      }))!;
      await t.pumpWidget(RepaintBoundary(
        key: const Key('shot'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: plixAppTheme(dark ? Brightness.dark : Brightness.light),
          home: EditPageScreen(imagePath: '/x.jpg', outputPath: '/y.jpg', image: image, thumb: thumb),
        ),
      ));
      await settleReal(t, 4);
      final s = t.state<EditPageScreenState>(find.byType(EditPageScreen));
      final r = s.pageRect;
      final origin = s.handleGlobal(0);
      Offset screen(double x, double y) => origin + Offset(x / 900 * r.width, y / 1200 * r.height);

      await shoot(t, '$_out/edit-$theme-0-open.png');

      // Top-left onto the paper's corner, then hold bottom-right part-way: loupe up.
      final a = await t.startGesture(s.handleGlobal(0));
      await a.moveTo(screen(40, 30));
      await a.moveTo(screen(96, 70));
      await a.up();
      await t.pump();
      for (final (h, x, y) in [(1, 832.0, 118.0), (3, 58.0, 1104.0)]) {
        final g = await t.startGesture(s.handleGlobal(h));
        await g.moveTo(Offset.lerp(s.handleGlobal(h), screen(x, y), 0.5)!);
        await g.moveTo(screen(x, y));
        await g.up();
        await t.pump();
      }
      final g = await t.startGesture(s.handleGlobal(2));
      await g.moveTo(Offset.lerp(s.handleGlobal(2), screen(858, 1146), 0.5)!);
      await g.moveTo(screen(845, 1130));
      await t.pump();
      await t.pump(const Duration(milliseconds: 250));
      await shoot(t, '$_out/edit-$theme-1-drag-loupe.png');
      await g.moveTo(screen(858, 1146));
      await g.up();
      await t.pump();

      await t.tap(find.text('Filter'));
      await settleReal(t, 3);
      await shoot(t, '$_out/edit-$theme-2-filter.png');
      await t.tap(find.bySemanticsLabel('Bright filter'));
      await t.pump();
      await shoot(t, '$_out/edit-$theme-3-bright.png');

      // Adjust: warmer paper cooled to white, more contrast, and Shadows held mid-drag (its number and Orchid thumb).
      await t.tap(find.text('Adjust'));
      await settleReal(t, 2);
      for (final (name, dx) in [('Warmth', -70.0), ('Contrast', 45.0)]) {
        final d = await t.startGesture(t.getCenter(find.byKey(ValueKey('slider-$name'))));
        await d.moveBy(Offset(dx / 2, 0));
        await d.moveBy(Offset(dx / 2, 0));
        await d.up();
        await t.pump();
      }
      final hold = await t.startGesture(t.getCenter(find.byKey(const ValueKey('slider-Shadows'))));
      await hold.moveBy(const Offset(25, 0));
      await hold.moveBy(const Offset(25, 0));
      await settleReal(t, 6);
      await shoot(t, '$_out/edit-$theme-4-adjust-drag.png');
      await hold.up();
      await t.pump();

      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      expect(Directory(_out).existsSync(), isTrue);
    });
  }
}

import 'dart:io';
import 'dart:ui' as ui;


import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:plix/core/services/page_edit.dart';
import 'package:plix/features/capture/adjust_edges_screen.dart';

/// Packed RGB, [w] × [h], one colour per quadrant: tl red, tr green, br blue, bl white.
Uint8List _quadrants(int w, int h) {
  final out = Uint8List(w * h * 3);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final left = x < w / 2, top = y < h / 2;
      final c = top ? (left ? [255, 0, 0] : [0, 255, 0]) : (left ? [255, 255, 255] : [0, 0, 255]);
      out.setAll((y * w + x) * 3, c);
    }
  }
  return out;
}

List<int> _px(Uint8List rgb, int w, int x, int y) => rgb.sublist((y * w + x) * 3, (y * w + x) * 3 + 3);

void main() {
  group('PageQuad', () {
    test('a quarter turn relabels the corners clockwise and four come back round', () {
      final q = PageQuad.full.rotatedCw();
      expect(q.tl, const Offset(0, 1), reason: 'the photo’s bottom-left is now shown top-left');
      expect(q.tr, const Offset(0, 0));
      expect(q.turns, 1);
      expect(PageQuad.fullTurned(2).turns, 2);
      expect(PageQuad.fullTurned(4), PageQuad.full);
      expect(q.isFullPage, isTrue);
      expect(q.isIdentity, isFalse);
    });

    test('convexity rejects a bow-tie and a dent', () {
      expect(PageQuad.isConvex(PageQuad.full.points), isTrue);
      expect(PageQuad.isConvex(const [Offset(0, 0), Offset(1, 1), Offset(1, 0), Offset(0, 1)]), isFalse);
      expect(PageQuad.isConvex(const [Offset(0, 0), Offset(1, 0), Offset(0.4, 0.4), Offset(0, 1)]), isFalse);
    });
  });

  group('warp math', () {
    test('output size: longer of each pair of sides, turned with the quad, long side capped at 3000', () {
      expect(PageEditor.outputSize(PageQuad.full, const Size(1200, 1600)), (1200, 1600));
      expect(PageEditor.outputSize(PageQuad.full.rotatedCw(), const Size(1200, 1600)), (1600, 1200));
      expect(PageEditor.outputSize(PageQuad.full, const Size(3000, 4500)), (2000, 3000));
      // a trapezoid: top 50 % wide, bottom full → width is the bottom
      const trap = PageQuad(Offset(0.25, 0), Offset(0.75, 0), Offset(1, 1), Offset(0, 1));
      expect(PageEditor.outputSize(trap, const Size(1000, 1000)).$1, 1000);
    });

    test('the homography lands each corner exactly', () {
      const from = [Offset(0, 0), Offset(99, 0), Offset(99, 199), Offset(0, 199)];
      const to = [Offset(10, 20), Offset(300, 5), Offset(320, 400), Offset(0, 380)];
      final m = PageEditor.homography(from, to);
      for (var i = 0; i < 4; i++) {
        final p = PageEditor.project(m, from[i]);
        expect((p - to[i]).distance, lessThan(1e-6));
      }
    });

    test('it is perspective, not bilinear: the centre of the page is where the diagonals cross', () {
      const quad = [Offset(30, 0), Offset(70, 0), Offset(100, 100), Offset(0, 100)];
      final m = PageEditor.homography(const [Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1)], quad);
      final c = PageEditor.project(m, const Offset(0.5, 0.5));
      // Diagonals (30,0)-(100,100) and (70,0)-(0,100) cross at y = 100 * 30/(30+... ) → solve: x=50 by symmetry
      // and y where 30 + 70t = 50 → t = 2/7 → y ≈ 28.57 (a bilinear map would put it at y = 50).
      expect(c.dx, closeTo(50, 1e-6));
      expect(c.dy, closeTo(100 * 2 / 7, 1e-6));
    });

    test('corner order: tl goes top-left, and a turned quad comes out turned', () {
      const w = 40, h = 60;
      final src = _quadrants(w, h);
      final same = PageEditor.warpRgb(src, w, h, PageQuad.full, w, h);
      expect(_px(same, w, 0, 0), [255, 0, 0]);
      expect(_px(same, w, w - 1, 0), [0, 255, 0]);
      expect(_px(same, w, w - 1, h - 1), [0, 0, 255]);
      expect(_px(same, w, 0, h - 1), [255, 255, 255]);

      final turned = PageEditor.warpRgb(src, w, h, PageQuad.full.rotatedCw(), h, w);
      expect(_px(turned, h, 0, 0), [255, 255, 255], reason: 'bottom-left comes up to top-left');
      expect(_px(turned, h, h - 1, 0), [255, 0, 0]);
      expect(_px(turned, h, h - 1, w - 1), [0, 255, 0]);
      expect(_px(turned, h, 0, w - 1), [0, 0, 255]);
    });

    test('a crop keeps only its corner of the page', () {
      const w = 40, h = 40;
      final out = PageEditor.warpRgb(_quadrants(w, h), w, h, const PageQuad(Offset(0.55, 0.55), Offset(1, 0.55), Offset(1, 1), Offset(0.55, 1)), 10, 10);
      for (var i = 0; i < out.length; i += 3) {
        expect(out.sublist(i, i + 3), [0, 0, 255]);
      }
    });
  });

  group('filters', () {
    test('Text is Text mode: luma, then contrast 1.25 about the middle', () {
      final px = Uint8List.fromList([200, 200, 200, 255, 0, 0]);
      PageEditor.applyFilter(px, PageEditor.matrix(PageFilter.text));
      expect(px[0], ((200 - 127.5) * 1.25 + 127.5).round());
      expect(px[3], px[4]);
      expect(px[3], ((255 * PageEditor.lumaR - 127.5) * 1.25 + 127.5).round());
    });

    test('Bright stretches yellowed paper to white and keeps ink dark', () {
      final page = Uint8List(100 * 3);
      for (var i = 0; i < 100; i++) {
        final ink = i % 10 == 0;
        page.setAll(i * 3, ink ? [40, 38, 30] : [225, 215, 170]);
      }
      final levels = PageEditor.brightLevels(page, 3);
      final out = Uint8List.fromList(page);
      PageEditor.applyFilter(out, PageEditor.matrix(PageFilter.bright, levels: levels));
      expect(out.sublist(3, 6), [255, 255, 255]);
      expect(out.sublist(0, 3), [0, 0, 0]);
    });

    test('apply: crop, turn and filter in one pass, written as a JPEG', () async {
      final dir = Directory.systemTemp.createTempSync('page_edit');
      addTearDown(() => dir.deleteSync(recursive: true));
      final src = '${dir.path}/in.jpg';
      File(src).writeAsBytesSync(img.encodeJpg(img.Image.fromBytes(width: 400, height: 600, bytes: _quadrants(400, 600).buffer, numChannels: 3), quality: 95));
      final (w, h) = PageEditor.applySync(
        src: src,
        dst: '${dir.path}/out.jpg',
        edit: PageEdit(quad: PageQuad.full.rotatedCw(), filter: PageFilter.greyscale),
      );
      expect((w, h), (600, 400));
      final out = img.decodeJpg(File('${dir.path}/out.jpg').readAsBytesSync())!;
      expect((out.width, out.height), (600, 400));
      final p = out.getPixel(20, 20);
      expect((p.r - p.g).abs() + (p.g - p.b).abs(), lessThan(6), reason: 'greyscale');
      expect(p.r, greaterThan(200), reason: 'the white quadrant came round to the top-left');
    });
  });

  group('adjustments', () {
    test('neutral changes nothing; each curve does its one job', () {
      final px = Uint8List.fromList([100, 100, 100, 20, 20, 20, 230, 230, 230]);
      PageEditor.applyAdjust(px, 3, 1, PageAdjust.neutral);
      expect(px, [100, 100, 100, 20, 20, 20, 230, 230, 230]);

      final bright = Uint8List.fromList([100, 100, 100]);
      PageEditor.applyAdjust(bright, 1, 1, PageAdjust.neutral.withValue(PageAdjustment.brightness, 1));
      expect(bright[0], 160);

      final cool = Uint8List.fromList([200, 200, 150]);
      PageEditor.applyAdjust(cool, 1, 1, PageAdjust.neutral.withValue(PageAdjustment.warmth, -1));
      expect(cool, [170, 200, 180], reason: 'cooler: yellowed paper towards white');

      final shadows = Uint8List.fromList([20, 20, 20, 240, 240, 240]);
      PageEditor.applyAdjust(shadows, 2, 1, PageAdjust.neutral.withValue(PageAdjustment.shadows, 1));
      expect(shadows[0] - 20, greaterThan(50), reason: 'dark scan shadows lift a lot');
      expect(shadows[3] - 240, lessThan(2), reason: 'white paper barely moves');

      final flat = Uint8List.fromList([100, 100, 100, 150, 150, 150]);
      PageEditor.applyAdjust(flat, 2, 1, PageAdjust.neutral.withValue(PageAdjustment.contrast, 1));
      expect(flat[3] - flat[0], greaterThan(80));
    });

    test('sharpness widens an edge; softening narrows it', () {
      // three rows of the same edge; the middle row is checked
      Uint8List edge() => Uint8List.fromList([for (var y = 0; y < 3; y++) for (var x = 0; x < 8; x++) ...List.filled(3, x < 4 ? 60 : 200)]);
      final sharp = edge();
      PageEditor.applyAdjust(sharp, 8, 3, PageAdjust.neutral.withValue(PageAdjustment.sharpness, 1));
      expect(sharp[(8 + 3) * 3], lessThan(60));
      expect(sharp[(8 + 4) * 3], greaterThan(200));
      final soft = edge();
      PageEditor.applyAdjust(soft, 8, 3, PageAdjust.neutral.withValue(PageAdjustment.sharpness, -1));
      expect(soft[(8 + 3) * 3], greaterThan(60));
      expect(soft[(8 + 4) * 3], lessThan(200));
    });

    test('order on Done: crop, turn, filter, then adjustments (warmth after Greyscale keeps its tint)', () {
      final dir = Directory.systemTemp.createTempSync('page_adjust');
      addTearDown(() => dir.deleteSync(recursive: true));
      final src = '${dir.path}/in.jpg';
      File(src).writeAsBytesSync(img.encodeJpg(img.Image(width: 60, height: 80)..clear(img.ColorRgb8(180, 180, 180)), quality: 95));
      PageEditor.applySync(
        src: src,
        dst: '${dir.path}/out.jpg',
        edit: PageEdit(filter: PageFilter.greyscale, adjust: PageAdjust.neutral.withValue(PageAdjustment.warmth, 1)),
      );
      final p = img.decodeJpg(File('${dir.path}/out.jpg').readAsBytesSync())!.getPixel(30, 40);
      expect(p.r - p.b, greaterThan(40), reason: 'the filter ran first, then warmth tinted it');
    });
  });

  group('Edit page', () {
    late ui.Image image;

    Future<EditPageScreenState> pump(WidgetTester t, {PageEditApply? apply, ValueChanged<EditedPage?>? popped}) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      image = (await t.runAsync(() => createTestImage(width: 300, height: 400)))!;
      await t.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  final r = await Navigator.of(context).push<EditedPage>(MaterialPageRoute(
                    builder: (_) => EditPageScreen(imagePath: '/nope.jpg', outputPath: '/out.jpg', image: image, apply: apply),
                  ));
                  popped?.call(r);
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      return t.state<EditPageScreenState>(find.byType(EditPageScreen));
    }

    testWidgets('drag a corner: the loupe follows, Orchid only while held, and the quad moves', (t) async {
      final haptics = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add('${call.arguments}');
        return null;
      });
      final s = await pump(t);
      expect(s.quad, PageQuad.full, reason: 'the scanner already cropped: it opens on the whole page');
      final rect = s.pageRect;

      final g = await t.startGesture(s.handleGlobal(0));
      await g.moveBy(const Offset(20, 0));
      await g.moveBy(const Offset(20, 40));
      await t.pump();
      expect(s.activeHandle, 0);
      final painter = t.widget<CustomPaint>(find.descendant(of: find.byType(EditPageScreen), matching: find.byType(CustomPaint)).last).painter! as EditPagePainter;
      expect(painter.loupeAt, isNotNull, reason: 'the loupe shows while a corner is held');
      expect((painter.loupeCenter! - painter.loupeAt!).distance, greaterThan(painter.loupeRadius), reason: 'clear of the finger (under it here: no room above a top corner)');
      expect(s.quad.tl.dx, closeTo(40 / rect.width, 0.01));
      expect(s.quad.tl.dy, closeTo(40 / rect.height, 0.01));

      haptics.clear();
      await g.moveBy(const Offset(-35, -35)); // within 12 dp of both page edges
      await t.pump();
      expect(s.quad.tl, const Offset(0, 0), reason: 'snaps onto the page edge');
      expect(haptics, contains('HapticFeedbackType.selectionClick'), reason: 'a tick when it lands');
      await g.up();
      await t.pump();
      expect(s.activeHandle, isNull);

      // An edge grip moves the whole edge.
      final top = await t.startGesture(s.handleGlobal(4));
      await top.moveBy(const Offset(0, 30));
      await top.moveBy(const Offset(0, 30));
      await top.up();
      await t.pump();
      expect(s.quad.tl.dy, closeTo(60 / rect.height, 0.01));
      expect(s.quad.tr.dy, closeTo(60 / rect.height, 0.01));
      expect(s.quad.bl, const Offset(0, 1));

      // Folding it over itself is refused.
      final fold = await t.startGesture(s.handleGlobal(0));
      await fold.moveBy(Offset(rect.width * 1.2, rect.height * 1.2));
      await fold.up();
      await t.pump();
      expect(PageQuad.isConvex(s.quad.points), isTrue);
    });

    testWidgets('Reset, Rotate, a filter and Done hand back one edit', (t) async {
      PageEdit? ran;
      EditedPage? result;
      final s = await pump(t, apply: (src, dst, e) async => ran = e, popped: (r) => result = r);

      final g = await t.startGesture(s.handleGlobal(2));
      await g.moveBy(const Offset(-30, 0));
      await g.moveBy(const Offset(-30, -50));
      await g.up();
      await t.pump();
      expect(s.quad.isFullPage, isFalse);
      await t.tap(find.text('Reset'));
      await t.pump();
      expect(s.quad, PageQuad.full);

      await t.tap(find.text('Rotate'));
      await t.pump();
      expect(s.turns, 1);
      expect(s.quad.tl, const Offset(0, 1));

      await t.tap(find.text('Filter'));
      await t.pumpAndSettle();
      expect(find.bySemanticsLabel('Original filter'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Text filter'));
      await t.pump();
      expect(s.filter, PageFilter.text);

      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(ran?.filter, PageFilter.text);
      expect(ran?.quad.turns, 1);
      expect(result?.path, '/out.jpg');
    });

    testWidgets('screen readers: each corner moves with named nudges', (t) async {
      final semantics = t.ensureSemantics();
      final s = await pump(t);
      final node = t.getSemantics(find.bySemanticsLabel('Top-left corner'));
      final data = node.getSemanticsData();
      final labels = {for (final id in data.customSemanticsActionIds!) CustomSemanticsAction.getAction(id)!.label: id};
      expect(labels.keys, containsAll(['Move top-left corner left', 'Move top-left corner right', 'Move top-left corner up', 'Move top-left corner down']));
      node.owner!.performAction(node.id, SemanticsAction.customAction, labels['Move top-left corner down']);
      await t.pump();
      expect(s.quad.tl.dy, greaterThan(0));
      expect(s.quad.tl.dx, 0);
      expect(find.bySemanticsLabel('Top edge'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('Adjust: drag a slider off 0 and back (tick on the detent), double tap and Reset all put it back', (t) async {
      final haptics = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add('${call.arguments}');
        return null;
      });
      PageEdit? ran;
      final s = await pump(t, apply: (a, b, e) async => ran = e);
      await t.tap(find.text('Adjust'));
      await t.pumpAndSettle();
      expect(find.text('Sharpness'), findsOneWidget);
      expect(find.text('Shadows'), findsOneWidget);

      final track = find.byKey(const ValueKey('slider-Contrast'));
      final mid = t.getCenter(track);
      final g = await t.startGesture(mid);
      await g.moveBy(const Offset(30, 0));
      await g.moveBy(const Offset(30, 0));
      await t.pump();
      expect(s.adjust[PageAdjustment.contrast], greaterThan(0.1));
      expect(find.text('+${(s.adjust[PageAdjustment.contrast] * 100).round()}'), findsOneWidget, reason: 'the number shows while dragging');
      haptics.clear();
      await g.moveTo(mid + const Offset(2, 0)); // inside the detent
      await t.pump();
      expect(s.adjust[PageAdjustment.contrast], 0);
      expect(haptics, contains('HapticFeedbackType.selectionClick'));
      await g.moveTo(mid + const Offset(-50, 0));
      await g.up();
      await t.pump();
      expect(s.adjust[PageAdjustment.contrast], lessThan(0));

      await t.tap(track);
      await t.pump(const Duration(milliseconds: 50));
      await t.tap(track);
      await t.pumpAndSettle();
      expect(s.adjust[PageAdjustment.contrast], 0, reason: 'double tap resets');

      final b = await t.startGesture(t.getCenter(find.byKey(const ValueKey('slider-Warmth'))));
      await b.moveBy(const Offset(-30, 0));
      await b.moveBy(const Offset(-30, 0));
      await b.up();
      await t.pump();
      expect(s.adjust[PageAdjustment.warmth], lessThan(0));
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(ran?.adjust[PageAdjustment.warmth], lessThan(0), reason: 'Done carries the adjustments');
    });

    testWidgets('Adjust: Reset all, and each slider is adjustable for screen readers', (t) async {
      final semantics = t.ensureSemantics();
      final s = await pump(t);
      await t.tap(find.text('Adjust'));
      await t.pumpAndSettle();
      final node = t.getSemantics(find.bySemanticsLabel('Brightness'));
      expect(node.getSemanticsData().hasAction(SemanticsAction.increase), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await t.pump();
      expect(s.adjust[PageAdjustment.brightness], closeTo(0.1, 1e-9));
      await t.tap(find.text('Reset all'));
      await t.pump();
      expect(s.adjust.isNeutral, isTrue);
      semantics.dispose();
    });

    testWidgets('nothing changed: Done hands back the picture itself, no write', (t) async {
      var writes = 0;
      EditedPage? result;
      await pump(t, apply: (a, b, c) async => writes++, popped: (r) => result = r);
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(writes, 0);
      expect(result?.path, '/nope.jpg');
      expect(result?.edit.isNone, isTrue);
    });
  });
}

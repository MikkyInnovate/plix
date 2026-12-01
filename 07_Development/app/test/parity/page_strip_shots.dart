// Renders of S33 focus mode's page strip (Mikky's pick "A · Thumbnail scrubber", 09_Launch/picks/page-slider.html), at
// rest and mid-scrub, 390 x 844 at 3x (and one landscape, one long document), with stub lined-paper pages in place of
// PDFium. Not part of the normal run (no _test suffix).
//   flutter test test/parity/page_strip_shots.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/explore/widgets/viewer_focus_pages.dart';
import 'package:plix/ui/ios_type_scale.dart';
import 'package:plix/ui/plix_app_theme.dart';

import 'parity_harness.dart' show loadPlixFonts;

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-strip');
const double _dpr = 3;

/// A stand-in page like the study's: cream lined paper, a red margin, ink lines of varying length, a number.
Widget _paper(BuildContext context, int n) => LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      final h = box.maxHeight;
      return CustomPaint(size: Size(w, h), painter: _PaperPainter(n));
    });

class _PaperPainter extends CustomPainter {
  const _PaperPainter(this.n);
  final int n;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 585;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFF2EAD6));
    final rule = Paint()
      ..color = const Color(0x808FA6CC)
      ..strokeWidth = 1 * k;
    for (var y = 92.0; y < 820; y += 27) {
      canvas.drawLine(Offset(0, y * k), Offset(size.width, y * k), rule);
    }
    canvas.drawLine(Offset(58 * k, 0), Offset(58 * k, size.height), Paint()
      ..color = const Color(0x8CD98A8A)
      ..strokeWidth = 1.2 * k);
    final ink = Paint()
      ..color = const Color(0x6B23306A)
      ..strokeWidth = 5 * k
      ..strokeCap = StrokeCap.round;
    var seed = n * 7919 + 13;
    double r() {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return seed / 0x7fffffff;
    }

    canvas.drawLine(Offset(150 * k, 112 * k), Offset((220 + r() * 160) * k, 112 * k), ink..strokeWidth = 8 * k);
    ink.strokeWidth = 5 * k;
    for (var row = 2; row < 26; row++) {
      if (r() < 0.12) continue;
      final y = (92 + 27 * (row + 1) - 8) * k;
      final x0 = (r() < 0.2 ? 100 : 72) * k;
      final x1 = (r() < 0.2 ? 160 + r() * 260 : 520 + r() * 40) * k;
      canvas.drawLine(Offset(x0, y), Offset(x1, y), ink);
    }
    final tp = TextPainter(
      text: TextSpan(text: '$n', style: TextStyle(fontSize: 26 * k, color: const Color(0xBF23306A))),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(520 * k - tp.width / 2, 790 * k));
    tp.dispose();
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.n != n;
}

Future<void> _pump(WidgetTester t, {required int count, required int page, Size size = const Size(390, 844), bool landscape = false}) async {
  t.view.devicePixelRatio = _dpr;
  t.view.physicalSize = size * _dpr;
  final pad = landscape
      ? const FakeViewPadding(left: 47 * _dpr, right: 47 * _dpr, bottom: 21 * _dpr)
      : const FakeViewPadding(top: 47 * _dpr, bottom: 34 * _dpr);
  t.view.padding = pad;
  t.view.viewPadding = pad;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: const Key('shot'),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: plixAppTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const IosTypeScaler(TextScaler.noScaling)),
        child: child!,
      ),
      home: Scaffold(
        body: ViewerFocusPages(
          pageCount: count,
          initialPage: page,
          pageAspect: 585 / 836,
          thumbBuilder: _paper,
          onJump: (c) async => null,
          pageBuilder: (context, n, boost) => AspectRatio(aspectRatio: 585 / 836, child: _paper(context, n)),
        ),
      ),
    ),
  ));
  await t.pumpAndSettle();
}

Future<void> _shoot(WidgetTester t, String name) async {
  debugDisableShadows = false;
  void repaint(Element e) {
    e.renderObject?.markNeedsPaint();
    e.visitChildren(repaint);
  }

  repaint(find.byKey(const Key('shot')).evaluate().single);
  await t.pump();
  final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: _dpr);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

Future<void> _scrubTo(WidgetTester t, double fraction, Future<void> Function() then) async {
  final row = t.getRect(find.byKey(const Key('strip-row')));
  final g = await t.startGesture(Offset(row.left + 8, row.center.dy));
  await t.pump();
  final target = row.left + row.width * fraction;
  const steps = 12;
  final dx = (target - row.left - 8) / steps;
  for (var i = 0; i < steps; i++) {
    await g.moveBy(Offset(dx, 0));
    await t.pump(const Duration(milliseconds: 16));
  }
  await t.pump(const Duration(milliseconds: 400));
  await then();
  await g.cancel();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadPlixFonts();
  });

  testWidgets('rest', (t) async {
    await _pump(t, count: 13, page: 2);
    await _shoot(t, 'rest-portrait');
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('scrub', (t) async {
    await _pump(t, count: 13, page: 2);
    await _scrubTo(t, 7.5 / 13, () => _shoot(t, 'scrub-portrait'));
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('hidden', (t) async {
    await _pump(t, count: 13, page: 2);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    await _shoot(t, 'hidden-portrait');
  });

  testWidgets('long rest', (t) async {
    await _pump(t, count: 240, page: 118);
    await _shoot(t, 'rest-240-pages');
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('long scrub', (t) async {
    await _pump(t, count: 240, page: 1);
    await _scrubTo(t, 0.62, () => _shoot(t, 'scrub-240-pages'));
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('landscape scrub', (t) async {
    await _pump(t, count: 13, page: 2, size: const Size(844, 390), landscape: true);
    await _shoot(t, 'rest-landscape');
    await _scrubTo(t, 9.5 / 13, () => _shoot(t, 'scrub-landscape'));
    await t.pump(const Duration(seconds: 3));
  });
}

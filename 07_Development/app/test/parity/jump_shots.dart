// Renders of S33's three jump sheets (A Scrubber, B Contact sheet, C Page wheel), light and dark, 390 x 844 at 3x, over
// a stand-in viewer, with stub pages in place of PDFium. Not part of the normal run (no _test suffix).
//   flutter test test/parity/jump_shots.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/explore/widgets/viewer_jump_sheet.dart';
import 'package:plix/ui/ios_type_scale.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'parity_harness.dart' show loadPlixFonts;

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-jump');
const double _dpr = 3;

/// A stand-in page: a heading, a figure on some pages, ruled text, the number in the footer.
Widget _page(BuildContext context, int n, double dpi) => LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      final ink = PlixPalette.neutral300;
      final line = PlixPalette.neutral200;
      return ColoredBox(
        color: PlixPalette.grey0,
        child: Padding(
          padding: EdgeInsets.all(w * 0.09),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(widthFactor: n % 3 == 0 ? 0.7 : 0.5, child: Container(height: w * 0.035, color: ink)),
              SizedBox(height: w * 0.05),
              if (n % 4 == 1) ...[
                Container(height: w * 0.3, decoration: BoxDecoration(color: PlixPalette.neutral100, borderRadius: BorderRadius.circular(2))),
                SizedBox(height: w * 0.05),
              ],
              for (var i = 0; i < (n % 4 == 1 ? 7 : 13); i++) ...[
                FractionallySizedBox(widthFactor: i % 5 == 4 ? 0.6 : 1, child: Container(height: w * 0.014, color: line)),
                SizedBox(height: w * 0.03),
              ],
              const Spacer(),
              Align(
                alignment: Alignment.bottomRight,
                child: Text('$n', style: TextStyle(fontSize: w * 0.045, color: PlixPalette.neutral500)),
              ),
            ],
          ),
        ),
      );
    });

Future<void> _pump(WidgetTester t, JumpLook look, Brightness b) async {
  t.view.devicePixelRatio = _dpr;
  t.view.physicalSize = const Size(390, 844) * _dpr;
  t.view.padding = const FakeViewPadding(top: 47 * _dpr, bottom: 34 * _dpr);
  t.view.viewPadding = const FakeViewPadding(top: 47 * _dpr, bottom: 34 * _dpr);
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: const Key('shot'),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: plixAppTheme(b),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const IosTypeScaler(TextScaler.noScaling)),
        child: child!,
      ),
      home: Builder(builder: (context) {
        final px = PlixTheme.of(context);
        final cs = Theme.of(context).colorScheme;
        return Scaffold(
          backgroundColor: px.surfaceContainer,
          body: Stack(
            children: [
              // the viewer underneath: a page on the grey ground
              Positioned(left: 16, right: 16, top: 120, child: AspectRatio(aspectRatio: 1 / 1.414, child: _page(context, 118, 96))),
              Positioned.fill(child: ColoredBox(color: cs.scrim.withValues(alpha: PlixOpacity.scrim))),
              Positioned.fill(
                child: SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ViewerJumpSheet(look: look, current: 118, total: 266, lastRead: 12, page: _page, onPick: (_) {}),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadPlixFonts();
  });

  for (final b in Brightness.values) {
    for (final look in JumpLook.values) {
      testWidgets('${look.letter} ${b.name}', (t) async {
        await _pump(t, look, b);
        await _shoot(t, '${look.letter}-${b.name}');
      });
    }

    // in use: A mid-drag, B with a finger on the rail
    testWidgets('A drag ${b.name}', (t) async {
      await _pump(t, JumpLook.a, b);
      final track = find.byKey(const Key('jump-track'));
      final r = t.getRect(track);
      final g = await t.startGesture(t.getCenter(track));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(Offset(r.width / 40, 0));
        await t.pump();
      }
      await _shoot(t, 'A-drag-${b.name}');
      await g.cancel();
    });

    testWidgets('B rail ${b.name}', (t) async {
      await _pump(t, JumpLook.b, b);
      final rail = find.byKey(const Key('jump-rail'));
      final g = await t.startGesture(t.getCenter(rail) + const Offset(0, 60));
      await t.pump();
      await g.moveBy(const Offset(0, 4));
      await t.pump();
      await _shoot(t, 'B-rail-${b.name}');
      await g.cancel();
    });
  }
}

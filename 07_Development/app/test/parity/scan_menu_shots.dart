// Render the Scan / Import menu (one rounded card) in light and dark. Not part of the suite.
// flutter test test/parity/scan_menu_shots.dart --dart-define=OUT=<dir>
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/library/widgets/library_menu.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'parity_harness.dart' show loadPlixFonts;

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-scan-menu');

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadPlixFonts();
  });
  for (final b in Brightness.values) {
    testWidgets('scan menu ${b.name}', (t) async {
      t.view.devicePixelRatio = 3;
      t.view.physicalSize = const Size(390 * 3, 844 * 3);
      addTearDown(t.view.reset);
      await t.pumpWidget(RepaintBoundary(key: const Key('shot'), child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: plixAppTheme(b),
        home: Scaffold(
            body: Stack(children: [
              // busy backdrop so the glass reads
              for (var i = 0; i < 6; i++)
                Positioned(left: 16, right: 16, top: 140.0 + i * 96, height: 84,
                  child: DecoratedBox(decoration: BoxDecoration(color: [PlixPalette.orchid200, PlixPalette.neutral200, const Color(0xFF9ED9C6), const Color(0xFFF7D774), PlixPalette.neutral900, const Color(0xFFF2A0A0)][i], borderRadius: BorderRadius.circular(16)),
                    child: Padding(padding: const EdgeInsets.all(16), child: Text('BCH 30$i  General Biochemistry', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))))),
              Positioned(
                right: 16,
                bottom: 120,
                child: Builder(
                  builder: (ctx) => IconButton(
                    key: const Key('fab'),
                    icon: const Icon(PlixIcons.scan),
                    onPressed: () => LibraryMenu.show(ctx, [
                      LibraryMenuEntry(label: 'Scan', caption: 'Use your camera', accent: true, icon: PlixIcons.scan, onSelected: () {}),
                      LibraryMenuEntry(label: 'Import PDF', caption: 'From Files or Drive', icon: PlixIcons.fileImport, onSelected: () {}),
                    ], above: true),
                  ),
                ),
              ),
            ]),
          ),
      )));
      await t.tap(find.byKey(const Key('fab')));
      await t.pumpAndSettle();
      debugDisableShadows = false;
      await t.pump();
      final rb = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
      await t.runAsync(() async {
        final img = await rb.toImage(pixelRatio: 3);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/menu-${b.name}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
      debugDisableShadows = true;
    });
  }
}

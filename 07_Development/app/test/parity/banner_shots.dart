// Render the top message banner (showPlixSnack) in light and dark, with and without an action, and over a bottom
// sheet. Not part of the suite.
// flutter test test/parity/banner_shots.dart --dart-define=OUT=<dir>
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/ui/liquid_logo.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix/ui/plix_snack.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'parity_harness.dart' show loadPlixFonts;

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-banner');

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadPlixFonts();
  });
  for (final b in Brightness.values) {
    for (final (name, action, sheet) in const [('plain', false, false), ('action', true, false), ('over-sheet', true, true)]) {
      testWidgets('banner ${b.name} $name', (t) async {
        t.view.devicePixelRatio = 3;
        t.view.physicalSize = const Size(402 * 3, 874 * 3);
        t.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3); // iPhone 17 Pro: Dynamic Island, home bar
        addTearDown(t.view.reset);
        await t.runAsync(PlixSymbol.precache);
        await t.pumpWidget(RepaintBoundary(
          key: const Key('shot'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: plixAppTheme(b),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ListView(padding: EdgeInsets.zero, children: [
                  // a busy page under the glass so the blur reads
                  for (var i = 0; i < 9; i++)
                    Container(
                      key: i == 0 ? const Key('page') : null,
                      height: 96,
                      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: [PlixPalette.orchid200, PlixPalette.neutral200, const Color(0xFF9ED9C6), const Color(0xFFF7D774), PlixPalette.neutral900][i % 5],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text('BCH 30$i  General Biochemistry', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    ),
                ]),
              ),
            ),
          ),
        ));
        final ctx = t.element(find.byKey(const Key('page')));
        if (sheet) {
          showModalBottomSheet<void>(context: ctx, builder: (_) => const SizedBox(height: 420, child: Center(child: Text('A sheet'))));
          await t.pumpAndSettle();
        }
        showPlixSnack(ctx, action ? 'Bookmarked. Find it in Library.' : 'Downloaded. It’s ready offline.', action: action ? 'View' : null, onAction: () {});
        await t.pump();
        await t.pump(const Duration(milliseconds: 900));
        debugDisableShadows = false;
        await t.pump();
        final rb = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
        await t.runAsync(() async {
          final img = await rb.toImage(pixelRatio: 3);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/banner-${b.name}-$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
        debugDisableShadows = true;
        hidePlixSnack();
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}

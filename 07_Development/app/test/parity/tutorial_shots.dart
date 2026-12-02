// Renders of How Plix works, the sign-up tutorial (09_Launch/picks/signup-tutorial.html, version A), light and dark at
// 390 x 844: each scene mid-animation (2.4 s in) and on its last frame. Not part of the normal run (no _test suffix).
//   flutter test test/parity/tutorial_shots.dart --dart-define=OUT=/some/dir
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/onboarding/tutorial/tutorial_scenes.dart';

import 'parity_harness.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-tutorial');

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await loadPlixFonts();
    await initFakeSupabase();
  });

  Future<void> play(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 4)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  for (final b in Brightness.values) {
    testWidgets('tutorial ${b.name}', (t) async {
      await pumpPlix(t, at: '/tutorial', theme: b, docs: false);
      await t.tapAt(const Offset(40, 400)); // back: scene 1 from its start
      await t.pump();
      for (var n = 0; n < 4; n++) {
        if (n > 0) {
          await t.tapAt(const Offset(340, 400));
          await t.pump();
        }
        await play(t, 2400);
        await shoot(t, '$_out/scene${n + 1}-mid-${b.name}.png');
        if (n == 3) {
          await play(t, 2500); // the +1 and its confetti
          await shoot(t, '$_out/scene4-plus-one-${b.name}.png');
          await play(t, 3600); // played out: Start exploring
        } else {
          await play(t, TutorialStage.durations[n] - 2400 - 200);
        }
        await shoot(t, '$_out/scene${n + 1}-final-${b.name}.png');
      }
      await endApp(t);
    });
  }

  testWidgets('tutorial remove animations', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpPlix(t, at: '/tutorial', docs: false);
    await t.tap(find.text('Next'));
    await settleReal(t, 2);
    await shoot(t, '$_out/reduce-scene2-light.png');
    await endApp(t);
  });
}

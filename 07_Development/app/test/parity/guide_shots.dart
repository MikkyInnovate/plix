// Renders of the first-time guide (09_Launch/picks/onboarding-guide.html, version C) on the real Explore, light and dark:
// the card closed with the search tip, the card open, and all five done. Not part of the normal run (no _test suffix).
//   flutter test test/parity/guide_shots.dart --dart-define=OUT=/some/dir
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/guide/guide_progress.dart';

import 'parity_harness.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-guide');

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await loadPlixFonts();
    await initFakeSupabase();
  });

  for (final b in Brightness.values) {
    testWidgets('guide ${b.name}', (t) async {
      await pumpPlix(t, at: '/explore', theme: b, docs: false);
      final g = GuideProgress.instance;
      g.reset();
      g.load(); // on the test's clock, so the tip's wait runs on pump
      for (var i = 0; i < 5; i++) {
        await t.pump();
      }
      g.markDone(GuideStep.search);
      await t.pump(const Duration(milliseconds: 1300)); // the Explore tip's wait
      await settleReal(t, 3);
      await shoot(t, '$_out/explore-closed-tip-${b.name}.png');

      await t.tap(find.text('How Plix works'));
      await settleReal(t, 4);
      await shoot(t, '$_out/explore-open-${b.name}.png');

      for (final s in GuideStep.values) {
        g.markDone(s);
      }
      await t.pump();
      await t.pump(const Duration(milliseconds: 250)); // mid-burst
      await shoot(t, '$_out/explore-all-done-${b.name}.png');
      await settleReal(t, 4);
      await endApp(t);
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/onboarding/tutorial/tutorial_gate.dart';
import 'package:plix/features/onboarding/tutorial/tutorial_screen.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

// How Plix works, the sign-up tutorial (09_Launch/picks/signup-tutorial.html, version A).
void main() {
  late List<bool> finished;

  Future<void> open(WidgetTester t, {bool reduce = false}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    if (reduce) {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    finished = [];
    await t.pumpWidget(MaterialApp(theme: plixAppTheme(Brightness.light), home: TutorialScreen(onFinish: finished.add)));
    await t.pump();
  }

  Future<void> run(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }

  Future<void> tapStage(WidgetTester t, {required bool right}) async {
    await t.tapAt(Offset(right ? 320 : 40, 380));
    await t.pump();
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('plays like Stories: each scene moves on by itself, ~27 s in all, and ends on Start exploring', (t) async {
    await open(t);
    expect(find.text('Find your notes'), findsOneWidget);
    expect(find.text('Tap to go on · hold to pause'), findsOneWidget);
    await run(t, 6500);
    expect(find.text('Bring yours in'), findsOneWidget);
    await run(t, 6600);
    expect(find.text('Kept private'), findsOneWidget);
    await run(t, 6200);
    expect(find.text('Help, earn points'), findsOneWidget);
    expect(find.text('Start exploring'), findsNothing);
    await run(t, 8300);
    expect(find.text('Help, earn points'), findsOneWidget, reason: 'the last scene stays');
    await t.tap(find.text('Start exploring'));
    await t.pump();
    expect(finished, [false]);
    await end(t);
  });

  testWidgets('tap the right for next, the left for back', (t) async {
    await open(t);
    await tapStage(t, right: true);
    expect(find.text('Bring yours in'), findsOneWidget);
    await tapStage(t, right: true);
    expect(find.text('Kept private'), findsOneWidget);
    await tapStage(t, right: false);
    expect(find.text('Bring yours in'), findsOneWidget);
    await tapStage(t, right: false);
    await tapStage(t, right: false);
    expect(find.text('Find your notes'), findsOneWidget);
    await end(t);
  });

  testWidgets('hold to pause', (t) async {
    await open(t);
    final g = await t.startGesture(const Offset(320, 380));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Paused'), findsOneWidget);
    await run(t, 8000);
    expect(find.text('Find your notes'), findsOneWidget, reason: 'held, the scene waits');
    await g.up();
    await t.pump();
    expect(find.text('Paused'), findsNothing);
    await run(t, 6500);
    expect(find.text('Bring yours in'), findsOneWidget);
    await end(t);
  });

  testWidgets('Skip is always there', (t) async {
    await open(t);
    await run(t, 2000);
    await t.tap(find.text('Skip'));
    await t.pump();
    expect(finished, [true]);
    await end(t);
  });

  testWidgets('Remove animations: still frames, Back and Next, nothing moves on by itself', (t) async {
    await open(t, reduce: true);
    expect(find.text('Find your notes'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsNothing);
    await run(t, 10000);
    expect(find.text('Find your notes'), findsOneWidget);
    await t.tap(find.text('Next'));
    await t.pump();
    expect(find.text('Bring yours in'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Back'));
    await t.pump();
    expect(find.text('Find your notes'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await t.tap(find.text('Next'));
      await t.pump();
    }
    expect(find.text('Help, earn points'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    await t.tap(find.text('Start exploring'));
    await t.pump();
    expect(finished, [false]);
    await end(t);
  });

  testWidgets('plays once: opening it marks it seen', (t) async {
    TutorialGate.debugEligible = true;
    addTearDown(() => TutorialGate.debugEligible = null);
    late bool before, after;
    await t.runAsync(() async => before = await TutorialGate.shouldShow());
    expect(before, isTrue);
    await open(t);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.runAsync(() async => after = await TutorialGate.shouldShow());
    expect(after, isFalse);
    expect((await SharedPreferences.getInstance()).getBool(TutorialGate.key), isTrue);
    await t.runAsync(TutorialGate.reset);
    await t.runAsync(() async => after = await TutorialGate.shouldShow());
    expect(after, isTrue);
    await end(t);
  });

  testWidgets('not in other screens\' tests: without a real launch it never plays', (t) async {
    late bool show;
    await t.runAsync(() async => show = await TutorialGate.shouldShow());
    expect(show, isFalse);
  });
}

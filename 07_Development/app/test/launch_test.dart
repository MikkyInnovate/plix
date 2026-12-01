import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/explore/s30_explore_screen.dart';
import 'package:plix/features/onboarding/s01b_intro_screen.dart';
import 'package:plix/features/onboarding/s02_studying_screen.dart';
import 'package:plix/features/onboarding/s03_looking_for_screen.dart';
import 'package:plix/features/onboarding/s04_university_screen.dart';
import 'package:plix/features/onboarding/s07_welcome_screen.dart';
import 'package:plix/features/onboarding/s08_level_screen.dart';
import 'package:plix/features/onboarding/s08b_semester_screen.dart';
import 'package:plix/features/splash/s01_splash_screen.dart';
import 'package:plix/router/app_router.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<(AppSession, GoRouter)> launch(
    WidgetTester t,
    Map<String, Object> saved, {
    List<PlixDocument> docs = const [],
    String? link,
    String? opened,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    if (opened != null) {
      t.platformDispatcher.defaultRouteNameTestValue = opened;
      addTearDown(t.platformDispatcher.clearDefaultRouteNameTestValue);
    }
    SharedPreferences.setMockInitialValues(saved);
    late final AppSession session;
    await t.runAsync(() async {
      session = AppSession();
      await session.ready;
    });
    session.documents.addAll(docs);
    session.pendingLink = link;
    final router = buildRouter(session);
    await t.pumpWidget(MaterialApp.router(theme: plixAppTheme(Brightness.light), routerConfig: router));
    await t.pump();
    return (session, router);
  }

  Future<void> run(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 50; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
      await t.pump(const Duration(milliseconds: 50));
      t.takeException(); // the test font is taller than SN Pro
    }
  }

  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
    t.takeException();
  }

  testWidgets('a new student starts at the splash, then the intro, then the questions', (t) async {
    await launch(t, {});
    expect(find.byType(S01SplashScreen), findsOneWidget);
    expect(find.byType(S30ExploreScreen), findsNothing, reason: 'no flash of Explore');
    await run(t, 1800);
    expect(find.byType(S01bIntroScreen), findsOneWidget);
    await t.tap(find.text('Get started'));
    await run(t, 900);
    expect(find.byType(S02StudyingScreen), findsOneWidget);
    await t.tap(find.text('Skip'));
    await run(t, 900);
    expect(find.byType(S03LookingForScreen), findsOneWidget);
    await t.tap(find.text('Skip').last);
    await run(t, 900);
    expect(find.byType(S04UniversityScreen), findsOneWidget);
    await t.tap(find.text('Skip').last);
    await run(t, 900);
    expect(find.byType(S08LevelScreen), findsOneWidget);
    await t.tap(find.text('Skip').last);
    await run(t, 900);
    expect(find.byType(S08bSemesterScreen), findsOneWidget); // Which semester? (Mikky, 2026-11-30)
    await t.tap(find.text('Skip').last);
    await run(t, 900);
    expect(find.byType(S07WelcomeScreen), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('onboarding_seen'), isTrue);
    expect(prefs.containsKey('chosen_level'), isFalse, reason: 'a skipped question saves nothing');
    expect(prefs.containsKey('chosen_semester'), isFalse);
    expect(prefs.containsKey('chosen_university'), isFalse);
    expect(prefs.getBool('welcome_seen'), isNot(isTrue));
    await t.tap(find.text('Skip').last);
    await run(t, 600);
    expect(find.byType(S30ExploreScreen), findsOneWidget);
    expect(prefs.getBool('welcome_seen'), isTrue);
    await end(t);
  });

  testWidgets('a tap skips the splash', (t) async {
    await launch(t, {});
    await t.tapAt(const Offset(200, 400));
    await run(t, 600);
    expect(find.byType(S01bIntroScreen), findsOneWidget);
    await end(t);
  });

  testWidgets('quitting half way comes back to the same question, and Back still works', (t) async {
    await launch(t, {'onboarding_step': 'S04', 'chosen_subjects': <String>['Law']});
    expect(find.byType(S01SplashScreen), findsOneWidget);
    await run(t, 1600);
    expect(find.byType(S04UniversityScreen), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await run(t, 900);
    expect(find.byType(S03LookingForScreen), findsOneWidget);
    await end(t);
  });

  testWidgets('the first run remembers where it is', (t) async {
    final (session, router) = await launch(t, {});
    router.go('/onboarding/looking-for');
    await run(t, 900);
    expect(session.onboardingStep, 'S03');
    expect((await SharedPreferences.getInstance()).getString('onboarding_step'), 'S03');
    await end(t);
  });

  testWidgets('signed in: straight to Explore', (t) async {
    await launch(t, {'signed_in': true});
    expect(find.byType(S01SplashScreen), findsNothing);
    expect(find.byType(S30ExploreScreen), findsOneWidget);
    await end(t);
  });

  testWidgets('with documents: still opens on Explore (Mikky, 2026-12-01)', (t) async {
    await launch(t, {}, docs: [PlixDocument(id: 'doc_1', title: 'MTH 101 notes', pages: 12, mb: 1, updatedAt: DateTime(2026, 11, 1))]);
    expect(find.byType(S01SplashScreen), findsNothing);
    expect(find.byType(S30ExploreScreen), findsOneWidget);
    await end(t);
  });

  testWidgets('answers from before the first run was wired are not asked again', (t) async {
    await launch(t, {'chosen_subjects': <String>['Law']});
    expect(find.byType(S01SplashScreen), findsNothing);
    expect(find.byType(S30ExploreScreen), findsOneWidget);
    await end(t);
  });

  testWidgets('finished before: no splash, and the unboxing never plays again', (t) async {
    final (session, router) = await launch(t, {'onboarding_seen': true, 'welcome_seen': true});
    expect(find.byType(S30ExploreScreen), findsOneWidget);
    expect(session.needsOnboarding, isFalse);
    router.go('/onboarding/level');
    await run(t, 900);
    await t.tap(find.text('Skip'));
    await run(t, 900);
    await t.tap(find.text('Skip').last); // the semester step
    await run(t, 900);
    expect(find.byType(S07WelcomeScreen), findsNothing);
    expect(find.byType(S30ExploreScreen), findsOneWidget);
    await end(t);
  });

  testWidgets('a pending link beats the first run, once', (t) async {
    final (session, router) = await launch(t, {}, link: '/leaderboard');
    expect(router.routerDelegate.currentConfiguration.uri.path, '/leaderboard');
    expect(session.pendingLink, isNull);
    await end(t);
  });

  testWidgets('a deep link the app was opened with beats the first run', (t) async {
    final (_, router) = await launch(t, {}, opened: '/r/mth-101-abc');
    expect(router.routerDelegate.currentConfiguration.uri.path, '/explore/r/slug:mth-101-abc');
    expect(find.byType(S01SplashScreen), findsNothing);
    await end(t);
  });

  testWidgets('the unboxing: a short pull springs back, a long one opens it, and it ends on Start exploring', (t) async {
    final (session, router) = await launch(t, {'onboarding_seen': true});
    router.go('/welcome');
    await run(t, 1500);
    expect(find.text('Pull the tab to open'), findsOneWidget);
    final tab = t.getCenter(find.bySemanticsLabel('Pull the tab to open').first);
    Future<void> pull(double by) async {
      final g = await t.startGesture(tab);
      for (var i = 0; i < 10; i++) {
        await g.moveBy(Offset(0, by / 10));
        await t.pump(const Duration(milliseconds: 30));
      }
      await t.pump(const Duration(milliseconds: 400));
      await g.up();
    }

    await pull(90);
    await run(t, 1200);
    expect(find.text('Welcome to Plix'), findsNothing);
    expect(find.text('Pull the tab to open'), findsOneWidget);
    await pull(330);
    await run(t, 4000);
    expect(find.text('Welcome to Plix'), findsOneWidget);
    expect(session.welcomeSeen, isFalse);
    await t.tap(find.text('Start exploring'));
    await run(t, 600);
    expect(session.welcomeSeen, isTrue);
    expect(find.byType(S30ExploreScreen), findsOneWidget);
    await end(t);
  });

  testWidgets('Remove animations: the intro and the unboxing fade, nothing moves', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final (_, router) = await launch(t, {'onboarding_seen': true});
    router.go('/onboarding/intro');
    await run(t, 600);
    expect(find.text('Get started'), findsOneWidget);
    router.go('/welcome');
    await run(t, 600);
    expect(find.text('Tap the tab to open'), findsOneWidget);
    await t.tapAt(t.getCenter(find.bySemanticsLabel('Pull the tab to open').first));
    await run(t, 400);
    expect(find.text('Welcome to Plix'), findsOneWidget);
    await end(t);
  });
}

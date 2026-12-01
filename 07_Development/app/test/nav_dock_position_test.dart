import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plix/app.dart';
import 'package:plix/core/session.dart';
import 'package:plix/router/shell.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The dock's place in the real shell (component.nav-capsule): the capsule 28 from the bottom on iPhone and 12 above
/// Android's gesture band, Scan 12 above the
/// capsule, and neither moved by the keyboard.
void main() {
  Finder glass(Type of) => find.descendant(of: find.byType(of), matching: find.byType(PlixNavGlass));

  Future<AppSession> pump(WidgetTester t, Size size, double bottom) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true}); // past the first run, so the shell is up
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = size * 3;
    t.view.padding = FakeViewPadding(top: 47 * 3, bottom: bottom * 3);
    t.view.viewPadding = FakeViewPadding(top: 47 * 3, bottom: bottom * 3);
    addTearDown(t.view.reset);
    late final AppSession session;
    await t.runAsync(() async {
      session = AppSession();
      await session.ready;
    });
    await t.pumpWidget(PlixApp(session: session));
    await t.pump(const Duration(seconds: 1));
    return session;
  }

  Future<void> settle(WidgetTester t) async {
    // The test font is taller than SN Pro, so some screens overflow here.
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 300));
      t.takeException();
    }
  }

  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
    t.takeException();
  }

  for (final (size, inset) in const [(Size(390, 844), 34.0), (Size(402, 874), 34.0), (Size(375, 667), 0.0)]) {
    testWidgets('bar and Scan sit at the spec place, ${size.width.round()} wide', (t) async {
      await pump(t, size, inset);
      final band = inset > 16 ? inset : 16.0;
      for (final tab in ['/explore', '/library', '/leaderboard', '/me']) {
        GoRouter.of(t.element(find.byType(PlixShell))).go(tab);
        await settle(t);
        final bar = t.getRect(glass(PlixNavBar));
        expect(bar.left, 16, reason: tab);
        expect(bar.right, size.width - 16, reason: tab);
        expect(bar.height, 68, reason: tab);
        expect(size.height - bar.bottom, band + 12, reason: tab);
        if (tab == '/explore' || tab == '/library') {
          final scan = t.getRect(glass(PlixScanButton));
          expect(scan.size, const Size(56, 56), reason: tab);
          expect(scan.right, bar.right, reason: tab);
          expect(bar.top - scan.bottom, 12, reason: tab);
        }
      }
      await end(t);
    });
  }

  testWidgets('on iPhone the bar sits 28 from the bottom, indicator or not', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await pump(t, const Size(390, 844), 34);
      for (final tab in ['/explore', '/library', '/leaderboard', '/me']) {
        GoRouter.of(t.element(find.byType(PlixShell))).go(tab);
        await settle(t);
        expect(844 - t.getRect(glass(PlixNavBar)).bottom, 28, reason: tab);
      }
      final context = t.element(find.byType(PlixShell));
      expect(PlixNavDock.listBottomPad(context), 28 + 68 + 16);
      await end(t);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('the keyboard leaves the bar and Scan where they are', (t) async {
    await pump(t, const Size(390, 844), 34);
    GoRouter.of(t.element(find.byType(PlixShell))).go('/library');
    await settle(t);
    final bar = t.getRect(glass(PlixNavBar));
    final scan = t.getRect(glass(PlixScanButton));
    t.view.viewInsets = const FakeViewPadding(bottom: 336 * 3);
    t.view.padding = const FakeViewPadding(top: 47 * 3);
    await settle(t);
    expect(t.getRect(glass(PlixNavBar)), bar);
    expect(t.getRect(glass(PlixScanButton)), scan);
    await end(t);
  });

  testWidgets('list bottom padding clears the bar by 16 and Scan by 24', (t) async {
    await pump(t, const Size(390, 844), 34);
    await settle(t);
    final context = t.element(find.byType(PlixShell));
    final scan = t.getRect(glass(PlixScanButton));
    expect(PlixNavDock.listBottomPad(context, scan: true), 844 - scan.top + 24);
    expect(PlixNavDock.listBottomPad(context), 844 - t.getRect(glass(PlixNavBar)).top + 16);
    await end(t);
  });
}

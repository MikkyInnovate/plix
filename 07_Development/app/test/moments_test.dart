import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/auth/s06_create_tag_screen.dart';
import 'package:plix/features/library/s12_document_screen.dart';
import 'package:plix/features/leaderboard/t3_helped_moment.dart';
import 'package:plix/features/library/widgets/document_page_image.dart';
import 'package:plix/features/publish/earned_icon_peel.dart';
import 'package:plix/router/app_router.dart';
import 'package:plix/ui/pages_added.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<(AppSession, GoRouter)> app(WidgetTester t, List<PlixDocument> docs, {Map<String, Object> saved = const {}, bool reduce = false}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    if (reduce) {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    SharedPreferences.setMockInitialValues({'onboarding_seen': true, ...saved});
    late final AppSession session;
    await t.runAsync(() async {
      session = AppSession();
      await session.ready;
    });
    session.documents.addAll(docs);
    final router = buildRouter(session);
    await t.pumpWidget(MaterialApp.router(theme: plixAppTheme(Brightness.light), routerConfig: router));
    await t.pump();
    return (session, router);
  }

  Future<void> run(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 25; i++) {
      await t.pump(const Duration(milliseconds: 25));
      t.takeException(); // the test font is taller than Plix Sans
    }
  }

  Future<void> end(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
    t.takeException();
    PagesAdded.current.value = null;
  }

  PlixDocument doc({String id = 'doc_1', int pages = 8, String status = 'private'}) => PlixDocument(
        id: id,
        title: 'MTH 101 notes',
        pages: pages,
        mb: 1,
        updatedAt: DateTime(2026, 11, 5),
        status: status,
        sessions: [ClassSession(date: DateTime(2026, 11, 5), pageCount: 4), ClassSession(date: DateTime(2026, 11, 3), pageCount: pages - 4)],
      );

  group('T1 pages added', () {
    testWidgets('counts the pages in, then goes away and keeps them', (t) async {
      final (_, router) = await app(t, [doc()]);
      var undone = 0, kept = 0;
      PagesAdded.announce(PagesAdded(docId: 'doc_1', count: 4, onUndo: () => undone++, onKept: () => kept++));
      router.go('/library/doc/doc_1');
      await run(t, 425);
      expect(find.text('Added 1'), findsOneWidget);
      expect(find.textContaining('4 pages'), findsOneWidget, reason: 'the facts line starts at what was there');
      expect(find.text('Publish'), findsNothing, reason: 'the bar takes its line');
      await run(t, 1500);
      expect(find.text('Added 4'), findsOneWidget);
      expect(find.textContaining('8 pages'), findsOneWidget);
      await run(t, 6000);
      expect(find.text('Publish'), findsOneWidget);
      expect((undone, kept), (0, 1));
      await end(t);
    });

    testWidgets('Undo runs the real undo once, after the count ticks back', (t) async {
      final (_, router) = await app(t, [doc()]);
      var undone = 0, kept = 0;
      PagesAdded.announce(PagesAdded(docId: 'doc_1', count: 4, onUndo: () => undone++, onKept: () => kept++));
      router.go('/library/doc/doc_1');
      await run(t, 2000);
      await t.tap(find.text('Undo'));
      await run(t, 100);
      expect(undone, 0);
      await run(t, 1500);
      expect((undone, kept), (1, 0));
      await end(t);
      expect((undone, kept), (1, 0));
    });

    testWidgets('Undo on a brand-new document leaves its page', (t) async {
      final (session, router) = await app(t, [doc(pages: 4)]);
      PagesAdded.announce(PagesAdded(docId: 'doc_1', count: 4, onUndo: () => session.documents.clear()));
      router.go('/library/doc/doc_1');
      await run(t, 2000);
      await t.tap(find.text('Undo'));
      await run(t, 2000);
      expect(find.byType(S12DocumentScreen), findsNothing);
      await end(t);
    });

    testWidgets('a swipe down sends the bar away; leaving the page keeps the pages', (t) async {
      final (_, router) = await app(t, [doc()]);
      var kept = 0;
      PagesAdded.announce(PagesAdded(docId: 'doc_1', count: 4, onUndo: () {}, onKept: () => kept++));
      router.go('/library/doc/doc_1');
      await run(t, 2000);
      await t.drag(find.text('Added 4'), const Offset(0, 90));
      await run(t, 600);
      expect(kept, 1);
      expect(find.text('Publish'), findsOneWidget);

      PagesAdded.announce(PagesAdded(docId: 'doc_1', count: 4, onUndo: () {}, onKept: () => kept++));
      await run(t, 600);
      expect(find.text('Undo'), findsOneWidget);
      router.go('/explore');
      await run(t, 1500);
      await end(t);
      expect(kept, 2);
    });

    testWidgets('Remove animations: the count is just there', (t) async {
      final (_, router) = await app(t, [doc()], reduce: true);
      PagesAdded.announce(PagesAdded(docId: 'doc_1', count: 4, onUndo: () {}));
      router.go('/library/doc/doc_1');
      await run(t, 500);
      expect(find.text('Added 4'), findsOneWidget);
      await end(t);
    });
  });

  group('S41', () {
    testWidgets('the first live publish plays Peek, once; it never says the icon changed', (t) async {
      final (session, router) = await app(t, [doc(status: 'live')]);
      router.push('/published/doc_1');
      await run(t, 900);
      expect(find.byType(EarnedIconPeel), findsOneWidget);
      expect(find.text('You earned the Peek icon'), findsOneWidget);
      expect(find.text('Use it'), findsNothing);
      expect(find.textContaining('launcher'), findsNothing);
      expect(find.byType(PlixCelebrationToast), findsNothing);
      expect(session.peekMomentSeen, isTrue);
      // a short pull springs back; a long one frees it
      final g = t.getRect(find.bySemanticsLabel('Peel it off').first);
      await t.dragFrom(g.topRight + const Offset(-30, 30), const Offset(-30, 30));
      await run(t, 600);
      expect(find.text('You earned the Peek icon'), findsOneWidget);
      final p = await t.startGesture(g.topRight + const Offset(-30, 30));
      for (var i = 0; i < 12; i++) {
        await p.moveBy(const Offset(-14, 14));
        await t.pump(const Duration(milliseconds: 16));
      }
      await p.up();
      await run(t, 1900);
      expect(find.text(EarnedIconPeel.kept), findsOneWidget);
      expect(find.text('Your MTH 101 notes are live'), findsNothing);
      expect(find.text('It’s live. Share it.').hitTestable(), findsOneWidget, reason: 'the sheet has risen');
      await run(t, 4200);
      expect(find.byType(EarnedIconPeel), findsNothing);
      await end(t);
    });

    testWidgets('Done leaves the moment without peeling', (t) async {
      final (_, router) = await app(t, [doc(status: 'live')]);
      router.push('/published/doc_1');
      await run(t, 900);
      await t.tap(find.descendant(of: find.byType(EarnedIconPeel), matching: find.text('Done')));
      await run(t, 800);
      expect(find.text(EarnedIconPeel.kept), findsOneWidget);
      await end(t);
    });

    testWidgets('a later live publish gets the toast; one tap dismisses it', (t) async {
      final (_, router) = await app(t, [doc(status: 'live')], saved: {'peek_moment_seen': true});
      router.push('/published/doc_1');
      await run(t, 900);
      expect(find.byType(EarnedIconPeel), findsNothing);
      expect(find.byType(PlixCelebrationToast), findsOneWidget);
      await t.tap(find.byType(PlixCelebrationToast));
      await run(t, 400);
      expect(find.byType(PlixCelebrationToast), findsNothing);
      await end(t);
    });

    testWidgets('the toast goes by itself, and in review gets none', (t) async {
      final (_, router) = await app(t, [doc(status: 'live'), doc(id: 'doc_2', status: 'review')], saved: {'peek_moment_seen': true});
      router.push('/published/doc_1');
      await run(t, 7000);
      expect(find.byType(PlixCelebrationToast), findsNothing);
      router.go('/library');
      await run(t, 600);
      router.push('/published/doc_2');
      await run(t, 900);
      expect(find.text('Sent for review'), findsOneWidget);
      expect(find.byType(PlixCelebrationToast), findsNothing);
      expect(find.byType(EarnedIconPeel), findsNothing);
      await end(t);
    });
  });

  group('S13 Edit pages', () {
    testWidgets('select, rotate, delete with Undo; the document itself never changes', (t) async {
      final (session, router) = await app(t, [doc(pages: 6)]);
      router.go('/library');
      await run(t, 500);
      router.push('/edit-pages/doc_1');
      await run(t, 800);
      expect(find.byType(PlixPageTile), findsNWidgets(6), reason: 'every page shows');
      expect(find.text('Nothing selected'), findsOneWidget);
      await t.tap(find.byType(PlixPageTile).at(0));
      await t.tap(find.byType(PlixPageTile).at(2));
      await run(t, 300);
      expect(find.text('2 selected'), findsOneWidget);
      await t.tap(find.text('Rotate'));
      await run(t, 300);
      await t.tap(find.text('Delete'));
      await run(t, 400);
      expect(find.byType(PlixPageTile), findsNWidgets(4));
      expect(find.text('Deleted 2 pages'), findsOneWidget);
      await t.tap(find.text('Undo'));
      await run(t, 400);
      expect(find.byType(PlixPageTile), findsNWidgets(6));
      expect(session.documents.single.pages, 6);
      await t.tap(find.text('Done'));
      await run(t, 900);
      expect(find.byType(PlixPageTile), findsNothing);
      expect(find.textContaining('can’t be saved yet'), findsOneWidget);
      expect(session.documents.single.pages, 6);
      await end(t);
    });

    testWidgets('hold a page and drop it on another: it takes its place', (t) async {
      final (_, router) = await app(t, [doc(pages: 6)]);
      router.go('/library');
      await run(t, 500);
      router.push('/edit-pages/doc_1');
      await run(t, 800);
      int pageAt(int i) => (t.widgetList(find.byType(DocumentPageImage)).elementAt(i) as DocumentPageImage).page;
      final g = await t.startGesture(t.getCenter(find.byType(PlixPageTile).at(1)));
      await run(t, 700);
      await g.moveTo(t.getCenter(find.byType(PlixPageTile).at(0)));
      await run(t, 200);
      await g.up();
      await run(t, 400);
      expect([pageAt(0), pageAt(1)], [1, 0]);
      await end(t);
    });

    testWidgets('leaving without edits says nothing', (t) async {
      final (_, router) = await app(t, [doc(pages: 6)]);
      router.go('/library');
      await run(t, 500);
      router.push('/edit-pages/doc_1');
      await run(t, 800);
      await t.tap(find.byTooltip('Back to the document'));
      await run(t, 800);
      expect(find.textContaining('can’t be saved'), findsNothing);
      await end(t);
    });
  });

  testWidgets('S63 needs a choice and DELETE in capitals, signs out as before, and never claims a deletion', (t) async {
    final (session, router) = await app(t, [], saved: {'signed_in': true});
    router.push('/delete-account');
    await run(t, 800);
    FilledButton button() => t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Sign out'));
    await t.enterText(find.byType(TextField), 'delete');
    await run(t, 100);
    expect(find.text('Type DELETE in capital letters.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'DELETE');
    await run(t, 100);
    expect(button().onPressed, isNull);
    await t.tap(find.text('Remove them'));
    await run(t, 100);
    expect(button().onPressed, isNotNull);
    await t.ensureVisible(find.text('Sign out'));
    await t.tap(find.text('Sign out'));
    await run(t, 600);
    expect(session.signedIn, isFalse);
    expect(find.text('Your account is not deleted yet. You can keep exploring Plix without an account.'), findsOneWidget);
    expect(find.text('Your account is deleted.'), findsNothing);
    await t.tap(find.text('Continue'));
    await run(t, 600);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/explore');
    await end(t);
  });

  testWidgets('T3 and T4 show the student’s own Tag and no invented rank', (t) async {
    final (session, router) = await app(t, [], saved: {'signed_in': true, 'tag_handle': '@ifeoma'});
    T3HelpedMomentDialog.show(t.element(find.byType(Scaffold).first), session: session, course: 'GST 111');
    await run(t, 600);
    expect(find.text('Your GST 111 notes just helped 5 students 🎉'), findsOneWidget);
    expect(find.text('@ifeoma'), findsOneWidget);
    await t.tapAt(const Offset(195, 300));
    await run(t, 500);
    expect(find.byType(T3HelpedMomentDialog), findsNothing);
    router.push('/moment/top10');
    await run(t, 800);
    expect(find.textContaining('@ifeoma.'), findsOneWidget);
    expect(find.textContaining('#'), findsNothing);
    await end(t);
  });

  for (final at in ['/library', '/explore', '/me', '/me/settings', '/leaderboard', '/leaderboard/how-points-work']) {
    testWidgets('$at holds at 1.3x text', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final (_, router) = await app(t, [doc()]);
      router.go(at);
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(t.takeException(), isNull);
      await end(t);
    });
  }

  group('S06 Tag moment', () {
    Future<void> make(WidgetTester t, Future<bool> Function({required String handle, required String emoji, required String color}) save, {bool edit = false}) async {
      SharedPreferences.setMockInitialValues({});
      final session = AppSession();
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, __) => const Scaffold(body: Text('home'))),
        GoRoute(path: '/t', builder: (_, __) => S06CreateTagScreen(session: session, isEdit: edit, saveProfile: save)),
      ]);
      await t.pumpWidget(MaterialApp.router(theme: plixAppTheme(Brightness.light), routerConfig: router));
      router.push('/t');
      await run(t, 800);
      await t.enterText(find.byType(TextField), 'ada');
      await run(t, 100);
      await t.tap(find.text(edit ? 'Save' : 'Done'));
      await run(t, 400);
    }

    testWidgets('plays when the account took it, then carries on by itself', (t) async {
      await make(t, ({required handle, required emoji, required color}) async => true);
      expect(find.text('@ada is yours.'), findsOneWidget);
      await run(t, 2800);
      expect(find.text('home'), findsOneWidget);
      await end(t);
    });

    testWidgets('a tap carries on; a failed save or an edit never says it', (t) async {
      await make(t, ({required handle, required emoji, required color}) async => true);
      await t.tapAt(const Offset(200, 200));
      await run(t, 600);
      expect(find.text('home'), findsOneWidget);
      await end(t);
      await make(t, ({required handle, required emoji, required color}) async => throw Exception('taken'));
      expect(find.text('@ada is yours.'), findsNothing);
      await end(t);
      await make(t, ({required handle, required emoji, required color}) async => true, edit: true);
      expect(find.text('@ada is yours.'), findsNothing);
      await end(t);
    });
  });
}

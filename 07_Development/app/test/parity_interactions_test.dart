import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/courses.dart';
import 'package:plix/data/mock_data.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/explore/s31_results_screen.dart';
import 'package:plix/features/explore/s32_resource_screen.dart';
import 'package:plix/features/library/s10_library_screen.dart';
import 'package:plix/features/library/s17_requests_screen.dart';
import 'package:plix/features/library/widgets/library_filter.dart';
import 'package:plix/features/onboarding/s02_studying_screen.dart';
import 'package:plix/features/onboarding/s08_level_screen.dart';
import 'package:plix/router/app_router.dart';
import 'package:plix/router/shell.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix/ui/plix_snack.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home) => MaterialApp(theme: plixAppTheme(Brightness.light), home: home);

void _phone(WidgetTester t) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(390, 844);
  addTearDown(t.view.reset);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    plixSnackShowing.value = 0;
  });

  testWidgets('a push takes 400 ms in and 300 ms out', (t) async {
    const p = PlixPushTransitions();
    expect(p.transitionDuration, const Duration(milliseconds: 400));
    expect(p.reverseTransitionDuration, const Duration(milliseconds: 300));
    await t.pumpWidget(_app(const Scaffold(body: Text('one'))));
    t.state<NavigatorState>(find.byType(Navigator)).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('two'))));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(t.getTopLeft(find.text('two')).dx, greaterThan(0));
    expect(t.getTopLeft(find.text('one')).dx, lessThan(0), reason: 'the page under moves left');
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.text('two')).dx, 0);
  });

  testWidgets('Library filter: a tap moves the thumb and a drag snaps to the option under it', (t) async {
    _phone(t);
    var tab = 0;
    await t.pumpWidget(_app(Scaffold(
      body: StatefulBuilder(builder: (context, set) => LibraryFilter(selected: tab, onSelected: (i) => set(() => tab = i))),
    )));
    expect(find.text('Documents'), findsOneWidget);
    final box = t.getRect(find.byType(LibraryFilter));
    await t.tapAt(Offset(box.right - 60, box.center.dy));
    await t.pumpAndSettle();
    expect(tab, greaterThan(0));
    final was = tab;
    // Press the thumb where it rests and pull it back to the start.
    final label = t.getCenter(find.text(LibraryFilter.labels[was]));
    await t.dragFrom(label, const Offset(-400, 0));
    await t.pumpAndSettle();
    expect(tab, 0);
  });

  testWidgets('Library sorts by name and narrows with search', (t) async {
    _phone(t);
    final session = AppSession();
    await t.pumpWidget(_app(S10LibraryScreen(session: session)));
    await t.pump(const Duration(milliseconds: 100));
    session.update((s) => s.documents.addAll([
          PlixDocument(id: 'b', title: 'PHY 101 notes', pages: 20, mb: 1, updatedAt: DateTime(2026, 11, 2), courseCode: 'PHY 101'),
          PlixDocument(id: 'a', title: 'CHM 102 notes', pages: 20, mb: 2, updatedAt: DateTime(2026, 11, 1), courseCode: 'CHM 102'),
        ]));
    await t.pump();
    double x(String s) => t.getTopLeft(find.text(s)).dx;
    expect(x('PHY 101'), lessThan(x('CHM 102')));
    await t.tap(find.byTooltip('Sort and new folder'));
    await t.pumpAndSettle();
    await t.tap(find.text('Name'));
    await t.pumpAndSettle();
    expect(x('CHM 102'), lessThan(x('PHY 101')));

    await t.tap(find.byIcon(PlixIcons.search).first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'chm');
    await t.pumpAndSettle();
    expect(find.text('CHM 102'), findsOneWidget);
    expect(find.text('PHY 101'), findsNothing);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pumpAndSettle();
    expect(find.text('Nothing here matches “zzz”.'), findsOneWidget);
  });

  testWidgets('holding a book shows its full name; tapping it plays the pull and opens it once', (t) async {
    _phone(t);
    final session = AppSession();
    final opened = <String>[];
    final router = GoRouter(initialLocation: '/library', routes: [
      GoRoute(path: '/library', builder: (_, __) => S10LibraryScreen(session: session)),
      GoRoute(
        path: '/library/doc/:id',
        builder: (_, s) {
          opened.add(s.pathParameters['id']!);
          return const Scaffold(body: Text('document'));
        },
      ),
    ]);
    await t.pumpWidget(MaterialApp.router(theme: plixAppTheme(Brightness.light), routerConfig: router));
    await t.pump(const Duration(milliseconds: 100));
    session.update((s) => s.documents.add(
        PlixDocument(id: 'a', title: 'CHM 102 practical notes', pages: 20, mb: 2, updatedAt: DateTime(2026, 11, 1), courseCode: 'CHM 102')));
    await t.pump();
    await t.longPress(find.text('CHM 102'));
    await t.pumpAndSettle();
    expect(find.text('CHM 102 practical notes'), findsOneWidget);
    await t.tapAt(const Offset(20, 60));
    await t.pumpAndSettle();
    await t.tap(find.text('CHM 102'));
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('document'), findsOneWidget);
    expect(opened.toSet(), {'a'});
  });

  test('a document can leave its folder', () {
    final d = PlixDocument(id: 'a', title: 't', pages: 1, mb: 1, updatedAt: DateTime(2026), folder: 'Exams');
    expect(d.copyWith(folder: null).folder, isNull);
    expect(d.copyWith(title: 'x').folder, 'Exams');
  });

  // Requests answer through the server now (respond_request, sends 2026-12-01), with no local Undo. With no server in
  // a test, the answer fails: the request comes back and the snack says so.
  testWidgets('a request is drawn; an answer that does not go through puts it back', (t) async {
    _phone(t);
    final session = AppSession();
    await t.pumpWidget(_app(const SizedBox()));
    session.sharedItems.add(PlixSharedItem(
        id: 'r', title: 'SMA 101', sender: MockData.people['wanjiru']!, mb: 1.9, pages: 1, date: DateTime(2026, 11, 5), isRequest: true));
    await t.pumpWidget(_app(S17RequestsScreen(session: session)));
    expect(t.takeException(), isNull);
    expect(find.textContaining('1 page'), findsOneWidget);
    await t.tap(find.text('Decline'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('SMA 101'), findsOneWidget);
    expect(find.textContaining('didn’t go through'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
  });

  testWidgets('results and a resource invent nothing when the server is out of reach', (t) async {
    _phone(t);
    await t.pumpWidget(_app(S31ResultsScreen(session: AppSession(), initialQuery: 'MTH 101')));
    await t.pumpAndSettle();
    expect(find.text('Search didn’t load.'), findsOneWidget);
    expect(find.textContaining('past questions'), findsNothing);
    await t.pumpWidget(_app(S32ResourceScreen(session: AppSession(), resourceId: 'x')));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('Check your connection, then try again.'), findsOneWidget);
    expect(find.textContaining('Helped'), findsNothing);
  });

  testWidgets('one course only: a new tap moves the pick', (t) async {
    _phone(t);
    await t.pumpWidget(_app(S02StudyingScreen(session: AppSession())));
    FilledButton go() => t.widget<FilledButton>(find.byType(FilledButton));
    expect(go().onPressed, isNull);
    await t.tap(find.text('Law'));
    await t.pumpAndSettle();
    await t.tap(find.text('Economics'));
    await t.pumpAndSettle();
    expect(go().onPressed, isNotNull);
    expect(t.widgetList<Semantics>(find.byType(Semantics)).where((s) => s.properties.selected == true).length, 1);
  });

  test('course search: short forms, word starts and what the student added', () {
    expect(PlixCourses.all.length, greaterThan(700));
    expect(PlixCourses.search('eco'), contains('Economics'));
    expect(PlixCourses.search('acct').first, 'Accounting');
    expect(PlixCourses.search('zzqq'), isEmpty);
    expect(PlixCourses.search('astro', own: ['Astrobotany']).first, 'Astrobotany');
  });

  testWidgets('the level dial turns Continue on once it has been dragged', (t) async {
    _phone(t);
    await t.pumpWidget(_app(S08LevelScreen(session: AppSession())));
    FilledButton go() => t.widget<FilledButton>(find.byType(FilledButton));
    expect(go().onPressed, isNull);
    await t.dragFrom(const Offset(330, 480), const Offset(0, -90));
    await t.pumpAndSettle();
    expect(go().onPressed, isNotNull);
  });

  testWidgets('A message is a top banner under the status bar: Scan stays, swipe up dismisses', (t) async {
    _phone(t);
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    late final AppSession session;
    await t.runAsync(() async {
      session = AppSession();
      await session.ready;
    });
    final router = buildRouter(session);
    await t.pumpWidget(MaterialApp.router(theme: plixAppTheme(Brightness.light), routerConfig: router));
    await t.pump(const Duration(seconds: 1));
    router.go('/library');
    await t.pump(const Duration(seconds: 1));
    t.takeException();
    PlixScanButton scan() => t.widget<PlixScanButton>(find.byType(PlixScanButton));
    expect(scan().visible, isTrue);
    showPlixSnack(t.element(find.byType(S10LibraryScreen)), 'Download deleted');
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    // the banner is at the top now (Mikky, 2026-12-01), so Scan has nothing to make room for
    expect(scan().visible, isTrue);
    final card = t.getRect(find.byType(PlixBannerCard));
    final statusBar = MediaQuery.of(t.element(find.byType(S10LibraryScreen))).padding.top;
    expect(card.top, greaterThanOrEqualTo(statusBar));
    expect(card.left, closeTo(16, 0.5));
    // a new one replaces it
    showPlixSnack(t.element(find.byType(S10LibraryScreen)), 'Saved to your Library');
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Download deleted'), findsNothing);
    expect(find.text('Saved to your Library'), findsOneWidget);
    // swipe up to dismiss
    await t.drag(find.text('Saved to your Library'), const Offset(0, -80));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(PlixBannerCard), findsNothing);
    // and one left alone leaves by itself after 4 s
    showPlixSnack(t.element(find.byType(S10LibraryScreen)), 'Download deleted');
    await t.pump();
    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(PlixBannerCard), findsNothing);
    expect(find.byType(PlixShell), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
    t.takeException();
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/guide/guide_card.dart';
import 'package:plix/features/guide/guide_progress.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlixDocument _doc(String id, {String? status}) =>
    PlixDocument(id: id, title: 'BCH 301 notes', pages: 3, mb: 1, updatedAt: DateTime(2026, 12, 1), status: status);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('GuideProgress', skip: !GuideProgress.cardAndTipsEnabled, () {
    test('shows nothing and writes nothing until loaded; marks made before load are kept', () async {
      final g = GuideProgress.forTest();
      g.markDone(GuideStep.search);
      expect(g.showCard, isFalse);
      expect(g.wantsTip(GuidePlace.explore), isFalse);
      expect((await SharedPreferences.getInstance()).getStringList('guide_done'), isNull);

      await g.load();
      expect(g.showCard, isTrue);
      expect(g.isDone(GuideStep.search), isTrue);
      expect(g.doneCount, 1);
      expect(g.wantsTip(GuidePlace.explore), isTrue);
    });

    test('marks, seen tips and Hide persist across loads', () async {
      final g = GuideProgress.forTest();
      await g.load();
      var notified = 0;
      g.addListener(() => notified++);
      g.markDone(GuideStep.open);
      g.markDone(GuideStep.open); // once only
      g.seenTip(GuidePlace.library);
      g.hide();
      expect(notified, 3);
      await Future<void>.delayed(Duration.zero);

      final again = GuideProgress.forTest();
      await again.load();
      expect(again.isDone(GuideStep.open), isTrue);
      expect(again.hasSeen(GuidePlace.library), isTrue);
      expect(again.wantsTip(GuidePlace.library), isFalse);
      expect(again.wantsTip(GuidePlace.top), isTrue);
      expect(again.hidden, isTrue);
      expect(again.showCard, isFalse);

      again.unhide();
      expect(again.showCard, isTrue);
    });

    test('all five done: tips stop, the card stays for its Done', () async {
      final g = GuideProgress.forTest();
      await g.load();
      for (final s in GuideStep.values) {
        g.markDone(s);
      }
      expect(g.allDone, isTrue);
      expect(g.tipsOn, isFalse);
      expect(g.showCard, isTrue);
      g.hide();
      expect(g.showCard, isFalse);
    });

    test('reset starts again', () async {
      final g = GuideProgress.forTest();
      await g.load();
      g
        ..markDone(GuideStep.search)
        ..seenTip(GuidePlace.explore)
        ..hide();
      await g.reset();
      expect(g.doneCount, 0);
      expect(g.wantsTip(GuidePlace.explore), isTrue);
      expect(g.showCard, isTrue);
    });

    test('an existing student starts with what the session shows ticked, and ticks follow the session', () async {
      final session = AppSession();
      await session.ready;
      session.addDocument(_doc('doc_1'));
      final g = GuideProgress.forTest();
      await g.load();
      g.attach(session);
      expect(g.isDone(GuideStep.scanned), isTrue);
      expect(g.isDone(GuideStep.publish), isFalse);
      expect(g.isDone(GuideStep.helped), isFalse);

      session.publishDocument('doc_1', type: 'lecture_notes', courseCode: 'BCH 301', status: 'review');
      expect(g.isDone(GuideStep.publish), isTrue);
      session.incrementHelped();
      expect(g.isDone(GuideStep.helped), isTrue);
      expect(g.doneCount, 3);
    });

    test('a downloaded resource (not the student\'s own) does not count as a save', () async {
      final session = AppSession();
      await session.ready;
      session.update((s) => s.documents.add(_doc('res_1', status: 'live')));
      final g = GuideProgress.forTest();
      await g.load();
      g.attach(session);
      expect(g.isDone(GuideStep.scanned), isFalse);
      expect(g.isDone(GuideStep.publish), isFalse);
    });
  });

  // The card and tips are switched off (Mikky kept only the sign-up tutorial, 2026-12-01).
  group('GuideCard', skip: !GuideProgress.cardAndTipsEnabled, () {
    Future<GuideProgress> pump(WidgetTester t, {Brightness b = Brightness.light}) async {
      final g = GuideProgress.forTest();
      await t.runAsync(g.load);
      await t.pumpWidget(MaterialApp(
        theme: plixAppTheme(b),
        home: Scaffold(body: ListView(children: [GuideCard(progress: g, onSearch: () {}, onOpenNote: () {})])),
      ));
      return g;
    }

    testWidgets('closed: count and title; a tap opens the five steps; a not-done step goes there', (t) async {
      var searched = 0;
      final g = GuideProgress.forTest();
      await t.runAsync(g.load);
      g.markDone(GuideStep.open);
      await t.pumpWidget(MaterialApp(
        theme: plixAppTheme(Brightness.light),
        home: Scaffold(body: ListView(children: [GuideCard(progress: g, onSearch: () => searched++, onOpenNote: () {})])),
      ));
      expect(find.text('How Plix works'), findsOneWidget);
      expect(find.text('5 things to try · 1 of 5 done'), findsOneWidget);
      expect(find.text('Search a course'), findsNothing);

      await t.tap(find.text('How Plix works'));
      await t.pumpAndSettle();
      for (final (title, _) in GuideCard.words.values) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.bySemanticsLabel(RegExp(r'^Open a note\..*Done$')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Search a course\..*Not done yet$')), findsOneWidget);

      await t.tap(find.text('Search a course'));
      expect(searched, 1);

      g.markDone(GuideStep.search);
      await t.pumpAndSettle();
      expect(find.text('5 things to try · 2 of 5 done'), findsOneWidget);
    });

    testWidgets('Hide this puts the card away, with Undo', (t) async {
      final g = await pump(t);
      await t.tap(find.text('How Plix works'));
      await t.pumpAndSettle();
      await t.tap(find.text('Hide this'));
      await t.pumpAndSettle();
      expect(g.hidden, isTrue);
      expect(find.text('How Plix works'), findsNothing);
    });

    testWidgets('all five: All done and a Done that hides it for good', (t) async {
      final g = await pump(t, b: Brightness.dark);
      for (final s in GuideStep.values) {
        g.markDone(s);
      }
      await t.pumpAndSettle();
      expect(find.text('All done. You know Plix now'), findsOneWidget);
      expect(g.celebrated, isTrue);
      await t.tap(find.text('How Plix works'));
      await t.pumpAndSettle();
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(g.hidden, isTrue);
      expect(find.text('How Plix works'), findsNothing);
    });

    testWidgets('unloaded (every other test): no card', (t) async {
      await t.pumpWidget(MaterialApp(
        theme: plixAppTheme(Brightness.light),
        home: Scaffold(body: GuideCard(progress: GuideProgress.forTest(), onSearch: () {}, onOpenNote: () {})),
      ));
      expect(find.text('How Plix works'), findsNothing);
    });
  });
}

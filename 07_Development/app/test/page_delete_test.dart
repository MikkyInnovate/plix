import 'dart:io';

import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/doc_history.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/library/s12_document_screen.dart';
import 'package:plix/features/library/widgets/page_order.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix/ui/plix_snack.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;
  final deleted = <(String, int)>[];
  final restored = <DeletedPage>[];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    plixSnackShowing.value = 0;
    deleted.clear();
    restored.clear();
    // PDFium doesn't run in the test host: the writes only record what they were asked.
    DocHistory.taker = (id, note) async => null; // History's copy is real file work; covered in doc_history_test
    PageOrder.deleter = (id, page) async {
      deleted.add((id, page));
      return DeletedPage(docId: id, page: page, backup: '', picture: null, names: const [], bytes: 900000);
    };
    PageOrder.restorer = (d) async {
      restored.add(d);
      return 1200000;
    };
    dir = Directory.systemTemp.createTempSync('page_delete');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  group('PageOrder.sessionsWithout', () {
    // Stored newest first, read oldest first: 2 Nov has pages 0–2, 3 Nov pages 3–4.
    final nov2 = ClassSession(date: DateTime(2026, 11, 2, 9), pageCount: 3);
    final nov3 = ClassSession(date: DateTime(2026, 11, 3, 9), pageCount: 2);

    test('the page leaves its own class, read in date order whatever the stored order', () {
      final out = PageOrder.sessionsWithout([nov3, nov2], 1, 5);
      expect([for (final s in out) (s.date, s.pageCount)], [(nov3.date, 2), (nov2.date, 2)]);
      final later = PageOrder.sessionsWithout([nov3, nov2], 3, 5);
      expect([for (final s in later) (s.date, s.pageCount)], [(nov3.date, 1), (nov2.date, 3)]);
    });

    test('a class left with no pages goes', () {
      final one = ClassSession(date: DateTime(2026, 11, 4, 9), pageCount: 1);
      final out = PageOrder.sessionsWithout([nov2, one], 3, 4);
      expect([for (final s in out) (s.date, s.pageCount)], [(nov2.date, 3)]);
    });

    test('a page past the last class (the run S12 dates by the document) leaves the classes as they are', () {
      final out = PageOrder.sessionsWithout([nov2], 4, 6);
      expect([for (final s in out) (s.date, s.pageCount)], [(nov2.date, 3)]);
    });
  });

  // Each widget test uses its own document: PageOrder's per-document write line is static, and a future left from an
  // earlier test's fake clock never resolves in the next one.
  Future<AppSession> open(WidgetTester t, PlixDocument doc) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 1400);
    addTearDown(t.view.reset);
    final session = AppSession();
    await t.pumpWidget(MaterialApp(theme: plixAppTheme(Brightness.light), home: S12DocumentScreen(session: session, docId: doc.id)));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    session.update((s) => s.documents.add(doc));
    await t.pump();
    return session;
  }

  Future<void> holdStill(WidgetTester t, String label) async {
    final g = await t.startGesture(t.getCenter(find.bySemanticsLabel(label)));
    await t.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await g.up();
    await t.pumpAndSettle();
  }

  PlixDocument docOf(AppSession s) => s.documents.single;

  testWidgets('S12: hold a page → Delete page: no confirm, the page leaves its class, Undo puts it all back', (t) async {
    final sessions = [ClassSession(date: DateTime(2026, 11, 3, 9), pageCount: 2), ClassSession(date: DateTime(2026, 11, 2, 9), pageCount: 3)];
    final session = await open(
      t,
      PlixDocument(id: 'doc_a', title: 'Notes', pages: 5, mb: 1.4, updatedAt: DateTime(2026, 11, 3), courseCode: 'MTH 101', sessions: sessions),
    );

    // Every page tile also offers it to screen readers.
    final withAction = find.byWidgetPredicate(
      (w) => w is Semantics && (w.properties.customSemanticsActions?.keys.any((a) => a.label == 'Delete page') ?? false),
    );
    expect(withAction, findsNWidgets(5));

    await holdStill(t, 'Page 4');
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Edit page'), findsOneWidget);
    await t.tap(find.text('Delete page'));
    await t.pump();
    expect(find.byType(Dialog), findsNothing, reason: 'Undo is the safety, not a confirm');
    await t.pump(const Duration(milliseconds: 250)); // the tile fades out while the file is written
    await t.pump();

    expect(deleted, [('doc_a', 3)]);
    var doc = docOf(session);
    expect(doc.pages, 4);
    expect(doc.mb, 0.9);
    expect([for (final s in doc.sessions) s.pageCount], [1, 3], reason: 'page 4 was the 3 Nov class’s first');
    expect(find.text('Page deleted'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 5'), findsNothing);

    await t.pump(const Duration(milliseconds: 600)); // the bar slides in
    await t.tap(find.text('Undo'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 250));

    expect(restored.single.page, 3);
    doc = docOf(session);
    expect(doc.pages, 5);
    expect(doc.mb, 1.2);
    expect([for (final s in doc.sessions) (s.date, s.pageCount)], [for (final s in sessions) (s.date, s.pageCount)]);
    expect(find.bySemanticsLabel('Page 5'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 6));
  });

  testWidgets('S12: deleting the only page of a class drops the class', (t) async {
    final session = await open(
      t,
      PlixDocument(
        id: 'doc_b',
        title: 'Notes',
        pages: 3,
        mb: 1,
        updatedAt: DateTime(2026, 11, 3),
        courseCode: 'MTH 101',
        sessions: [ClassSession(date: DateTime(2026, 11, 3, 9), pageCount: 1), ClassSession(date: DateTime(2026, 11, 2, 9), pageCount: 2)],
      ),
    );
    await holdStill(t, 'Page 3');
    await t.tap(find.text('Delete page'));
    await t.pump(const Duration(milliseconds: 250));
    await t.pump();
    expect(deleted, [('doc_b', 2)]);
    final doc = docOf(session);
    expect(doc.pages, 2);
    expect([for (final s in doc.sessions) (s.date, s.pageCount)], [(DateTime(2026, 11, 2, 9), 2)]);
    await t.pumpAndSettle(const Duration(seconds: 6));
  });

  testWidgets('S12: the last page can’t be deleted on its own; Delete document is offered instead', (t) async {
    final session = await open(
      t,
      PlixDocument(
        id: 'doc_c',
        title: 'Notes',
        pages: 1,
        mb: 0.3,
        updatedAt: DateTime(2026, 11, 3),
        courseCode: 'MTH 101',
        sessions: [ClassSession(date: DateTime(2026, 11, 3, 9), pageCount: 1)],
      ),
    );
    await t.longPress(find.bySemanticsLabel('Page 1'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete page'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(deleted, isEmpty);
    expect(docOf(session).pages, 1);
    expect(find.text('A document keeps at least one page.'), findsOneWidget);
    await t.tap(find.text('Delete document'));
    await t.pumpAndSettle();
    expect(find.text('Delete Notes?'), findsOneWidget, reason: 'the whole document goes behind its own confirm');
  });

  testWidgets('S12: if the write fails, the page stays and the document is unchanged', (t) async {
    PageOrder.deleter = (id, page) async => throw StateError('disk full');
    final session = await open(
      t,
      PlixDocument(
        id: 'doc_d',
        title: 'Notes',
        pages: 3,
        mb: 1,
        updatedAt: DateTime(2026, 11, 3),
        courseCode: 'MTH 101',
        sessions: [ClassSession(date: DateTime(2026, 11, 3, 9), pageCount: 3)],
      ),
    );
    await holdStill(t, 'Page 2');
    await t.tap(find.text('Delete page'));
    await t.pump(const Duration(milliseconds: 250));
    await t.pump();
    expect(docOf(session).pages, 3);
    expect(find.text('We couldn’t delete that page. Your document hasn’t changed.'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 3'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 6));
  });
}

import 'dart:io';

import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/doc_history.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/mock_data.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/library/s10_library_screen.dart';
import 'package:plix/features/library/s12_document_screen.dart';
import 'package:plix/features/library/widgets/page_order.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix/ui/plix_snack.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;
  final saved = <List<int>>[];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    plixSnackShowing.value = 0;
    saved.clear();
    DocHistory.taker = (id, note) async => null; // History's copy is real file work; covered in doc_history_test
    PageOrder.writer = (id, order) async {
      saved.add(order);
      return 1200000;
    };
    dir = Directory.systemTemp.createTempSync('reorder');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('PageOrder.move: a page takes the target’s place, in either direction', () {
    final a = [1, 2, 3, 4];
    PageOrder.move([a], 1, 3);
    expect(a, [2, 3, 1, 4]);
    PageOrder.move([a], 4, 2);
    expect(a, [4, 2, 3, 1]);
  });

  testWidgets('S12: hold page 1, drag it past page 3, the order saves with a tick per slot; Undo puts it back', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 1400);
    addTearDown(t.view.reset);
    final haptics = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
    final session = AppSession();
    await t.pumpWidget(MaterialApp(theme: plixAppTheme(Brightness.light), home: S12DocumentScreen(session: session, docId: 'doc_1')));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    // two classes: pages 1–3 on 2 Nov, pages 4–5 on 3 Nov
    session.update((s) => s.documents.add(PlixDocument(
          id: 'doc_1',
          title: 'Notes',
          pages: 5,
          mb: 1,
          updatedAt: DateTime(2026, 11, 3),
          courseCode: 'MTH 101',
          sessions: [ClassSession(date: DateTime(2026, 11, 3, 9), pageCount: 2), ClassSession(date: DateTime(2026, 11, 2, 9), pageCount: 3)],
        )));
    await t.pump();

    final from = t.getCenter(find.bySemanticsLabel('Page 1'));
    final to = t.getCenter(find.bySemanticsLabel('Page 3'));
    haptics.clear();
    final g = await t.startGesture(from);
    await t.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    final step = (to - from) / 12;
    for (var i = 0; i < 12; i++) {
      await g.moveBy(step);
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));

    expect(saved, [
      [1, 2, 0, 3, 4],
    ], reason: 'page 1 now sits third; the other class is untouched');
    expect(haptics.where((h) => h == 'HapticFeedbackType.selectionClick').length, greaterThanOrEqualTo(2),
        reason: 'the lift, then a tick as it crosses each slot');
    expect(find.text('Pages reordered'), findsOneWidget);

    await t.pump(const Duration(milliseconds: 600)); // the bar slides in
    await t.tap(find.text('Undo'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(saved.last, [2, 0, 1, 3, 4], reason: 'Undo writes the first order back');
    await t.pumpAndSettle(const Duration(seconds: 6));
  });

  testWidgets('S12: hold a page and let go without moving it: its menu offers Edit page; no reorder', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 1400);
    addTearDown(t.view.reset);
    final session = AppSession();
    await t.pumpWidget(MaterialApp(theme: plixAppTheme(Brightness.light), home: S12DocumentScreen(session: session, docId: 'doc_1')));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    session.update((s) => s.documents.add(PlixDocument(
          id: 'doc_1',
          title: 'Notes',
          pages: 3,
          mb: 1,
          updatedAt: DateTime(2026, 11, 3),
          courseCode: 'MTH 101',
          sessions: [ClassSession(date: DateTime(2026, 11, 3, 9), pageCount: 3)],
        )));
    await t.pump();
    final g = await t.startGesture(t.getCenter(find.bySemanticsLabel('Page 2')));
    await t.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await g.up();
    await t.pumpAndSettle();
    expect(saved, isEmpty);
    expect(find.text('Edit page'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('S12: a page can’t be dropped into another class', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 1400);
    addTearDown(t.view.reset);
    final session = AppSession();
    await t.pumpWidget(MaterialApp(theme: plixAppTheme(Brightness.light), home: S12DocumentScreen(session: session, docId: 'doc_1')));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    session.update((s) => s.documents.add(PlixDocument(
          id: 'doc_1',
          title: 'Notes',
          pages: 4,
          mb: 1,
          updatedAt: DateTime(2026, 11, 3),
          courseCode: 'MTH 101',
          sessions: [ClassSession(date: DateTime(2026, 11, 3, 9), pageCount: 2), ClassSession(date: DateTime(2026, 11, 2, 9), pageCount: 2)],
        )));
    await t.pump();
    final g = await t.startGesture(t.getCenter(find.bySemanticsLabel('Page 1')));
    await t.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    final to = t.getCenter(find.bySemanticsLabel('Page 4'));
    final from = t.getCenter(find.byType(LongPressDraggable<int>).first);
    final step = (to - from) / 12;
    for (var i = 0; i < 12; i++) {
      await g.moveBy(step);
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(saved, isEmpty);
    expect(find.text('Pages reordered'), findsNothing);
  });

  testWidgets('Bookmarks: hold a book for Open, Download, Save to phone and Remove bookmark', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final session = AppSession();
    await t.pumpWidget(MaterialApp(theme: plixAppTheme(Brightness.light), home: S10LibraryScreen(session: session, initialTab: 2)));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    final r = MockData.exploreShelves['popular']![0];
    session.update((s) => s.savedResources.add(r));
    await t.pumpAndSettle();
    await t.longPress(find.bySemanticsLabel(RegExp('^${RegExp.escape(r.title)}')).first);
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Download · ${r.formattedSize}'), findsOneWidget);
    expect(find.text('Save to phone'), findsOneWidget);
    await t.tap(find.text('Remove bookmark'));
    await t.pumpAndSettle();
    expect(session.savedResources, isEmpty);
    expect(find.text('Bookmark removed'), findsOneWidget);
  });
}

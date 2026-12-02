import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix/core/services/library_store.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/library/s10_library_screen.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix/ui/plix_snack.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    plixSnackShowing.value = 0;
    dir = Directory.systemTemp.createTempSync('arrange');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => dir.path,
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  testWidgets('My order: drag a book to the front, Done saves the order and it comes back from disk', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final session = AppSession();
    final haptics = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
    await t.pumpWidget(MaterialApp(theme: plixAppTheme(Brightness.light), home: S10LibraryScreen(session: session)));
    // let the session finish reading the (empty) phone first
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
    }
    session.update((s) => s.documents.addAll([
          PlixDocument(id: 'doc_a', title: 'MTH 101 notes', pages: 20, mb: 1, updatedAt: DateTime(2026, 11, 3), courseCode: 'MTH 101'),
          PlixDocument(id: 'doc_b', title: 'CHM 102 notes', pages: 20, mb: 1, updatedAt: DateTime(2026, 11, 2), courseCode: 'CHM 102'),
          PlixDocument(id: 'doc_c', title: 'PHY 103 notes', pages: 20, mb: 1, updatedAt: DateTime(2026, 11, 1), courseCode: 'PHY 103'),
        ]));
    await t.pump();
    double x(String s) => t.getTopLeft(find.text(s)).dx;
    expect(x('MTH 101'), lessThan(x('PHY 103')));

    await t.tap(find.byTooltip('Sort and new folder'));
    await t.pumpAndSettle();
    await t.tap(find.text('My order'));
    await t.pumpAndSettle();
    expect(find.text('Arrange your shelf'), findsOneWidget);

    // PHY's grip (last row) up two rows.
    final grips = find.byIcon(PhosphorIconsRegular.dotsSixVertical);
    expect(grips, findsNWidgets(3));
    haptics.clear();
    final g = await t.startGesture(t.getCenter(grips.last));
    await t.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(0, -9));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(haptics.length, greaterThanOrEqualTo(2), reason: 'a tick each place it crosses');
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();

    expect(session.librarySort, 'custom');
    expect([for (final d in session.documents) d.id], ['doc_c', 'doc_a', 'doc_b']);
    expect(x('PHY 103'), lessThan(x('MTH 101')));
    expect(find.text('Shelf arranged'), findsOneWidget);

    // Pages added to a document don't pull it to the front of the person's own order.
    session.updateDocument(session.documents[2].copyWith(pages: 25));
    expect([for (final d in session.documents) d.id], ['doc_c', 'doc_a', 'doc_b']);

    // Written through the session's save; the order is the file's order.
    await t.pump(const Duration(milliseconds: 200)); // the store's coalescing timer
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await t.pump();
    }
    final (saved, _) = (await t.runAsync(LibraryStore.load))!;
    expect([for (final d in saved) d.id], ['doc_c', 'doc_a', 'doc_b']);
    expect((await SharedPreferences.getInstance()).getString('library_sort'), 'custom');
  });
}

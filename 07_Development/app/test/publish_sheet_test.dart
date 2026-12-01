import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/publish/s40_publish_sheet.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Publish always answers on the sheet', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    late AppSession session;
    await t.runAsync(() async {
      session = AppSession();
      await session.ready;
    });
    session.documents.add(PlixDocument(id: 'doc_x', title: 'Notes', pages: 1, mb: 1, updatedAt: DateTime(2026, 11, 30)));
    session.setTag(emoji: '🦒', colour: 'apricot', handle: 'me');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pumpWidget(MaterialApp(
      theme: plixAppTheme(Brightness.light),
      home: Scaffold(body: S40PublishSheet(session: session, docId: 'doc_x')),
    ));
    await t.pump();
    await t.tap(find.text('Publish'));
    await t.pump();
    expect(find.text('Tick the box above first.'), findsOneWidget);
    await t.tap(find.textContaining('I made this'));
    await t.pump();
    expect(find.text('Tick the box above first.'), findsNothing);
    await t.tap(find.text('Publish'));
    await t.pump();
    expect(find.textContaining('isn’t on this phone yet'), findsOneWidget);
    t.takeException();
  });
}

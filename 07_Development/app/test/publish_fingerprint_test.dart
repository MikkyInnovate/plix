import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/publish_fingerprint.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/publish/s40_publish_sheet.dart';
import 'package:plix/features/publish/widgets/update_prompt.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// FR-PUB-06: a Live document changed after publishing says so, and offers Update / Not now.
void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('plix_fp'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> later() => Future<void>.delayed(const Duration(milliseconds: 20)); // a new modified time

  test('changed since publishing: edits count, an undo back to the same bytes does not', () async {
    final pdf = File('${dir.path}/doc.pdf')..writeAsStringSync('%PDF-1.7 four pages');
    final published = (await PublishFingerprint.read(pdf.path))!;
    var rec = PublishRecord(resourceId: 'r1', published: published, type: 'Lecture notes');

    expect((await PublishFingerprint.check(pdf.path, rec)).changed, isFalse);

    await later();
    pdf.writeAsStringSync('%PDF-1.7 six pages'); // pages added
    var drift = await PublishFingerprint.check(pdf.path, rec);
    expect(drift.changed, isTrue);
    expect(drift.prompt, isTrue);

    // Not now: hidden for this version of the file…
    rec = rec.copyWith(dismissedSha: drift.current!.sha256, seen: drift.current);
    drift = await PublishFingerprint.check(pdf.path, rec);
    expect(drift.changed, isTrue);
    expect(drift.prompt, isFalse);

    // …and back on the next change.
    await later();
    pdf.writeAsStringSync('%PDF-1.7 six pages, one rotated');
    drift = await PublishFingerprint.check(pdf.path, rec);
    expect(drift.prompt, isTrue);

    // T1 Undo puts the published bytes back (new modified time, same content): not a change.
    await later();
    pdf.writeAsStringSync('%PDF-1.7 four pages');
    expect((await PublishFingerprint.check(pdf.path, rec)).changed, isFalse);

    // A missing file never shows the prompt on a guess.
    expect((await PublishFingerprint.check('${dir.path}/gone.pdf', rec)).changed, isFalse);
  });

  test('records survive a restart', () {
    const fp = PdfFingerprint(size: 10, modifiedMs: 5, sha256: 'abc');
    final all = {
      'doc_1': const PublishRecord(resourceId: 'r1', published: fp, type: 'Textbook', licence: 'open_licence', sourceUrl: 'https://x.org', year: '2025', level: '200 level', courseCode: 'MTH 101', dismissedSha: 'def'),
    };
    final back = PublishRecord.decodeAll(PublishRecord.encodeAll(all))['doc_1']!;
    expect(back.resourceId, 'r1');
    expect(back.published.sha256, 'abc');
    expect(back.licence, 'open_licence');
    expect(back.level, '200 level');
    expect(back.dismissedSha, 'def');
    expect(PublishRecord.decodeAll('not json'), isEmpty);
  });

  testWidgets('S12 prompt: shows after a change, Not now hides it, the status line stays', (t) async {
    SharedPreferences.setMockInitialValues({});
    late AppSession session;
    late File pdf;
    await t.runAsync(() async {
      session = AppSession();
      await session.ready;
      pdf = File('${dir.path}/doc.pdf')..writeAsStringSync('%PDF-1.7 four pages');
    });
    final doc = PlixDocument(id: 'doc_x', title: 'MTH 101 notes', pages: 4, mb: 1, updatedAt: DateTime(2026, 12, 1), pageImages: [pdf.path]);
    session.documents.add(doc);
    final fp = await t.runAsync(() => PublishFingerprint.read(pdf.path));
    session.publishDocument('doc_x', type: 'Lecture notes', courseCode: 'MTH 101', resourceId: 'r1', record: PublishRecord(resourceId: 'r1', published: fp!));
    final live = session.documents.firstWhere((d) => d.id == 'doc_x');
    expect(live.status, 'live');

    Future<void> show(PlixDocument d) async {
      await t.pumpWidget(MaterialApp(
        theme: plixAppTheme(Brightness.light),
        home: Scaffold(body: PublishUpdatePrompt(session: session, doc: d)),
      ));
      // the check is a few awaits of real file work (exists, stat, hash on an isolate): let each one land
      for (var i = 0; i < 8; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
    }

    await show(live);
    expect(find.text('Changed since publishing'), findsNothing);

    await t.runAsync(() async {
      await later();
      pdf.writeAsStringSync('%PDF-1.7 six pages');
    });
    await show(live.copyWith(pages: 6));
    expect(find.text('Changed since publishing'), findsOneWidget);
    expect(find.text('You changed this after publishing. Update the published version?'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);

    await t.tap(find.text('Not now'));
    await t.pump();
    expect(find.text('Update'), findsNothing);
    expect(find.text('Changed since publishing'), findsOneWidget);
    expect(session.publishRecord('doc_x')!.dismissedSha, isNotNull);
    await t.pump(const Duration(seconds: 1)); // the Library's coalesced save
  });

  testWidgets('S40 opens in update mode for a Live document, its answers filled in', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    late AppSession session;
    await t.runAsync(() async {
      session = AppSession();
      await session.ready;
    });
    session.documents.add(PlixDocument(id: 'doc_x', title: 'MTH 101 past questions', pages: 2, mb: 1, updatedAt: DateTime(2026, 12, 1)));
    session.publishDocument('doc_x', type: 'Past questions', courseCode: 'MTH 101', resourceId: 'r1',
        record: const PublishRecord(
          resourceId: 'r1',
          published: PdfFingerprint(size: 1, modifiedMs: 1, sha256: 'a'),
          type: 'Past questions',
          courseCode: 'MTH 101',
          level: '200 level',
          year: '2025',
        ));
    await t.pumpWidget(MaterialApp(
      theme: plixAppTheme(Brightness.light),
      home: Scaffold(body: S40PublishSheet(session: session, docId: 'doc_x')),
    ));
    await t.pump();
    expect(find.text('Update published version'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('MTH 101'), findsOneWidget);
    expect(find.text('200 level'), findsOneWidget);
    expect(find.text('2025'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
  });
}

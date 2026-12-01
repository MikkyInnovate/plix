// The safety net: Recently deleted (soft delete, 30 days), per-document History and the local Activity log. Real file
// work in a temp folder (path_provider points there); PDFium is never touched (the page writers are swapped).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/activity_log.dart';
import 'package:plix/core/services/doc_history.dart';
import 'package:plix/core/services/document_files.dart';
import 'package:plix/core/services/publish_fingerprint.dart';
import 'package:plix/core/services/trash.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/library/widgets/page_order.dart';
import 'package:plix/features/me/s66_activity_screen.dart' show groupActivity;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ActivityLog.resetForTest();
    root = Directory.systemTemp.createTempSync('safety_net');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => root.path,
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  /// A scanned document on disk: doc.pdf + one picture per page, each holding its own text so a restore can be read.
  Future<PlixDocument> makeDoc(String id, {int pages = 3, String pdf = 'pdf v1'}) async {
    final dir = await DocumentFiles.docPagesDir(id);
    for (var i = 1; i <= pages; i++) {
      File('${dir.path}/page_${i.toString().padLeft(3, '0')}.jpg').writeAsStringSync('page $i');
    }
    final path = await DocumentFiles.docPdfPath(id);
    File(path).writeAsStringSync(pdf);
    return PlixDocument(
      id: id,
      title: 'MTH 101 notes',
      pages: pages,
      mb: 1.2,
      updatedAt: DateTime(2026, 11, 30),
      folder: 'MTH 101',
      courseCode: 'MTH 101',
      status: 'live',
      pageImages: [path],
      sessions: [ClassSession(date: DateTime(2026, 11, 30, 9), pageCount: pages)],
    );
  }

  Future<List<String>> pictures(String id) async {
    final dir = await DocumentFiles.docPagesDir(id);
    final files = dir.listSync().whereType<File>().toList()..sort((a, b) => a.path.compareTo(b.path));
    return [for (final f in files) f.readAsStringSync()];
  }

  Future<String> pdfText(String id) async => File(await DocumentFiles.docPdfPath(id)).readAsStringSync();

  group('Recently deleted', () {
    test('soft delete moves the folder with its manifest; restore puts it back; purge erases after 30 days', () async {
      final doc = await makeDoc('doc_1');
      final item = TrashItem(doc: doc, deletedAt: DateTime(2026, 12, 1, 10), position: 2);
      await Trash.moveIn(item);

      expect(Directory('${root.path}/${DocumentFiles.docsFolder}/doc_1').existsSync(), isFalse, reason: 'gone from the Library');
      expect(File('${root.path}/${Trash.folder}/doc_1/doc.pdf').readAsStringSync(), 'pdf v1');
      final listed = await Trash.list();
      expect(listed.single.doc.title, 'MTH 101 notes');
      expect(listed.single.position, 2);
      expect(listed.single.daysLeft(DateTime(2026, 12, 1, 12)), 30);
      expect(listed.single.daysLeft(DateTime(2026, 12, 30, 12)), 1);

      final back = await Trash.restore('doc_1');
      expect(back!.doc.id, 'doc_1');
      expect(back.doc.folder, 'MTH 101');
      expect(await pdfText('doc_1'), 'pdf v1');
      expect(await pictures('doc_1'), ['page 1', 'page 2', 'page 3']);
      expect(File('${root.path}/${DocumentFiles.docsFolder}/doc_1/${Trash.manifest}').existsSync(), isFalse);
      expect(await Trash.list(), isEmpty);

      // Deleted again: still there on day 29, erased once 30 days have passed.
      await Trash.moveIn(item);
      expect(await Trash.purge(now: DateTime(2026, 12, 30, 9)), isEmpty);
      expect(await Trash.purge(now: DateTime(2026, 12, 31, 10, 1)), ['doc_1']);
      expect(await Trash.list(), isEmpty);
      expect(Directory('${root.path}/${Trash.folder}/doc_1').existsSync(), isFalse);
      expect(await Trash.restore('doc_1'), isNull, reason: 'nothing left to restore');
    });

    test('AppSession: Delete moves to Recently deleted and logs it; Restore brings the same document back in place', () async {
      final session = AppSession();
      await session.ready;
      final a = await makeDoc('doc_a');
      final b = await makeDoc('doc_b');
      final c = await makeDoc('doc_c');
      session.update((s) => s.documents.addAll([a, b, c]));
      session.publishDocument('doc_b', type: 'Lecture notes', courseCode: 'MTH 101', resourceId: 'r1',
          record: const PublishRecord(resourceId: 'r1', published: PdfFingerprint(size: 6, modifiedMs: 1, sha256: 'h')));

      session.deleteDocument('doc_b');
      expect(session.documents.map((d) => d.id), ['doc_a', 'doc_c']);
      expect(session.trash.single.doc.id, 'doc_b');
      final logged = ActivityLog.entries.value.first;
      expect(logged.kind, ActivityKind.deletedDoc);
      expect(logged.undo!.kind, 'trash');

      expect(await session.restoreFromTrash('doc_b'), isTrue);
      expect(session.documents.map((d) => d.id), ['doc_a', 'doc_b', 'doc_c'], reason: 'its own place again');
      expect(session.documents[1].status, 'live');
      expect(session.publishRecord('doc_b')?.resourceId, 'r1', reason: 'still knows what it was published as');
      expect(session.trash, isEmpty);
      expect(await pdfText('doc_b'), 'pdf v1');
      expect(ActivityLog.entries.value.first.kind, ActivityKind.restored);
      expect(ActivityLog.entries.value.firstWhere((e) => e.id == logged.id).undone, isTrue);

      // Delete now: permanent.
      session.deleteDocument('doc_c');
      await session.eraseFromTrash('doc_c');
      expect(session.trash, isEmpty);
      expect(Directory('${root.path}/${Trash.folder}/doc_c').existsSync(), isFalse);
      expect(await session.restoreFromTrash('doc_c'), isFalse);

      // S21's T1 Undo erases outright.
      session.deleteDocument('doc_a', permanent: true);
      expect(session.trash, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(Directory('${root.path}/${DocumentFiles.docsFolder}/doc_a').existsSync(), isFalse);
    });
  });

  group('History', () {
    test('snapshot → change → restore → restore again (a restore is undoable)', () async {
      final v1 = await makeDoc('doc_h');
      final kept = await DocHistory.snapshot('doc_h', HistoryNote(action: 'deletePage', label: 'Deleted page 2', before: v1, page: 1));
      expect(kept.files, isTrue);
      expect(kept.pages, 3);

      // The delete: a shorter PDF, page 2's picture gone, page 3 renumbered.
      final pages = await DocumentFiles.docPagesDir('doc_h');
      File('${pages.path}/page_002.jpg').deleteSync();
      File('${pages.path}/page_003.jpg').renameSync('${pages.path}/page_002.jpg');
      File(await DocumentFiles.docPdfPath('doc_h')).writeAsStringSync('pdf v2');
      final v2 = v1.copyWith(pages: 2, mb: 0.8);

      final (entry, bytes, beforeRestore) = await DocHistory.restore('doc_h', kept.id, current: v2);
      expect(entry.label, 'Deleted page 2');
      expect(bytes, 'pdf v1'.length);
      expect(await pdfText('doc_h'), 'pdf v1');
      expect(await pictures('doc_h'), ['page 1', 'page 2', 'page 3']);
      expect(entry.applyTo(v2).pages, 3);
      expect(entry.applyTo(v2).sessions.single.pageCount, 3);

      final list = await DocHistory.list('doc_h');
      expect(list.first.label, 'Restored a version', reason: 'the state before the restore is a version too');
      expect(list.first.id, beforeRestore);

      // Restore the restore: back to the two-page document.
      await DocHistory.restore('doc_h', beforeRestore!, current: entry.applyTo(v2));
      expect(await pdfText('doc_h'), 'pdf v2');
      expect(await pictures('doc_h'), ['page 1', 'page 3']);
      expect((await DocHistory.list('doc_h')).length, 3);
    });

    test('a rename keeps only the name; restoring it changes the title, not the files', () async {
      final doc = await makeDoc('doc_r');
      final e = await DocHistory.snapshot('doc_r', HistoryNote(action: 'rename', label: 'Renamed from MTH 101 notes', before: doc), files: false);
      expect(e.bytes, 0);
      File(await DocumentFiles.docPdfPath('doc_r')).writeAsStringSync('pdf v2');
      final (entry, bytes, _) = await DocHistory.restore('doc_r', e.id, current: doc.copyWith(title: 'Maths'));
      expect(bytes, 0);
      expect(await pdfText('doc_r'), 'pdf v2', reason: 'the files are left alone');
      expect(entry.applyTo(doc.copyWith(title: 'Maths')).title, 'MTH 101 notes');
    });

    test('keeps the newest ${DocHistory.maxPerDoc} versions of a document', () async {
      final doc = await makeDoc('doc_p', pages: 1);
      for (var i = 0; i < DocHistory.maxPerDoc + 3; i++) {
        await DocHistory.snapshot('doc_p', HistoryNote(action: 'editPage', label: 'Edited page $i', before: doc));
      }
      final list = await DocHistory.list('doc_p');
      expect(list.length, DocHistory.maxPerDoc);
      expect(list.first.label, 'Edited page ${DocHistory.maxPerDoc + 2}');
      expect(list.last.label, 'Edited page 3');
    });

    test('PageOrder.deletePage keeps a version first; the snackbar Undo restores it and leaves no trace', () async {
      final doc = await makeDoc('doc_d');
      PageOrder.deleter = (id, page) async {
        // What the real delete does to the files, without PDFium.
        final pages = await DocumentFiles.docPagesDir(id);
        File('${pages.path}/page_001.jpg').deleteSync();
        File('${pages.path}/page_002.jpg').renameSync('${pages.path}/page_001.jpg');
        File('${pages.path}/page_003.jpg').renameSync('${pages.path}/page_002.jpg');
        final pdf = File(await DocumentFiles.docPdfPath(id))..writeAsStringSync('pdf without page 1');
        return DeletedPage(docId: id, page: page, backup: '', picture: null, names: const [], bytes: pdf.lengthSync());
      };
      addTearDown(() => PageOrder.deleter = (id, page) => throw UnimplementedError());
      final d = await PageOrder.deletePage('doc_d', 0, note: HistoryNote(action: 'deletePage', label: 'Deleted page 1', before: doc, page: 0));
      expect(d.historyId, isNotNull);
      expect(await pictures('doc_d'), ['page 2', 'page 3']);

      final size = await PageOrder.restorePage(d);
      expect(size, 'pdf v1'.length);
      expect(await pdfText('doc_d'), 'pdf v1');
      expect(await pictures('doc_d'), ['page 1', 'page 2', 'page 3']);
      expect(await DocHistory.list('doc_d'), isEmpty, reason: 'Undo consumes the version it restored');
    });

    test('a write that fails drops the version it kept', () async {
      final doc = await makeDoc('doc_f');
      PageOrder.writer = (id, order) async => throw StateError('disk full');
      await expectLater(PageOrder.save('doc_f', [1, 0, 2], note: HistoryNote(action: 'reorder', label: 'Moved pages', before: doc)), throwsStateError);
      expect(await DocHistory.list('doc_f'), isEmpty);
    });
  });

  group('Activity log', () {
    test('newest first, capped at ${ActivityLog.cap}, saved on this phone and read back', () async {
      await ActivityLog.load();
      for (var i = 0; i < ActivityLog.cap + 20; i++) {
        ActivityLog.add(ActivityKind.downloaded, 'Downloaded $i', target: 'r$i', at: DateTime(2026, 11, 1).add(Duration(minutes: i)));
      }
      expect(ActivityLog.entries.value.length, ActivityLog.cap);
      expect(ActivityLog.entries.value.first.title, 'Downloaded ${ActivityLog.cap + 19}');
      final undoable = ActivityLog.add(ActivityKind.deletedDoc, 'Deleted MTH 101 notes', target: 'doc_1', undo: const ActivityUndo.trash('doc_1'));
      ActivityLog.markUndone(undoable.id);
      await ActivityLog.flush();

      ActivityLog.resetForTest();
      await ActivityLog.load();
      final back = ActivityLog.entries.value;
      expect(back.length, ActivityLog.cap);
      expect(back.first.title, 'Deleted MTH 101 notes');
      expect(back.first.undo!.docId, 'doc_1');
      expect(back.first.undone, isTrue);
      final raw = (await SharedPreferences.getInstance()).getString(ActivityLog.prefsKey)!;
      expect(raw, contains('Deleted MTH 101 notes'));
    });

    test('opening the same resource again moves its row up instead of adding one', () {
      final t0 = DateTime(2026, 12, 1, 9);
      ActivityLog.add(ActivityKind.opened, 'Opened GST 111 summary', target: 'r1', at: t0, dedupeWithin: const Duration(hours: 6));
      ActivityLog.add(ActivityKind.bookmarked, 'Bookmarked X', target: 'r2', at: t0.add(const Duration(minutes: 1)));
      ActivityLog.add(ActivityKind.opened, 'Opened GST 111 summary', target: 'r1', at: t0.add(const Duration(hours: 1)), dedupeWithin: const Duration(hours: 6));
      expect([for (final e in ActivityLog.entries.value) e.title], ['Opened GST 111 summary', 'Bookmarked X']);
    });

    test('grouped by Today, Yesterday, This week and Earlier', () {
      final now = DateTime(2026, 12, 1, 15);
      ActivityEntry at(DateTime t) => ActivityEntry(id: '${t.millisecondsSinceEpoch}', kind: ActivityKind.renamed, title: 'x', at: t);
      final groups = groupActivity([
        at(DateTime(2026, 11, 20)),
        at(DateTime(2026, 12, 1, 9)),
        at(DateTime(2026, 11, 30, 23)),
        at(DateTime(2026, 11, 27)),
        at(DateTime(2026, 12, 1, 14)),
      ], now);
      expect([for (final (k, v) in groups) (k, v.length)], [('Today', 2), ('Yesterday', 1), ('This week', 1), ('Earlier', 1)]);
      expect(groups.first.$2.first.at.hour, 14, reason: 'newest first');
    });

    test('a rename logs with an Undo that points at the kept name', () async {
      final session = AppSession();
      await session.ready;
      final doc = await makeDoc('doc_n');
      session.update((s) => s.documents.add(doc));
      session.renameDocument('doc_n', 'Maths');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final e = ActivityLog.entries.value.firstWhere((e) => e.kind == ActivityKind.renamed);
      expect(e.title, 'Renamed MTH 101 notes to Maths');
      final version = await DocHistory.find('doc_n', e.undo!.entryId!);
      expect(version!.title, 'MTH 101 notes');
    });
  });
}

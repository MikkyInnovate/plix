// Renders of Activity (S66), Recently deleted (S67), the Me and Library ways in, and S12's History sheet, light and dark at
// 390 x 844. Not part of the normal run (no _test suffix).
//   flutter test test/parity/activity_shots.dart --dart-define=OUT=/some/dir
// ignore_for_file: depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plix/core/services/activity_log.dart';
import 'package:plix/core/services/doc_history.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/mock_data.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/library/s12_document_screen.dart';
import 'package:plix/features/library/widgets/history_sheet.dart';

import 'parity_harness.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-shots/activity');

PlixDocument _doc(String id, String title, int pages, double mb) => PlixDocument(
      id: id,
      title: title,
      pages: pages,
      mb: mb,
      updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      courseCode: title.split(' ').take(2).join(' '),
      sessions: [ClassSession(date: DateTime.now().subtract(const Duration(days: 1)), pageCount: pages)],
    );

HistoryEntry _version(String id, String action, String label, Duration ago, int pages) => HistoryEntry(
      id: id,
      docId: 'doc_bch',
      action: action,
      label: label,
      at: DateTime.now().subtract(ago),
      bytes: 1,
      files: action != 'rename',
      meta: {'title': 'BCH 201 notes', 'pages': pages, 'mb': 2.1, 'sessions': const []},
      dir: '/nowhere',
    );

void _seed(AppSession s) {
  final now = DateTime.now();
  s.update((s) => s.documents.insertAll(0, [_doc('doc_bch', 'BCH 201 notes', 14, 2.1), _doc('doc_old', 'GST 112 handout', 6, 0.9), _doc('doc_lab', 'CHM 102 lab notes', 9, 1.4)]));
  s.deleteDocument('doc_old'); // into Recently deleted (the files move fails quietly here: no disk)
  s.deleteDocument('doc_lab');
  ActivityLog.resetForTest();
  final res = MockData.savedResources.first;
  ActivityLog.add(ActivityKind.signedIn, 'Signed in as @ifeoma', at: now.subtract(const Duration(days: 9)));
  ActivityLog.add(ActivityKind.published, 'Published MTH 101 notes', route: '/library/doc/mth101', at: now.subtract(const Duration(days: 8)));
  ActivityLog.add(ActivityKind.downloaded, 'Downloaded ${res.title}', route: '/explore/r/${res.id}', at: now.subtract(const Duration(days: 4, hours: 3)));
  ActivityLog.add(ActivityKind.addedPages, 'Added 3 pages to BCH 201 notes', route: '/library/doc/doc_bch', at: now.subtract(const Duration(days: 3)));
  ActivityLog.add(ActivityKind.helped, 'Your notes helped someone (+1 helped)', route: '/me', at: now.subtract(const Duration(days: 1, hours: 2)));
  ActivityLog.add(ActivityKind.received, '@kemi sent you CHM 101 practical guide', route: '/library?tab=shared', at: now.subtract(const Duration(days: 1, hours: 5)));
  ActivityLog.add(ActivityKind.deletedDoc, 'Deleted CHM 102 lab notes', route: '/me/activity/deleted', undo: const ActivityUndo.trash('doc_lab'), at: now.subtract(const Duration(hours: 5)));
  ActivityLog.add(ActivityKind.opened, 'Opened GST 111 summary', route: '/explore/r/r2', at: now.subtract(const Duration(hours: 2)));
  ActivityLog.add(ActivityKind.editedPage, 'Edited page 2 of BCH 201 notes', route: '/library/doc/doc_bch', undo: const ActivityUndo.history('doc_bch', 'v2'), at: now.subtract(const Duration(minutes: 10)));
  ActivityLog.add(ActivityKind.deletedPage, 'Deleted page 4 of BCH 201 notes', route: '/library/doc/doc_bch', undo: const ActivityUndo.history('doc_bch', 'v1'), at: now.subtract(const Duration(minutes: 2)));
}

/// Me first, then the screen pushed on it, as a student gets there.
Future<AppSession> _open(WidgetTester t, {required String then, required Brightness theme, void Function(AppSession s)? seed}) async {
  final s = await pumpPlix(t, at: '/me', theme: theme, seed: seed);
  GoRouter.of(t.element(find.byType(Scaffold).last)).push(then);
  await settleReal(t);
  return s;
}

void main() {
  setUpAll(() async {
    await loadPlixFonts();
    await initFakeSupabase();
    historyLister = (id) async => id != 'doc_bch'
        ? const []
        : [
            _version('v1', 'deletePage', 'Deleted page 4', const Duration(minutes: 2), 15),
            _version('v2', 'editPage', 'Edited page 2', const Duration(minutes: 10), 15),
            _version('v3', 'rename', 'Renamed from BCH notes', const Duration(hours: 3), 15),
            _version('v4', 'addPages', 'Added 3 pages', const Duration(days: 1, hours: 2), 12),
          ];
  });

  for (final theme in Brightness.values) {
    final tag = theme.name;
    testWidgets('S66 Activity $tag', (t) async {
      await _open(t, then: '/me/activity', theme: theme, seed: _seed);
      await settleReal(t);
      await shoot(t, '$_out/s66-activity-$tag.png');
      await endApp(t);
    });

    testWidgets('S67 Recently deleted $tag', (t) async {
      await _open(t, then: '/me/activity/deleted', theme: theme, seed: _seed);
      await shoot(t, '$_out/s67-recently-deleted-$tag.png');
      await endApp(t);
    });

    testWidgets('S67 empty $tag', (t) async {
      await _open(t, then: '/me/activity/deleted', theme: theme);
      await shoot(t, '$_out/s67-empty-$tag.png');
      await endApp(t);
    });

    testWidgets('S66 empty $tag', (t) async {
      await _open(t, then: '/me/activity', theme: theme, seed: (_) => ActivityLog.resetForTest());
      await shoot(t, '$_out/s66-empty-$tag.png');
      await endApp(t);
    });

    testWidgets('S60 Me with Activity $tag', (t) async {
      await pumpPlix(t, at: '/me', theme: theme, seed: _seed);
      await shoot(t, '$_out/s60-me-$tag.png');
      await endApp(t);
    });

    testWidgets('S10 Library with Recently deleted $tag', (t) async {
      await pumpPlix(t, at: '/library', theme: theme, seed: _seed);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await settleReal(t, 3);
      await shoot(t, '$_out/s10-library-deleted-$tag.png');
      await endApp(t);
    });

    testWidgets('S12 History sheet $tag', (t) async {
      final s = await pumpPlix(t, at: 'push:/library/doc/doc_bch', theme: theme, seed: _seed);
      showHistorySheet(t.element(find.byType(S12DocumentScreen)), s, 'doc_bch');
      await settleReal(t);
      await shoot(t, '$_out/s12-history-$tag.png');
      await endApp(t);
    });
  }
}

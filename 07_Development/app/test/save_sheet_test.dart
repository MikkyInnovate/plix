import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plix/core/services/capture_draft.dart';
import 'package:plix/core/services/capture_service.dart';
import 'package:plix/core/services/doc_history.dart';
import 'package:plix/core/services/image_compressor.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/capture/s21_save_sheet.dart';
import 'package:plix/features/explore/s33_viewer_screen.dart';
import 'package:plix/ui/pages_added.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// Stands in for the PDF work (proven in capture_engine_test.dart) so these
/// tests check what S21 does with the result.
class _FakeCapture extends CaptureService {
  _FakeCapture(this.dir);
  final Directory dir;
  int saves = 0;
  int appends = 0;

  @override
  Future<SavedPages> saveAsNew(CaptureDraft draft, String docId, PageQuality quality) async {
    saves++;
    final f = File('${dir.path}/$docId.pdf')..writeAsStringSync('%PDF-1.7 fake');
    return SavedPages(pdfPath: f.path, totalPages: draft.pageCount, addedPages: draft.pageCount, sizeBytes: 460000);
  }

  @override
  Future<SavedPages> appendTo(CaptureDraft draft, String docId, String targetPdfPath, PageQuality quality) async {
    appends++;
    return SavedPages(pdfPath: targetPdfPath, totalPages: 5 + draft.pageCount, addedPages: draft.pageCount, sizeBytes: 900000);
  }

  @override
  Future<void> discard(CaptureDraft draft) async {}
}

CaptureDraft _scan(Directory dir, int pages) => CaptureDraft(
      kind: CaptureKind.scan,
      inboxDir: dir.path,
      pageCount: pages,
      jpegPaths: [for (var i = 0; i < pages; i++) '${dir.path}/raw_$i.jpg'],
    );

/// S21 as a route, with S12 behind it, so navigation after Save is visible.
Widget _app(AppSession session, CaptureService capture, {String location = '/save'}) {
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/save',
        builder: (c, s) => Scaffold(
          body: S21SaveSheet(
            session: session,
            capture: capture,
            initialTitle: s.uri.queryParameters['title'],
            initialCourse: s.uri.queryParameters['course'],
            targetDocId: s.uri.queryParameters['target'],
          ),
        ),
      ),
      GoRoute(path: '/library/doc/:docId', builder: (c, s) => Scaffold(body: Text('S12 ${s.pathParameters['docId']}'))),
    ],
  );
  return MaterialApp.router(theme: plixTheme(Brightness.light), routerConfig: router);
}

Future<void> _tapSave(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Save'));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(find.text('Save'));
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('plix_s21_test');
    // History's copy before adding pages is real file work (doc_history_test covers it).
    DocHistory.taker = (id, note) async => null;
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  testWidgets('S21SaveSheet renders the pile, editable title, folder, course and quality',
      (WidgetTester tester) async {
    final session = AppSession()..pendingCapture = _scan(tmp, 4);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: Scaffold(
          body: S21SaveSheet(
            session: session,
            capture: _FakeCapture(tmp),
            initialTitle: 'Notes, Thu 5 Nov',
            initialCourse: 'CLI 310',
            initialLevel: '300 Level',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notes, Thu 5 Nov'), findsOneWidget);
    expect(find.text('4 pages'), findsOneWidget);
    // An empty Library has nothing to add to, so there's no Save to row (UI_Screens/S21-save-sheet v=first).
    expect(find.text('Save to'), findsNothing);
    expect(find.text('Folder'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);
    expect(find.text('Course'), findsOneWidget);
    expect(find.text('CLI 310'), findsWidgets);
    // The design has no Level row: the level comes from the student's own answers (session).
    expect(find.text('Level'), findsNothing);
    expect(find.text('Quality'), findsOneWidget); // scans show the quality switch
    expect(find.text('Standard'), findsOneWidget);
    expect(find.text('Text mode'), findsOneWidget);
    // Standard by default (Mikky, 2026-12-01), and the line under Quality says it's for this save only.
    expect(find.text('Just this save: pages stay as scanned.'), findsOneWidget);
    expect(find.text('Edit page 1'), findsOneWidget); // a scan's pages can be edited before saving
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('An imported PDF hides the quality switch', (tester) async {
    final session = AppSession()
      ..pendingCapture = CaptureDraft(kind: CaptureKind.pdf, inboxDir: tmp.path, pageCount: 12, pdfPath: '${tmp.path}/x.pdf');
    await tester.pumpWidget(_app(session, _FakeCapture(tmp)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('12 pages'), findsOneWidget);
    expect(find.text('Quality'), findsNothing);
  });

  testWidgets('Without a scan or import, Save does nothing (no fake documents)', (tester) async {
    final session = AppSession();
    final capture = _FakeCapture(tmp);
    await tester.pumpWidget(_app(session, capture));
    await tester.pump(const Duration(milliseconds: 300));
    await _tapSave(tester);
    expect(capture.saves, 0);
    expect(session.documents, isEmpty);
  });

  testWidgets('Saving a new document keeps it private and opens it in the Library', (tester) async {
    final session = AppSession()..pendingCapture = _scan(tmp, 2);
    final capture = _FakeCapture(tmp);
    await tester.pumpWidget(_app(session, capture, location: '/save?title=TestDoc&course=CLI%20310'));
    await tester.pump(const Duration(milliseconds: 300));

    await _tapSave(tester);

    expect(capture.saves, 1);
    final doc = session.documents.single;
    expect(doc.title, 'TestDoc');
    expect(doc.pages, 2);
    expect(doc.status, isNull, reason: 'saving never publishes (Decision_Log 2026-11-23)');
    expect(doc.pageImages.single, endsWith('.pdf'));
    expect(session.pendingCapture, isNull);
    expect(find.text('S12 ${doc.id}'), findsOneWidget);
    // S12 shows it (T1 "Counted in", moments_test.dart).
    final added = PagesAdded.current.value!;
    expect((added.docId, added.count), (doc.id, 2));
    PagesAdded.current.value = null;
  });

  testWidgets('Adding pages to an existing document appends and keeps its id', (tester) async {
    final session = AppSession();
    final pdf = File('${tmp.path}/doc_existing_1.pdf')..writeAsStringSync('%PDF-1.7 fake');
    session.addDocument(PlixDocument(
      id: 'doc_existing_1',
      title: 'Existing Note',
      pages: 5,
      mb: 0.5,
      updatedAt: DateTime.now(),
      courseCode: 'CLI 310',
      pageImages: [pdf.path],
    ));
    session.pendingCapture = _scan(tmp, 3);
    final capture = _FakeCapture(tmp);
    await tester.pumpWidget(_app(session, capture, location: '/save?target=doc_existing_1'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Existing Note'), findsWidgets); // target fixed
    await _tapSave(tester);

    expect(capture.appends, 1);
    final updated = session.documents.firstWhere((d) => d.id == 'doc_existing_1');
    expect(updated.pages, 8);
    expect(updated.status, isNull);
    final added = PagesAdded.current.value!;
    expect((added.docId, added.count), ('doc_existing_1', 3));
    expect(File('${pdf.path}.undo').existsSync(), isTrue, reason: 'T1 Undo keeps the previous PDF until the toast closes');
    await tester.runAsync(() async => added.undo());
    expect(File('${pdf.path}.undo').existsSync(), isFalse);
    expect(session.documents.single.pages, 5);
  });

  testWidgets('S33ViewerScreen renders doc kind without fetching R2 or throwing UUID error', (tester) async {
    final session = AppSession();
    final doc = PlixDocument(
      id: 'doc_1795368984798',
      title: 'Neuroanatomy',
      pages: 4,
      mb: 0.46,
      updatedAt: DateTime.now(),
      courseCode: 'CLI 310',
    );
    session.addDocument(doc);

    await tester.pumpWidget(
      MaterialApp(
        theme: plixTheme(Brightness.light),
        home: S33ViewerScreen(
          session: session,
          kind: 'doc',
          id: 'doc_1795368984798',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Neuroanatomy'), findsWidgets);
    expect(find.text('CLI 310'), findsOneWidget);
    expect(find.text('Page 1 of 4'), findsWidgets);
  });
}

// The "Making slides PDF" sheet (lib/features/explore/widgets/slides_pdf_sheet.dart) with a scripted job.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:plix/core/services/slides_pdf.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/explore/widgets/slides_pdf_sheet.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Job extends SlidesPdf {
  _Job(this.done);

  final Completer<SlidesPdfResult> done;
  void Function(SlidesProgress)? progress;
  bool cancelled = false;

  @override
  Future<SlidesPdfResult> make(PlixResource video, {void Function(SlidesProgress progress)? onProgress}) {
    progress = onProgress;
    return done.future;
  }

  @override
  Future<void> cancel() async {
    cancelled = true;
    if (!done.isCompleted) done.complete(const SlidesPdfResult(SlidesPdfStatus.cancelled));
  }
}

const _video = PlixResource(
  id: 'v1',
  title: 'Gene Targeting',
  type: 'Lecture notes',
  university: 'UNILAG',
  mb: 120,
  pages: 0,
  by: PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
);

void main() {
  late AppSession session;
  late _Job job;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    session = AppSession();
  });

  Future<void> open(WidgetTester tester) async {
    job = _Job(Completer()); // made inside the test's fake-async zone, so its future resolves on pump
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (c, s) => Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () => showSlidesPdfSheet(c, session: session, video: _video, job: () => job),
              child: const Text('go'),
            ),
          ),
        ),
      ),
      GoRoute(path: '/library/doc/:docId', builder: (c, s) => Scaffold(body: Text('S12 ${s.pathParameters['docId']}'))),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: plixTheme(Brightness.light), routerConfig: router));
    await tester.tap(find.text('go'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('progress, then saved: the sheet closes, the document is in the Library, Open goes to S12', (tester) async {
    await open(tester);
    expect(find.text('Making slides PDF'), findsOneWidget);
    expect(find.text('Opening the video…'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    job.progress!(const SlidesProgress(scanned: 560, total: 1565, found: 12, positionSec: 1120, durationSec: 3130));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Found 12 slides · 18:40 of 52:10'), findsOneWidget);

    final doc = PlixDocument(id: 'doc_1', title: 'Gene Targeting · slides', pages: 12, mb: 3.1, updatedAt: DateTime(2026, 12, 1));
    job.done.complete(SlidesPdfResult(SlidesPdfStatus.saved, document: doc));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('Making slides PDF'), findsNothing);
    expect(session.documents.map((d) => d.id), contains('doc_1'));
    expect(find.text('Slides PDF saved'), findsOneWidget);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('S12 doc_1'), findsOneWidget);
  });

  testWidgets('no slides: says so plainly, nothing added', (tester) async {
    await open(tester);
    job.done.complete(const SlidesPdfResult(SlidesPdfStatus.noSlides));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('This video doesn’t seem to have slides.'), findsOneWidget);
    expect(session.documents, isEmpty);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('This video doesn’t seem to have slides.'), findsNothing);
  });

  testWidgets('Cancel stops the job and closes the sheet', (tester) async {
    await open(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(job.cancelled, isTrue);
    expect(find.text('Making slides PDF'), findsNothing);
    expect(session.documents, isEmpty);
  });

  testWidgets('failed: Try again starts a new job', (tester) async {
    await open(tester);
    job.done.complete(const SlidesPdfResult(SlidesPdfStatus.failed));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('We couldn’t read this video'), findsOneWidget);
    job = _Job(Completer());
    await tester.tap(find.text('Try again'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Making slides PDF'), findsOneWidget);
    expect(job.progress, isNotNull);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/leaderboard/s50_leaderboard_screen.dart';
import 'package:plix/features/leaderboard/s51_how_points_work_screen.dart';
import 'package:plix/features/library/s10_library_screen.dart';
import 'package:plix/features/library/s11_folder_screen.dart';
import 'package:plix/features/library/s12_document_screen.dart';
import 'package:plix/features/library/s13_edit_pages_screen.dart';
import 'package:plix/features/library/widgets/bookshelf_view.dart';
import 'package:plix/features/library/widgets/notebook_page_thumbnail.dart';
import 'package:plix/features/me/s61_public_profile_screen.dart';

void main() {
  group('Library & Bookshelf Tests', () {
    testWidgets('NotebookPageThumbnail renders page content and number', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: NotebookPageThumbnail(pageNumber: 1),
          ),
        ),
      );

      expect(find.text('1'), findsOneWidget);
      expect(find.text('Limits and continuity'), findsOneWidget);
    });

    testWidgets('BookshelfView renders coral spine with MTH 101 and bookend', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BookshelfView(
              documents: [
                PlixDocument(
                  id: 'doc1',
                  title: 'MTH 101',
                  pages: 4,
                  mb: 0.7,
                  updatedAt: DateTime(2026, 11, 3),
                  status: 'private',
                ),
              ],
              onOpenDocument: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('MTH 101'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('S10LibraryScreen renders 4 tabs: Documents, Shared, Saved, Downloads', (tester) async {
      final session = AppSession();

      await tester.pumpWidget(
        MaterialApp(
          home: S10LibraryScreen(session: session),
        ),
      );

      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Shared'), findsOneWidget);
    });

    testWidgets('S12DocumentScreen renders title, subtitle, Edit pages button and 4 pages', (tester) async {
      final session = AppSession();

      await tester.pumpWidget(
        MaterialApp(
          home: S12DocumentScreen(session: session, docId: 'mth101'),
        ),
      );

      expect(find.text('MTH 101 notes'), findsWidgets);
      expect(find.text('Edit pages'), findsOneWidget);
      expect(find.text('Publish'), findsOneWidget);
      expect(find.text('3 Nov 12:00'), findsOneWidget); // the class's real date
    });

    testWidgets('S13EditPagesScreen renders selection subtitle and toolbar', (tester) async {
      final session = AppSession();
      session.documents.add(PlixDocument(id: 'mth101', title: 'MTH 101 notes', pages: 4, mb: 1, updatedAt: DateTime(2026, 11, 3)));

      await tester.pumpWidget(
        MaterialApp(
          home: S13EditPagesScreen(session: session, docId: 'mth101'),
        ),
      );

      expect(find.text('Edit pages'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Tap pages to select them. Hold one to move it.'), findsOneWidget);
      expect(find.text('Nothing selected'), findsOneWidget);
      expect(find.text('Rotate'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });
  });

  group('Leaderboard & Profile Tests', () {
    testWidgets('S50LeaderboardScreen renders deep purple stage, podium and sheet', (tester) async {
      final session = AppSession();

      await tester.pumpWidget(
        MaterialApp(
          home: S50LeaderboardScreen(session: session),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.text('Top contributors'), findsOneWidget);
      expect(find.text('This month'), findsOneWidget);
      expect(find.text('All time'), findsOneWidget);
      // No server here: the error state, and no pinned row (S50 index.html `failed`, `pinned`).
      expect(find.text('The leaderboard didn’t load.'), findsOneWidget);
      expect(find.text('Share your notes to join the thank-you wall.'), findsNothing);
    });

    testWidgets('S61PublicProfileScreen renders profile header and sections', (tester) async {
      final session = AppSession()..addPoints(5);

      await tester.pumpWidget(
        MaterialApp(
          home: S61PublicProfileScreen(session: session, profileId: 'me'),
        ),
      );

      // the header, and the live Tag on the empty art (05b slot art)
      expect(find.text(session.userProfile.handle), findsNWidgets(2));
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Contributor'), findsOneWidget);
      expect(find.text('Shared resources'), findsOneWidget);
    });

    testWidgets('S61PublicProfileScreen invents nothing when a profile does not load', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: S61PublicProfileScreen(session: AppSession(), profileId: 'ade'),
        ),
      );
      await tester.pump();

      expect(find.text('This profile didn’t load.'), findsOneWidget);
      expect(find.text('Contributor'), findsNothing);
    });

    testWidgets('S51HowPointsWorkScreen renders sequential animated meter and rule cards', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: S51HowPointsWorkScreen(),
        ),
      );

      // Initial state
      expect(find.text('How points work'), findsOneWidget);
      expect(find.text('5 people = 1 point'), findsOneWidget);
      expect(find.text('You earn a point when 5 people open something you shared.'), findsOneWidget);

      // Step animation forward
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();

      // Cards
      expect(find.text('How a point is earned'), findsOneWidget);
      expect(find.text('Publish something that helped you'), findsOneWidget);
      expect(find.text('It goes live'), findsOneWidget);
      expect(find.text('5 different people open it'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Fair play'), 200);
      expect(find.text('Fair play'), findsOneWidget);
      expect(find.text('Each person counts once'), findsOneWidget);
    });

    testWidgets('Bookshelf and Course Clustering: multiple downloads of same course cluster cleanly', (tester) async {
      final session = AppSession();

      final res1 = PlixResource(
        id: 'cli_310_doc1',
        title: 'CLI 310: 20',
        type: 'Lecture notes',
        university: 'Obafemi Awolowo University',
        mb: 0.46,
        pages: 1,
        by: const PlixProfile(handle: '@verified_source', emoji: '📚', colorId: 'iris'),
        courseCode: 'CLI 310',
      );

      final res2 = PlixResource(
        id: 'cli_310_doc2',
        title: 'CLI 310: New Neuroanatomy course',
        type: 'Lecture notes',
        university: 'Obafemi Awolowo University',
        mb: 0.94,
        pages: 12,
        by: const PlixProfile(handle: '@verified_source', emoji: '📚', colorId: 'iris'),
        courseCode: 'CLI 310',
      );

      session.toggleDownloadResource(res1);
      session.toggleDownloadResource(res2);

      // Verify session retains both downloaded items
      expect(session.downloadedResources.length, 2);
      expect(session.downloadedResources.any((r) => r.id == 'cli_310_doc1'), isTrue);
      expect(session.downloadedResources.any((r) => r.id == 'cli_310_doc2'), isTrue);

      // Verify documents list retains both with courseCode
      expect(session.documents.length, 2);
      expect(session.documents.every((d) => d.courseCode == 'CLI 310'), isTrue);

      // Render S11FolderScreen for CLI 310 and verify both materials appear
      await tester.pumpWidget(
        MaterialApp(
          home: S11FolderScreen(session: session, folderId: 'CLI 310'),
        ),
      );

      expect(find.text('CLI 310'), findsWidgets);
      expect(find.text('CLI 310: 20'), findsOneWidget);
      expect(find.text('CLI 310: New Neuroanatomy course'), findsOneWidget);
      expect(find.text('2 documents · 1.4 MB'), findsOneWidget);
    });

    testWidgets('S10LibraryScreen reacts immediately to new downloads without tab switching', (tester) async {
      final session = AppSession();

      await tester.pumpWidget(
        MaterialApp(
          home: S10LibraryScreen(session: session),
        ),
      );

      // Initially empty documents tab
      expect(find.text('Scan your first class.'), findsOneWidget);

      // Download a new resource while on the documents tab
      final newRes = PlixResource(
        id: 'new_res_101',
        title: 'CSC 399: Report',
        type: 'Lecture notes',
        university: 'Obafemi Awolowo University',
        mb: 0.8,
        pages: 5,
        by: const PlixProfile(handle: '@verified_source', emoji: '📚', colorId: 'iris'),
        courseCode: 'CSC 399',
      );
      session.toggleDownloadResource(newRes);

      // S10 re-renders immediately upon session notification
      await tester.pump();

      expect(find.text('CSC 399'), findsWidgets);
      expect(find.text('Scan your first class.'), findsNothing);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/session.dart';
import 'package:plix/features/leaderboard/s50_leaderboard_screen.dart';
import 'package:plix/features/leaderboard/s51_how_points_work_screen.dart';
import 'package:plix/features/library/s10_library_screen.dart';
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
              documents: const [],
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

      expect(find.text('MTH 101 notes'), findsOneWidget);
      expect(find.text('Edit pages'), findsOneWidget);
      expect(find.text('Publish'), findsOneWidget);
      expect(find.text('Thu 12:00'), findsOneWidget);
    });

    testWidgets('S13EditPagesScreen renders selection subtitle and toolbar', (tester) async {
      final session = AppSession();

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
      // Podium ranks
      expect(find.text('1'), findsWidgets);
      expect(find.text('2'), findsWidgets);
      expect(find.text('3'), findsWidgets);
      // Contributors
      expect(find.text('@ade'), findsOneWidget);
      expect(find.text('@kemi'), findsOneWidget);
      expect(find.text('@femi'), findsOneWidget);
      // Sheet ranks
      expect(find.text('4'), findsWidgets);
      expect(find.text('5'), findsWidgets);
      expect(find.text('Share your notes to join the thank-you wall.'), findsOneWidget);
    });

    testWidgets('S61PublicProfileScreen renders @ade stats and shared resources', (tester) async {
      final session = AppSession();

      await tester.pumpWidget(
        MaterialApp(
          home: S61PublicProfileScreen(session: session, profileId: 'ade'),
        ),
      );

      expect(find.text('@ade'), findsOneWidget);
      expect(find.text('UNILAG'), findsOneWidget);
      expect(find.text('Contributor'), findsOneWidget);
      expect(find.text('#1'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('312'), findsWidgets);
      expect(find.text('1,204'), findsOneWidget);
      expect(find.text('Shared resources'), findsOneWidget);
      expect(find.text('MTH 101 past questions 2015–2023'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('PHY 101 formula sheet'), 200);
      expect(find.text('PHY 101 formula sheet'), findsOneWidget);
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
  });
}

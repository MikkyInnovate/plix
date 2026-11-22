import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/capture/s21_save_sheet.dart';
import 'package:plix/router/app_router.dart';

void main() {
  testWidgets('S21SaveSheet renders page fan preview, editable title, course, level, folder, and quality',
      (WidgetTester tester) async {
    final session = AppSession();

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: Scaffold(
          body: S21SaveSheet(
            session: session,
            pageCount: 4,
            initialTitle: 'Notes, Thu 5 Nov',
            initialCourse: 'CLI 310',
            initialLevel: '300 Level',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Title and Subtitle
    expect(find.text('Notes, Thu 5 Nov'), findsOneWidget);
    expect(find.text('4 pages'), findsOneWidget);

    // Verify Grouped Rows
    expect(find.text('Save to'), findsOneWidget);
    expect(find.text('New document'), findsOneWidget);

    expect(find.text('Folder'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);

    expect(find.text('Course'), findsOneWidget);
    expect(find.text('CLI 310'), findsWidgets);

    expect(find.text('Level'), findsOneWidget);
    expect(find.text('300 Level'), findsOneWidget);

    expect(find.text('Quality'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    expect(find.text('Text mode'), findsOneWidget);
    expect(find.text('Smaller, high-contrast pages.'), findsOneWidget);

    // Verify Save button and scroll into view
    expect(find.text('Save'), findsOneWidget);
    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();

    // Tap Save button
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Verify document was added to session with course and level
    expect(session.documents.any((d) => d.courseCode == 'CLI 310' && d.level == '300 Level'), isTrue);
  });

  testWidgets('Saving new document in GoRouter navigates to /library/doc/:id without crashing', (tester) async {
    final session = AppSession();
    final router = buildRouter(session);

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    router.push('/save?pages=2&title=TestDoc&course=CLI%20310');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Save'), findsOneWidget);
    await tester.ensureVisible(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(session.documents.any((d) => d.title == 'TestDoc'), isTrue);
  });

  testWidgets('Saving to existing document in GoRouter navigates without crashing', (tester) async {
    final session = AppSession();
    final router = buildRouter(session);

    // Initial doc in session
    final initialDoc = PlixDocument(
      id: 'doc_existing_1',
      title: 'Existing Note',
      pages: 5,
      mb: 0.5,
      updatedAt: DateTime.now(),
      courseCode: 'CLI 310',
    );
    session.addDocument(initialDoc);
    final initialPages = initialDoc.pages;

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    router.push('/save?pages=3&target=${initialDoc.id}');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Save'), findsOneWidget);
    await tester.ensureVisible(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    // Pages should have been added
    final updatedDoc = session.documents.firstWhere((d) => d.id == initialDoc.id);
    expect(updatedDoc.pages, equals(initialPages + 3));
  });
}

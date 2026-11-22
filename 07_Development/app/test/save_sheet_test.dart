import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/session.dart';
import 'package:plix/features/capture/s21_save_sheet.dart';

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

    // Verify page fan badge "4 / 4"
    expect(find.text('4 / 4'), findsOneWidget);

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
}

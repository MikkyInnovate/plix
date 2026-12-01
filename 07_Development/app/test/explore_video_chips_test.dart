import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/explore/widgets/card_page_thumb.dart';
import 'package:plix/features/explore/widgets/plix_material_card.dart';
import 'package:plix/features/explore/widgets/video_playlist.dart';
import 'package:plix/features/explore/widgets/resource_type_counts.dart';
import 'package:plix/ui/plix_app_theme.dart';

void main() {
  PlixResource res(String type, String path, {double mb = 1}) => PlixResource(
        id: path,
        title: 'ZOO 101 $path',
        type: type,
        university: '',
        mb: mb,
        pages: 4,
        by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
        filePath: path,
        courseCode: 'ZOO 101',
      );

  test('videos are their own type, never lecture notes, and count in All', () {
    final list = [
      res('past_questions', 'a/pq1.pdf'),
      res('lecture_notes', 'a/n1.pdf'),
      res('lecture_notes', 'a/n2.pdf'),
      res('lecture_notes', 'a/v1.mp4'),
      res('lecture_notes', 'a/v2.MOV'),
      res('lecture_notes', 'a/v3.3gp'),
      res('textbook', 'a/t.pdf'),
    ];
    expect(ResourceTypeCounts.of(list), {'Past questions': 1, 'Videos': 3, 'Lecture notes': 2, 'Textbook': 1});
    expect(ResourceTypeCounts.labels(list), ['All 7', 'Past questions 1', 'Videos 3', 'Lecture notes 2', 'Textbook 1']);
  });

  test('no videos, no Videos chip; an unknown path is not a video', () {
    final list = [res('lecture_notes', 'a/n1.pdf'), res('lecture_notes', ''), res('lecture_notes', 'a/mp4.pdf')];
    expect(ResourceTypeCounts.labels(list), ['All 3', 'Lecture notes 3']);
  });

  testWidgets('a video card is a square cover with a play mark and a "Video · size" line', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: plixAppTheme(Brightness.light),
      home: Scaffold(
        body: Column(children: [
          PlixMaterialCard(resource: res('lecture_notes', 'x/lecture.mp4', mb: 48), onTap: () {}),
          PlixMaterialCard(resource: res('lecture_notes', 'x/notes.pdf'), onTap: () {}),
        ]),
      ),
    ));
    expect(find.byType(VideoThumb), findsOneWidget);
    expect(find.textContaining('Video · 48.0 MB'), findsOneWidget);
    expect(find.textContaining('Lecture notes · 4 pages'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Video, ZOO 101 x/lecture\.mp4, .*play$')), findsOneWidget);
  });

  for (final b in Brightness.values) {
    testWidgets('a document card shows its course cover until the page is in ($b)', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: plixAppTheme(b),
        home: Scaffold(body: PlixMaterialCard(resource: res('lecture_notes', 'x/notes.pdf'), onTap: () {})),
      ));
      await tester.pump();
      expect(find.byType(CourseCover), findsOneWidget);
      expect(find.text('ZOO'), findsOneWidget);
      expect(find.text('101'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('a subject keeps its tint', () {
    expect(CourseCover.tintFor('EEE 302').id, CourseCover.tintFor('EEE 101').id);
  });
}

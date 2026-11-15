import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/explore/widgets/course_cluster_card.dart';

void main() {
  test('RadialFillClipper computes clip path properly', () {
    const clipperZero = RadialFillClipper(0.0);
    final pathZero = clipperZero.getClip(const Size(160, 120));
    expect(pathZero.getBounds(), Rect.zero);

    const clipperHalf = RadialFillClipper(0.5);
    final pathHalf = clipperHalf.getClip(const Size(160, 120));
    expect(pathHalf.getBounds().isEmpty, isFalse);

    const clipperFull = RadialFillClipper(1.0);
    final pathFull = clipperFull.getClip(const Size(160, 120));
    expect(pathFull.getBounds(), const Rect.fromLTWH(0, 0, 160, 120));
  });

  testWidgets('CourseClusterCard renders course details and responds to selection',
      (WidgetTester tester) async {
    bool selected = false;
    final item = CourseClusterItem(
      code: 'STA 301',
      title: 'Inference',
      resourcesCount: 2,
      stickerAsset: 'assets/images/covers/statistics.svg',
      resources: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return CourseClusterCard(
                item: item,
                isSelected: selected,
                onTap: () {
                  setState(() {
                    selected = !selected;
                  });
                },
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('STA 301'), findsOneWidget);
    expect(find.text('Inference'), findsOneWidget);
    expect(find.text('2 resources'), findsOneWidget);

    // Tap to select
    await tester.tap(find.text('STA 301'));
    await tester.pumpAndSettle();

    expect(selected, isTrue);
  });
}


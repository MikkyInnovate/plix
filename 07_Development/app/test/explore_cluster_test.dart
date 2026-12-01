import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/explore/widgets/course_cluster_card.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix/ui/unfold.dart';

void main() {
  CourseClusterItem course(String code, int n) =>
      CourseClusterItem(code: code, title: 'Inference', resourcesCount: n, stickerAsset: 'assets/images/covers/statistics.svg', resources: const []);

  testWidgets('a course tile names its course and toggles', (tester) async {
    bool selected = false;
    await tester.pumpWidget(MaterialApp(
      theme: plixAppTheme(Brightness.light),
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) =>
              CourseClusterCard(item: course('STA 301', 2), isSelected: selected, onTap: () => setState(() => selected = !selected)),
        ),
      ),
    ));

    expect(find.text('STA 301'), findsOneWidget);
    expect(find.text('Inference'), findsOneWidget);
    expect(find.text('2 resources'), findsOneWidget);
    Color code() => tester.widget<Text>(find.text('STA 301')).style!.color!;
    final rest = code();

    await tester.tap(find.text('STA 301'));
    await tester.pumpAndSettle();
    expect(selected, isTrue);
    expect(code(), isNot(rest), reason: 'the words go light on the dark that spread from the sticker');

    await tester.tap(find.text('STA 301'));
    await tester.pumpAndSettle();
    expect(selected, isFalse);
    expect(code(), rest);
  });

  testWidgets('one resource is singular and none is Coming soon', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: plixAppTheme(Brightness.light),
      home: Scaffold(
        body: Column(children: [
          CourseClusterCard(item: course('STA 301', 1), isSelected: false, onTap: () {}),
          CourseClusterCard(item: course('STA 303', 0), isSelected: false, onTap: () {}),
        ]),
      ),
    ));
    expect(find.text('1 resource'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
  });

  testWidgets('Unfold pushes what is below down, then takes it back', (tester) async {
    String? open;
    late StateSetter set;
    await tester.pumpWidget(MaterialApp(
      theme: plixAppTheme(Brightness.light),
      home: Scaffold(
        body: StatefulBuilder(builder: (context, s) {
          set = s;
          return Column(children: [
            Unfold(id: open, child: open == null ? null : const SizedBox(height: 120, width: double.infinity)),
            const Text('below'),
          ]);
        }),
      ),
    ));
    final double at = tester.getTopLeft(find.text('below')).dy;
    set(() => open = 'a');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final double mid = tester.getTopLeft(find.text('below')).dy;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('below')).dy, closeTo(at + 120, 0.5));
    expect(mid, inExclusiveRange(at - 1, at + 120));
    set(() => open = null);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('below')).dy, closeTo(at, 0.5));
  });
}

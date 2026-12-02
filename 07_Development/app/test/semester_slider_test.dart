import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/onboarding/widgets/semester_slider.dart';
import 'package:plix/ui/plix_app_theme.dart';

Future<List<int>> _pump(WidgetTester t, {int index = 2, bool touched = false, bool reduce = false}) async {
  final picks = <int>[];
  var i = index;
  var on = touched;
  await t.pumpWidget(MaterialApp(
    theme: plixAppTheme(Brightness.light),
    home: MediaQuery(
      data: MediaQueryData(size: const Size(390, 844), disableAnimations: reduce),
      child: Scaffold(
        body: StatefulBuilder(
          builder: (context, set) => SemesterSlider(
            index: i,
            touched: on,
            onChanged: (n) => set(() {
              picks.add(n);
              i = n;
              on = true;
            }),
          ),
        ),
      ),
    ),
  ));
  return picks;
}

/// A stop on the track (the readout above can show the same word).
Offset _stop(WidgetTester t, String s) => t.getCenter(find.text(s).last);

void main() {
  testWidgets('a tap on a stop picks it, pops the label and ticks', (t) async {
    final ticks = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'HapticFeedback.vibrate') ticks.add(c.arguments as String);
      return null;
    });
    final picks = await _pump(t);
    expect(find.text('Both semesters'), findsOneWidget);
    await t.tapAt(_stop(t, '1st'));
    await t.pump(const Duration(milliseconds: 100));
    expect(picks.last, 0);
    await t.pumpAndSettle();
    expect(find.text('First semester'), findsOneWidget);
    expect(find.text('st'), findsOneWidget); // the superscript
    expect(ticks, isNotEmpty);
  });

  testWidgets('a tap on the stop already showing still answers', (t) async {
    final picks = await _pump(t);
    await t.tapAt(_stop(t, 'Both'));
    await t.pumpAndSettle();
    expect(picks, [2]);
  });

  testWidgets('dragging the thumb moves the pick', (t) async {
    final picks = await _pump(t, index: 0, touched: true);
    await t.dragFrom(_stop(t, '1st'), Offset(_stop(t, '2nd').dx - _stop(t, '1st').dx, 0));
    await t.pumpAndSettle();
    expect(picks.last, 1);
    expect(find.text('Second semester'), findsOneWidget);
  });

  testWidgets('one adjustable slider for screen readers', (t) async {
    final h = t.ensureSemantics();
    final picks = await _pump(t, index: 1, touched: true);
    final node = t.getSemantics(find.byType(SemesterSlider));
    expect(node.value, 'Second semester');
    expect(node.increasedValue, 'Both semesters');
    expect(node.decreasedValue, 'First semester');
    node.owner!.performAction(node.id, SemanticsAction.increase);
    await t.pumpAndSettle();
    expect(picks.last, 2);
    h.dispose();
  });

  testWidgets('arrow keys step through the stops; reduce motion still lands', (t) async {
    final picks = await _pump(t, index: 0, touched: true, reduce: true);
    await t.tapAt(_stop(t, '1st'));
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await t.pumpAndSettle();
    expect(picks.last, 1);
    await t.sendKeyEvent(LogicalKeyboardKey.end);
    await t.pumpAndSettle();
    expect(picks.last, 2);
    expect(find.text('Both semesters'), findsOneWidget);
  });
}

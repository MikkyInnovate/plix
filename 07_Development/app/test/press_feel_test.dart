import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix/ui/press_scale.dart';
import 'package:plix/ui/spread_tile.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// A quick tap inside a scroll view still gives, and a drag doesn't tap.
void main() {
  Widget host(Widget child) => MaterialApp(
        theme: plixAppTheme(Brightness.light),
        home: Scaffold(body: ListView(children: [SizedBox(height: 120, child: child), const SizedBox(height: 2000)])),
      );

  testWidgets('PressScale gives on a 20 ms tap in a list', (t) async {
    var taps = 0;
    await t.pumpWidget(host(PressScale(onTap: () => taps++, child: const Text('go'))));
    double low = 1;
    void read() {
      final m = t.widget<ScaleTransition>(find.descendant(of: find.byType(PressScale), matching: find.byType(ScaleTransition)));
      if (m.scale.value < low) low = m.scale.value;
    }

    final g = await t.startGesture(t.getCenter(find.text('go')));
    await t.pump(const Duration(milliseconds: 20));
    await g.up();
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 10));
      read();
    }
    expect(taps, 1);
    expect(low, lessThan(1));
    read();
    expect(t.widget<ScaleTransition>(find.descendant(of: find.byType(PressScale), matching: find.byType(ScaleTransition))).scale.value,
        closeTo(1, 0.001));
  });

  testWidgets('a drag lets go without a tap', (t) async {
    var taps = 0;
    await t.pumpWidget(host(SpreadTile(
      selected: false,
      onTap: () => taps++,
      art: const SizedBox(),
      artRect: (s) => const Rect.fromLTWH(0, 0, 24, 24),
      builder: (c, a, b) => const Text('tile'),
    )));
    await t.drag(find.text('tile'), const Offset(0, -60));
    await t.pumpAndSettle();
    expect(taps, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets('PlixLift: the squish springs past rest, the shadow never does', (t) async {
    await t.pumpWidget(host(PlixLift(child: FilledButton(onPressed: () {}, child: const Text('Continue')))));
    final g = await t.startGesture(t.getCenter(find.text('Continue')));
    await t.pumpAndSettle();
    double sx() => t
        .widgetList<Transform>(find.descendant(of: find.byType(PlixLift), matching: find.byType(Transform)))
        .first
        .transform
        .entry(0, 0);
    expect(sx(), closeTo(PlixPress.scaleX, 0.001));
    await g.up();
    double low = 2;
    await t.pump();
    for (var i = 0; i < 70; i++) {
      await t.pump(const Duration(milliseconds: 10));
      if (sx() < low) low = sx();
    }
    expect(low, lessThan(1));
    expect(sx(), closeTo(1, 0.001));
    expect(t.takeException(), isNull);
  });
}

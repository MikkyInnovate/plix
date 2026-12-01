import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/app.dart';
import 'package:plix/core/session.dart';
import 'package:plix/features/me/s62_settings_screen.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the saved theme survives a restart and drives MaterialApp', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await AppSession().setThemeMode(ThemeMode.light);
    final session = AppSession();
    await session.loadThemeMode();
    await tester.pumpWidget(PlixApp(session: session));
    ThemeMode? mode() => tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode;
    expect(mode(), ThemeMode.light);
    await session.setThemeMode(ThemeMode.dark);
    await tester.pump();
    expect(mode(), ThemeMode.dark);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('tapping Light in Settings sets the theme', (tester) async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
    tester.view.physicalSize = const Size(2400, 6000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final session = AppSession();
    await session.loadThemeMode();
    await tester.pumpWidget(MaterialApp(
      theme: plixTheme(Brightness.light),
      home: S62SettingsScreen(session: session),
    ));
    await tester.pump(const Duration(seconds: 1));
    // The test font is taller than Plix Sans, so the app-icon tiles overflow here.
    tester.takeException();
    await tester.tapAt(tester.getCenter(find.text('Dark')).translate(0, 0)); // already selected: no change
    expect(session.themeMode.value, ThemeMode.dark);
    final box = tester.getRect(find.ancestor(of: find.text('Dark'), matching: find.byType(Stack)).first);
    await tester.tapAt(Offset(box.left + 26, box.center.dy));
    await tester.pump(const Duration(seconds: 1));
    expect(session.themeMode.value, ThemeMode.light);
    expect((await SharedPreferences.getInstance()).getString('theme_mode'), 'light');
  });
}

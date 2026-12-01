// Renders of the video player's "Add to a course" sheet and Library › Bookmarks › Videos sheet, light and dark, 390 x 844.
// Not part of the normal run (no _test suffix).
//   flutter test test/parity/video_sheets_shots.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/video/saved_videos_row.dart';
import 'package:plix/features/video/video_study_panel.dart';
import 'package:plix/features/video/video_study_store.dart';
import 'package:plix/router/sheet_page.dart';
import 'package:plix/ui/ios_type_scale.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'parity_harness.dart' show loadPlixFonts;

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-videosheets');
const double _dpr = 3;

class _Net extends HttpOverrides {}

Future<void> _pump(WidgetTester t, Brightness b, WidgetBuilder sheet, {String? title}) async {
  t.view.devicePixelRatio = _dpr;
  t.view.physicalSize = const Size(390, 844) * _dpr;
  t.view.padding = const FakeViewPadding(top: 47 * _dpr, bottom: 34 * _dpr);
  t.view.viewPadding = const FakeViewPadding(top: 47 * _dpr, bottom: 34 * _dpr);
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: const Key('shot'),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: plixAppTheme(b),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const IosTypeScaler(TextScaler.noScaling)),
        child: child!,
      ),
      home: Builder(builder: (context) {
        final px = PlixTheme.of(context);
        return Scaffold(
          backgroundColor: px.background,
          body: Center(
            child: TextButton(onPressed: () => showPlixSheet<Object>(context, title: title, builder: sheet), child: const Text('open')),
          ),
        );
      }),
    ),
  ));
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
  // let network thumbnails arrive
  for (var i = 0; i < 20; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump();
  }
  await t.pumpAndSettle();
}

Future<void> _shoot(WidgetTester t, String name) async {
  debugDisableShadows = false;
  void repaint(Element e) {
    e.renderObject?.markNeedsPaint();
    e.visitChildren(repaint);
  }

  repaint(find.byKey(const Key('shot')).evaluate().single);
  await t.pump();
  final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: _dpr);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

final _videos = [
  SavedVideo(id: 'aircAruvnKk', title: 'But what is a neural network? | Deep learning chapter 1', author: '3Blue1Brown', savedAt: DateTime(2026, 12, 1)),
  SavedVideo(id: 'zzzzzzzzzzz', title: 'The Only 37 Minutes You Need To Stop Living Someone Else’s Life', author: 'Aerondight', savedAt: DateTime(2026, 11, 30)),
];

const List<VideoCourse> _courses = [
  (code: 'BCH 401', title: 'Advanced Enzymology'),
  (code: 'BCH 403', title: 'Metabolic Regulations'),
  (code: 'BCH 405', title: 'Plant Biochemistry'),
  (code: 'BCH 407', title: 'Bioinformatics'),
];

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadPlixFonts();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    HttpOverrides.global = _Net();
  });

  for (final b in Brightness.values) {
    final tag = b == Brightness.light ? 'light' : 'dark';
    testWidgets('course $tag', (t) async {
      await _pump(t, b, (_) => VideoCoursePicker(current: 'BCH 405', courses: Future.value(_courses)));
      await _shoot(t, 'course-$tag');
    });
    testWidgets('course none $tag', (t) async {
      await _pump(t, b, (_) => VideoCoursePicker(current: null, courses: Future.value(_courses)));
      await _shoot(t, 'course-none-$tag');
    });
    testWidgets('videos $tag', (t) async {
      await _pump(t, b, (_) => SavedVideosList(videos: _videos, onOpen: (_) {}), title: 'Videos');
      await _shoot(t, 'videos-$tag');
      final g = await t.startGesture(t.getCenter(find.text('Aerondight')));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(-20, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await _shoot(t, 'videos-swipe-$tag');
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(-20, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await t.pumpAndSettle();
      await _shoot(t, 'videos-removed-$tag');
    });
  }
}

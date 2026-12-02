// Renders of an opened course's Videos (09_Launch/picks/video-cards.html, B · Playlist) and its All list, light and
// dark, 390 x 844 at 3x, in a stand-in Explore frame. Not part of the normal run (no _test suffix).
//   flutter test test/parity/playlist_shots.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/explore/widgets/plix_material_card.dart';
import 'package:plix/features/explore/widgets/results_filter_bar.dart' show FilterChipFace;
import 'package:plix/features/explore/widgets/video_playlist.dart';
import 'package:plix/ui/ios_type_scale.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:plix_design_system/plix_design_system.dart';

// The fonts as parity_harness.dart loads them, copied so this doesn't pull in the whole app router.
Future<void> _font(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    if (!File(f).existsSync()) continue;
    loader.addFont(File(f).readAsBytes().then((b) => ByteData.sublistView(b)));
  }
  await loader.load();
}

Future<void> loadPlixFonts() async {
  const ds = '../../03_Brand_Identity/shared/design-system/flutter/fonts';
  const weights = ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'];
  for (final f in ['SNPro', 'PlixSans']) {
    final files = [for (final w in weights) '$ds/$f-$w.ttf'];
    await _font('packages/plix_design_system/$f', files);
    await _font(f, files);
  }
  await _font('Roboto', [for (final w in weights) '$ds/SNPro-$w.ttf']);
  final home = Platform.environment['HOME'];
  final ph = '$home/.pub-cache/hosted/pub.dev/phosphor_flutter-2.1.0/lib/fonts';
  for (final (fam, f) in const [('PhosphorRegular', 'Phosphor'), ('PhosphorFill', 'Phosphor-Fill'), ('PhosphorBold', 'Phosphor-Bold')]) {
    await _font('packages/phosphor_flutter/$fam', ['$ph/$f.ttf']);
  }
}

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-playlist');
const double _dpr = 3;

PlixResource _v(int i, String title, double mb, {String path = 'v.mp4', String type = 'lecture_notes'}) => PlixResource(
      id: 'v$i',
      title: title,
      type: type,
      university: '',
      mb: mb,
      pages: 6,
      by: const PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
      filePath: path,
      courseCode: 'MOB 401',
    );

final _videos = [
  _v(0, 'MOB 401: Gene Knockout Gene Knockdown And Gene Knockin', 50.0),
  _v(1, 'MOB 401: Gene Targeting Knock Out Knock In', 42.2),
  _v(2, 'MOB 401: The Basics Of Transgenic Mice Pronuclear Injection', 21.8),
  _v(3, 'MOB 401: Gene Expression And Its Regulation', 36.4),
  _v(4, 'MOB 401: RNA Interference And Gene Silencing', 18.9),
];
final _docs = [
  _v(10, 'MOB 401 Gene Manipulation Notes', 2.1, path: 'n.pdf'),
  _v(11, 'MOB 401 2023/24 Exam', 0.8, path: 'e.pdf', type: 'past_questions'),
];

Future<void> _pump(WidgetTester t, Brightness b, {required bool videos}) async {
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
        final all = [_docs[1], _videos[0], _docs[0], _videos[1], _videos[2]];
        return Scaffold(
          backgroundColor: px.background,
          appBar: AppBar(title: const Text('Explore'), backgroundColor: px.background),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 120),
            children: [
              Row(children: [
                Expanded(child: Text('MOB 401', style: PlixType.titleLarge.copyWith(color: px.ink))),
                Text('19 resources', style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
              ]),
              const SizedBox(height: PlixSpace.s5),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final c in ['All 19', 'Past questions 8', 'Videos 5', 'Lecture notes 6']) ...[
                    FilterChipFace(label: c, on: videos ? c.startsWith('Videos') : c.startsWith('All'), onTap: () {}),
                    const SizedBox(width: PlixSpace.s3),
                  ],
                ]),
              ),
              const SizedBox(height: PlixSpace.s5),
              if (videos)
                VideoPlaylist(videos: _videos, onDetails: (_) {})
              else
                for (final r in all) PlixMaterialCard(resource: r, onTap: () {}),
            ],
          ),
        );
      }),
    ),
  ));
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await t.pump(const Duration(milliseconds: 100));
  }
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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadPlixFonts();
  });

  for (final b in Brightness.values) {
    testWidgets('videos ${b.name}', (t) async {
      VideoNames.nowPlaying.value = null;
      await _pump(t, b, videos: true);
      await _shoot(t, 'videos-${b.name}');
    });
    testWidgets('videos playing ${b.name}', (t) async {
      VideoNames.nowPlaying.value = 'v2';
      await _pump(t, b, videos: true);
      await _shoot(t, 'videos-playing-${b.name}');
      VideoNames.nowPlaying.value = null;
    });
    testWidgets('all ${b.name}', (t) async {
      await _pump(t, b, videos: false);
      await _shoot(t, 'all-${b.name}');
    });
  }
}

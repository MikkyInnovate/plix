// Offscreen renders of real screens for design parity checks. Not part of the normal run (no _test suffix).
//   flutter test test/parity/shots.dart --dart-define=OUT=/some/dir [--dart-define=ONLY=s30,s32] [--dart-define=THEME=dark]
// Real SN Pro, Plix Sans, Phosphor and Apple Color Emoji are loaded, so the text metrics match a phone.
// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/mock_data.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/router/app_router.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  // Bare TextStyles fall back to the platform face; SN Pro stands in, as on iOS the shape is close.
  await _font('Roboto', [for (final w in weights) '$ds/SNPro-$w.ttf']);
  final home = Platform.environment['HOME'];
  final ph = '$home/.pub-cache/hosted/pub.dev/phosphor_flutter-2.1.0/lib/fonts';
  for (final (fam, f) in const [('Phosphor', 'Phosphor'), ('PhosphorRegular', 'Phosphor'), ('PhosphorFill', 'Phosphor-Fill'), ('PhosphorBold', 'Phosphor-Bold'), ('PhosphorLight', 'Phosphor-Light'), ('PhosphorThin', 'Phosphor-Thin'), ('PhosphorDuotone', 'Phosphor-Duotone')]) {
    await _font('packages/phosphor_flutter/$fam', ['$ph/$f.ttf']);
  }
  await _font('MaterialIcons', ['$home/development/f338/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  // A package text style prefixes its fallback families, so both names are registered.
  for (final f in ['Apple Color Emoji', 'packages/plix_design_system/Apple Color Emoji']) {
    await _font(f, ['/System/Library/Fonts/Apple Color Emoji.ttc']);
  }
}

List<Map<String, Object?>> _resources(String? course) => [
      for (final (i, r) in const [
        ('MTH 101 past questions 2019 to 2024', 'past_questions', 'MTH 101', 18),
        ('MTH 101 lecture notes, weeks 1 to 6', 'lecture_notes', 'MTH 101', 24),
        ('CHM 101 practical report guide', 'study_materials', 'CHM 101', 9),
        ('GST 111 summary', 'study_materials', 'GST 111', 6),
      ].indexed)
        if (course == null || r.$3.replaceAll(' ', '') == course)
          {
            'id': '00000000-0000-4000-8000-00000000000$i',
            'title': r.$1,
            'type': r.$2,
            'course_code_display': r.$3,
            'level': '100',
            'page_count': r.$4,
            'size_bytes': 2200000 + i * 400000,
            'published_at': '2026-11-0${i + 1}T09:00:00Z',
          },
    ];

/// Supabase over a canned client: nothing leaves this machine.
Future<void> initFakeSupabase({bool fail = false}) async {
  SharedPreferences.setMockInitialValues({});
  final client = MockClient((req) async {
    http.Response json(Object? o) => http.Response(jsonEncode(o), 200, headers: {'content-type': 'application/json'}, request: req);
    final p = req.url.path;
    if (fail) return http.Response('{}', 500, request: req);
    if (p.endsWith('/resources')) {
      final id = req.url.queryParameters['id'];
      if (id != null) return json(_resources(null).where((r) => id.endsWith(r['id']! as String)).toList());
      return json(_resources(req.url.queryParameters['course_code_norm']?.replaceFirst('eq.', '')));
    }
    if (p.endsWith('/catalogue_courses')) {
      return json([
        for (final (c, t) in const [('MTH 101', 'Elementary Mathematics I'), ('CHM 101', 'General Chemistry I'), ('GST 111', 'Use of English')])
          {'id': c, 'institution_id': 'x', 'department_id': 'd', 'level': '100', 'semester': 1, 'code_display': c, 'title': t, 'units': 3, 'status': 'active'},
      ]);
    }
    if (p.endsWith('/profiles') && req.url.queryParameters['id'] == null) {
      return json([
        for (final (h, e, c, u, pts, n) in const [
          ('ade', '🍊', 'coral', 'UNILAG', 42, 312), ('kemi', '🧪', 'teal', 'OAU', 32, 240), ('femi', '🎧', 'sand', 'UNN', 24, 180),
          ('tolu', '🐝', 'butter', 'UNILAG', 19, 95), ('wanjiru', '🎻', 'iris', 'University of Nairobi', 16, 80), ('chidi', '🐢', 'aqua', 'UNN', 14, 70),
        ])
          {'handle': h, 'emoji': e, 'colour_id': c, 'university': u, 'points': pts, 'helped_count': n},
      ]);
    }
    return json(<Object>[]);
  });
  await Supabase.initialize(url: 'http://localhost:9', publishableKey: 'test', httpClient: client, authOptions: const FlutterAuthClientOptions(detectSessionInUri: false, autoRefreshToken: false, localStorage: EmptyLocalStorage()));
}

Future<AppSession> pumpPlix(
  WidgetTester t, {
  required String at,
  Brightness theme = Brightness.light,
  bool member = true,
  bool docs = true,
  bool firstRun = false,
  Size size = const Size(390, 844),
  double textScale = 1,
  Map<String, Object> prefs = const {},
  void Function(AppSession s)? seed,
}) async {
  SharedPreferences.setMockInitialValues({
    'theme_mode': theme.name,
    if (!firstRun) 'onboarding_seen': true,
    'signed_in': member,
    'tag_emoji': '🦒',
    'tag_colour': 'apricot',
    'tag_handle': '@ifeoma',
    'chosen_level': '100 Level',
    'chosen_university': 'University of Nigeria, Nsukka',
    'chosen_department': 'Mathematics',
    ...prefs,
  });
  t.view.devicePixelRatio = 2;
  t.view.physicalSize = size * 2;
  t.view.padding = const FakeViewPadding(top: 47 * 2, bottom: 34 * 2);
  t.view.viewPadding = const FakeViewPadding(top: 47 * 2, bottom: 34 * 2);
  addTearDown(t.view.reset);
  late final AppSession session;
  await t.runAsync(() async {
    session = AppSession();
    await session.loadThemeMode();
    await session.ready;
  });
  // PlixApp's own MaterialApp, plus an emoji fallback: the test engine has no system font fallback.
  ThemeData themed(Brightness b) {
    final base = plixAppTheme(b);
    return base.copyWith(textTheme: base.textTheme.apply(fontFamilyFallback: const ['Apple Color Emoji']));
  }

  await t.pumpWidget(RepaintBoundary(
    key: const Key('shot'),
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: themed(theme),
      routerConfig: buildRouter(session),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  ));
  await t.pump();
  await settleReal(t, 2); // the session's own async load finishes before it's seeded
  session.update((s) {
    if (docs) {
      s.documents.addAll(MockData.initialDocuments);
      s.folders.addAll(MockData.initialFolders);
      s.savedResources.addAll(MockData.savedResources);
      s.downloadedResources.addAll(MockData.downloadedResources);
      s.sharedItems.addAll(MockData.sharedItems);
      s.sharedItems.add(PlixSharedItem(
        id: 'rq1', title: 'SMA 101 past questions 2018 to 2024', sender: MockData.people['wanjiru']!, mb: 1.9, pages: 14, date: DateTime(2026, 11, 5), isRequest: true));
    }
  });
  seed?.call(session);
  final ctx = t.element(find.byType(Scaffold).first);
  if (at.startsWith('push:')) {
    GoRouter.of(ctx).push(at.substring(5));
  } else {
    GoRouter.of(ctx).go(at);
  }
  await settleReal(t);
  return session;
}

/// Lets SVGs, mock HTTP and entrance motion finish.
Future<void> settleReal(WidgetTester t, [int rounds = 10]) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> shoot(WidgetTester t, String file) async {
  // Real blurred shadows, not the test default.
  debugDisableShadows = false;
  find.byKey(const Key('shot')).evaluate().single.markNeedsBuild();
  void repaint(Element e) {
    e.renderObject?.markNeedsPaint();
    e.visitChildren(repaint);
  }
  repaint(find.byKey(const Key('shot')).evaluate().single);
  await t.pump();
  final b = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(file)
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

Future<void> endApp(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 8));
}

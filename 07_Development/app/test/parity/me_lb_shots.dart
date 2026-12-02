// Round 3 renders for Me (S60–S65) and Leaderboard (S50, S51, T3, T4), with the iPhone type scale (IosTypeScaler) and 3x, as on
// an iPhone 12 Pro. Not part of the normal run (no _test suffix).
//   flutter test test/parity/me_lb_shots.dart --dart-define=OUT=/some/dir [--dart-define=ONLY=s50,s62] [--dart-define=THEME=dark]
// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:plix/core/session.dart';
import 'package:plix/data/mock_data.dart';
import 'package:plix/features/leaderboard/t3_helped_moment.dart';
import 'package:plix/features/me/legal_screen.dart';
import 'package:plix/router/app_router.dart';
import 'package:plix/ui/ios_type_scale.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'parity_harness.dart' show loadPlixFonts, settleReal, endApp;

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-shots');
const _only = String.fromEnvironment('ONLY');
const _theme = String.fromEnvironment('THEME', defaultValue: 'light');
const double _dpr = 3;

bool _emptyBoard = false;

Future<void> _initSupabase() async {
  SharedPreferences.setMockInitialValues({});
  final client = MockClient((req) async {
    http.Response json(Object? o) => http.Response(jsonEncode(o), 200, headers: {'content-type': 'application/json'}, request: req);
    if (req.url.path.endsWith('/profiles')) {
      if (_emptyBoard) return json(<Object>[]);
      return json([
        for (final (h, e, c, u, pts, n) in const [
          ('ade', '🍊', 'coral', 'UNILAG', 42, 312), ('kemi', '🧪', 'teal', 'OAU', 32, 240), ('femi', '🎧', 'sand', 'UNN', 24, 180),
          ('tolu', '🐝', 'butter', 'UNILAG', 19, 95), ('wanjiru', '🎻', 'iris', 'University of Nairobi', 16, 80), ('chidi', '🐢', 'aqua', 'UNN', 1488, 70),
        ])
          {'handle': h, 'emoji': e, 'colour_id': c, 'university': u, 'points': pts, 'helped_count': n},
      ]);
    }
    return json(<Object>[]);
  });
  await Supabase.initialize(url: 'http://localhost:9', publishableKey: 'test', httpClient: client, authOptions: const FlutterAuthClientOptions(detectSessionInUri: false, autoRefreshToken: false, localStorage: EmptyLocalStorage()));
}

Future<AppSession> _pump(WidgetTester t, String at, {bool member = true, Brightness theme = Brightness.light}) async {
  SharedPreferences.setMockInitialValues({
    'theme_mode': theme.name,
    'onboarding_seen': true,
    'signed_in': member,
    'tag_emoji': '🦒',
    'tag_colour': 'apricot',
    'tag_handle': '@ifeoma',
    'chosen_level': '100 Level',
    'chosen_university': 'University of Nigeria, Nsukka',
    'chosen_department': 'Mathematics',
  });
  t.view.devicePixelRatio = _dpr;
  t.view.physicalSize = const Size(390, 844) * _dpr;
  t.view.padding = const FakeViewPadding(top: 47 * _dpr, bottom: 34 * _dpr);
  t.view.viewPadding = const FakeViewPadding(top: 47 * _dpr, bottom: 34 * _dpr);
  addTearDown(t.view.reset);
  late final AppSession session;
  await t.runAsync(() async {
    session = AppSession();
    await session.loadThemeMode();
    await session.ready;
  });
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
      // As on an iPhone: the iOS type sizes over the system's 1x.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const IosTypeScaler(TextScaler.noScaling)),
        child: child!,
      ),
    ),
  ));
  await t.pump();
  await settleReal(t, 2);
  session.update((s) {
    s.documents.addAll(MockData.initialDocuments);
    s.folders.addAll(MockData.initialFolders);
  });
  final ctx = t.element(find.byType(Scaffold).first);
  if (at.startsWith('push:')) {
    GoRouter.of(ctx).push(at.substring(5));
  } else {
    GoRouter.of(ctx).go(at);
  }
  await settleReal(t);
  return session;
}

Future<void> _shoot(WidgetTester t, String file) async {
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
    File(file)
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

void main() {
  final names = _only.isEmpty ? <String>{} : _only.split(',').toSet();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await loadPlixFonts();
    await _initSupabase();
  });

  void shot(String name, String at, {bool member = true, bool empty = false, Future<void> Function(WidgetTester t, AppSession s)? then}) {
    if (names.isNotEmpty && !names.contains(name)) return;
    testWidgets(name, (t) async {
      _emptyBoard = empty;
      final errors = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.exceptionAsString().split('\n').first);
      final s = await _pump(t, at, member: member, theme: _theme == 'dark' ? Brightness.dark : Brightness.light);
      if (then != null) await then(t, s);
      await _shoot(t, '$_out/$name.png');
      await endApp(t);
      FlutterError.onError = old;
      t.takeException();
      if (errors.isNotEmpty) debugPrint('$name: ${errors.toSet().take(3).join(' | ')}');
    });
  }

  Future<void> frames(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 20; i++) {
      await t.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> scroll(WidgetTester t, double dy) async {
    await t.drag(find.byType(Scrollable).first, Offset(0, -dy));
    await settleReal(t, 4);
  }

  shot('s50', '/leaderboard');
  shot('s50low', '/leaderboard', then: (t, _) => scroll(t, 400));
  shot('s50g', '/leaderboard', member: false);
  shot('s50e', '/leaderboard', empty: true);
  shot('s50ea', '/leaderboard', empty: true, then: (t, _) async {
    await t.tap(find.text('All time'));
    await settleReal(t, 4);
  });
  shot('s51', '/leaderboard/how-points-work');
  shot('s51low', '/leaderboard/how-points-work', then: (t, _) => scroll(t, 600));
  shot('s60', '/me');
  shot('s60low', '/me', then: (t, _) => scroll(t, 500));
  shot('s60g', '/me', member: false);
  shot('s61', '/leaderboard/profile/ade');
  shot('s62', '/me/settings');
  shot('s62b', '/me/settings', then: (t, _) => scroll(t, 700));
  shot('s62c', '/me/settings', then: (t, _) => scroll(t, 1400));
  shot('s62g', '/me/settings', member: false);
  shot('s62earn', '/me/settings', then: (t, _) async {
    await t.tap(find.text('Blep'));
    await frames(t, 600);
  });
  shot('s62blk', '/me/settings', then: (t, _) async {
    await scroll(t, 420);
    await t.tap(find.text('Blocked handles'));
    await frames(t, 900);
  });
  shot('s62earng', '/me/settings', member: false, then: (t, _) async {
    await t.tap(find.text('Blep'));
    await frames(t, 600);
  });
  shot('s63', 'push:/delete-account');
  Future<void> over(WidgetTester t, Widget page) async {
    t.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => page));
    await frames(t, 900);
    await settleReal(t, 2);
  }

  shot('s64', '/me', then: (t, _) => over(t, const LegalScreen.privacy()));
  shot('s65', '/me', then: (t, _) => over(t, const LegalScreen.terms()));
  shot('t3', '/me', then: (t, s) async {
    T3HelpedMomentDialog.show(t.element(find.byType(Scaffold).first), session: s, course: 'GST 111');
    await frames(t, 600);
    await settleReal(t, 2);
  });
  shot('t4', 'push:/moment/top10');
}

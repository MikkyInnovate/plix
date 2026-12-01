import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/auth/s06_create_tag_screen.dart';
import 'package:plix/features/leaderboard/t3_helped_moment.dart';
import 'package:plix/features/me/legal_screen.dart';
import 'package:plix/ui/pages_added.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'parity_harness.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-shots');
const _only = String.fromEnvironment('ONLY');
final _height = double.parse(const String.fromEnvironment('HEIGHT', defaultValue: '844'));
final _scale = double.parse(const String.fromEnvironment('SCALE', defaultValue: '1'));
const _theme = String.fromEnvironment('THEME', defaultValue: 'light');

void main() {
  final names = _only.isEmpty ? <String>{} : _only.split(',').toSet();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await loadPlixFonts();
    await initFakeSupabase();
  });

  const res = '00000000-0000-4000-8000-000000000000';
  void shot(String name, String at, {bool member = true, bool docs = true, void Function(AppSession s)? seed, Map<String, Object> prefs = const {}, Future<void> Function(WidgetTester t)? then}) {
    if (names.isNotEmpty && !names.contains(name)) return;
    testWidgets(name, (t) async {
      final errors = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.exceptionAsString().split('\n').first);
      await pumpPlix(t, at: at, member: member, docs: docs, seed: seed, prefs: prefs, textScale: _scale, size: Size(390, _height), theme: _theme == 'dark' ? Brightness.dark : Brightness.light);
      if (then != null) await then(t);
      await shoot(t, '$_out/$name.png');
      await endApp(t);
      FlutterError.onError = old;
      t.takeException();
      if (errors.isNotEmpty) debugPrint('$name: ${errors.toSet().take(3).join(' | ')}');
    });
  }

  shot('s30', '/explore');
  shot('s30low', '/explore', then: (t) async {
    await t.drag(find.byType(Scrollable).first, const Offset(0, -520));
    await settleReal(t, 4);
  });
  shot('s31', '/explore/results?q=MTH');
  shot('s31open', '/explore/results?q=MTH', then: (t) async {
    await t.tap(find.text('Type'));
    await settleReal(t, 4);
  });
  shot('s32', '/explore/r/$res');
  shot('s33', 'push:/viewer/resource/$res');
  shot('s34', 'push:/report/$res');
  shot('s10', '/library');
  shot('s10g', '/library', member: false, docs: false);
  shot('s11', '/library/folder/prac');
  shot('s12', '/library/doc/mth101');
  shot('s13', 'push:/edit-pages/mth101');
  shot('s14', '/library/saved');
  shot('s15', '/library/downloads');
  shot('s16', '/library/shared');
  shot('s17', '/library/shared/requests');
  shot('s20', 'push:/scan');
  shot('s21', 'push:/save?pages=4');
  shot('s22', 'push:/import');
  shot('s40', 'push:/publish/mth101');
  shot('s41', 'push:/published/$res');
  shot('s42', 'push:/send?doc=mth101');
  shot('s50', '/leaderboard');
  shot('s51', '/leaderboard/how-points-work');
  shot('s60', '/me');
  shot('s60g', '/me', member: false);
  shot('s61', '/leaderboard/profile/ade');
  shot('s62', '/me/settings');
  shot('s63', 'push:/delete-account');
  shot('s01', '/splash');
  Future<void> frames(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 20; i++) {
      await t.pump(const Duration(milliseconds: 20));
    }
  }

  shot('s01b', '/onboarding/intro');
  shot('s07', '/welcome');
  for (final (n, ms) in const [('s07a', 420), ('s07b', 1250), ('s07c', 1750)]) {
    shot(n, '/welcome', then: (t) async {
      await t.tapAt(t.getCenter(find.bySemanticsLabel('Pull the tab to open').first));
      await frames(t, ms);
    });
  }
  shot('s07d', '/welcome', then: (t) async {
    await t.tapAt(t.getCenter(find.bySemanticsLabel('Pull the tab to open').first));
    await frames(t, 5000);
  });
  PlixDocument notes(String status) => PlixDocument(
        id: 'doc_1',
        title: 'MTH 101 notes',
        pages: 8,
        mb: 1.4,
        updatedAt: DateTime(2026, 11, 5, 12),
        status: status,
        courseCode: 'MTH 101',
        sessions: [ClassSession(date: DateTime(2026, 11, 5, 12), pageCount: 4), ClassSession(date: DateTime(2026, 11, 3, 12), pageCount: 4)],
      );
  for (final (n, ms) in const [('t1a', 620), ('t1', 1600)]) {
    shot(n, '/library/doc/doc_1', docs: false, seed: (s) {
      s.documents.add(notes('private'));
      PagesAdded.announce(PagesAdded(docId: 'doc_1', count: 4, onUndo: () {}));
    }, then: (t) async {
      PagesAdded.announce(PagesAdded(docId: 'doc_1', count: 4, onUndo: () {}));
      await frames(t, ms);
    });
  }
  shot('peel', 'push:/published/doc_1', docs: false, seed: (s) => s.documents.add(notes('live')), then: (t) => frames(t, 1600));
  shot('peelb', 'push:/published/doc_1', docs: false, seed: (s) => s.documents.add(notes('live')), then: (t) async {
    await frames(t, 1600);
    final r = t.getRect(find.bySemanticsLabel('Peel it off').first);
    final g = await t.startGesture(r.topRight + const Offset(-30, 30));
    await g.moveBy(const Offset(-70, 60));
    await frames(t, 60);
  });
  shot('peelc', 'push:/published/doc_1', docs: false, seed: (s) => s.documents.add(notes('live')), then: (t) async {
    await frames(t, 1600);
    await t.tap(find.text('Done').last);
    await frames(t, 900);
  });
  shot('t2', 'push:/published/doc_1', docs: false, prefs: {'peek_moment_seen': true}, seed: (s) => s.documents.add(notes('live')), then: (t) => frames(t, 700));
  shot('s06m', 'push:/tag', then: (t) async {
    final ctx = t.element(find.byType(S06CreateTagScreen));
    Navigator.of(ctx).push(PageRouteBuilder<void>(pageBuilder: (_, __, ___) => TagMoment(emoji: '🦒', handle: '@ifeoma', color: PlixTagColors.byId('apricot'), onDone: () {})));
    await frames(t, 1200);
  });
  Future<void> over(WidgetTester t, Widget page) async {
    t.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => page));
    await frames(t, 900);
    await settleReal(t, 2);
  }

  shot('s64', '/me', then: (t) => over(t, const LegalScreen.privacy()));
  shot('s65', '/me', then: (t) => over(t, const LegalScreen.terms()));
  late AppSession keep;
  shot('t3', '/me', seed: (s) => keep = s, then: (t) async {
    T3HelpedMomentDialog.show(t.element(find.byType(Scaffold).first), session: keep, course: 'GST 111');
    await frames(t, 600);
    await settleReal(t, 2);
  });
  shot('t4', 'push:/moment/top10');
  shot('s13s', 'push:/edit-pages/doc_1', docs: false, seed: (s) => s.documents.add(notes('private')), then: (t) async {
    await t.tap(find.byType(PlixPageTile).at(1));
    await t.tap(find.byType(PlixPageTile).at(3));
    await frames(t, 400);
  });
  shot('s13d', 'push:/edit-pages/doc_1', docs: false, seed: (s) => s.documents.add(notes('private')), then: (t) async {
    final g = await t.startGesture(t.getCenter(find.byType(PlixPageTile).at(5)));
    await frames(t, 700);
    await g.moveTo(t.getCenter(find.byType(PlixPageTile).at(1)));
    await frames(t, 400);
  });
  shot('s63t', 'push:/delete-account', then: (t) async {
    await t.tap(find.text('Remove them'));
    await t.enterText(find.byType(TextField), 'DELETE');
    await frames(t, 400);
  });
  shot('s63x', 'push:/delete-account', then: (t) async {
    await t.tap(find.text('Remove them'));
    await t.enterText(find.byType(TextField), 'delete');
    await frames(t, 400);
  });
  shot('s02', '/onboarding/studying');
  shot('s03', '/onboarding/looking-for');
  shot('s04', '/onboarding/university');
  shot('s08', '/onboarding/level');
  shot('s05', 'push:/sign-in?reason=publish', member: false);
  shot('s06', 'push:/tag');
  shot('t4', 'push:/moment/top10');
}

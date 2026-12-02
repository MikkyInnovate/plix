// Round 3 renders for Library + Send (S10–S17, S42/S43): open states the main shots.dart doesn't cover.
//   flutter test test/parity/r3_library_shots.dart --dart-define=OUT=/some/dir [--dart-define=ONLY=a,b] [--dart-define=THEME=dark]
// Not part of the normal run (no _test suffix).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:plix/core/session.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/send/s42_send_sheet.dart';

import 'parity_harness.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-shots');
const _only = String.fromEnvironment('ONLY');
const _theme = String.fromEnvironment('THEME', defaultValue: 'light');

void main() {
  final names = _only.isEmpty ? <String>{} : _only.split(',').toSet();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await loadPlixFonts();
    await initFakeSupabase();
  });

  Future<void> frames(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 20; i++) {
      await t.pump(const Duration(milliseconds: 20));
    }
  }

  void shot(String name, String at, {bool member = true, bool docs = true, void Function(AppSession s)? seed, Future<void> Function(WidgetTester t)? then}) {
    if (names.isNotEmpty && !names.contains(name)) return;
    testWidgets(name, (t) async {
      final errors = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.exceptionAsString().split('\n').first);
      await pumpPlix(t, at: at, member: member, docs: docs, seed: seed, theme: _theme == 'dark' ? Brightness.dark : Brightness.light);
      if (then != null) await then(t);
      await shoot(t, '$_out/$name.png');
      await endApp(t);
      FlutterError.onError = old;
      t.takeException();
      if (errors.isNotEmpty) debugPrint('$name: ${errors.toSet().take(3).join(' | ')}');
    });
  }

  Future<void> tapTip(WidgetTester t, String tip, [int ms = 400]) async {
    await t.tap(find.byTooltip(tip).last);
    await frames(t, ms);
  }

  shot('s10sort', '/library', then: (t) => tapTip(t, 'Sort and new folder'));
  shot('s10sortmid', '/library', then: (t) => tapTip(t, 'Sort and new folder', 80));
  shot('s10shared', '/library', then: (t) async {
    await t.tap(find.text('Shared').first);
    await frames(t, 600);
  });
  shot('s10marks', '/library?tab=saved', then: (t) => frames(t, 400));
  shot('s10dl', '/library?tab=downloads', then: (t) => frames(t, 400));
  shot('s10search', '/library', then: (t) async {
    await tapTip(t, 'Search your documents');
    await t.enterText(find.byType(TextField).first, 'mth');
    await frames(t, 400);
  });
  shot('s11', '/library/folder/prac');
  shot('s11menu', '/library/folder/prac', then: (t) => tapTip(t, 'Folder options'));
  shot('s11del', '/library/folder/prac', then: (t) async {
    await tapTip(t, 'Folder options');
    await t.tap(find.text('Delete folder'));
    await frames(t, 600);
  });
  shot('s10new', '/library', then: (t) async {
    await tapTip(t, 'Sort and new folder');
    await t.tap(find.text('New folder'));
    await frames(t, 600);
  });
  shot('s12rename', '/library/doc/mth101', then: (t) async {
    await tapTip(t, 'More options');
    await t.tap(find.text('Rename'));
    await frames(t, 600);
  });
  shot('s12move', '/library/doc/mth101', then: (t) async {
    await tapTip(t, 'More options');
    await t.tap(find.text('Move to folder'));
    await frames(t, 600);
  });
  shot('s12more', '/library/doc/mth101', then: (t) => tapTip(t, 'More options'));
  shot('s12', '/library/doc/mth101');
  shot('s17', '/library/shared/requests');
  shot('s42', 'push:/send?doc=mth101');
  shot('s42typed', 'push:/send?doc=mth101', then: (t) async {
    await t.enterText(find.descendant(of: find.byType(S42SendSheet), matching: find.byType(TextField)).first, 'ade');
    await frames(t, 200);
    await t.enterText(find.descendant(of: find.byType(S42SendSheet), matching: find.byType(TextField)).last, 'Weeks 1 to 6');
    await frames(t, 400);
  });
  shot('s13', 'push:/edit-pages/mth101');
  shot('s10g', '/library', member: false, docs: false);
  shot('s10backup', '/library', member: false);
  shot('s12first', '/library/doc/doc_1', docs: false, seed: (s) => s.documents.add(PlixDocument(
        id: 'doc_1', title: 'MTH 101 notes', pages: 4, mb: 0.7, updatedAt: DateTime(2026, 11, 5, 12), courseCode: 'MTH 101',
        sessions: [ClassSession(date: DateTime(2026, 11, 5, 12), pageCount: 4)])));
}

// Round 3 renders for Capture + Publish + Sign-in (S20–S22, S40–S41, S05, S06). Not part of the normal run.
//   flutter test test/parity/r3_capture_shots.dart --dart-define=OUT=/some/dir [--dart-define=ONLY=s40,s21] [--dart-define=HEIGHT=1400]
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/session.dart';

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

  void shot(String name, String at, {bool member = true, Map<String, Object> prefs = const {}, void Function(AppSession s)? seed, Future<void> Function(WidgetTester t)? then}) {
    if (names.isNotEmpty && !names.contains(name)) return;
    testWidgets(name, (t) async {
      final errors = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.toString().split('\n').take(12).join('\n'));
      await pumpPlix(t, at: at, member: member, prefs: prefs, seed: seed, textScale: _scale, size: Size(390, _height), theme: _theme == 'dark' ? Brightness.dark : Brightness.light);
      if (then != null) await then(t);
      await shoot(t, '$_out/$name.png');
      await endApp(t);
      FlutterError.onError = old;
      t.takeException();
      if (errors.isNotEmpty) debugPrint('ERR $name:\n${errors.toSet().take(2).join('\n---\n')}');
    }, timeout: const Timeout(Duration(seconds: 60)));
  }

  shot('s40', 'push:/publish/mth101');
  shot('s40tb', 'push:/publish/mth101', then: (t) async {
    await t.tap(find.text('Textbook'));
    await settleReal(t, 3);
  });
  shot('s40open', 'push:/publish/mth101', then: (t) async {
    await t.tap(find.text('100 level'));
    await settleReal(t, 3);
  });
  shot('s40tick', 'push:/publish/mth101', then: (t) async {
    await t.tap(find.textContaining('I made this'));
    await settleReal(t, 3);
  });
  shot('s21', 'push:/save?pages=4');
  shot('s21menu', 'push:/save?pages=4', then: (t) async {
    await t.tap(find.text('Folder'));
    await settleReal(t, 3);
  });
  shot('s20', 'push:/scan');
  shot('s22', 'push:/import');
  shot('s05', 'push:/sign-in?reason=publish', member: false);
  shot('s06', 'push:/tag', member: false);
  shot('s41', 'push:/published/mth101');
}

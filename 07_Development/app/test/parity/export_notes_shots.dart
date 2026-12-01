// Render the "Export notes" sheet (closed and with a pasted transcript) in light and dark. Not part of the suite.
// flutter test test/parity/export_notes_shots.dart --dart-define=OUT=<dir>
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/features/video/export_notes_sheet.dart';
import 'package:plix/features/video/video_study_store.dart';
import 'package:plix/router/sheet_page.dart';
import 'package:plix/ui/plix_app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'parity_harness.dart' show loadPlixFonts;

const _out = String.fromEnvironment('OUT', defaultValue: '/tmp/plix-export-notes');

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadPlixFonts();
  });
  for (final b in Brightness.values) {
    for (final open in [false, true]) {
      testWidgets('export notes ${b.name} ${open ? 'transcript' : 'closed'}', (t) async {
        SharedPreferences.setMockInitialValues({});
        if (open) {
          await VideoStudyStore.setTranscript('v', '0:00\nwelcome back everyone\n0:04\ntoday enzymes\n1:10\nlock and key\n2:30\ninduced fit');
        }
        t.view.devicePixelRatio = 3;
        t.view.physicalSize = const Size(402 * 3, 874 * 3);
        t.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
        addTearDown(t.view.reset);
        await t.pumpWidget(RepaintBoundary(
          key: const Key('shot'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: plixAppTheme(b),
            home: Scaffold(body: Builder(builder: (ctx) => Center(key: const Key('page'), child: Text('Player')))),
          ),
        ));
        final ctx = t.element(find.byKey(const Key('page')));
        showPlixSheet<void>(
          ctx,
          builder: (_) => ExportNotesSheet(
            videoId: 'v',
            title: 'Enzymes',
            channel: 'Ch',
            course: 'BCH 405',
            notes: [
              VideoNote(seconds: 31, text: 'a', createdAt: DateTime(2026)),
              VideoNote(seconds: 222, text: 'b', createdAt: DateTime(2026)),
              VideoNote(seconds: 300, text: 'c', createdAt: DateTime(2026)),
            ],
            save: (_) async => throw StateError('x'),
            onSaved: (_) {},
          ),
        );
        await t.pumpAndSettle();
        final rb = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
        await t.runAsync(() async {
          final img = await rb.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$_out/export-${b.name}-${open ? 'transcript' : 'closed'}.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix/annotate/annotate.dart';
import 'package:plix/ui/plix_app_theme.dart';

void main() {
  testWidgets('pen, mark, note, send writes one whole note', (t) async {
    final dir = Directory.systemTemp.createTempSync('annot');
    addTearDown(() => dir.deleteSync(recursive: true));
    await t.pumpWidget(MaterialApp(
      theme: plixAppTheme(Brightness.light),
      builder: (c, child) => AnnotateLayer(where: () => '/library', directory: () async => dir, child: child!),
      home: const Scaffold(body: Center(child: Text('hello'))),
    ));
    Future<void> real() async {
      for (var i = 0; i < 30; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await t.pump(const Duration(milliseconds: 20));
      }
    }

    await t.tap(find.byIcon(PhosphorIconsRegular.pencilSimple));
    await real();
    expect(find.text('Send'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await t.tapAt(const Offset(120, 140));
    await t.pump();
    await t.enterText(find.byType(TextField), 'too big');
    await t.pump();
    await t.tap(find.text('Send'));
    await real();
    final files = Directory('${dir.path}/annotations').listSync().map((f) => f.path.split('.').last).toList()..sort();
    expect(files, ['json', 'png']);
    final j = jsonDecode(Directory('${dir.path}/annotations').listSync().whereType<File>().firstWhere((f) => f.path.endsWith('json')).readAsStringSync());
    expect(j['note'], 'too big');
    expect(j['where'], '/library');
    expect(j['marks'], [[[120, 140]]]);
    expect(find.text('Sent to Claude'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    expect(t.takeException(), isNull);
  });

  test('off unless the build asks for it', () => expect(annotateOn, isFalse));
}

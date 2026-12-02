import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/notes_pdf.dart';
import 'package:plix/core/services/transcript_parser.dart';
import 'package:plix/data/models/models.dart';
import 'package:plix/features/video/export_notes_sheet.dart';
import 'package:plix/features/video/video_study_store.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _fonts = '../../03_Brand_Identity/shared/design-system/flutter/fonts';

ByteData _read(String name) => ByteData.sublistView(File('$_fonts/$name').readAsBytesSync());

NotesPdfFonts snPro() => NotesPdfFonts.fromData(
      regular: _read('SNPro-Regular.ttf'),
      medium: _read('SNPro-Medium.ttf'),
      bold: _read('SNPro-Bold.ttf'),
    );

/// Where the sample PDF lands for a look (qlmanage renders page 1 to PNG). Set NOTES_PDF_OUT to keep it elsewhere.
String get _outDir => Platform.environment['NOTES_PDF_OUT'] ?? '${Directory.systemTemp.path}/plix_notes_pdf';

void main() {
  group('formatting', () {
    test('stamp pads minutes; hours when past the hour', () {
      expect(NotesPdf.stamp(0), '00:00');
      expect(NotesPdf.stamp(222), '03:42');
      expect(NotesPdf.stamp(725), '12:05');
      expect(NotesPdf.stamp(3723), '1:02:03');
      expect(NotesPdf.stamp(-3), '00:00');
    });

    test('moment links', () => expect(NotesPdf.momentUrl('dQw4w9WgXcQ', 222), 'https://youtu.be/dQw4w9WgXcQ?t=222'));

    test('title, level and date', () {
      expect(NotesPdf.titleFor('Enzyme kinetics '), 'Enzyme kinetics · notes');
      expect(NotesPdf.titleFor(''), 'YouTube video · notes');
      expect(NotesPdf.levelFor('BCH 405'), '400');
      expect(NotesPdf.levelFor('csc201'), '200');
      expect(NotesPdf.levelFor('Biology'), isNull);
      expect(NotesPdf.levelFor(null), isNull);
      expect(NotesPdf.dateLine(DateTime(2026, 12, 1)), '1 December 2026');
    });
  });

  group('glyphs', () {
    test('SN Pro keeps Latin, accents and common symbols; drops what it can’t draw', () {
      final f = snPro();
      expect(f.clean('Café – naïve “quotes” · 3×4 → ok'), isNot(contains('\u{1F600}')));
      expect(f.clean('Adébáyọ̀ said hi 😀 ok'), isNot(contains('😀')));
      expect(f.clean('tab\there\nnew line'), 'tab here\nnew line');
      expect(f.clean('Café'), 'Café');
    });

    test('Helvetica falls back to Latin-1 look-alikes', () {
      final f = NotesPdfFonts.helvetica();
      expect(f.clean('“Hi” — it’s… fine 😀'), '"Hi" - it\'s... fine ');
    });
  });

  test('renders an A4 PDF with notes and a transcript (sample written for a look)', () async {
    final transcript = parseTranscript(File('test/fixtures/transcripts/one_line_chapters.txt').readAsStringSync());
    final input = NotesPdfInput(
      videoId: 'dQw4w9WgXcQ',
      title: 'Enzyme kinetics: Michaelis–Menten, explained',
      channel: 'Ninja Nerd',
      courseCode: 'BCH 405',
      notes: const [
        (seconds: 31, text: 'Lock and key: the active site is rigid. Induced fit: it changes shape as the substrate binds.'),
        (seconds: 222, text: 'Km = substrate concentration at half Vmax. Low Km → high affinity.'),
        (seconds: 1312, text: 'Exam: draw the Lineweaver–Burk plot and label both intercepts (−1/Km and 1/Vmax).'),
        (seconds: 3723, text: 'Hexokinase example 😀 worth re-watching.'),
      ],
      transcript: transcript,
      date: DateTime(2026, 12, 1),
    );
    final bytes = await NotesPdf.render(input, snPro());
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(2000));

    final dir = Directory(_outDir)..createSync(recursive: true);
    File('${dir.path}/notes_sample.pdf').writeAsBytesSync(bytes);

    // a long transcript spills onto more pages, with the footer on each
    final long = parseTranscript([for (var i = 0; i < 400; i++) '${i ~/ 60}:${(i % 60).toString().padLeft(2, '0')}\nThis is cue number $i of a long lecture about enzymes.'].join('\n'));
    final big = await NotesPdf.render(
      NotesPdfInput(videoId: 'abc', title: 'Long one', notes: const [(seconds: 5, text: 'x')], transcript: long, date: DateTime(2026, 12, 1)),
      snPro(),
    );
    File('${dir.path}/notes_long.pdf').writeAsBytesSync(big);
    expect(big.length, greaterThan(bytes.length));
  });

  test('a very long note flows across pages instead of failing', () async {
    final text = List.filled(900, 'word').join(' ');
    final bytes = await NotesPdf.render(
      NotesPdfInput(videoId: 'abc', title: 'T', notes: [(seconds: 1, text: text)], date: DateTime(2026, 12, 1)),
      snPro(),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  group('sheet', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(MaterialApp(
        theme: plixTheme(Brightness.light),
        home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(24), child: child)),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('notes and a pasted transcript go to save; the transcript is kept for next time', (tester) async {
      NotesPdfInput? got;
      PlixDocument? saved;
      await pump(
        tester,
        ExportNotesSheet(
          videoId: 'vid1',
          title: 'Enzymes',
          channel: 'Ch',
          course: 'BCH 405',
          notes: [VideoNote(seconds: 222, text: 'Km', createdAt: DateTime(2026))],
          save: (input) async {
            got = input;
            return PlixDocument(id: 'doc_1', title: NotesPdf.titleFor(input.title), pages: 1, mb: 0.01, updatedAt: input.date);
          },
          onSaved: (d) => saved = d,
        ),
      );
      expect(find.text('1 note, each with its time. In the PDF, a time opens the video at that moment.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.text('Add the transcript'));
      await tester.pumpAndSettle();
      expect(find.text('On YouTube, tap ••• → Show transcript, select all, copy, then paste here.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '0:00\nhello\n0:30\nthere\n1:10\nlater');
      await tester.pump();
      expect(find.text('3 times found · 2 paragraphs, about a minute each'), findsOneWidget);

      await tester.tap(find.text('Save PDF'));
      await tester.pumpAndSettle();
      expect(got!.notes.single, (seconds: 222, text: 'Km'));
      expect(got!.courseCode, 'BCH 405');
      expect(got!.transcript.paragraphs.length, 2);
      expect(saved!.id, 'doc_1');
    });

    testWidgets('no notes: Save stays off until a transcript is pasted', (tester) async {
      await pump(
        tester,
        ExportNotesSheet(
          videoId: 'vid2',
          title: 'T',
          channel: null,
          course: null,
          notes: const [],
          save: (input) async => throw StateError('not expected'),
          onSaved: (_) {},
        ),
      );
      expect(find.text('No notes yet. Add the transcript to save it as a PDF.'), findsOneWidget);
      await tester.tap(find.text('Add the transcript'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Just words, no times.');
      await tester.pump();
      expect(find.text('No times found · kept as 1 paragraph'), findsOneWidget);
    });

    testWidgets('a stored transcript opens the section already filled', (tester) async {
      await VideoStudyStore.setTranscript('vid3', '0:00\nkept');
      await pump(
        tester,
        ExportNotesSheet(videoId: 'vid3', title: 'T', channel: null, course: null, notes: const [], save: (_) async => throw StateError('x'), onSaved: (_) {}),
      );
      expect(find.text('0:00\nkept'), findsOneWidget);
    });
  });
}

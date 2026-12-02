import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:plix_design_system/plix_design_system.dart' show PlixTheme;

import '../../data/models/models.dart';
import 'capture_draft.dart';
import 'capture_service.dart';
import 'document_files.dart';
import 'image_compressor.dart';
import 'transcript_parser.dart';

/// "Export notes as PDF" from the YouTube focus player (Mikky approved, 2026-12-01). No AI: the student's own notes
/// and, if pasted, the transcript they copied from YouTube, set as text in a clean A4 PDF (package:pdf, real
/// selectable text, SN Pro embedded). Every time links back to that moment on YouTube. The PDF becomes a new Library
/// document through the capture path ([CaptureService.saveAsNew] with a PDF draft).

/// One note to print: where in the video and what the student wrote.
typedef NotesPdfNote = ({int seconds, String text});

@immutable
class NotesPdfInput {
  const NotesPdfInput({
    required this.videoId,
    required this.title,
    this.channel,
    this.courseCode,
    this.notes = const [],
    this.transcript = ParsedTranscript.empty,
    required this.date,
  });

  final String videoId;
  final String title;
  final String? channel;
  final String? courseCode;
  final List<NotesPdfNote> notes;
  final ParsedTranscript transcript;
  final DateTime date;

  bool get hasContent => notes.isNotEmpty || !transcript.isEmpty;
}

/// SN Pro (OFL 1.1, the app face) from the design-system package, plus the set of characters it can draw.
class NotesPdfFonts {
  NotesPdfFonts._(this.regular, this.medium, this.bold, this._covers);

  final pw.Font regular;
  final pw.Font medium;
  final pw.Font bold;
  final bool Function(int rune) _covers;

  static const _dir = 'packages/plix_design_system/fonts';

  /// From the app bundle; Helvetica (Latin-1 only) if SN Pro can't be read.
  static Future<NotesPdfFonts> load() async {
    try {
      return fromData(
        regular: await rootBundle.load('$_dir/SNPro-Regular.ttf'),
        medium: await rootBundle.load('$_dir/SNPro-Medium.ttf'),
        bold: await rootBundle.load('$_dir/SNPro-Bold.ttf'),
      );
    } catch (_) {
      return helvetica();
    }
  }

  /// From TTF bytes (tests read the files straight off disk).
  static NotesPdfFonts fromData({required ByteData regular, required ByteData medium, required ByteData bold}) {
    // the three weights share one character set; checking the regular cut is enough
    final map = TtfParser(regular).charToGlyphIndexMap;
    return NotesPdfFonts._(
      pw.Font.ttf(regular),
      pw.Font.ttf(medium),
      pw.Font.ttf(bold),
      (r) => (map[r] ?? 0) != 0,
    );
  }

  static NotesPdfFonts helvetica() => NotesPdfFonts._(
        pw.Font.helvetica(),
        pw.Font.helvetica(),
        pw.Font.helveticaBold(),
        (r) => (r >= 0x20 && r <= 0x7E) || (r >= 0xA0 && r <= 0xFF),
      );

  /// Swaps what the font can't draw for its nearest plain look-alike, else drops it (an emoji, a script SN Pro
  /// doesn't cover), so the PDF never shows a box. Keeps line breaks.
  String clean(String s) {
    final out = StringBuffer();
    for (final r in s.runes) {
      if (r == 0x0A) {
        out.write('\n');
        continue;
      }
      if (r == 0x09) {
        out.write(' ');
        continue;
      }
      if (r < 0x20 || (r >= 0x7F && r < 0xA0)) continue;
      if (_covers(r)) {
        out.writeCharCode(r);
        continue;
      }
      final alt = _plain[r];
      if (alt != null && alt.runes.every(_covers)) out.write(alt);
    }
    return out.toString().replaceAll(RegExp(r'[ ]{2,}'), ' ');
  }

  static const Map<int, String> _plain = {
    0x00A0: ' ', 0x2002: ' ', 0x2003: ' ', 0x2009: ' ', 0x202F: ' ', //
    0x2018: "'", 0x2019: "'", 0x201A: "'", 0x2032: "'",
    0x201C: '"', 0x201D: '"', 0x201E: '"', 0x2033: '"',
    0x2010: '-', 0x2011: '-', 0x2012: '-', 0x2013: '-', 0x2014: '-', 0x2212: '-',
    0x2026: '...', 0x2022: '·', 0x00B7: '-', 0x2192: '->', 0x2190: '<-', 0x00D7: 'x',
  };
}

/// The page, from the design-system's light tokens (a PDF is paper: always light).
class _Ink {
  static final ink = _c(PlixTheme.light.ink);
  static final muted = _c(PlixTheme.light.inkMuted);
  static final line = _c(PlixTheme.light.line);
  static final link = _c(PlixTheme.light.link);

  static PdfColor _c(Color color) => PdfColor.fromInt(color.toARGB32());
}

class NotesPdf {
  const NotesPdf({CaptureService capture = const CaptureService(), Future<Directory> Function()? newInbox})
      : _capture = capture,
        _newInbox = newInbox;

  final CaptureService _capture;
  final Future<Directory> Function()? _newInbox;

  /// "Photosynthesis explained · notes".
  static String titleFor(String videoTitle) {
    final t = videoTitle.trim();
    return '${t.isEmpty ? 'YouTube video' : t} · notes';
  }

  /// "03:42", "1:02:03": two-digit minutes so the column lines up.
  static String stamp(int seconds) {
    final s = seconds < 0 ? 0 : seconds;
    final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
  }

  static String momentUrl(String videoId, int seconds) => 'https://youtu.be/$videoId?t=${seconds < 0 ? 0 : seconds}';

  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  /// "1 December 2026".
  static String dateLine(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  /// "BCH 405" → "400"; anything else → null.
  static String? levelFor(String? courseCode) {
    final m = RegExp(r'^[A-Za-z]{2,4}\s?([1-8])\d{2}[A-Za-z]?$').firstMatch(courseCode?.trim() ?? '');
    return m == null ? null : '${m.group(1)}00';
  }

  /// The PDF bytes. Pure formatting of [input]; nothing is read, summarised or rewritten.
  static Future<Uint8List> render(NotesPdfInput input, NotesPdfFonts fonts) {
    final c = fonts.clean;
    final title = c(input.title.trim().isEmpty ? 'YouTube video' : input.title.trim());
    final short = 'youtu.be/${input.videoId}';
    final channel = input.channel?.trim();
    final course = input.courseCode?.trim();

    pw.TextStyle st(pw.Font f, double size, PdfColor color, {double height = 1.4}) =>
        pw.TextStyle(font: f, fontSize: size, color: color, lineSpacing: size * (height - 1));

    final body = st(fonts.regular, 10.5, _Ink.ink, height: 1.5);
    final stampStyle = st(fonts.medium, 9.5, _Ink.link);
    final metaStyle = st(fonts.regular, 9.5, _Ink.muted);
    final sectionStyle = st(fonts.bold, 13, _Ink.ink);

    final doc = pw.Document(
      title: titleFor(title),
      author: channel,
      creator: 'Plix',
      producer: 'Plix · useplix.app',
      subject: 'Notes on https://youtu.be/${input.videoId}',
    );

    pw.Widget section(String name, int count) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 26, bottom: 10),
          child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text(name, style: sectionStyle),
            if (count > 0) pw.Padding(padding: const pw.EdgeInsets.only(left: 6, bottom: 1), child: pw.Text('$count', style: metaStyle)),
          ]),
        );

    pw.Widget linkedStamp(int seconds) => pw.UrlLink(
          destination: momentUrl(input.videoId, seconds),
          child: pw.Text(stamp(seconds), style: stampStyle),
        );

    // a note that could outrun a page goes in as one flowing paragraph: a Row (or a Padding) can't break across
    // pages, a bare RichText can
    List<pw.Widget> note(NotesPdfNote n) {
      final text = c(n.text.trim());
      if (text.length > 1200) {
        return [
          pw.RichText(overflow: pw.TextOverflow.span, text: pw.TextSpan(children: [
            pw.TextSpan(text: '${stamp(n.seconds)}   ', style: stampStyle, annotation: pw.AnnotationUrl(momentUrl(input.videoId, n.seconds))),
            pw.TextSpan(text: text, style: body),
          ])),
          pw.SizedBox(height: 10),
        ];
      }
      return [
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.SizedBox(width: 52, child: pw.Padding(padding: const pw.EdgeInsets.only(top: 1), child: linkedStamp(n.seconds))),
          pw.Expanded(child: pw.Text(text, style: body)),
        ]),
        pw.SizedBox(height: 10),
      ];
    }

    List<pw.Widget> paragraph(TranscriptParagraph p) {
      final text = c(p.text);
      if (p.heading) {
        return [
          pw.SizedBox(height: 8),
          pw.Text(text, style: st(fonts.bold, 11, _Ink.ink)),
          pw.SizedBox(height: 6),
        ];
      }
      return [
        pw.RichText(overflow: pw.TextOverflow.span, text: pw.TextSpan(children: [
          if (p.seconds != null)
            pw.TextSpan(text: '${stamp(p.seconds!)}   ', style: stampStyle, annotation: pw.AnnotationUrl(momentUrl(input.videoId, p.seconds!))),
          pw.TextSpan(text: text, style: body),
        ])),
        pw.SizedBox(height: 9),
      ];
    }

    final meta = <pw.InlineSpan>[
      pw.TextSpan(text: 'YouTube', style: metaStyle),
      if (channel != null && channel.isNotEmpty) pw.TextSpan(text: '  ·  ${c(channel)}', style: metaStyle),
      pw.TextSpan(text: '  ·  ', style: metaStyle),
      pw.TextSpan(text: short, style: metaStyle.copyWith(color: _Ink.link), annotation: pw.AnnotationUrl('https://$short')),
    ];
    final second = [if (course != null && course.isNotEmpty) c(course), dateLine(input.date)].join('  ·  ');

    doc.addPage(pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(56, 56, 56, 40),
        theme: pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold),
      ),
      footer: (ctx) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 16),
        child: pw.Row(children: [
          pw.UrlLink(destination: 'https://useplix.app', child: pw.Text('Made with Plix · useplix.app', style: st(fonts.regular, 8, _Ink.muted))),
          pw.Spacer(),
          pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}', style: st(fonts.regular, 8, _Ink.muted)),
        ]),
      ),
      build: (ctx) => [
        pw.Text(title, style: st(fonts.bold, 22, _Ink.ink, height: 1.2)),
        pw.SizedBox(height: 8),
        pw.RichText(text: pw.TextSpan(children: meta)),
        pw.SizedBox(height: 2),
        pw.Text(second, style: metaStyle),
        pw.SizedBox(height: 18),
        pw.Divider(height: 1, thickness: 0.6, color: _Ink.line),
        if (input.notes.isNotEmpty) ...[
          section('My notes', input.notes.length),
          for (final n in input.notes) ...note(n),
        ],
        if (!input.transcript.isEmpty) ...[
          section('Transcript', 0),
          for (final p in input.transcript.paragraphs) ...paragraph(p),
        ],
      ],
    ));
    return doc.save();
  }

  /// Renders, saves as a new Library document ("<title> · notes", course and level from the video's course) and
  /// returns it for [AppSession.addDocument]. Throws on a write failure; nothing half-saved.
  Future<PlixDocument> save(NotesPdfInput input, {NotesPdfFonts? fonts}) async {
    final bytes = await render(input, fonts ?? await NotesPdfFonts.load());
    final inbox = await (_newInbox ?? DocumentFiles.newInbox)();
    final at = input.date;
    final docId = 'doc_${at.millisecondsSinceEpoch}';
    final SavedPages saved;
    try {
      final tmp = '${inbox.path}/notes.pdf';
      await File(tmp).writeAsBytes(bytes, flush: true);
      var pages = _countPages(bytes);
      try {
        final check = await _capture.engine.inspect(tmp); // PDFium's own count when it's there
        if (check.ok && check.pageCount > 0) pages = check.pageCount;
      } catch (_) {}
      saved = await _capture.saveAsNew(
        CaptureDraft(kind: CaptureKind.pdf, inboxDir: inbox.path, pageCount: pages, pdfPath: tmp, suggestedTitle: titleFor(input.title), sizeBytes: bytes.length),
        docId,
        PageQuality.standard,
      );
    } catch (_) {
      await DocumentFiles.deleteQuietly(inbox.path);
      rethrow;
    }
    final course = (input.courseCode ?? '').trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
    return PlixDocument(
      id: docId,
      title: titleFor(input.title),
      pages: saved.totalPages,
      mb: double.parse((saved.sizeBytes / 1000000).toStringAsFixed(2)),
      updatedAt: at,
      courseCode: course,
      level: levelFor(course),
      pageImages: [saved.pdfPath],
      sessions: [ClassSession(date: at, pageCount: saved.addedPages)],
    );
  }

  /// Page count straight from the bytes we wrote: package:pdf writes one `/Type /Page` per page.
  static int _countPages(Uint8List bytes) {
    final s = String.fromCharCodes(bytes.where((b) => b < 0x80));
    final n = RegExp(r'/Type\s*/Page(?![s\w])').allMatches(s).length;
    return n < 1 ? 1 : n;
  }
}

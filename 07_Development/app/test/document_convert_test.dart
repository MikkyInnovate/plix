// Any document → PDF (iOS "plix/convert"), offline: a fake method channel stands in for AppDelegate.swift's
// DocumentPdfConverter. Checks the routing: what is converted, what the native side is handed, and how failures and
// Android are answered.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/capture_draft.dart';
import 'package:plix/core/services/capture_service.dart';
import 'package:plix/core/services/document_converter.dart';
import 'package:plix/core/services/drive_import.dart';
import 'package:plix/core/services/pdf_engine.dart';
import 'package:plix/core/services/resource_file_type.dart';

const _channel = MethodChannel('plix/convert');

class _Engine implements PdfEngine {
  final List<String> log = [];
  @override
  Future<int> appendPdf({required String targetPdfPath, required String sourcePdfPath}) async {
    log.add('append');
    File(targetPdfPath).writeAsStringSync('${File(targetPdfPath).readAsStringSync()}+${File(sourcePdfPath).readAsStringSync()}');
    return 1;
  }

  @override
  Future<int> createFromJpegs({required String outPath, required List<JpegPage> pages}) async => pages.length;
  @override
  Future<PdfInspection> inspect(String path, {String? password}) async {
    log.add('inspect');
    return const PdfInspection(pageCount: 1, sizeBytes: 1, problem: PdfProblem.none);
  }

  @override
  Future<void> removePassword({required String path, required String password, required String outPath}) async {}
  @override
  Future<void> snapshot({required String pdfPath, required String outPath}) async {}
  @override
  Future<Uint8List?> thumbnailJpeg(String pdfPath, {int width = 360}) async => null;
}

/// importPdf without path_provider: records what it was handed.
class _Capture extends CaptureService {
  _Capture({required bool available}) : super(engine: _Engine(), converter: DocumentConverter(available: available));
  String? pdfContent;
  String? pdfName;

  @override
  Future<ImportCheck> importPdf(String pickedPath, {String? name, String? password}) async {
    pdfContent = File(pickedPath).readAsStringSync();
    pdfName = name;
    return ImportCheck.ok(CaptureDraft(kind: CaptureKind.pdf, inboxDir: '/tmp/x', pageCount: 2, pdfPath: pickedPath, suggestedTitle: name));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  final calls = <Map<Object?, Object?>>[];
  String? failWith;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('plix_convert_test');
    calls.clear();
    failWith = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
      final args = call.arguments as Map<Object?, Object?>;
      calls.add(args);
      if (failWith != null) throw PlatformException(code: failWith!, message: 'nope');
      final src = File(args['path']! as String);
      File(args['outPath']! as String).writeAsStringSync('%PDF from ${src.path.split('.').last}');
      return {'pages': 2};
    });
  });
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  File file(String name, [String body = 'PK…']) => File('${tmp.path}/$name')..writeAsStringSync(body);

  group('DocumentConverter', () {
    test('which files are converted, and the progress words', () {
      for (final n in ['a.docx', 'b.DOC', 'c.pptx', 'd.ppt', 'e.xlsx', 'f.xls', 'g.key', 'h.pages', 'i.numbers', 'j.rtf', 'k.txt', 'l.html', 'm.csv']) {
        expect(DocumentConverter.convertible(n), isTrue, reason: n);
      }
      for (final n in ['a.pdf', 'b.jpg', 'c.mp4', 'd.zip', 'README', '.docx']) {
        expect(DocumentConverter.convertible(n), isFalse, reason: n);
      }
      expect(DocumentConverter.kindOf('Week 3.PPTX'), ConvertKind.slides);
      expect(DocumentConverter.kindOf('talk.key').progressLabel, 'Converting your slides…');
      expect(DocumentConverter.kindOf('notes.docx').progressLabel, 'Converting your document…');
      expect(DocumentConverter.kindOf('marks.xlsx'), ConvertKind.sheet);
    });

    test('native errors map to problems', () async {
      const c = DocumentConverter(available: true);
      final src = file('x.docx');
      for (final (code, problem) in [('unsupported', ConvertProblem.unsupported), ('timeout', ConvertProblem.timeout), ('failed', ConvertProblem.failed)]) {
        failWith = code;
        await expectLater(
          c.toPdf(src.path, '${tmp.path}/o.pdf'),
          throwsA(isA<DocumentConvertException>().having((e) => e.problem, 'problem', problem)),
        );
      }
    });

    test('not available (Android): refuses without calling the channel', () async {
      await expectLater(
        const DocumentConverter(available: false).toPdf(file('x.docx').path, '${tmp.path}/o.pdf'),
        throwsA(isA<DocumentConvertException>().having((e) => e.problem, 'problem', ConvertProblem.unavailable)),
      );
      expect(calls, isEmpty);
    });
  });

  group('CaptureService.importDocument', () {
    test('converts a typed copy, then hands the PDF on as an ordinary PDF import; the original is untouched', () async {
      final capture = _Capture(available: true);
      final src = file('Week 3 – Sorting.pptx', 'original bytes');
      final check = await capture.importDocument(src.path, name: 'Week 3 – Sorting.pptx');
      expect(check.draft?.kind, CaptureKind.pdf);
      expect(capture.pdfContent, '%PDF from pptx');
      expect(capture.pdfName, 'Week 3 – Sorting.pptx');
      final sent = calls.single['path']! as String;
      expect(sent, isNot(src.path), reason: 'the native side gets a copy, never the picked file');
      expect(sent.endsWith('.pptx'), isTrue);
      expect(File(sent).existsSync(), isFalse, reason: 'the conversion folder is cleaned up');
      expect(src.readAsStringSync(), 'original bytes');
    });

    test('a Drive download without an extension uses the one it is given', () async {
      final capture = _Capture(available: true);
      final src = file('1234567');
      await capture.importDocument(src.path, name: 'Notes', ext: 'docx');
      expect((calls.single['path']! as String).endsWith('.docx'), isTrue);
    });

    test('a failed conversion is an honest refusal, with the original untouched', () async {
      failWith = 'failed';
      final capture = _Capture(available: true);
      final src = file('broken.docx', 'original bytes');
      final check = await capture.importDocument(src.path);
      expect(check.draft, isNull);
      expect(check.convertProblem, ConvertProblem.failed);
      expect(capture.pdfContent, isNull);
      expect(src.readAsStringSync(), 'original bytes');
    });

    test('Android: refused as unavailable, nothing converted', () async {
      final check = await _Capture(available: false).importDocument(file('a.docx').path);
      expect(check.convertProblem, ConvertProblem.unavailable);
      expect(calls, isEmpty);
    });

    test('over 50 MB: refused before converting', () async {
      final big = File('${tmp.path}/big.pptx');
      final raf = big.openSync(mode: FileMode.write)..setPositionSync(DocLimits.maxFileBytes + 1)..writeByteSync(0);
      raf.closeSync();
      final check = await _Capture(available: true).importDocument(big.path);
      expect(check.problem, PdfProblem.tooLarge);
      expect(calls, isEmpty);
    });
  });

  group('Drive folder (assemble)', () {
    DriveDownload pdf(String name) =>
        DriveDownload(file: file(name, '%PDF $name'), name: name, type: DriveFileType.pdf, kind: ResourceFileKind.pdf, bytes: 10);
    DriveDownload word(String name) =>
        DriveDownload(file: file(name), name: name, type: DriveFileType.office, kind: ResourceFileKind.word, bytes: 2);

    test('on iPhone a Word file is converted and appended in its place', () async {
      final capture = _Capture(available: true);
      final r = await DriveImport.assemble([pdf('a.pdf'), word('w.docx')], capture: capture, title: 'CSC 201', work: tmp);
      expect(r.used, 2);
      expect(r.skipped, isEmpty);
      expect(capture.pdfContent, '%PDF a.pdf+%PDF from docx');
    });

    test('a document that fails to convert is left out with a reason', () async {
      failWith = 'failed';
      final r = await DriveImport.assemble([pdf('a.pdf'), word('w.docx')], capture: _Capture(available: true), work: tmp);
      expect(r.used, 1);
      expect(r.skipped.single, ('w.docx', 'It couldn’t be converted'));
    });

    test('Android: documents are left out politely', () async {
      final r = await DriveImport.assemble([word('w.docx')], capture: _Capture(available: false), work: tmp);
      expect(r.check.draft, isNull);
      expect(r.skipped.single, ('w.docx', DriveImport.officeRefusal));
    });
  });

  test('Drive entry types: Keynote, Pages, text are documents to convert', () {
    expect(DriveImport.entryType(name: 'talk.key'), DriveEntryType.slides);
    expect(DriveImport.entryType(name: 'essay.pages'), DriveEntryType.document);
    expect(DriveImport.entryType(mimeType: 'text/plain', name: 'x'), DriveEntryType.document);
    expect(DriveEntryType.document.needsConversion, isTrue);
    DocumentConverter.debugAvailable = true;
    expect(DriveEntryType.word.importable, isTrue);
    DocumentConverter.debugAvailable = false;
    expect(DriveEntryType.word.importable, isFalse);
    DocumentConverter.debugAvailable = null;
  });
}

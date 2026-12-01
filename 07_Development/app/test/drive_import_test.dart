// Drive import parsing, offline: fixture HTML and headers only. Nothing here talks to Google.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:plix/core/services/capture_draft.dart';
import 'package:plix/core/services/capture_service.dart';
import 'package:plix/core/services/drive_import.dart';
import 'package:plix/core/services/drive_link.dart';
import 'package:plix/core/services/pdf_engine.dart';
import 'package:plix/core/services/resource_file_type.dart';

/// The shape of Drive's public embedded folder view (`embeddedfolderview?id=…#list`): one `flip-entry` per item, the
/// id in `entry-<id>`, the link, a type icon whose URL ends in the MIME type, the title and last-modified text.
const _folderHtml = '''
<!DOCTYPE html><html><head><title>CSC 201 &amp; Notes</title></head><body>
<div class="flip-entries">
<div class="flip-entry" id="entry-1PdfFileIdAAAAAAAAAAAAAAAAAAAA" tabindex="0" role="link">
  <div class="flip-entry-info">
    <a href="https://drive.google.com/file/d/1PdfFileIdAAAAAAAAAAAAAAAAAAAA/view?usp=drive_web" target="_blank">
      <div class="flip-entry-list-icon"><div class="drive-sprite-folder-list-icon"><img src="https://drive-thirdparty.googleusercontent.com/16/type/application/pdf" alt="" ></div></div>
      <div class="flip-entry-title">Week 1 &#8211; Intro.pdf</div>
    </a>
  </div>
  <div class="flip-entry-last-modified"><div>Oct 3, 2025</div></div>
</div>
<div class="flip-entry" id="entry-1ImageIdBBBBBBBBBBBBBBBBBBBBBB" tabindex="0" role="link">
  <div class="flip-entry-info">
    <a href="https://drive.google.com/file/d/1ImageIdBBBBBBBBBBBBBBBBBBBBBB/view?usp=drive_web" target="_blank">
      <div class="flip-entry-list-icon"><img src="https://drive-thirdparty.googleusercontent.com/16/type/image/jpeg" alt=""></div>
      <div class="flip-entry-title">board photo.jpg</div>
    </a>
  </div>
  <div class="flip-entry-last-modified"><div>10:42 AM</div></div>
</div>
<div class="flip-entry" id="entry-1GoogleDocCCCCCCCCCCCCCCCCCCCCC" tabindex="0" role="link">
  <div class="flip-entry-info">
    <a href="https://docs.google.com/document/d/1GoogleDocCCCCCCCCCCCCCCCCCCCCC/edit?usp=drive_web" target="_blank">
      <div class="flip-entry-list-icon"><img src="https://drive-thirdparty.googleusercontent.com/16/type/application/vnd.google-apps.document" alt=""></div>
      <div class="flip-entry-title">Lecturer&#39;s summary</div>
    </a>
  </div>
  <div class="flip-entry-last-modified"><div>Sep 9, 2025</div></div>
</div>
<div class="flip-entry" id="entry-1WordFileDDDDDDDDDDDDDDDDDDDDDD" tabindex="0" role="link">
  <div class="flip-entry-info">
    <a href="https://drive.google.com/file/d/1WordFileDDDDDDDDDDDDDDDDDDDDDD/view?usp=drive_web" target="_blank">
      <div class="flip-entry-list-icon"><img src="https://drive-thirdparty.googleusercontent.com/16/type/application/vnd.openxmlformats-officedocument.wordprocessingml.document" alt=""></div>
      <div class="flip-entry-title">Assignment.docx</div>
    </a>
  </div>
  <div class="flip-entry-last-modified"><div>Aug 1, 2025</div></div>
</div>
<div class="flip-entry" id="entry-1SubFolderEEEEEEEEEEEEEEEEEEEEE" tabindex="0" role="link">
  <div class="flip-entry-info">
    <a href="https://drive.google.com/drive/folders/1SubFolderEEEEEEEEEEEEEEEEEEEEE" target="_blank">
      <div class="flip-entry-list-icon"><img src="https://drive-thirdparty.googleusercontent.com/16/type/application/vnd.google-apps.folder" alt=""></div>
      <div class="flip-entry-title">Past questions</div>
    </a>
  </div>
  <div class="flip-entry-last-modified"><div>Jul 2, 2025</div></div>
</div>
</div>
</body></html>
''';

class _FakeEngine implements PdfEngine {
  final List<String> log = [];
  final Set<String> locked = {};

  @override
  Future<int> appendPdf({required String targetPdfPath, required String sourcePdfPath}) async {
    log.add('append ${sourcePdfPath.split('/').last}');
    File(targetPdfPath).writeAsStringSync('${File(targetPdfPath).readAsStringSync()}+${File(sourcePdfPath).readAsStringSync()}');
    return 1;
  }

  @override
  Future<int> createFromJpegs({required String outPath, required List<JpegPage> pages}) async {
    log.add('jpegs ${pages.length}');
    File(outPath).writeAsStringSync('%PDF img${pages.length}');
    return pages.length;
  }

  @override
  Future<PdfInspection> inspect(String path, {String? password}) async {
    final name = path.split('/').last;
    log.add('inspect $name');
    return PdfInspection(pageCount: 1, sizeBytes: 1, problem: locked.contains(name) ? PdfProblem.passwordProtected : PdfProblem.none);
  }

  @override
  Future<void> removePassword({required String path, required String password, required String outPath}) async {}
  @override
  Future<void> snapshot({required String pdfPath, required String outPath}) async {}
  @override
  Future<Uint8List?> thumbnailJpeg(String pdfPath, {int width = 360}) async => null;
}

/// importPdf / importImages without path_provider: the draft points at what was passed in.
class _FakeCapture extends CaptureService {
  _FakeCapture(_FakeEngine e) : super(engine: e);
  String? pdfContent;
  List<String>? images;

  @override
  Future<ImportCheck> importPdf(String pickedPath, {String? name, String? password}) async {
    pdfContent = File(pickedPath).readAsStringSync();
    return ImportCheck.ok(CaptureDraft(kind: CaptureKind.pdf, inboxDir: '/tmp/x', pageCount: 3, pdfPath: pickedPath, suggestedTitle: name));
  }

  @override
  Future<ImportCheck> importImages(List<String> pickedPaths, {String? name}) async {
    images = pickedPaths;
    return ImportCheck.ok(CaptureDraft(kind: CaptureKind.images, inboxDir: '/tmp/x', pageCount: pickedPaths.length, jpegPaths: pickedPaths));
  }
}

void main() {
  group('parseFolder', () {
    final folder = DriveImport.parseFolder(_folderHtml, 'root')!;

    test('reads every entry in order', () {
      expect(folder.entries.map((e) => e.name), ['Week 1 – Intro.pdf', 'board photo.jpg', 'Lecturer\'s summary', 'Assignment.docx', 'Past questions']);
      expect(folder.title, 'CSC 201 & Notes');
    });

    test('types, ids and links', () {
      final e = folder.entries;
      expect(e[0].type, DriveEntryType.pdf);
      expect(e[0].id, '1PdfFileIdAAAAAAAAAAAAAAAAAAAA');
      expect(e[0].mimeType, 'application/pdf');
      expect(e[0].modified, 'Oct 3, 2025');
      expect(e[1].type, DriveEntryType.image);
      expect(e[2].type, DriveEntryType.googleDoc);
      expect(e[2].link.kind, DriveLinkKind.document);
      expect(e[3].type, DriveEntryType.word);
      expect(e[3].type.importable, isFalse);
      expect(e[4].type, DriveEntryType.folder);
      expect(e[4].link, const DriveLink('1SubFolderEEEEEEEEEEEEEEEEEEEEE', DriveLinkKind.folder));
    });

    test('files and folders split', () {
      expect(folder.files.length, 4);
      expect(folder.folders.single.name, 'Past questions');
      expect([for (final f in folder.files) if (f.type.importable) f.name], ['Week 1 – Intro.pdf', 'board photo.jpg', 'Lecturer\'s summary']);
    });

    test('an empty folder is a folder with no entries', () {
      final f = DriveImport.parseFolder('<html><head><title>Empty</title></head><body><div class="flip-entries"></div></body></html>', 'x');
      expect(f, isNotNull);
      expect(f!.entries, isEmpty);
    });

    test('a page that is not a listing is null (the screen says it could not read it)', () {
      expect(DriveImport.parseFolder('<html><body>Something else entirely</body></html>', 'x'), isNull);
      expect(DriveImport.parseFolder('<html><body><div class="flip-entry">no ids</div></body></html>', 'x'), isNull);
    });

    test('a generic page title is not used as the folder name', () {
      final f = DriveImport.parseFolder('<title>Google Drive</title><div class="flip-entries"></div>', 'x');
      expect(f!.title, isNull);
    });

    test('an entry with no icon falls back to the name', () {
      const html = '<div class="flip-entries"><div class="flip-entry" id="entry-1NoIconFFFFFFFFFFFFFF"><a href="https://drive.google.com/file/d/1NoIconFFFFFFFFFFFFFF/view">'
          '<div class="flip-entry-title">scan.PNG</div></a></div></div>';
      final f = DriveImport.parseFolder(html, 'x')!;
      expect(f.entries.single.type, DriveEntryType.image);
      expect(f.entries.single.mimeType, isNull);
    });
  });

  group('entryType', () {
    test('by mime', () {
      expect(DriveImport.entryType(mimeType: 'application/pdf', name: 'x'), DriveEntryType.pdf);
      expect(DriveImport.entryType(mimeType: 'image/png', name: 'x'), DriveEntryType.image);
      expect(DriveImport.entryType(mimeType: 'image/heic', name: 'x.heic'), DriveEntryType.other);
      expect(DriveImport.entryType(mimeType: 'video/mp4', name: 'x'), DriveEntryType.video);
      expect(DriveImport.entryType(mimeType: 'application/vnd.ms-powerpoint', name: 'x'), DriveEntryType.slides);
      expect(DriveImport.entryType(mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', name: 'x'), DriveEntryType.sheet);
    });
    test('by Google link kind', () {
      expect(DriveImport.entryType(name: 'x', link: const DriveLink('1234567890ab', DriveLinkKind.presentation)), DriveEntryType.googleSlides);
      expect(DriveImport.entryType(name: 'x', link: const DriveLink('1234567890ab', DriveLinkKind.spreadsheet)), DriveEntryType.googleSheet);
    });
    test('by extension when the mime is missing or generic', () {
      expect(DriveImport.entryType(name: 'notes.PDF'), DriveEntryType.pdf);
      expect(DriveImport.entryType(mimeType: 'application/octet-stream', name: 'notes.pptx'), DriveEntryType.slides);
      expect(DriveImport.entryType(name: 'README'), DriveEntryType.other);
    });
  });

  group('fileNameFrom (Content-Disposition)', () {
    test('RFC 5987 name wins', () {
      expect(DriveImport.fileNameFrom('attachment; filename="ExampleSpreadsheet.pdf"; filename*=UTF-8\'\'Example%20Spreadsheet.pdf'), 'Example Spreadsheet.pdf');
    });
    test('quoted', () => expect(DriveImport.fileNameFrom('attachment; filename="CSC 201 notes.pdf"'), 'CSC 201 notes.pdf'));
    test('bare', () => expect(DriveImport.fileNameFrom('attachment; filename=notes.pdf'), 'notes.pdf'));
    test('UTF-8 name', () => expect(DriveImport.fileNameFrom("attachment; filename*=UTF-8''Biochimie%20%C3%A9t%C3%A9.pdf"), 'Biochimie été.pdf'));
    test('no slashes in a name', () => expect(DriveImport.fileNameFrom('attachment; filename="../a/b.pdf"'), '.. a b.pdf'));
    test('none', () {
      expect(DriveImport.fileNameFrom(null), isNull);
      expect(DriveImport.fileNameFrom('inline'), isNull);
    });
  });

  group('confirmUri (the virus-scan page)', () {
    final base = Uri.parse('https://drive.usercontent.google.com/download?id=1BigFile&export=download&confirm=t');
    test('follows the download form with its hidden fields', () {
      const html = '''
<html><body><p>Google Drive can't scan this file for viruses.</p>
<form id="download-form" action="https://drive.usercontent.google.com/download" method="get">
<input type="submit" id="uc-download-link" class="goog-inline-block jfk-button jfk-button-action" value="Download anyway"/>
<input type="hidden" name="id" value="1BigFile">
<input type="hidden" name="export" value="download">
<input type="hidden" name="confirm" value="t">
<input type="hidden" name="uuid" value="0f7c-uuid">
</form></body></html>''';
      final u = DriveImport.confirmUri(html, base)!;
      expect(u.host, 'drive.usercontent.google.com');
      expect(u.path, '/download');
      expect(u.queryParameters, containsPair('uuid', '0f7c-uuid'));
      expect(u.queryParameters, containsPair('confirm', 't'));
      expect(u.queryParameters, containsPair('id', '1BigFile'));
    });
    test('follows an older confirm link', () {
      const html = '<a id="uc-download-link" href="/uc?export=download&amp;confirm=AbC1&amp;id=1BigFile">Download anyway</a>';
      final u = DriveImport.confirmUri(html, Uri.parse('https://drive.google.com/uc?id=1BigFile'))!;
      expect(u.queryParameters['confirm'], 'AbC1');
      expect(u.host, 'drive.google.com');
    });
    test('null on any other page', () => expect(DriveImport.confirmUri('<html>Error 404</html>', base), isNull));
  });

  group('problemFromHtml and sign-in', () {
    test('quota', () => expect(DriveImport.problemFromHtml('<p>Too many users have viewed or downloaded this file recently.</p>'), DriveProblem.busy));
    test('sign in', () {
      expect(DriveImport.problemFromHtml('<a href="https://accounts.google.com/ServiceLogin?continue=x">Sign in</a>'), DriveProblem.private);
      expect(DriveImport.problemFromHtml('<h1>You need access</h1>'), DriveProblem.private);
    });
    test('404 page', () => expect(DriveImport.problemFromHtml('<title>Error 404 (Not Found)!!1</title>'), DriveProblem.notFound));
    test('unknown', () => expect(DriveImport.problemFromHtml('<html>hello</html>'), isNull));
    test('isSignInPage', () {
      expect(DriveImport.isSignInPage(Uri.parse('https://accounts.google.com/v3/signin/identifier?continue=x')), isTrue);
      expect(DriveImport.isSignInPage(Uri.parse('https://www.google.com/accounts/ServiceLogin?x')), isTrue);
      expect(DriveImport.isSignInPage(Uri.parse('https://drive.usercontent.google.com/download?id=1')), isFalse);
    });
  });

  group('URLs', () {
    const link = DriveLink('1abcdefghijk', DriveLinkKind.file, resourceKey: '0-rk');
    test('download', () {
      expect(DriveImport.downloadUri(link).toString(), 'https://drive.usercontent.google.com/download?id=1abcdefghijk&export=download&confirm=t&resourcekey=0-rk');
    });
    test('export', () {
      expect(DriveImport.exportUri('1abcdefghijk', 'presentation').toString(), 'https://docs.google.com/presentation/d/1abcdefghijk/export?format=pdf');
    });
    test('folder', () {
      expect(DriveImport.folderUri(const DriveLink('1abcdefghijk', DriveLinkKind.folder)).toString(), 'https://drive.google.com/embeddedfolderview?id=1abcdefghijk');
    });
  });

  test('unescape', () => expect(DriveImport.unescape('a &amp; b &#39;c&#x27; &lt;d&gt; &quot;e&quot;'), 'a & b \'c\' <d> "e"'));
  test('isWebp', () {
    expect(DriveImport.isWebp('RIFF\x00\x00\x00\x00WEBP'.codeUnits), isTrue);
    expect(DriveImport.isWebp('RIFF\x00\x00\x00\x00WAVE'.codeUnits), isFalse);
  });

  group('assemble (folder → one document)', () {
    late Directory tmp;
    setUp(() async => tmp = await Directory.systemTemp.createTemp('plix_drive_test'));
    tearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    DriveDownload pdf(String name) {
      final f = File('${tmp.path}/$name')..writeAsStringSync('%PDF $name');
      return DriveDownload(file: f, name: name, type: DriveFileType.pdf, kind: ResourceFileKind.pdf, bytes: 10);
    }

    DriveDownload photo(String name) {
      final f = File('${tmp.path}/$name')..writeAsBytesSync(img.encodeJpg(img.Image(width: 40, height: 60)));
      return DriveDownload(file: f, name: name, type: DriveFileType.image, kind: ResourceFileKind.jpeg, bytes: 10);
    }

    DriveDownload word(String name) => DriveDownload(
        file: File('${tmp.path}/$name')..writeAsStringSync('PK'), name: name, type: DriveFileType.office, kind: ResourceFileKind.word, bytes: 2);

    test('PDFs appended in order, photos between them become pages, Word left out', () async {
      final engine = _FakeEngine();
      final capture = _FakeCapture(engine);
      final r = await DriveImport.assemble([pdf('a.pdf'), photo('p1.jpg'), photo('p2.jpg'), word('w.docx'), pdf('b.pdf')],
          capture: capture, title: 'CSC 201', work: tmp);
      expect(r.check.draft, isNotNull);
      expect(r.used, 4);
      expect(r.skipped.single.$1, 'w.docx');
      expect(capture.pdfContent, '%PDF a.pdf+%PDF img2+%PDF b.pdf');
      expect(engine.log, ['inspect a.pdf', 'jpegs 2', 'append run_1.pdf', 'inspect b.pdf', 'append b.pdf']);
      expect(tmp.listSync().whereType<Directory>(), isEmpty, reason: 'the combine folder is cleaned up');
    });

    test('a locked PDF is left out with a reason', () async {
      final engine = _FakeEngine()..locked.add('b.pdf');
      final capture = _FakeCapture(engine);
      final r = await DriveImport.assemble([pdf('a.pdf'), pdf('b.pdf'), pdf('c.pdf')], capture: capture, work: tmp);
      expect(r.used, 2);
      expect(r.skipped.single, ('b.pdf', 'It has a password'));
      expect(capture.pdfContent, '%PDF a.pdf+%PDF c.pdf');
    });

    test('photos only stay a photo draft (S21 still offers quality)', () async {
      final capture = _FakeCapture(_FakeEngine());
      final r = await DriveImport.assemble([photo('1.jpg'), photo('2.jpg')], capture: capture, work: tmp);
      expect(r.check.draft!.kind, CaptureKind.images);
      expect(capture.images!.length, 2);
    });

    test('only Word files: nothing to save', () async {
      final r = await DriveImport.assemble([word('a.docx'), word('b.pptx')], capture: _FakeCapture(_FakeEngine()), work: tmp);
      expect(r.check.draft, isNull);
      expect(r.skipped.length, 2);
    });
  });
}

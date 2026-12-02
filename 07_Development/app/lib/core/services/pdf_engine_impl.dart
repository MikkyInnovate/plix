import 'dart:io';
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'image_compressor.dart';
import 'pdf_engine.dart';

/// Thrown when an append would take a document over 300 pages (S21 300-page state).
class TooManyPagesException implements Exception {
  const TooManyPagesException(this.wouldBe);
  final int wouldBe;
  @override
  String toString() => 'TooManyPagesException($wouldBe pages)';
}

/// PDFium (via pdfrx) implementation of [PdfEngine].
/// Call `pdfrxFlutterInitialize()` once at startup (main.dart).
class PdfiumEngine implements PdfEngine {
  const PdfiumEngine();

  /// A4 width in PDF points. Scans are placed at this width, height by aspect.
  static const a4Width = 595.28;
  static const _a4Width = a4Width;

  @override
  Future<PdfInspection> inspect(String path, {String? password}) async {
    final file = File(path);
    if (!await file.exists()) {
      return const PdfInspection(pageCount: 0, sizeBytes: 0, problem: PdfProblem.damaged);
    }
    final size = await file.length();
    if (size > DocLimits.maxFileBytes) {
      return PdfInspection(pageCount: 0, sizeBytes: size, problem: PdfProblem.tooLarge);
    }
    if (size < 8 || !await _hasPdfMagic(file)) {
      return PdfInspection(pageCount: 0, sizeBytes: size, problem: PdfProblem.damaged);
    }

    PdfDocument? doc;
    try {
      doc = await PdfDocument.openFile(path, passwordProvider: _once(password));
      final count = doc.pages.length;
      final problem = count == 0
          ? PdfProblem.damaged
          : count > DocLimits.maxPages
              ? PdfProblem.tooManyPages
              : PdfProblem.none;
      return PdfInspection(pageCount: count, sizeBytes: size, problem: problem);
    } on PdfPasswordException {
      return PdfInspection(
        pageCount: 0,
        sizeBytes: size,
        problem: password == null ? PdfProblem.passwordProtected : PdfProblem.wrongPassword,
      );
    } catch (_) {
      return PdfInspection(pageCount: 0, sizeBytes: size, problem: PdfProblem.damaged);
    } finally {
      await doc?.dispose();
    }
  }

  @override
  Future<int> createFromJpegs({required String outPath, required List<JpegPage> pages}) async {
    if (pages.isEmpty) throw ArgumentError('no pages');
    if (pages.length > DocLimits.maxPages) throw TooManyPagesException(pages.length);
    final sources = <PdfDocument>[];
    PdfDocument? out;
    try {
      // Each JPEG goes into the PDF as it is (PDFium's FPDFImageObj_LoadJpegFileInline embeds the DCT data: no decode,
      // no re-encode), on pdfrx's background worker. The files are read together up front.
      final all = await Future.wait([for (final p in pages) File(p.path).readAsBytes()]);
      for (var i = 0; i < pages.length; i++) {
        final p = pages[i];
        final bytes = all[i];
        sources.add(await PdfDocument.createFromJpegData(
          bytes,
          width: _a4Width,
          height: _a4Width * p.height / p.width,
          sourceName: 'jpeg:${p.path}',
        ));
      }
      out = await PdfDocument.createNew(sourceName: 'new:$outPath:${DateTime.now().microsecondsSinceEpoch}');
      out.pages = [for (final s in sources) ...s.pages];
      final data = await out.encodePdf();
      await _atomicWrite(outPath, data);
      return pages.length;
    } finally {
      await out?.dispose();
      for (final s in sources) {
        await s.dispose();
      }
    }
  }

  @override
  Future<int> appendPdf({required String targetPdfPath, required String sourcePdfPath}) async {
    PdfDocument? target;
    PdfDocument? source;
    Uint8List data;
    int total;
    try {
      target = await PdfDocument.openFile(targetPdfPath);
      source = await PdfDocument.openFile(sourcePdfPath);
      total = target.pages.length + source.pages.length;
      if (total > DocLimits.maxPages) throw TooManyPagesException(total);
      target.pages = [...target.pages, ...source.pages];
      data = await target.encodePdf();
    } finally {
      // Close both before replacing the file PDFium has open.
      await target?.dispose();
      await source?.dispose();
    }
    await _atomicWrite(targetPdfPath, data);
    return total;
  }

  @override
  Future<void> removePassword({required String path, required String password, required String outPath}) async {
    final doc = await PdfDocument.openFile(path, passwordProvider: _once(password));
    try {
      final data = await doc.encodePdf(removeSecurity: true);
      await _atomicWrite(outPath, data);
    } finally {
      await doc.dispose();
    }
  }

  @override
  Future<void> snapshot({required String pdfPath, required String outPath}) async {
    await Directory(File(outPath).parent.path).create(recursive: true);
    await File(pdfPath).copy(outPath);
  }

  @override
  Future<Uint8List?> thumbnailJpeg(String pdfPath, {int width = 360}) async {
    PdfDocument? doc;
    PdfImage? image;
    try {
      doc = await PdfDocument.openFile(pdfPath);
      if (doc.pages.isEmpty) return null;
      final page = doc.pages.first;
      final height = (width * page.height / page.width).round();
      image = await page.render(
        width: width,
        height: height,
        fullWidth: width.toDouble(),
        fullHeight: height.toDouble(),
        backgroundColor: 0xffffffff,
      );
      if (image == null) return null;
      return await ImageCompressor.thumbnailFromBgra(image.pixels, image.width, image.height);
    } catch (_) {
      return null;
    } finally {
      image?.dispose();
      await doc?.dispose();
    }
  }

  // ---- helpers ----

  /// Gives PDFium the password once; returning null afterwards makes a wrong
  /// password fail fast with PdfPasswordException instead of looping.
  static PdfPasswordProvider _once(String? password) {
    var used = false;
    return () {
      if (used || password == null) return null;
      used = true;
      return password;
    };
  }

  static Future<bool> _hasPdfMagic(File f) async {
    final raf = await f.open();
    try {
      // The header may follow a little junk; PDF readers accept it within 1 KB.
      final head = await raf.read(1024);
      return String.fromCharCodes(head).contains('%PDF-');
    } finally {
      await raf.close();
    }
  }

  /// Write `<path>.tmp`, flush, then rename over [path] (AC-REL-01).
  static Future<void> _atomicWrite(String path, List<int> data) async {
    final tmp = File('$path.tmp');
    await tmp.parent.create(recursive: true);
    await tmp.writeAsBytes(data, flush: true);
    await tmp.rename(path);
  }
}

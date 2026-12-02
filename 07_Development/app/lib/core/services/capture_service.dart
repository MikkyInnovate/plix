import 'dart:io';

import 'capture_draft.dart';
import 'document_converter.dart';
import 'document_files.dart';
import 'image_compressor.dart';
import 'pdf_engine.dart';
import 'pdf_engine_impl.dart';
import 'scanner_service.dart';

/// Result of checking a file picked in S22 (FR-DOC-04).
class ImportCheck {
  const ImportCheck.ok(this.draft)
      : problem = PdfProblem.none,
        convertProblem = null;
  const ImportCheck.refused(this.problem)
      : draft = null,
        convertProblem = null;

  /// A Word / PowerPoint / other document that couldn't be turned into a PDF (the original is untouched).
  const ImportCheck.notConverted(ConvertProblem this.convertProblem)
      : draft = null,
        problem = PdfProblem.damaged;
  final CaptureDraft? draft;
  final PdfProblem problem;

  /// Set when the refusal is about conversion, not the PDF.
  final ConvertProblem? convertProblem;
}

/// What Save did, so S21 can update the Library and show T1.
class SavedPages {
  const SavedPages({required this.pdfPath, required this.totalPages, required this.addedPages, required this.sizeBytes});
  final String pdfPath;
  final int totalPages;
  final int addedPages;
  final int sizeBytes;
}

/// Scan → check → save, all on the device (FR-DOC-01..05). Nothing here
/// touches the network: publishing is a separate step (S40, PublishService).
class CaptureService {
  const CaptureService({
    this.engine = const PdfiumEngine(),
    this.scanner = const SystemScannerService(),
    this.converter = const DocumentConverter(),
  });

  final PdfEngine engine;
  final ScannerService scanner;

  /// Word, PowerPoint, Excel, iWork, RTF, text, HTML, CSV → PDF (iOS only).
  final DocumentConverter converter;

  /// HEIC isn't decodable by package:image, so iPhone photos must come through
  /// as JPEG (the picker converts them when HEIC isn't listed).
  static const imageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  // ---- S20 ----

  Future<(ScanOutcome, CaptureDraft?)> scan() async {
    final r = await scanner.scan();
    if (r.outcome != ScanOutcome.scanned) return (r.outcome, null);
    return (
      ScanOutcome.scanned,
      CaptureDraft(kind: CaptureKind.scan, inboxDir: r.inboxDir!, pageCount: r.jpegPaths.length, jpegPaths: r.jpegPaths),
    );
  }

  // ---- S22 ----

  /// Checks one picked file. PDFs are copied into the inbox first so the
  /// picker's temporary copy can disappear safely.
  Future<ImportCheck> importPdf(String pickedPath, {String? name, String? password}) async {
    final size = await File(pickedPath).length();
    if (size > DocLimits.maxFileBytes) return const ImportCheck.refused(PdfProblem.tooLarge);

    final check = await engine.inspect(pickedPath, password: password);
    if (!check.ok) return ImportCheck.refused(check.problem);

    final inbox = await DocumentFiles.newInbox();
    final dst = '${inbox.path}/import.pdf';
    if (password != null) {
      await engine.removePassword(path: pickedPath, password: password, outPath: dst); // AC-DOC-04b
    } else {
      await File(pickedPath).copy(dst);
    }
    return ImportCheck.ok(CaptureDraft(
      kind: CaptureKind.pdf,
      inboxDir: inbox.path,
      pageCount: check.pageCount,
      pdfPath: dst,
      suggestedTitle: _titleFrom(name),
      sizeBytes: await File(dst).length(),
    ));
  }

  /// A document that isn't a PDF (Word, PowerPoint, Excel, Keynote, Pages, Numbers, RTF, text, HTML, CSV): converted
  /// to a PDF on the phone, then checked and kept exactly like an imported PDF, so S21 gets an ordinary PDF draft.
  /// [pickedPath] is only read; its extension (or [ext], when the path has none, as a Drive download may not) says
  /// what it is. The conversion's working folder is removed whatever happens.
  Future<ImportCheck> importDocument(String pickedPath, {String? name, String? ext}) async {
    final size = await File(pickedPath).length();
    if (size > DocLimits.maxFileBytes) return const ImportCheck.refused(PdfProblem.tooLarge);
    if (!converter.available) return const ImportCheck.notConverted(ConvertProblem.unavailable);
    final type = ext ?? DocumentConverter.extensionOf(pickedPath);
    if (!DocumentConverter.extensions.contains(type)) return const ImportCheck.notConverted(ConvertProblem.unsupported);

    final work = await Directory.systemTemp.createTemp('plix_convert');
    try {
      // the native side picks its renderer by extension: give it a typed copy (never the original)
      final input = '${work.path}/source.$type';
      await File(pickedPath).copy(input);
      final out = '${work.path}/converted.pdf';
      try {
        await converter.toPdf(input, out);
      } on DocumentConvertException catch (e) {
        return ImportCheck.notConverted(e.problem);
      }
      return await importPdf(out, name: name ?? pickedPath.split('/').last);
    } finally {
      try {
        if (work.existsSync()) work.deleteSync(recursive: true);
      } catch (_) {}
    }
  }

  /// Converts a document to a PDF at [outPath] for a folder import (no draft). Throws [DocumentConvertException].
  Future<void> convertToPdf(String path, String outPath, {String? ext}) async {
    final type = ext ?? DocumentConverter.extensionOf(path);
    if (!DocumentConverter.extensions.contains(type)) throw const DocumentConvertException(ConvertProblem.unsupported);
    final input = '$outPath.source.$type';
    await File(path).copy(input);
    try {
      await converter.toPdf(input, outPath);
    } finally {
      try {
        File(input).deleteSync();
      } catch (_) {}
    }
  }

  /// Photos from Files are handled like a scan (compressed on Save).
  Future<ImportCheck> importImages(List<String> pickedPaths, {String? name}) async {
    if (pickedPaths.isEmpty) return const ImportCheck.refused(PdfProblem.damaged);
    if (pickedPaths.length > DocLimits.maxPages) return const ImportCheck.refused(PdfProblem.tooManyPages);
    var total = 0;
    for (final p in pickedPaths) {
      total += await File(p).length();
    }
    if (total > DocLimits.maxFileBytes) return const ImportCheck.refused(PdfProblem.tooLarge);

    final inbox = await DocumentFiles.newInbox();
    final paths = <String>[];
    for (var i = 0; i < pickedPaths.length; i++) {
      final ext = pickedPaths[i].split('.').last.toLowerCase();
      final dst = '${inbox.path}/raw_${(i + 1).toString().padLeft(3, '0')}.$ext';
      await File(pickedPaths[i]).copy(dst);
      paths.add(dst);
    }
    return ImportCheck.ok(CaptureDraft(
      kind: CaptureKind.images,
      inboxDir: inbox.path,
      pageCount: paths.length,
      jpegPaths: paths,
      suggestedTitle: _titleFrom(name),
      sizeBytes: total,
    ));
  }

  // ---- S21 ----

  /// "New document": the capture becomes `plix_docs/<docId>/doc.pdf`.
  Future<SavedPages> saveAsNew(CaptureDraft draft, String docId, PageQuality quality) async {
    final pdfPath = await DocumentFiles.docPdfPath(docId);
    try {
      if (draft.isImage) {
        final pagesDir = await DocumentFiles.docPagesDir(docId);
        final pages = await ImageCompressor.compressAll(
          sources: draft.jpegPaths,
          outDir: pagesDir.path,
          quality: quality,
        );
        await engine.createFromJpegs(
          outPath: pdfPath,
          pages: [for (final p in pages) JpegPage(p.path, p.width, p.height)],
        );
      } else {
        await DocumentFiles.move(draft.pdfPath!, pdfPath);
      }
    } catch (_) {
      await DocumentFiles.deleteDoc(docId); // nothing half-saved
      rethrow;
    }
    await discard(draft);
    return SavedPages(
      pdfPath: pdfPath,
      totalPages: draft.pageCount,
      addedPages: draft.pageCount,
      sizeBytes: await File(pdfPath).length(),
    );
  }

  /// "Add to [document]": new pages go at the end (FR-DOC-03). Throws
  /// [TooManyPagesException] when the target can't take them.
  Future<SavedPages> appendTo(CaptureDraft draft, String docId, String targetPdfPath, PageQuality quality) async {
    String sourcePdf;
    final newJpegs = <String>[];
    if (draft.isImage) {
      final pagesDir = await DocumentFiles.docPagesDir(docId);
      final already = pagesDir.listSync().whereType<File>().where((f) => f.path.endsWith('.jpg')).length;
      final pages = await ImageCompressor.compressAll(
        sources: draft.jpegPaths,
        outDir: pagesDir.path,
        quality: quality,
        startIndex: already + 1,
      );
      newJpegs.addAll(pages.map((p) => p.path));
      sourcePdf = '${draft.inboxDir}/new_pages.pdf';
      await engine.createFromJpegs(
        outPath: sourcePdf,
        pages: [for (final p in pages) JpegPage(p.path, p.width, p.height)],
      );
    } else {
      sourcePdf = draft.pdfPath!;
    }

    try {
      final total = await engine.appendPdf(targetPdfPath: targetPdfPath, sourcePdfPath: sourcePdf);
      await discard(draft);
      return SavedPages(
        pdfPath: targetPdfPath,
        totalPages: total,
        addedPages: draft.pageCount,
        sizeBytes: await File(targetPdfPath).length(),
      );
    } catch (_) {
      for (final j in newJpegs) {
        await DocumentFiles.deleteQuietly(j); // the target is untouched; drop the orphan pages
      }
      rethrow;
    }
  }

  Future<void> discard(CaptureDraft draft) => DocumentFiles.deleteQuietly(draft.inboxDir);

  static String? _titleFrom(String? name) {
    if (name == null) return null;
    final t = name.replaceAll(RegExp(r'\.[A-Za-z0-9]+$'), '').replaceAll(RegExp(r'[_]+'), ' ').trim();
    return t.isEmpty ? null : t;
  }
}

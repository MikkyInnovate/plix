import 'dart:typed_data';

/// The PDF engine sits behind this interface so PdfBox-Android can replace
/// PDFium without touching UI (Technical_Feasibility handoff note 1, risk R13).
/// Implementation: `PdfiumEngine` (pdfrx) in pdf_engine_impl.dart.
abstract interface class PdfEngine {
  /// Opens [path] and reports what Plix needs before importing it (FR-DOC-04,
  /// AC-DOC-04, AC-DOC-04b). Pass [password] on the second try.
  Future<PdfInspection> inspect(String path, {String? password});

  /// Builds a new PDF from already-compressed JPEG pages (FR-DOC-02 "New document").
  /// Returns the page count.
  Future<int> createFromJpegs({required String outPath, required List<JpegPage> pages});

  /// Appends every page of [sourcePdfPath] to the end of [targetPdfPath]
  /// (FR-DOC-03). Existing pages are copied over as they are, so an imported
  /// PDF keeps its text layer (AC-DOC-03b). Atomic: writes `<target>.tmp`,
  /// then renames, so a crash never leaves a half-written document (AC-REL-01).
  /// Returns the new page count.
  Future<int> appendPdf({required String targetPdfPath, required String sourcePdfPath});

  /// Saves a copy of a password-protected PDF without the password (AC-DOC-04b).
  Future<void> removePassword({required String path, required String password, required String outPath});

  /// Snapshot for publishing or sending (FR-PUB-06, FR-SND-02).
  Future<void> snapshot({required String pdfPath, required String outPath});

  /// Page 1 as a small JPEG for the publish thumbnail (≤ 50 KB, PRD §6 Data).
  Future<Uint8List?> thumbnailJpeg(String pdfPath, {int width = 360});
}

class JpegPage {
  const JpegPage(this.path, this.width, this.height);
  final String path;
  final int width;
  final int height;
}

enum PdfProblem { none, passwordProtected, wrongPassword, damaged, tooManyPages, tooLarge }

class PdfInspection {
  const PdfInspection({required this.pageCount, required this.sizeBytes, required this.problem});
  final int pageCount;
  final int sizeBytes;
  final PdfProblem problem;

  bool get ok => problem == PdfProblem.none;
}

/// PRD §6 Limits.
abstract final class DocLimits {
  static const maxPages = 300;
  static const maxFileBytes = 50 * 1024 * 1024; // "50 MB" (MiB, matches supabase/_shared/limits.ts)
}

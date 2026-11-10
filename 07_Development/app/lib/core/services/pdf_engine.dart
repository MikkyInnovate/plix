/// The PDF engine sits behind this interface so PdfBox-Android can replace
/// pdfrx_engine without touching UI (Technical_Feasibility handoff note 1,
/// risk R13). Interface only; nothing implements it yet.
abstract interface class PdfEngine {
  /// Appends pages at the end; existing pages are never altered (FR-DOC-03).
  /// Must be atomic: write `doc.pdf.tmp`, fsync, rename, with an `append_ops`
  /// row for crash recovery (AC-REL-01). Returns the new page count.
  Future<int> appendJpegPages({required String pdfPath, required List<String> jpegPaths});

  /// Builds a new PDF from scanned JPEGs (FR-DOC-02 "New document").
  Future<void> createFromJpegs({required String outPath, required List<String> jpegPaths});

  /// Snapshot for publishing or sending (FR-PUB-06, FR-SND-02).
  Future<void> snapshot({required String pdfPath, required String outPath});

  /// Refuses password-protected and damaged files (FR-DOC-04, AC-DOC-04).
  Future<PdfInspection> inspect(String path);
}

enum PdfProblem { none, passwordProtected, damaged, tooManyPages, tooLarge }

class PdfInspection {
  const PdfInspection({required this.pageCount, required this.sizeBytes, required this.problem});
  final int pageCount;
  final int sizeBytes;
  final PdfProblem problem;
}

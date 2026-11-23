/// A scan or an import that has been checked but not saved yet. S20/S22 make
/// one, S21 turns it into a document (or appends it to one), then drops it.
enum CaptureKind {
  /// Camera scan: raw JPEGs, compressed on Save once the quality is chosen (FR-DOC-05).
  scan,

  /// Photos imported from Files: handled like a scan.
  images,

  /// A PDF from Files or the share sheet, already checked and password-free (FR-DOC-04).
  pdf,
}

class CaptureDraft {
  const CaptureDraft({
    required this.kind,
    required this.inboxDir,
    required this.pageCount,
    this.jpegPaths = const [],
    this.pdfPath,
    this.suggestedTitle,
    this.sizeBytes = 0,
  });

  final CaptureKind kind;

  /// The capture's own folder under plix_inbox/, deleted once saved or cancelled.
  final String inboxDir;
  final int pageCount;
  final List<String> jpegPaths;
  final String? pdfPath;
  final String? suggestedTitle;
  final int sizeBytes;

  bool get isImage => kind != CaptureKind.pdf;
}

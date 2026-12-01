// Web stand-in for share_stamp_pdfium.dart: a browser can't reach PDFium's C API, so shared PDFs go out unstamped
// on the web build (ShareStamp falls back to the original file whenever stamping fails).

/// One stamping run (same shape as the device version).
class ShareStampJob {
  const ShareStampJob(this.documentAddress, this.spec, this.pdfiumModulePath);
  final int documentAddress;
  final ShareStampSpec spec;
  final String? pdfiumModulePath;
}

/// What the band says and where it links.
class ShareStampSpec {
  const ShareStampSpec({required this.line, this.uri});
  final String line;
  final String? uri;

  static const marker = 'Shared on Plix';
}

/// Never runs a stamp on the web: throws so the caller shares the original.
int stampDocumentInWorker(ShareStampJob job) => throw UnsupportedError('No PDF stamping on the web');

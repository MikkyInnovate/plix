/// Scanning sits behind this interface (Technical_Feasibility §2).
/// ML Kit first (no camera permission, FR-DOC-01, AC-DOC-01); the fallback
/// scanner asks for CAMERA only when it opens (AC-DOC-01b). Interface only.
abstract interface class ScannerService {
  /// Returns JPEG paths in app-private `inbox/`, or a reason it couldn't scan.
  Future<ScanResult> scan({int? pageLimit});
}

enum ScanOutcome {
  scanned,
  cancelled, // S20 "Cancel → back, nothing saved"
  cameraDenied, // offer Import, nothing lost
  unavailable, // "Scanning isn't available on this phone. Import a PDF instead."
}

class ScanResult {
  const ScanResult(this.outcome, [this.jpegPaths = const []]);
  final ScanOutcome outcome;
  final List<String> jpegPaths;
}

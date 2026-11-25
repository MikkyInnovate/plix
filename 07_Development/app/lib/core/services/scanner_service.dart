import 'package:cunning_document_scanner/cunning_document_scanner.dart' as cds;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'document_files.dart';

/// Scanning sits behind this interface (Technical_Feasibility §2).
/// ML Kit first (no camera permission, FR-DOC-01, AC-DOC-01); the fallback
/// scanner asks for CAMERA only when it opens (AC-DOC-01b).
abstract interface class ScannerService {
  /// Returns JPEG paths in app-private `plix_inbox/`, or a reason it couldn't scan.
  Future<ScanResult> scan({int? pageLimit});
}

enum ScanOutcome {
  scanned,
  cancelled, // S20 "Cancel → back, nothing saved"
  cameraDenied, // offer Import, nothing lost
  unavailable, // "Scanning isn't available on this phone. Import a PDF instead."
}

class ScanResult {
  const ScanResult(this.outcome, [this.jpegPaths = const [], this.inboxDir]);
  final ScanOutcome outcome;
  final List<String> jpegPaths;
  final String? inboxDir;
}

/// Android: Google ML Kit Document Scanner (system UI, no CAMERA permission),
/// with the package's own fallback scanner where Play services can't run it.
/// iOS: VisionKit's VNDocumentCameraViewController (asks for the camera).
class SystemScannerService implements ScannerService {
  const SystemScannerService();

  @override
  Future<ScanResult> scan({int? pageLimit}) async {
    try {
      final result = await cds.CunningDocumentScanner.scanDocuments(
        noOfPages: pageLimit ?? 100,
        scannerSource: cds.ScannerSource.camera,
        output: cds.ScanOutput.images,
      );
      if (result == null || result.images.isEmpty) return const ScanResult(ScanOutcome.cancelled);

      // The plugin writes to its cache, which the OS may clear. Move pages into
      // our own inbox straight away.
      final inbox = await DocumentFiles.newInbox();
      final paths = <String>[];
      for (var i = 0; i < result.images.length; i++) {
        final src = result.images[i].replaceFirst('file://', '');
        final dst = '${inbox.path}/raw_${(i + 1).toString().padLeft(3, '0')}.jpg';
        await DocumentFiles.move(src, dst);
        paths.add(dst);
      }
      return ScanResult(ScanOutcome.scanned, paths, inbox.path);
    } on cds.CunningDocumentScannerException catch (e) {
      debugPrint('Scanner: $e');
      return ScanResult(e.code == 'permission_denied' ? ScanOutcome.cameraDenied : ScanOutcome.unavailable);
    } on PlatformException catch (e) {
      debugPrint('Scanner: ${e.code} ${e.message}');
      final denied = e.code.toLowerCase().contains('permission');
      return ScanResult(denied ? ScanOutcome.cameraDenied : ScanOutcome.unavailable);
    } on MissingPluginException {
      return const ScanResult(ScanOutcome.unavailable);
    }
  }
}

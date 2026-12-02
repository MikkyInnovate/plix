import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:cunning_document_scanner/cunning_document_scanner.dart' as cds;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;

import 'document_files.dart';
import 'image_compressor.dart' show JpegHeader;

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

/// The "Auto edges" scanner (Mikky, 2026-12-01). S20 opens the Plix camera by default, which keeps exactly what
/// the student framed; this system scanner finds the page and squares it up itself, so it stays one toggle away
/// for students who like that.
///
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

/// WYSIWYG for the Plix camera (Mikky, 2026-12-01: "when it snaps it looks like a different angle … not exactly
/// what I snapped").
///
/// The live view cover-fills the space between the camera's bars, so the screen trims the frame's edges. Each still is
/// trimmed the same way: first to the preview's shape (when a phone hands back a still of another shape: a high-res
/// photo format, a lens with another sensor), then to the view's shape, both centred. Nothing else is cropped or
/// straightened: that's the student's call, in Edit page.
///
/// Speed (Mikky, 2026-12-01: "the time it takes to snap … is slow"): the header is read without decoding, a still that
/// already matches is left byte for byte, and the trim is one pass done by the OS (Flutter's image decoder, then
/// ImageIO / Bitmap encodes the JPEG via flutter_image_compress). The pure-Dart decode + encode is only the fallback.
abstract final class CameraFraming {
  /// A shape within 1 % of the target is left as it is.
  static const tolerance = 0.01;

  /// The centred trim, in upright pixels, that turns an upright [width]×[height] still into what the screen showed:
  /// to [previewAspect] first, then to [viewAspect] (both width ÷ height; 0 skips a step). Null: nothing to trim.
  static ({int x, int y, int w, int h})? rectFor(int width, int height, double previewAspect, double viewAspect) {
    var x = 0, y = 0, w = width, h = height;
    for (final a in [previewAspect, viewAspect]) {
      if (a <= 0 || w <= 0 || h <= 0 || ((w / h) / a - 1).abs() <= tolerance) continue;
      if (w / h > a) {
        final cw = (h * a).round(); // wider than the target: trim the sides
        x += (w - cw) ~/ 2;
        w = cw;
      } else {
        final ch = (w / a).round(); // taller: trim top and bottom
        y += (h - ch) ~/ 2;
        h = ch;
      }
    }
    if (w == width && h == height) return null;
    return (x: x, y: y, w: w, h: h);
  }

  /// Frames the camera's still at [src]. Returns [src] when it already matches (nothing written), else writes the
  /// trimmed page to [dst] and returns [dst]; [src] is left for the caller to delete.
  static Future<String> frame(String src, String dst, {required double previewAspect, required double viewAspect}) async {
    final head = await JpegHeader.readFileWithOrientation(src);
    if (head == null) {
      // Not a JPEG header we can read: let the Dart decoder work it out.
      return await Isolate.run(() => _frameDart(src, dst, null, previewAspect, viewAspect)) ? dst : src;
    }
    final (uw, uh) = JpegHeader.upright(head);
    final rect = rectFor(uw, uh, previewAspect, viewAspect);
    if (rect == null) return src;
    try {
      await _frameNative(src, dst, uw, uh, rect);
    } catch (e) {
      debugPrint('Plix camera framing: native trim failed, using the Dart path: $e');
      await Isolate.run(() => _frameDart(src, dst, rect, previewAspect, viewAspect));
    }
    return dst;
  }

  static Future<void> _frameNative(String src, String dst, int uw, int uh, ({int x, int y, int w, int h}) r) async {
    // Flutter's decoder (native, off the UI thread) turns the still upright by its EXIF orientation.
    final buffer = await ui.ImmutableBuffer.fromUint8List(await File(src).readAsBytes());
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final codec = await descriptor.instantiateCodec();
    ui.Image? image;
    ByteData? rgba;
    try {
      image = (await codec.getNextFrame()).image;
      if (image.width != uw || image.height != uh) {
        throw StateError('decoded ${image.width}×${image.height}, expected upright $uw×$uh');
      }
      rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    } finally {
      image?.dispose();
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();
    }
    if (rgba == null) throw StateError('no pixels');
    final pixels = TransferableTypedData.fromList([rgba.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes)]);
    rgba = null;
    // The trim itself is a copy of rows into an uncompressed BMP (the one image format both ImageIO and Android's
    // BitmapFactory read without a decoder of their own), in a background isolate.
    final bmp = await Isolate.run(() => bmpCrop(pixels.materialize().asUint8List(), uw, r));
    final jpg = await FlutterImageCompress.compressWithList(
      bmp,
      minWidth: 1 << 20, // never scaled
      minHeight: 1 << 20,
      quality: 95,
      autoCorrectionAngle: false,
      keepExif: false,
      format: CompressFormat.jpeg,
    );
    if (jpg.isEmpty) throw StateError('native encode returned nothing');
    final tmp = File('$dst.part');
    await tmp.writeAsBytes(jpg, flush: true);
    await tmp.rename(dst); // atomic: a half-written page is never read
  }

  /// A 24-bit bottom-up BMP of rect [r] from straight RGBA pixels [rgba] that are [stride] pixels wide.
  @visibleForTesting
  static Uint8List bmpCrop(Uint8List rgba, int stride, ({int x, int y, int w, int h}) r) {
    final row = (r.w * 3 + 3) & ~3;
    const head = 54;
    final out = Uint8List(head + row * r.h);
    final bd = ByteData.sublistView(out);
    out[0] = 0x42; // 'B'
    out[1] = 0x4D; // 'M'
    bd.setUint32(2, out.length, Endian.little);
    bd.setUint32(10, head, Endian.little);
    bd.setUint32(14, 40, Endian.little); // BITMAPINFOHEADER
    bd.setInt32(18, r.w, Endian.little);
    bd.setInt32(22, r.h, Endian.little); // positive: bottom-up rows
    bd.setUint16(26, 1, Endian.little);
    bd.setUint16(28, 24, Endian.little);
    bd.setUint32(34, row * r.h, Endian.little);
    bd.setInt32(38, 2835, Endian.little); // 72 dpi
    bd.setInt32(42, 2835, Endian.little);
    for (var y = 0; y < r.h; y++) {
      var s = ((r.y + y) * stride + r.x) * 4;
      var d = head + (r.h - 1 - y) * row;
      for (var x = 0; x < r.w; x++, s += 4, d += 3) {
        out[d] = rgba[s + 2];
        out[d + 1] = rgba[s + 1];
        out[d + 2] = rgba[s];
      }
    }
    return out;
  }

  /// The pure-Dart trim (fallback): decode, turn upright, crop, encode. [rect] null: work it out after decoding.
  static bool _frameDart(String src, String dst, ({int x, int y, int w, int h})? rect, double previewAspect, double viewAspect) {
    final decoded = img.decodeImage(File(src).readAsBytesSync());
    if (decoded == null) return false;
    final page = img.bakeOrientation(decoded);
    final r = rect ?? rectFor(page.width, page.height, previewAspect, viewAspect);
    if (r == null) return false;
    final crop = img.copyCrop(page, x: r.x, y: r.y, width: r.w, height: r.h);
    final tmp = File('$dst.part');
    tmp.writeAsBytesSync(img.encodeJpg(crop, quality: 95), flush: true);
    tmp.renameSync(dst);
    return true;
  }
}

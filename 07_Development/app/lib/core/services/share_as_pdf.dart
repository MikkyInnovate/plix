import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import 'pdf_engine.dart';
import 'pdf_engine_impl.dart';

/// Sharing always sends a PDF (Mikky, 2026-12-01: "after sharing, why is it sharing like an image, it should be a PDF").
/// A photo resource (JPG/PNG, e.g. a WhatsApp image) becomes a one-page PDF named after the material; a PDF passes
/// through. Anything else, or any failure, returns the original path so sharing never breaks.
abstract final class ShareAsPdf {
  static Future<String> ensure(String path, {required String title}) async {
    try {
      final f = File(path);
      final head = await f.openRead(0, 8).fold<List<int>>([], (a, b) => a..addAll(b));
      if (head.length >= 4 && String.fromCharCodes(head.take(4)) == '%PDF') return path;
      final isJpeg = head.length >= 3 && head[0] == 0xFF && head[1] == 0xD8 && head[2] == 0xFF;
      final isPng = head.length >= 8 && head[0] == 0x89 && head[1] == 0x50 && head[2] == 0x4E && head[3] == 0x47;
      if (!isJpeg && !isPng) return path;

      final dir = Directory('${(await getTemporaryDirectory()).path}/plix-share-pdf');
      await dir.create(recursive: true);
      final jpg = '${dir.path}/page.jpg';
      // decode + upright + re-encode as JPEG off the UI isolate (PNGs and EXIF-rotated photos)
      final size = await Isolate.run(() {
        final decoded = img.decodeImage(File(path).readAsBytesSync());
        if (decoded == null) return null;
        final upright = img.bakeOrientation(decoded);
        File(jpg).writeAsBytesSync(img.encodeJpg(upright, quality: 90), flush: true);
        return [upright.width, upright.height];
      });
      if (size == null) return path;
      final safe = title.replaceAll(RegExp(r'[^\w\s\-.()]'), '').trim();
      final out = '${dir.path}/${safe.isEmpty ? 'Plix' : safe}.pdf';
      await const PdfiumEngine().createFromJpegs(outPath: out, pages: [JpegPage(jpg, size[0], size[1])]);
      return out;
    } catch (_) {
      return path;
    }
  }

  /// A copy named "<title> · Plix.pdf" for the share sheet (Mikky, 2026-12-01: a shared file was just called "Neco").
  /// Returns the original path if the copy fails.
  static Future<String> named(String path, {required String title}) async {
    try {
      final safe = title.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
      final dir = Directory('${(await getTemporaryDirectory()).path}/plix-share-named/${DateTime.now().microsecondsSinceEpoch}');
      await dir.create(recursive: true);
      final out = '${dir.path}/${safe.isEmpty ? 'Plix' : '$safe · Plix'}.pdf';
      await File(path).copy(out);
      return out;
    } catch (_) {
      return path;
    }
  }
}

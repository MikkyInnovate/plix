import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// FR-DOC-05 / AC-DOC-05: pages are ~1600 px on the long side.
/// Standard ≤ 250 KB per page; Text mode (greyscale, extra contrast) ≤ 120 KB.
enum PageQuality { standard, textMode }

class CompressedPage {
  const CompressedPage(this.path, this.width, this.height, this.bytes);
  final String path;
  final int width;
  final int height;
  final int bytes;
}

abstract final class ImageCompressor {
  static const longSide = 1600;
  static int budgetBytes(PageQuality q) => q == PageQuality.textMode ? 120 * 1024 : 250 * 1024;

  /// Compresses each page into [outDir] as 001.jpg, 002.jpg… (numbered from [startIndex]).
  /// Runs in a background isolate so the save sheet keeps animating.
  static Future<List<CompressedPage>> compressAll({
    required List<String> sources,
    required String outDir,
    required PageQuality quality,
    int startIndex = 1,
  }) {
    final budget = budgetBytes(quality);
    final text = quality == PageQuality.textMode;
    return Isolate.run(() {
      final out = <CompressedPage>[];
      for (var i = 0; i < sources.length; i++) {
        final name = (startIndex + i).toString().padLeft(3, '0');
        out.add(_compressOne(sources[i], '$outDir/$name.jpg', budget, text));
      }
      return out;
    });
  }

  static CompressedPage _compressOne(String src, String dst, int budget, bool text) {
    final decoded = img.decodeImage(File(src).readAsBytesSync());
    if (decoded == null) throw const FormatException('unreadable image');
    var page = img.bakeOrientation(decoded); // camera EXIF rotation → pixels

    final long = page.width > page.height ? page.width : page.height;
    if (long > longSide) {
      page = page.width >= page.height
          ? img.copyResize(page, width: longSide, interpolation: img.Interpolation.average)
          : img.copyResize(page, height: longSide, interpolation: img.Interpolation.average);
    }
    if (text) {
      page = img.grayscale(page);
      page = img.adjustColor(page, contrast: 1.25);
    }

    Uint8List bytes = Uint8List(0);
    for (var q = text ? 70 : 80; q >= 30; q -= 8) {
      bytes = img.encodeJpg(page, quality: q);
      if (bytes.length <= budget) break;
    }
    // Still over budget at q30 (very busy page): step the size down until it
    // fits, so the AC-DOC-05 budget always holds.
    while (bytes.length > budget && page.width > 320) {
      page = img.copyResize(page, width: (page.width * 0.85).round(), interpolation: img.Interpolation.average);
      bytes = img.encodeJpg(page, quality: 35);
    }
    File(dst).writeAsBytesSync(bytes, flush: true);
    return CompressedPage(dst, page.width, page.height, bytes.length);
  }

  /// A small JPEG of a rendered PDF page (BGRA pixels from pdfrx), ≤ [maxBytes].
  /// Used for the publish thumbnail (PRD §6 Data: thumbnails ≤ 50 KB).
  static Future<Uint8List> thumbnailFromBgra(Uint8List bgra, int width, int height, {int maxBytes = 50 * 1024}) {
    return Isolate.run(() {
      final image = img.Image.fromBytes(
        width: width,
        height: height,
        bytes: bgra.buffer,
        numChannels: 4,
        order: img.ChannelOrder.bgra,
      );
      Uint8List out = img.encodeJpg(image, quality: 70);
      for (var q = 60; out.length > maxBytes && q >= 25; q -= 10) {
        out = img.encodeJpg(image, quality: q);
      }
      return out;
    });
  }
}

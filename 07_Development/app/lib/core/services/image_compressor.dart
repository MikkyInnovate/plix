import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart' as img;

/// FR-DOC-05 / AC-DOC-05, revised by Mikky 2026-12-01 ("after snapping the image quality reduces"):
/// Standard pages are 2400 px on the long side and ≤ 600 KB (was 1600 px / 250 KB, which softened handwriting).
/// Text mode (greyscale, extra contrast) keeps 1600 px and ≤ 120 KB for data-savers.
enum PageQuality { standard, textMode }

class CompressedPage {
  const CompressedPage(this.path, this.width, this.height, this.bytes);
  final String path;
  final int width;
  final int height;
  final int bytes;
}

/// Speed (Mikky, 2026-12-01: "the time it takes to snap and to save is slow"): pages are scaled and encoded by the
/// OS (iOS ImageIO / Android Bitmap, via flutter_image_compress), three at a time. The pure-Dart path below is the
/// fallback when the native call fails, and what runs in the test host (no plugin there).
abstract final class ImageCompressor {
  static const longSide = 2400;
  static const textLongSide = 1600;
  static int budgetBytes(PageQuality q) => q == PageQuality.textMode ? 120 * 1024 : 600 * 1024;

  /// Pages compressed at once. Each native call holds one full-size photo in memory (~48 MB for 12 MP), so budget
  /// Android phones (Bitmap memory comes out of a small Java heap) get two at a time.
  static int get concurrency => !kIsWeb && Platform.isAndroid ? 2 : 3;

  /// Standard pages: first try, then the retries if a busy page is still over budget.
  static const _nativeQualities = [85, 78, 70];

  /// Off once the plugin turns out to be missing (the test host), so each page doesn't ask again.
  @visibleForTesting
  static bool nativeEnabled = true;

  /// Compresses each page into [outDir] as 001.jpg, 002.jpg… (numbered from [startIndex]).
  /// The heavy work is native (or a background isolate on the fallback), so the save sheet keeps animating.
  static Future<List<CompressedPage>> compressAll({
    required List<String> sources,
    required String outDir,
    required PageQuality quality,
    int startIndex = 1,
  }) async {
    final out = List<CompressedPage?>.filled(sources.length, null);
    var next = 0;
    Future<void> worker() async {
      while (next < sources.length) {
        final i = next++;
        final name = (startIndex + i).toString().padLeft(3, '0');
        out[i] = await _compressPage(sources[i], '$outDir/$name.jpg', quality);
      }
    }

    final clock = Stopwatch()..start();
    await Future.wait([for (var k = 0; k < math.min(concurrency, sources.length); k++) worker()]);
    debugPrint('perf compress ${sources.length} pages (${quality.name}, ${nativeEnabled ? 'native' : 'Dart'}): '
        '${clock.elapsedMilliseconds} ms');
    return out.cast<CompressedPage>();
  }

  static Future<CompressedPage> _compressPage(String src, String dst, PageQuality quality) async {
    final budget = budgetBytes(quality);
    final text = quality == PageQuality.textMode;
    if (nativeEnabled) {
      try {
        return await _native(src, dst, budget, text);
      } on MissingPluginException {
        nativeEnabled = false;
      } on UnimplementedError {
        nativeEnabled = false;
      } on UnsupportedError {
        nativeEnabled = false;
      } catch (e) {
        debugPrint('ImageCompressor native failed, using the Dart path: $e');
      }
    }
    return Isolate.run(() => _compressOne(src, dst, budget, text));
  }

  /// The side length to hand flutter_image_compress as minWidth = minHeight. It scales so the *short* side reaches
  /// that (never up), so the long side lands on [cap]; the floor keeps it at or under.
  static int _nativeMin(int w, int h, int cap) {
    final long = math.max(w, h), short = math.min(w, h);
    if (long <= cap) return 1 << 20; // already small enough: no scaling
    return math.max(1, (cap * short / long).floor());
  }

  static Future<CompressedPage> _native(String src, String dst, int budget, bool text) async {
    final head = await JpegHeader.readFile(src);
    // Non-JPEG imports (PNG, WebP): no SOF to read; the OS still scales them, from their decoded size.
    final size = head ?? await _decodedSize(src);
    final min = _nativeMin(size.$1, size.$2, text ? textLongSide : longSide);

    Future<Uint8List> encode(int q) async {
      final b = await FlutterImageCompress.compressWithFile(
        src,
        minWidth: min,
        minHeight: min,
        quality: q,
        // Android's Bitmap ignores EXIF, so the plugin bakes the camera's rotation into the pixels; iOS's UIImage
        // always draws upright. EXIF is dropped either way (keepExif false), so the page can't turn twice.
        autoCorrectionAngle: true,
        keepExif: false,
        format: CompressFormat.jpeg,
      );
      if (b == null || b.isEmpty) throw StateError('native compress returned nothing');
      return b;
    }

    if (text) {
      // Native resize to 1600, then the cheap greyscale + contrast in Dart on the small image.
      final small = await encode(92);
      return Isolate.run(() => _finishText(small, dst, budget));
    }

    Uint8List? bytes;
    for (final q in _nativeQualities) {
      bytes = await encode(q);
      if (bytes.length <= budget) break;
    }
    if (bytes!.length > budget) {
      // A very busy page: squeeze the already-small native output in Dart (rare, and ~5 MP at most).
      final last = bytes;
      return Isolate.run(() => _squeeze(img.decodeJpg(last)!, dst, budget, 64));
    }
    final dims = JpegHeader.parse(bytes);
    if (dims == null) throw const FormatException('native output has no JPEG header');
    await _write(dst, bytes);
    return CompressedPage(dst, dims.$1, dims.$2, bytes.length);
  }

  static Future<(int, int)> _decodedSize(String src) async {
    final r = await Isolate.run(() {
      final bytes = File(src).readAsBytesSync();
      final info = img.findDecoderForData(bytes)?.startDecode(bytes);
      return info == null ? null : (info.width, info.height);
    });
    if (r == null) throw const FormatException('unreadable image');
    return r;
  }

  static Future<void> _write(String dst, Uint8List bytes) => File(dst).writeAsBytes(bytes, flush: true);

  static CompressedPage _finishText(Uint8List small, String dst, int budget) {
    final decoded = img.decodeJpg(small);
    if (decoded == null) throw const FormatException('unreadable image');
    var page = img.grayscale(decoded);
    page = img.adjustColor(page, contrast: 1.25);
    return _squeeze(page, dst, budget, 70);
  }

  /// Encodes [page] at falling quality until it fits [budget], then steps the size down if it still doesn't, so the
  /// AC-DOC-05 budget always holds.
  static CompressedPage _squeeze(img.Image page, String dst, int budget, int startQuality) {
    Uint8List bytes = Uint8List(0);
    for (var q = startQuality; q >= 30; q -= 6) {
      bytes = img.encodeJpg(page, quality: q);
      if (bytes.length <= budget) break;
    }
    while (bytes.length > budget && page.width > 320) {
      page = img.copyResize(page, width: (page.width * 0.85).round(), interpolation: img.Interpolation.average);
      bytes = img.encodeJpg(page, quality: 35);
    }
    File(dst).writeAsBytesSync(bytes, flush: true);
    return CompressedPage(dst, page.width, page.height, bytes.length);
  }

  /// The pure-Dart path (the fallback, and the test host's path).
  static CompressedPage _compressOne(String src, String dst, int budget, bool text) {
    final decoded = img.decodeImage(File(src).readAsBytesSync());
    if (decoded == null) throw const FormatException('unreadable image');
    var page = img.bakeOrientation(decoded); // camera EXIF rotation → pixels

    final long = page.width > page.height ? page.width : page.height;
    final cap = text ? textLongSide : longSide;
    if (long > cap) {
      page = page.width >= page.height
          ? img.copyResize(page, width: cap, interpolation: img.Interpolation.average)
          : img.copyResize(page, height: cap, interpolation: img.Interpolation.average);
    }
    if (text) {
      page = img.grayscale(page);
      page = img.adjustColor(page, contrast: 1.25);
    }
    return _squeeze(page, dst, budget, text ? 70 : 88);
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

/// A JPEG's stored size and EXIF orientation, read from its header segments only (the image data is never touched),
/// so it costs microseconds where a decode costs seconds.
abstract final class JpegHeader {
  /// Stored (not upright) width and height, or null when [bytes] isn't a JPEG with a frame header.
  static (int, int)? parse(Uint8List bytes) {
    final h = read(bytes);
    return h == null ? null : (h.$1, h.$2);
  }

  /// Stored width, height and EXIF orientation (1 when there's none).
  static (int, int, int)? read(Uint8List b) {
    if (b.length < 4 || b[0] != 0xFF || b[1] != 0xD8) return null;
    var orientation = 1;
    var i = 2;
    while (i + 4 <= b.length) {
      if (b[i] != 0xFF) return null;
      final marker = b[i + 1];
      if (marker == 0xFF) {
        i++; // fill byte
        continue;
      }
      if (marker == 0xD8 || (marker >= 0xD0 && marker <= 0xD7)) {
        i += 2;
        continue;
      }
      if (marker == 0xD9 || marker == 0xDA) return null; // end of image / start of scan before a frame header
      final len = (b[i + 2] << 8) | b[i + 3];
      final seg = i + 4;
      if (len < 2 || seg + len - 2 > b.length) return null;
      if (marker == 0xE1) orientation = _exifOrientation(b, seg, len - 2) ?? orientation;
      // SOF0..SOF15, except DHT (C4), JPG (C8) and DAC (CC)
      if (marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC) {
        if (len < 7) return null;
        final height = (b[seg + 1] << 8) | b[seg + 2];
        final width = (b[seg + 3] << 8) | b[seg + 4];
        return width == 0 || height == 0 ? null : (width, height, orientation);
      }
      i = seg + len - 2;
    }
    return null;
  }

  /// Reads just the head of the file (the frame header is near the start; EXIF can carry a thumbnail, so allow
  /// generous room), falling back to the whole file.
  static Future<(int, int)?> readFile(String path) async {
    final h = await readFileWithOrientation(path);
    return h == null ? null : (h.$1, h.$2);
  }

  static Future<(int, int, int)?> readFileWithOrientation(String path) async {
    final raf = await File(path).open();
    try {
      final head = await raf.read(256 * 1024);
      return read(head) ?? read(await File(path).readAsBytes());
    } finally {
      await raf.close();
    }
  }

  /// Upright size: orientations 5–8 turn the picture a quarter.
  static (int, int) upright((int, int, int) h) => const {5, 6, 7, 8}.contains(h.$3) ? (h.$2, h.$1) : (h.$1, h.$2);

  static int? _exifOrientation(Uint8List b, int start, int length) {
    // "Exif\0\0" then a TIFF header.
    if (length < 14 || b[start] != 0x45 || b[start + 1] != 0x78 || b[start + 2] != 0x69 || b[start + 3] != 0x66) {
      return null;
    }
    final t = start + 6;
    final end = start + length;
    final little = b[t] == 0x49; // "II"
    int u16(int o) => little ? b[o] | (b[o + 1] << 8) : (b[o] << 8) | b[o + 1];
    int u32(int o) => little
        ? b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24)
        : (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];
    if (t + 8 > end) return null;
    final ifd = t + u32(t + 4);
    if (ifd + 2 > end) return null;
    final n = u16(ifd);
    for (var k = 0; k < n; k++) {
      final e = ifd + 2 + k * 12;
      if (e + 12 > end) return null;
      if (u16(e) == 0x0112) {
        final v = u16(e + 8);
        return v >= 1 && v <= 8 ? v : null;
      }
    }
    return null;
  }
}

// The fast capture path (2026-12-01): header reads without decoding, the camera's framing trim, and the BMP hand-off
// to the OS encoder. The native calls themselves only run on a phone; here they fall back to Dart.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:plix/core/services/image_compressor.dart';
import 'package:plix/core/services/scanner_service.dart';

void main() {
  group('JpegHeader', () {
    test('reads size and EXIF orientation without decoding', () {
      final im = img.Image(width: 40, height: 30);
      im.exif.imageIfd.orientation = 6;
      final bytes = img.encodeJpg(im);
      final h = JpegHeader.read(bytes)!;
      expect((h.$1, h.$2, h.$3), (40, 30, 6));
      expect(JpegHeader.upright(h), (30, 40));
      expect(JpegHeader.parse(img.encodeJpg(img.Image(width: 7, height: 9))), (7, 9));
    });

    test('not a JPEG is null', () {
      expect(JpegHeader.read(Uint8List.fromList([1, 2, 3, 4, 5])), isNull);
      expect(JpegHeader.read(img.encodePng(img.Image(width: 4, height: 4))), isNull);
    });
  });

  group('CameraFraming', () {
    test('a still that matches the screen is left alone', () {
      expect(CameraFraming.rectFor(3024, 4032, 3 / 4, 3 / 4), isNull);
      expect(CameraFraming.rectFor(3024, 4032, 0, 0), isNull);
    });

    test('preview then view, both centred (same as the old two-pass trim)', () {
      // 4:3 still, 3:4 preview: nothing; a narrower view trims the sides.
      expect(CameraFraming.rectFor(3024, 4032, 3 / 4, 0.65), (x: (3024 - 2621) ~/ 2, y: 0, w: 2621, h: 4032));
      // A 9:16 still under a 3:4 preview trims top and bottom first, then the view trims the sides of that.
      final r = CameraFraming.rectFor(2160, 3840, 3 / 4, 0.7)!;
      expect((r.y, r.h), ((3840 - 2880) ~/ 2, 2880));
      expect((r.x, r.w), ((2160 - 2016) ~/ 2, 2016));
    });

    test('BMP crop decodes back to the same pixels', () {
      const w = 5, h = 4;
      final rgba = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final o = (y * w + x) * 4;
          rgba
            ..[o] = x * 40
            ..[o + 1] = y * 60
            ..[o + 2] = 200
            ..[o + 3] = 255;
        }
      }
      final bmp = CameraFraming.bmpCrop(rgba, w, (x: 1, y: 1, w: 3, h: 2));
      final back = img.decodeBmp(bmp)!;
      expect((back.width, back.height), (3, 2));
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 3; x++) {
          final p = back.getPixel(x, y);
          expect([p.r, p.g, p.b], [(x + 1) * 40, (y + 1) * 60, 200], reason: 'pixel $x,$y');
        }
      }
    });

    test('frame(): untouched when it matches, trimmed upright when not (Dart fallback here)', () async {
      final tmp = await Directory.systemTemp.createTemp('plix_framing');
      addTearDown(() => tmp.delete(recursive: true));
      final im = img.Image(width: 400, height: 300); // stored landscape, EXIF says turn a quarter
      im.exif.imageIfd.orientation = 6;
      final raw = '${tmp.path}/raw_001.jpg';
      File(raw).writeAsBytesSync(img.encodeJpg(im, quality: 90));
      expect(await CameraFraming.frame(raw, '${tmp.path}/page_001.jpg', previewAspect: 3 / 4, viewAspect: 0), raw);
      final out = await CameraFraming.frame(raw, '${tmp.path}/page_001.jpg', previewAspect: 3 / 4, viewAspect: 0.6);
      expect(out, '${tmp.path}/page_001.jpg');
      final page = img.decodeJpg(File(out).readAsBytesSync())!;
      expect((page.width, page.height), (240, 400));
    });
  });
}

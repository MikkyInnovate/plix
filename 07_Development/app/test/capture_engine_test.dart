// Runs the real PDFium engine and page compressor on the host (no device).
// pdfrxInitialize() fetches the PDFium binary for this OS on first run (cached in ~/.pdfrx).
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';
import 'package:plix/core/services/image_compressor.dart';
import 'package:plix/core/services/pdf_engine.dart';
import 'package:plix/core/services/pdf_engine_impl.dart';

class _RealHttp extends HttpOverrides {}

void main() {
  late Directory tmp;
  var pdfiumReady = false;
  const engine = PdfiumEngine();
  bool skipNoPdfium() {
    if (!pdfiumReady) markTestSkipped('PDFium did not start in this test host (see setUpAll)');
    return !pdfiumReady;
  }

  setUpAll(() async {
    tmp = await Directory.systemTemp.createTemp('plix_capture_test');
    // flutter_test replaces HttpClient with a mock that never answers; the
    // one-time PDFium download needs the real one. Cached in ~/.pdfrx.
    try {
      await HttpOverrides.runWithHttpOverrides(() => pdfrxInitialize(), _RealHttp())
          .timeout(const Duration(seconds: 45));
      pdfiumReady = true;
    } on TimeoutException {
      // pdfrx 2.2.x (pdfrx_engine 0.3.x, the line Flutter 3.38 allows) deadlocks
      // starting its PDFium worker isolate inside flutter_tester. These tests pass
      // on pdfrx 2.13 / Flutter 3.50 (2026-11-23); on device pdfrx uses its plugin.
      pdfiumReady = false;
    }
  });

  tearDownAll(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  /// A "phone photo" of a handwritten page: 3000×4000, paper grain plus
  /// text-like strokes. [noise] raises the grain for the worst case.
  String photo(String name, {int seed = 1, int noise = 24, int width = 3000, int height = 4000}) {
    final rnd = Random(seed);
    final im = img.Image(width: width, height: height);
    for (var y = 0; y < im.height; y++) {
      final stripe = (y ~/ 40) % 2 == 0;
      for (var x = 0; x < im.width; x++) {
        final n = rnd.nextInt(noise);
        final base = stripe && (x ~/ 12) % 3 == 0 ? 30 : 235;
        im.setPixelRgb(x, y, (base + n).clamp(0, 255), (base + n ~/ 2).clamp(0, 255), (base - n ~/ 2).clamp(0, 255));
      }
    }
    final path = '${tmp.path}/$name.jpg';
    File(path).writeAsBytesSync(img.encodeJpg(im, quality: 95));
    return path;
  }

  Future<List<JpegPage>> compressed(List<String> sources, String dir, PageQuality q) async {
    await Directory(dir).create(recursive: true);
    final pages = await ImageCompressor.compressAll(sources: sources, outDir: dir, quality: q);
    return [for (final p in pages) JpegPage(p.path, p.width, p.height)];
  }

  group('AC-DOC-05 compression', () {
    test('standard page ≤ 600 KB, long side ≤ 2400 px (revised 2026-12-01)', () async {
      final out = await ImageCompressor.compressAll(
        sources: [photo('std')],
        outDir: (await Directory('${tmp.path}/std').create()).path,
        quality: PageQuality.standard,
      );
      expect(out.single.bytes, lessThanOrEqualTo(600 * 1024));
      expect(max(out.single.width, out.single.height), lessThanOrEqualTo(2400));
    });

    test('pure-noise page still fits the standard budget (worst case)', () async {
      final out = await ImageCompressor.compressAll(
        sources: [photo('noise', seed: 3, noise: 120)],
        outDir: (await Directory('${tmp.path}/noise').create()).path,
        quality: PageQuality.standard,
      );
      expect(out.single.bytes, lessThanOrEqualTo(600 * 1024));
    });

    test('text mode page ≤ 120 KB', () async {
      final out = await ImageCompressor.compressAll(
        sources: [photo('txt', seed: 2)],
        outDir: (await Directory('${tmp.path}/txt').create()).path,
        quality: PageQuality.textMode,
      );
      expect(out.single.bytes, lessThanOrEqualTo(120 * 1024));
    });
  });

  group('FR-DOC-02/03 build and append', () {
    test('new document from 3 scanned pages, then add 2 more at the end', () async {
      if (skipNoPdfium()) return;
      final scans = [for (var i = 0; i < 3; i++) photo('a$i', seed: 10 + i)];
      final doc = '${tmp.path}/doc/doc.pdf';
      final n = await engine.createFromJpegs(
        outPath: doc,
        pages: await compressed(scans, '${tmp.path}/doc/pages', PageQuality.standard),
      );
      expect(n, 3);
      expect((await engine.inspect(doc)).pageCount, 3);

      final more = '${tmp.path}/more.pdf';
      await engine.createFromJpegs(
        outPath: more,
        pages: await compressed([photo('b0', seed: 20), photo('b1', seed: 21)], '${tmp.path}/more', PageQuality.textMode),
      );
      final total = await engine.appendPdf(targetPdfPath: doc, sourcePdfPath: more);
      expect(total, 5);
      final check = await engine.inspect(doc);
      expect(check.problem, PdfProblem.none);
      expect(check.pageCount, 5);
      expect(File('$doc.tmp').existsSync(), isFalse, reason: 'atomic write leaves no temp file');
    });

    test('thumbnail of page 1 is a JPEG ≤ 50 KB', () async {
      if (skipNoPdfium()) return;
      final doc = '${tmp.path}/thumb.pdf';
      await engine.createFromJpegs(
        outPath: doc,
        pages: await compressed([photo('t', seed: 30)], '${tmp.path}/thumbpages', PageQuality.standard),
      );
      final jpg = await engine.thumbnailJpeg(doc);
      expect(jpg, isNotNull);
      expect(jpg!.length, lessThanOrEqualTo(50 * 1024));
      expect(jpg.sublist(0, 2), [0xFF, 0xD8]); // JPEG SOI
    });
  });

  group('FR-DOC-04 import refusals', () {
    test('a file that is not a PDF is damaged', () async {
      if (skipNoPdfium()) return;
      final f = File('${tmp.path}/fake.pdf')..writeAsStringSync('hello, this is not a pdf at all');
      expect((await engine.inspect(f.path)).problem, PdfProblem.damaged);
    });

    test('a truncated PDF is damaged', () async {
      if (skipNoPdfium()) return;
      final doc = '${tmp.path}/whole.pdf';
      await engine.createFromJpegs(
        outPath: doc,
        pages: await compressed([photo('w', seed: 40)], '${tmp.path}/whole', PageQuality.standard),
      );
      final bytes = File(doc).readAsBytesSync();
      final cut = File('${tmp.path}/cut.pdf')..writeAsBytesSync(bytes.sublist(0, 400));
      expect((await engine.inspect(cut.path)).problem, PdfProblem.damaged);
    });

    test('over 50 MB is refused before opening', () async {
      if (skipNoPdfium()) return;
      final big = File('${tmp.path}/big.pdf');
      final raf = big.openSync(mode: FileMode.write);
      raf.writeStringSync('%PDF-1.7\n');
      raf.setPositionSync(DocLimits.maxFileBytes + 1024);
      raf.writeByteSync(0);
      raf.closeSync();
      expect((await engine.inspect(big.path)).problem, PdfProblem.tooLarge);
    });

    test('appending past 300 pages throws and leaves the target untouched', () async {
      if (skipNoPdfium()) return;
      // Small pages so 300 of them stay well under the 50 MB file cap.
      final one = await compressed([photo('p', seed: 50, width: 300, height: 420)], '${tmp.path}/cap', PageQuality.textMode);
      final src = '${tmp.path}/cap_src.pdf';
      await engine.createFromJpegs(outPath: src, pages: List.filled(150, one.single));
      final target = '${tmp.path}/cap_target.pdf';
      await File(src).copy(target);
      await engine.appendPdf(targetPdfPath: target, sourcePdfPath: src); // 300: allowed
      final before = File(target).readAsBytesSync();
      expect(
        () => engine.appendPdf(targetPdfPath: target, sourcePdfPath: src),
        throwsA(isA<TooManyPagesException>()),
      );
      expect(File(target).readAsBytesSync(), before);
      expect((await engine.inspect(target)).pageCount, 300);
    });
  });
}

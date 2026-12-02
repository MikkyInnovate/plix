// The "Shared on Plix" footer stamp (FR-PUB-23). The PDFium drawing itself is
// checked by a host Dart script (pdfrx 2.2.x can't start PDFium inside
// flutter_tester, see capture_engine_test.dart); these cover the parts that
// decide what gets printed and that sharing never waits on a failed stamp.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:plix/core/services/share_stamp.dart';
import 'package:plix/core/services/share_stamp_pdfium.dart';

void main() {
  group('copy', () {
    test('matches S40 / AC-PUB-23', () {
      expect(ShareStamp.line(handle: '@ada', link: ShareStamp.link()), 'Shared on Plix by @ada · useplix.app');
      expect(ShareStamp.line(handle: 'ada', link: ShareStamp.link(resourceId: 'r1', live: true)),
          'Shared on Plix by @ada · useplix.app/r/r1');
      expect(ShareStamp.line(handle: ''), 'Shared on Plix · useplix.app');
    });

    test('link waits for SHARE_LINK_LIVE', () {
      expect(ShareStamp.link(resourceId: 'r1'), 'useplix.app');
      expect(ShareStamp.link(resourceId: 'r1', live: true), 'useplix.app/r/r1');
      expect(ShareStamp.link(live: true), 'useplix.app');
    });
  });

  group('symbol', () {
    test('path data is the untouched small symbol asset', () {
      final svg = File('assets/images/logo/symbol/plix-symbol-small.svg').readAsStringSync();
      expect(svg, contains('viewBox="0 0 $symbolViewBoxWidth $symbolViewBoxHeight"'));
      expect(svg, contains('fill="#B04FA8" d="$symbolStickerPath"'));
      expect(svg, contains('fill="#F2A0E9" d="$symbolFlapPath"'));
    });

    test('arcs land on their SVG end points and stay inside the view box', () {
      for (final d in [symbolStickerPath, symbolFlapPath]) {
        final segs = svgPathToCubics(d);
        expect(segs.first, isA<SvgMove>());
        expect(segs.last, isA<SvgClose>());
        for (final c in segs.whereType<SvgCubic>()) {
          expect(c.x, inInclusiveRange(-1, symbolViewBoxWidth + 1));
          expect(c.y, inInclusiveRange(-1, symbolViewBoxHeight + 1));
        }
      }
      // Every arc end point in the source is hit exactly: "A104 104 0 0 1 397.12 89.52", etc.
      final ends = svgPathToCubics(symbolStickerPath).whereType<SvgCubic>().map((c) => (c.x, c.y)).toList();
      for (final (x, y) in [(397.12, 89.52), (275.41, 373.22), (27.73, 335.32), (89.52, 27.73), (135.32, 73.98), (143.01, 162.7)]) {
        expect(ends.any((e) => (e.$1 - x).abs() < 1e-9 && (e.$2 - y).abs() < 1e-9), isTrue, reason: '($x, $y)');
      }
    });

    test('a semicircle arc stays on its circle', () {
      final segs = svgPathToCubics('M0 0A10 10 0 0 1 20 0');
      for (final c in segs.whereType<SvgCubic>()) {
        expect(math.sqrt(math.pow(c.x - 10, 2) + math.pow(c.y, 2)), closeTo(10, 1e-6));
      }
      expect(segs.whereType<SvgCubic>().length, 2);
    });
  });

  test('never blocks sharing: a file that can\'t be stamped comes back as is', () async {
    final tmp = await Directory.systemTemp.createTemp('plix_stamp_test');
    addTearDown(() => tmp.delete(recursive: true));
    final notPdf = File('${tmp.path}/notes.pdf')..writeAsStringSync('not a pdf');
    final path = await ShareStamp.stampedCopy(
      pdfPath: notPdf.path,
      handle: '@ada',
      outDir: Directory('${tmp.path}/out'),
      timeout: const Duration(seconds: 5),
    );
    expect(path, notPdf.path);
    expect(notPdf.readAsStringSync(), 'not a pdf');
  });
}

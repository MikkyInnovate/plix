// Slides PDF orchestration (lib/core/services/slides_pdf.dart) against a fake "plix/slides" channel: the native side
// is played by a mock handler that writes JPEGs into outDir, calls back `progress`, and answers like AppDelegate.swift.
// PDFium doesn't run in the test host, so the PDF engine is a fake that records the pages it was given; the real
// ImageCompressor (Standard) runs on the frames.
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:plix/core/services/capture_service.dart';
import 'package:plix/core/services/pdf_engine.dart';
import 'package:plix/core/services/slides_pdf.dart';
import 'package:plix/data/models/models.dart';

class _FakeEngine implements PdfEngine {
  final made = <List<JpegPage>>[];

  @override
  Future<int> createFromJpegs({required String outPath, required List<JpegPage> pages}) async {
    made.add(pages);
    File(outPath).writeAsBytesSync(Uint8List.fromList(List.filled(4321, 7)));
    return pages.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

const _channel = MethodChannel('plix/slides');
const _video = PlixResource(
  id: '00000000-0000-0000-0000-000000000001',
  title: 'MOB 401: Gene Targeting',
  type: 'Lecture notes',
  university: 'UNILAG',
  mb: 120,
  pages: 0,
  by: PlixProfile(handle: '@plix', emoji: '📚', colorId: 'iris'),
  courseCode: 'mob 401',
  level: '400',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory dir;
  late _FakeEngine engine;
  final calls = <MethodCall>[];

  /// What the fake native side does on `extract`: write [slides] frames, send progress, then answer.
  late Future<Object?> Function(Map<Object?, Object?> args) onExtract;

  void writeFrames(String outDir, int n) {
    for (var i = 1; i <= n; i++) {
      final im = img.Image(width: 320, height: 180);
      img.fill(im, color: img.ColorRgb8(20 * i, 120, 200));
      File('$outDir/slide_${i.toString().padLeft(3, '0')}.jpg').writeAsBytesSync(img.encodeJpg(im));
    }
  }

  Map<String, Object?> answer(String outDir, int n, {double motion = 0.1, Map<String, Object?> extra = const {}}) => {
        'slides': [for (var i = 1; i <= n; i++) {'path': '$outDir/slide_${i.toString().padLeft(3, '0')}.jpg', 'timeSec': i * 10.0}],
        'scanned': 30,
        'durationSec': 60.0,
        'scannedSec': 58.0,
        'cancelled': false,
        'truncatedByLength': false,
        'truncatedByCount': false,
        'motionRatio': motion,
        ...extra,
      };

  Future<void> nativeProgress(Map<String, Object?> p) async {
    final data = const StandardMethodCodec().encodeMethodCall(MethodCall('progress', p));
    await messenger.handlePlatformMessage('plix/slides', data, (_) {});
  }

  SlidesPdf service({Future<String?> Function(PlixResource)? source}) => SlidesPdf(
        capture: CaptureService(engine: engine),
        resolveSource: source ?? (_) async => 'https://r2.example/signed.mp4?sig=abc',
        newInbox: () async => Directory('${dir.path}/plix_inbox/${DateTime.now().microsecondsSinceEpoch}')..createSync(recursive: true),
        now: () => DateTime(2026, 12, 1, 18, 30),
      );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('slides_pdf');
    engine = _FakeEngine();
    calls.clear();
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      if (call.method == 'extract') return onExtract(call.arguments as Map<Object?, Object?>);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_channel, null);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('slides found: a new document titled "<video> · slides", one page a slide, frames cleaned up', () async {
    String? inbox;
    onExtract = (args) async {
      inbox = args['outDir'] as String;
      writeFrames(inbox!, 3);
      await nativeProgress({'scanned': 15, 'total': 30, 'found': 2, 'timeSec': 28.0, 'durationSec': 60.0});
      return answer(inbox!, 3);
    };
    final progress = <SlidesProgress>[];
    final r = await service().make(_video, onProgress: progress.add);

    expect(r.status, SlidesPdfStatus.saved);
    final extract = calls.single;
    expect(extract.method, 'extract');
    expect((extract.arguments as Map)['url'], 'https://r2.example/signed.mp4?sig=abc');
    expect((extract.arguments as Map)['intervalSec'], 2.0);
    expect((extract.arguments as Map)['maxFrames'], 300);
    expect((extract.arguments as Map)['maxDurationSec'], 10800.0);

    expect(progress, hasLength(1));
    expect(progress.single.found, 2);
    expect(progress.single.fraction, 0.5);
    expect('Found ${progress.single.found} slides · ${SlidesPdf.clock(progress.single.positionSec)} of ${SlidesPdf.clock(progress.single.durationSec)}',
        'Found 2 slides · 0:28 of 1:00');

    final doc = r.document!;
    expect(doc.id, 'doc_${DateTime(2026, 12, 1, 18, 30).millisecondsSinceEpoch}');
    expect(doc.id.startsWith('doc_'), isTrue, reason: 'LibraryStore only persists doc_ documents');
    expect(doc.title, 'MOB 401: Gene Targeting · slides');
    expect(doc.pages, 3);
    expect(doc.courseCode, 'MOB 401');
    expect(doc.level, '400');
    expect(doc.pageImages.single, endsWith('plix_docs/${doc.id}/doc.pdf'));
    expect(File(doc.pageImages.single).existsSync(), isTrue);
    expect(doc.sessions.single.pageCount, 3);

    // compressed at Standard into the document's pages folder, in order
    expect(engine.made.single.map((p) => p.path.split('/').last), ['001.jpg', '002.jpg', '003.jpg']);
    expect(engine.made.single.first.width, 320);
    // the raw frames (the inbox) are gone
    expect(Directory(inbox!).existsSync(), isFalse);
  });

  test('one slide only, or mostly motion: "no slides", nothing saved', () async {
    for (final (n, motion) in [(1, 0.0), (0, 0.0), (5, 0.9)]) {
      String? inbox;
      onExtract = (args) async {
        inbox = args['outDir'] as String;
        writeFrames(inbox!, n);
        return answer(inbox!, n, motion: motion);
      };
      final r = await service().make(_video);
      expect(r.status, SlidesPdfStatus.noSlides, reason: '$n slides, motion $motion');
      expect(r.document, isNull);
      expect(Directory(inbox!).existsSync(), isFalse);
    }
    expect(engine.made, isEmpty);
    expect(Directory('${dir.path}/plix_docs').existsSync(), isFalse);
  });

  test('a native error or no signed URL: failed, and no extraction without a source', () async {
    onExtract = (args) async => answer(args['outDir'] as String, 0, extra: {'error': 'unreadable'});
    expect((await service().make(_video)).status, SlidesPdfStatus.failed);

    calls.clear();
    final r = await service(source: (_) async => null).make(_video);
    expect(r.status, SlidesPdfStatus.failed);
    expect(calls, isEmpty);
  });

  test('a PlatformException (busy) is a failure, not a crash', () async {
    onExtract = (_) async => throw PlatformException(code: 'busy');
    expect((await service().make(_video)).status, SlidesPdfStatus.failed);
  });

  test('cancel: tells the native side, answers cancelled, keeps nothing', () async {
    final started = Completer<void>();
    final stop = Completer<void>();
    String? inbox;
    onExtract = (args) async {
      inbox = args['outDir'] as String;
      writeFrames(inbox!, 2);
      started.complete();
      await stop.future;
      return answer(inbox!, 2, extra: {'cancelled': true});
    };
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      if (call.method == 'extract') return onExtract(call.arguments as Map<Object?, Object?>);
      if (call.method == 'cancel' && !stop.isCompleted) stop.complete();
      return null;
    });
    final job = service();
    final pending = job.make(_video);
    await started.future;
    await job.cancel();
    final r = await pending;
    expect(r.status, SlidesPdfStatus.cancelled);
    expect(calls.map((c) => c.method), ['extract', 'cancel']);
    expect(Directory(inbox!).existsSync(), isFalse);
    expect(engine.made, isEmpty);
  });

  test('cut short at 3 hours or 300 slides: still saved, and says so', () async {
    onExtract = (args) async {
      final out = args['outDir'] as String;
      writeFrames(out, 2);
      return answer(out, 2, extra: {'truncatedByLength': true});
    };
    final r = await service().make(_video);
    expect(r.status, SlidesPdfStatus.saved);
    expect(r.truncatedByLength, isTrue);
    expect(r.truncatedByCount, isFalse);
  });

  test('no native side (Android, web): failed', () async {
    messenger.setMockMethodCallHandler(_channel, null);
    expect((await service().make(_video)).status, SlidesPdfStatus.failed);
  });

  test('clock', () {
    expect(SlidesPdf.clock(0), '0:00');
    expect(SlidesPdf.clock(1120), '18:40');
    expect(SlidesPdf.clock(3130), '52:10');
    expect(SlidesPdf.clock(3725.9), '1:02:05');
    expect(SlidesPdf.clock(double.nan), '0:00');
  });
}

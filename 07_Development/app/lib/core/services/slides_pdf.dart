import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/models/models.dart';
import 'capture_draft.dart';
import 'capture_service.dart';
import 'document_files.dart';
import 'image_compressor.dart';
import 'material_download_service.dart';
import 'pdf_engine.dart';
import 'resource_file_type.dart';

/// "Slides PDF" from a library video (Mikky approved, 2026-12-01). No AI, no OCR, no server: the phone samples the
/// video every 2 s, keeps a frame when the picture changed from the last slide and then held still, and the kept frames
/// become a new Library document, one slide a page, through the capture path (ImageCompressor at Standard, then
/// PdfiumEngine.createFromJpegs via [CaptureService.saveAsNew]). It's pictures of the slides, never "notes": no text
/// is read out of them.
///
/// The frame work is native: iPhone only for now (ios/Runner/AppDelegate.swift, "plix/slides"). Android has no
/// extractor yet, so [SlidesPdf.supported] is false there and the action doesn't show.

/// Where the extraction is: [scanned] of [total] samples, [found] slides so far, at [positionSec] of [durationSec].
@immutable
class SlidesProgress {
  const SlidesProgress({required this.scanned, required this.total, required this.found, required this.positionSec, required this.durationSec});

  final int scanned;
  final int total;
  final int found;
  final double positionSec;
  final double durationSec;

  double get fraction => total <= 0 ? 0 : (scanned / total).clamp(0.0, 1.0);

  static SlidesProgress fromMap(Map<Object?, Object?> m) => SlidesProgress(
        scanned: (m['scanned'] as num?)?.toInt() ?? 0,
        total: (m['total'] as num?)?.toInt() ?? 0,
        found: (m['found'] as num?)?.toInt() ?? 0,
        positionSec: (m['timeSec'] as num?)?.toDouble() ?? 0,
        durationSec: (m['durationSec'] as num?)?.toDouble() ?? 0,
      );
}

@immutable
class SlideFrame {
  const SlideFrame(this.path, this.timeSec);
  final String path;

  /// When the slide first showed in the video.
  final double timeSec;
}

/// What the native extractor answered.
@immutable
class SlidesExtraction {
  const SlidesExtraction({
    this.slides = const [],
    this.scanned = 0,
    this.durationSec = 0,
    this.cancelled = false,
    this.truncatedByLength = false,
    this.truncatedByCount = false,
    this.motionRatio = 0,
    this.error,
  });

  final List<SlideFrame> slides;
  final int scanned;
  final double durationSec;
  final bool cancelled;
  final bool truncatedByLength;
  final bool truncatedByCount;

  /// Share of samples that didn't hold still: near 1 for a talking head or a moving camera.
  final double motionRatio;

  /// 'unreadable', 'noVideo', 'stopped' (the stream went away part-way), or null.
  final String? error;

  static SlidesExtraction fromMap(Map<Object?, Object?> m) => SlidesExtraction(
        slides: [
          for (final s in (m['slides'] as List<Object?>? ?? const []))
            if (s is Map && s['path'] is String) SlideFrame(s['path'] as String, (s['timeSec'] as num?)?.toDouble() ?? 0),
        ],
        scanned: (m['scanned'] as num?)?.toInt() ?? 0,
        durationSec: (m['durationSec'] as num?)?.toDouble() ?? 0,
        cancelled: m['cancelled'] == true,
        truncatedByLength: m['truncatedByLength'] == true,
        truncatedByCount: m['truncatedByCount'] == true,
        motionRatio: (m['motionRatio'] as num?)?.toDouble() ?? 0,
        error: m['error'] as String?,
      );
}

/// The native side, behind an interface so the orchestration can be tested with a fake.
abstract interface class SlidesExtractorPort {
  Future<SlidesExtraction> extract({
    required String source,
    required String outDir,
    required double intervalSec,
    required int maxFrames,
    required double maxDurationSec,
    void Function(SlidesProgress progress)? onProgress,
  });

  Future<void> cancel();
}

/// "plix/slides" (AppDelegate.swift `SlidesChannel`): `extract` answers when done; meanwhile native calls `progress`.
class NativeSlidesExtractor implements SlidesExtractorPort {
  NativeSlidesExtractor({MethodChannel channel = const MethodChannel('plix/slides')}) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<SlidesExtraction> extract({
    required String source,
    required String outDir,
    required double intervalSec,
    required int maxFrames,
    required double maxDurationSec,
    void Function(SlidesProgress progress)? onProgress,
  }) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'progress' && call.arguments is Map) onProgress?.call(SlidesProgress.fromMap(call.arguments as Map));
      return null;
    });
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>('extract', {
        'url': source,
        'outDir': outDir,
        'intervalSec': intervalSec,
        'maxFrames': maxFrames,
        'maxDurationSec': maxDurationSec,
      });
      return raw == null ? const SlidesExtraction(error: 'unreadable') : SlidesExtraction.fromMap(raw);
    } on PlatformException catch (e) {
      return SlidesExtraction(error: e.code);
    } on MissingPluginException {
      return const SlidesExtraction(error: 'unsupported');
    } finally {
      _channel.setMethodCallHandler(null);
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } catch (_) {}
  }
}

enum SlidesPdfStatus {
  /// A new Library document: [SlidesPdfResult.document].
  saved,

  /// The picture never changed and held still twice (a talking head, a moving camera, one still image).
  noSlides,
  cancelled,

  /// Offline, the link expired, or the file isn't a video AVFoundation can read.
  failed,

  /// Kept slides but the phone couldn't write the PDF (full, most likely).
  saveFailed,
}

@immutable
class SlidesPdfResult {
  const SlidesPdfResult(this.status, {this.document, this.truncatedByLength = false, this.truncatedByCount = false, this.diskFull = false});

  final SlidesPdfStatus status;
  final PlixDocument? document;

  /// Only the first [SlidesPdf.maxDurationSec] were scanned.
  final bool truncatedByLength;

  /// Stopped at [SlidesPdf.maxSlides].
  final bool truncatedByCount;
  final bool diskFull;
}

/// Makes the slides PDF for one video. One at a time per instance; [cancel] stops it.
class SlidesPdf {
  SlidesPdf({
    SlidesExtractorPort? extractor,
    CaptureService capture = const CaptureService(),
    Future<String?> Function(PlixResource video)? resolveSource,
    Future<Directory> Function()? newInbox,
    DateTime Function()? now,
  })  : _extractor = extractor ?? NativeSlidesExtractor(),
        _capture = capture,
        _resolveSource = resolveSource ?? _defaultSource,
        _newInbox = newInbox ?? DocumentFiles.newInbox,
        _now = now ?? DateTime.now;

  final SlidesExtractorPort _extractor;
  final CaptureService _capture;
  final Future<String?> Function(PlixResource) _resolveSource;
  final Future<Directory> Function() _newInbox;
  final DateTime Function() _now;

  static const double intervalSec = 2;
  static const int maxSlides = DocLimits.maxPages; // 300
  static const double maxDurationSec = 3 * 60 * 60;

  /// Fewer than this many slides isn't a slide deck (a talking head's first frame, one still image).
  static const int minSlides = 2;

  /// Above this share of moving samples the video is mostly motion, whatever few frames held still.
  static const double maxMotionRatio = 0.6;

  /// The native extractor exists on iPhone only.
  static bool get supported => !kIsWeb && Platform.isIOS;

  bool _cancelled = false;

  /// "Gene Targeting · slides".
  static String titleFor(PlixResource video) => '${video.title.trim()} · slides';

  /// The downloaded copy when there is one (renamed to .mp4/.mov: AVFoundation goes by the extension), else the signed
  /// URL from get_resource_url: the read-only signer, so making slides never counts as a download or an open.
  static Future<String?> _defaultSource(PlixResource video) async {
    try {
      final cached = await MaterialDownloadService.getCachedFile(video.id);
      if (cached != null && cached.existsSync()) {
        final typed = await ResourceFileType.typedCopy(cached, ResourceFileKind.video, name: video.title);
        return typed.path;
      }
    } catch (_) {}
    final url = (await MaterialDownloadService.getDownloadInfo(video.id))?['url'];
    return url is String && url.isNotEmpty ? url : null;
  }

  Future<void> cancel() async {
    _cancelled = true;
    await _extractor.cancel();
  }

  Future<SlidesPdfResult> make(PlixResource video, {void Function(SlidesProgress progress)? onProgress}) async {
    final source = await _resolveSource(video);
    if (_cancelled) return const SlidesPdfResult(SlidesPdfStatus.cancelled);
    if (source == null) return const SlidesPdfResult(SlidesPdfStatus.failed);

    final inbox = await _newInbox();
    if (_cancelled) {
      await DocumentFiles.deleteQuietly(inbox.path);
      return const SlidesPdfResult(SlidesPdfStatus.cancelled);
    }
    final x = await _extractor.extract(
      source: source,
      outDir: inbox.path,
      intervalSec: intervalSec,
      maxFrames: maxSlides,
      maxDurationSec: maxDurationSec,
      onProgress: onProgress,
    );

    Future<SlidesPdfResult> drop(SlidesPdfStatus s) async {
      await DocumentFiles.deleteQuietly(inbox.path);
      return SlidesPdfResult(s);
    }

    if (x.cancelled || _cancelled) return drop(SlidesPdfStatus.cancelled);
    if (x.error != null) return drop(SlidesPdfStatus.failed);
    if (x.slides.length < minSlides || x.motionRatio > maxMotionRatio) return drop(SlidesPdfStatus.noSlides);

    final at = _now();
    final docId = 'doc_${at.millisecondsSinceEpoch}';
    final draft = CaptureDraft(
      kind: CaptureKind.images,
      inboxDir: inbox.path,
      pageCount: x.slides.length,
      jpegPaths: [for (final s in x.slides) s.path],
      suggestedTitle: titleFor(video),
    );
    final SavedPages saved;
    try {
      // compresses at Standard, builds the PDF, deletes the inbox (frames) when done; nothing half-saved on a throw
      saved = await _capture.saveAsNew(draft, docId, PageQuality.standard);
    } on FileSystemException catch (e) {
      await DocumentFiles.deleteQuietly(inbox.path);
      return SlidesPdfResult(SlidesPdfStatus.saveFailed, diskFull: e.osError?.errorCode == 28);
    } catch (_) {
      await DocumentFiles.deleteQuietly(inbox.path);
      return const SlidesPdfResult(SlidesPdfStatus.saveFailed);
    }

    final course = video.courseCode.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
    final doc = PlixDocument(
      id: docId,
      title: titleFor(video),
      pages: saved.totalPages,
      mb: double.parse((saved.sizeBytes / 1000000).toStringAsFixed(2)),
      updatedAt: at,
      courseCode: course,
      subject: video.subject,
      level: RegExp(r'^\d00$').hasMatch(video.level) ? video.level : null,
      pageImages: [saved.pdfPath],
      sessions: [ClassSession(date: at, pageCount: saved.addedPages)],
    );
    return SlidesPdfResult(
      SlidesPdfStatus.saved,
      document: doc,
      truncatedByLength: x.truncatedByLength,
      truncatedByCount: x.truncatedByCount,
    );
  }

  /// "18:40", "1:02:05".
  static String clock(double seconds) {
    final s = seconds.isFinite && seconds > 0 ? seconds.floor() : 0;
    final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(sec)}' : '$m:${two(sec)}';
  }
}

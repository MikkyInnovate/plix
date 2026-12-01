import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import 'document_files.dart';
import 'pdf_engine.dart';
import 'pdf_engine_impl.dart';

/// Maps to the S40/S41 states (FS S40, S41) and publish_resource's `outcome`.
enum PublishOutcome {
  live, // "It's live. Share it."
  inReview, // "In review. Usually within 24 h."
  duplicate, // "Someone already shared this. View it."
  nearDuplicate, // warning; publish again with ackNearDuplicate
  alreadyPublished,
  notAllowed, // an update to a resource that was taken down or hidden (svc_publish)
  rateLimited, // 21st in a day (AC-PUB-09)
  suspended,
  signInRequired, // FR-ONB-06
  damaged,
  tooLarge,
  offline, // no connection: "Waiting to publish" (AC-PUB-10, not queued yet)
  failed,
}

class PublishResult {
  const PublishResult(this.outcome, {this.resourceId, this.slug, this.existingResourceId, this.detail});

  /// Why it failed, for a test build's log. Never shown to the person; holds no links or tokens.
  final String? detail;
  final PublishOutcome outcome;
  final String? resourceId;
  final String? slug;
  final String? existingResourceId;

  bool get published => outcome == PublishOutcome.live || outcome == PublishOutcome.inReview;
}

/// The live resource's own S40 answers ([PublishService.publishedAnswers]).
class PublishedAnswers {
  const PublishedAnswers({this.type, this.courseCode, this.level, this.year});

  final String? type;
  final String? courseCode;
  final String? level;
  final String? year;
}

/// S40 → R2 → publish_resource. Two calls:
///   1. `upload_url` signs a PUT to `staging/<uid>/<uuid>.pdf` (and .jpg thumbnail)
///   2. the phone PUTs the snapshot straight to R2
///   3. `publish_resource` checks, hashes, moves it to resources/by-hash/ and runs svc_publish
class PublishService {
  const PublishService({this.engine = const PdfiumEngine()});
  final PdfEngine engine;

  static const resourceTypes = {
    'Past questions': 'past_questions',
    'Lecture notes': 'lecture_notes',
    'Study materials': 'study_materials',
    'Textbook': 'textbook',
    'Other': 'other',
  };

  /// FR-PUB-06: what the published resource itself says (S40 labels: 'Lecture notes', 'MTH 101', '300 level', '2026'),
  /// for Update when this phone's record lacks an answer. A read-only select; null when it can't be read (offline, no
  /// Supabase, not visible to this account).
  Future<PublishedAnswers?> publishedAnswers(String resourceId) async {
    try {
      final rows = await SupabaseConfig.client
          .from('resources')
          .select('type, course_code_display, level, year')
          .eq('id', resourceId)
          .limit(1);
      if (rows.isEmpty) return null;
      final r = rows.first;
      final type = r['type'] as String?;
      final level = RegExp(r'\d00').firstMatch('${r['level'] ?? ''}')?.group(0);
      return PublishedAnswers(
        type: resourceTypes.entries.where((e) => e.value == type).map((e) => e.key).firstOrNull,
        courseCode: (r['course_code_display'] as String?)?.trim(),
        level: level == null ? null : '$level level',
        year: (r['year'] as num?)?.toInt().toString(),
      );
    } catch (e) {
      debugPrint('publishedAnswers: $e');
      return null;
    }
  }

  Future<PublishResult> publish({
    required String pdfPath,
    required String title,
    required String type, // S40 label, e.g. "Lecture notes"
    required int pageCount,
    String? courseCode,
    String? institutionId,
    String? level,
    int? year,
    String? licence, // textbooks: own_work | public_domain | open_licence (FR-PUB-04)
    String? sourceUrl, // open licence only
    bool ackNearDuplicate = false,
    String? resourceId, // FR-PUB-06 "Update published version": same resource, same link, a new version row
    void Function(double progress)? onProgress,
  }) async {
    final client = SupabaseConfig.client;
    if (client.auth.currentUser == null || client.auth.currentUser!.isAnonymous) {
      return const PublishResult(PublishOutcome.signInRequired);
    }

    // FR-PUB-06: the public version is a snapshot, so later edits never leak.
    final tmp = await DocumentFiles.publishTmp();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final snapshot = '${tmp.path}/$stamp.pdf';
    var step = 'snapshot';
    try {
      await engine.snapshot(pdfPath: pdfPath, outPath: snapshot);
      final size = await File(snapshot).length();
      if (size > DocLimits.maxFileBytes) return const PublishResult(PublishOutcome.tooLarge);
      final thumb = await engine.thumbnailJpeg(snapshot);

      // 1. Signed upload URLs.
      step = 'upload_url';
      final urls = await client.functions.invoke('upload_url', body: {
        'size_bytes': size,
        'with_thumb': thumb != null,
      });
      final data = urls.data as Map<String, dynamic>;
      final pdf = data['pdf'] as Map<String, dynamic>;
      final th = data['thumb'] as Map<String, dynamic>?;

      // 2. Straight to R2.
      step = 'upload';
      await _put(pdf['url'] as String, File(snapshot), 'application/pdf', onProgress: onProgress);
      if (th != null && thumb != null) {
        await _putBytes(th['url'] as String, thumb, 'image/jpeg');
      }

      // 3. Publish.
      step = 'publish_resource';
      final res = await client.functions.invoke('publish_resource', body: {
        if (resourceId != null && resourceId.isNotEmpty) 'resource_id': resourceId,
        'type': resourceTypes[type] ?? 'other',
        'title': title,
        if (courseCode != null && courseCode.trim().length >= 2) 'course_code': courseCode.trim(),
        if (institutionId != null && institutionId.isNotEmpty) 'institution_id': institutionId,
        if (level != null && level.isNotEmpty) 'level': level,
        if (year != null) 'year': year,
        if (licence != null) 'licence': licence,
        if (sourceUrl != null && sourceUrl.isNotEmpty) 'source_url': sourceUrl,
        'staged_pdf_path': pdf['path'],
        if (th != null && thumb != null) 'staged_thumb_path': th['path'],
        'page_count': pageCount,
        'confirm_rights': true,
        if (ackNearDuplicate) 'ack_near_duplicate': true,
      });
      return _fromBody(res.data);
    } on FunctionException catch (e) {
      debugPrint('Publish: ${e.status} ${e.details}');
      final detail = '$step ${e.status} ${e.details}';
      if (e.status == 401) return PublishResult(PublishOutcome.signInRequired, detail: detail);
      return _fromBody(e.details, fallback: e.status == 413 ? PublishOutcome.tooLarge : PublishOutcome.failed, detail: detail);
    } on SocketException catch (e) {
      return PublishResult(PublishOutcome.offline, detail: '$step SocketException ${e.osError?.errorCode}');
    } on TimeoutException {
      return PublishResult(PublishOutcome.offline, detail: '$step timeout');
    } catch (e) {
      debugPrint('Publish failed: $e');
      // Types only: an exception's text can carry a signed link.
      return PublishResult(PublishOutcome.failed, detail: '$step ${e is HttpException ? e.message : e.runtimeType}');
    } finally {
      await DocumentFiles.deleteQuietly(snapshot);
    }
  }

  static PublishResult _fromBody(dynamic body, {PublishOutcome fallback = PublishOutcome.failed, String? detail}) {
    if (body is! Map) return PublishResult(fallback, detail: detail);
    final outcome = switch (body['outcome']) {
      'live' => PublishOutcome.live,
      'in_review' => PublishOutcome.inReview,
      'duplicate' => PublishOutcome.duplicate,
      'near_duplicate' => PublishOutcome.nearDuplicate,
      'already_published' => PublishOutcome.alreadyPublished,
      'not_allowed' => PublishOutcome.notAllowed,
      'rate_limited' => PublishOutcome.rateLimited,
      'suspended' => PublishOutcome.suspended,
      'damaged' => PublishOutcome.damaged,
      'too_large' => PublishOutcome.tooLarge,
      _ => body['error'] == 'sign_in_required' ? PublishOutcome.signInRequired : fallback,
    };
    return PublishResult(
      outcome,
      resourceId: body['resource_id'] as String?,
      slug: body['slug'] as String?,
      existingResourceId: body['existing_resource_id'] as String?,
      detail: detail,
    );
  }

  static Future<void> _put(String url, File file, String contentType, {void Function(double)? onProgress}) async {
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final length = await file.length();
      final req = await http.putUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.contentTypeHeader, contentType);
      req.contentLength = length;
      var sent = 0;
      await req.addStream(file.openRead().map((chunk) {
        sent += chunk.length;
        onProgress?.call(sent / length);
        return chunk;
      }));
      final res = await req.close().timeout(const Duration(minutes: 2));
      // keep R2's own reason (an XML <Code>) so a failure says why, not just the status
      final body = await res.transform(const SystemEncoding().decoder).join();
      if (res.statusCode != 200) {
        final code = RegExp(r'<Code>([^<]+)</Code>').firstMatch(body)?.group(1) ?? '';
        final msg = RegExp(r'<Message>([^<]+)</Message>').firstMatch(body)?.group(1) ?? '';
        throw HttpException('R2 upload ${res.statusCode} $code $msg'.trim());
      }
    } finally {
      http.close();
    }
  }

  static Future<void> _putBytes(String url, Uint8List bytes, String contentType) async {
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await http.putUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.contentTypeHeader, contentType);
      req.contentLength = bytes.length;
      req.add(bytes);
      final res = await req.close().timeout(const Duration(seconds: 30));
      // keep R2's own reason (an XML <Code>) so a failure says why, not just the status
      final body = await res.transform(const SystemEncoding().decoder).join();
      if (res.statusCode != 200) {
        final code = RegExp(r'<Code>([^<]+)</Code>').firstMatch(body)?.group(1) ?? '';
        final msg = RegExp(r'<Message>([^<]+)</Message>').firstMatch(body)?.group(1) ?? '';
        throw HttpException('R2 thumb upload ${res.statusCode} $code $msg'.trim());
      }
    } finally {
      http.close();
    }
  }
}

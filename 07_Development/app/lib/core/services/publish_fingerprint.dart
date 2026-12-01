import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

/// FR-PUB-06: the public version is a snapshot. To tell "changed since publishing", the document's PDF is fingerprinted
/// when it is published and compared when S12 shows it again (and whenever its pages change).
///
/// Cheap first: size + modified time. Only when those moved is the file hashed (SHA-256, off the UI isolate), so an
/// edit that was undone (T1 Undo puts the exact old bytes back) doesn't count as a change.
class PdfFingerprint {
  const PdfFingerprint({required this.size, required this.modifiedMs, required this.sha256});

  final int size;
  final int modifiedMs;
  final String sha256;

  bool sameStat(FileStat s) => s.size == size && s.modified.millisecondsSinceEpoch == modifiedMs;

  Map<String, dynamic> toJson() => {'size': size, 'mtime': modifiedMs, 'sha': sha256};

  static PdfFingerprint? fromJson(Object? json) {
    if (json is! Map) return null;
    final sha = json['sha'];
    if (sha is! String || sha.isEmpty) return null;
    return PdfFingerprint(size: (json['size'] as num?)?.toInt() ?? -1, modifiedMs: (json['mtime'] as num?)?.toInt() ?? -1, sha256: sha);
  }
}

/// What was published for one document: the resource it updates, the S40 answers (prefilled on Update), and the
/// fingerprint of the file at that moment.
class PublishRecord {
  const PublishRecord({
    required this.resourceId,
    required this.published,
    this.type,
    this.courseCode,
    this.level,
    this.year,
    this.licence,
    this.sourceUrl,
    this.dismissedSha,
    this.seen,
  });

  final String resourceId;

  /// The file as it was published.
  final PdfFingerprint published;

  /// S40 labels and values, e.g. 'Lecture notes', 'MTH 101', '200 level', '2026', 'open_licence'.
  final String? type;
  final String? courseCode;
  final String? level;
  final String? year;
  final String? licence;
  final String? sourceUrl;

  /// "Not now" on this version of the file: the prompt stays away until the file changes again.
  final String? dismissedSha;

  /// The last stat → hash worked out, so S12 doesn't hash the same changed file every time it opens.
  final PdfFingerprint? seen;

  PublishRecord copyWith({String? dismissedSha, PdfFingerprint? seen}) => PublishRecord(
        resourceId: resourceId,
        published: published,
        type: type,
        courseCode: courseCode,
        level: level,
        year: year,
        licence: licence,
        sourceUrl: sourceUrl,
        dismissedSha: dismissedSha ?? this.dismissedSha,
        seen: seen ?? this.seen,
      );

  Map<String, dynamic> toJson() => {
        'resourceId': resourceId,
        'published': published.toJson(),
        if (type != null) 'type': type,
        if (courseCode != null) 'courseCode': courseCode,
        if (level != null) 'level': level,
        if (year != null) 'year': year,
        if (licence != null) 'licence': licence,
        if (sourceUrl != null) 'sourceUrl': sourceUrl,
        if (dismissedSha != null) 'dismissedSha': dismissedSha,
        if (seen != null) 'seen': seen!.toJson(),
      };

  static PublishRecord? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['resourceId'];
    final published = PdfFingerprint.fromJson(json['published']);
    if (id is! String || id.isEmpty || published == null) return null;
    return PublishRecord(
      resourceId: id,
      published: published,
      type: json['type'] as String?,
      courseCode: json['courseCode'] as String?,
      level: json['level'] as String?,
      year: json['year'] as String?,
      licence: json['licence'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      dismissedSha: json['dismissedSha'] as String?,
      seen: PdfFingerprint.fromJson(json['seen']),
    );
  }

  /// All records, as kept in SharedPreferences under [PublishFingerprint.prefsKey].
  static Map<String, PublishRecord> decodeAll(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return {};
      return {
        for (final e in map.entries)
          if (PublishRecord.fromJson(e.value) case final r?) e.key as String: r,
      };
    } catch (_) {
      return {};
    }
  }

  static String encodeAll(Map<String, PublishRecord> records) =>
      jsonEncode({for (final e in records.entries) e.key: e.value.toJson()});
}

/// Where a published document stands against its public version.
class PublishDrift {
  const PublishDrift({required this.changed, required this.dismissed, this.current});

  static const unchanged = PublishDrift(changed: false, dismissed: false);

  /// The file differs from what was published.
  final bool changed;

  /// …and "Not now" was tapped on exactly this version of it.
  final bool dismissed;

  /// The file as it stands (null when it couldn't be read).
  final PdfFingerprint? current;

  /// The quiet prompt shows; "Changed since publishing" shows whenever [changed].
  bool get prompt => changed && !dismissed;
}

abstract final class PublishFingerprint {
  static const prefsKey = 'publish_records';

  /// SHA-256 of a file, streamed, on a background isolate.
  static Future<String> hashFile(String path) =>
      Isolate.run(() async => (await sha256.bind(File(path).openRead()).first).toString());

  /// The fingerprint of [path] now. [known] is reused when the size and modified time still match it (no hashing).
  static Future<PdfFingerprint?> read(String path, {Iterable<PdfFingerprint?> known = const []}) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final stat = await file.stat();
      for (final k in known) {
        if (k != null && k.sameStat(stat)) return k;
      }
      final sha = await hashFile(path);
      return PdfFingerprint(size: stat.size, modifiedMs: stat.modified.millisecondsSinceEpoch, sha256: sha);
    } catch (_) {
      return null;
    }
  }

  /// Compares the document's file with what was published. A file that can't be read counts as unchanged: the prompt
  /// never shows on a guess.
  static Future<PublishDrift> check(String pdfPath, PublishRecord record) async {
    final now = await read(pdfPath, known: [record.published, record.seen]);
    if (now == null) return PublishDrift.unchanged;
    final changed = now.sha256 != record.published.sha256;
    return PublishDrift(changed: changed, dismissed: changed && now.sha256 == record.dismissedSha, current: now);
  }
}

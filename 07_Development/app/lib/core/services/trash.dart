import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/models/models.dart';
import 'document_files.dart';

/// A document in Recently deleted: everything needed to put it back as it was.
@immutable
class TrashItem {
  const TrashItem({required this.doc, required this.deletedAt, required this.position, this.publishRecord});

  /// The document's own metadata at the moment it was deleted (same id, folder, course, status, classes).
  final PlixDocument doc;
  final DateTime deletedAt;

  /// Its place in the Library's stored order, so Restore puts it back there when it can.
  final int position;

  /// Its FR-PUB-06 publish record (PublishRecord.encodeAll of just this one), so "Changed since publishing" still
  /// works after a restore.
  final String? publishRecord;

  /// Whole days left before it's erased (30 on the day it was deleted, never below 0).
  int daysLeft([DateTime? now]) {
    final left = deletedAt.add(Trash.keep).difference(now ?? DateTime.now());
    return left.isNegative ? 0 : (left.inHours / 24).ceil().clamp(0, Trash.keep.inDays);
  }

  bool expired([DateTime? now]) => !(now ?? DateTime.now()).isBefore(deletedAt.add(Trash.keep));

  Map<String, dynamic> toJson() => {
        'v': 1,
        'doc': doc.toJson(),
        'deletedAt': deletedAt.millisecondsSinceEpoch,
        'position': position,
        if (publishRecord != null) 'publish': publishRecord,
      };

  static TrashItem? fromJson(Map<String, dynamic> j) {
    try {
      return TrashItem(
        doc: PlixDocument.fromJson((j['doc'] as Map).cast<String, dynamic>()),
        deletedAt: DateTime.fromMillisecondsSinceEpoch((j['deletedAt'] as num).toInt()),
        position: (j['position'] as num?)?.toInt() ?? 0,
        publishRecord: j['publish'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Recently deleted (soft delete): deleting a document moves its whole folder (PDF, pictures, history) from
/// `plix_docs/<docId>/` to `plix_trash/<docId>/` with a `trash.json` manifest written first, so the move is a single
/// rename. Restore renames it back. Items older than [keep] are erased at app start ([purge]). All app-private;
/// nothing leaves the phone.
abstract final class Trash {
  static const folder = 'plix_trash';
  static const manifest = 'trash.json';
  static const keep = Duration(days: 30);

  static Future<Directory> _root() async => Directory('${(await getApplicationDocumentsDirectory()).path}/$folder');
  static Future<String> _docPath(String id) async => '${(await getApplicationDocumentsDirectory()).path}/${DocumentFiles.docsFolder}/$id';

  /// One line per document, so a Restore tapped while the delete is still moving files waits for it.
  static final Map<String, Future<void>> _queue = {};

  static Future<T> _run<T>(String id, Future<T> Function() task) {
    final run = (_queue[id] ?? Future<void>.value()).then((_) => task());
    _queue[id] = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  /// Moves [item]'s folder in. The manifest goes inside the document's folder first, then the folder is renamed, so
  /// a crash leaves it either in the Library or in Recently deleted, never half.
  /// Waits for any page write still running on a document (set to PageOrder's queue at start-up), so a delete never
  /// moves the folder from under a reorder or page edit.
  static Future<void> Function(String docId)? waitForWrites;

  static Future<void> moveIn(TrashItem item) => _run(item.doc.id, () async {
        final id = item.doc.id;
        try {
          await waitForWrites?.call(id);
        } catch (_) {/* a failed write doesn't stop the delete */}
        final from = Directory(await _docPath(id));
        final root = await _root();
        await root.create(recursive: true);
        final to = Directory('${root.path}/$id');
        if (await to.exists()) await to.delete(recursive: true); // an older copy with the same id
        await from.create(recursive: true); // a document with no files still gets its manifest
        final tmp = File('${from.path}/$manifest.tmp');
        await tmp.writeAsString(jsonEncode(item.toJson()), flush: true);
        await tmp.rename('${from.path}/$manifest');
        try {
          await from.rename(to.path);
        } on FileSystemException {
          // Not on the same volume (never expected inside the app's own folder): copy, then remove.
          await _copyDir(from, to);
          await from.delete(recursive: true);
        }
      });

  /// Newest first.
  static Future<List<TrashItem>> list() async {
    try {
      final root = await _root();
      if (!await root.exists()) return const [];
      final out = <TrashItem>[];
      for (final d in root.listSync().whereType<Directory>()) {
        try {
          final j = jsonDecode(await File('${d.path}/$manifest').readAsString()) as Map<String, dynamic>;
          final item = TrashItem.fromJson(j);
          if (item != null) out.add(item);
        } catch (_) {}
      }
      out.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
      return out;
    } catch (e) {
      debugPrint('Trash.list: $e');
      return const [];
    }
  }

  /// Puts the folder back under plix_docs/ and drops the manifest. Returns the item, or null when it's gone (erased,
  /// or the id is in the Library again).
  static Future<TrashItem?> restore(String id) => _run(id, () async {
        final root = await _root();
        final from = Directory('${root.path}/$id');
        final file = File('${from.path}/$manifest');
        if (!await file.exists()) return null;
        final item = TrashItem.fromJson(jsonDecode(await file.readAsString()) as Map<String, dynamic>);
        if (item == null) return null;
        final to = Directory(await _docPath(id));
        if (await to.exists()) {
          // Only an empty folder made on the way (DocumentFiles.docDir creates on ask) may be replaced.
          if (to.listSync().isNotEmpty) return null;
          await to.delete();
        }
        await to.parent.create(recursive: true);
        await from.rename(to.path);
        await DocumentFiles.deleteQuietly('${to.path}/$manifest');
        // iOS moves the app container on updates: the saved paths point at today's.
        final images = [for (final p in item.doc.pageImages) await DocumentFiles.rebase(p)];
        return TrashItem(doc: item.doc.copyWith(pageImages: images), deletedAt: item.deletedAt, position: item.position, publishRecord: item.publishRecord);
      });

  /// Delete now: gone for good.
  static Future<void> erase(String id) => _run(id, () async {
        final root = await _root();
        await DocumentFiles.deleteQuietly('${root.path}/$id');
      });

  /// Erases everything deleted more than [keep] ago. Returns the ids erased.
  static Future<List<String>> purge({DateTime? now}) async {
    final gone = <String>[];
    for (final item in await list()) {
      if (item.expired(now)) {
        await erase(item.doc.id);
        gone.add(item.doc.id);
      }
    }
    return gone;
  }

  static Future<void> _copyDir(Directory from, Directory to) async {
    await to.create(recursive: true);
    for (final e in from.listSync()) {
      final name = e.path.substring(e.path.lastIndexOf('/') + 1);
      if (e is Directory) {
        await _copyDir(e, Directory('${to.path}/$name'));
      } else if (e is File) {
        await e.copy('${to.path}/$name');
      }
    }
  }
}

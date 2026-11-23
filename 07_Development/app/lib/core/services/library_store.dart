import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/models/models.dart';
import 'document_files.dart';

/// Local-first Library (FR-DOC-06): the person's own documents and folders,
/// saved as JSON next to the PDFs so they survive a restart offline.
/// Downloads are not stored here (they're re-created from the resource cache).
abstract final class LibraryStore {
  static const _version = 1;

  static Future<File> _file() async =>
      File('${(await getApplicationDocumentsDirectory()).path}/${DocumentFiles.docsFolder}/library.json');

  /// Own documents: made by Scan or Import on this phone.
  static bool isOwn(PlixDocument d) => d.id.startsWith('doc_');

  static Future<(List<PlixDocument>, List<PlixFolder>)> load() async {
    try {
      final f = await _file();
      if (!await f.exists()) return (<PlixDocument>[], <PlixFolder>[]);
      final json = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      final docs = <PlixDocument>[];
      for (final raw in (json['documents'] as List<dynamic>? ?? const [])) {
        final d = PlixDocument.fromJson(raw as Map<String, dynamic>);
        final images = [for (final p in d.pageImages) await DocumentFiles.rebase(p)];
        // A document whose PDF is gone (cleared storage) isn't shown as if it were there.
        if (images.isNotEmpty && !File(images.first).existsSync()) continue;
        docs.add(d.copyWith(pageImages: images));
      }
      final folders = [
        for (final raw in (json['folders'] as List<dynamic>? ?? const []))
          PlixFolder(
            id: (raw as Map<String, dynamic>)['id'] as String,
            name: raw['name'] as String,
            count: (raw['count'] as num?)?.toInt() ?? 0,
          ),
      ];
      return (docs, folders);
    } catch (e) {
      debugPrint('LibraryStore.load: $e');
      return (<PlixDocument>[], <PlixFolder>[]);
    }
  }

  static Future<void>? _pending;
  static (List<PlixDocument>, List<PlixFolder>)? _latest;

  /// Coalesces bursts of changes into one write (always the latest state);
  /// the write itself is atomic.
  static Future<void> save(List<PlixDocument> documents, List<PlixFolder> folders) {
    _latest = (List.of(documents), List.of(folders));
    return _pending ??= Future<void>.delayed(const Duration(milliseconds: 150), () async {
      while (_latest != null) {
        final (docs, dirs) = _latest!;
        _latest = null;
        await _write(docs, dirs);
      }
      _pending = null;
    });
  }

  static Future<void> _write(List<PlixDocument> documents, List<PlixFolder> folders) async {
    try {
      final f = await _file();
      await f.parent.create(recursive: true);
      final body = jsonEncode({
        'v': _version,
        'documents': [for (final d in documents.where(isOwn)) d.toJson()],
        'folders': [for (final x in folders) {'id': x.id, 'name': x.name, 'count': x.count}],
      });
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(body, flush: true);
      await tmp.rename(f.path);
    } catch (e) {
      debugPrint('LibraryStore.save: $e');
    }
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/models/models.dart';
import 'document_files.dart';

/// What a destructive write is about to do, so the state before it can be kept as a version.
@immutable
class HistoryNote {
  const HistoryNote({required this.action, required this.label, required this.before, this.page});

  /// 'deletePage', 'editPage', 'reorder', 'addPages', 'rename' or 'restore'.
  final String action;

  /// What the sheet shows, e.g. "Deleted page 4".
  final String label;

  /// The document as it stands before the write (title, pages, size and classes are kept with the files).
  final PlixDocument before;

  /// From 0, when the action is about one page.
  final int? page;
}

/// One kept version of a document: the state just before [label] happened.
@immutable
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.docId,
    required this.action,
    required this.label,
    required this.at,
    required this.bytes,
    required this.files,
    required this.meta,
    required this.dir,
    this.page,
  });

  final String id;
  final String docId;
  final String action;
  final String label;
  final DateTime at;
  final int? page;

  /// What this version takes on disk.
  final int bytes;

  /// True when the PDF and pictures were kept (every page action). A rename only keeps the name.
  final bool files;

  /// The document's own facts as they were: title, pages, mb, sessions.
  final Map<String, dynamic> meta;
  final String dir;

  String get title => meta['title'] as String? ?? '';
  int get pages => (meta['pages'] as num?)?.toInt() ?? 0;
  double get mb => (meta['mb'] as num?)?.toDouble() ?? 0;
  List<ClassSession> get sessions => [
        for (final s in (meta['sessions'] as List<dynamic>? ?? const [])) ClassSession.fromJson(s as Map<String, dynamic>),
      ];

  /// [doc] as this version had it: a page version brings back the pages, size and classes; a rename the name.
  PlixDocument applyTo(PlixDocument doc) => files
      ? doc.copyWith(pages: pages, mb: mb, sessions: sessions, updatedAt: DateTime.now())
      : doc.copyWith(title: title);

  Map<String, dynamic> toJson() => {
        'v': 1,
        'id': id,
        'docId': docId,
        'action': action,
        'label': label,
        'at': at.millisecondsSinceEpoch,
        if (page != null) 'page': page,
        'bytes': bytes,
        'files': files,
        'meta': meta,
      };

  static HistoryEntry? fromJson(Map<String, dynamic> j, String dir) {
    try {
      return HistoryEntry(
        id: j['id'] as String,
        docId: j['docId'] as String,
        action: j['action'] as String,
        label: j['label'] as String,
        at: DateTime.fromMillisecondsSinceEpoch((j['at'] as num).toInt()),
        page: (j['page'] as num?)?.toInt(),
        bytes: (j['bytes'] as num?)?.toInt() ?? 0,
        files: j['files'] as bool? ?? true,
        meta: (j['meta'] as Map).cast<String, dynamic>(),
        dir: dir,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Undo history per document (replaces the single-slot `delete_undo/` and `edit_undo/` copies). Before every
/// destructive write (delete, edit or move a page, add pages, rename) the document as it stands is copied into
/// `<docDir>/history/<id>/` (doc.pdf, pages/*.jpg and manifest.json). Restoring a version writes it back the same safe
/// way as the page writers (a temporary file renamed over the real one, the pictures swapped as a whole folder), after
/// keeping the current state as a new version, so a restore can be undone too.
///
/// Limits: the newest [maxPerDoc] versions of each document, and [maxBytes] across all documents, oldest first. The
/// newest version of the document being written is always kept, whatever its size. Callers run these inside
/// `PageOrder.enqueue`, so they never race a page write on the same document.
abstract final class DocHistory {
  static const folder = 'history';
  static const maxPerDoc = 10;
  static const maxBytes = 100 * 1024 * 1024;

  /// The real snapshot; tests of screens swap it (dart:io doesn't finish inside a widget test's fake clock). Returns
  /// null when nothing was kept. Throws when the copy failed, so the write it guards doesn't run.
  static Future<HistoryEntry?> Function(String docId, HistoryNote note) taker = (id, note) => snapshot(id, note);

  static Future<Directory> _historyDir(String docId) async => Directory('${(await DocumentFiles.docDir(docId)).path}/$folder');

  static int _seq = 0;

  /// Keeps the document as it stands. [files] false keeps only the facts (a rename).
  static Future<HistoryEntry> snapshot(String docId, HistoryNote note, {bool files = true, String? protect}) async {
    final docDir = await DocumentFiles.docDir(docId);
    await _recover(docDir);
    final now = DateTime.now();
    final id = '${now.microsecondsSinceEpoch}${(_seq++ % 100).toString().padLeft(2, '0')}';
    final root = await _historyDir(docId);
    final work = Directory('${root.path}/.$id');
    final dir = Directory('${root.path}/$id');
    await work.create(recursive: true);
    try {
      var bytes = 0;
      if (files) {
        final pdf = File('${docDir.path}/doc.pdf');
        if (await pdf.exists()) {
          await pdf.copy('${work.path}/doc.pdf');
          bytes += await pdf.length();
        }
        final pages = Directory('${docDir.path}/pages');
        final keep = Directory('${work.path}/pages');
        await keep.create();
        if (await pages.exists()) {
          for (final f in pages.listSync().whereType<File>().where((f) => f.path.toLowerCase().endsWith('.jpg'))) {
            await f.copy('${keep.path}/${_name(f.path)}');
            bytes += await f.length();
          }
        }
      }
      final entry = HistoryEntry(
        id: id,
        docId: docId,
        action: note.action,
        label: note.label,
        at: now,
        page: note.page,
        bytes: bytes,
        files: files,
        meta: {
          'title': note.before.title,
          'pages': note.before.pages,
          'mb': note.before.mb,
          'sessions': [for (final s in note.before.sessions) s.toJson()],
        },
        dir: dir.path,
      );
      await File('${work.path}/manifest.json').writeAsString(jsonEncode(entry.toJson()), flush: true);
      await work.rename(dir.path); // a version is there whole, or not at all
      await prune(keep: {id, if (protect != null) protect});
      return entry;
    } catch (e) {
      await DocumentFiles.deleteQuietly(work.path);
      rethrow;
    }
  }

  /// Newest first.
  static Future<List<HistoryEntry>> list(String docId) async {
    final root = await _historyDir(docId);
    return _read(root);
  }

  static Future<List<HistoryEntry>> _read(Directory root) async {
    if (!await root.exists()) return const [];
    final out = <HistoryEntry>[];
    for (final d in root.listSync().whereType<Directory>()) {
      if (_name(d.path).startsWith('.')) continue; // a snapshot that never finished
      try {
        final j = jsonDecode(await File('${d.path}/manifest.json').readAsString()) as Map<String, dynamic>;
        final e = HistoryEntry.fromJson(j, d.path);
        if (e != null) out.add(e);
      } catch (_) {}
    }
    out.sort((a, b) => b.id.compareTo(a.id));
    return out;
  }

  static Future<HistoryEntry?> find(String docId, String entryId) async {
    for (final e in await list(docId)) {
      if (e.id == entryId) return e;
    }
    return null;
  }

  /// Writes [entryId] back over the document. [current] (the document now) is kept first as a version labelled
  /// "Restored a version", so this can be undone; [consume] drops the restored version afterwards (the snackbar's Undo,
  /// which puts back what it took and leaves no trace). Returns the restored version, the PDF's size in bytes (0 for a
  /// name-only version) and the id of the version kept of [current] (null without one).
  static Future<(HistoryEntry, int, String?)> restore(String docId, String entryId, {PlixDocument? current, bool consume = false}) async {
    final entry = await find(docId, entryId);
    if (entry == null) throw StateError('that version is gone');
    final docDir = await DocumentFiles.docDir(docId);
    await _recover(docDir);
    String? keptId;
    if (current != null) {
      keptId = (await snapshot(docId, HistoryNote(action: 'restore', label: 'Restored a version', before: current), files: entry.files, protect: entry.id)).id;
    }
    var size = 0;
    if (entry.files) {
      final kept = File('${entry.dir}/doc.pdf');
      final path = '${docDir.path}/doc.pdf';
      if (await kept.exists()) {
        final tmp = File('$path.tmp');
        await kept.copy(tmp.path);
        await tmp.rename(path);
        size = await File(path).length();
      }
      // The pictures as one folder: staged next to pages/, then swapped in with two renames.
      final pages = Directory('${docDir.path}/pages');
      final staged = Directory('${docDir.path}/pages.restore');
      final old = Directory('${docDir.path}/pages.old');
      await DocumentFiles.deleteQuietly(staged.path);
      await staged.create(recursive: true);
      final keptPages = Directory('${entry.dir}/pages');
      if (await keptPages.exists()) {
        for (final f in keptPages.listSync().whereType<File>()) {
          await f.copy('${staged.path}/${_name(f.path)}');
        }
      }
      final before = await pages.exists() ? [for (final f in pages.listSync().whereType<File>()) f.path] : const <String>[];
      await DocumentFiles.deleteQuietly(old.path);
      if (await pages.exists()) await pages.rename(old.path);
      await staged.rename(pages.path);
      await DocumentFiles.deleteQuietly(old.path);
      _evict({...before, for (final f in pages.listSync().whereType<File>()) f.path});
    }
    if (consume) await DocumentFiles.deleteQuietly(entry.dir);
    return (entry, size, keptId);
  }

  static Future<void> drop(String docId, String entryId) async {
    final e = await find(docId, entryId);
    if (e != null) await DocumentFiles.deleteQuietly(e.dir);
  }

  /// A crash between the two folder renames of [restore] leaves pages.old without pages/: put it back.
  static Future<void> _recover(Directory docDir) async {
    try {
      final pages = Directory('${docDir.path}/pages');
      final old = Directory('${docDir.path}/pages.old');
      if (!await pages.exists() && await old.exists()) await old.rename(pages.path);
    } catch (_) {}
  }

  /// Holds every document to [maxPerDoc] versions and all of them together to [maxBytes], oldest first. Never removes
  /// the versions in [keep].
  static Future<void> prune({Set<String> keep = const {}}) async {
    try {
      final docs = Directory('${(await getApplicationDocumentsDirectory()).path}/${DocumentFiles.docsFolder}');
      if (!await docs.exists()) return;
      final all = <HistoryEntry>[];
      for (final d in docs.listSync().whereType<Directory>()) {
        // The single-slot Undo copies History replaced (2026-12-01).
        await DocumentFiles.deleteQuietly('${d.path}/delete_undo');
        await DocumentFiles.deleteQuietly('${d.path}/edit_undo');
        final entries = await _read(Directory('${d.path}/$folder'));
        for (final (i, e) in entries.indexed) {
          if (i >= maxPerDoc && !keep.contains(e.id)) {
            await DocumentFiles.deleteQuietly(e.dir);
          } else {
            all.add(e);
          }
        }
      }
      all.sort((a, b) => a.id.compareTo(b.id)); // oldest first
      var total = all.fold<int>(0, (t, e) => t + e.bytes);
      for (final e in all) {
        if (total <= maxBytes) break;
        if (keep.contains(e.id)) continue;
        await DocumentFiles.deleteQuietly(e.dir);
        total -= e.bytes;
      }
    } catch (e) {
      debugPrint('DocHistory.prune: $e');
    }
  }

  static String _name(String path) => path.substring(path.lastIndexOf('/') + 1);

  static void _evict(Iterable<String> paths) {
    for (final n in paths) {
      final f = File(n);
      unawaited(FileImage(f).evict());
      unawaited(ResizeImage(FileImage(f), width: 480).evict());
    }
  }

  /// "2 min ago", "1 h ago", "Yesterday", "3 days ago", then the date: for the History sheet and Activity.
  static String ago(DateTime at, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final gap = n.difference(at);
    if (gap.inMinutes < 1) return 'Just now';
    if (gap.inMinutes < 60) return '${gap.inMinutes} min ago';
    final today = DateTime(n.year, n.month, n.day);
    final day = DateTime(at.year, at.month, at.day);
    final days = today.difference(day).inDays;
    if (days == 0) return '${gap.inHours} h ago';
    if (days == 1) return 'Yesterday';
    if (days < 7) return '$days days ago';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${at.day} ${months[at.month - 1]}';
  }
}

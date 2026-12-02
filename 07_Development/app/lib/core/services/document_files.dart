import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Where Plix keeps its own files, all app-private (PRD §6 Privacy).
///
/// `<appDocs>/plix_docs/<docId>/doc.pdf`     the document (FR-DOC-03)
/// `<appDocs>/plix_docs/<docId>/pages/*.jpg` the scanned source JPEGs, kept until backup (FR-DOC-03 v0.6)
/// `<appDocs>/plix_inbox/<captureId>/…`      a scan or import that hasn't been saved yet
/// `<tmp>/plix_publish/…`                    snapshots on their way to R2 (FR-PUB-06)
abstract final class DocumentFiles {
  static const docsFolder = 'plix_docs';
  static const inboxFolder = 'plix_inbox';

  static Future<Directory> _root() => getApplicationDocumentsDirectory();

  static Future<Directory> docDir(String docId) async {
    final d = Directory('${(await _root()).path}/$docsFolder/$docId');
    await d.create(recursive: true);
    return d;
  }

  static Future<String> docPdfPath(String docId) async => '${(await docDir(docId)).path}/doc.pdf';

  static Future<Directory> docPagesDir(String docId) async {
    final d = Directory('${(await docDir(docId)).path}/pages');
    await d.create(recursive: true);
    return d;
  }

  /// A fresh, empty inbox folder for one capture.
  static Future<Directory> newInbox() async {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final d = Directory('${(await _root()).path}/$inboxFolder/$id');
    await d.create(recursive: true);
    return d;
  }

  static Future<Directory> publishTmp() async {
    final d = Directory('${(await getTemporaryDirectory()).path}/plix_publish');
    await d.create(recursive: true);
    return d;
  }

  /// iOS moves the app container on updates, so absolute paths saved last run
  /// can go stale. Anything inside plix_docs/ is re-pointed at today's root.
  static Future<String> rebase(String path) async {
    final marker = '/$docsFolder/';
    final i = path.indexOf(marker);
    if (i < 0) return path;
    return '${(await _root()).path}$marker${path.substring(i + marker.length)}';
  }

  static Future<void> deleteDoc(String docId) async {
    final d = Directory('${(await _root()).path}/$docsFolder/$docId');
    if (await d.exists()) await d.delete(recursive: true);
  }

  static Future<void> deleteQuietly(String? path) async {
    if (path == null) return;
    try {
      final type = FileSystemEntity.typeSync(path);
      if (type == FileSystemEntityType.directory) {
        await Directory(path).delete(recursive: true);
      } else if (type == FileSystemEntityType.file) {
        await File(path).delete();
      }
    } catch (_) {}
  }

  /// Housekeeping for caches in the temp folder that nothing else prunes: S32's previews (`preview/`, up to 12 MB a
  /// file), stamped share copies (`plix-share/`) and QuickLook's typed copies (`typed/`). Files untouched for 3 days
  /// go, and `preview/` is held to [previewCap], oldest first. Never throws; anything in use right now is left alone.
  static const int previewCap = 300 * 1024 * 1024;

  static Future<void> sweepTemp() async {
    try {
      final tmp = (await getTemporaryDirectory()).path;
      final now = DateTime.now();
      for (final name in const ['preview', 'plix-share', 'typed']) {
        final dir = Directory('$tmp/$name');
        if (!await dir.exists()) continue;
        final files = <(File, DateTime, int)>[];
        await for (final e in dir.list(recursive: true, followLinks: false)) {
          if (e is! File) continue;
          try {
            final st = await e.stat();
            files.add((e, st.modified, st.size));
          } catch (_) {}
        }
        files.sort((a, b) => a.$2.compareTo(b.$2)); // oldest first
        var total = files.fold<int>(0, (t, f) => t + f.$3);
        for (final (file, modified, size) in files) {
          final age = now.difference(modified);
          if (age < const Duration(hours: 1)) break; // in use, or about to be
          final over = name == 'preview' && total > previewCap;
          if (age < const Duration(days: 3) && !over) continue;
          await deleteQuietly(file.path);
          total -= size;
        }
      }
    } catch (_) {}
  }

  /// Rename when possible (same volume), copy + delete otherwise.
  static Future<File> move(String from, String to) async {
    await Directory(File(to).parent.path).create(recursive: true);
    try {
      return await File(from).rename(to);
    } on FileSystemException {
      final copied = await File(from).copy(to);
      await deleteQuietly(from);
      return copied;
    }
  }
}

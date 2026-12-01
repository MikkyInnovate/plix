import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/services/doc_history.dart';
import '../../../core/services/document_files.dart';
import '../../../data/models/models.dart';

/// Deleting the only page left: the document has to go as a whole (S12 offers Delete document).
class LastPageException implements Exception {
  const LastPageException();
  @override
  String toString() => 'LastPageException: a document keeps at least one page';
}

/// What [PageOrder.deletePage] did, so Undo can put the page back exactly where it was.
class DeletedPage {
  const DeletedPage({
    required this.docId,
    required this.page,
    required this.backup,
    required this.picture,
    required this.names,
    required this.bytes,
    this.historyId,
  });
  final String docId;

  /// From 0, as the file stood before the delete.
  final int page;

  /// The whole PDF as it was, kept beside the document (outside pages/) until the next page delete.
  final String backup;

  /// The removed page's scanned picture, kept beside the backup; null for a page that only lived in the PDF.
  final String? picture;

  /// Every picture's path before the delete, in page order (empty when the pictures didn't line up with the PDF).
  final List<String> names;

  /// The PDF's new size.
  final int bytes;

  /// The version History kept just before the delete (the snackbar's Undo restores it); null when none was kept.
  final String? historyId;

  DeletedPage withHistory(String? id) =>
      DeletedPage(docId: docId, page: page, backup: backup, picture: picture, names: names, bytes: bytes, historyId: id);
}

/// Moving pages inside a document. Shared by S12 (hold a page and drag it on the grid) and S13 (Edit pages).
abstract final class PageOrder {
  /// [page] takes [target]'s place; [target] and what follows move along. The lists are changed in place, so a page
  /// can move from one group into another (S13 shows one run of pages; S12 passes a single group).
  static void move<T>(List<List<T>> groups, T page, T target) {
    if (page == target) return;
    final all = [for (final ps in groups) ...ps];
    final forward = all.indexOf(page) < all.indexOf(target);
    for (final ps in groups) {
      ps.remove(page);
    }
    for (final ps in groups) {
      final i = ps.indexOf(target);
      if (i >= 0) ps.insert(forward ? i + 1 : i, page);
    }
  }

  /// Writes a new page order into the document's own files: `order[i]` is the page (from 0, as the file stands now)
  /// that becomes page i + 1. Returns the PDF's new size in bytes. Saves for one document run one after another.
  /// With [note], the document as it stood is kept in History first (an Undo's own write passes none).
  /// [onKept] hears the History version's id (Activity links its Undo to it).
  static Future<int> save(String docId, List<int> order, {HistoryNote? note, void Function(String? historyId)? onKept}) =>
      enqueue(docId, () => kept(docId, note, () => writer(docId, order), onKept: onKept));

  /// Keeps the document as it stands in History, then runs [write]. A failed copy stops the write (nothing changes
  /// without a way back); a failed write drops the copy (nothing changed, so it isn't a step back). Run it on the
  /// document's line ([enqueue]).
  static Future<T> kept<T>(String docId, HistoryNote? note, Future<T> Function() write, {void Function(String? historyId)? onKept}) async {
    final id = note == null ? null : (await DocHistory.taker(docId, note))?.id;
    try {
      final out = await write();
      onKept?.call(id);
      return out;
    } catch (_) {
      if (id != null) await DocHistory.drop(docId, id).catchError((Object _) {});
      rethrow;
    }
  }

  /// Runs [task] after every earlier write to [docId]'s files has finished (reorders and Edit page share the line, so
  /// two writes never open the same PDF at once).
  static Future<T> enqueue<T>(String docId, Future<T> Function() task) {
    final run = (_queue[docId] ?? Future<void>.value()).then((_) => task());
    _queue[docId] = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  static final Map<String, Future<void>> _queue = {};

  /// The real write; tests swap it for one that only records the order.
  @visibleForTesting
  static Future<int> Function(String docId, List<int> order) writer = _write;

  /// The PDF first (PDFium keeps each page as it is, so an imported PDF keeps its text layer), written next to the
  /// document and renamed over it so a crash never leaves half a file (AC-REL-01). Then the scanned pictures kept beside
  /// it, renamed into the same order so S12's pictures and the PDF still line up.
  static Future<int> _write(String docId, List<int> order) async {
    final path = await DocumentFiles.docPdfPath(docId);
    PdfDocument? doc;
    List<int> data;
    try {
      doc = await PdfDocument.openFile(path);
      final pages = doc.pages;
      if (!_isOrder(order, pages.length)) throw StateError('page order doesn’t match the document');
      doc.pages = [for (final i in order) pages[i]];
      data = await doc.encodePdf();
    } finally {
      await doc?.dispose(); // closed before the file it has open is replaced
    }
    final tmp = File('$path.tmp');
    await tmp.writeAsBytes(data, flush: true);
    await tmp.rename(path);

    final dir = await DocumentFiles.docPagesDir(docId);
    final jpgs = dir.listSync().whereType<File>().where((f) => f.path.toLowerCase().endsWith('.jpg')).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    if (jpgs.length == order.length) {
      // Through temporary names, so no picture is renamed over one that hasn't moved yet.
      final names = [for (final f in jpgs) f.path];
      final moving = [for (var i = 0; i < jpgs.length; i++) await jpgs[i].rename('${names[i]}.moving')];
      for (var i = 0; i < order.length; i++) {
        await moving[order[i]].rename(names[i]);
      }
      // The same paths now hold other pages: forget what was drawn from them (DocumentPageImage asks at 480 wide).
      for (final n in names) {
        final f = File(n);
        unawaited(FileImage(f).evict());
        unawaited(ResizeImage(FileImage(f), width: 480).evict());
      }
    }
    return data.length;
  }

  /// Takes page [page] (from 0) out of the document: the PDF without it, its picture gone and the later pictures
  /// renumbered down so S12's grid still lines up. The PDF as it was and the picture are kept for [restorePage] (only
  /// the latest delete can be undone, so older copies go). Throws [LastPageException] for the only page left.
  /// With [note], the whole document is kept in History first, and Undo restores that version.
  static Future<DeletedPage> deletePage(String docId, int page, {HistoryNote? note}) => enqueue(docId, () async {
        String? id;
        final d = await kept(docId, note, () => deleter(docId, page), onKept: (h) => id = h);
        return d.withHistory(id);
      });

  /// Undo for [deletePage]: the PDF and the picture go back exactly as they were. Returns the PDF's size in bytes.
  /// Throws if the document changed since (another write) or the kept copy is gone (pruned).
  static Future<int> restorePage(DeletedPage d) => enqueue(d.docId, () => restorer(d));

  /// The real delete and its Undo; tests swap them (PDFium doesn't run in the test host).
  @visibleForTesting
  static Future<DeletedPage> Function(String docId, int page) deleter = _delete;
  @visibleForTesting
  static Future<int> Function(DeletedPage d) restorer = _restore;

  /// [sessions] with page [page] (from 0, reading order) taken out of the class it sits in; a class left with no
  /// pages goes. Classes are read oldest first, as S12 and S13 lay them out. A page past the last class (the trailing
  /// run S12 dates by the document) leaves the list as it is.
  static List<ClassSession> sessionsWithout(List<ClassSession> sessions, int page, int pages) {
    final sorted = [...sessions]..sort((a, b) => a.date.compareTo(b.date));
    var from = 0;
    ClassSession? hit;
    for (final s in sorted) {
      final to = (from + s.pageCount).clamp(0, pages); // exclusive
      if (page >= from && page < to) {
        hit = s;
        break;
      }
      from = to;
    }
    if (hit == null) return [...sessions];
    final at = sessions.indexOf(hit);
    return [
      for (var i = 0; i < sessions.length; i++)
        if (i != at) sessions[i] else if (hit.pageCount > 1) ClassSession(date: hit.date, pageCount: hit.pageCount - 1),
    ];
  }


  static Future<List<File>> _pictures(String docId) async {
    final dir = await DocumentFiles.docPagesDir(docId);
    return dir.listSync().whereType<File>().where((f) => f.path.toLowerCase().endsWith('.jpg')).toList()..sort((a, b) => a.path.compareTo(b.path));
  }

  static void _evict(Iterable<String> paths) {
    for (final n in paths) {
      final f = File(n);
      unawaited(FileImage(f).evict());
      unawaited(ResizeImage(FileImage(f), width: 480).evict());
    }
  }

  static Future<DeletedPage> _delete(String docId, int page) async {
    final path = await DocumentFiles.docPdfPath(docId);
    PdfDocument? doc;
    List<int> data;
    int total;
    try {
      doc = await PdfDocument.openFile(path);
      final pages = doc.pages;
      total = pages.length;
      if (total <= 1) throw const LastPageException();
      if (page < 0 || page >= total) throw StateError('page doesn’t match the document');
      doc.pages = [for (var i = 0; i < total; i++) if (i != page) pages[i]];
      data = await doc.encodePdf();
    } finally {
      await doc?.dispose(); // closed before the file it has open is replaced
    }

    // What was there is already in History (deletePage keeps it first), so Undo has it before anything changes.
    final tmp = File('$path.tmp');
    await tmp.writeAsBytes(data, flush: true);
    await tmp.rename(path);

    // The pictures, only when they line up with the PDF (a scan). An imported PDF has none: the PDF was all of it.
    final jpgs = await _pictures(docId);
    String? picture;
    var names = const <String>[];
    if (jpgs.length == total) {
      names = [for (final f in jpgs) f.path];
      await jpgs[page].delete();
      // Later pictures one place down, through temporary names, so none lands on one that hasn't moved yet.
      final moving = [for (var i = page + 1; i < names.length; i++) await File(names[i]).rename('${names[i]}.moving')];
      for (var i = 0; i < moving.length; i++) {
        await moving[i].rename(names[page + i]);
      }
      _evict(names.sublist(page));
    }
    return DeletedPage(docId: docId, page: page, backup: '', picture: picture, names: names, bytes: data.length);
  }

  /// The version kept before the delete goes back whole (PDF and pictures) and leaves History, as if the delete never
  /// happened. Refused when the document changed since (another write landed after the delete).
  static Future<int> _restore(DeletedPage d) async {
    final id = d.historyId;
    if (id == null) throw StateError('the kept copy is gone');
    final path = await DocumentFiles.docPdfPath(d.docId);
    if (await File(path).length() != d.bytes) throw StateError('the document changed since the delete');
    final (_, size, _) = await DocHistory.restore(d.docId, id, consume: true);
    return size;
  }

  static bool _isOrder(List<int> order, int n) => order.length == n && {...order}.length == n && order.every((i) => i >= 0 && i < n);
}

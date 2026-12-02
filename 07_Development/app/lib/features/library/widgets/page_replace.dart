import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../core/services/doc_history.dart';
import '../../../core/services/document_files.dart';
import '../../../core/services/pdf_engine_impl.dart';
import 'page_order.dart';

/// What [PageReplace.replace] did, so Undo can put the page back exactly.
class ReplacedPage {
  const ReplacedPage({required this.docId, required this.page, required this.previous, required this.bytes, this.historyId});
  final String docId;

  /// From 0.
  final int page;

  /// A copy of the picture that was there, kept beside the document (outside pages/) until the next edit.
  final String previous;

  /// The PDF's new size.
  final int bytes;

  /// The version History kept just before the edit (Undo restores it); null when none was kept.
  final String? historyId;

  ReplacedPage withHistory(String? id) => ReplacedPage(docId: docId, page: page, previous: previous, bytes: bytes, historyId: id);
}

/// Swapping one page of a document for an edited picture (S12 → Edit page). The same safe write as [PageOrder]: the
/// PDF is rebuilt next to the document and renamed over it, then the kept picture is renamed over its own file, and
/// writes for one document wait their turn on PageOrder's line.
abstract final class PageReplace {
  static const _undoFolder = 'edit_undo';

  /// Page [page]'s kept picture, when the pictures line up with the document (a scan); null for pages that only live
  /// in the PDF (an imported PDF), which Edit page can't open.
  static Future<String?> picture(String docId, int page, int total) async {
    final jpgs = await _pictures(docId);
    if (jpgs.length != total || page < 0 || page >= jpgs.length) return null;
    return jpgs[page].path;
  }

  /// A folder for Edit page's work files, inside the document's own folder (same volume, so renames are cheap).
  static Future<Directory> workDir(String docId) async {
    final d = Directory('${(await DocumentFiles.docDir(docId)).path}/edit_work');
    await d.create(recursive: true);
    return d;
  }

  /// Puts [jpeg] ([width] × [height] px, already compressed) in page [page]'s place, in the PDF and in pages/. With
  /// [note], the document as it stood is kept in History first and Undo restores that version (no single-slot copy).
  static Future<ReplacedPage> replace(String docId, int page, String jpeg, int width, int height, {HistoryNote? note}) =>
      PageOrder.enqueue(docId, () async {
        String? id;
        final r = await PageOrder.kept(docId, note, () => writer(docId, page, jpeg, width, height, note == null), onKept: (h) => id = h);
        return r.withHistory(id);
      });

  /// Undo: the version kept before the edit goes back whole and leaves History; without one, the single kept picture
  /// goes back in.
  static Future<int> undo(ReplacedPage r) => PageOrder.enqueue(r.docId, () async {
        final h = r.historyId;
        if (h != null) return (await DocHistory.restore(r.docId, h, consume: true)).$2;
        final size = await _size(r.previous);
        final back = await writer(r.docId, r.page, r.previous, size.$1, size.$2, false);
        await DocumentFiles.deleteQuietly(r.previous);
        return back.bytes;
      });

  /// The real write; tests swap it.
  @visibleForTesting
  static Future<ReplacedPage> Function(String docId, int page, String jpeg, int width, int height, bool keep) writer = _write;

  static Future<List<File>> _pictures(String docId) async {
    final dir = await DocumentFiles.docPagesDir(docId);
    return dir.listSync().whereType<File>().where((f) => f.path.toLowerCase().endsWith('.jpg')).toList()..sort((a, b) => a.path.compareTo(b.path));
  }

  static Future<(int, int)> _size(String path) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(await File(path).readAsBytes());
    final d = await ui.ImageDescriptor.encoded(buffer);
    try {
      return (d.width, d.height);
    } finally {
      d.dispose();
      buffer.dispose();
    }
  }

  static Future<ReplacedPage> _write(String docId, int page, String jpeg, int width, int height, bool keep) async {
    final jpgs = await _pictures(docId);
    final path = await DocumentFiles.docPdfPath(docId);

    // 1. The PDF: every other page copied as it is, this one made from the new picture.
    PdfDocument? doc;
    PdfDocument? fresh;
    List<int> data;
    try {
      doc = await PdfDocument.openFile(path);
      final pages = doc.pages;
      if (page < 0 || page >= pages.length || jpgs.length != pages.length) throw StateError('page doesn’t match the document');
      fresh = await PdfDocument.createFromJpegData(
        await File(jpeg).readAsBytes(),
        width: PdfiumEngine.a4Width,
        height: PdfiumEngine.a4Width * height / width,
        sourceName: 'edit:$jpeg:${DateTime.now().microsecondsSinceEpoch}',
      );
      doc.pages = [for (var i = 0; i < pages.length; i++) i == page ? fresh.pages.first : pages[i]];
      data = await doc.encodePdf();
    } finally {
      await doc?.dispose(); // closed before the file it has open is replaced
      await fresh?.dispose();
    }

    // 2. Keep what was there (only the latest edit can be undone, so older copies go).
    var previous = '';
    final target = jpgs[page];
    if (keep) {
      final undo = Directory('${(await DocumentFiles.docDir(docId)).path}/$_undoFolder');
      if (await undo.exists()) await undo.delete(recursive: true);
      await undo.create(recursive: true);
      previous = '${undo.path}/page_${page + 1}_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await target.copy(previous);
    }

    final tmp = File('$path.tmp');
    await tmp.writeAsBytes(data, flush: true);
    await tmp.rename(path);

    // 3. The kept picture, renamed over its own file so S12's grid and the PDF still line up.
    final staged = '${target.path}.edit';
    await File(jpeg).copy(staged);
    await File(staged).rename(target.path);
    unawaited(FileImage(target).evict());
    unawaited(ResizeImage(FileImage(target), width: 480).evict());

    return ReplacedPage(docId: docId, page: page, previous: previous, bytes: data.length);
  }
}

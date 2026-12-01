import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import 'share_stamp_pdfium.dart' if (dart.library.js_interop) 'share_stamp_web.dart';

/// The "Shared on Plix" footer stamp (FR-PUB-23, AC-PUB-23, S40 "Each page gets
/// a small line at the bottom: Shared on Plix by your Tag, with a link back").
///
/// [stampedCopy] writes a temp copy of a PDF in which every page is a band
/// taller at the bottom, and the band holds the Plix symbol and
/// "Shared on Plix by @handle · useplix.app/r/(id)" as a tappable link.
/// Page content is never covered or moved, and the original file is never
/// written. If anything goes wrong it returns the original path, so sharing
/// is never blocked.
abstract final class ShareStamp {
  static const host = 'useplix.app';

  /// The link the stamp prints: the resource page once share links are live
  /// (`--dart-define=SHARE_LINK_LIVE=true`), otherwise just the site.
  static String link({String? resourceId, bool live = false}) =>
      live && resourceId != null && resourceId.isNotEmpty ? '$host/r/$resourceId' : host;

  /// The printed line, e.g. "Shared on Plix by @ada · useplix.app".
  static String line({required String handle, String? link}) {
    final h = handle.trim();
    final by = h.isEmpty || h == '@' ? '' : ' by ${h.startsWith('@') ? h : '@$h'}';
    return '${ShareStampSpec.marker}$by · ${link ?? host}';
  }

  /// Returns the path of a stamped temp copy of [pdfPath], or [pdfPath] itself
  /// if stamping fails or isn't possible (locked PDF, not a PDF, timeout).
  /// The copy keeps the original file name so the recipient sees the same name.
  static Future<String> stampedCopy({
    required String pdfPath,
    required String handle,
    String? link,
    Directory? outDir,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    try {
      return await _stamp(pdfPath, handle, link ?? host, outDir).timeout(timeout);
    } catch (e) {
      debugPrint('ShareStamp: sharing the original ($e)');
      return pdfPath;
    }
  }

  static Future<String> _stamp(String pdfPath, String handle, String link, Directory? outDir) async {
    final spec = ShareStampSpec(line: line(handle: handle, link: link), uri: 'https://$link');
    final base = outDir ?? Directory('${(await getTemporaryDirectory()).path}/plix-share');
    await _sweep(base);
    final dir = Directory('${base.path}/${DateTime.now().microsecondsSinceEpoch}');
    await dir.create(recursive: true);
    final out = File('${dir.path}/${pdfPath.split(Platform.pathSeparator).last}');

    final doc = await PdfDocument.openFile(pdfPath, passwordProvider: () => null);
    Uint8List data;
    try {
      // PDFium's font callbacks belong to pdfrx's worker isolate, so the drawing
      // runs there too (useNativeDocumentHandle's own isolate would crash on fonts).
      final address = await doc.useNativeDocumentHandle((h) => h);
      final stamped = await PdfrxEntryFunctions.instance.compute(
        stampDocumentInWorker,
        ShareStampJob(address, spec, Pdfrx.pdfiumModulePath),
      );
      if (stamped == 0) return pdfPath; // already stamped everywhere: share it as it is
      data = await doc.encodePdf();
    } finally {
      await doc.dispose();
    }
    await out.writeAsBytes(data, flush: true);
    return out.path;
  }

  /// Old stamped copies are only needed while the share sheet has them.
  static Future<void> _sweep(Directory base) async {
    try {
      if (!await base.exists()) return;
      final cutoff = DateTime.now().subtract(const Duration(hours: 1));
      await for (final e in base.list()) {
        if (e is Directory && (await e.stat()).modified.isBefore(cutoff)) await e.delete(recursive: true);
      }
    } catch (_) {}
  }
}

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// What a resource's file really is. The live library is mixed (2026-12-01: 7,201 PDF, 3,382 JPG, 857 PPTX, 549 DOCX,
/// 430 MP4, 153 PPT, 85 DOC … of 13,096), and a `pdf_path` ending in ".pdf" doesn't mean the bytes are a PDF, so the
/// type comes from the file's first bytes, never its name. Downloads are saved as `<id>.pdf` whatever they are.
enum ResourceFileKind {
  pdf('PDF', 'pdf'),
  word('Word document', 'docx'),
  slides('Slides', 'pptx'),
  sheet('Spreadsheet', 'xlsx'),
  wordLegacy('Word document', 'doc'),
  slidesLegacy('Slides', 'ppt'),
  sheetLegacy('Spreadsheet', 'xls'),
  jpeg('Image', 'jpg'),
  png('Image', 'png'),
  gif('Image', 'gif'),
  video('Video', 'mp4'),
  audio('Audio', 'mp3'),
  unknown('File', 'bin');

  const ResourceFileKind(this.label, this.ext);

  /// What the UI calls it: "Word document", "Slides", "Image".
  final String label;

  /// The extension QuickLook (and other apps) need to read it.
  final String ext;

  bool get isPdf => this == pdf;
  bool get isImage => this == jpeg || this == png || this == gif;
  bool get isOffice => this == word || this == slides || this == sheet || this == wordLegacy || this == slidesLegacy || this == sheetLegacy;
  bool get isSlides => this == slides || this == slidesLegacy;

  /// Apple's QuickLook can draw and show it (Office files, images, video, audio).
  bool get quickLookable => isOffice || isImage || this == video || this == audio;
}

abstract final class ResourceFileType {
  static final Map<String, Future<ResourceFileKind>> _seen = {};

  /// The kind of [file], by its bytes. Kept per path + size + modified time.
  static Future<ResourceFileKind> of(File file) {
    try {
      final st = file.statSync();
      final key = '${file.path}|${st.size}|${st.modified.microsecondsSinceEpoch}';
      return _seen.putIfAbsent(key, () => _detect(file));
    } catch (_) {
      return Future.value(ResourceFileKind.unknown);
    }
  }

  static Future<ResourceFileKind> _detect(File file) async {
    try {
      final head = await file.openRead(0, 16).fold<List<int>>([], (a, b) => a..addAll(b));
      return await sniff(Uint8List.fromList(head), file);
    } catch (_) {
      return ResourceFileKind.unknown;
    }
  }

  /// Magic bytes first; a zip or an OLE (pre-2007 Office) file is looked inside.
  @visibleForTesting
  static Future<ResourceFileKind> sniff(Uint8List h, File file) async {
    bool at(int i, List<int> sig) {
      if (h.length < i + sig.length) return false;
      for (var k = 0; k < sig.length; k++) {
        if (h[i + k] != sig[k]) return false;
      }
      return true;
    }

    // %PDF may sit after a few junk bytes; PDF readers allow up to 1 KB, the first 16 cover what we've seen.
    for (var i = 0; i + 4 <= h.length; i++) {
      if (at(i, const [0x25, 0x50, 0x44, 0x46])) return ResourceFileKind.pdf;
    }
    if (at(0, const [0xFF, 0xD8, 0xFF])) return ResourceFileKind.jpeg;
    if (at(0, const [0x89, 0x50, 0x4E, 0x47])) return ResourceFileKind.png;
    if (at(0, const [0x47, 0x49, 0x46, 0x38])) return ResourceFileKind.gif;
    if (at(4, const [0x66, 0x74, 0x79, 0x70])) return ResourceFileKind.video; // ....ftyp: mp4 / mov / 3gp / m4a
    if (at(0, const [0x49, 0x44, 0x33])) return ResourceFileKind.audio; // ID3: mp3
    if (at(0, const [0x50, 0x4B, 0x03, 0x04])) return _zip(file);
    if (at(0, const [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1])) return _ole(file);
    return ResourceFileKind.unknown;
  }

  /// The kind of a file seen only in part: its first bytes ([head], 4 KB is plenty) and its last ([tail]), for a file
  /// too big to fetch whole (a preview reads these two pieces with HTTP Range). A zip's central directory sits at its
  /// end, so an Office file's `word/` / `ppt/` / `xl/` entry names are in [tail]; a pre-2007 Office file's stream names
  /// are looked for in both pieces and it is [ResourceFileKind.unknown] when they aren't there.
  static ResourceFileKind sniffParts(Uint8List head, Uint8List tail) {
    bool at(int i, List<int> sig) {
      if (head.length < i + sig.length) return false;
      for (var k = 0; k < sig.length; k++) {
        if (head[i + k] != sig[k]) return false;
      }
      return true;
    }

    bool has(List<int> needle) => _indexOf(tail, needle) >= 0 || _indexOf(head, needle) >= 0;
    List<int> utf16(String s) => [for (final c in s.codeUnits) ...[c, 0]];

    if (at(0, const [0x50, 0x4B, 0x03, 0x04])) {
      if (has('word/'.codeUnits)) return ResourceFileKind.word;
      if (has('ppt/'.codeUnits)) return ResourceFileKind.slides;
      if (has('xl/'.codeUnits)) return ResourceFileKind.sheet;
      return ResourceFileKind.unknown;
    }
    if (at(0, const [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1])) {
      if (has(utf16('WordDocument'))) return ResourceFileKind.wordLegacy;
      if (has(utf16('PowerPoint Document'))) return ResourceFileKind.slidesLegacy;
      if (has(utf16('Workbook')) || has(utf16('Book'))) return ResourceFileKind.sheetLegacy;
      return ResourceFileKind.unknown;
    }
    // %PDF within the first 1 KB, as PDF readers allow.
    if (_indexOf(head.length > 1024 ? Uint8List.sublistView(head, 0, 1024) : head, const [0x25, 0x50, 0x44, 0x46]) >= 0) return ResourceFileKind.pdf;
    if (at(0, const [0xFF, 0xD8, 0xFF])) return ResourceFileKind.jpeg;
    if (at(0, const [0x89, 0x50, 0x4E, 0x47])) return ResourceFileKind.png;
    if (at(0, const [0x47, 0x49, 0x46, 0x38])) return ResourceFileKind.gif;
    if (at(4, const [0x66, 0x74, 0x79, 0x70])) return ResourceFileKind.video; // ....ftyp: mp4 / mov / 3gp / m4a
    if (at(0, const [0x49, 0x44, 0x33])) return ResourceFileKind.audio; // ID3: mp3
    return ResourceFileKind.unknown;
  }

  static int _indexOf(Uint8List hay, List<int> needle) {
    outer:
    for (var i = 0; i + needle.length <= hay.length; i++) {
      for (var k = 0; k < needle.length; k++) {
        if (hay[i + k] != needle[k]) continue outer;
      }
      return i;
    }
    return -1;
  }

  static Future<ResourceFileKind> _zip(File file) async {
    try {
      final names = await compute(_zipNames, file.path);
      if (names.any((n) => n.startsWith('word/'))) return ResourceFileKind.word;
      if (names.any((n) => n.startsWith('ppt/'))) return ResourceFileKind.slides;
      if (names.any((n) => n.startsWith('xl/'))) return ResourceFileKind.sheet;
    } catch (_) {}
    return ResourceFileKind.unknown; // a plain zip, an .apkg, a .sdocx …
  }

  static List<String> _zipNames(String path) {
    final input = InputFileStream(path);
    try {
      return ZipDecoder().decodeStream(input).files.map((f) => f.name).toList();
    } finally {
      input.closeSync();
    }
  }

  /// Pre-2007 Office files share one container; the stream names (UTF-16) say which it is.
  static Future<ResourceFileKind> _ole(File file) async {
    try {
      final len = await file.length();
      final bytes = await file.openRead(0, len < 4 << 20 ? len : 4 << 20).fold<List<int>>([], (a, b) => a..addAll(b));
      bool has(String name) {
        final u = <int>[for (final c in name.codeUnits) ...[c, 0]];
        outer:
        for (var i = 0; i + u.length <= bytes.length; i++) {
          for (var k = 0; k < u.length; k++) {
            if (bytes[i + k] != u[k]) continue outer;
          }
          return true;
        }
        return false;
      }

      if (has('WordDocument')) return ResourceFileKind.wordLegacy;
      if (has('PowerPoint Document')) return ResourceFileKind.slidesLegacy;
      if (has('Workbook') || has('Book')) return ResourceFileKind.sheetLegacy;
    } catch (_) {}
    return ResourceFileKind.unknown;
  }

  /// A copy of [file] named with its real extension (QuickLook and "Open in…" apps go by the name). Reused while the
  /// source is unchanged.
  static Future<File> typedCopy(File file, ResourceFileKind kind, {String? name}) async {
    if (file.path.toLowerCase().endsWith('.${kind.ext}')) return file;
    final dir = Directory('${(await getTemporaryDirectory()).path}/typed');
    dir.createSync(recursive: true);
    final base = (name ?? file.uri.pathSegments.last.replaceAll(RegExp(r'\.[^.]*$'), '')).replaceAll(RegExp(r'[/\\:*?"<>|]'), ' ').trim();
    // iOS file names stop at 255 bytes: a very long title (or one in emoji / non-Latin script) would fail the copy
    final safe = base.runes.length > 60 ? String.fromCharCodes(base.runes.take(60)).trim() : base;
    final out = File('${dir.path}/${safe.isEmpty ? 'Plix file' : safe}.${kind.ext}');
    final len = file.lengthSync();
    if (out.existsSync() && out.lengthSync() == len && !out.lastModifiedSync().isBefore(file.lastModifiedSync())) return out;
    return file.copy(out.path);
  }

  /// "13 KB", "2.4 MB".
  static String size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Apple's QuickLook through the "plix/quicklook" channel (ios/Runner/AppDelegate.swift). iOS only; elsewhere every
/// call answers null / false so the caller falls back to the file card.
abstract final class QuickLook {
  static const MethodChannel _channel = MethodChannel('plix/quicklook');

  static bool get available => !kIsWeb && Platform.isIOS;

  /// The first page or slide of [path] drawn at about [w]×[h] pixels, as PNG; null if QuickLook can't.
  static Future<Uint8List?> thumbnail(String path, {required int w, required int h}) async {
    if (!available) return null;
    try {
      return await _channel.invokeMethod<Uint8List>('thumbnail', {'path': path, 'w': w, 'h': h});
    } catch (_) {
      return null;
    }
  }

  /// Shows [path] full screen; completes true once the reader closes it, false if it couldn't be shown.
  static Future<bool> open(String path) async {
    if (!available) return false;
    try {
      return await _channel.invokeMethod<bool>('open', path) ?? false;
    } catch (_) {
      return false;
    }
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'capture_service.dart';
import 'document_converter.dart';
import 'drive_link.dart';
import 'image_compressor.dart';
import 'pdf_engine.dart';
import 'resource_file_type.dart';

/// "Paste a Drive link" (Mikky, 2026-12-01): pulls a publicly shared ("Anyone with the link") Google Drive file or
/// folder into Plix. No API key, no Google sign-in: only the public endpoints a browser uses.
///
/// * A file: `drive.usercontent.google.com/download?…&confirm=t` (the `confirm=t` skips the "can't scan this file for
///   viruses" page on big files; if that page still comes back, its form is followed once).
/// * A Google Doc, Slides or Sheet: `docs.google.com/<kind>/d/<id>/export?format=pdf`. A plain Drive file link that
///   turns out to be a Google Doc is tried as an export before saying it isn't there.
/// * A folder: the public embedded view (`drive.google.com/embeddedfolderview?id=`), whose HTML lists each item's id,
///   name and type icon. It has no sizes. If Google changes that page, [parseFolder] returns null and the screen says
///   honestly that the folder couldn't be read.
///
/// Google answers 404 both for a file that's gone and, often, for one that isn't shared, so [DriveProblem.notFound]'s
/// message names both. A redirect to the Google sign-in page means "not shared publicly".
enum DriveProblem {
  /// Needs a Google account to open: not shared with "Anyone with the link".
  private,

  /// 404: deleted, a wrong link, or (Google doesn't say which) not shared.
  notFound,

  /// Over the download cap.
  tooBig,

  /// No connection, or it dropped.
  offline,

  /// Google's "too many people downloaded this file recently" quota page.
  busy,

  /// The folder page came back but its list couldn't be read (Google changed the page).
  unreadableFolder,

  /// Anything else: an unexpected page or status.
  failed,

  /// The screen was closed: not shown to anyone.
  cancelled,
}

class DriveImportException implements Exception {
  const DriveImportException(this.problem, [this.detail]);
  final DriveProblem problem;
  final String? detail;

  @override
  String toString() => 'DriveImportException($problem${detail == null ? '' : ': $detail'})';
}

/// What a downloaded file can become in Plix.
enum DriveFileType {
  pdf,
  image,

  /// Word, PowerPoint, Excel, Keynote, Pages, Numbers, RTF, text, HTML, CSV: converted to a PDF on the iPhone
  /// (DocumentConverter); refused on Android.
  office,
  other;

  bool get savable => this == pdf || this == image;
}

/// One file brought down from Drive, sitting in the import's temp folder.
class DriveDownload {
  const DriveDownload({required this.file, required this.name, required this.type, required this.kind, required this.bytes});
  final File file;

  /// From Content-Disposition (Google's own name for it), else the folder listing's name, else "Drive file".
  final String name;
  final DriveFileType type;

  /// The byte-level kind (ResourceFileType); [ResourceFileKind.unknown] for WebP, which [type] still calls an image.
  final ResourceFileKind kind;
  final int bytes;
}

/// What a folder listing entry looks like before anything is downloaded.
enum DriveEntryType {
  pdf('PDF'),
  image('Photo'),
  googleDoc('Google Doc'),
  googleSlides('Google Slides'),
  googleSheet('Google Sheet'),
  word('Word document'),
  slides('PowerPoint'),
  sheet('Spreadsheet'),

  /// Pages, RTF, plain text, HTML, CSV.
  document('Document'),
  folder('Folder'),
  video('Video'),
  other('File');

  const DriveEntryType(this.label);
  final String label;

  /// Plix can turn it into pages: PDFs, photos, Google files (exported as PDF) and, on the iPhone, Office, iWork and
  /// text documents (converted to PDF on the phone).
  bool get importable =>
      this == pdf ||
      this == image ||
      this == googleDoc ||
      this == googleSlides ||
      this == googleSheet ||
      (needsConversion && DocumentConverter.platformAvailable);

  /// Becomes a PDF on the phone first.
  bool get needsConversion => this == word || this == slides || this == sheet || this == document;
}

class DriveEntry {
  const DriveEntry({required this.link, required this.name, required this.type, this.mimeType, this.modified});

  final DriveLink link;
  final String name;
  final DriveEntryType type;

  /// From the type icon's URL, e.g. "application/pdf"; null if the icon wasn't there.
  final String? mimeType;

  /// The listing's "last modified" text as Google wrote it ("Oct 3, 2023", "10:42 AM"); null if absent.
  final String? modified;

  String get id => link.id;
  bool get isFolder => type == DriveEntryType.folder;
}

class DriveFolder {
  const DriveFolder({required this.id, required this.entries, this.title});
  final String id;
  final String? title;
  final List<DriveEntry> entries;

  List<DriveEntry> get files => [for (final e in entries) if (!e.isFolder) e];
  List<DriveEntry> get folders => [for (final e in entries) if (e.isFolder) e];
}

/// One folder import, put together: the draft for S21 and what was left out, with why.
class DriveBatchResult {
  const DriveBatchResult({required this.check, required this.skipped, required this.used});
  final ImportCheck check;
  final List<(String name, String reason)> skipped;

  /// How many files made it into the document.
  final int used;
}

class DriveImport {
  DriveImport({this.maxBytes = defaultMaxBytes, HttpClient Function()? httpClient}) : _newClient = httpClient ?? HttpClient.new;

  /// One file from Drive is capped at 100 MB (the save pipeline then holds a document to 50 MB, DocLimits).
  static const defaultMaxBytes = 100 * 1024 * 1024;

  /// HTML pages (the virus-scan page, an error, the folder listing) are read whole up to this.
  static const _htmlLimit = 4 * 1024 * 1024;

  static const _timeout = Duration(seconds: 30);

  final int maxBytes;
  final HttpClient Function() _newClient;
  final Set<HttpClient> _clients = {};
  bool _closed = false;

  /// Stops whatever is under way (the screen closed); the running call ends with [DriveProblem.cancelled].
  void close() {
    _closed = true;
    for (final c in [..._clients]) {
      c.close(force: true);
    }
    _clients.clear();
  }

  // ---- URLs ----

  static Uri downloadUri(DriveLink link) => Uri.https('drive.usercontent.google.com', '/download', {
        'id': link.id,
        'export': 'download',
        'confirm': 't',
        if (link.resourceKey != null) 'resourcekey': link.resourceKey!,
      });

  static Uri exportUri(String id, String segment, {String? resourceKey}) => Uri.https('docs.google.com', '/$segment/d/$id/export', {
        'format': 'pdf',
        if (resourceKey != null) 'resourcekey': resourceKey,
      });

  /// The `#list` view is the default; the fragment never reaches the server anyway.
  static Uri folderUri(DriveLink link) => Uri.https('drive.google.com', '/embeddedfolderview', {
        'id': link.id,
        if (link.resourceKey != null) 'resourcekey': link.resourceKey!,
      });

  // ---- Files ----

  /// Downloads [link] (a file or a Google-native doc) into [into], reporting bytes received and the total when Google
  /// says it. [nameHint] names the file when Google doesn't (a folder listing's name). [maxBytes] lowers the cap for
  /// this one file (what's left of a folder import's budget). Throws [DriveImportException].
  Future<DriveDownload> download(
    DriveLink link, {
    required Directory into,
    String? nameHint,
    int? maxBytes,
    void Function(int received, int? total)? onProgress,
  }) async {
    assert(!link.isFolder, 'download() takes a file link; use listFolder() for folders');
    final cap = maxBytes ?? this.maxBytes;
    final seg = link.kind.exportSegment;
    if (seg != null) {
      return _fetch(exportUri(link.id, seg, resourceKey: link.resourceKey), into, nameHint, cap, onProgress, exported: true);
    }
    try {
      return await _fetch(downloadUri(link), into, nameHint, cap, onProgress);
    } on DriveImportException catch (e) {
      if (e.problem != DriveProblem.notFound) rethrow;
      // A Drive file link can point at a Google Doc (no file to download): try the exports before giving up.
      for (final s in const ['document', 'presentation', 'spreadsheets']) {
        try {
          return await _fetch(exportUri(link.id, s, resourceKey: link.resourceKey), into, nameHint, cap, onProgress, exported: true);
        } on DriveImportException catch (e2) {
          if (e2.problem != DriveProblem.notFound) rethrow;
        }
      }
      rethrow;
    }
  }

  HttpClient _open() {
    if (_closed) throw const DriveImportException(DriveProblem.cancelled);
    final c = _newClient()
      ..connectionTimeout = const Duration(seconds: 20)
      ..idleTimeout = const Duration(seconds: 20);
    _clients.add(c);
    return c;
  }

  void _release(HttpClient c) {
    _clients.remove(c);
    c.close(force: true);
  }

  DriveImportException _netError(Object e) {
    if (_closed) return const DriveImportException(DriveProblem.cancelled);
    if (e is DriveImportException) return e;
    return DriveImportException(DriveProblem.offline, '$e');
  }

  /// GET [uri], following redirects. Returns the response and the URL it finally came from.
  Future<(HttpClientResponse, Uri)> _get(HttpClient client, Uri uri) async {
    final req = await client.getUrl(uri).timeout(_timeout);
    req.followRedirects = true;
    req.maxRedirects = 8;
    final res = await req.close().timeout(_timeout);
    var finalUri = uri;
    for (final r in res.redirects) {
      finalUri = finalUri.resolveUri(r.location);
    }
    return (res, finalUri);
  }

  Future<DriveDownload> _fetch(
    Uri uri,
    Directory into,
    String? nameHint,
    int cap,
    void Function(int received, int? total)? onProgress, {
    bool exported = false,
    int hops = 0,
  }) async {
    final client = _open();
    File? part;
    try {
      final (res, finalUri) = await _get(client, uri);
      if (isSignInPage(finalUri)) throw const DriveImportException(DriveProblem.private);
      switch (res.statusCode) {
        case 200:
          break;
        case 404:
        case 410:
          throw const DriveImportException(DriveProblem.notFound);
        case 401:
        case 403:
          throw const DriveImportException(DriveProblem.private);
        case 429:
          throw const DriveImportException(DriveProblem.busy);
        default:
          throw DriveImportException(DriveProblem.failed, 'HTTP ${res.statusCode}');
      }

      final disposition = res.headers.value('content-disposition');
      final total = res.contentLength > 0 ? res.contentLength : null;
      if (total != null && total > cap) throw const DriveImportException(DriveProblem.tooBig);

      // An HTML page instead of a file: the virus-scan page, a quota page, or a sign-in page Google served at 200.
      if (res.headers.contentType?.mimeType == 'text/html' && disposition == null) {
        final html = await _readText(res);
        final next = confirmUri(html, finalUri);
        if (next != null && hops == 0) {
          _release(client);
          return _fetch(next, into, nameHint, cap, onProgress, exported: exported, hops: 1);
        }
        throw DriveImportException(problemFromHtml(html) ?? DriveProblem.failed, 'unexpected page');
      }

      await into.create(recursive: true);
      final stem = '${into.path}/${DateTime.now().microsecondsSinceEpoch}';
      part = File('$stem.part');
      final sink = part.openWrite();
      var received = 0;
      try {
        onProgress?.call(0, total);
        await for (final chunk in res.timeout(_timeout)) {
          received += chunk.length;
          if (received > cap) throw const DriveImportException(DriveProblem.tooBig);
          sink.add(chunk);
          onProgress?.call(received, total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (received == 0) throw const DriveImportException(DriveProblem.failed, 'empty file');
      if (total != null && received < total) throw const DriveImportException(DriveProblem.offline, 'ended early');

      var (type, kind, ext) = await _typeOf(part);
      var name = fileNameFrom(disposition) ?? nameHint ?? 'Drive file';
      // Keynote, Pages, Numbers, RTF, text, HTML, CSV have no magic bytes we read: their name says what they are.
      if (type == DriveFileType.other && kind == ResourceFileKind.unknown && !exported && DocumentConverter.convertible(name)) {
        type = DriveFileType.office;
        ext = DocumentConverter.extensionOf(name);
      }
      final out = await part.rename('$stem.$ext');
      part = null;
      // An export's name is the doc's title + ".pdf"; a listing hint has no extension. Either way, keep it tidy.
      if (exported && !name.toLowerCase().endsWith('.pdf')) name = '$name.pdf';
      return DriveDownload(file: out, name: name, type: type, kind: kind, bytes: received);
    } catch (e) {
      if (part != null) {
        try {
          if (part.existsSync()) part.deleteSync();
        } catch (_) {}
      }
      throw _netError(e);
    } finally {
      _release(client);
    }
  }

  Future<String> _readText(HttpClientResponse res) async {
    final bytes = <int>[];
    await for (final chunk in res.timeout(_timeout)) {
      bytes.addAll(chunk);
      if (bytes.length > _htmlLimit) break;
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  /// The real type, from the bytes (ResourceFileType), plus WebP, which that doesn't know.
  static Future<(DriveFileType, ResourceFileKind, String)> _typeOf(File f) async {
    final kind = await ResourceFileType.of(f);
    if (kind.isPdf) return (DriveFileType.pdf, kind, 'pdf');
    if (kind == ResourceFileKind.jpeg || kind == ResourceFileKind.png) return (DriveFileType.image, kind, kind.ext);
    if (kind.isOffice) return (DriveFileType.office, kind, kind.ext);
    if (kind == ResourceFileKind.unknown) {
      try {
        final head = await f.openRead(0, 12).fold<List<int>>([], (a, b) => a..addAll(b));
        if (isWebp(head)) return (DriveFileType.image, kind, 'webp');
      } catch (_) {}
    }
    return (DriveFileType.other, kind, kind.ext);
  }

  /// RIFF....WEBP
  @visibleForTesting
  static bool isWebp(List<int> h) =>
      h.length >= 12 &&
      h[0] == 0x52 && h[1] == 0x49 && h[2] == 0x46 && h[3] == 0x46 &&
      h[8] == 0x57 && h[9] == 0x45 && h[10] == 0x42 && h[11] == 0x50;

  // ---- Folders ----

  /// The folder's files and subfolders. Throws [DriveImportException]; [DriveProblem.unreadableFolder] when the page
  /// came back but its list couldn't be read.
  Future<DriveFolder> listFolder(DriveLink link) async {
    final client = _open();
    try {
      final (res, finalUri) = await _get(client, folderUri(link));
      if (isSignInPage(finalUri)) throw const DriveImportException(DriveProblem.private);
      if (res.statusCode == 404 || res.statusCode == 410) throw const DriveImportException(DriveProblem.notFound);
      if (res.statusCode == 401 || res.statusCode == 403) throw const DriveImportException(DriveProblem.private);
      if (res.statusCode == 429) throw const DriveImportException(DriveProblem.busy);
      if (res.statusCode != 200) throw DriveImportException(DriveProblem.failed, 'HTTP ${res.statusCode}');
      final html = await _readText(res);
      final folder = parseFolder(html, link.id);
      if (folder != null) return folder;
      throw DriveImportException(problemFromHtml(html) ?? DriveProblem.unreadableFolder);
    } catch (e) {
      throw _netError(e);
    } finally {
      _release(client);
    }
  }

  static final _entryId = RegExp(r'''id=["']entry-([A-Za-z0-9_-]{10,})["']''');
  static final _title = RegExp(r'''class=["'][^"']*\bflip-entry-title\b[^"']*["'][^>]*>([\s\S]*?)</div>''');
  static final _href = RegExp(r'''<a\b[^>]*\bhref=["']([^"']+)["']''');
  static final _icon = RegExp(r'''src=["'][^"']*/type/([^"'?#]+)''');
  static final _modified = RegExp(r'''class=["'][^"']*\bflip-entry-last-modified\b[^"']*["'][^>]*>\s*(?:<div[^>]*>)?([\s\S]*?)</div>''');
  static final _pageTitle = RegExp(r'<title[^>]*>([\s\S]*?)</title>', caseSensitive: false);

  /// Reads the embedded folder view. Null when the page doesn't look like a folder listing at all (so the caller can
  /// say so); an empty folder is a [DriveFolder] with no entries.
  static DriveFolder? parseFolder(String html, String folderId) {
    final looksLikeListing = html.contains('flip-entries') || html.contains('flip-entry');
    if (!looksLikeListing) return null;

    final starts = _entryId.allMatches(html).toList();
    final entries = <DriveEntry>[];
    final seen = <String>{};
    for (var i = 0; i < starts.length; i++) {
      final m = starts[i];
      final id = m.group(1)!;
      if (!seen.add(id)) continue;
      final end = i + 1 < starts.length ? starts[i + 1].start : html.length;
      final chunk = html.substring(m.start, end);

      final rawName = _title.firstMatch(chunk)?.group(1);
      final name = rawName == null ? null : unescape(_stripTags(rawName)).trim();
      final href = _href.firstMatch(chunk)?.group(1);
      final mime = _icon.firstMatch(chunk)?.group(1);
      final mimeType = mime == null ? null : Uri.decodeComponent(unescape(mime));
      final modifiedRaw = _modified.firstMatch(chunk)?.group(1);
      final modified = modifiedRaw == null ? null : unescape(_stripTags(modifiedRaw)).trim();

      final fromHref = href == null ? null : DriveLink.parse(unescape(href));
      final isFolder = mimeType == 'application/vnd.google-apps.folder' || (fromHref?.isFolder ?? false);
      final link = fromHref != null && fromHref.id == id
          ? fromHref
          : DriveLink(id, isFolder ? DriveLinkKind.folder : _kindFromMime(mimeType));
      final label = (name == null || name.isEmpty) ? 'Untitled' : name;
      entries.add(DriveEntry(
        link: link,
        name: label,
        type: isFolder ? DriveEntryType.folder : entryType(mimeType: mimeType, name: label, link: link),
        mimeType: mimeType,
        modified: (modified == null || modified.isEmpty) ? null : modified,
      ));
    }
    // A listing page with "flip-entry" text but no ids we can read: Google changed the markup.
    if (entries.isEmpty && !html.contains('flip-entries')) return null;

    final t = _pageTitle.firstMatch(html)?.group(1);
    final title = t == null ? null : unescape(_stripTags(t)).trim();
    return DriveFolder(
      id: folderId,
      title: (title == null || title.isEmpty || title == 'Google Drive') ? null : title,
      entries: entries,
    );
  }

  static DriveLinkKind _kindFromMime(String? mime) => switch (mime) {
        'application/vnd.google-apps.document' => DriveLinkKind.document,
        'application/vnd.google-apps.presentation' => DriveLinkKind.presentation,
        'application/vnd.google-apps.spreadsheet' => DriveLinkKind.spreadsheet,
        'application/vnd.google-apps.folder' => DriveLinkKind.folder,
        _ => DriveLinkKind.file,
      };

  /// What a listing entry is, from its icon's MIME type, its link, then its name's extension.
  static DriveEntryType entryType({String? mimeType, required String name, DriveLink? link}) {
    switch (link?.kind) {
      case DriveLinkKind.document:
        return DriveEntryType.googleDoc;
      case DriveLinkKind.presentation:
        return DriveEntryType.googleSlides;
      case DriveLinkKind.spreadsheet:
        return DriveEntryType.googleSheet;
      case DriveLinkKind.folder:
        return DriveEntryType.folder;
      default:
        break;
    }
    final m = mimeType?.toLowerCase() ?? '';
    if (m == 'application/pdf') return DriveEntryType.pdf;
    if (m == 'image/jpeg' || m == 'image/png' || m == 'image/webp' || m == 'image/jpg') return DriveEntryType.image;
    if (m.startsWith('video/')) return DriveEntryType.video;
    if (m.contains('wordprocessingml') || m == 'application/msword') return DriveEntryType.word;
    if (m.contains('presentationml') || m == 'application/vnd.ms-powerpoint') return DriveEntryType.slides;
    if (m.contains('spreadsheetml') || m == 'application/vnd.ms-excel') return DriveEntryType.sheet;
    if (m.contains('keynote')) return DriveEntryType.slides;
    if (m.contains('numbers')) return DriveEntryType.sheet;
    if (m.contains('iwork-pages') || m == 'application/rtf' || m == 'text/rtf' || m == 'text/plain' || m == 'text/csv' || m == 'text/html') {
      return DriveEntryType.document;
    }
    if (m.isNotEmpty && !m.contains('octet-stream')) {
      if (m.startsWith('image/')) return DriveEntryType.other; // HEIC, GIF…: not decodable here
      return DriveEntryType.other;
    }
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    return switch (ext) {
      'pdf' => DriveEntryType.pdf,
      'jpg' || 'jpeg' || 'png' || 'webp' => DriveEntryType.image,
      'doc' || 'docx' => DriveEntryType.word,
      'ppt' || 'pptx' || 'pps' || 'ppsx' || 'key' => DriveEntryType.slides,
      'xls' || 'xlsx' || 'numbers' => DriveEntryType.sheet,
      'pages' || 'rtf' || 'txt' || 'text' || 'html' || 'htm' || 'csv' => DriveEntryType.document,
      'mp4' || 'mov' => DriveEntryType.video,
      _ => DriveEntryType.other,
    };
  }

  // ---- Pages Google sends instead of a file ----

  /// Google's sign-in (the item isn't shared publicly).
  static bool isSignInPage(Uri u) =>
      u.host == 'accounts.google.com' || u.path.contains('ServiceLogin') || u.path.contains('/signin');

  /// The "can't scan this file for viruses" page's Download anyway form (or an older `confirm=` link) as a URL.
  static Uri? confirmUri(String html, Uri base) {
    final form = RegExp(r'''<form\b[^>]*\bid=["']download-form["'][^>]*>([\s\S]*?)</form>''').firstMatch(html) ??
        RegExp(r'''<form\b[^>]*\baction=["'][^"']*/download[^"']*["'][^>]*>([\s\S]*?)</form>''').firstMatch(html);
    if (form != null) {
      final tag = form.group(0)!;
      final action = RegExp(r'''\baction=["']([^"']+)["']''').firstMatch(tag.substring(0, tag.indexOf('>') + 1))?.group(1);
      if (action != null) {
        final params = <String, String>{};
        for (final input in RegExp(r'<input\b[^>]*>').allMatches(form.group(1)!)) {
          final t = input.group(0)!;
          final name = RegExp(r'''\bname=["']([^"']+)["']''').firstMatch(t)?.group(1);
          final value = RegExp(r'''\bvalue=["']([^"']*)["']''').firstMatch(t)?.group(1);
          if (name != null) params[unescape(name)] = unescape(value ?? '');
        }
        final target = base.resolve(unescape(action));
        return target.replace(queryParameters: {...target.queryParameters, ...params});
      }
    }
    final link = RegExp(r'''href=["']([^"']*[?&](?:amp;)?confirm=[^"']+)["']''').firstMatch(html)?.group(1);
    if (link != null) return base.resolve(unescape(link));
    return null;
  }

  /// What an HTML page in place of a file means, if it says.
  static DriveProblem? problemFromHtml(String html) {
    final h = html.toLowerCase();
    if (h.contains('too many users have viewed or downloaded') || h.contains('quota exceeded') || h.contains('download quota')) {
      return DriveProblem.busy;
    }
    if (h.contains('accounts.google.com/servicelogin') ||
        h.contains('accounts.google.com/v3/signin') ||
        h.contains('you need access') ||
        h.contains('request access') ||
        h.contains('<title>sign in')) {
      return DriveProblem.private;
    }
    if (h.contains('<title>error 404') || h.contains('file does not exist') || h.contains('not found')) return DriveProblem.notFound;
    return null;
  }

  /// The file name from a Content-Disposition header: RFC 5987 `filename*=UTF-8''…` first, then `filename="…"`.
  static String? fileNameFrom(String? disposition) {
    if (disposition == null) return null;
    final star = RegExp(r"""filename\*\s*=\s*([^']*)'[^']*'([^;]+)""", caseSensitive: false).firstMatch(disposition);
    if (star != null) {
      try {
        final n = Uri.decodeComponent(star.group(2)!.trim().replaceAll('"', ''));
        if (n.trim().isNotEmpty) return _cleanName(n);
      } catch (_) {}
    }
    final quoted = RegExp(r'filename\s*=\s*"((?:[^"\\]|\\.)*)"', caseSensitive: false).firstMatch(disposition);
    if (quoted != null && quoted.group(1)!.trim().isNotEmpty) return _cleanName(quoted.group(1)!.replaceAll(r'\"', '"'));
    final bare = RegExp(r'filename\s*=\s*([^;]+)', caseSensitive: false).firstMatch(disposition);
    if (bare != null && bare.group(1)!.trim().isNotEmpty) return _cleanName(bare.group(1)!.trim());
    return null;
  }

  static String _cleanName(String n) => n.replaceAll(RegExp(r'[/\\]'), ' ').trim();

  static String _stripTags(String s) => s.replaceAll(RegExp(r'<[^>]*>'), '');

  /// The HTML entities Google's pages use: named basics and numeric (&#39; &#x27;).
  static String unescape(String s) => s.replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]+|#\d+|amp|lt|gt|quot|apos|nbsp);'), (m) {
        final e = m.group(1)!;
        if (e.startsWith('#x')) return String.fromCharCode(int.parse(e.substring(2), radix: 16));
        if (e.startsWith('#')) return String.fromCharCode(int.parse(e.substring(1)));
        return switch (e) { 'amp' => '&', 'lt' => '<', 'gt' => '>', 'quot' => '"', 'apos' => "'", _ => ' ' };
      });

  // ---- Folder → one document ----

  /// Puts a folder import together as one draft for S21, in the order given: PDFs appended as they are, documents
  /// converted to PDFs on the iPhone and appended the same way, runs of photos turned into pages between them. Files
  /// Plix can't use are left out with a reason. All photos (no PDF) stay a photo
  /// draft so S21 still offers the quality choice; a single PDF goes through the ordinary import check.
  static Future<DriveBatchResult> assemble(List<DriveDownload> parts, {required CaptureService capture, String? title, required Directory work}) async {
    final skipped = <(String, String)>[];
    final usable = <DriveDownload>[];
    var converted = 0;
    for (final p in parts) {
      if (p.type.savable) {
        usable.add(p);
      } else if (p.type == DriveFileType.office && capture.converter.available) {
        try {
          await work.create(recursive: true);
          final pdf = '${work.path}/converted_${++converted}.pdf';
          await capture.convertToPdf(p.file.path, pdf, ext: DocumentConverter.extensionOf(p.file.path));
          usable.add(DriveDownload(file: File(pdf), name: p.name, type: DriveFileType.pdf, kind: ResourceFileKind.pdf, bytes: File(pdf).lengthSync()));
        } catch (e) {
          debugPrint('Drive folder convert ${p.name}: $e');
          skipped.add((p.name, 'It couldn’t be converted'));
        }
      } else {
        skipped.add((p.name, p.type == DriveFileType.office ? officeRefusal : 'Not a PDF or a photo'));
      }
    }
    if (usable.isEmpty) return DriveBatchResult(check: const ImportCheck.refused(PdfProblem.damaged), skipped: skipped, used: 0);

    if (usable.every((p) => p.type == DriveFileType.image)) {
      final check = await capture.importImages([for (final p in usable) p.file.path], name: title ?? (usable.length == 1 ? usable.first.name : null));
      return DriveBatchResult(check: check, skipped: skipped, used: check.draft == null ? 0 : usable.length);
    }
    if (usable.length == 1) {
      final p = usable.single;
      final check = await capture.importPdf(p.file.path, name: title ?? p.name);
      if (check.draft == null) skipped.add((p.name, pdfReason(check.problem)));
      return DriveBatchResult(check: check, skipped: skipped, used: check.draft == null ? 0 : 1);
    }

    final engine = capture.engine;
    final dir = Directory('${work.path}/combine_${DateTime.now().microsecondsSinceEpoch}');
    await dir.create(recursive: true);
    final combined = '${dir.path}/combined.pdf';
    var started = false;
    var used = 0;
    var run = 0;
    final pending = <DriveDownload>[];

    Future<void> add(String pdf) async {
      if (!started) {
        await File(pdf).copy(combined);
        started = true;
      } else {
        await engine.appendPdf(targetPdfPath: combined, sourcePdfPath: pdf);
      }
    }

    Future<void> flush() async {
      if (pending.isEmpty) return;
      run++;
      final runDir = Directory('${dir.path}/run_$run');
      await runDir.create();
      final pages = <CompressedPage>[];
      var n = 0;
      final ok = <DriveDownload>[];
      for (final p in pending) {
        try {
          final c = await ImageCompressor.compressAll(sources: [p.file.path], outDir: runDir.path, quality: PageQuality.standard, startIndex: ++n);
          pages.addAll(c);
          ok.add(p);
        } catch (_) {
          skipped.add((p.name, 'The photo couldn’t be read'));
        }
      }
      pending.clear();
      if (pages.isEmpty) return;
      final runPdf = '${dir.path}/run_$run.pdf';
      try {
        await engine.createFromJpegs(outPath: runPdf, pages: [for (final p in pages) JpegPage(p.path, p.width, p.height)]);
        await add(runPdf);
        used += ok.length;
      } catch (_) {
        for (final p in ok) {
          skipped.add((p.name, 'The photo couldn’t be added'));
        }
      }
    }

    try {
      for (final p in usable) {
        if (p.type == DriveFileType.image) {
          pending.add(p);
          continue;
        }
        await flush();
        final inspection = await engine.inspect(p.file.path);
        if (!inspection.ok) {
          skipped.add((p.name, pdfReason(inspection.problem)));
          continue;
        }
        try {
          await add(p.file.path);
          used++;
        } catch (_) {
          skipped.add((p.name, 'Its pages couldn’t be added'));
        }
      }
      await flush();
      if (!started) return DriveBatchResult(check: const ImportCheck.refused(PdfProblem.damaged), skipped: skipped, used: 0);
      final check = await capture.importPdf(combined, name: title);
      return DriveBatchResult(check: check, skipped: skipped, used: check.draft == null ? 0 : used);
    } finally {
      try {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      } catch (_) {}
    }
  }

  /// Why a document is left out where it can't be converted (Android).
  static const officeRefusal = 'On Android, import a PDF for now';

  static String pdfReason(PdfProblem p) => switch (p) {
        PdfProblem.passwordProtected || PdfProblem.wrongPassword => 'It has a password',
        PdfProblem.tooManyPages => 'Over 300 pages',
        PdfProblem.tooLarge => 'Over 50 MB',
        _ => 'It couldn’t be opened',
      };
}

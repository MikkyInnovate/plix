/// A Google Drive or Google Docs share link, reduced to what Plix needs to pull the material in: the item's id and
/// what kind of thing it points at (Mikky, 2026-12-01: "paste a Drive link").
///
/// Accepts, with or without the scheme, `www.` or a `/u/0/` account segment:
/// * files: `drive.google.com/file/d/ID/view`, `/open?id=ID`, `/uc?id=ID`, `drive.usercontent.google.com/download?id=ID`
/// * Google Docs, Slides and Sheets: `docs.google.com/document|presentation|spreadsheets/d/ID/…`
/// * folders: `drive.google.com/drive/folders/ID` (also `/drive/u/0/folders/`, `/drive/mobile/folders/`, `?usp=sharing`),
///   `/folderview?id=` and `/embeddedfolderview?id=`
///
/// `open?id=` doesn't say whether it's a file or a folder: it parses as a file with [ambiguous] set, and the importer
/// tries the folder listing when the file isn't there. Anything else (Forms, Sites, a Drive search page) is null.
enum DriveLinkKind {
  /// A file stored in Drive: a PDF, photo, Word or PowerPoint file…
  file,

  /// A Google Doc: exported as PDF.
  document,

  /// Google Slides: exported as PDF.
  presentation,

  /// Google Sheets: exported as PDF.
  spreadsheet,

  folder;

  /// The `docs.google.com/<segment>/d/<id>/export` segment for the Google-native kinds; null for files and folders.
  String? get exportSegment => switch (this) {
        document => 'document',
        presentation => 'presentation',
        spreadsheet => 'spreadsheets',
        _ => null,
      };
}

class DriveLink {
  const DriveLink(this.id, this.kind, {this.resourceKey, this.ambiguous = false});

  final String id;
  final DriveLinkKind kind;

  /// Older shares carry `resourcekey=`, which Google needs alongside the id for "Anyone with the link".
  final String? resourceKey;

  /// From `open?id=`: could be a folder.
  final bool ambiguous;

  bool get isFolder => kind == DriveLinkKind.folder;

  /// A Google Doc, Slides or Sheet: no file to download, only a PDF export.
  bool get isGoogleNative => kind.exportSegment != null;

  /// Drive ids are long base64url-ish strings ("1AbC…", older "0B…"). 10+ keeps short junk out.
  static final RegExp _id = RegExp(r'^[A-Za-z0-9_-]{10,}$');

  static const _driveHosts = {'drive.google.com', 'drive.usercontent.google.com'};

  /// The canonical link, for the screen's "Open in Drive" and for routing.
  String get url => switch (kind) {
        DriveLinkKind.folder => 'https://drive.google.com/drive/folders/$id${_rk('?')}',
        DriveLinkKind.file => ambiguous ? 'https://drive.google.com/open?id=$id${_rk('&')}' : 'https://drive.google.com/file/d/$id/view${_rk('?')}',
        _ => 'https://docs.google.com/${kind.exportSegment}/d/$id/edit${_rk('?')}',
      };

  String _rk(String sep) => resourceKey == null ? '' : '${sep}resourcekey=${Uri.encodeQueryComponent(resourceKey!)}';

  /// [input] as a whole must be a Drive link (surrounding spaces are fine): a search box either holds a link or a query.
  static DriveLink? parse(String input) {
    var s = input.trim();
    if (s.isEmpty || s.contains(RegExp(r'\s'))) return null;
    if (!s.contains('://')) s = 'https://$s';
    final Uri uri;
    try {
      uri = Uri.parse(s);
    } on FormatException {
      return null;
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') return null;
    var host = uri.host.toLowerCase();
    if (host.startsWith('www.')) host = host.substring(4);
    final q = uri.queryParameters;
    final rk = q['resourcekey'];

    // Drop the account segment: /drive/u/0/folders/…, /file/u/1/d/…, /document/u/0/d/…
    final segs = <String>[];
    final raw = uri.pathSegments.where((p) => p.isNotEmpty).toList();
    for (var i = 0; i < raw.length; i++) {
      if (raw[i] == 'u' && i + 1 < raw.length && int.tryParse(raw[i + 1]) != null) {
        i++;
        continue;
      }
      segs.add(raw[i]);
    }

    DriveLink? make(String? id, DriveLinkKind kind, {bool ambiguous = false}) =>
        id != null && _id.hasMatch(id) ? DriveLink(id, kind, resourceKey: rk, ambiguous: ambiguous) : null;

    if (_driveHosts.contains(host)) {
      // /file/d/<id>/…
      if (segs.length >= 3 && segs[0] == 'file' && segs[1] == 'd') return make(segs[2], DriveLinkKind.file);
      // /drive/folders/<id>, /drive/mobile/folders/<id>
      final f = segs.indexOf('folders');
      if (segs.isNotEmpty && segs.first == 'drive' && f >= 0 && f + 1 < segs.length) return make(segs[f + 1], DriveLinkKind.folder);
      if (segs.length == 1) {
        switch (segs.first) {
          case 'folderview':
          case 'embeddedfolderview':
            return make(q['id'], DriveLinkKind.folder);
          case 'uc':
          case 'download':
            return make(q['id'], DriveLinkKind.file);
          case 'open':
            return make(q['id'], DriveLinkKind.file, ambiguous: true);
        }
      }
      return null;
    }

    if (host == 'docs.google.com') {
      if (segs.length >= 3 && segs[1] == 'd') {
        final kind = switch (segs[0]) {
          'document' => DriveLinkKind.document,
          'presentation' => DriveLinkKind.presentation,
          'spreadsheets' => DriveLinkKind.spreadsheet,
          'file' => DriveLinkKind.file, // the old docs.google.com/file/d/<id> viewer
          _ => null,
        };
        return kind == null ? null : make(segs[2], kind);
      }
      if (segs.length == 1 && segs.first == 'uc') return make(q['id'], DriveLinkKind.file);
    }
    return null;
  }

  /// The first Drive link anywhere in [text], e.g. a clipboard holding "Notes here: https://drive.google.com/…".
  static DriveLink? find(String text) {
    for (final word in text.split(RegExp(r'\s+'))) {
      final link = parse(word.replaceAll(RegExp(r'^[<("\x27]+|[>)"\x27.,;!?]+$'), ''));
      if (link != null) return link;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is DriveLink && other.id == id && other.kind == kind && other.resourceKey == resourceKey && other.ambiguous == ambiguous;

  @override
  int get hashCode => Object.hash(id, kind, resourceKey, ambiguous);

  @override
  String toString() => 'DriveLink($id, $kind${resourceKey == null ? '' : ', rk: $resourceKey'}${ambiguous ? ', ambiguous' : ''})';
}

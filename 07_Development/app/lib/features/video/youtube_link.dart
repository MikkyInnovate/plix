/// A YouTube video link, reduced to what the focus player needs: the 11-character video id and a start time.
///
/// Accepts youtube.com/watch?v=, m.youtube.com, music.youtube.com, youtu.be/, youtube.com/shorts/, /embed/, /live/ and
/// youtube-nocookie.com/embed/, with or without the scheme or `www.`, plus a start time from `t=` or `start=` (in the
/// query or the `#t=` fragment) as seconds ("90", "90s") or "1h2m3s". Anything that isn't a YouTube video is null.
class YoutubeLink {
  const YoutubeLink(this.id, {this.start = 0});

  /// The video id, e.g. "dQw4w9WgXcQ".
  final String id;

  /// Seconds into the video to start at; 0 = the beginning.
  final int start;

  static final RegExp _id = RegExp(r'^[A-Za-z0-9_-]{11}$');
  static const _hosts = {'youtube.com', 'm.youtube.com', 'music.youtube.com', 'youtube-nocookie.com'};

  /// The canonical watch URL (oEmbed takes this, and "Open in YouTube" uses it).
  String get watchUrl => 'https://www.youtube.com/watch?v=$id${start > 0 ? '&t=${start}s' : ''}';

  /// [input] as a whole must be a YouTube video link (surrounding spaces are fine). Used where a typed query either is a
  /// link or is a search.
  static YoutubeLink? parse(String input) {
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

    final segs = uri.pathSegments.where((p) => p.isNotEmpty).toList();
    String? id;
    if (host == 'youtu.be') {
      if (segs.length == 1) id = segs.first;
    } else if (_hosts.contains(host)) {
      if (segs.length == 1 && segs.first == 'watch') {
        id = uri.queryParameters['v'];
      } else if (segs.length == 2 && const {'shorts', 'embed', 'live', 'v'}.contains(segs.first)) {
        id = segs[1];
      }
    }
    if (id == null || !_id.hasMatch(id)) return null;

    final fragment = Uri.splitQueryString(uri.fragment);
    final t = uri.queryParameters['t'] ?? uri.queryParameters['start'] ?? fragment['t'] ?? fragment['start'];
    return YoutubeLink(id, start: t == null ? 0 : _seconds(t));
  }

  /// The first YouTube video link anywhere in [text], e.g. a clipboard holding "Watch this: https://youtu.be/…".
  static YoutubeLink? find(String text) {
    for (final word in text.split(RegExp(r'\s+'))) {
      final link = parse(word.replaceAll(RegExp(r'^[<("\x27]+|[>)"\x27.,;!?]+$'), ''));
      if (link != null) return link;
    }
    return null;
  }

  /// "90", "90s", "1m30s", "1h2m3s" -> seconds. Unreadable -> 0 (start at the beginning rather than refuse the link).
  static int _seconds(String t) {
    final plain = int.tryParse(t.endsWith('s') ? t.substring(0, t.length - 1) : t);
    if (plain != null) return plain < 0 ? 0 : plain;
    final m = RegExp(r'^(?:(\d+)h)?(?:(\d+)m)?(?:(\d+)s)?$').firstMatch(t);
    if (m == null || t.isEmpty) return 0;
    int part(int i) => int.tryParse(m.group(i) ?? '') ?? 0;
    return part(1) * 3600 + part(2) * 60 + part(3);
  }

  @override
  bool operator ==(Object other) => other is YoutubeLink && other.id == id && other.start == start;

  @override
  int get hashCode => Object.hash(id, start);

  @override
  String toString() => 'YoutubeLink($id, start: $start)';
}

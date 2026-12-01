import 'youtube_link.dart';

/// What the focus player's web view does with a navigation.
enum VideoNav {
  /// Let the web view load it (our page, the embed, YouTube's own sign-in / consent / media hosts, any sub-frame).
  allow,

  /// Cancel it and stay on this video: a link back to the same video ("Watch on YouTube", the title) never leaves Plix.
  stay,

  /// Cancel it and open that other video in Plix's own player (an end-screen suggestion).
  openInPlix,

  /// Cancel it and hand it to the system: the YouTube logo to youtube.com, a channel page, a link off YouTube.
  external,
}

/// The rule for every navigation the player's web view asks about. [referer] is our page's origin
/// (https://app.useplix.plix); [videoId] is the video on screen.
///
/// Sub-frames (the IFrame player inside our page) always load. In the main frame, our page, about:/data:/blob:, the
/// embed page itself and the hosts YouTube's player needs (googlevideo media, accounts, consent) load in place. A link
/// to a YouTube video stays in Plix: the same video just stays, another opens in our player. Only the rest (YouTube's
/// home or a channel from the logo, a non-YouTube link) goes out, and only http(s); an app scheme (youtube://,
/// intent://) is cancelled so nothing bounces the student out without a tap on "Open in YouTube".
VideoNav videoNavDecision(String url, {required bool isMainFrame, required String videoId, required String referer}) {
  if (!isMainFrame) return VideoNav.allow;
  if (url.isEmpty || url.startsWith('about:') || url.startsWith('data:') || url.startsWith('blob:')) return VideoNav.allow;
  final uri = Uri.tryParse(url);
  if (uri == null) return VideoNav.stay;
  if (uri.scheme != 'https' && uri.scheme != 'http') return VideoNav.stay;
  final host = uri.host.toLowerCase();
  final ours = Uri.tryParse(referer)?.host.toLowerCase();
  if (ours != null && host == ours) return VideoNav.allow;

  bool under(String domain) => host == domain || host.endsWith('.$domain');
  final segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  final youtube = under('youtube.com') || under('youtube-nocookie.com');
  if (youtube && segs.isNotEmpty && segs.first == 'embed') return VideoNav.allow;
  if (under('googlevideo.com') || under('ytimg.com') || under('accounts.google.com') || host == 'consent.youtube.com' ||
      host == 'consent.google.com') {
    return VideoNav.allow;
  }

  final link = YoutubeLink.parse(url);
  if (link != null) return link.id == videoId ? VideoNav.stay : VideoNav.openInPlix;
  return VideoNav.external;
}

/// "www.youtube.com/watch?v=dQw4w9WgXcQ" style: host and path (plus the video id), short enough for the phone log.
String videoNavLogUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return url.length > 60 ? '${url.substring(0, 60)}…' : url;
  final v = uri.queryParameters['v'];
  final path = uri.path.length > 60 ? '${uri.path.substring(0, 60)}…' : uri.path;
  return '${uri.host}$path${v != null ? '?v=$v' : ''}';
}

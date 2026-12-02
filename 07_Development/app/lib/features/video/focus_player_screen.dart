import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../ui/download_logo.dart';
import 'package:flutter/services.dart' show SystemChrome, SystemUiMode;
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../annotate/annotate.dart';
import '../../router/routes.dart';
import '../../ui/plix_snack.dart';
import '../../ui/sideways.dart';
import '../../ui/plix_state.dart';
import 'video_nav.dart';
import 'video_study_panel.dart';
import 'video_study_store.dart';
import 'youtube_link.dart';

/// Study videos: the focus player. One YouTube video inside Plix with nothing around it (no comments, no feed, no
/// YouTube app chrome), and under it the study tools: playback controls, timestamped notes, the course it's for, a
/// bookmark and a focus timer. Portrait: the player edge to edge at 16:9 under the Plix app bar, the tools below.
/// Landscape: the player fills the screen on black.
///
/// It is YouTube's own player (privacy-enhanced youtube-nocookie.com), untouched: its ads, logo, title bar and controls
/// all stay. Our controls drive it only through the IFrame Player API (playVideo, pauseVideo, seekTo, setPlaybackRate).
class FocusPlayerScreen extends StatefulWidget {
  const FocusPlayerScreen({super.key, required this.link, this.title});

  final YoutubeLink link;

  /// A title already known (e.g. from the saved-videos list). Null = ask oEmbed.
  final String? title;

  /// `/video?v=<id>&t=<seconds>&title=<title>`
  static String location(YoutubeLink link, {String? title}) => Uri(
        path: R.video,
        queryParameters: {
          'v': link.id,
          if (link.start > 0) 't': '${link.start}',
          if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        },
      ).toString();

  /// The route's builder. A bad or missing id shows the not-a-video state (the screen checks it), not a crash.
  static Widget fromState(GoRouterState state) {
    final q = state.uri.queryParameters;
    final start = int.tryParse(q['t'] ?? '') ?? 0;
    return FocusPlayerScreen(link: YoutubeLink(q['v'] ?? '', start: start < 0 ? 0 : start), title: q['title']);
  }

  @override
  State<FocusPlayerScreen> createState() => _FocusPlayerScreenState();
}

/// Who we are to YouTube. Its Required Minimum Functionality asks every embed to send an HTTP Referer, and a WebView app
/// to make it "an HTTPS URL whose domain is your app ID". Two documented ways, both used here:
///  * our own IFrame API page, loaded with this as its base URL (iOS loadHTMLString:baseURL:, Android
///    loadDataWithBaseURL): the page's origin, so the player iframe is requested with this Referer and `origin` matches;
///  * if that page is refused (152/153) or never gets ready, the embed URL itself via loadRequest with this Referer header.
const String videoReferer = 'https://app.useplix.plix';

enum _Phase { loading, ready, failed }

/// How the player is loaded: our IFrame API page (preferred: the documented API drives our controls), or the embed page
/// straight from YouTube (fallback: our controls use the page's standard HTML5 <video>).
enum _Mode { host, embed }

class _FocusPlayerScreenState extends State<FocusPlayerScreen> implements VideoControls {
  static final RegExp _validId = RegExp(r'^[A-Za-z0-9_-]{11}$');

  final GlobalKey _playerKey = GlobalKey(debugLabel: 'focus-player');
  WebViewController? _web;
  _Phase _phase = _Phase.loading;
  _Mode _mode = _Mode.host;
  String? _error; // the IFrame API error code, 'net' or 'embed'
  Timer? _reveal;

  @override
  final ValueNotifier<PlayerStatus> status = ValueNotifier(const PlayerStatus());

  String? _title;
  String? _author;
  bool _metaLoading = true;

  // Focus timer: a countdown in the app bar; the tools dim while it runs.
  static const _focusLength = Duration(minutes: 25);
  DateTime? _focusEnds;
  Timer? _focusTick;

  Orientation? _orientation;

  bool get _validLink => _validId.hasMatch(widget.link.id);
  String get _id => widget.link.id;

  void _log(String line) {
    if (kDebugMode) debugPrint('video $line');
    annotateLog('video $line');
  }

  @override
  void initState() {
    super.initState();
    Sideways.allow(); // sideways allowed while reading/watching
    _title = widget.title;
    if (!_validLink) {
      _phase = _Phase.failed;
      _error = '2';
      _metaLoading = false;
      return;
    }
    _web = _buildController();
    _load(_Mode.host, first: true);
    _loadMeta();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final o = MediaQuery.orientationOf(context);
    if (o == _orientation) return;
    _orientation = o;
    // Landscape is the fullscreen player: hide the status and home bars; back to normal in portrait.
    SystemChrome.setEnabledSystemUIMode(o == Orientation.landscape ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    Sideways.release();
    _reveal?.cancel();
    _focusTick?.cancel();
    status.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge); // never leave the status bar hidden
    super.dispose();
  }

  WebViewController _buildController() {
    final PlatformWebViewControllerCreationParams params = WebViewPlatform.instance is WebKitWebViewPlatform
        // iPhone: play inside the page (playsinline), not straight into the system player; the user tapped to watch, so
        // the video may start without a second tap.
        ? WebKitWebViewControllerCreationParams(allowsInlineMediaPlayback: true, mediaTypesRequiringUserAction: const {})
        : const PlatformWebViewControllerCreationParams();
    return WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel('Plix', onMessageReceived: (m) => _onPlayerMessage(m.message))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigation,
          onPageStarted: (url) => _log('page start ${videoNavLogUrl(url)}'),
          onPageFinished: (url) {
            _log('page done ${videoNavLogUrl(url)}');
            // The embed page straight from YouTube: add the small bridge that reports its <video> to us.
            if (_mode == _Mode.embed && url.contains('/embed/')) _web?.runJavaScript(_embedBridgeJs).catchError((_) {});
          },
          onHttpError: (e) => _log('http ${e.response?.statusCode} ${videoNavLogUrl(e.request?.uri.toString() ?? '')}'),
          onWebResourceError: (e) {
            _log('web error ${e.errorCode} ${e.errorType?.name ?? ''} main=${e.isForMainFrame} ${e.description} '
                '${videoNavLogUrl(e.url ?? '')}');
            if (e.isForMainFrame ?? false) _fail('net');
          },
        ),
      );
  }

  /// Every navigation, logged with what we did. Nothing leaves Plix on its own: see [videoNavDecision].
  NavigationDecision _onNavigation(NavigationRequest request) {
    final d = videoNavDecision(request.url, isMainFrame: request.isMainFrame, videoId: _id, referer: videoReferer);
    final where = videoNavLogUrl(request.url);
    // Sub-frame loads are the player's own business; log the main frame and the player frame, not every ad frame.
    if (request.isMainFrame || request.url.contains('/embed/')) {
      _log('nav ${d.name} ${request.isMainFrame ? 'main' : 'sub'} $where');
    }
    switch (d) {
      case VideoNav.allow:
        return NavigationDecision.navigate;
      case VideoNav.stay:
        // "Watch on YouTube" or the title for this same video: it can play right here, so it does.
        if (_phase == _Phase.ready) play();
        return NavigationDecision.prevent;
      case VideoNav.openInPlix:
        final link = YoutubeLink.parse(request.url);
        if (link != null && mounted) context.push(FocusPlayerScreen.location(link));
        return NavigationDecision.prevent;
      case VideoNav.external:
        final uri = Uri.tryParse(request.url);
        if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
        return NavigationDecision.prevent;
    }
  }

  void _load(_Mode mode, {bool first = false}) {
    void apply() {
      _mode = mode;
      _phase = _Phase.loading;
      _error = null;
    }

    first ? apply() : setState(apply);
    status.value = const PlayerStatus();
    _reveal?.cancel();
    _reveal = Timer(const Duration(seconds: 10), _onSlow);
    if (mode == _Mode.host) {
      _log('load host $_id base=$videoReferer/');
      _web!.loadHtmlString(_playerHtml(widget.link), baseUrl: '$videoReferer/');
    } else {
      final url = embedUrl(widget.link);
      _log('load embed ${videoNavLogUrl(url)} referer=$videoReferer/');
      _web!.loadRequest(Uri.parse(url), headers: const {'Referer': '$videoReferer/'});
    }
  }

  /// No "ready" in 10 s. Our page: try the embed page instead of showing a black box. The embed page: show whatever
  /// YouTube is showing (its own UI says what's wrong).
  void _onSlow() {
    if (!mounted || _phase != _Phase.loading) return;
    if (_mode == _Mode.host) {
      _log('host page not ready after 10s: trying the embed page');
      _load(_Mode.embed);
    } else {
      _log('embed page not ready after 10s: revealing it');
      setState(() => _phase = _Phase.ready);
    }
  }

  void _onPlayerMessage(String m) {
    if (!mounted) return;
    if (m.startsWith('time:')) {
      final parts = m.substring(5).split(':');
      final t = double.tryParse(parts.first) ?? status.value.time;
      final d = parts.length > 1 ? double.tryParse(parts[1]) ?? status.value.duration : status.value.duration;
      status.value = status.value.copyWith(time: t, duration: d);
      return;
    }
    if (m.startsWith('log:')) return _log(m.substring(4));
    if (m == 'api') return _log('iframe api loaded');
    if (m == 'ready') {
      _log('ready (${_mode.name})');
      _reveal?.cancel();
      setState(() => _phase = _Phase.ready);
      status.value = status.value.copyWith(ready: true);
    } else if (m.startsWith('state:')) {
      final s = int.tryParse(m.substring(6));
      _log('state $s ${_stateName(s)}');
      // 1 playing, 3 buffering: the button shows pause. 2 paused, 0 ended, 5 cued, -1 unstarted: play.
      status.value = status.value.copyWith(playing: s == 1 || s == 3);
    } else if (m.startsWith('rate:')) {
      final r = double.tryParse(m.substring(5));
      _log('rate $r');
      if (r != null) status.value = status.value.copyWith(rate: r);
    } else if (m.startsWith('error:')) {
      final code = m.substring(6);
      _log('error $code (${_mode.name})');
      // Embed refused by referrer/config (152/153) on our page: the embed page with a Referer header is the other
      // documented way in. 101/150 is the owner's choice: no point trying again.
      if (_mode == _Mode.host && (code == '152' || code == '153')) {
        _log('trying the embed page after $code');
        _load(_Mode.embed);
        return;
      }
      _fail(code);
    }
  }

  static String _stateName(int? s) => switch (s) {
        -1 => 'unstarted',
        0 => 'ended',
        1 => 'playing',
        2 => 'paused',
        3 => 'buffering',
        5 => 'cued',
        _ => '?',
      };

  void _fail(String code) {
    if (!mounted) return;
    _reveal?.cancel();
    setState(() {
      _phase = _Phase.failed;
      _error = code;
    });
    status.value = status.value.copyWith(ready: false, playing: false);
  }

  // ---- VideoControls: our buttons, through the page's `plix` bridge (IFrame API, or <video> on the embed page) ----

  Future<void> _js(String call) async {
    if (_web == null || _phase != _Phase.ready) return;
    try {
      await _web!.runJavaScript('window.plix&&plix.$call');
    } catch (e) {
      _log('js $call failed: $e');
    }
  }

  @override
  void play() => _js('play()');

  @override
  void pause() => _js('pause()');

  @override
  void togglePlay() {
    // Optimistic: the button answers at once; the player's state message corrects it.
    status.value = status.value.copyWith(playing: !status.value.playing);
    _js('toggle()');
  }

  @override
  void seekBy(int seconds) {
    final s = status.value;
    final t = (s.time + seconds).clamp(0.0, s.duration > 1 ? s.duration - 1 : double.infinity);
    status.value = s.copyWith(time: t);
    _js('seekBy($seconds)');
  }

  @override
  void seekTo(int seconds) {
    status.value = status.value.copyWith(time: seconds.toDouble());
    _js('seekTo($seconds)');
  }

  @override
  void setRate(double rate) {
    status.value = status.value.copyWith(rate: rate);
    _js('rate($rate)');
  }

  @override
  Future<int> currentTime() async {
    if (_web != null && _phase == _Phase.ready) {
      try {
        final r = await _web!.runJavaScriptReturningResult('window.plix?plix.time():-1');
        final t = double.tryParse(r.toString().replaceAll('"', ''));
        if (t != null && t >= 0) return t.floor();
      } catch (e) {
        _log('time read failed: $e');
      }
    }
    return status.value.time.floor();
  }

  // ---- Focus timer ----

  void _toggleFocus() {
    if (_focusEnds != null) return _endFocus(finished: false);
    plixHaptic(PlixHaptic.light);
    setState(() => _focusEnds = DateTime.now().add(_focusLength));
    _focusTick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_focusLeft <= Duration.zero) return _endFocus(finished: true);
      setState(() {});
    });
  }

  Duration get _focusLeft => _focusEnds == null ? Duration.zero : _focusEnds!.difference(DateTime.now());

  void _endFocus({required bool finished}) {
    _focusTick?.cancel();
    _focusTick = null;
    if (!mounted) return;
    setState(() => _focusEnds = null);
    if (finished) {
      plixHaptic(PlixHaptic.lightDouble);
      showPlixSnack(context, 'Nice focus. Take 5.');
    }
  }

  String get _focusClock {
    final left = _focusLeft.isNegative ? Duration.zero : _focusLeft;
    return formatVideoTime((left.inMilliseconds / 1000).ceil());
  }

  /// Title and channel from YouTube's oEmbed (no API key). Falls back to "YouTube video" with no channel.
  Future<void> _loadMeta() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final url = Uri.https('www.youtube.com', '/oembed', {'url': widget.link.watchUrl, 'format': 'json'});
      final req = await client.getUrl(url).timeout(const Duration(seconds: 8));
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final body = jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
        final title = (body['title'] as String?)?.trim();
        final author = (body['author_name'] as String?)?.trim();
        if (mounted) {
          setState(() {
            if (title != null && title.isNotEmpty) _title = title;
            if (author != null && author.isNotEmpty) _author = author;
          });
        }
      } else {
        // 401/403 here usually means the owner turned embedding off; 404 a private or removed video.
        _log('oembed ${res.statusCode}');
      }
    } catch (_) {
      // Offline, private or removed: the fallback title stands and the player says what's wrong.
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _metaLoading = false);
    }
  }

  void _openInYoutube() {
    _log('open in youtube (user tap)');
    launchUrl(Uri.parse(widget.link.watchUrl), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    // The same element in both orientations, so turning the phone doesn't reload the video.
    final player = KeyedSubtree(key: _playerKey, child: _player(context));
    final focusing = _focusEnds != null;
    return Scaffold(
      backgroundColor: landscape ? Colors.black : px.background,
      appBar: landscape
          ? null
          : PlixAppBar(
              title: focusing ? 'Focus $_focusClock' : '',
              onBack: () => context.pop(),
              actions: [
                if (focusing) PlixAppBarAction(icon: PlixIcons.close, label: 'End focus', onPressed: _toggleFocus),
              ],
            ),
      body: landscape ? _landscape(context, player) : _portrait(context, player),
    );
  }

  Widget _portrait(BuildContext context, Widget player) {
    final px = PlixTheme.of(context);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + PlixSpace.s8),
      children: [
        AspectRatio(aspectRatio: 16 / 9, child: player),
        Padding(
          padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s5, PlixSpace.insetScreen, 0),
          child: _title == null && _metaLoading
              ? Semantics(
                  label: 'Loading the title',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      PlixSkeleton(height: PlixSpace.s6, radius: PlixRadius.small),
                      SizedBox(height: PlixSpace.s3),
                      FractionallySizedBox(widthFactor: 0.4, child: PlixSkeleton(height: PlixSpace.s4, radius: PlixRadius.small)),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(_title ?? 'YouTube video', style: PlixType.titleLarge.copyWith(color: px.ink)),
                    ),
                    if (_author != null) ...[
                      const SizedBox(height: PlixSpace.s2),
                      Text(_author!, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
                    ],
                  ],
                ),
        ),
        if (_validLink)
          VideoStudyPanel(
            videoId: _id,
            title: _title,
            author: _author,
            controls: this,
            focusing: _focusEnds != null,
            onFocus: _toggleFocus,
          ),
      ],
    );
  }

  Widget _landscape(BuildContext context, Widget player) {
    return LayoutBuilder(
      builder: (context, c) {
        final videoWidth = (c.maxHeight * 16 / 9).clamp(0.0, c.maxWidth);
        final pillar = (c.maxWidth - videoWidth) / 2;
        return Stack(
          children: [
            Center(child: SizedBox(width: videoWidth, height: videoWidth * 9 / 16, child: player)),
            // Back sits in the black pillar beside the video, never over the player (its title bar and logo stay clear).
            // At the pillar's top: the notch is mid-side. A screen with no pillar rotates back to portrait for the bar.
            if (pillar >= PlixC.hitAreaMin)
              Positioned(
                top: PlixSpace.s3,
                left: (pillar - PlixC.hitAreaMin) / 2,
                child: IconButton(
                  tooltip: 'Back',
                  onPressed: () => context.pop(),
                  icon: Icon(PlixIcons.back, color: PlixPalette.neutral0, size: PlixC.appBarIconSize),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _player(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final fade = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_web != null) WebViewWidget(controller: _web!),
          // Black over the page until the player is ready, so there's no white flash or half-drawn frame.
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _phase == _Phase.loading ? 1 : 0,
              duration: fade.duration,
              curve: fade.curve,
              child: const ColoredBox(
                color: Colors.black,
                child: Center(
                  child: DownloadLogo(progress: 0, size: 56), // the Plix logo, filling, while the player starts
                ),
              ),
            ),
          ),
          if (_phase == _Phase.failed) _failure(context),
        ],
      ),
    );
  }

  /// IFrame API errors: 2 bad id, 5 HTML5 player, 100 not found or private, 101/150 owner allows YouTube only,
  /// 152/153 embed refused (player configuration / referrer); 'embed' YouTube's own error screen on the embed page;
  /// 'net' the page didn't load.
  Widget _failure(BuildContext context) {
    final (String headline, String? body, bool retry, bool youtube) = switch (_error) {
      '2' => ('That link isn’t a video.', 'Check the link, then try again.', false, false),
      '100' => ('This video isn’t available.', 'It may be private or removed.', false, false),
      '101' || '150' => ('This video only plays on YouTube.', 'Its owner turned off playing it in other apps.', false, true),
      '152' || '153' => ('This video won’t play here.', 'YouTube didn’t let Plix play it. You can still watch it there.', true, true),
      'net' => ('The video didn’t load.', 'Check your connection, then try again.', true, false),
      _ => ('The video didn’t load.', null, true, true),
    };
    const fg = PlixPalette.neutral0;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(PlixSpace.s5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(headline, textAlign: TextAlign.center, style: PlixType.titleMedium.copyWith(color: fg)),
              ),
              if (body != null) ...[
                const SizedBox(height: PlixSpace.s2),
                Text(body, textAlign: TextAlign.center, style: PlixType.bodyMedium.copyWith(color: fg.withValues(alpha: 0.72))),
              ],
              if (retry || youtube) ...[
                const SizedBox(height: PlixSpace.s4),
                Wrap(
                  spacing: PlixSpace.s3,
                  runSpacing: PlixSpace.s3,
                  alignment: WrapAlignment.center,
                  children: [
                    if (retry)
                      PlixQuietButton(icon: PlixIcons.refresh, label: 'Try again', onTap: _web == null ? null : () => _load(_Mode.host)),
                    if (youtube)
                      PlixQuietButton(icon: PhosphorIconsRegular.arrowSquareOut, label: 'Open in YouTube', onTap: _openInYoutube),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The embed page, for the fallback load: privacy-enhanced host, inline, same-channel suggestions, the JS API on, our
/// origin, and autoplay (the student already tapped to watch).
String embedUrl(YoutubeLink link) => Uri.https('www.youtube-nocookie.com', '/embed/${link.id}', {
      'playsinline': '1',
      'rel': '0',
      'enablejsapi': '1',
      'autoplay': '1',
      'origin': videoReferer,
      'widget_referrer': '$videoReferer/',
      if (link.start > 0) 'start': '${link.start}',
    }).toString();

/// YouTube's IFrame Player API, as documented: host youtube-nocookie.com, playsinline, rel=0, the start time and our
/// origin. Nothing else: no DOM edits, no CSS into the player, no ad or branding changes. The id is already checked to be
/// 11 [A-Za-z0-9_-] characters, so it's safe to write into the page.
///
/// `plix` is the bridge our buttons call; every player event goes back over the `Plix` channel so the phone log shows
/// what the player did ('api', 'ready', 'state:N', 'rate:N', 'error:N', 'log:…', and 'time:T:D' once a second).
String _playerHtml(YoutubeLink link) => '''
<!doctype html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>html,body{margin:0;padding:0;height:100%;background:#000;overflow:hidden}#player{position:absolute;top:0;left:0;width:100%;height:100%}</style>
</head>
<body>
<div id="player"></div>
<script>
function post(m){try{Plix.postMessage(m)}catch(e){}}
window.onerror=function(msg,src,line){post('log:js error '+msg+' line '+line);};
post('log:page origin '+location.origin);
var P=null,lastT=-1;
window.plix={
  play:function(){if(P)P.playVideo();},
  pause:function(){if(P)P.pauseVideo();},
  toggle:function(){if(!P)return;var s=P.getPlayerState();if(s==1||s==3)P.pauseVideo();else P.playVideo();},
  seekBy:function(d){if(!P)return;var t=P.getCurrentTime()+d,D=P.getDuration();if(t<0)t=0;if(D>1&&t>D-1)t=D-1;P.seekTo(t,true);},
  seekTo:function(t){if(!P)return;P.seekTo(t,true);P.playVideo();},
  rate:function(r){if(P)P.setPlaybackRate(r);},
  time:function(){return P&&P.getCurrentTime?P.getCurrentTime():-1;}
};
var tag=document.createElement('script');
tag.src='https://www.youtube.com/iframe_api';
tag.onerror=function(){post('log:iframe_api script failed to load');post('error:net');};
document.head.appendChild(tag);
function onYouTubeIframeAPIReady(){
  post('api');
  P=new YT.Player('player',{
    host:'https://www.youtube-nocookie.com',
    videoId:'${link.id}',
    width:'100%',height:'100%',
    playerVars:{playsinline:1,rel:0,start:${link.start},origin:'$videoReferer',widget_referrer:'$videoReferer/'},
    events:{
      onReady:function(e){post('ready');e.target.playVideo();
        setInterval(function(){try{var t=P.getCurrentTime();if(t!==lastT){lastT=t;post('time:'+t.toFixed(1)+':'+(P.getDuration()||0));}}catch(x){}},1000);},
      onStateChange:function(e){post('state:'+e.data);},
      onPlaybackRateChange:function(e){post('rate:'+e.data);},
      onError:function(e){post('error:'+e.data);}
    }
  });
}
</script>
</body>
</html>
''';

/// Injected into the embed page (fallback load only). Reads and drives the page's standard HTML5 <video> (play, pause,
/// currentTime, playbackRate); it adds nothing to the page and changes none of YouTube's UI. Reports YouTube's own error
/// screen ("Error 153 …") so the phone log and our error state know.
const String _embedBridgeJs = r'''
(function(){
  if(window.plix)return;
  function post(m){try{Plix.postMessage(m)}catch(e){}}
  var v=null,lastT=-1,tries=0,seen=false;
  function vid(){if(!v||!v.isConnected)v=document.querySelector('video');return v;}
  window.plix={
    play:function(){var x=vid();if(x)x.play();},
    pause:function(){var x=vid();if(x)x.pause();},
    toggle:function(){var x=vid();if(!x)return;if(x.paused)x.play();else x.pause();},
    seekBy:function(d){var x=vid();if(!x)return;var D=x.duration||1e9;x.currentTime=Math.max(0,Math.min(D-1,x.currentTime+d));},
    seekTo:function(t){var x=vid();if(!x)return;x.currentTime=t;x.play();},
    rate:function(r){var x=vid();if(x)x.playbackRate=r;},
    time:function(){var x=vid();return x?x.currentTime:-1;}
  };
  post('log:embed bridge in, referrer '+(document.referrer||'(none)'));
  var poll=setInterval(function(){
    tries++;
    var err=document.querySelector('.ytp-error');
    if(err&&err.offsetWidth>0){
      var txt=(err.textContent||'').replace(/\s+/g,' ').trim();
      var m=txt.match(/\b(1\d\d|2|5)\b/);
      post('log:youtube error screen: '+txt.slice(0,140));
      post('error:'+(m?m[1]:'embed'));
      clearInterval(poll);return;
    }
    var x=vid();
    if(x&&!x.__plix){
      x.__plix=1;
      if(!seen){seen=true;post('ready');}
      x.addEventListener('playing',function(){post('state:1');});
      x.addEventListener('pause',function(){post('state:2');});
      x.addEventListener('ended',function(){post('state:0');});
      x.addEventListener('waiting',function(){post('state:3');});
      x.addEventListener('ratechange',function(){post('rate:'+x.playbackRate);});
      if(!x.paused)post('state:1');
    }
    if(x){var t=x.currentTime;if(t!==lastT){lastT=t;post('time:'+t.toFixed(1)+':'+(x.duration||0));}}
    if(!x&&tries==10)post('log:embed page has no video element after 10s');
  },1000);
})();
''';

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../core/services/slides_pdf.dart';
import '../../../core/services/video_playback.dart';
import '../../../core/session.dart';
import '../../../data/models/models.dart';
import '../../../ui/plix_art.dart';
import '../../../ui/plix_snack.dart';
import '../../../ui/press_scale.dart';
import '../../library/widgets/library_menu.dart';
import 'card_page_thumb.dart' show CourseCover;
import 'plix_material_card.dart' show ResourceBookmarkButton;
import 'slides_pdf_sheet.dart';

/// A course's videos as a lecture series (Mikky's pick, 2026-12-01: 09_Launch/picks/video-cards.html, "B · Playlist"):
/// the first is the "Up next" hero (cover, title, the one Orchid Play button, "01 of 05 · size"), the rest are numbered
/// rows (02, 03…) with a small square cover, title and size. A tap plays it full screen ([VideoPlayback]); the row just
/// played shows Orchid bars in place of its number. A long press, or the row's ⋮, opens its page (S32).
///
/// No duration anywhere: we don't have it. No poster frames yet either, so every cover is designed ([VideoCover]).
class VideoPlaylist extends StatelessWidget {
  const VideoPlaylist({super.key, required this.videos, required this.onDetails, this.session});

  final List<PlixResource> videos;
  final ValueChanged<PlixResource> onDetails;
  final AppSession? session;

  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) return const SizedBox.shrink();
    final px = PlixTheme.of(context);
    final n = videos.length;
    final head = PlixType.labelLarge.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    return ValueListenableBuilder<String?>(
      valueListenable: VideoNames.nowPlaying,
      builder: (context, playing, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Hero(video: videos.first, siblings: videos, total: n, session: session, onDetails: onDetails),
          if (n > 1) ...[
            const SizedBox(height: PlixSpace.s6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s3, vertical: PlixSpace.s2),
              child: Row(
                children: [
                  Expanded(child: Semantics(header: true, child: Text('Playlist', style: head))),
                  Text('${PlixFormat.countNoun(n, 'video', 'videos')} · ${VideoNames.totalSize(videos)}', style: head),
                ],
              ),
            ),
            for (var i = 1; i < n; i++) ...[
              if (i > 1) Divider(height: 0.5, thickness: 0.5, color: px.line),
              _Row(video: videos[i], number: i + 1, current: playing == videos[i].id, onDetails: onDetails, session: session),
            ],
          ],
        ],
      ),
    );
  }
}

/// What a video is called on screen, and the one word its cover carries.
abstract final class VideoNames {
  /// The video last played from a card, hero or row: its row shows the Orchid bars while the player is open and after.
  static final ValueNotifier<String?> nowPlaying = ValueNotifier(null);

  /// Plays [r] full screen and marks it as the one playing; tells the student when it couldn't.
  static Future<void> play(BuildContext context, PlixResource r) async {
    HapticFeedback.selectionClick();
    nowPlaying.value = r.id;
    final ok = await VideoPlayback.play(r);
    if (!ok) {
      if (nowPlaying.value == r.id) nowPlaying.value = null;
      if (context.mounted) showPlixSnack(context, 'This video didn’t play. Check your connection, then try again.');
    }
  }

  /// "MOB 401: Gene Targeting" → "Gene Targeting" when the prefix is the video's own course code (display only; the
  /// row keeps its real title). Any other title is left as it is.
  static String title(PlixResource r) {
    final t = r.title.trim();
    final prefix = _codePrefix(r.courseCode);
    if (prefix == null) return t;
    final m = prefix.firstMatch(t);
    if (m == null) return t;
    final rest = t.substring(m.end).trim();
    return rest.isEmpty ? t : rest;
  }

  /// "MOB 401", "MOB401", "mob-401" at the start, then an optional ":", "-", "–", "|" or ".".
  static RegExp? _codePrefix(String code) {
    final m = RegExp(r'^\s*([A-Za-z]+)\s*[-]?\s*(\d+[A-Za-z]?)\s*$').firstMatch(code);
    if (m == null) return null;
    return RegExp('^\\s*${RegExp.escape(m.group(1)!)}\\s*[-]?\\s*${RegExp.escape(m.group(2)!)}\\b\\s*[:\\-–—|.]?\\s*', caseSensitive: false);
  }

  static const Set<String> _plain = {
    'the', 'and', 'for', 'with', 'from', 'into', 'onto', 'its', 'their', 'your', 'our', 'this', 'that', 'these', 'those', 'what',
    'why', 'how', 'when', 'where', 'which', 'who', 'about', 'using', 'use', 'via', 'versus', 'between', 'part', 'parts', 'lecture',
    'lectures', 'video', 'videos', 'class', 'classes', 'lesson', 'lessons', 'week', 'weeks', 'chapter', 'module', 'unit', 'units',
    'topic', 'topics', 'session', 'tutorial', 'tutorials', 'intro', 'introduction', 'introductory', 'basics', 'basic', 'overview',
    'review', 'revision', 'notes', 'course', 'full', 'complete', 'explained', 'recorded', 'recording', 'final', 'level', 'semester',
    'first', 'second', 'third', 'fourth', 'fifth', 'some', 'other', 'more', 'also', 'than', 'then', 'there', 'here', 'are', 'was',
    'were', 'has', 'have', 'been', 'being', 'over', 'under', 'upon', 'within', 'without',
  };

  /// The cover's one word, taken from the title, never made up: of its words (the course prefix gone, plain words like
  /// "the", "lecture" or "basics" skipped), the one the fewest [siblings] share, then the longest, then the first.
  /// "Gene Knockout Gene Knockdown And Gene Knockin" next to other "Gene …" videos gives "Knockdown". Nothing usable
  /// in the title: the course code.
  static String topicWord(PlixResource r, {Iterable<PlixResource> siblings = const []}) {
    final words = _words(title(r), r.courseCode);
    if (words.isEmpty) return r.courseCode.trim();
    final others = [for (final s in siblings) if (s.id != r.id) _words(title(s), s.courseCode).map((w) => w.toLowerCase()).toSet()];
    String? best;
    var bestShared = 1 << 30;
    for (final w in words) {
      final key = w.toLowerCase();
      final shared = others.where((o) => o.contains(key)).length;
      if (shared < bestShared || (shared == bestShared && w.length > best!.length)) {
        best = w;
        bestShared = shared;
      }
    }
    final w = best!;
    return w == w.toUpperCase() ? w : w[0].toUpperCase() + w.substring(1);
  }

  static List<String> _words(String text, String code) {
    final letters = RegExp(r'^\s*([A-Za-z]+)').firstMatch(code)?.group(1)?.toLowerCase();
    return [
      for (final m in RegExp(r"[A-Za-z][A-Za-z'’]*").allMatches(text))
        if (_keep(m.group(0)!.replaceAll(RegExp(r"['’]s?$"), ''), letters)) m.group(0)!.replaceAll(RegExp(r"['’]s?$"), ''),
    ];
  }

  static bool _keep(String w, String? codeLetters) {
    if (w.isEmpty) return false;
    final lower = w.toLowerCase();
    if (lower == codeLetters || _plain.contains(lower)) return false;
    // an acronym ("DNA", "PCR") counts from two letters; any other word from four
    if (w.length >= 2 && w == w.toUpperCase()) return true;
    return w.length >= 4;
  }

  /// "169 MB" for a playlist; "1.2 GB" past a gigabyte.
  static String totalSize(Iterable<PlixResource> videos) {
    final mb = videos.fold<double>(0, (a, r) => a + r.mb);
    return mb >= 1024 ? '${(mb / 1024).toStringAsFixed(1)} GB' : '${mb.round()} MB';
  }

  /// "05", "12", "120": playlist numbers.
  static String number(int n) => n.toString().padLeft(2, '0');
}

/// A designed video cover, for when there's no poster frame (all of them, for now): the course's tint (the same Tag
/// colour as its document covers, [CourseCover.tintFor]) washed toward a neighbouring tint, the course's subject sticker,
/// and on the large cover the course code small and one big topic word ([VideoNames.topicWord]).
///
/// [poster], once the server makes poster frames, replaces the designed face (blurred behind, sharp on top).
class VideoCover extends StatelessWidget {
  const VideoCover({super.key, required this.code, this.word, this.index = 0, this.small = false, this.poster});

  final String code;

  /// The big topic word; the small cover has none.
  final String? word;

  /// Its place in the list: shifts the highlight so neighbouring covers don't look stamped.
  final int index;

  /// The playlist row's 56 dp square: sticker only, no code or word.
  final bool small;
  final ImageProvider? poster;

  static const List<double> _glow = [1, 0.7, 0.4, 0.85, 0.55];

  static const List<PlixTagColor> _light = [
    PlixTagColors.aqua, PlixTagColors.sky, PlixTagColors.iris, PlixTagColors.butter,
    PlixTagColors.apricot, PlixTagColors.coral, PlixTagColors.sand,
  ];

  static PlixTagColor _cycle(PlixTagColor start, int index) {
    final at = _light.indexWhere((t) => t.id == start.id);
    return _light[((at < 0 ? 0 : at) + index) % _light.length];
  }

  /// The second tint the cover washes toward, a neighbour of the subject's own.
  static PlixTagColor secondTint(PlixTagColor t) => switch (t.id) {
        'aqua' => PlixTagColors.sky,
        'sky' => PlixTagColors.iris,
        'iris' => PlixTagColors.sky,
        'butter' => PlixTagColors.apricot,
        'apricot' => PlixTagColors.coral,
        'coral' => PlixTagColors.apricot,
        'sand' => PlixTagColors.butter,
        _ => PlixTagColors.sky,
      };

  /// The course's sticker as a [PlixArt] id ("subjects/microbiology"), as its course tile has it.
  static String stickerId(String code) {
    final a = PlixCatalogueCourse.stickerFor(code);
    final i = a.indexOf('illustrations/');
    if (i < 0 || !a.endsWith('.svg')) return 'books-shelf-sticker';
    return a.substring(i + 'illustrations/'.length, a.length - 4);
  }

  @override
  Widget build(BuildContext context) {
    final night = Theme.of(context).brightness == Brightness.dark;
    // each video its own colour (Mikky, 2026-12-01: "all videos should not carry the same colour"): the first keeps
    // the course's tint, the next ones step through the light Tag colours from there
    final tint = _cycle(CourseCover.tintFor(code), index);
    final tint2 = secondTint(tint);
    // Day: the Tag colours themselves. Night: each pulled most of the way to near-black, so it doesn't glare.
    final Color base = night ? Color.lerp(PlixPalette.neutral900, tint.bg, 0.40)! : tint.bg;
    final Color wash = night ? Color.lerp(PlixPalette.neutral900, tint2.bg, 0.34)! : tint2.bg;
    final Color ink = night ? PlixPalette.neutral0 : tint.on;
    final Color muted = ink.withValues(alpha: night ? 0.66 : 0.62);
    final double gx = _glow[index % _glow.length] * 2 - 1;
    final poster = this.poster;
    return LayoutBuilder(builder: (context, box) {
      final double w = box.maxWidth;
      final Widget face;
      if (poster != null) {
        face = Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: Color(0xFF121014)),
          Transform.scale(
            scale: 1.4,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix([0.42, 0, 0, 0, 0, 0, 0.42, 0, 0, 0, 0, 0, 0.42, 0, 0, 0, 0, 0, 1, 0]),
                child: Image(image: poster, fit: BoxFit.cover),
              ),
            ),
          ),
          Image(image: poster, fit: small ? BoxFit.cover : BoxFit.contain),
        ]);
      } else {
        final double sticker = small ? PlixSpace.s10 + PlixSpace.s3 : w * 0.266;
        face = Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            ColoredBox(color: base),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.bottomLeft,
                  radius: 1.1,
                  colors: [wash, wash.withValues(alpha: 0)],
                  stops: const [0, 0.72],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(gx, -1),
                  radius: 1.1,
                  colors: [PlixPalette.neutral0.withValues(alpha: night ? 0.10 : 0.46), PlixPalette.neutral0.withValues(alpha: 0)],
                  stops: const [0, 0.62],
                ),
              ),
            ),
            if (small)
              Positioned(
                right: -PlixSpace.s4 - PlixSpace.s1,
                bottom: -PlixSpace.s4 - PlixSpace.s1,
                width: sticker,
                height: sticker,
                child: Opacity(opacity: 0.95, child: Transform.rotate(angle: -12 * math.pi / 180, child: PlixArt(stickerId(code)))),
              )
            else ...[
              Positioned(
                right: w * 0.035,
                top: PlixSpace.s4,
                width: sticker,
                height: sticker,
                child: Transform.rotate(angle: -8 * math.pi / 180, child: PlixArt(stickerId(code))),
              ),
              Positioned(
                left: PlixSpace.s6 - PlixSpace.s1,
                top: PlixSpace.s5,
                child: Text(code.trim(), style: PlixType.labelSmall.copyWith(color: muted, fontWeight: FontWeight.w700, fontFeatures: PlixType.tabular)),
              ),
              if (word case final word? when word.isNotEmpty)
                Positioned(
                  left: PlixSpace.s6 - PlixSpace.s1,
                  right: PlixSpace.s6 - PlixSpace.s1,
                  bottom: PlixSpace.s5,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.bottomStart,
                    child: Text(
                      word,
                      maxLines: 1,
                      softWrap: false,
                      style: PlixType.headlineLarge.copyWith(color: ink, fontWeight: FontWeight.w800, height: 0.95, letterSpacing: -0.7),
                    ),
                  ),
                ),
            ],
          ],
        );
      }
      return ExcludeSemantics(
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            // a hairline keeps the cover's edge off the card in both themes
            border: Border.all(color: (night ? PlixPalette.neutral0 : PlixPalette.neutral900).withValues(alpha: 0.08), width: 0.5),
            borderRadius: BorderRadius.circular(small ? PlixRadius.field : PlixRadius.control),
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(small ? PlixRadius.field : PlixRadius.control), child: face),
        ),
      );
    });
  }
}

/// A video's square cover with the small glass play mark: the playlist row's and the "All" list's thumbnail.
class VideoThumb extends StatelessWidget {
  const VideoThumb({super.key, required this.resource, this.index = 0, this.size = PlixSpace.s12, this.poster});

  final PlixResource resource;
  final int index;
  final double size;
  final ImageProvider? poster;

  @override
  Widget build(BuildContext context) {
    const double mark = PlixSpace.s8;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned.fill(child: VideoCover(code: resource.courseCode, index: index, small: true, poster: poster)),
          // top-left on a designed cover (clear of the sticker); centred on a poster
          Positioned(
            left: poster == null ? PlixSpace.s4 : (size - mark) / 2,
            top: poster == null ? PlixSpace.s4 : (size - mark) / 2,
            child: const _GlassPlay(size: mark, glyph: PlixIcon.sm - PlixSpace.s2 - 1, alpha: 0.7),
          ),
        ],
      ),
    );
  }
}

/// The frosted white play button: on a cover it reads as glass, the triangle near-black.
class _GlassPlay extends StatelessWidget {
  const _GlassPlay({required this.size, required this.glyph, this.alpha = 0.62, this.blur = false});

  final double size;
  final double glyph;
  final double alpha;

  /// Blur what's behind: only worth it over a poster (a flat tint looks the same).
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final Widget button = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: PlixPalette.neutral0.withValues(alpha: alpha),
        border: Border.all(color: PlixPalette.neutral0.withValues(alpha: 0.7), width: 0.5),
        boxShadow: [BoxShadow(color: PlixPalette.neutral900.withValues(alpha: 0.15), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      // the triangle sits a hair right of centre, so it looks centred
      child: Padding(
        padding: EdgeInsets.only(left: glyph * 0.12),
        child: Icon(PhosphorIconsFill.play, size: glyph, color: PlixPalette.neutral900),
      ),
    );
    if (!blur) return button;
    return ClipOval(child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14), child: button));
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.video, required this.siblings, required this.total, required this.onDetails, this.session});

  final PlixResource video;
  final List<PlixResource> siblings;
  final int total;
  final ValueChanged<PlixResource> onDetails;
  final AppSession? session;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final name = VideoNames.title(video);
    const ImageProvider? poster = null; // no poster frames on the server yet
    final upNext = Container(
      padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s4 + 1, vertical: PlixSpace.s2),
      decoration: BoxDecoration(color: PlixPalette.neutral900.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(PlixRadius.full)),
      child: Text('Up next', style: PlixType.labelSmall.copyWith(color: PlixPalette.neutral0, fontWeight: FontWeight.w700)),
    );
    return Semantics(
      onLongPress: () => onDetails(video),
      onLongPressHint: 'Details and download',
      child: PressScale(
        onTap: () => VideoNames.play(context, video),
        onLongPress: () => onDetails(video),
        semanticLabel: 'Up next. Play $name. Video, ${video.formattedSize}, shared by ${video.by.handle}',
        child: Container(
          padding: const EdgeInsets.fromLTRB(PlixSpace.s4, PlixSpace.s4, PlixSpace.s4, PlixSpace.s5),
          decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.moment)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    VideoCover(code: video.courseCode, word: VideoNames.topicWord(video, siblings: siblings), poster: poster),
                    // On a designed cover the Orchid Play below is the one play; over a poster the glass button shows too.
                    if (poster != null) const Center(child: _GlassPlay(size: PlixSpace.s12 - PlixSpace.s2, glyph: PlixIcon.md, blur: true)),
                    // bottom-right on a designed cover (the word holds the left); bottom-left over a poster
                    Positioned(
                      right: poster == null ? PlixSpace.s5 - PlixSpace.s1 : null,
                      left: poster == null ? null : PlixSpace.s5 - PlixSpace.s1,
                      bottom: PlixSpace.s5 - PlixSpace.s1,
                      child: upNext,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(PlixSpace.s3, PlixSpace.s5, PlixSpace.s3, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: PlixType.titleMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700, height: 1.3)),
                    const SizedBox(height: PlixSpace.s4),
                    Row(
                      children: [
                        // the one Orchid button on the screen; the whole card is its target
                        Container(
                          padding: const EdgeInsets.fromLTRB(PlixSpace.s5 + 1, PlixSpace.s4 + 1, PlixSpace.s6, PlixSpace.s4 + 1),
                          decoration: BoxDecoration(color: px.brand, borderRadius: BorderRadius.circular(PlixRadius.full)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(PhosphorIconsFill.play, size: PlixIcon.sm, color: px.onBrand),
                              const SizedBox(width: PlixSpace.s3 + 1),
                              Text('Play', style: PlixType.labelLarge.copyWith(color: px.onBrand, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        const SizedBox(width: PlixSpace.s5 - PlixSpace.s1),
                        Expanded(
                          child: Text(
                            '01 of ${VideoNames.number(total)} · ${video.formattedSize}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                          ),
                        ),
                        if (session case final s?) ResourceBookmarkButton(session: s, resource: video),
                        if (session != null && SlidesPdf.supported) VideoMoreButton(video: video, session: session, onDetails: onDetails),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.video, required this.number, required this.current, required this.onDetails, this.session});

  final PlixResource video;
  final int number;
  final bool current;
  final ValueChanged<PlixResource> onDetails;
  final AppSession? session;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final name = VideoNames.title(video);
    final Color accent = current ? px.brand : px.inkMuted;
    return Semantics(
      selected: current,
      onLongPress: () => onDetails(video),
      onLongPressHint: 'Details and download',
      child: PressScale(
        onTap: () => VideoNames.play(context, video),
        onLongPress: () => onDetails(video),
        semanticLabel: '${current ? 'Playing. ' : ''}${VideoNames.number(number)}. Play $name. Video, ${video.formattedSize}, shared by ${video.by.handle}',
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s3, vertical: PlixSpace.s5 - PlixSpace.s1),
          child: Row(
            children: [
              SizedBox(
                width: PlixSpace.s8 + PlixSpace.s1,
                child: Center(
                  child: current
                      ? const PlayingBars()
                      : Text(VideoNames.number(number),
                          style: PlixType.labelLarge.copyWith(color: accent, fontWeight: FontWeight.w700, fontFeatures: PlixType.tabular)),
                ),
              ),
              const SizedBox(width: PlixSpace.s5),
              VideoThumb(resource: video, index: number - 1),
              const SizedBox(width: PlixSpace.s5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: PlixType.titleSmall.copyWith(color: current ? px.brand : px.ink, height: 1.28)),
                    const SizedBox(height: PlixSpace.s1 + 1),
                    Text('Video · ${video.formattedSize}', style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
                  ],
                ),
              ),
              // its page: download, bookmark, report; on iPhone a menu that also makes the slides PDF
              SizedBox(
                width: PlixSpace.s9,
                height: PlixSpace.touchTarget,
                child: VideoMoreButton(video: video, session: session, onDetails: onDetails),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A video's ⋮. On iPhone (with a session to save into) a menu: Make slides PDF, Details and download. Elsewhere it
/// opens the details page straight away, as before.
class VideoMoreButton extends StatelessWidget {
  const VideoMoreButton({super.key, required this.video, required this.onDetails, this.session});

  final PlixResource video;
  final ValueChanged<PlixResource> onDetails;
  final AppSession? session;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final s = session;
    if (s == null || !SlidesPdf.supported) {
      return IconButton(
        tooltip: 'Details',
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(overlayColor: Colors.transparent),
        onPressed: () => onDetails(video),
        icon: Icon(PhosphorIconsRegular.dotsThreeVertical, size: PlixIcon.md - 2, color: px.inkMuted),
      );
    }
    // the app's glass menu, like Scan and the document ⋮ (Mikky, 2026-12-01: "that drop-down is off")
    return LibraryMenuButton(
      tooltip: 'More for this video',
      icon: PhosphorIconsRegular.dotsThreeVertical,
      color: px.inkMuted,
      items: () => [
        LibraryMenuEntry(
          label: slidesPdfLabel,
          caption: 'Each slide becomes a page',
          icon: slidesPdfIcon,
          onSelected: () => showSlidesPdfSheet(context, session: s, video: video),
        ),
        LibraryMenuEntry(label: 'Details and download', caption: 'Size, bookmark, save offline', icon: PhosphorIconsRegular.info, onSelected: () => onDetails(video)),
      ],
    );
  }
}

/// Three Orchid bars rising and falling out of step: this one is playing (or just played). Still under reduced motion.
class PlayingBars extends StatefulWidget {
  const PlayingBars({super.key});

  @override
  State<PlayingBars> createState() => _PlayingBarsState();
}

class _PlayingBarsState extends State<PlayingBars> with SingleTickerProviderStateMixin {
  // one rise and fall is 1.8 s (0.9 s each way); the bars run 0.3 s apart
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brand = PlixTheme.of(context).brand;
    final still = MediaQuery.disableAnimationsOf(context);
    const double low = 3, high = 13;
    return ExcludeSemantics(
      child: SizedBox(
        height: high,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: PlixSpace.s1),
                Container(
                  width: 3,
                  height: still ? 9 : low + (high - low) * _level((_c.value + i / 6) % 1),
                  decoration: BoxDecoration(color: brand, borderRadius: BorderRadius.circular(PlixSpace.s1)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static double _level(double t) => Curves.easeInOut.transform(t < 0.5 ? t * 2 : 2 - t * 2);
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../router/sheet_page.dart';
import '../../ui/press_scale.dart';
import 'focus_player_screen.dart';
import 'video_study_store.dart';
import 'youtube_link.dart';

/// Library › Bookmarks: a "Videos" row at the top when the student has bookmarked any study videos (nothing otherwise).
/// Opens the list in a sheet; a video opens in the focus player.
///
/// [below] builds what sits under the row (the Bookmarks shelf) and is told whether there are videos: null while the
/// list is still loading, so the Bookmarks empty art doesn't flash in and out.
class SavedVideosRow extends StatefulWidget {
  const SavedVideosRow({super.key, this.below});

  final Widget Function(BuildContext context, bool? hasVideos)? below;

  @override
  State<SavedVideosRow> createState() => _SavedVideosRowState();
}

class _SavedVideosRowState extends State<SavedVideosRow> {
  List<SavedVideo> _videos = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final v = await VideoStudyStore.saved();
    if (mounted) {
      setState(() {
        _videos = v;
        _loaded = true;
      });
    }
  }

  Future<void> _open() async {
    final picked = await showPlixSheet<SavedVideo>(
      context,
      title: 'Videos',
      builder: (context) => SavedVideosList(videos: _videos, onOpen: (v) => Navigator.of(context).pop(v)),
    );
    if (!mounted) return;
    if (picked != null) {
      await context.push(FocusPlayerScreen.location(YoutubeLink(picked.id), title: picked.title));
    }
    _reload(); // removed in the sheet, or unbookmarked in the player
  }

  @override
  Widget build(BuildContext context) {
    final below = widget.below?.call(context, _loaded ? _videos.isNotEmpty : null);
    final row = _videos.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: PlixSpace.s4),
            child: PlixListRow(
              leading: const PlixRowIcon(icon: PhosphorIconsRegular.playCircle),
              title: 'Videos',
              meta: PlixFormat.countNoun(_videos.length, 'video', 'videos'),
              chevron: true,
              onTap: _open,
            ),
          );
    if (below == null) return row ?? const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (row != null) row, below]);
  }
}

/// The "Videos" sheet's list (Mikky, 2026-12-01: "Off, fix"): inset rounded rows with the video's 16:9 thumbnail, the
/// title on two lines, the channel muted and the chevron inside the row. Swipe left to take one off your bookmarks; the
/// row turns into "Removed from bookmarks" with Undo until the sheet closes.
class SavedVideosList extends StatefulWidget {
  const SavedVideosList({super.key, required this.videos, required this.onOpen});

  final List<SavedVideo> videos;
  final ValueChanged<SavedVideo> onOpen;

  @override
  State<SavedVideosList> createState() => _SavedVideosListState();
}

class _SavedVideosListState extends State<SavedVideosList> {
  final Set<String> _removed = {};

  Future<void> _remove(SavedVideo v) async {
    HapticFeedback.selectionClick();
    setState(() => _removed.add(v.id));
    await VideoStudyStore.removeSaved(v.id);
  }

  Future<void> _undo(SavedVideo v) async {
    setState(() => _removed.remove(v.id));
    if (!await VideoStudyStore.isSaved(v.id)) await VideoStudyStore.toggleSaved(v); // keeps its saved time, so its place
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, v) in widget.videos.indexed) ...[
          if (i > 0) const SizedBox(height: PlixSpace.s4),
          _removed.contains(v.id)
              ? _RemovedRow(key: ValueKey('removed-${v.id}'), onUndo: () => _undo(v))
              : _VideoRow(key: ValueKey(v.id), video: v, onOpen: () => widget.onOpen(v), onRemove: () => _remove(v)),
        ],
      ],
    );
  }
}

const double _thumbW = PlixSpace.s14 + PlixSpace.s9; // 112 x 63
const double _rowPad = PlixSpace.s5;
const double _rowHeight = _thumbW * 9 / 16 + 2 * _rowPad;

/// A row's ground: a step off the sheet (the field's fill), 12 corners.
BoxDecoration _rowGround(BuildContext context) {
  final px = PlixTheme.of(context);
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(color: dark ? px.surfaceContainer : px.surface, borderRadius: BorderRadius.circular(PlixRadius.card));
}

class _VideoRow extends StatelessWidget {
  const _VideoRow({super.key, required this.video, required this.onOpen, required this.onRemove});

  final SavedVideo video;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final author = video.author?.trim();
    final hasAuthor = author != null && author.isNotEmpty;
    return Dismissible(
      key: ValueKey('dismiss-${video.id}'),
      direction: DismissDirection.endToStart,
      movementDuration: reduce ? Duration.zero : PlixMotion.stateChange.duration,
      resizeDuration: null, // the row is replaced by its Undo row, not collapsed
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: PlixSpace.s6),
        decoration: BoxDecoration(color: cs.errorContainer, borderRadius: BorderRadius.circular(PlixRadius.card)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Remove', style: PlixType.labelLarge.copyWith(color: cs.onErrorContainer)),
            const SizedBox(width: PlixSpace.s3),
            Icon(PlixIcons.del, color: cs.onErrorContainer, size: PlixC.buttonIconSize),
          ],
        ),
      ),
      child: PressScale(
        onTap: onOpen,
        semanticLabel: '${video.title}${hasAuthor ? ', $author' : ''}. Opens the video. Swipe left to remove it from bookmarks',
        child: Container(
          constraints: const BoxConstraints(minHeight: _rowHeight),
          decoration: _rowGround(context),
          padding: const EdgeInsets.fromLTRB(_rowPad, _rowPad, PlixSpace.s4, _rowPad),
          child: Row(
            children: [
              _Thumb(id: video.id),
              const SizedBox(width: PlixSpace.s5),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(video.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: PlixType.titleSmall.copyWith(color: px.ink)),
                    if (hasAuthor) ...[
                      const SizedBox(height: PlixSpace.s1),
                      Text(author, maxLines: 1, overflow: TextOverflow.ellipsis, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: PlixSpace.s3),
              Icon(PlixIcons.chev, size: PlixIcon.sm, color: px.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// YouTube's public preview image (what embeds show); a neutral tile with a play glyph while it loads or if it fails.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final Widget tile = ColoredBox(
      color: px.surfaceContainerHigh,
      child: Center(child: Icon(PhosphorIconsFill.play, size: PlixIcon.sm, color: px.inkMuted)),
    );
    return SizedBox(
      width: _thumbW,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(PlixRadius.small),
          child: Image.network(
            'https://i.ytimg.com/vi/$id/mqdefault.jpg',
            fit: BoxFit.cover,
            cacheWidth: (_thumbW * dpr).round(),
            excludeFromSemantics: true,
            frameBuilder: (context, child, frame, sync) => frame == null ? tile : child,
            errorBuilder: (context, error, stack) => tile,
          ),
        ),
      ),
    );
  }
}

/// What a removed row becomes until the sheet closes: "Removed from bookmarks" and Undo, at the row's height.
class _RemovedRow extends StatelessWidget {
  const _RemovedRow({super.key, required this.onUndo});

  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _rowHeight),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(PlixRadius.card),
          border: Border.all(color: px.line, width: PlixC.cardBorderWidth),
        ),
        padding: const EdgeInsets.only(left: PlixSpace.s6, right: PlixSpace.s2),
        child: Row(
          children: [
            Expanded(child: Text('Removed from bookmarks', style: PlixType.bodyMedium.copyWith(color: px.inkMuted))),
            TextButton(
              onPressed: onUndo,
              style: TextButton.styleFrom(minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget)),
              child: Text('Undo', style: PlixType.labelLarge.copyWith(color: px.ink)),
            ),
          ],
        ),
      ),
    );
  }
}

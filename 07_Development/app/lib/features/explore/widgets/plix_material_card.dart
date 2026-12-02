import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:go_router/go_router.dart';

import '../../../core/session.dart';
import '../../../data/models/models.dart';
import '../../../router/routes.dart';
import '../../../ui/plix_snack.dart';
import '../../../ui/press_scale.dart';
import '../../../ui/uploader_avatar.dart';
import 'card_page_thumb.dart';
import 'video_playlist.dart';

/// The resource row (resource-card A, Byline, trimmed by Mikky n059): its real first page ([CardPageThumb]; the course
/// cover until then), the title, type and pages, who shared it.
/// Size, university and helped count live on S32. A video has the playlist row's square cover with a play mark
/// ([VideoThumb], 09_Launch/picks/video-cards.html B) instead of a page, its title without the course prefix, and its
/// line is "Video · 48 MB" (it has no pages, no duration); a tap plays it full screen, a long press opens S32.
class PlixMaterialCard extends StatelessWidget {
  const PlixMaterialCard({super.key, required this.resource, required this.onTap, this.session});

  /// When set, the card carries a bookmark button: save it without opening it (Mikky, 2026-11-30).
  final AppSession? session;

  final PlixResource resource;
  final VoidCallback onTap;

  static IconData typeIcon(String formattedType) => switch (formattedType) {
        'Past questions' => PlixIcons.pq,
        'Lecture notes' => PlixIcons.note,
        'Study materials' => PlixIcons.files,
        'Textbook' => PlixIcons.book,
        'Videos' => PhosphorIconsRegular.playCircle,
        _ => PlixIcons.note,
      };

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final facts = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    final video = resource.isVideo;
    final pages = PlixFormat.countNoun(resource.pages, 'page', 'pages');
    final kind = video ? 'Video · ${resource.formattedSize}' : '${resource.formattedType} · $pages';
    return Padding(
      padding: const EdgeInsets.only(bottom: PlixSpace.s4),
      child: Semantics(
        onLongPress: video ? onTap : null,
        onLongPressHint: video ? 'Details and download' : null,
        child: PressScale(
          // A video plays straight from its card; a long press opens its page (S32: Download, Bookmark, Report).
          onTap: video ? () => VideoNames.play(context, resource) : onTap,
          onLongPress: video ? onTap : null,
          semanticLabel: video
              ? 'Video, ${resource.title}, ${resource.formattedSize}, shared by ${resource.by.handle}, play'
              : '${resource.title}, ${resource.formattedType}, $pages, shared by ${resource.by.handle}',
          child: Container(
            padding: const EdgeInsets.all(PlixSpace.s5),
            decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.card)),
            child: Row(
              children: [
                if (video)
                  // the playlist row's square cover, as wide as a page; centred on the page's height
                  ExcludeSemantics(
                    child: SizedBox(
                      width: PlixSpace.s13,
                      height: PlixSpace.s13 * PlixC.cardThumbnailRatio,
                      child: Center(child: VideoThumb(resource: resource, index: resource.id.hashCode.abs() % 7, size: PlixSpace.s13)),
                    ),
                  )
                else
                  // the real first page, or the course's cover while it comes / when there is none
                ExcludeSemantics(
                  child: CardPageThumb(resource: resource, width: PlixSpace.s13, height: PlixSpace.s13 * PlixC.cardThumbnailRatio),
                ),
                const SizedBox(width: PlixSpace.s5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (video)
                        // the one just played reads Orchid, as its playlist row does
                        ValueListenableBuilder<String?>(
                          valueListenable: VideoNames.nowPlaying,
                          builder: (context, playing, _) => Text(VideoNames.title(resource),
                              style: PlixType.titleMedium.copyWith(color: playing == resource.id ? px.brand : px.ink),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                        )
                      else
                        Text(resource.title,
                            style: PlixType.titleMedium.copyWith(color: px.ink), maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: PlixSpace.s2),
                      Text.rich(
                        TextSpan(children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(end: PlixSpace.s2),
                              child: Icon(typeIcon(resource.formattedType), size: PlixIcon.sm, color: px.inkMuted),
                            ),
                          ),
                          TextSpan(text: kind),
                        ]),
                        style: facts,
                      ),
                      const SizedBox(height: PlixSpace.s3),
                      Row(
                        children: [
                          UploaderAvatar(by: resource.by, size: PlixSpace.s8),
                          const SizedBox(width: PlixSpace.s3),
                          Expanded(child: Text(resource.by.handle, style: PlixType.labelMedium.copyWith(color: px.ink))),
                          if (session case final s?) ResourceBookmarkButton(session: s, resource: resource),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Save or unsave from the card itself. 48 dp target; the card's own tap still opens it.
class ResourceBookmarkButton extends StatelessWidget {
  const ResourceBookmarkButton({super.key, required this.session, required this.resource});

  final AppSession session;
  final PlixResource resource;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final saved = session.savedResources.any((r) => r.id == resource.id);
        return SizedBox.square(
          dimension: PlixSpace.touchTarget,
          child: IconButton(
            tooltip: saved ? 'Remove bookmark' : 'Bookmark',
            style: IconButton.styleFrom(overlayColor: Colors.transparent),
            onPressed: () {
              HapticFeedback.selectionClick();
              session.toggleSaveResource(resource);
              if (!saved) {
                showPlixSnack(context, 'Bookmarked. Find it in Library.', action: 'View', onAction: () => context.go(R.s14));
              }
            },
            icon: Icon(saved ? PlixIcons.bookmarkFill : PlixIcons.bookmark, size: PlixIcon.md, color: saved ? px.ink : px.inkMuted),
          ),
        );
      },
    );
  }
}

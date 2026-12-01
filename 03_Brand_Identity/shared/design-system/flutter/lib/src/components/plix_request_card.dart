// Hand-written. Request card (component.request-card in tokens.json, CR-22). S17 Requests.
// Who wants to send what: the sender's Tag, the first page, title and size, inline Accept / Decline, and the
// overflow for Block and Report. Accept is tonal: a list of requests never has a row of filled buttons.
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_menu.dart';
import 'plix_tag.dart';

class PlixRequestCard extends StatelessWidget {
  const PlixRequestCard({
    super.key,
    required this.senderEmoji,
    required this.senderHandle,
    required this.senderColor,
    required this.title,
    required this.meta,
    required this.onAccept,
    required this.onDecline,
    this.thumbnail,
    this.onBlock,
    this.onReport,
  });

  final String senderEmoji;

  /// "@tolu".
  final String senderHandle;
  final PlixTagColor senderColor;
  final String title;

  /// Real numbers: "2.1 MB · 18 pages".
  final String meta;

  /// The first page, rendered.
  final Widget? thumbnail;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onBlock;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.all(PlixC.requestCardPadding),
        decoration: BoxDecoration(
          color: px.surface,
          borderRadius: BorderRadius.circular(PlixC.requestCardRadius),
          border: Border.all(color: px.line, width: PlixC.requestCardBorderWidth),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PlixTagChip(emoji: senderEmoji, handle: senderHandle, color: senderColor),
                const SizedBox(width: PlixSpace.s4),
                Expanded(child: Text('wants to send you a file', style: PlixType.bodyMedium.copyWith(color: px.ink))),
                if (onBlock != null || onReport != null)
                  PlixOverflowMenu(items: [
                    if (onBlock != null) PlixMenuItem(label: 'Block', onSelected: onBlock, destructive: true),
                    if (onReport != null) PlixMenuItem(label: 'Report', onSelected: onReport),
                  ]),
              ],
            ),
            const SizedBox(height: PlixC.requestCardGap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: PlixC.requestCardThumbWidth,
                  child: AspectRatio(
                    aspectRatio: 1 / PlixC.cardThumbnailRatio,
                    child: Container(
                      decoration: BoxDecoration(
                        color: px.surface,
                        borderRadius: BorderRadius.circular(PlixC.cardThumbnailRadius),
                        border: Border.all(color: px.line, width: PlixC.cardBorderWidth),
                      ),
                      child: ClipRRect(borderRadius: BorderRadius.circular(PlixC.cardThumbnailRadius), child: thumbnail ?? const SizedBox.expand()),
                    ),
                  ),
                ),
                const SizedBox(width: PlixC.requestCardGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: PlixType.titleMedium.copyWith(color: px.ink)),
                      Text(meta, style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: PlixC.requestCardGap),
            Wrap(
              spacing: PlixC.requestCardActionsGap,
              runSpacing: PlixC.requestCardActionsGap,
              children: [
                FilledButton.tonal(style: PlixButtonStyles.tonal(context), onPressed: onAccept, child: const Text('Accept')),
                TextButton(onPressed: onDecline, style: TextButton.styleFrom(foregroundColor: px.ink), child: const Text('Decline')),
              ],
            ),
            const SizedBox(height: PlixSpace.s2),
            Text("They won't know if you decline.", style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
          ],
        ),
      ),
    );
  }
}

// Hand-written. Leaderboard row (component.rank-row). Every row thanks someone; never a rank delta.
import 'package:flutter/material.dart';

import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_format.dart';
import 'plix_tag.dart';

class PlixRankRow extends StatelessWidget {
  const PlixRankRow({
    super.key,
    required this.rank,
    required this.handle,
    required this.emoji,
    required this.color,
    required this.points,
    this.meta,
    this.isYou = false,
    this.onTap,
  });

  final int rank;
  final String handle;
  final String emoji;
  final PlixTagColor color;
  final int points;

  /// e.g. "UNILAG · helped 35 students" (real data only).
  final String? meta;

  /// The pinned "You" row: primary container, "You · #142 · 7 pts 🎉".
  final bool isYou;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final bool top3 = rank <= 3 && !isYou;
    final Color fg = px.ink; // v0.2.1 Orchid budget: the You row is neutral (rank-row.you-pinned)
    final Color muted = isYou ? px.ink : px.inkMuted;
    final String pts = '${PlixFormat.count(points)} ${PlixFormat.plural(points, 'pt', 'pts')}';
    final String title = isYou ? 'You · #${PlixFormat.count(rank)} · $pts 🎉' : 'Thank you, $handle';
    return Material(
      color: isYou ? px.surfaceContainerLow : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen, vertical: PlixSpace.s4),
            child: Row(
              children: [
                // 36 dp minimum; a 5-digit rank ("#12,480") widens the column instead of wrapping.
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 36),
                  child: Text(isYou ? '' : '#${PlixFormat.count(rank)}', softWrap: false,
                      style: PlixType.titleMedium.copyWith(fontFeatures: PlixType.tabular, color: top3 ? cs.primary : muted)),
                ),
                const SizedBox(width: PlixSpace.s2),
                PlixTagAvatar(emoji: emoji, color: color, handle: handle, size: top3 ? 48 : 40),
                const SizedBox(width: PlixSpace.s5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Names wrap, never truncate (1.3x font scale rule).
                      Text(title, style: PlixType.titleMedium.copyWith(color: fg)),
                      if (meta != null) Text(meta!, style: PlixType.bodySmall.copyWith(color: muted)),
                    ],
                  ),
                ),
                if (!isYou)
                  Text(pts, softWrap: false, style: PlixType.titleSmall.copyWith(fontFeatures: PlixType.tabular, color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

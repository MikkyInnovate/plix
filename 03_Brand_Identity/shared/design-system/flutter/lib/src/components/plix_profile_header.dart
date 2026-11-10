// Hand-written. Profile header and stats (component.profile-header in tokens.json, CR-20). S60 (you) and
// S61 (someone else). The Tag is the hero. Stats are real numbers only, tabular, and drop from 4 columns to
// 2 when the text is large (1.3x) so labels never truncate.
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_tag.dart';

/// One stat: rank, points, helped, downloads.
class PlixStat {
  const PlixStat({required this.value, required this.label});

  /// Formatted real number, e.g. "#142", "7", "35".
  final String value;

  /// e.g. "Rank", "Points", "Helped", "Downloads".
  final String label;
}

class PlixProfileHeader extends StatelessWidget {
  const PlixProfileHeader({
    super.key,
    required this.emoji,
    required this.color,
    required this.handle,
    this.university,
    this.stats = const <PlixStat>[],
  });

  final String emoji;
  final PlixTagColor color;

  /// "@ade". Wraps, never truncates.
  final String handle;

  /// e.g. "University of Lagos" (optional, global).
  final String? university;
  final List<PlixStat> stats;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final double minCell = MediaQuery.textScalerOf(context).scale(PlixC.profileHeaderStatsMinCell);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: PlixC.profileHeaderPaddingTop),
        Center(child: PlixTagAvatar(emoji: emoji, color: color, handle: handle, size: PlixC.profileHeaderAvatarSize)),
        const SizedBox(height: PlixC.profileHeaderGap * 2),
        Semantics(header: true, child: Text(handle, textAlign: TextAlign.center, style: PlixType.headlineMedium.copyWith(color: px.ink))),
        if (university != null) ...[
          const SizedBox(height: PlixSpace.s1),
          Text(university!, textAlign: TextAlign.center, style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
        ],
        if (stats.isNotEmpty) ...[
          const SizedBox(height: PlixC.profileHeaderPaddingTop),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.symmetric(horizontal: BorderSide(color: px.line, width: PlixC.cardBorderWidth)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: PlixC.profileHeaderStatsPaddingY, horizontal: PlixSpace.insetScreen),
              child: LayoutBuilder(
                builder: (context, box) {
                  const double gap = PlixC.profileHeaderStatsGap;
                  // 3 stats stay 3-up; 4 go 4-up only when four min-cells fit, else 2 x 2 (never 3 + 1).
                  final int cols = stats.length <= 3
                      ? stats.length
                      : (box.maxWidth - gap * (PlixC.profileHeaderStatsColumns - 1)) / PlixC.profileHeaderStatsColumns >= minCell
                          ? PlixC.profileHeaderStatsColumns
                          : 2;
                  final double cell = (box.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap * 2,
                    children: [
                      for (final s in stats)
                        SizedBox(
                          width: cell,
                          child: MergeSemantics(
                            child: Column(
                              children: [
                                FittedBox(fit: BoxFit.scaleDown, child: Text(s.value, maxLines: 1, softWrap: false, style: PlixType.titleLarge.copyWith(color: px.ink, fontFeatures: PlixType.tabular))),
                                Text(s.label, textAlign: TextAlign.center, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

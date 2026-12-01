// Hand-written. Status badge (component.status in tokens.json, CR-21). Where a resource stands: S41, S60,
// the S12 published badge, A01. Always an icon + words, never colour alone. Labels in ink; the icon carries
// the status colour. Dark success/warning containers are neutral 800 (accepted v0.1.1).
import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';

enum PlixStatusKind { live, review, needsFix, removed, hidden, waiting }

class PlixStatus extends StatelessWidget {
  const PlixStatus({super.key, required this.kind, this.label});

  final PlixStatusKind kind;

  /// Overrides the default words (voice-and-tone 4.5 and 4.7).
  final String? label;

  static String defaultLabel(PlixStatusKind k) => switch (k) {
        PlixStatusKind.live => 'Live',
        PlixStatusKind.review => 'In review',
        PlixStatusKind.needsFix => 'Needs a fix',
        PlixStatusKind.removed => 'Removed',
        PlixStatusKind.hidden => 'Hidden',
        PlixStatusKind.waiting => 'Waiting to publish',
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final (Color bg, Color fg, IconData icon) = switch (kind) {
      PlixStatusKind.live => (px.successContainer, px.success, PlixIcons.globe),
      PlixStatusKind.review => (px.warningContainer, px.warning, PlixIcons.clock),
      PlixStatusKind.needsFix => (px.warningContainer, px.warning, PlixIcons.alert),
      PlixStatusKind.removed => (cs.errorContainer, cs.error, PlixIcons.alert),
      PlixStatusKind.hidden => (px.surfaceContainer, px.inkMuted, PlixIcons.hidden),
      PlixStatusKind.waiting => (px.surfaceContainer, px.inkMuted, PlixIcons.cloud),
    };
    final String words = label ?? defaultLabel(kind);
    return Semantics(
      label: 'Status: $words',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: PlixC.statusHeight),
        padding: const EdgeInsetsDirectional.only(start: PlixC.statusPaddingStart, end: PlixC.statusPaddingEnd),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(PlixC.statusRadius)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            plixGlyph(icon, fg, size: PlixC.statusIconSize),
            const SizedBox(width: PlixC.statusGap),
            Flexible(child: Text(words, style: PlixType.labelMedium.copyWith(color: px.ink))),
          ],
        ),
      ),
    );
  }
}

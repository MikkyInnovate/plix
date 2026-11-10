// Hand-written. Progress (component.progress in tokens.json, CR-14): linear (download, publish, import),
// the storage meter and earn progress ("62 of 100 students"). Numbers are tabular.
// Near full, the meter turns warning and says so with an icon and words, never colour alone.
import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';
import 'plix_format.dart';

/// A 4 dp linear progress. [value] null = indeterminate (a static 30% bar when Remove animations is on).
class PlixLinearProgress extends StatelessWidget {
  const PlixLinearProgress({super.key, this.value, this.label, this.valueLabel, this.semanticLabel});

  /// 0..1, or null while the size is unknown.
  final double? value;

  /// e.g. "Downloading" (left, bodySmall ink-muted).
  final String? label;

  /// e.g. "40%" or "1.2 of 2.1 MB" (right, tabular).
  final String? valueLabel;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final double? shown = value ?? (reduce ? 0.3 : null);
    return Semantics(
      label: semanticLabel ?? label,
      value: value == null ? null : '${(value! * 100).round()}%',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null || valueLabel != null) ...[
            ExcludeSemantics(
              child: Row(
                children: [
                  if (label != null) Expanded(child: Text(label!, style: PlixType.bodySmall.copyWith(color: px.inkMuted))),
                  if (label == null) const Spacer(),
                  if (valueLabel != null)
                    Text(valueLabel!, style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
                ],
              ),
            ),
            const SizedBox(height: PlixC.progressGap),
          ],
          LinearProgressIndicator(
            value: shown,
            minHeight: PlixC.progressHeight,
            color: cs.primary,
            backgroundColor: px.surfaceContainerHigh,
            borderRadius: const BorderRadius.all(Radius.circular(PlixC.progressRadius)),
          ),
        ],
      ),
    );
  }
}

/// The storage meter (S15, S62): an 8 dp bar and "1.2 GB of 4 GB". From 90% full it turns warning,
/// with the Alert02 icon and [nearFullLabel].
class PlixStorageMeter extends StatelessWidget {
  const PlixStorageMeter({super.key, required this.fraction, required this.label, this.nearFullLabel = 'Almost full'});

  /// Used / total, 0..1.
  final double fraction;

  /// Real numbers, formatted by the caller: "1.2 GB of 4 GB".
  final String label;

  /// Words shown next to the icon when near full. Assumed copy: not in the voice-and-tone deck yet.
  final String nearFullLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final bool nearFull = fraction >= PlixC.progressMeterNearFullAt;
    final Color bar = nearFull ? px.warning : cs.primary;
    return Semantics(
      label: nearFull ? '$label. $nearFullLabel' : label,
      value: '${(fraction.clamp(0.0, 1.0) * 100).round()}%',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: fraction.clamp(0.0, 1.0),
            minHeight: PlixC.progressMeterHeight,
            color: bar,
            backgroundColor: px.surfaceContainerHigh,
            borderRadius: const BorderRadius.all(Radius.circular(PlixC.progressRadius)),
          ),
          const SizedBox(height: PlixC.progressGap),
          Wrap(
            spacing: PlixSpace.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(label, style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
              if (nearFull)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    plixGlyph(PlixIcons.alert, px.warning, size: PlixIcon.sm),
                    const SizedBox(width: PlixSpace.s2),
                    Text(nearFullLabel, style: PlixType.bodySmall.copyWith(color: px.warning)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Earn progress under a not-yet-earned icon (S62): "62 of 100 students" + a 6 dp bar. Real numbers only.
class PlixEarnProgress extends StatelessWidget {
  const PlixEarnProgress({super.key, required this.current, required this.target, this.unitOne = 'student', this.unitOther = 'students'});

  final int current;
  final int target;

  /// Noun after the numbers, pluralised on [target] (voice-and-tone 4.12: "62 of 100 students"; "0 of 1 student").
  final String unitOne;
  final String unitOther;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final double f = target <= 0 ? 0 : (current / target).clamp(0.0, 1.0);
    final String text = '${PlixFormat.count(current)} of ${PlixFormat.countNoun(target, unitOne, unitOther)}';
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: f,
            minHeight: PlixC.progressEarnHeight,
            color: cs.primary,
            backgroundColor: px.surfaceContainerHigh,
            borderRadius: const BorderRadius.all(Radius.circular(PlixC.progressRadius)),
          ),
          const SizedBox(height: PlixC.progressGap),
          Text(text, style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
        ],
      ),
    );
  }
}

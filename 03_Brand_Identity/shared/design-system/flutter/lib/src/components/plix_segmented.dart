// Hand-written. Segmented control (component.segmented in tokens.json). S50 "This month · All time", A03.
// 2 or 3 options, single select. The Tag corner, not a pill (pills are buttons only).
// Selected (2026-11-08, Mikky n005) = white + Orchid outline + Orchid tick, ink label, the same cues as a selected chip (segmentedButtonTheme).
import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import 'plix_support.dart';

/// One option of a [PlixSegmented].
class PlixSegment<T> {
  const PlixSegment({required this.value, required this.label});
  final T value;
  final String label;
}

class PlixSegmented<T> extends StatelessWidget {
  const PlixSegmented({super.key, required this.segments, required this.selected, required this.onChanged});

  /// 2 or 3 options (component.segmented.max-options).
  final List<PlixSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    assert(segments.length >= 2 && segments.length <= PlixC.segmentedMaxOptions, 'PlixSegmented takes 2 or 3 options.');
    return SegmentedButton<T>(
      segments: [for (final s in segments) ButtonSegment<T>(value: s.value, label: Text(s.label))],
      selected: <T>{selected},
      onSelectionChanged: onChanged == null ? null : (Set<T> v) => onChanged!(v.first),
      multiSelectionEnabled: false,
      emptySelectionAllowed: false,
      showSelectedIcon: true,
      selectedIcon: plixGlyph(PlixIcons.tick, PlixTheme.of(context).selectedBorder, size: PlixIcon.md),
    );
  }
}

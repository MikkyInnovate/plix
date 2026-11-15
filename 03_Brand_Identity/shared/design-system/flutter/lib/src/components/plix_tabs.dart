// Hand-written. Secondary tabs with a count (component.tabs in tokens.json, CR-02).
// Use inside a Material TabBar (tabBarTheme styles the label and the 3 dp primary underline).
// Selected = ink label at 700 + the underline + the count container fills: three cues, never colour alone.
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_format.dart';

/// A tab label with an optional tabular count, e.g. Library "Shared with me 3".
///
/// ```dart
/// TabBar(isScrollable: true, tabs: [
///   for (final (i, t) in tabs.indexed) Tab(child: PlixTabLabel(label: t.label, count: t.count, selected: i == index)),
/// ]);
/// ```
class PlixTabLabel extends StatelessWidget {
  const PlixTabLabel({super.key, required this.label, this.count, this.selected = false});

  final String label;

  /// Real number of items; null or 0 hides the count.
  final int? count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final bool showCount = count != null && count! > 0;
    return Semantics(
      label: showCount ? '$label, $count' : label,
      selected: selected,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (showCount) ...[
            const SizedBox(width: PlixC.tabsCountPaddingX),
            Container(
              constraints: const BoxConstraints(minWidth: PlixC.tabsCountMinWidth, minHeight: PlixC.tabsCountHeight),
              // labelSmall is 16 tall: 2 + 16 + 2 = the 20 dp count.
              padding: const EdgeInsets.symmetric(horizontal: PlixC.tabsCountPaddingX, vertical: (PlixC.tabsCountHeight - 16) / 2),
              decoration: BoxDecoration(
                color: selected ? cs.primaryContainer : px.surfaceContainer,
                borderRadius: BorderRadius.circular(PlixC.tabsCountRadius),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  PlixFormat.count(count!),
                  style: PlixType.labelSmall.copyWith(fontFeatures: PlixType.tabular, color: selected ? cs.onPrimaryContainer : px.ink),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

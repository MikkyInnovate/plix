// Hand-written. Page grid and session divider (component.page-grid, component.session-divider in tokens.json,
// CR-15). S12, S13, S21, S40. New pages sit on highlight-new for 1.5 s. A dragged page lifts with the flat
// sticker shadow (level2) and scales to 1.04; it never tilts (only the Tag tilts). Reorder fires the tick haptic.
import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_celebration.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';

class PlixPageTile extends StatelessWidget {
  const PlixPageTile({
    super.key,
    required this.pageNumber,
    this.child,
    this.isNew = false,
    this.selected = false,
    this.dragging = false,
    this.onTap,
    this.onLongPress,
  });

  /// 1-based. Shown under the tile (tabular) and read as "Page 3".
  final int pageNumber;

  /// The rendered page.
  final Widget? child;

  /// Freshly added: highlight-new ground (fade it out after PlixMotion.highlight).
  final bool isNew;
  final bool selected;

  /// Lifted while reordering.
  final bool dragging;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Call when a dragged page crosses into a new slot.
  static Future<void> reorderTick() => plixHaptic(PlixHaptics.reorderSlot);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final px = PlixTheme.of(context);
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final PlixMotionSpec spec = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    final Widget page = AspectRatio(
      aspectRatio: 1 / PlixC.pageGridTileRatio,
      child: Container(
        decoration: BoxDecoration(
          color: px.surface,
          borderRadius: BorderRadius.circular(PlixC.pageGridTileRadius),
          border: Border.all(
            color: selected ? cs.primary : px.line,
            width: selected ? PlixC.pageGridSelectedBorderWidth : PlixC.pageGridTileBorderWidth,
          ),
          boxShadow: dragging ? px.elevation2 : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(PlixC.pageGridTileRadius), child: child ?? const SizedBox.expand()),
            if (selected)
              PositionedDirectional(
                top: PlixSpace.s2,
                end: PlixSpace.s2,
                child: Container(
                  width: PlixSpace.s8,
                  height: PlixSpace.s8,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(PlixC.pageGridNewRadius)),
                  child: plixGlyph(PlixIcons.tick, cs.onPrimary, size: PlixIcon.sm),
                ),
              ),
          ],
        ),
      ),
    );
    return Semantics(
      label: 'Page $pageNumber${isNew ? ', new' : ''}',
      selected: selected,
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedScale(
          scale: dragging && !reduce ? PlixC.pageGridDragScale : 1,
          duration: spec.duration,
          curve: spec.curve,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: isNew ? spec.duration : PlixMotion.of(PlixMotion.highlight, reduce: reduce).duration,
                padding: const EdgeInsets.all(PlixC.pageGridNewPadding),
                decoration: BoxDecoration(
                  color: isNew ? px.highlightNew : Colors.transparent,
                  borderRadius: BorderRadius.circular(PlixC.pageGridNewRadius),
                ),
                child: page,
              ),
              ExcludeSemantics(
                child: Text('$pageNumber', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The quiet session divider in S12: "Tue 9:00". Shows the notebook growing one class at a time.
class PlixSessionDivider extends StatelessWidget {
  const PlixSessionDivider({super.key, required this.label});

  /// e.g. "Tue 9:00" (real session time).
  final String label;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final Widget rule = Expanded(child: Container(height: PlixC.sessionDividerLineWidth, color: px.line));
    return Semantics(
      header: true,
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: PlixC.sessionDividerPaddingY),
        child: Row(
          children: [
            rule,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixC.sessionDividerGap),
              child: Text(label, style: PlixType.labelMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
            ),
            rule,
          ],
        ),
      ),
    );
  }
}

/// Where a dragged page will land: a 2 dp primary bar between tiles.
class PlixDropSlot extends StatelessWidget {
  const PlixDropSlot({super.key, this.active = true, this.height});

  final bool active;

  /// Defaults to the parent's height.
  final double? height;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: PlixC.pageGridDragSlotWidth,
        height: height,
        decoration: BoxDecoration(
          color: active ? cs.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(PlixC.pageGridDragSlotWidth),
        ),
      ),
    );
  }
}

// Hand-written. Shelf (component.shelf in tokens.json, CR-16). S30 (Fresher shelf, For you, Popular, New).
// A titled horizontal list of 144 dp resource cards with "See all". Cards snap to their own width (not
// PageScrollPhysics) and the next one peeks, so the row reads as scrollable.
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_type.g.dart';

/// Snaps a horizontal row to whole cards.
class _PlixSnapPhysics extends ScrollPhysics {
  const _PlixSnapPhysics({required this.itemExtent, super.parent});

  final double itemExtent;

  @override
  _PlixSnapPhysics applyTo(ScrollPhysics? ancestor) => _PlixSnapPhysics(itemExtent: itemExtent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) || (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final Tolerance tolerance = toleranceFor(position);
    double page = position.pixels / itemExtent;
    if (velocity < -tolerance.velocity) {
      page -= 0.5;
    } else if (velocity > tolerance.velocity) {
      page += 0.5;
    }
    final double target = (page.roundToDouble() * itemExtent).clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tolerance);
  }
}

class PlixShelf extends StatelessWidget {
  const PlixShelf({super.key, required this.title, required this.children, this.onSeeAll, this.seeAllLabel = 'See all'});

  /// e.g. "Popular" (a heading for screen readers).
  final String title;

  /// [PlixShelfCard]s.
  final List<Widget> children;
  final VoidCallback? onSeeAll;
  final String seeAllLabel;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: PlixC.shelfPaddingX, end: PlixC.shelfHeaderGap),
          child: Row(
            children: [
              Expanded(child: Semantics(header: true, child: Text(title, style: PlixType.titleLarge.copyWith(color: px.ink)))),
              if (onSeeAll != null)
                TextButton(
                  onPressed: onSeeAll,
                  child: Semantics(label: '$seeAllLabel, $title', excludeSemantics: true, child: Text(seeAllLabel)),
                ),
            ],
          ),
        ),
        const SizedBox(height: PlixC.shelfHeaderGap),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const _PlixSnapPhysics(itemExtent: PlixC.shelfCardWidth + PlixC.shelfCardGap),
          padding: const EdgeInsets.symmetric(horizontal: PlixC.shelfPaddingX),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: PlixC.shelfCardGap),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A 144 dp resource card for a shelf: the real first page on top, title, "2.1 MB · 18 pages", uploader Tag.
class PlixShelfCard extends StatelessWidget {
  const PlixShelfCard({super.key, required this.title, required this.meta, this.thumbnail, this.tag, this.onTap});

  final String title;

  /// Real numbers: "2.1 MB · 18 pages" (tabular).
  final String meta;

  /// The rendered first page.
  final Widget? thumbnail;

  /// A [PlixTagChip] for the person who shared it.
  final Widget? tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return SizedBox(
      width: PlixC.shelfCardWidth,
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(PlixC.cardRadius),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1 / PlixC.shelfCardThumbRatio,
                child: Container(
                  decoration: BoxDecoration(
                    color: px.surface,
                    borderRadius: BorderRadius.circular(PlixC.cardThumbnailRadius),
                    border: Border.all(color: px.line, width: PlixC.cardBorderWidth),
                  ),
                  child: ClipRRect(borderRadius: BorderRadius.circular(PlixC.cardThumbnailRadius), child: thumbnail ?? const SizedBox.expand()),
                ),
              ),
              const SizedBox(height: PlixC.shelfCardGap),
              Text(title, maxLines: 3, overflow: TextOverflow.ellipsis, style: PlixType.titleSmall.copyWith(color: px.ink)),
              Text(meta, style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
              if (tag != null) tag!,
            ],
          ),
        ),
      ),
    );
  }
}

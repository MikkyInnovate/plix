import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../ui/press_scale.dart';

/// One page in S12's grid, drawn as components.css `.px-page` draws it: the paper fills its column (no inset), a
/// hairline over the page edge, 6 dp corners, the number 4 dp under it. The DS PlixPageTile keeps a 4 dp pad around
/// every page for the "new" ground, which made each page 8 dp narrower than the prototype's; S12 shows new pages with
/// AddedTile (T1) instead, so it doesn't need that pad.
///
/// [lifted] is the page held under the finger while it's dragged to a new place: it rises on the flat sticker shadow
/// and grows to the DS drag scale, as PlixPageTile does in S13 (never a tilt; no growth when motion is reduced).
class DocPageTile extends StatelessWidget {
  const DocPageTile({super.key, required this.pageNumber, required this.child, this.onTap, this.lifted = false});

  final int pageNumber;
  final Widget child;
  final VoidCallback? onTap;
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    const radius = BorderRadius.all(Radius.circular(PlixC.pageGridTileRadius));
    return Semantics(
      label: 'Page $pageNumber',
      button: onTap != null,
      excludeSemantics: true,
      child: PressScale(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1 / PlixC.pageGridTileRatio,
              child: _lift(context, ClipRRect(
                borderRadius: radius,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: PlixPalette.grey0, child: child),
                    // the inset hairline sits over the page's own edge, as `box-shadow: inset` does
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          border: Border.all(color: px.line, width: PlixC.pageGridTileBorderWidth),
                        ),
                      ),
                    ),
                  ],
                ),
              )),
            ),
            const SizedBox(height: PlixSpace.s2),
            Text('$pageNumber', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
          ],
        ),
      ),
    );
  }

  Widget _lift(BuildContext context, Widget paper) {
    if (!lifted) return paper;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final spec = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: reduce ? 1 : PlixC.pageGridDragScale),
      duration: spec.duration,
      curve: spec.curve,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(PlixC.pageGridTileRadius)),
          boxShadow: PlixTheme.of(context).elevation2,
        ),
        child: paper,
      ),
    );
  }
}

/// The place a lifted page left behind, and where it lands if it's let go now: the page's outline on a quiet ground,
/// its number still under it.
class DocPageHole extends StatelessWidget {
  const DocPageHole({super.key, required this.pageNumber});

  final int pageNumber;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1 / PlixC.pageGridTileRatio,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: px.surfaceContainerLow,
                borderRadius: const BorderRadius.all(Radius.circular(PlixC.pageGridTileRadius)),
                border: Border.all(color: px.line, width: PlixC.pageGridTileBorderWidth),
              ),
            ),
          ),
          const SizedBox(height: PlixSpace.s2),
          Text('$pageNumber', style: PlixType.labelSmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
        ],
      ),
    );
  }
}

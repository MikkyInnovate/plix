// Hand-written. Skeletons for loading (component.skeleton in tokens.json). Grey shapes where the content
// will land, at the same size, with a slow opacity pulse (1500 ms, down to 0.55). Remove animations shows
// them static. Groups read as one "Loading" to TalkBack; the shapes themselves are excluded.
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';

/// One skeleton shape.
class PlixSkeleton extends StatefulWidget {
  const PlixSkeleton({super.key, this.width, this.height = PlixC.skeletonLineHeight, this.radius = PlixC.skeletonRadius});

  /// Null fills the available width.
  final double? width;
  final double height;
  final double radius;

  @override
  State<PlixSkeleton> createState() => _PlixSkeletonState();
}

class _PlixSkeletonState extends State<PlixSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: PlixC.skeletonPulseDuration.round()),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 1, end: PlixC.skeletonPulseMinOpacity).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(color: px.skeleton, borderRadius: BorderRadius.circular(widget.radius)),
        ),
      ),
    );
  }
}

/// A list row while it loads: a 40 dp leading box and two lines.
class PlixSkeletonRow extends StatelessWidget {
  const PlixSkeletonRow({super.key, this.twoLine = true});

  final bool twoLine;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: twoLine ? PlixC.listRowTwoLineMinHeight : PlixC.listRowMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixC.listRowPaddingX, vertical: PlixC.listRowPaddingY),
          child: Row(
            children: [
              const PlixSkeleton(width: PlixC.listRowLeadingSize, height: PlixC.listRowLeadingSize),
              const SizedBox(width: PlixC.listRowGap),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const FractionallySizedBox(widthFactor: 0.7, child: PlixSkeleton(height: PlixC.skeletonTitleHeight)),
                    if (twoLine) ...[
                      const SizedBox(height: PlixC.skeletonGap),
                      const FractionallySizedBox(widthFactor: 0.4, child: PlixSkeleton()),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A resource card while it loads: the 72 dp thumbnail column and three lines.
class PlixSkeletonCard extends StatelessWidget {
  const PlixSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      label: 'Loading',
      child: Container(
        padding: const EdgeInsets.all(PlixSpace.s5),
        decoration: BoxDecoration(
          color: px.surface,
          borderRadius: BorderRadius.circular(PlixC.cardRadius),
          border: Border.all(color: px.line, width: PlixC.cardBorderWidth),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PlixSkeleton(width: PlixC.cardThumbnailWidth, height: PlixC.cardThumbnailWidth * PlixC.cardThumbnailRatio, radius: PlixC.cardThumbnailRadius),
            const SizedBox(width: PlixC.cardGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  FractionallySizedBox(widthFactor: 0.8, child: PlixSkeleton(height: PlixC.skeletonTitleHeight)),
                  SizedBox(height: PlixC.skeletonGap),
                  FractionallySizedBox(widthFactor: 0.5, child: PlixSkeleton()),
                  SizedBox(height: PlixC.skeletonGap * 2),
                  PlixSkeleton(width: PlixC.cardThumbnailWidth, height: PlixC.tagChipHeight, radius: PlixC.chipRadius),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

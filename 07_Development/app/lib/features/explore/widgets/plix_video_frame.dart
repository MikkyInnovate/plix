import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// What a library video looks like before it plays: a dark 16:9 screen, a play glyph in the middle and an empty
/// scrub track along the foot, so it reads as a video at a glance next to the paper thumbnails (Mikky, 2026-12-01).
/// Nothing is fetched to draw it (no poster frame, no duration).
///
/// The screen is dark in both themes, like a real one; in dark mode a hairline keeps its edge off the background.
/// [large] is S32's stage: a 64 dp play button; the card's thumbnail is small and purely decorative.
class PlixVideoFrame extends StatelessWidget {
  const PlixVideoFrame({super.key, this.width, this.large = false});

  /// Width of the frame; height follows at 16:9. Null fills the width it is given.
  final double? width;
  final bool large;

  static const double aspect = 16 / 9;

  @override
  Widget build(BuildContext context) {
    final night = Theme.of(context).brightness == Brightness.dark;
    final px = PlixTheme.of(context);
    const screen = PlixPalette.neutral900;
    const on = PlixPalette.neutral0;
    final double button = large ? PlixSpace.s13 : PlixSpace.s8;
    final double glyph = large ? PlixIcon.lg + PlixSpace.s2 : PlixIcon.sm - PlixSpace.s1;
    final radius = large ? PlixRadius.card : PlixRadius.thumbnail;
    final frame = AspectRatio(
      aspectRatio: aspect,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: screen,
          borderRadius: BorderRadius.circular(radius),
          border: night ? Border.all(color: px.line, width: 1) : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(
            children: [
              // A faint wash from the top-left, as a lit screen has; reads as glass, not as a flat black block.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [on.withValues(alpha: 0.08), on.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: button,
                  height: button,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on.withValues(alpha: large ? 0.16 : 0.14),
                    border: Border.all(color: on.withValues(alpha: 0.32), width: 1),
                  ),
                  // the triangle sits a hair right of centre, so it looks centred
                  child: Padding(
                    padding: EdgeInsets.only(left: glyph * 0.12),
                    child: Icon(PhosphorIconsFill.play, size: glyph, color: on),
                  ),
                ),
              ),
              // The scrub track, empty: nothing has played yet.
              Positioned(
                left: large ? PlixSpace.s6 : PlixSpace.s3,
                right: large ? PlixSpace.s6 : PlixSpace.s3,
                bottom: large ? PlixSpace.s6 : PlixSpace.s3,
                child: Container(
                  height: large ? PlixSpace.s1 : 1.5,
                  decoration: BoxDecoration(color: on.withValues(alpha: 0.24), borderRadius: BorderRadius.circular(PlixSpace.s1)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return width == null ? frame : SizedBox(width: width, child: frame);
  }
}

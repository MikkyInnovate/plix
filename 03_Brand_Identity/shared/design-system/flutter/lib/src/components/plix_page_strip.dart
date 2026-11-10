// Hand-written. Page preview strip and page counter (component.page-strip, component.page-counter in
// tokens.json, CR-19). S32 shows the first 3 pages; S33 counts pages while reading ("3 / 18", tabular,
// on the inverse surface so it reads over any page).
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_format.dart';

class PlixPageStrip extends StatelessWidget {
  const PlixPageStrip({super.key, required this.pages, required this.totalPages, this.onTap});

  /// The rendered first pages; the first 3 are shown.
  final List<Widget> pages;

  /// Real page count; the tail tile reads "+15 pages".
  final int totalPages;

  /// Opens the reader (S33).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final List<Widget> shown = pages.take(PlixC.pageStripCount).toList();
    final int more = totalPages - shown.length;
    Widget tile(Widget child, {required double width, Color? bg}) => SizedBox(
          width: width,
          child: AspectRatio(
            aspectRatio: 1 / PlixC.cardThumbnailRatio,
            child: Container(
              decoration: BoxDecoration(
                color: bg ?? px.surface,
                borderRadius: BorderRadius.circular(PlixC.pageStripRadius),
                border: Border.all(color: px.line, width: PlixC.cardBorderWidth),
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(PlixC.pageStripRadius), child: child),
            ),
          ),
        );
    return Semantics(
      button: onTap != null,
      label: 'Preview, first ${shown.length} of ${PlixFormat.countNoun(totalPages, 'page', 'pages')}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: LayoutBuilder(builder: (context, box) {
          // Never scrolls: the "+N pages" tail must stay on screen, so tiles shrink below page-width to fit.
          final int n = shown.length + (more > 0 ? 1 : 0);
          final double w = n == 0 ? PlixC.pageStripPageWidth : ((box.maxWidth - PlixC.pageStripGap * (n - 1)) / n).clamp(0.0, PlixC.pageStripPageWidth);
          return Row(
            children: [
              for (int i = 0; i < shown.length; i++) ...[
                if (i > 0) const SizedBox(width: PlixC.pageStripGap),
                tile(shown[i], width: w),
              ],
              if (more > 0) ...[
                const SizedBox(width: PlixC.pageStripGap),
                tile(
                  Center(child: Text('+${PlixFormat.countNoun(more, 'page', 'pages')}', textAlign: TextAlign.center, style: PlixType.titleSmall.copyWith(color: px.ink, fontFeatures: PlixType.tabular))),
                  width: w,
                  bg: px.surfaceContainer,
                ),
              ],
            ],
          );
        }),
      ),
    );
  }
}

/// "3 / 18" over the reader.
class PlixPageCounter extends StatelessWidget {
  const PlixPageCounter({super.key, required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      label: 'Page $current of $total',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: PlixC.pageCounterHeight),
        // labelMedium is 16 tall: 6 + 16 + 6 = the 28 dp chip, and it grows with the text.
        padding: const EdgeInsets.symmetric(horizontal: PlixC.pageCounterPaddingX, vertical: (PlixC.pageCounterHeight - 16) / 2),
        decoration: BoxDecoration(color: cs.inverseSurface, borderRadius: BorderRadius.circular(PlixC.pageCounterRadius)),
        child: Text('$current / $total', style: PlixType.labelMedium.copyWith(color: cs.onInverseSurface, fontFeatures: PlixType.tabular)),
      ),
    );
  }
}

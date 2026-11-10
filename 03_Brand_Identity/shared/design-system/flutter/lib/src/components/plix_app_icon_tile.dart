// Hand-written. App icon tile (component.app-icon-tile in tokens.json, CR-18). S62 App icon.
// Current (ring + tick + "Current"), earned ("Earned"), not yet earned (the 05b slot art + how to earn it +
// progress). Never a lock, never "unlock": an icon you haven't earned yet is a goal, not a gate.
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_progress.dart';
import 'plix_support.dart';

enum PlixAppIconState { current, earned, notYet }

class PlixAppIconTile extends StatelessWidget {
  const PlixAppIconTile({
    super.key,
    required this.name,
    required this.state,
    this.iconAsset,
    this.earnLine,
    this.current,
    this.target,
    this.onTap,
  });

  /// e.g. "Peek Tag".
  final String name;
  final PlixAppIconState state;

  /// The icon's composite SVG (05b app-icons) for current and earned tiles.
  final String? iconAsset;

  /// Not yet earned: voice-and-tone 4.12, e.g. "Earn this icon by helping 100 students."
  final String? earnLine;

  /// Not yet earned: the real running total and the threshold ("62 of 100 students").
  final int? current;
  final int? target;

  /// Current and earned tiles switch the icon (then show the launcher note).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final bool isCurrent = state == PlixAppIconState.current;
    final bool notYet = state == PlixAppIconState.notYet;
    final Widget icon = notYet || iconAsset == null
        ? plixArt(context, 's62-icon-slot', size: PlixC.appIconTileIconSize)
        : ExcludeSemantics(child: SvgPicture.asset(iconAsset!, width: PlixC.appIconTileIconSize, height: PlixC.appIconTileIconSize));
    final String stateWords = switch (state) {
      PlixAppIconState.current => 'Current',
      PlixAppIconState.earned => 'Earned',
      PlixAppIconState.notYet => earnLine ?? '',
    };
    final BorderRadius br = BorderRadius.circular(PlixC.appIconTileRadius);
    return Semantics(
      button: !notYet && onTap != null,
      selected: isCurrent,
      label: [name, stateWords, if (notYet && current != null && target != null) '$current of $target'].where((s) => s.isNotEmpty).join(', '),
      excludeSemantics: true,
      child: Material(
        color: isCurrent ? px.surface : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: br,
          side: isCurrent ? BorderSide(color: px.selectedBorder, width: PlixC.appIconTileCurrentBorderWidth) : BorderSide.none,
        ),
        child: InkWell(
          onTap: notYet ? null : onTap,
          borderRadius: br,
          child: SizedBox(
            width: PlixC.appIconTileWidth,
            child: Padding(
              padding: const EdgeInsets.all(PlixC.appIconTilePadding),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(height: PlixC.appIconTileGap),
                  Text(name, textAlign: TextAlign.center, style: PlixType.labelMedium.copyWith(color: px.ink)),
                  if (isCurrent)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        plixGlyph(PlixIcons.tick, px.selectedBorder, size: PlixIcon.sm),
                        const SizedBox(width: PlixSpace.s1),
                        Text('Current', style: PlixType.bodySmall.copyWith(color: px.ink)),
                      ],
                    )
                  else if (state == PlixAppIconState.earned)
                    Text('Earned', style: PlixType.bodySmall.copyWith(color: px.inkMuted))
                  else ...[
                    if (earnLine != null) Text(earnLine!, textAlign: TextAlign.center, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                    if (current != null && target != null) ...[
                      const SizedBox(height: PlixC.appIconTileGap),
                      PlixEarnProgress(current: current!, target: target!),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

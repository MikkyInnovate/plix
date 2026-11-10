// Hand-written. Celebration toast (component.celebration-toast): tier 2 and quiet wins.
// Brand ground, white text at 14 sp or more (4.64:1), 40 dp micro sticker art, one action.
// Never blocks input; one tap dismisses. Respects "Remove animations" (cross-fade, final frame).
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../generated/plix_celebration.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';

class PlixCelebrationToast extends StatelessWidget {
  const PlixCelebrationToast({
    super.key,
    required this.message,
    required this.artAsset,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  /// From voice-and-tone 4.10, e.g. "It's live. Share it."
  final String message;

  /// A 05b micro sticker, e.g. 'assets/illustration/toast-sent.svg' (app-side asset).
  final String artAsset;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  /// Fire the tier haptic once, when the toast lands.
  static Future<void> landed() => plixHaptic(PlixHaptics.published);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: GestureDetector(
        onTap: onDismiss,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: px.brand,
            borderRadius: BorderRadius.circular(PlixRadius.moment),
            boxShadow: px.elevation2,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s5, vertical: PlixSpace.s4),
              child: Row(
                children: [
                  ExcludeSemantics(child: SvgPicture.asset(artAsset, width: 40, height: 40)),
                  const SizedBox(width: PlixSpace.s5),
                  Expanded(child: Text(message, style: PlixType.titleSmall.copyWith(color: px.onBrand))),
                  if (actionLabel != null)
                    TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(foregroundColor: px.onBrand),
                      child: Text(actionLabel!),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

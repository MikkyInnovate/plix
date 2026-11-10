// Hand-written. The Scan button (component.nav-capsule.scan, v0.2.6; Mikky's locked nav, n009 S1, 2026-11-08).
// A 56 dp Liquid Glass circle (PlixNavGlass, the capsule's material) with the Phosphor `scan` glyph in ink, floating 12 dp
// above the nav capsule's right end (place it with PlixNavDock, plix_nav_bar.dart). On press it lights from under the
// finger (PlixNavPaint.pressGlow) and squeezes to 0.96.
// Library and Explore; on S12 it is "Add pages" with `file-plus`. Hidden on Leaderboard and Me and while a snackbar shows
// (pass visible: false; its place stays reserved so nothing moves). The name is for TalkBack and a long-press tooltip.
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_icons.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_nav_bar.dart';

class PlixScanButton extends StatefulWidget {
  const PlixScanButton({super.key, required this.onPressed, this.addPages = false, this.visible = true, this.solid = false});

  final VoidCallback onPressed;

  /// On S12 the button is "Add pages" with the file-plus glyph.
  final bool addPages;

  /// false on Leaderboard and Me and while a snackbar shows: fades out and scales to 0.9, untappable, hidden from TalkBack.
  final bool visible;

  /// The app's Reduce Transparency setting: the opaque nav-surface instead of glass.
  final bool solid;

  @override
  State<PlixScanButton> createState() => _PlixScanButtonState();
}

class _PlixScanButtonState extends State<PlixScanButton> {
  bool _pressed = false;
  Offset _at = const Offset(PlixC.navCapsuleScanSize / 2, PlixC.navCapsuleScanSize / 2);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final PlixNavPaint paint = PlixNavPaint.of(context);
    // Remove animations: the nav goes instant (no fade, scale, glow or press motion).
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final Duration fade = reduce ? Duration.zero : (widget.visible ? PlixMotion.stateChange.duration : PlixMotion.snackbarExit.duration);
    final Duration press = reduce ? Duration.zero : Duration(milliseconds: PlixC.navCapsulePressDuration.round());
    final String label = widget.addPages ? 'Add pages' : 'Scan';
    const double size = PlixC.navCapsuleScanSize;

    final double scale = reduce
        ? 1
        : !widget.visible
            ? PlixC.navCapsuleScanGoneScale
            : _pressed
                ? PlixC.navCapsulePressScale
                : 1;

    final Widget circle = PlixNavGlass(
      height: size,
      width: size,
      solid: widget.solid,
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.visible ? widget.onPressed : null,
          onTapDown: (TapDownDetails d) => setState(() => _at = d.localPosition),
          onHighlightChanged: (bool v) => setState(() => _pressed = v),
          customBorder: const CircleBorder(),
          // Calm chrome: no ripple. Press = the glow from under the finger + the 0.96 squeeze; keyboard focus = a focus-tinted layer.
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: px.navIcon.withValues(alpha: PlixOpacity.hover),
          focusColor: px.focus.withValues(alpha: PlixOpacity.focus),
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _pressed && !reduce ? 1 : 0,
                  duration: _pressed ? Duration.zero : PlixMotion.stateChange.duration,
                  curve: Curves.linear,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment((_at.dx / size) * 2 - 1, (_at.dy / size) * 2 - 1),
                        colors: [paint.pressGlow, paint.pressGlow.withValues(alpha: 0)],
                        stops: const [0, 0.65],
                      ),
                    ),
                  ),
                ),
              ),
              Center(
                child: ExcludeSemantics(
                  child: Icon(widget.addPages ? PlixIcons.stack : PlixIcons.scan, size: PlixC.navCapsuleIconSize, color: px.navIcon),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return IgnorePointer(
      ignoring: !widget.visible,
      child: ExcludeSemantics(
        excluding: !widget.visible,
        child: AnimatedOpacity(
          opacity: widget.visible ? 1 : 0,
          duration: fade,
          curve: Curves.linear,
          child: AnimatedScale(
            scale: scale,
            duration: _pressed ? press : fade,
            curve: PlixMotion.stateChange.curve,
            child: Tooltip(
              message: label,
              triggerMode: TooltipTriggerMode.longPress,
              excludeFromSemantics: true,
              preferBelow: false,
              decoration: BoxDecoration(color: cs.inverseSurface, borderRadius: BorderRadius.circular(PlixC.navCapsuleTooltipRadius)),
              textStyle: PlixType.labelMedium.copyWith(color: cs.onInverseSurface),
              padding: const EdgeInsets.symmetric(horizontal: PlixC.navCapsuleTooltipPaddingX, vertical: PlixC.navCapsuleTooltipPaddingY),
              child: Semantics(button: true, label: label, child: circle),
            ),
          ),
        ),
      ),
    );
  }
}

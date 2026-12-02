import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'balanced_text.dart';
import 'plix_art.dart';
import 'press_scale.dart';

/// An empty or error state as the screens draw it (`.px-empty--compact`): art without its Orchid sheet, one line, at most
/// two quiet actions.
class PlixState extends StatelessWidget {
  const PlixState({super.key, this.art, this.artWidget, required this.headline, this.body, this.actions = const [], this.hero = false});

  /// 05b id under assets/images/illustrations.
  final String? art;

  /// Instead of [art]: a slot drawing with the student's Tag, at this state's width.
  final Widget Function(double width)? artWidget;
  final String headline;
  final String? body;
  final List<Widget> actions;

  /// Tab roots on a first run: 240 art and headlineMedium.
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final double size = hero ? PlixC.emptyStateArtSize : PlixC.emptyStateArtSizeCompact;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: PlixC.emptyStateMaxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PlixC.emptyStatePaddingX, vertical: PlixSpace.s8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (art != null || artWidget != null) ...[
                artWidget?.call(size) ?? PlixArt(art!, width: size, height: size * 0.7),
                const SizedBox(height: PlixC.emptyStateGap),
              ],
              Semantics(
                header: true,
                child: BalancedText(
                  headline,
                  style: (hero ? PlixType.headlineMedium : PlixType.titleLarge).copyWith(color: px.ink),
                ),
              ),
              if (body != null) ...[
                const SizedBox(height: PlixC.emptyStateGap / 2),
                BalancedText(body!, style: PlixType.bodyLarge.copyWith(color: px.inkMuted)),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: PlixSpace.s6),
                Wrap(
                  spacing: PlixC.emptyStateActionsGap,
                  runSpacing: PlixC.emptyStateActionsGap,
                  alignment: WrapAlignment.center,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The screens' quiet pill: surface-container-low, ink, no outline, gives to 0.96. [dark] is the near-black action.
class PlixQuietButton extends StatelessWidget {
  const PlixQuietButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.dark = false,
    this.expand = false,
    this.color,
    this.height = PlixC.buttonHeight,
    this.labelStyle = PlixType.labelLarge,
    this.child,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;

  /// The screen's main action: inverse-surface.
  final bool dark;
  final bool expand;
  final Color? color;
  final double height;
  final TextStyle labelStyle;

  /// Replaces the icon and label while busy; [label] stays the spoken name.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final bool off = onTap == null;
    final Color bg = off
        ? px.ink.withValues(alpha: PlixOpacity.disabledContainer)
        : color ?? (dark ? cs.inverseSurface : px.surfaceContainerLow);
    final Color fg = off ? px.ink.withValues(alpha: PlixOpacity.disabledContent) : (dark ? cs.onInverseSurface : px.ink);
    return PressScale(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        constraints: BoxConstraints(minHeight: height, minWidth: PlixC.buttonMinWidth),
        padding: const EdgeInsets.symmetric(horizontal: PlixC.buttonPaddingX, vertical: PlixSpace.s4),
        decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
        child: DefaultTextStyle.merge(
          style: labelStyle.copyWith(color: fg),
          child: child ??
              Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: PlixC.buttonIconSize, color: fg),
                    const SizedBox(width: PlixC.buttonGap),
                  ],
                  Flexible(child: Text(label, textAlign: TextAlign.center)),
                ],
              ),
        ),
      ),
    );
  }
}

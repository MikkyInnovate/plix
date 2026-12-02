// Hand-written. The Scan & Add Action button (component.nav-capsule.scan).
// A 56 dp Liquid Glass circle (PlixNavGlass) floating 12 dp above the nav capsule's right end
// (placed with PlixNavDock, plix_nav_bar.dart).
// When expandable actions are configured (onUploadPressed / onCapturePressed), the resting icon
// is an Add (+) glyph. Tapping it triggers a lively spring bounce animation expanding two
// options upwards ("Upload material" and "Capture material"), while the Add icon smoothly rotates
// 45 degrees into a Close (x) icon. Tapping again or tapping outside smoothly collapses the menu.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_icons.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_nav_bar.dart';

class PlixScanButton extends StatefulWidget {
  const PlixScanButton({
    super.key,
    this.onPressed,
    this.onUploadPressed,
    this.onCapturePressed,
    this.onExpandedChanged,
    this.addPages = false,
    this.visible = true,
    this.solid = false,
  });

  /// Legacy direct tap callback (used when expandable actions are not configured).
  final VoidCallback? onPressed;

  /// Callback when "Upload material" option is tapped.
  final VoidCallback? onUploadPressed;

  /// Callback when "Capture material" option is tapped.
  final VoidCallback? onCapturePressed;

  /// Notified when the button expands or collapses.
  final ValueChanged<bool>? onExpandedChanged;

  /// On S12 the button represents "Add pages".
  final bool addPages;

  /// false on Leaderboard and Me and while a snackbar shows: fades out and scales to 0.9, untappable.
  final bool visible;

  /// The app's Reduce Transparency setting: the opaque nav-surface instead of glass.
  final bool solid;

  @override
  State<PlixScanButton> createState() => PlixScanButtonState();
}

class PlixScanButtonState extends State<PlixScanButton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _rotationAnimation;
  late final Animation<double> _uploadAnimation;
  late final Animation<double> _captureAnimation;
  late final Animation<double> _uploadFadeAnimation;
  late final Animation<double> _captureFadeAnimation;

  bool _isExpanded = false;
  bool _pressed = false;
  Offset _at = const Offset(PlixC.navCapsuleScanSize / 2, PlixC.navCapsuleScanSize / 2);

  bool get isExpanded => _isExpanded;

  bool get _isExpandable => widget.onUploadPressed != null || widget.onCapturePressed != null;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 220),
    );

    final CurvedAnimation curvedAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );

    // 0.0 -> 0.125 turns is exactly 45 degrees, turning '+' into 'x' with spring bounce
    _rotationAnimation = Tween<double>(begin: 0.0, end: 0.125).animate(curvedAnimation);

    // Staggered spring animations for option pills
    _captureAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.2, 1.0, curve: Curves.easeIn),
    );

    _uploadAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 1.0, curve: Curves.easeOutBack),
      reverseCurve: const Interval(0.0, 0.8, curve: Curves.easeIn),
    );

    // Dedicated fade animations strictly within [0.0, 1.0] to prevent curve assertion on overshoot
    _captureFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      reverseCurve: const Interval(0.3, 1.0, curve: Curves.easeIn),
    );

    _uploadFadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.6, curve: Curves.easeOut),
      reverseCurve: const Interval(0.1, 0.8, curve: Curves.easeIn),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) {
        if (mounted) setState(() {});
      }
    });
  }

  @override
  void didUpdateWidget(PlixScanButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.visible && _isExpanded) {
      collapse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void expand() {
    if (!_isExpanded && _isExpandable) {
      setState(() => _isExpanded = true);
      _controller.forward();
      widget.onExpandedChanged?.call(true);
    }
  }

  void collapse() {
    if (_isExpanded) {
      setState(() => _isExpanded = false);
      _controller.reverse();
      widget.onExpandedChanged?.call(false);
    }
  }

  void toggle() {
    if (_isExpanded) {
      collapse();
    } else {
      expand();
    }
  }

  void _onMainTap() {
    HapticFeedback.lightImpact();
    if (_isExpandable) {
      toggle();
    } else {
      widget.onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final PlixNavPaint paint = PlixNavPaint.of(context);
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final Duration fade = reduce
        ? Duration.zero
        : (widget.visible ? PlixMotion.stateChange.duration : PlixMotion.snackbarExit.duration);
    final Duration press = reduce ? Duration.zero : Duration(milliseconds: PlixC.navCapsulePressDuration.round());
    const double size = PlixC.navCapsuleScanSize;

    final String label = _isExpandable
        ? (_isExpanded ? 'Close' : 'Add material')
        : (widget.addPages ? 'Add pages' : 'Scan');

    final double circleScale = reduce
        ? 1.0
        : !widget.visible
            ? PlixC.navCapsuleScanGoneScale
            : _pressed
                ? PlixC.navCapsulePressScale
                : 1.0;

    final Widget circle = PlixNavGlass(
      height: size,
      width: size,
      solid: widget.solid,
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.visible ? _onMainTap : null,
          onTapDown: (TapDownDetails d) => setState(() => _at = d.localPosition),
          onHighlightChanged: (bool v) => setState(() => _pressed = v),
          customBorder: const CircleBorder(),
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
                  child: RotationTransition(
                    turns: _rotationAnimation,
                    child: Icon(
                      _isExpandable
                          ? PhosphorIconsBold.plus
                          : (widget.addPages ? PlixIcons.stack : PlixIcons.scan),
                      size: PlixC.navCapsuleIconSize,
                      color: px.navIcon,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final Widget circleWithTooltip = AnimatedScale(
      scale: circleScale,
      duration: _pressed ? press : fade,
      curve: PlixMotion.stateChange.curve,
      child: Tooltip(
        message: label,
        triggerMode: TooltipTriggerMode.longPress,
        excludeFromSemantics: true,
        preferBelow: false,
        decoration: BoxDecoration(
          color: cs.inverseSurface,
          borderRadius: BorderRadius.circular(PlixC.navCapsuleTooltipRadius),
        ),
        textStyle: PlixType.labelMedium.copyWith(color: cs.onInverseSurface),
        padding: const EdgeInsets.symmetric(
          horizontal: PlixC.navCapsuleTooltipPaddingX,
          vertical: PlixC.navCapsuleTooltipPaddingY,
        ),
        child: Semantics(button: true, label: label, child: circle),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (_isExpandable && (_isExpanded || !_controller.isDismissed)) ...[
                _buildActionPill(
                  icon: PhosphorIconsBold.uploadSimple,
                  label: 'Upload material',
                  scaleAnimation: _uploadAnimation,
                  fadeAnimation: _uploadFadeAnimation,
                  onTap: () {
                    collapse();
                    widget.onUploadPressed?.call();
                  },
                  solid: widget.solid,
                ),
                const SizedBox(height: 10),
                _buildActionPill(
                  icon: PhosphorIconsBold.camera,
                  label: 'Capture material',
                  scaleAnimation: _captureAnimation,
                  fadeAnimation: _captureFadeAnimation,
                  onTap: () {
                    collapse();
                    widget.onCapturePressed?.call();
                  },
                  solid: widget.solid,
                ),
                const SizedBox(height: 12),
              ],
              circleWithTooltip,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionPill({
    required IconData icon,
    required String label,
    required Animation<double> scaleAnimation,
    required Animation<double> fadeAnimation,
    required VoidCallback onTap,
    required bool solid,
  }) {
    return ScaleTransition(
      scale: scaleAnimation,
      alignment: Alignment.bottomRight,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.0, 0.4),
          end: Offset.zero,
        ).animate(scaleAnimation),
        child: FadeTransition(
          opacity: fadeAnimation,
          child: _ActionPillButton(
            icon: icon,
            label: label,
            onTap: onTap,
            solid: solid,
          ),
        ),
      ),
    );
  }
}

class _ActionPillButton extends StatefulWidget {
  const _ActionPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.solid = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool solid;

  @override
  State<_ActionPillButton> createState() => _ActionPillButtonState();
}

class _ActionPillButtonState extends State<_ActionPillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final paint = PlixNavPaint.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final hc = MediaQuery.highContrastOf(context);
    final bool opaque = widget.solid || hc;

    const double height = 48.0;
    final BorderRadius radius = BorderRadius.circular(height / 2);

    return Semantics(
      button: true,
      label: widget.label,
      child: AnimatedScale(
        scale: _pressed && !reduce ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: PlixMotion.stateChange.curve,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: paint.shadow,
            border: Border.all(
              color: hc ? px.navIcon : paint.hairline,
              width: hc ? PlixC.navCapsuleGlassHcRingWidth : PlixC.navCapsuleGlassHairlineWidth,
              strokeAlign: BorderSide.strokeAlignOutside,
            ),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: !opaque
                  ? ImageFilter.blur(sigmaX: PlixC.navCapsuleGlassBlur, sigmaY: PlixC.navCapsuleGlassBlur)
                  : ImageFilter.blur(sigmaX: 0, sigmaY: 0),
              child: DecoratedBox(
                decoration: opaque
                    ? BoxDecoration(color: px.navSurface)
                    : BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [paint.glassTop, paint.glassBottom],
                        ),
                      ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onTap();
                    },
                    onHighlightChanged: (v) => setState(() => _pressed = v),
                    borderRadius: radius,
                    splashFactory: NoSplash.splashFactory,
                    hoverColor: px.navIcon.withValues(alpha: PlixOpacity.hover),
                    focusColor: px.focus.withValues(alpha: PlixOpacity.focus),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: px.navIcon.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              widget.icon,
                              size: 18,
                              color: px.navIcon,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            widget.label,
                            style: PlixType.labelLarge.copyWith(
                              color: px.navIcon,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// The one frame S02, S03, S04 and S08 share (PM 2026-11-08): a plain back arrow in a 48 row (none on the first step), or
/// "Interests" when it's opened from Me; the title and line; then Skip bottom-left and a 56-tall Continue.
class OnboardingFrame extends StatelessWidget {
  const OnboardingFrame({
    super.key,
    required this.title,
    required this.lede,
    required this.children,
    required this.onContinue,
    this.onSkip,
    this.isEdit = false,
    this.backTo,
    this.overlay,
    this.controller,
    this.scrolls = true,
  });

  final String title;
  final String lede;

  /// What follows the title, inside the scroll.
  final List<Widget> children;

  /// Null disables the button.
  final VoidCallback? onContinue;
  final VoidCallback? onSkip;
  final bool isEdit;

  /// The question before this one; null on the first. A resumed first run has no page under it to pop to.
  final String? backTo;

  /// Drawn over the scroll (the S04 rail).
  final Widget? overlay;
  final ScrollController? controller;

  /// False gives the first child the rest of the height (S04's own list, S08's dial).
  final bool scrolls;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final head = Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s2, PlixSpace.insetScreen, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: PlixType.headlineLarge.copyWith(color: px.ink))),
          const SizedBox(height: PlixSpace.s4),
          Text(lede, style: PlixType.bodyLarge.copyWith(color: px.inkMuted)),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: px.background,
      appBar: isEdit
          ? AppBar(
              toolbarHeight: PlixC.appBarHeight,
              leading: IconButton(tooltip: 'Back to Me', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
              titleSpacing: PlixC.appBarTitleGap,
              title: Text('Interests', style: PlixType.headlineSmall.copyWith(color: px.ink)),
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isEdit)
              SizedBox(
                height: backTo != null ? PlixSpace.touchTarget : PlixSpace.s6,
                child: backTo != null
                    ? Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IconButton(
                          tooltip: 'Back',
                          icon: Icon(PlixIcons.back, color: px.ink),
                          onPressed: () => context.canPop() ? context.pop() : context.go(backTo!),
                        ),
                      )
                    : null,
              ),
            Expanded(
              child: scrolls
                  ? Stack(
                      children: [
                        ListView(
                          controller: controller,
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.only(bottom: PlixSpace.s8),
                          children: [head, ...children],
                        ),
                        if (overlay != null) Positioned.fill(child: overlay!),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [head, for (final c in children) Expanded(child: c)],
                    ),
            ),
            _Foot(isEdit: isEdit, onSkip: onSkip, onContinue: onContinue),
          ],
        ),
      ),
    );
  }
}

class _Foot extends StatelessWidget {
  const _Foot({required this.isEdit, required this.onSkip, required this.onContinue});

  final bool isEdit;
  final VoidCallback? onSkip;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final double gesture = math.max<double>(MediaQuery.viewPaddingOf(context).bottom, PlixSpace.s6);
    return Container(
      padding: EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s5, PlixSpace.insetScreen, gesture),
      decoration: BoxDecoration(color: px.background, border: Border(top: BorderSide(color: px.line))),
      child: Row(
        children: [
          if (!isEdit && onSkip != null) ...[
            TextButton(
              onPressed: onSkip,
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget)),
              child: const Text('Skip'),
            ),
            const SizedBox(width: PlixSpace.s7),
          ],
          Expanded(child: OnboardingButton(label: isEdit ? 'Save' : 'Continue', onTap: onContinue)),
        ],
      ),
    );
  }
}

/// Every onboarding main button: 56 tall with an 18 label (Mikky 2026-11-09).
class OnboardingButton extends StatelessWidget {
  const OnboardingButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => PlixLift(
        enabled: onTap != null,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(PlixSpace.s12),
            textStyle: PlixType.titleLarge,
            side: onTap == null ? BorderSide.none : null,
          ),
          child: Text(label),
        ),
      );
}

/// The check a chosen tile earns, after its dark has arrived.
class TileCheck extends StatelessWidget {
  const TileCheck({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final spec = PlixMotion.of(PlixMotion.stateChange, reduce: MediaQuery.disableAnimationsOf(context));
    return AnimatedOpacity(
      opacity: on ? 1 : 0,
      duration: spec.duration,
      curve: on ? const Interval(0.5, 1) : Curves.linear,
      child: Icon(PlixIcons.checkCircleFill, size: PlixIcon.md, color: Theme.of(context).colorScheme.onInverseSurface),
    );
  }
}

/// Step to step, the next card comes up from below (Mikky n020): it rises on a nav-scan-fall spring with rounded top
/// corners while the page under it gives to 0.96 and dims. Back is the reverse. Remove animations: a 150 ms cross-fade.
class RisePage<T> extends CustomTransitionPage<T> {
  const RisePage({required super.child, super.key, super.name})
      : super(
          transitionDuration: const Duration(milliseconds: 586),
          reverseTransitionDuration: const Duration(milliseconds: 586),
          transitionsBuilder: _build,
        );

  static final SpringSimulation _fall = SpringSimulation(PlixMotion.navScanFall, 0, 1, 0);
  static double ease(double t) => t >= 1 ? 1 : _fall.x(t * 0.586).clamp(0.0, 1.0);

  static Widget _build(BuildContext context, Animation<double> a, Animation<double> b, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return FadeTransition(opacity: a, child: child);
    final scrim = Theme.of(context).colorScheme.scrim;
    return AnimatedBuilder(
      animation: Listenable.merge([a, b]),
      builder: (context, child) {
        double v(Animation<double> x) => x.status == AnimationStatus.reverse ? 1 - ease(1 - x.value) : ease(x.value);
        final double up = v(a), under = v(b);
        final moving = a.value < 1;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            if (moving && up > 0) Positioned.fill(child: ColoredBox(color: scrim.withValues(alpha: 0.12 * (up < 0.85 ? up / 0.85 : (1 - up) / 0.15)))),
            FractionalTranslation(
              translation: Offset(0, 1 - up),
              child: Transform.scale(
                scale: 1 - 0.04 * under,
                child: ClipRRect(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(moving ? PlixRadius.sheet : 0)),
                  child: child,
                ),
              ),
            ),
          ],
        );
      },
      child: child,
    );
  }
}

/// S01 hands over to S01b with a fade, over the bare ground.
class FadePage<T> extends CustomTransitionPage<T> {
  const FadePage({required super.child, super.key, super.name})
      : super(
          transitionDuration: PlixDurations.medium,
          reverseTransitionDuration: PlixDurations.short,
          transitionsBuilder: _fade,
        );

  static Widget _fade(BuildContext context, Animation<double> a, Animation<double> b, Widget child) =>
      FadeTransition(opacity: a, child: RiseUnder(animation: b, child: child));
}

/// The page under a rising card gives to 0.96.
class RiseUnder extends StatelessWidget {
  const RiseUnder({super.key, required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, c) => Transform.scale(scale: 1 - 0.04 * RisePage.ease(animation.value), child: c),
      child: child,
    );
  }
}

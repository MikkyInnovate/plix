import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// plixTheme plus the app-level decisions that aren't in tokens.json yet: the push/pop motion (Prototypes/README
/// "Navigation") and the n092 menu style (components.css `.px-menu`).
ThemeData plixAppTheme(Brightness brightness) {
  final base = plixTheme(brightness);
  final px = base.extension<PlixTheme>()!;
  return base.copyWith(
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.iOS: PlixPushTransitions(swipeBack: true),
      TargetPlatform.macOS: PlixPushTransitions(swipeBack: true),
      TargetPlatform.android: PlixPushTransitions(),
      TargetPlatform.fuchsia: PlixPushTransitions(),
      TargetPlatform.linux: PlixPushTransitions(),
      TargetPlatform.windows: PlixPushTransitions(),
    }),
    // `.px-sl`: a flat pressed tint, no ripple.
    splashFactory: NoSplash.splashFactory,
    // Every plain text field (notes in Send and Report, search sheets…) gets the shared field look: a step-off fill and
    // a 1 dp hairline instead of the dark field-border outline (Mikky, 2026-12-01: "off outline").
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      fillColor: brightness == Brightness.dark ? px.surfaceContainer : px.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixC.inputRadius), borderSide: BorderSide(color: px.lineStrong)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixC.inputRadius), borderSide: BorderSide(color: px.lineStrong)),
      disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(PlixC.inputRadius), borderSide: BorderSide(color: px.line)),
    ),
    menuTheme: MenuThemeData(
      style: base.menuTheme.style!.copyWith(
        // white, no outline, one soft shadow because it floats (Mikky, n092)
        backgroundColor: WidgetStatePropertyAll(brightness == Brightness.dark ? px.surfaceContainer : px.surface),
        side: const WidgetStatePropertyAll(BorderSide.none),
        // the DS lift (elevation.lift-rest: a soft key and a wide ambient), not Material's dark elevation-8 shadow
        elevation: const WidgetStatePropertyAll(6),
        shadowColor: WidgetStatePropertyAll(base.colorScheme.scrim.withValues(alpha: brightness == Brightness.dark ? 0.5 : 0.14)),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(PlixRadius.card)))),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(
      style: (base.menuButtonTheme.style ?? const ButtonStyle()).copyWith(
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        iconColor: WidgetStatePropertyAll(px.ink),
      ),
    ),
  );
}

/// The push: the new page slides in from the right over 400 ms (container easing) while the old one moves 28% left
/// and dims 12%; a pop is the reverse in 300 ms (proto.js `slide`). Remove animations: a 150 ms cross-fade.
class PlixPushTransitions extends PageTransitionsBuilder {
  const PlixPushTransitions({this.swipeBack = false});

  /// Drag from the left edge to go back (iOS). Android has its own back gesture.
  final bool swipeBack;

  static const double _parallax = -0.28;
  static const double _dim = 0.12;

  @override
  Duration get transitionDuration => PlixDurations.long;

  @override
  Duration get reverseTransitionDuration => PlixDurations.medium;

  @override
  DelegatedTransitionBuilder? get delegatedTransition => null;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    // A finger drives the page 1:1: the gesture's own progress must not be eased.
    final bool finger = route.popGestureInProgress;
    Animation<double> eased(Animation<double> a) => finger
        ? a
        : a.drive(CurveTween(
            curve: a.status == AnimationStatus.reverse ? PlixMotion.stateChange.curve.flipped : PlixMotion.container.curve,
          ));
    final inA = eased(animation);
    final outA = eased(secondaryAnimation);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final double side = rtl ? -1 : 1;
    final scrim = Theme.of(context).colorScheme.scrim;

    Widget page = child;
    if (swipeBack && !route.isFirst) page = _EdgeSwipeBack<T>(route: route, child: page);
    return SlideTransition(
      position: Tween<Offset>(begin: Offset.zero, end: Offset(_parallax * side, 0)).animate(outA),
      transformHitTests: false,
      child: SlideTransition(
        position: Tween<Offset>(begin: Offset(side, 0), end: Offset.zero).animate(inA),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            page,
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: outA,
                  builder: (context, _) => outA.value == 0
                      ? const SizedBox.shrink()
                      : ColoredBox(color: scrim.withValues(alpha: _dim * outA.value)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// iOS edge swipe, driven by the route's own controller through the framework's Cupertino gesture: the detector is
/// private, so its page builder wraps a child whose slide is already done here (a still animation goes in).
class _EdgeSwipeBack<T> extends StatelessWidget {
  const _EdgeSwipeBack({required this.route, required this.child});

  final PageRoute<T> route;
  final Widget child;

  @override
  Widget build(BuildContext context) => CupertinoRouteTransitionMixin.buildPageTransitions<T>(
        route,
        context,
        kAlwaysCompleteAnimation,
        kAlwaysDismissedAnimation,
        child,
      );
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';
import '../../ui/liquid_logo.dart';
import 'plix_lockup.dart';

/// Where a first run picks up: the question it had reached, or the intro.
String firstRunRoute(String? step) => switch (step) {
      'S02' => R.s02,
      'S03' => R.s03,
      'S04' => R.s04,
      'S08' => R.s08,
      'S08b' => R.s08b,
      _ => R.s01b,
    };

/// S01 Splash · Version C "Resolve" (n001, Mikky 2026-11-08).
///
/// Timeline:
/// 1. 0 - 100 ms: Hold system splash (112 dp symbol centred on full window). The iOS launch screen shows that symbol at
///    16 % (the empty vessel S00 fills), so over 0 - 150 ms the sticker comes up from 16 % to full.
/// 2. 100 - 600 ms: Icon glides into horizontal lockup as wordmark slides out from behind.
/// 3. 160 - 360 ms: Wordmark fades in (opacity 0 -> 1).
/// 4. 700 - 850 ms: Lockup exits (opacity 1 -> 0, scale 1 -> 0.96).
/// 5. 850 - 1050 ms: Hand-off to destination route. Tap anywhere skips!
class S01SplashScreen extends StatefulWidget {
  const S01SplashScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S01SplashScreen> createState() => _S01SplashScreenState();
}

class _S01SplashScreenState extends State<S01SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _moveAnim;
  late final Animation<double> _wordFadeAnim;
  late final Animation<double> _exitFadeAnim;
  late final Animation<double> _exitScaleAnim;
  late final Animation<double> _inAnim;

  bool _skipped = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    // 0 -> 150 ms: from the launch screen's faint symbol to the full one
    _inAnim = CurvedAnimation(parent: _controller, curve: const Interval(0, 0.16, curve: Curves.easeOut));

    // 100 -> 600 ms: Move curve (emphasized decelerate: 0.05, 0.7, 0.1, 1.0)
    _moveAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.10, 0.63, curve: PlixLockup.glideCurve),
    );

    // 160 -> 360 ms: Wordmark fade in (standard: 0.2, 0, 0, 1)
    _wordFadeAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.16, 0.38, curve: PlixLockup.wordCurve),
    );

    // 700 -> 850 ms: Lockup exit fade out
    _exitFadeAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.74, 0.89, curve: Curves.easeOut),
      ),
    );

    // 700 -> 850 ms: Lockup exit scale (1.0 -> 0.96)
    _exitScaleAnim = Tween<double>(begin: 1.0, end: PlixLockup.exitScale).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.74, 0.89, curve: Curves.easeOut),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateNext();
      }
    });

    _controller.forward();
  }

  void _skip() {
    if (_skipped) return;
    _skipped = true;
    _controller.stop();
    _navigateNext();
  }

  void _navigateNext() {
    if (!mounted) return;
    final session = widget.session;
    final link = session.takePendingLink();
    if (link != null) return context.go(link);
    if (session.needsOnboarding) return context.go(firstRunRoute(session.onboardingStep));
    context.go(session.documentCount > 0 ? R.s10 : R.s30);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: Scaffold(
        // Dark: neutral 950, the approved ground for the logo.
        backgroundColor: dark ? PlixPalette.neutral950 : PlixTheme.of(context).background,
        body: Semantics(
          label: 'Plix',
          image: true,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Center(
                child: Opacity(
                  opacity: _exitFadeAnim.value,
                  child: Transform.scale(
                    scale: reduce ? 1 : _exitScaleAnim.value,
                    child: PlixLockup(
                      dark: dark,
                      glide: reduce ? 1 : _moveAnim.value,
                      word: _wordFadeAnim.value,
                      sticker: LiquidLogo.emptyOpacity + (1 - LiquidLogo.emptyOpacity) * _inAnim.value,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

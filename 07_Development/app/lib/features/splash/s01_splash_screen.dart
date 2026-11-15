import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/session.dart';
import '../../router/routes.dart';

/// S01 Splash · Version C "Resolve" (n001, Mikky 2026-11-08).
///
/// Timeline:
/// 1. 0 - 100 ms: Hold system splash (112 dp symbol centred on full window).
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

  bool _skipped = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    // 100 -> 600 ms: Move curve (emphasized decelerate: 0.05, 0.7, 0.1, 1.0)
    _moveAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.10, 0.63, curve: Cubic(0.05, 0.7, 0.1, 1.0)),
    );

    // 160 -> 360 ms: Wordmark fade in (standard: 0.2, 0, 0, 1)
    _wordFadeAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.16, 0.38, curve: Cubic(0.2, 0, 0, 1)),
    );

    // 700 -> 850 ms: Lockup exit fade out
    _exitFadeAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.74, 0.89, curve: Curves.easeOut),
      ),
    );

    // 700 -> 850 ms: Lockup exit scale (1.0 -> 0.96)
    _exitScaleAnim = Tween<double>(begin: 1.0, end: 0.96).animate(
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
    final link = session.pendingLink;
    if (link != null) {
      context.go(link);
      return;
    }
    if (!session.onboardingSeen) {
      context.go(R.s02);
      return;
    }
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
    final ground = dark ? const Color(0xFF110C11) : Colors.white;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: Scaffold(
        backgroundColor: ground,
        body: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final exitOpacity = _exitFadeAnim.value;
            final exitScale = _exitScaleAnim.value;
            final moveProgress = _moveAnim.value;
            final wordOpacity = _wordFadeAnim.value;

            return Center(
              child: Opacity(
                opacity: exitOpacity,
                child: Transform.scale(
                  scale: exitScale,
                  child: SizedBox(
                    width: 240,
                    height: 120,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // When at rest initially, symbol is centered and 112 dp.
                        // In the horizontal lockup, the sticker is positioned on the left and scaled to ~56 dp.
                        // Wordmark slides out from behind the sticker.
                        Positioned(
                          left: 70 + (moveProgress * 20),
                          child: Opacity(
                            opacity: wordOpacity,
                            child: Transform.translate(
                              offset: Offset((1.0 - moveProgress) * -30, 0),
                              child: Text(
                                'plix',
                                style: TextStyle(
                                  fontFamily: 'SNPro',
                                  fontSize: 46,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.5,
                                  color: dark ? Colors.white : const Color(0xFF161416),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Sticker Icon: Centred at start, glides to left
                        Positioned(
                          left: (1.0 - moveProgress) * 64 + (moveProgress * 12),
                          child: Transform.scale(
                            scale: (1.0 - moveProgress) * 1.35 + (moveProgress * 0.85),
                            child: SvgPicture.asset(
                              'assets/images/logo/symbol/plix-symbol.svg',
                              width: 64,
                              height: 64,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

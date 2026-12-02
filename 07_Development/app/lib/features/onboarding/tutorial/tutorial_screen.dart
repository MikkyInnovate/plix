import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../router/routes.dart';
import '../../../ui/press_scale.dart';
import 'tutorial_gate.dart';
import 'tutorial_motion.dart';
import 'tutorial_scenes.dart';

/// The sign-up tutorial, version A · Animated story (09_Launch/picks/signup-tutorial.html, Mikky's pick, 2026-12-01).
/// Four full-screen scenes on soft tints where the 05b stickers act it out: notes fly into a phone; the camera flashes a
/// page out, PDF and Drive join; the page drops into a folder that locks; it's shared, copies fly to five classmates
/// and a point ticks up.
///
/// Plays like Stories: bars at the top, each scene ~6–8 s then the next (~27 s in all). Tap the right of the stage for
/// next, the left for back, hold to pause; Skip is always there; the last scene ends on Start exploring. Remove
/// animations: each scene's last frame, still, with Back and Next. A screen reader gets the same manual buttons, and
/// each caption is read as it changes.
///
/// Shown once, after S07's setting-up moment (see [TutorialGate]); then Explore with a banner pointing at the guide.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key, this.onFinish});

  /// What Start exploring and Skip do ([skipped] for Skip). By default: Explore, and the banner.
  final void Function(bool skipped)? onFinish;

  /// The short copy (Mikky, 2026-12-01: the longer headlines were "too long").
  static const List<(String, String)> copy = [
    ('Find your notes', 'Notes and past questions from students at your school.'),
    ('Bring yours in', 'Scan pages, or import a PDF or Drive link.'),
    ('Kept private', 'Only you see it until you publish.'),
    ('Help, earn points', 'Classmates open your notes, you climb Top.'),
  ];

  /// Straight to Explore: the "How Plix works" card is right there, no extra banner (Mikky, 2026-12-01).
  static void finish(BuildContext context) => context.go(R.s30);

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> with SingleTickerProviderStateMixin {
  static const int _last = 3;
  late final AnimationController _clock = AnimationController(vsync: this, duration: _dur(0))
    ..addListener(_onTick)
    ..addStatusListener(_onStatus);

  int _beat = 0;
  bool _paused = false;
  bool _ended = false; // the last scene has played out: Start exploring
  bool _plusOne = false; // the +1 haptic has fired for this play of the last scene
  bool _started = false;
  bool _done = false;

  Timer? _holdTimer;
  bool _held = false;
  double _downX = 0;

  static Duration _dur(int n) => Duration(milliseconds: TutorialStage.durations[n]);

  bool get _still => MediaQuery.disableAnimationsOf(context);

  /// No auto-advance: Remove animations, or a screen reader driving.
  bool get _manual => _still || MediaQuery.accessibleNavigationOf(context);

  double get _t => _clock.value * TutorialStage.durations[_beat];

  @override
  void initState() {
    super.initState();
    TutorialGate.markSeen();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _show(0, tick: false);
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _clock.dispose();
    super.dispose();
  }

  void _show(int n, {bool tick = true}) {
    if (tick && n != _beat) HapticFeedback.selectionClick();
    setState(() {
      _beat = n;
      _paused = false;
      _ended = false;
      _plusOne = false;
    });
    _clock.duration = _dur(n);
    if (_still) {
      _clock.value = 1; // the scene's last frame
    } else {
      _clock.forward(from: 0);
    }
  }

  void _onTick() {
    if (_beat == _last && !_plusOne && !_still && _t >= TutorialStage.plusOneAt) {
      _plusOne = true;
      HapticFeedback.lightImpact();
    }
  }

  void _onStatus(AnimationStatus s) {
    if (s != AnimationStatus.completed || _manual || !mounted) return;
    if (_beat < _last) {
      _show(_beat + 1);
    } else {
      setState(() => _ended = true);
    }
  }

  void _next() {
    if (_done) return;
    if (_beat < _last) return _show(_beat + 1);
    if (_manual) return;
    _clock.value = 1; // the last scene: jump to its end, Start exploring
  }

  void _back() {
    if (_done) return;
    _show(_beat > 0 ? _beat - 1 : 0, tick: _beat > 0);
  }

  void _setPaused(bool p) {
    if (_still || _ended) return;
    setState(() => _paused = p);
    if (p) {
      _clock.stop();
    } else if (!_clock.isCompleted) {
      _clock.forward();
    }
  }

  void _finish(bool skipped) {
    if (_done) return;
    _done = true;
    _clock.stop();
    final f = widget.onFinish;
    if (f != null) return f(skipped);
    TutorialScreen.finish(context);
  }

  // ---------- tap / hold on the stage ----------
  void _down(PointerDownEvent e) {
    _downX = e.localPosition.dx;
    _held = false;
    _holdTimer?.cancel();
    _holdTimer = Timer(const Duration(milliseconds: 240), () {
      _held = true;
      _setPaused(true);
    });
  }

  void _up(PointerUpEvent e, double width) {
    final timer = _holdTimer;
    if (timer == null) return;
    timer.cancel();
    _holdTimer = null;
    if (_held) return _setPaused(false);
    if (_paused) return _setPaused(false);
    _downX < width * 0.3 ? _back() : _next();
  }

  void _cancel(PointerCancelEvent e) {
    _holdTimer?.cancel();
    _holdTimer = null;
    if (_held) _setPaused(false);
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowRight) {
      _next();
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      _back();
    } else if (k == LogicalKeyboardKey.escape) {
      _finish(true);
    } else if (k == LogicalKeyboardKey.space) {
      _setPaused(!_paused);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// The scene's tint (`.A-t[data-beat]`): sky, butter, aqua, then Orchid for the payoff.
  static Color tint(PlixTheme px, int beat, bool dark) {
    final bg = px.background;
    return switch (beat) {
      0 => Color.lerp(bg, PlixTagColors.sky.bg, dark ? 0.12 : 0.30)!,
      1 => Color.lerp(bg, PlixTagColors.butter.bg, dark ? 0.10 : 0.30)!,
      2 => Color.lerp(bg, PlixTagColors.aqua.bg, dark ? 0.10 : 0.26)!,
      _ => dark ? Color.lerp(bg, PlixPalette.orchid700, 0.34)! : PlixPalette.orchid100,
    };
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final still = _still, manual = _manual;
    final pad = MediaQuery.paddingOf(context);
    final (title, line) = TutorialScreen.copy[_beat];
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'How Plix works',
      child: Focus(
        autofocus: true,
        onKeyEvent: _key,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: tint(px, _beat, dark)),
          duration: still ? PlixMotion.reduced.duration : const Duration(milliseconds: 700),
          curve: TutEase.soft,
          builder: (context, bg, child) => Material(color: bg, child: child),
          child: Padding(
            padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: PlixSpace.s4),
                // Stories bars
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: _clock,
                      builder: (context, _) => Row(children: [
                        for (var i = 0; i <= _last; i++) ...[
                          if (i > 0) const SizedBox(width: PlixSpace.s2),
                          Expanded(child: _Bar(value: i < _beat ? 1 : (i > _beat ? 0 : (still ? 1 : _clock.value)), ink: px.ink)),
                        ],
                      ]),
                    ),
                  ),
                ),
                // label, pause, Skip
                Padding(
                  padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen - 2, PlixSpace.s1, PlixSpace.s2, 0),
                  child: SizedBox(
                    height: PlixSpace.touchTarget,
                    child: Row(children: [
                      ExcludeSemantics(child: Text('How Plix works', style: PlixType.labelLarge.copyWith(color: px.inkMuted, fontWeight: FontWeight.w700))),
                      const Spacer(),
                      if (!still && !_ended)
                        IconButton(
                          onPressed: () => _setPaused(!_paused),
                          tooltip: _paused ? 'Play' : 'Pause',
                          icon: Icon(_paused ? PhosphorIconsFill.play : PhosphorIconsFill.pause, size: PlixIcon.md, color: px.ink.withValues(alpha: 0.75)),
                        ),
                      Semantics(
                        button: true,
                        label: 'Skip',
                        hint: 'Close How Plix works and go to Explore',
                        excludeSemantics: true,
                        child: TextButton(
                          onPressed: () => _finish(true),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget),
                            foregroundColor: px.ink.withValues(alpha: 0.75),
                            textStyle: PlixType.titleSmall.copyWith(fontSize: 15),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text('Skip'),
                        ),
                      ),
                    ]),
                  ),
                ),
                // stage + captions: tap right for next, left for back, hold to pause
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) => Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _down,
                      onPointerUp: (e) => _up(e, box.maxWidth),
                      onPointerCancel: _cancel,
                      child: Stack(children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: PlixSpace.s4),
                              child: FittedBox(
                                alignment: Alignment.bottomCenter,
                                child: AnimatedBuilder(
                                  animation: _clock,
                                  builder: (context, _) => TutorialStage(key: ValueKey(_beat), beat: _beat, t: _t, still: still),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: PlixSpace.s5),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetSheet),
                            // room for a two-line title and line, so the stage doesn't jump; larger text grows it
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 132),
                              child: Semantics(
                                liveRegion: true,
                                container: true,
                                label: '$title. $line',
                                excludeSemantics: true,
                                child: AnimatedBuilder(
                                  animation: _clock,
                                  builder: (context, _) => _Caption(title: title, line: line, t: still ? 9999 : _t, px: px),
                                ),
                              ),
                            ),
                          ),
                        ]),
                        if (_paused)
                          Positioned(
                            top: PlixSpace.s2,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s5, vertical: 5),
                                decoration: ShapeDecoration(color: cs.inverseSurface, shape: const StadiumBorder()),
                                child: Text('Paused', style: PlixType.labelMedium.copyWith(color: cs.onInverseSurface, fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
                // foot
                Padding(
                  padding: const EdgeInsets.fromLTRB(PlixSpace.s7, PlixSpace.s4, PlixSpace.s7, PlixSpace.s7),
                  child: SizedBox(height: PlixSpace.s12, child: _foot(px, manual)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _foot(PlixTheme px, bool manual) {
    final last = _beat == _last;
    if (manual) {
      return Row(children: [
        if (_beat > 0) ...[
          _SoftButton(icon: PhosphorIconsRegular.arrowLeft, label: 'Back', onTap: _back),
          const SizedBox(width: PlixSpace.s4),
        ],
        Expanded(
          child: last
              ? _GlossyButton(label: 'Start exploring', onTap: () => _finish(false))
              : _GlossyButton(label: 'Next', onTap: _next),
        ),
      ]);
    }
    if (_ended) return _GlossyButton(label: 'Start exploring', onTap: () => _finish(false));
    return Center(
      child: ExcludeSemantics(
        child: Text('Tap to go on · hold to pause', style: PlixType.labelMedium.copyWith(color: px.inkMuted, fontSize: 12.5)),
      ),
    );
  }
}

/// The caption rises in with each scene (`.a-copy .ln`: 550 ms soft, the line 80 ms after the title).
class _Caption extends StatelessWidget {
  const _Caption({required this.title, required this.line, required this.t, required this.px});

  final String title, line;
  final double t;
  final PlixTheme px;

  Widget _rise(double delay, Widget child) {
    final p = TutEase.soft.transform(((t - delay) / 550).clamp(0.0, 1.0));
    return Opacity(opacity: p, child: Transform.translate(offset: Offset(0, 14 * (1 - p)), child: child));
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _rise(0, Text(title, style: PlixType.headlineLarge.copyWith(color: px.ink, fontWeight: FontWeight.w800, height: 1.12))),
          const SizedBox(height: PlixSpace.s4),
          _rise(80, Text(line, style: PlixType.bodyLarge.copyWith(color: px.inkMuted, height: 1.45))),
        ],
      );
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.ink});
  final double value;
  final Color ink;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: SizedBox(
          height: 4,
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(color: ink.withValues(alpha: 0.16)),
            FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: value.clamp(0.0, 1.0), child: ColoredBox(color: ink)),
          ]),
        ),
      );
}

/// The main action (`.main`): glossy Orchid, on-brand label.
class _GlossyButton extends StatelessWidget {
  const _GlossyButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return PressScale(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: PlixSpace.s12,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(PlixSpace.s12 / 2),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.46, 1],
            colors: [Color.lerp(px.brand, PlixPalette.grey0, 0.22)!, px.brand, Color.lerp(px.brand, PlixPalette.grey1000, 0.14)!],
          ),
          boxShadow: [BoxShadow(color: px.brand.withValues(alpha: 0.7), offset: const Offset(0, 8), blurRadius: 18, spreadRadius: -6)],
        ),
        child: Text(label, style: PlixType.titleMedium.copyWith(color: px.onBrand, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

/// Back in manual mode (`.soft`): a round, quiet button.
class _SoftButton extends StatelessWidget {
  const _SoftButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return PressScale(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        width: PlixSpace.s12,
        height: PlixSpace.s12,
        decoration: BoxDecoration(shape: BoxShape.circle, color: px.ink.withValues(alpha: 0.07)),
        child: Icon(icon, size: PlixIcon.lg, color: px.ink),
      ),
    );
  }
}

/// The tutorial's route: fades in over the setting-up moment; leaving, it slides up off Explore like the picks file
/// (`.tut.gone`, 700 ms soft). Remove animations: a fade both ways.
class TutorialRoutePage<T> extends Page<T> {
  const TutorialRoutePage({required this.child, super.key, super.name});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => PageRouteBuilder<T>(
        settings: this,
        opaque: true,
        transitionDuration: PlixDurations.medium,
        reverseTransitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (context, a, b) => child,
        transitionsBuilder: (context, a, b, child) {
          if (MediaQuery.disableAnimationsOf(context) || a.status != AnimationStatus.reverse) {
            return FadeTransition(opacity: a, child: child);
          }
          return SlideTransition(
            position: Tween(begin: const Offset(0, -1.04), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: TutEase.soft.flipped)),
            child: child,
          );
        },
      );
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:plix_design_system/plix_design_system.dart';
import '../../../annotate/annotate.dart';

/// S08b's semester pick (Mikky 2026-12-01, version C of 09_Launch/picks/semester.html, "make it neater"): the pick
/// reads above at display size with the full name under it, over a wide pill with three stops and an ink thumb you tap
/// or drag. The thumb snaps on a spring with a small squash; the big label pops in on every change.
class SemesterSlider extends StatefulWidget {
  const SemesterSlider({super.key, required this.index, required this.touched, required this.onChanged});

  /// 0 first, 1 second, 2 both.
  final int index;

  /// False greys the big label: the slider rests on Both until the student answers.
  final bool touched;
  final ValueChanged<int> onChanged;

  static const names = ['First semester', 'Second semester', 'Both semesters'];
  static const stops = ['1st', '2nd', 'Both'];
  static const _big = [('1', 'st'), ('2', 'nd'), ('Both', '')];

  @override
  State<SemesterSlider> createState() => _SemesterSliderState();
}

class _SemesterSliderState extends State<SemesterSlider> with TickerProviderStateMixin {
  static const int _last = 2;
  static const double _inset = PlixSpace.s2; // thumb gap inside the track
  static const Duration _popTime = Duration(milliseconds: 620); // a visible bubble pop (Mikky, 2026-12-01)

  late final AnimationController _pos = AnimationController.unbounded(vsync: this, value: widget.index.toDouble())..addListener(_moved);
  late final AnimationController _squash = AnimationController(vsync: this, duration: PlixDurations.long);
  late final AnimationController _pop = AnimationController(vsync: this, duration: _popTime, value: 1);
  final FocusNode _focus = FocusNode(debugLabel: 'Semester');

  late int _shown = widget.index;
  late int _target = widget.index;
  bool _focused = false;
  bool _drag = false;
  double _grab = 0;
  double _seg = 1;

  bool get _reduce => MediaQuery.disableAnimationsOf(context);

  @override
  void didUpdateWidget(SemesterSlider old) {
    super.didUpdateWidget(old);
    if (widget.index != _target && !_drag) _go(widget.index, commit: false);
  }

  @override
  void dispose() {
    _pos.dispose();
    _squash.dispose();
    _pop.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// While dragging, the label follows the thumb: each stop it crosses ticks and pops. A tap or key has already shown
  /// its target, so the spring passing a stop on the way says nothing.
  void _moved() {
    if (!_drag) return;
    final r = _pos.value.round().clamp(0, _last);
    if (r == _shown) return;
    _show(r);
    _target = r;
    widget.onChanged(r);
  }

  void _show(int r) {
    HapticFeedback.selectionClick();
    setState(() => _shown = r);
    // the pop always plays (a phone with Reduce Motion on got no pop at all: Mikky, 2026-12-01 "the bubble pop is not
    // there"); reduce motion only makes it shorter and smaller
    _pop.duration = _reduce ? const Duration(milliseconds: 280) : _popTime;
    _pop.forward(from: 0);
    annotateLog('semester pop ${SemesterSlider.stops[r]} reduceMotion=$_reduce');
  }

  void _go(int i, {bool commit = true, bool dragged = false, double velocity = 0}) {
    final t = i.clamp(0, _last);
    _target = t;
    if (commit) widget.onChanged(t);
    // The label jumps straight to the target; a tap on the stop already showing still answers, so it still pops.
    if (t != _shown || (commit && !dragged)) _show(t);
    if (_reduce) {
      _pos.value = t.toDouble();
      return;
    }
    if (commit) _squash.forward(from: 0);
    _pos.animateWith(SpringSimulation(PlixMotion.navLensLead, _pos.value, t.toDouble(), velocity));
  }

  double _rubber(double x) => x < 0 ? x * 0.3 : (x > _last ? _last + (x - _last) * 0.3 : x);

  void _dragStart(DragStartDetails d) {
    _pos.stop();
    _drag = true;
    final x = d.localPosition.dx - _inset, p = _pos.value * _seg;
    _grab = (x >= p && x <= p + _seg) ? x - p : _seg / 2;
  }

  void _dragUpdate(DragUpdateDetails d) {
    final raw = (d.localPosition.dx - _inset - _grab) / _seg;
    _pos.value = _reduce ? raw.round().clamp(0, _last).toDouble() : _rubber(raw);
  }

  void _dragEnd(DragEndDetails d) {
    _drag = false;
    final v = (d.primaryVelocity ?? 0) / _seg;
    _go((_pos.value + v.clamp(-8.0, 8.0) * 0.12).round(), dragged: true, velocity: v.clamp(-8.0, 8.0));
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    int? to;
    if (k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.arrowUp) to = _target + 1;
    if (k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.arrowDown) to = _target - 1;
    if (k == LogicalKeyboardKey.home) to = 0;
    if (k == LogicalKeyboardKey.end) to = _last;
    if (to == null) return KeyEventResult.ignored;
    _go(to);
    return KeyEventResult.handled;
  }

  /// Squash then settle: wide and low at 35 %, back by the end.
  ({double x, double y}) get _squashScale {
    final t = _squash.isAnimating ? _squash.value : 0.0;
    final k = t < 0.35 ? Curves.easeOut.transform(t / 0.35) : 1 - Curves.easeInOut.transform((t - 0.35) / 0.65);
    return (x: 1 + 0.2 * k, y: 1 - 0.14 * k); // a squishier bubble (Mikky, 2026-12-01)
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final t = _target;
    return Semantics(
      slider: true,
      label: 'Semester',
      value: SemesterSlider.names[t],
      increasedValue: SemesterSlider.names[math.min(t + 1, _last)],
      decreasedValue: SemesterSlider.names[math.max(t - 1, 0)],
      onIncrease: () => _go(t + 1),
      onDecrease: () => _go(t - 1),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // the plain label again, and a confetti burst on every pick (Mikky, 2026-12-01: "restore what we have; when they
            // click 1st or 2nd it should pop, like confetti popping")
            SizedBox(height: 132, child: _confettiReadout(px)),
            const SizedBox(height: PlixSpace.s7),
            Focus(
              focusNode: _focus,
              onKeyEvent: _key,
              onFocusChange: (f) => setState(() => _focused = f),
              child: SizedBox(height: PlixSpace.s12, child: _track(px)),
            ),
          ],
        ),
      ),
    );
  }

  /// The big pick with its full name under it; on each pick the label springs up and a ring of confetti bursts out.
  Widget _confettiReadout(PlixTheme px) => AnimatedBuilder(
        animation: _pop,
        builder: (context, _) {
          final t = _pop.value;
          final scale = _reduce ? 0.9 + 0.1 * t : 0.5 + 0.5 * const ElasticOutCurve(0.55).transform(t);
          return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
            if (!_reduce && t < 1)
              Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: ConfettiBurstPainter(t: t, seed: _shown * 7 + 3)))),
            Transform.scale(
              scale: scale,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _big(px, _shown),
                const SizedBox(height: PlixSpace.s1),
                Text(SemesterSlider.names[_shown], style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
              ]),
            ),
          ]);
        },
      );

  Widget _big(PlixTheme px, int i) {
    final (n, sup) = SemesterSlider._big[i];
    final c = widget.touched ? px.ink : px.inkMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(n, style: PlixType.displayLarge.copyWith(color: c)),
        if (sup.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: PlixSpace.s3, left: PlixSpace.s1),
            child: Text(sup, style: PlixType.headlineSmall.copyWith(color: c, fontWeight: FontWeight.w800)),
          ),
      ],
    );
  }

  Widget _labels(Color color) => Row(
        children: [
          for (final s in SemesterSlider.stops)
            Expanded(child: Center(child: Text(s, style: PlixType.titleMedium.copyWith(color: color, fontWeight: FontWeight.w700)))),
        ],
      );

  Widget _track(PlixTheme px) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        _seg = (w - _inset * 2) / SemesterSlider.stops.length;
        const radius = BorderRadius.all(Radius.circular(PlixRadius.full));
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            _focus.requestFocus();
            _go(((d.localPosition.dx - _inset) / _seg).floor());
          },
          onHorizontalDragStart: _dragStart,
          onHorizontalDragUpdate: _dragUpdate,
          onHorizontalDragEnd: _dragEnd,
          onHorizontalDragCancel: () {
            if (!_drag) return; // the tap won the gesture
            _drag = false;
            _go(_pos.value.round(), dragged: true);
          },
          child: AnimatedBuilder(
            animation: Listenable.merge([_pos, _squash]),
            builder: (context, _) {
              final sq = _squashScale;
              const double h = PlixSpace.s12 - _inset * 2;
              final base = Rect.fromLTWH(_inset + _pos.value * _seg, _inset, _seg, h);
              final thumb = Rect.fromCenter(center: base.center, width: base.width * sq.x, height: h * sq.y);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: px.surfaceContainer, borderRadius: radius))),
                  Positioned.fill(child: _labels(px.inkMuted)),
                  Positioned.fromRect(
                    rect: thumb,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: px.ink,
                        borderRadius: radius,
                        // neutral, not the Orchid-tinted lift (Mikky, 2026-12-01: the purple haze reads "off")
                        boxShadow: [BoxShadow(color: PlixPalette.neutral950.withValues(alpha: 0.18), blurRadius: PlixSpace.s4, offset: const Offset(0, PlixSpace.s1))],
                      ),
                    ),
                  ),
                  // the stop labels turn to the page colour where the thumb covers them
                  Positioned.fill(child: ClipPath(clipper: _PillClip(thumb), child: _labels(px.background))),
                  if (_focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional)
                    Positioned.fill(
                      left: -PlixSpace.s2,
                      top: -PlixSpace.s2,
                      right: -PlixSpace.s2,
                      bottom: -PlixSpace.s2,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(borderRadius: radius, border: Border.all(color: px.focus, width: PlixSpace.s1)),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        );
      });
}

class _PillClip extends CustomClipper<Path> {
  const _PillClip(this.rect);

  final Rect rect;

  @override
  Path getClip(Size size) => Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)));

  @override
  bool shouldReclip(_PillClip old) => old.rect != rect;
}


/// A short confetti burst from the middle: Tag-coloured bits fly out, fall a little, spin and fade (about 0.6 s).
class ConfettiBurstPainter extends CustomPainter {
  ConfettiBurstPainter({required this.t, required this.seed});

  final double t;
  final int seed;

  static final _colors = [
    PlixTagColors.butter.bg, PlixTagColors.apricot.bg, PlixTagColors.coral.bg, PlixTagColors.aqua.bg,
    PlixTagColors.sky.bg, PlixTagColors.iris.bg, PlixPalette.orchid500,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final rnd = math.Random(seed);
    final out = Curves.easeOutCubic.transform(t);
    final fade = 1 - Curves.easeIn.transform(t);
    for (var i = 0; i < 26; i++) {
      final a = (i / 26) * math.pi * 2 + rnd.nextDouble() * 0.4;
      final dist = (60 + rnd.nextDouble() * 70) * out;
      final drop = 28 * t * t; // a little gravity
      final p = c + Offset(math.cos(a) * dist * 1.3, math.sin(a) * dist * 0.8 + drop);
      final paint = Paint()..color = _colors[i % _colors.length].withValues(alpha: fade);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a + t * 6 * (i.isEven ? 1 : -1));
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, 3.2, paint);
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -2, 8, 4), const Radius.circular(1.5)), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiBurstPainter old) => old.t != t || old.seed != seed;
}

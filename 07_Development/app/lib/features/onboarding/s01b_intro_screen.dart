import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';
import '../../ui/plix_art.dart';
import 'onboarding_frame.dart';

/// S01b · Intro (Mikky 2026-11-09): the page of notes bounces in and the study stickers burst out of it. The words and the
/// button are there from the first frame. Remove animations: the art fades in over 150 ms.
class S01bIntroScreen extends StatefulWidget {
  const S01bIntroScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S01bIntroScreen> createState() => _S01bIntroScreenState();
}

/// (file, x % and y % of the art area, size % of the art unit, tilt in degrees).
typedef _Sticker = (String, double, double, double, double);

class _S01bIntroScreenState extends State<S01bIntroScreen> with SingleTickerProviderStateMixin {
  static const _Sticker _hero = ('looking-for/lecture-notes', 50, 67, 42, -4);
  static const List<_Sticker> _field = [
    ('looking-for/study-materials', 50, 28, 27, 4),
    ('looking-for/past-questions', 18, 46, 27, -9),
    ('looking-for/textbooks', 82, 46, 27, 8),
    ('subjects/physics', 50, 47, 13, -12),
    ('subjects/economics', 25, 26, 15, -5),
    ('subjects/statistics', 75, 27, 15, 7),
    ('subjects/geography', 11, 71, 18, 6),
    ('subjects/law', 89, 71, 18, -6),
    ('subjects/mathematics', 11, 14, 18, -8),
    ('subjects/english', 89, 15, 16, 11),
    ('subjects/accounting', 31, 8, 16, 9),
    ('subjects/electrical-and-electronics-engineering', 50, 8, 14, -6),
    ('subjects/biochemistry', 69, 8, 17, -7),
    ('subjects/medicine-and-surgery', 12, 92, 17, -7),
    ('subjects/chemistry', 31, 92, 15, 8),
    ('subjects/microbiology', 50, 94, 15, 5),
    ('subjects/philosophy', 69, 92, 15, -6),
    ('subjects/computer-science', 88, 92, 18, 6),
  ];

  // This screen's own beats (no token): the flight, the burst and its stagger. Settle is motion.sticker-settle.
  static const double _flight = 760, _burst = 700, _gap = 16;
  static const Cubic _fall = Cubic(0.5, 0, 1, 0.6), _rise = Cubic(0, 0.4, 0.5, 1);
  static double get _settle => PlixMotion.stickerSettle.duration.inMilliseconds.toDouble();

  late final double _total = _burst + (_field.length - 1) * _gap + _settle;
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: _total.ceil()));
  bool _started = false;

  @override
  void initState() {
    super.initState();
    widget.session.setOnboardingStep('S01b');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) _c.duration = PlixMotion.reduced.duration;
    _start();
  }

  /// The stickers are ready before they move, so nothing pops in half way.
  Future<void> _start() async {
    final dark = Theme.of(context).brightness == Brightness.dark;
    await Future.wait([for (final s in [_hero, ..._field]) PlixArt.preload(s.$1, dark: dark)]);
    if (mounted) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double get _ms => _c.value * _total;

  static double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  /// CSS keyframes with their own easing per span.
  static double _frames(double t, List<(double, double, Curve)> k) {
    for (var i = 0; i < k.length - 1; i++) {
      if (t <= k[i + 1].$1) {
        final v = k[i].$3.transform(_seg(t, k[i].$1, k[i + 1].$1));
        return k[i].$2 + (k[i + 1].$2 - k[i].$2) * v;
      }
    }
    return k.last.$2;
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final tall = MediaQuery.sizeOf(context).height >= 720;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final double gesture = math.max<double>(MediaQuery.viewPaddingOf(context).bottom, PlixSpace.s6);
    return Scaffold(
      backgroundColor: px.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => LayoutBuilder(
                    builder: (context, box) => reduce ? Opacity(opacity: _c.value, child: _art(box.biggest, done: true)) : _art(box.biggest),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s4, PlixSpace.insetScreen, 0),
              child: Column(
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Missed class?\nGet the notes.',
                      textAlign: TextAlign.center,
                      style: (tall ? PlixType.displayMedium : PlixType.displaySmall).copyWith(color: px.ink),
                    ),
                  ),
                  const SizedBox(height: PlixSpace.s3),
                  Text(
                    'Scan your notes, find what other students shared, and get thanked for helping.',
                    textAlign: TextAlign.center,
                    style: PlixType.titleLarge.copyWith(color: px.inkMuted, fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
            Padding(
              // the text sits clear of the button, not on it (Mikky, 2026-12-01: "bring it up a bit")
              padding: EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s9, PlixSpace.insetScreen, gesture),
              child: SizedBox(
                width: double.infinity,
                child: OnboardingButton(label: 'Get started', onTap: () => context.push(R.s02)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _art(Size area, {bool done = false}) {
    final double unit = math.min(area.width, area.height * 0.72);
    Offset at(_Sticker s) => Offset(area.width * s.$2 / 100, area.height * s.$3 / 100);
    final heroAt = at(_hero);
    final order = [..._field]..sort((a, b) => (at(a) - heroAt).distance.compareTo((at(b) - heroAt).distance));
    Widget put(_Sticker s, {Offset shift = Offset.zero, double sx = 1, double sy = 1, required double turn, double opacity = 1}) {
      final c = at(s);
      final double w = unit * s.$4 / 100;
      return Positioned(
        left: c.dx - w / 2,
        top: c.dy - w / 2,
        width: w,
        height: w,
        child: Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: shift,
            child: Transform.rotate(
              angle: turn * math.pi / 180,
              child: Transform.scale(scaleX: sx, scaleY: sy, child: PlixArt(s.$1)),
            ),
          ),
        ),
      );
    }

    final children = <Widget>[];
    for (final s in _field) {
      final i = order.indexOf(s);
      final double delay = _burst + i * _gap;
      if (done) {
        children.add(put(s, turn: s.$5));
        continue;
      }
      if (_ms < delay) continue;
      final v = PlixMotion.stickerSettle.curve.transform(_seg(_ms, delay, delay + _settle));
      final double spin = (i.isOdd ? 1 : -1) * (24 + (i * 7) % 16).toDouble();
      children.add(put(
        s,
        shift: (heroAt - at(s)) * (1 - v),
        sx: 0.3 + 0.7 * v,
        sy: 0.3 + 0.7 * v,
        turn: s.$5 + spin * (1 - v),
        opacity: _seg(_ms, delay, delay + PlixDurations.instant.inMilliseconds),
      ));
    }

    if (done) {
      children.add(put(_hero, turn: _hero.$5));
    } else {
      // The page of notes: drops in from the top left, bounces once, lands in the middle.
      final t = _seg(_ms, 0, _flight);
      final x = _frames(t, const [(0, -0.62, _fall), (0.42, -0.2, _rise), (0.74, 0.11, _fall), (1, 0, Curves.linear)]);
      final y = _frames(t, const [(0, -0.98, _fall), (0.42, 0.2, _rise), (0.74, -0.09, _fall), (1, 0, Curves.linear)]);
      final turn = _frames(t, const [(0, -50, Curves.linear), (0.42, -18, Curves.linear), (0.74, 10, Curves.linear), (1, -4, Curves.linear)]);
      double sx = _frames(t, const [(0, 0.8, Curves.linear), (0.42, 1.12, Curves.linear), (0.74, 1, Curves.linear), (1, 1, Curves.linear)]);
      double sy = _frames(t, const [(0, 0.8, Curves.linear), (0.42, 0.86, Curves.linear), (0.74, 1, Curves.linear), (1, 1, Curves.linear)]);
      if (_ms > _flight) {
        final v = PlixMotion.stickerSettle.curve.transform(_seg(_ms, _flight, _flight + _settle));
        sx = 1.14 + (1 - 1.14) * v;
        sy = 0.88 + (1 - 0.88) * v;
      }
      if (_c.value > 0) children.add(put(_hero, shift: Offset(x * area.width, y * area.height), sx: sx, sy: sy, turn: turn));
    }
    return Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: children);
  }
}

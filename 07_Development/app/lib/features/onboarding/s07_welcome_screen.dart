import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';
import '../../ui/plix_art.dart';
import '../../ui/plix_state.dart';
import 's07_setting_up.dart';
import 'tutorial/tutorial_gate.dart';
import 'unbox_sound.dart';

/// S07 · Welcome to Plix, the first-run unboxing (n031, n040): drag the tab down, the tape peels, the flaps open, the logo
/// rises out and the box falls away. Plays once, ever. Remove animations: a 150 ms cross-fade, nothing moves.
///
/// Polish (Mikky's device notes, 2026-12-01): the tab is never cut by the strip clip; until it's touched it nudges
/// down every few seconds while the arrows printed on the tape run downward with it; the opening pops (a synthesised
/// sound in the ambient category + a medium impact); the title and line rise in, staggered, as the view folds open.
///
/// The idea (a finger-driven unboxing) comes from Pinterest pin 667517976059648025, posted by Angel Villadiego (as
/// displayed; original creator unverified). Art and staging are ours (05b_Illustration/svg/welcome).
class S07WelcomeScreen extends StatefulWidget {
  const S07WelcomeScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S07WelcomeScreen> createState() => _S07WelcomeScreenState();
}

enum _Stage { idle, dragging, returning, finishing, reveal, end, out }

class _Sp {
  _Sp(this.x, {this.min});
  double x, v = 0, target = 0;
  final double? min;
  SpringDescription? cfg;
  VoidCallback? done;

  bool get moving => cfg != null;

  void set(double to) {
    x = target = to;
    v = 0;
    cfg = null;
    done = null;
  }

  void to(double t, SpringDescription c, [VoidCallback? onDone]) {
    target = t;
    cfg = c;
    done = onDone;
  }

  void step(double dt) {
    final c = cfg;
    if (c == null) return;
    final n = math.max(1, (dt * 240).ceil());
    final h = dt / n;
    for (var i = 0; i < n; i++) {
      v += (-c.stiffness * (x - target) - c.damping * v) * h;
      x += v * h;
    }
    final lo = min;
    if (lo != null && x < lo) {
      x = lo;
      v = math.max(0, v);
    }
    if ((x - target).abs() < 0.15 && v.abs() < 2) {
      x = target;
      v = 0;
      cfg = null;
      final d = done;
      done = null;
      d?.call();
    }
  }
}

class _S07WelcomeScreenState extends State<S07WelcomeScreen> with SingleTickerProviderStateMixin {
  // Geometry in dp on the 402 x 874 stage (S07-welcome/index.js).
  static const Size _stageSize = Size(402, 874);
  static const double _foldTop = 216, _boxH = 340, _ratio = 0.78, _tMax = _boxH / _ratio, _tabRest = 222, _cx = 201, _hinge = 556;
  static const double _threshold = 0.55 * _tMax, _anchorX = 50, _anchorY = 136, _stripEnd = 110;
  static const double _stick = 24, _stickT = 11, _give = 0.93;
  /// The tab alone, cut from `welcome/tape-flap(-dark).svg` (same 104 x 186 box, same coordinates; only the shadow grey
  /// differs in dark). The strip is clipped at the fold, and at rest the fold runs through the tab, which used to cut
  /// the tab's top off. So the clip now only cuts the strip, and the whole tab is drawn over it, every frame.
  static String _tabSvg(bool dark) => '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 104 186" width="104" height="186">'
      '<rect x="20" y="117" width="84" height="66" rx="21" fill="${dark ? '#2D2D2D' : '#C2C2C2'}"/>'
      '<rect x="8" y="103" width="84" height="66" rx="21" fill="#FFFFFF"/>'
      '<rect x="15" y="110" width="70" height="52" rx="14" fill="#F2786E"/>'
      '<path d="M39 131L50 143L61 131" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" fill="none"/>'
      '<rect x="72" y="114" width="9" height="44" rx="4" fill="#D46B5E"/></svg>';
  static const double _logoW = 200, _logoH = _logoW * (424.84 / 419.38), _logoEnd = 262 + _logoH / 2, _logoStart = 640, _logoS = 0.72;

  static const Map<String, Size> _size = {
    'box-bed': Size(288, 364), 'flap-left-out': Size(133, 340), 'flap-right-out': Size(132, 340), 'flap-left-in': Size(74, 362), //
    'flap-right-in': Size(74, 362), 'tape': Size(46, 340), 'tape-flap': Size(104, 186), 'box-front': Size(402, 286),
    'shred-a': Size(189, 118), 'shred-b': Size(199, 108), 'shred-c': Size(176, 93), 'shred-d': Size(202, 139), //
    'shred-e': Size(182, 133), 'shred-f': Size(192, 95),
  };

  /// (art, strip centre in the art, where it rests), back to front.
  static const List<(String, Offset, Offset)> _shreds = [
    ('shred-f', Offset(93, 44.5), Offset(204, 634)),
    ('shred-d', Offset(98.4, 66.9), Offset(96, 668)),
    ('shred-b', Offset(96.6, 51.2), Offset(306, 658)),
    ('shred-a', Offset(91.5, 56.2), Offset(98, 730)),
    ('shred-c', Offset(85.1, 43.6), Offset(208, 740)),
    ('shred-e', Offset(88.4, 64), Offset(306, 730)),
  ];

  // The reveal, in ms from the moment the tape is off.
  static const double _flapAt = 80, _flapGap = 70, _fast = 150, _short = 200, _medium = 300, _longer = 500;
  static const double _viewAt = _flapAt + _flapGap + _fast + _short, _riseAt = _viewAt + _medium, _fallAt = _riseAt + _short + 60;
  /// The words rise in as the view folds open, the line one flap-gap behind the title.
  static const double _titleAt = _viewAt, _ledeAt = _titleAt + _flapGap, _titleRise = 16;

  // The idle cue: a nudge, then every [_cueEvery] ms until the tab is touched; the printed arrows sweep with it.
  static const double _cueFirst = 1100, _cueEvery = 2600, _cueSweep = 900, _arrowsTop = 288, _arrowGap = 15;

  late final Ticker _ticker;
  Duration _last = Duration.zero;

  _Stage _stage = _Stage.idle;
  final _Sp _t = _Sp(0, min: 0);
  final _Sp _ly = _Sp(_logoStart), _ls = _Sp(_logoS), _tugX = _Sp(0), _tugY = _Sp(0);
  double _lateral = 0;
  double _clock = 0; // ms since the reveal
  bool _risen = false, _landed = false, _felt = false, _crossed = false;
  double _wordsAt = double.infinity, _endMs = 0, _idleMs = 0, _fade = 1;
  bool _cueOn = true; // false for good once the tab has been touched
  double _nextHint = _cueFirst, _cueMs = double.infinity, _cueFade = 1;
  final UnboxSound _sound = UnboxSound();
  Widget? _tabArtCache;
  bool? _tabArtDark;
  Widget get _tabArt {
    if (_tabArtDark != _dark) {
      _tabArtDark = _dark;
      _tabArtCache = SvgPicture.string(_tabSvg(_dark), width: 104, height: 186, fit: BoxFit.fill, excludeFromSemantics: true);
    }
    return _tabArtCache!;
  }
  bool _ready = false;

  double _dragBase = 0, _dragY = 0, _dragX = 0, _moved = 0;
  int _downAt = 0;

  bool get _reduce => MediaQuery.disableAnimationsOf(context);
  bool get _dark => Theme.of(context).brightness == Brightness.dark;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    _sound.load();
    _tutorial = TutorialGate.shouldShow(); // read now, so landing never waits on it
  }

  /// Whether How Plix works (the sign-up tutorial) plays between here and Explore: once, ever.
  late final Future<bool> _tutorial;

  /// After the setting-up moment (or straight from Start exploring when there's nothing to set up): the tutorial the
  /// first time, Explore after that.
  void _land() {
    if (!TutorialGate.eligible) {
      context.go(R.s30);
      return;
    }
    _tutorial.then((show) {
      if (mounted) context.go(show ? R.tutorial : R.s30);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ready) _preload();
  }

  Future<void> _preload() async {
    PlixArt.preload('books-shelf-sticker', dark: _dark); // the setting-up moment's sticker, warmed but never waited on
    await Future.wait([for (final id in _size.keys) PlixArt.preload('welcome/$id', dark: _dark)]);
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _sound.dispose();
    super.dispose();
  }

  static double _resist(double d) => d <= 0 ? 0 : (d < _stick ? d * _stickT / _stick : _stickT + (d - _stick) * _give);
  static double _unresist(double t) => t <= _stickT ? t * _stick / _stickT : _stick + (t - _stickT) / _give;

  void _tick(Duration now) {
    final double dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = now;
    if (_stage == _Stage.out || !_ready) return;
    for (final s in [_t, _ly, _ls, _tugX, _tugY]) {
      s.step(dt);
    }
    if (_stage == _Stage.idle && !_reduce) _hint(dt * 1000);
    _cueMs += dt * 1000;
    if (!_cueOn && _cueFade > 0) _cueFade = math.max(0, _cueFade - dt * 1000 / PlixDurations.fast.inMilliseconds);
    if (_stage == _Stage.reveal) {
      _clock += dt * 1000;
      if (!_risen && _clock >= _riseAt) {
        _risen = true;
        _ly.set(_logoStart);
        _ls.set(_logoS);
        _ly.to(_logoEnd, PlixMotion.navScanRise, () => _wordsAt = _clock);
        _ls.to(1, PlixMotion.navScanRise);
      }
      if (_risen && !_felt && _ly.x <= _logoEnd + 6) {
        _felt = true;
        plixHaptic(PlixHaptics.celebrationLand);
      }
      if (_clock >= _wordsAt + 400 && !_landed) {
        _landed = true;
        _stage = _Stage.end;
      }
    } else if (_stage == _Stage.end) {
      _endMs += dt * 1000;
      if (_fade < 1) _fade = math.min(1, _fade + dt * 1000 / PlixMotion.reduced.duration.inMilliseconds);
    }
    setState(() {});
  }

  /// The tab nudges down once in a while (the arrows on the tape run with it), and stops once it has been touched.
  void _hint(double dt) {
    if (!_cueOn || _t.moving) return;
    _idleMs += dt;
    if (_idleMs < _nextHint) return;
    _idleMs = 0;
    _nextHint = _cueEvery;
    _cueMs = 0;
    _t.to(18, PlixMotion.navLensTrail, () => _stage == _Stage.idle ? _t.to(0, PlixMotion.navLensTrail) : null);
  }

  void _touched() => _cueOn = false;

  /// The tape is off: the pop, felt and heard, on the frame the flaps start to open.
  void _opened() {
    HapticFeedback.mediumImpact();
    _sound.play();
  }

  void _finish() {
    if (const {_Stage.finishing, _Stage.reveal, _Stage.end, _Stage.out}.contains(_stage)) return;
    _touched();
    if (_reduce) {
      _opened();
      _stage = _Stage.end;
      _fade = 0;
      _ly.set(_logoEnd);
      _ls.set(1);
      return setState(() {});
    }
    _stage = _Stage.finishing;
    _lateral = 0;
    if (!_crossed) HapticFeedback.selectionClick();
    _t.to(_tMax, PlixMotion.navLensTrail, () {
      _stage = _Stage.reveal;
      _clock = 0;
      _opened();
    });
  }

  void _down(Offset p) {
    if (_stage != _Stage.idle && _stage != _Stage.returning) return;
    _touched();
    if (_reduce) return _finish();
    _dragBase = _unresist(_t.x);
    _t.set(_t.x);
    _stage = _Stage.dragging;
    _crossed = _t.x >= _threshold;
    _dragX = p.dx;
    _dragY = p.dy;
    _moved = 0;
    _downAt = DateTime.now().millisecondsSinceEpoch;
  }

  void _move(Offset p) {
    if (_stage != _Stage.dragging) return;
    final dx = p.dx - _dragX, dy = p.dy - _dragY;
    _moved = math.max(_moved, math.sqrt(dx * dx + dy * dy));
    _lateral = dx.clamp(-60.0, 60.0);
    final t = math.max<double>(0, _resist(_dragBase + dy));
    if (t >= _tMax) {
      _t.set(_tMax);
      return _finish();
    }
    if (!_crossed && t >= _threshold) {
      _crossed = true;
      HapticFeedback.selectionClick();
    } else if (t < _threshold) {
      _crossed = false;
    }
    setState(() => _t.set(t));
  }

  void _up(double velocity) {
    if (_stage != _Stage.dragging) return;
    final tap = _moved < 6 && DateTime.now().millisecondsSinceEpoch - _downAt < 320;
    final flick = velocity > 1100 && _t.x > 80;
    if (tap || _t.x >= _threshold || flick) return _finish();
    _stage = _Stage.returning;
    _lateral = 0;
    _t.to(0, PlixMotion.navLensTrail, () {
      if (_stage == _Stage.returning) _stage = _Stage.idle;
    });
  }

  bool _settingUp = false;

  /// Start exploring or Skip. A deep link goes straight there; otherwise, when Explore has a real first load to do, the
  /// setting-up moment covers it (S07SettingUp) and hands Explore the result.
  void _explore() {
    if (_stage == _Stage.out) return;
    _stage = _Stage.out;
    widget.session.setWelcomeSeen();
    final link = widget.session.takePendingLink();
    if (link != null) return context.go(link);
    if (!S07SettingUp.hasWork(widget.session)) return _land();
    setState(() => _settingUp = true);
  }

  // ---------- timeline helpers ----------
  double _seg(double start, double length, [Curve c = Curves.linear]) => c.transform(((_clock - start) / length).clamp(0.0, 1.0));

  Widget _art(String id, Offset at, {Matrix4? m, Alignment origin = Alignment.center, double opacity = 1, double clipTop = 0}) {
    final s = _size[id]!;
    Widget w = PlixArt('welcome/$id', width: s.width, height: s.height, fit: BoxFit.fill);
    if (clipTop > 0) w = ClipRect(clipper: _Below(clipTop), child: w);
    if (m != null) w = Transform(transform: m, alignment: origin, child: w);
    if (opacity < 1) w = Opacity(opacity: opacity, child: w);
    return Positioned(left: at.dx, top: at.dy, width: s.width, height: s.height, child: w);
  }

  /// An origin given in px of a [w] x [h] box.
  static Alignment _origin(double x, double y, double w, double h) => Alignment(x / w * 2 - 1, y / h * 2 - 1);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    if (_settingUp) {
      return Scaffold(
        backgroundColor: px.background,
        body: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: _reduce ? PlixMotion.reduced.duration : PlixDurations.medium,
          curve: PlixEasing.standard,
          builder: (context, o, child) => Opacity(opacity: o, child: child),
          child: S07SettingUp(session: widget.session, onDone: _land),
        ),
      );
    }
    return Scaffold(
        backgroundColor: px.background,
        body: !_ready
            ? null
            : LayoutBuilder(builder: (context, box) {
                final k = math.min(box.maxWidth / _stageSize.width, box.maxHeight / _stageSize.height);
                return Center(
                  child: SizedBox(
                    width: _stageSize.width * k,
                    height: _stageSize.height * k,
                    child: FittedBox(
                      child: SizedBox.fromSize(size: _stageSize, child: Stack(clipBehavior: Clip.none, children: _layers(context))),
                    ),
                  ),
                );
              }),
    );
  }

  List<Widget> _layers(BuildContext context) {
    final px = PlixTheme.of(context);
    final play = _stage.index < _Stage.reveal.index;
    final reveal = _stage == _Stage.reveal;
    final end = _stage == _Stage.end || _stage == _Stage.out;
    final t = _t.x;
    final fold = _foldTop + t * _ratio;
    const accel = PlixEasing.emphasizedAccelerate, decel = PlixEasing.emphasizedDecelerate;
    final boxOpacity = end ? 1 - _fade : 1.0;

    final out = <Widget>[];
    if (play || reveal || boxOpacity > 0) {
      // ---- the box from above
      final lo = reveal ? 1 - _seg(_flapAt, _fast, accel) : 1.0, ro = reveal ? 1 - _seg(_flapAt + _flapGap, _fast, accel) : 1.0;
      final li = reveal ? _seg(_flapAt + _fast, _medium + _short, PlixEasing.settle) : 0.0;
      final ri = reveal ? _seg(_flapAt + _flapGap + _fast, _medium + _short, PlixEasing.settle) : 0.0;
      final view = reveal ? _seg(_viewAt, _medium + _short, decel) : 0.0;
      final viewLinear = reveal ? _seg(_viewAt, _medium + _short) : 0.0;
      final topOpacity = reveal ? (view < 0.8 ? 1.0 : ((1 - view) / 0.2).clamp(0.0, 1.0)) : boxOpacity;
      if (viewLinear < 1) {
        out.add(Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: topOpacity,
              child: Transform(
                alignment: _origin(_cx, _hinge, _stageSize.width, _stageSize.height),
                transform: Matrix4.diagonal3Values(1, 1 - 0.98 * view, 1),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _art('box-bed', const Offset(61, 208)),
                    _art('flap-left-in', const Offset(9, 208), m: Matrix4.diagonal3Values(li, 1, 1), origin: _origin(60, 181, 74, 362)),
                    _art('flap-right-in', const Offset(325, 208), m: Matrix4.diagonal3Values(ri, 1, 1), origin: _origin(8, 181, 74, 362)),
                    _art('flap-left-out', const Offset(69, 216), m: Matrix4.diagonal3Values(lo, 1, 1), origin: Alignment.centerLeft),
                    _art('flap-right-out', const Offset(201, 216), m: Matrix4.diagonal3Values(ro, 1, 1), origin: Alignment.centerRight),
                    _art('tape', const Offset(178, 216), clipTop: math.max(0, fold - _foldTop), opacity: reveal ? 1 - _seg(0, _short) : 1),
                  ],
                ),
              ),
            ),
          ),
        ));
      }
    }

    // ---- the logo: only moved and scaled evenly (logo rules)
    if ((reveal && _risen) || end) {
      final bob = end && !_reduce ? -PlixSpace.s2 * 0.5 * (1 - math.cos(_endMs / 4000 * math.pi)) : 0.0;
      out.add(Positioned(
        left: _cx - _logoW / 2 + _tugX.x,
        top: _ly.x - _logoH / 2 + _tugY.x + bob,
        width: _logoW,
        height: _logoH,
        child: Opacity(
          opacity: end ? _fade : 1,
          child: GestureDetector(
            onPanUpdate: end && !_reduce
                ? (d) {
                    double rubber(double v) => v.sign * math.min(90, v.abs());
                    _tugX.set(rubber(_tugX.x + d.delta.dx * 0.34));
                    _tugY.set(rubber(_tugY.x + d.delta.dy * 0.34));
                  }
                : null,
            onPanEnd: (_) {
              _tugX.to(0, PlixMotion.navScanRise);
              _tugY.to(0, PlixMotion.navScanRise);
            },
            child: Transform.scale(
              scale: _ls.x,
              child: SvgPicture.asset('assets/images/logo/symbol/plix-symbol.svg', semanticsLabel: 'Plix', width: _logoW, height: _logoH),
            ),
          ),
        ),
      ));
    }

    // ---- the front wall opens out of the fold, then falls away
    if (reveal && _clock >= _viewAt) {
      final open = 0.02 + 0.98 * _seg(_viewAt, _longer, decel);
      final fall = 420 * _seg(_fallAt, _medium + _short, accel);
      if (fall < 420) {
        out.add(IgnorePointer(
          child: Transform.translate(
            offset: Offset(0, fall),
            child: Stack(
              children: [
                const SizedBox.expand(),
                _art('box-front', const Offset(0, _hinge - 70), m: Matrix4.diagonal3Values(1, open, 1), origin: _origin(_cx, 70, 402, 286)),
              ],
            ),
          ),
        ));
      }
    }

    // ---- the torn notes tumble to the bottom
    if ((reveal && _clock >= _fallAt) || end) {
      for (final (i, (id, c, rest)) in _shreds.indexed) {
        double dx = 0, dy = 0, o = end ? _fade : 1;
        if (reveal) {
          final v = _seg(_fallAt + i * 26, 660, PlixEasing.settle);
          final fx = (_cx - rest.dx) * 0.55, fy = 560 - rest.dy - 30.0 * (i % 2);
          if (v < 0.32) {
            final u = v / 0.32;
            dx = fx + (fx * 0.3 - fx) * u;
            dy = fy + (fy * 0.25 - 44 - fy) * u;
            o = u.clamp(0.0, 1.0);
          } else {
            final u = (v - 0.32) / 0.68;
            dx = fx * 0.3 * (1 - u);
            dy = (fy * 0.25 - 44) * (1 - u);
          }
        }
        out.add(IgnorePointer(child: Stack(children: [const SizedBox.expand(), _art(id, rest - c + Offset(dx, dy), opacity: o)])));
      }
    }

    // ---- arrows printed on the tape, under the tab: they run downward with each nudge, then fade once touched
    if (play && !_reduce && _cueFade > 0) {
      out.add(Positioned(
        left: _cx - 12,
        top: _arrowsTop,
        width: 24,
        height: 3 * _arrowGap,
        child: IgnorePointer(
          child: Opacity(
            opacity: _cueFade,
            child: CustomPaint(painter: _TapeArrows(sweep: _cueMs / _cueSweep, color: PlixTagColors.butter.on)),
          ),
        ),
      ));
    }

    // ---- the peeled tape
    if (play || (reveal && _clock < _medium) || (end && boxOpacity > 0)) {
      final tabY = _tabRest + t;
      final clip = math.min<double>(_stripEnd, _anchorY - (tabY - fold));
      final rot = (_lateral * 0.08).clamp(-9.0, 9.0);
      final away = reveal ? _seg(0, _medium, accel) : 0.0;
      final dy = tabY - _anchorY + 620 * away;
      final deg = rot + (14 - rot) * away;
      out.add(IgnorePointer(
        child: Opacity(
          opacity: boxOpacity,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const SizedBox.expand(),
              _art(
                'tape-flap',
                Offset(_cx - _anchorX + _lateral * 0.25, dy),
                m: Matrix4.rotationZ(deg * math.pi / 180),
                origin: _origin(_anchorX, clip, 104, 186),
                clipTop: math.max(0, clip),
              ),
              Positioned(
                left: _cx - _anchorX + _lateral * 0.25,
                top: dy,
                width: 104,
                height: 186,
                child: Transform(
                  transform: Matrix4.rotationZ(deg * math.pi / 180),
                  alignment: _origin(_anchorX, clip, 104, 186),
                  child: _tabArt,
                ),
              ),
            ],
          ),
        ),
      ));
      if (play) {
        out.add(Positioned(
          left: _cx - 48 + _lateral * 0.25,
          top: tabY - 48,
          width: 96,
          height: 96,
          child: Semantics(
            button: true,
            label: 'Pull the tab to open',
            onTap: _finish,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => _touched(),
              onTap: _finish,
              onPanDown: (d) => _down(d.globalPosition / _scaleOf(context)),
              onPanUpdate: (d) => _move(d.globalPosition / _scaleOf(context)),
              onPanEnd: (d) => _up(d.velocity.pixelsPerSecond.dy / _scaleOf(context)),
              onPanCancel: () => _up(0),
            ),
          ),
        ));
      }
    }

    // ---- words
    final quiet = reveal ? 1 - _seg(0, _short, PlixEasing.standard) : (play ? 1.0 : 0.0);
    // The caption sits in the pull's path: it gives way as soon as the tab moves past a nudge.
    final caption = play ? quiet * (1 - ((t - 24) / 56).clamp(0.0, 1.0)) : quiet;
    if (quiet > 0) {
      out.add(Positioned(
        left: PlixSpace.insetScreen,
        right: PlixSpace.insetScreen,
        top: 600, // just under the box, where the pull goes, not down by the button
        child: IgnorePointer(
          child: Opacity(
            opacity: caption,
            child: Text(
              _reduce ? 'Tap the tab to open' : 'Pull the tab to open',
              textAlign: TextAlign.center,
              style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
            ),
          ),
        ),
      ));
      out.add(Positioned(
        top: PlixSpace.s12 + PlixSpace.s2,
        right: PlixSpace.s3,
        child: Opacity(
          opacity: quiet,
          child: TextButton(
            onPressed: _explore,
            style: TextButton.styleFrom(foregroundColor: px.inkMuted, overlayColor: Colors.transparent),
            child: const Text('Skip'),
          ),
        ),
      ));
    }
    // The title and its line rise in as the view folds open (one flap-gap apart); Remove animations: a plain fade.
    double rise(double at) => end ? 1.0 : (reveal ? _seg(at, _longer, decel) : 0.0);
    double show(double at) => end ? _fade : (reveal ? _seg(at, _medium, PlixEasing.standard) : 0.0);
    final title = show(_titleAt), lede = show(_ledeAt);
    if (title > 0) {
      Widget enter(double o, double r, Widget child) =>
          Opacity(opacity: o, child: Transform.translate(offset: Offset(0, _reduce ? 0 : _titleRise * (1 - r)), child: child));
      out.add(Positioned(
        left: PlixSpace.insetScreen,
        right: PlixSpace.insetScreen,
        top: 124,
        child: Column(
          children: [
            enter(
              title,
              rise(_titleAt),
              Semantics(
                header: true,
                child: Text('Welcome to Plix', textAlign: TextAlign.center, style: PlixType.headlineLarge.copyWith(color: px.ink)),
              ),
            ),
            const SizedBox(height: PlixSpace.s4),
            enter(
              lede,
              rise(_ledeAt),
              Text(
                'Free to explore. Free to download. No account.',
                textAlign: TextAlign.center,
                style: PlixType.bodyLarge.copyWith(color: px.inkMuted),
              ),
            ),
          ],
        ),
      ));
    }
    final cta = end ? _fade : (reveal ? _seg(_wordsAt + _short, _short, PlixEasing.standard) : 0.0);
    if (cta > 0) {
      out.add(Positioned(
        left: PlixSpace.insetScreen,
        right: PlixSpace.insetScreen,
        top: 788,
        child: Opacity(
          opacity: cta,
          child: PlixQuietButton(dark: true, expand: true, height: PlixSpace.s12, labelStyle: PlixType.titleLarge, label: 'Start exploring', onTap: _explore),
        ),
      ));
    }
    return out;
  }

  /// How much the stage is scaled, so the finger and the tape move together.
  double _scaleOf(BuildContext context) {
    final s = MediaQuery.sizeOf(context);
    return math.min(s.width / _stageSize.width, s.height / _stageSize.height);
  }
}

/// Keeps what is below [top]. Open on the other sides, so a tilted strip isn't cut.
class _Below extends CustomClipper<Rect> {
  const _Below(this.top);

  final double top;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-200, top, size.width + 200, size.height + 200);

  @override
  bool shouldReclip(_Below old) => old.top != top;
}

/// Three small chevrons, printed on the tape like the arrows on packing tape. [sweep] runs 0 → 1 through a nudge:
/// each chevron darkens and drops a couple of dp in turn, top to bottom, so the eye reads "down".
class _TapeArrows extends CustomPainter {
  const _TapeArrows({required this.sweep, required this.color});

  final double sweep;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 7.0, h = 4.5;
    final gap = size.height / 3;
    for (var i = 0; i < 3; i++) {
      final u = ((sweep - i * 0.16) / 0.52).clamp(0.0, 1.0);
      final bump = math.sin(math.pi * u);
      final paint = Paint()
        ..color = color.withValues(alpha: 0.34 + 0.46 * bump)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final y = gap * (i + 0.5) - h / 2 + 2.5 * bump, x = size.width / 2;
      canvas.drawPath(
        Path()
          ..moveTo(x - w, y)
          ..lineTo(x, y + h)
          ..lineTo(x + w, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TapeArrows old) => old.sweep != sweep || old.color != color;
}

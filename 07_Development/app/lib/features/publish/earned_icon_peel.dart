import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind, VelocityTracker;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// The earned-icon moment, A Peel (n095): a sticker on its liner that comes off under the finger.
///
/// The phone's own icon can't be changed from here yet, so nothing in it says it was: no home row, no "Use it". The
/// sticker comes free, then the moment says where the icon is kept.
class EarnedIconPeel extends StatefulWidget {
  const EarnedIconPeel({super.key, required this.name, required this.reason, required this.asset, required this.onLeaving, required this.onDone});

  final String name;

  /// Why it was earned; shows on the bare liner.
  final String reason;
  final String asset;

  /// The moment is leaving: the sheet under it may rise.
  final VoidCallback onLeaving;

  /// The last of it (the snackbar) is gone.
  final VoidCallback onDone;

  static const String kept = 'It’s in Settings › App icon.';

  @override
  State<EarnedIconPeel> createState() => _EarnedIconPeelState();
}

enum _S { rest, auto, drag, free, leaving }

class _EarnedIconPeelState extends State<EarnedIconPeel> with TickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  late final AnimationController _enter, _exit;

  _S _state = _S.rest;
  bool _words = false, _started = false, _done = false;
  bool _held = false; // keeps a drag alive across frames

  // the corner's point, in sticker space; the sticker's flight, in stage space
  Offset _p = Offset.zero, _v = Offset.zero, _pTo = Offset.zero;
  SpringDescription _pSpring = PlixMotion.navLensLead;
  bool _pMoving = false;
  Offset _fly = Offset.zero, _flyV = Offset.zero;
  double _turn = 0, _turnV = 0, _scale = 1, _scaleV = 0;

  double _size = 0;
  Offset _base = Offset.zero, _start = Offset.zero;
  int _downAt = 0;
  final List<Timer> _timers = [];

  static const Offset _u = Offset(-math.sqrt1_2, math.sqrt1_2); // Peek peels from its top right
  Offset get _corner => Offset(_size, 0);
  double get _diag => math.sqrt2 * _size;
  double get _rest => _size * 0.12;
  double get _along => (_p - _corner).dx * _u.dx + (_p - _corner).dy * _u.dy;
  bool get _reduce => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _enter = AnimationController(vsync: this);
    _exit = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _size = math.min<double>(176, (MediaQuery.sizeOf(context).width * 0.46).roundToDouble());
    _p = _corner + (_reduce ? Offset.zero : _u * _rest);
    _enter.duration = PlixMotion.of(PlixMotion.sheetEnter, reduce: _reduce).duration;
    _exit.duration = PlixMotion.of(PlixMotion.sheetExit, reduce: _reduce).duration;
    _enter.forward();
    if (_reduce) {
      _words = true;
      return;
    }
    final enter = PlixMotion.sheetEnter.duration.inMilliseconds;
    _after(enter - 60, () => setState(() => _words = true));
    _after(enter + 140, _nudge); // once, to show the corner is loose
  }

  void _after(int ms, VoidCallback f) => _timers.add(Timer(Duration(milliseconds: ms), () {
        if (mounted) f();
      }));

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _ticker.dispose();
    _enter.dispose();
    _exit.dispose();
    super.dispose();
  }

  void _moveTo(double along, SpringDescription spring) {
    _pTo = _corner + _u * along;
    _pSpring = spring;
    _pMoving = true;
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _nudge() {
    if (_state != _S.rest) return;
    _moveTo(_size * 0.30, PlixMotion.navLensLead);
    _after(PlixMotion.tabSwitch.duration.inMilliseconds, () {
      if (_state == _S.rest) _moveTo(_rest, PlixMotion.navLensTrail);
    });
  }

  static (double, double, bool) _step(double x, double v, double to, SpringDescription s, double dt) {
    final n = math.max(1, (dt * 240).ceil());
    final h = dt / n;
    for (var i = 0; i < n; i++) {
      v += (-s.stiffness * (x - to) - s.damping * v) * h;
      x += v * h;
    }
    return (x - to).abs() < 0.04 && v.abs() < 0.4 ? (to, 0, false) : (x, v, true);
  }

  static final SpringDescription _settle = SpringDescription.withDampingRatio(mass: 1, stiffness: 380, ratio: 0.513); // primitive.spring.settle

  void _tick(Duration now) {
    final double dt = _last == Duration.zero ? 1 / 60 : ((now - _last).inMicroseconds / 1e6).clamp(0.0, 1 / 30);
    _last = now;
    var moving = false;
    if (_pMoving) {
      final (x, vx, a) = _step(_p.dx, _v.dx, _pTo.dx, _pSpring, dt);
      final (y, vy, b) = _step(_p.dy, _v.dy, _pTo.dy, _pSpring, dt);
      _p = Offset(x, y);
      _v = Offset(vx, vy);
      _pMoving = a || b;
      moving = _pMoving;
    }
    if (_state == _S.auto && _along > _diag * 0.66) _detach(const Offset(0, -60));
    if (_state == _S.free) {
      final (x, vx, a) = _step(_fly.dx, _flyV.dx, 0, PlixMotion.navLensTrail, dt);
      final (y, vy, b) = _step(_fly.dy, _flyV.dy, 0, PlixMotion.navLensTrail, dt);
      final (r, rv, c) = _step(_turn, _turnV, 0, PlixMotion.navScanRise, dt);
      final (s, sv, d) = _step(_scale, _scaleV, 1, _settle, dt);
      _fly = Offset(x, y);
      _flyV = Offset(vx, vy);
      _turn = r;
      _turnV = rv;
      _scale = s;
      _scaleV = sv;
      moving = moving || a || b || c || d;
    }
    setState(() {});
    if (!moving && _state != _S.auto) _ticker.stop();
  }

  /// It comes free: the liner drops away, the sticker settles where it is, the fold relaxes flat.
  void _detach(Offset velocity) {
    if (_state == _S.free || _state == _S.leaving) return;
    plixHaptic(PlixHaptics.celebrationLand);
    _state = _S.free;
    _words = false;
    _held = false;
    _flyV = velocity;
    _turnV = (velocity.dx * 0.28).clamp(-340.0, 340.0);
    _scale = 1.06;
    _moveTo(0, PlixMotion.navLensTrail);
    _exit.forward();
    _after(1500, _close);
  }

  void _peelOff() {
    if (_state != _S.rest) return;
    setState(() => _state = _S.auto);
    _moveTo(_diag * 0.82, PlixMotion.navLensLead);
  }

  void _notNow() {
    if (_state == _S.free || _state == _S.leaving) return;
    setState(() {
      _state = _S.leaving;
      _words = false;
    });
    _exit.forward();
    _after(_exit.duration!.inMilliseconds, _close);
  }

  void _close() {
    if (_done) return;
    setState(() => _done = true);
    widget.onLeaving();
    _after(PlixDurations.snackbar.inMilliseconds, widget.onDone);
  }

  void _down(Offset at) {
    if (_reduce || (_state != _S.rest && _state != _S.auto)) return;
    plixHaptic(PlixHaptics.reorderSlot);
    _state = _S.drag;
    _held = true;
    _pMoving = false;
    _v = Offset.zero;
    _start = at;
    _base = _p;
    _downAt = DateTime.now().millisecondsSinceEpoch;
    setState(() {});
  }

  void _move(Offset at, Offset velocity) {
    if (_state != _S.drag || !_held) return;
    var n = _base + at - _start;
    double al = (n - _corner).dx * _u.dx + (n - _corner).dy * _u.dy;
    if (al < 4) {
      n += _u * (4 - al);
      al = 4;
    }
    if (al > _diag) n -= _u * ((al - _diag) * 0.45);
    setState(() => _p = n);
    if (al > _diag * 0.88) _detach(velocity);
  }

  void _up(Offset at, Offset velocity) {
    if (_state != _S.drag || !_held) return;
    _held = false;
    final tap = (at - _start).distance < 6 && DateTime.now().millisecondsSinceEpoch - _downAt < 400;
    final along = velocity.dx * _u.dx + velocity.dy * _u.dy;
    if (!tap && (_along > _diag * 0.46 || (along > 900 && _along > _size * 0.16))) return _detach(velocity);
    setState(() => _state = _S.rest);
    if (tap) return _nudge();
    _moveTo(_rest, PlixMotion.navLensTrail);
  }

  final VelocityTracker _vt = VelocityTracker.withKind(PointerDeviceKind.touch);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fade = _reduce ? PlixMotion.reduced : PlixMotion.stateChange;
    Widget shown(Widget child, {bool on = true}) => IgnorePointer(
          ignoring: !(_words && on),
          child: AnimatedOpacity(opacity: _words && on ? 1 : 0, duration: fade.duration, curve: fade.curve, child: child),
        );
    final size = MediaQuery.sizeOf(context);
    final moment = Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'You earned the ${widget.name} icon',
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: Listenable.merge([_enter, _exit]),
              // --ei-dim: the scrim at 2.3 times, deeper once the sticker is free
              builder: (context, _) => ColoredBox(
                color: cs.scrim.withValues(alpha: PlixOpacity.scrim * (2.3 + (_state == _S.free ? 0.5 * _exit.value : 0)) * _enter.value),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s10, PlixSpace.insetScreen, PlixSpace.s8),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          clipBehavior: Clip.none,
                          physics: const ClampingScrollPhysics(),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedBuilder(animation: Listenable.merge([_enter, _exit]), builder: (context, _) => _sheet(context, size.height)),
                              const SizedBox(height: PlixSpace.s8),
                              shown(Semantics(
                                header: true,
                                child: Text(
                                  'You earned the ${widget.name} icon',
                                  textAlign: TextAlign.center,
                                  style: PlixType.headlineMedium.copyWith(color: PlixPalette.grey0),
                                ),
                              )),
                              const SizedBox(height: PlixSpace.s3),
                              shown(
                                Text('Peel it off', style: PlixType.bodyMedium.copyWith(color: PlixPalette.grey300)),
                                on: !_reduce && _state == _S.rest,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    shown(SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: _notNow,
                        style: TextButton.styleFrom(
                          backgroundColor: PlixPalette.grey0,
                          foregroundColor: PlixPalette.grey950,
                          minimumSize: const Size.fromHeight(PlixC.buttonHeight),
                          textStyle: PlixType.titleMedium,
                        ),
                        child: const Text('Done'),
                      ),
                    )),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return IgnorePointer(
      ignoring: _done,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            excluding: _done,
            child: AnimatedOpacity(opacity: _done ? 0 : 1, duration: fade.duration, curve: fade.curve, child: moment),
          ),
          if (_done)
            Positioned(
              left: PlixSpace.insetScreen,
              right: PlixSpace.insetScreen,
              bottom: PlixSpace.s9,
              child: Semantics(
                liveRegion: true,
                child: Material(
                  color: cs.inverseSurface,
                  borderRadius: BorderRadius.circular(PlixRadius.snackbar),
                  child: Padding(
                    padding: const EdgeInsets.all(PlixSpace.s6),
                    child: Text(EarnedIconPeel.kept, style: PlixType.bodyMedium.copyWith(color: cs.onInverseSurface)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sheet(BuildContext context, double stage) {
    final px = PlixTheme.of(context);
    final double liner = _size + PlixSpace.s10;
    final enter = _reduce ? 0.0 : 1 - PlixMotion.sheetEnter.curve.transform(_enter.value);
    final exit = _reduce ? 0.0 : PlixMotion.sheetExit.curve.transform(_exit.value);
    final free = _state == _S.free;
    final sticker = Transform.translate(
      offset: _fly,
      child: Transform.rotate(
        angle: _turn * math.pi / 180,
        child: Transform.scale(
          scale: _scale,
          child: SizedBox.square(
            dimension: _size,
            child: _Peeled(point: _p, corner: _corner, child: SvgPicture.asset(widget.asset, fit: BoxFit.cover, semanticsLabel: '${widget.name} icon')),
          ),
        ),
      ),
    );
    return Opacity(
      opacity: _reduce ? _enter.value * (1 - _exit.value) : 1,
      child: Transform.translate(
        offset: Offset(0, stage * 0.62 * enter),
        child: SizedBox.square(
          dimension: liner,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Transform.translate(
                offset: Offset(0, stage * (free ? 0.5 : 0.62) * exit),
                child: Opacity(
                  opacity: free ? 1 - exit : 1,
                  child: Container(
                    decoration: BoxDecoration(color: px.surface, borderRadius: BorderRadius.circular(PlixRadius.sheet)),
                    padding: const EdgeInsets.all(PlixSpace.s7),
                    child: Container(
                      decoration: BoxDecoration(color: px.surfaceContainerLow, borderRadius: BorderRadius.circular(PlixRadius.moment)),
                      padding: const EdgeInsets.all(PlixSpace.s5),
                      alignment: Alignment.center,
                      child: Text(widget.reason, textAlign: TextAlign.center, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: PlixSpace.s7,
                top: PlixSpace.s7,
                child: Transform.translate(offset: Offset(0, free ? 0 : stage * 0.62 * exit), child: sticker),
              ),
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: 'Peel it off',
                  onTap: _reduce ? null : _peelOff,
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) {
                      _vt.addPosition(e.timeStamp, e.position);
                      _down(e.position);
                    },
                    onPointerMove: (e) {
                      _vt.addPosition(e.timeStamp, e.position);
                      _move(e.position, _vt.getVelocity().pixelsPerSecond);
                    },
                    onPointerUp: (e) => _up(e.position, _vt.getVelocity().pixelsPerSecond),
                    onPointerCancel: (e) => _up(e.position, Offset.zero),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The peel: what is past the fold line is mirrored over it, flat, the way the logo's corner fold is flat.
class _Peeled extends StatelessWidget {
  const _Peeled({required this.point, required this.corner, required this.child});

  final Offset point, corner;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scrim = Theme.of(context).colorScheme.scrim;
    final d = point - corner;
    final flat = d.distance < 0.6;
    final round = BorderRadius.circular(PlixRadius.moment);
    final tile = ClipRRect(borderRadius: round, child: child);
    if (flat) return tile;
    final e = -d / d.distance, m = corner + d / 2, dir = Offset(-e.dy, e.dx);
    final r11 = 2 * dir.dx * dir.dx - 1, r12 = 2 * dir.dx * dir.dy, r22 = 2 * dir.dy * dir.dy - 1;
    final tx = m.dx - (r11 * m.dx + r12 * m.dy), ty = m.dy - (r12 * m.dx + r22 * m.dy);
    Matrix4 mirror([Offset by = Offset.zero]) => Matrix4(r11, r12, 0, 0, r12, r22, 0, 0, 0, 0, 1, 0, tx + by.dx, ty + by.dy, 0, 1);
    Widget flap(Color c, [Offset by = Offset.zero]) => Positioned.fill(
          child: Transform(
            transform: mirror(by),
            child: ClipPath(
              clipper: _Half(m, e, keep: 1),
              child: DecoratedBox(decoration: BoxDecoration(color: c, borderRadius: round)),
            ),
          ),
        );
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        ClipPath(clipper: _Half(m, e, keep: -1), child: tile),
        flap(scrim.withValues(alpha: PlixOpacity.dragged), const Offset(3, 5)),
        flap(Theme.of(context).brightness == Brightness.dark ? PlixPalette.grey0 : PlixPalette.grey100),
      ],
    );
  }
}

/// One side of the fold line through [m] with normal [e].
class _Half extends CustomClipper<Path> {
  const _Half(this.m, this.e, {required this.keep});

  final Offset m, e;
  final double keep;

  @override
  Path getClip(Size size) {
    final double b = size.longestSide * 3;
    final t = Offset(-e.dy, e.dx) * b;
    final n = e * (keep * b);
    return Path()..addPolygon([m + t, m - t, m - t + n, m + t + n], true);
  }

  @override
  bool shouldReclip(_Half old) => old.m != m || old.e != e || old.keep != keep;
}

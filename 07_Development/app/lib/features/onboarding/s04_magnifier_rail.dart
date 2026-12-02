import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// One letter on the rail: the index of its first row and how many rows it has.
@immutable
class RailSection {
  const RailSection(this.letter, this.first, this.count);
  final String letter;
  final int first;
  final int count;
}

/// S04's A–Z rail, n012 "B · Magnifier" (Mikky's pick, Decision_Log 2026-11-08). A port of
/// 06_Mobile_App/Prototypes/versions/n012-s04-index/rail.js (version b) as it went live in UI_Screens/S04-university (makeRail).
///
/// - Swell: a dock layout. Each letter takes 0.86p to 2.2p of height by a Gaussian (σ 1.1 letters) of its distance to the finger,
///   stacked in order, then shifted so the point under the finger stays put. Near letters swell and arc 44 dp off the edge.
/// - Lens: a 48 dp Liquid Glass circle behind the letter under the finger.
/// - Scroll: the list glides with the finger (a 0.22 s / 1.0 spring on the offset) through a piecewise-linear column ↔ scroll
///   map, letter i's centre at its section; the letters whose section can't reach the top share the last stretch.
/// - Release: everything settles on 0.36 s / 0.86. A selection tick on each new letter during a drag.
/// - Remove animations: no swell, a static 64 dp bubble beside the thumb, instant jumps, 150 ms linear fades.
/// - Accessibility: one adjustable (slider) node, "L, 3 universities".
///
/// Lay it over the list area (Positioned.fill); it draws on the right edge and takes touches in the right 44 dp.
class S04MagnifierRail extends StatefulWidget {
  const S04MagnifierRail({
    super.key,
    required this.sections,
    required this.controller,
    required this.offsetOf,
    this.hidden = false,
    this.onScrubStart,
  });

  final List<RailSection> sections;
  final ScrollController controller;

  /// The scroll offset that puts row [index] at the top of the list.
  final double Function(int index) offsetOf;

  /// While search results show: a 150 ms fade, no touches, out of the semantics tree.
  final bool hidden;

  /// A scrub starts (the screen puts the keyboard away).
  final VoidCallback? onScrubStart;

  @override
  State<S04MagnifierRail> createState() => S04MagnifierRailState();
}

/// Apple's response / damping spring, integrated per frame and re-targeted from where it is (interruptible).
class _Spring {
  _Spring(this.x) : to = x;
  double x;
  double to;
  double v = 0;
  double k = 0;
  double c = 0;
}

/// A fade (and scale) that starts from what's on screen, so a quick re-touch never jumps.
class _Fade {
  _Fade(TickerProvider vsync) : c = AnimationController(vsync: vsync);
  final AnimationController c;
  double _o0 = 0, _o1 = 0, _s0 = 1, _s1 = 1;
  Curve _curve = Curves.linear;

  double get opacity => _o0 + (_o1 - _o0) * _curve.transform(c.value);
  double get scale => _s0 + (_s1 - _s0) * _curve.transform(c.value);
  bool get shown => opacity > 0.001;

  void to(bool on, {required bool reduce, double from = 0.86, double out = 0.94}) {
    final o = opacity, s = scale;
    _o0 = o;
    _o1 = on ? 1 : 0;
    _s0 = reduce ? 1 : (o < 0.01 && on ? from : s);
    _s1 = on || reduce ? 1 : out;
    _curve = reduce ? PlixMotion.reduced.curve : S04MagnifierRailState.easeOut;
    c.duration = reduce ? PlixMotion.reduced.duration : (on ? S04MagnifierRailState.fadeIn : PlixDurations.fast);
    c.forward(from: 0);
  }

  void set(bool on) {
    c.stop();
    _o0 = _o1 = on ? 1 : 0;
    _s0 = _s1 = 1;
  }
}

class S04MagnifierRailState extends State<S04MagnifierRail> with TickerProviderStateMixin {
  // geometry (dp, from the design): a 32 dp letter column on the edge, a 44 dp hit area (32 + 12, it ends where the row's check
  // ends), a 16 dp pitch, 8 dp clear of the list area's top and bottom.
  static const double _gut = PlixSpace.s9;
  static const double _hit = PlixSpace.s9 + PlixSpace.s5;
  static const double _pitch = PlixSpace.s6;
  static const double _edge = PlixSpace.s4;
  static const double _lens = PlixSpace.s11;
  static const double _bub = PlixSpace.s13;

  // the magnifier (rail.js B)
  static const double _big = 2.2;
  static const double _sigma = 1.1;
  static const double _squeeze = 0.86;
  static const double _bulge = PlixSpace.s9 + PlixSpace.s5; // 44 dp

  // motion the DS has no token for yet (TOKEN-REQUESTS, n012): the design's ease-out and 180 ms fade in
  static const Cubic easeOut = Cubic(0.23, 1, 0.32, 1);
  static const Duration fadeIn = Duration(milliseconds: 180);

  // ---------- springs: one ticker drives them all and sleeps when they settle ----------
  late final Ticker _ticker = createTicker(_frameTick);
  Duration _last = Duration.zero;
  final Set<_Spring> _live = {};
  final _Repaint _frame = _Repaint();

  List<({_Spring dx, _Spring dy, _Spring s})> _els = [];
  final _Spring _lensX = _Spring(0), _lensY = _Spring(0), _bubY = _Spring(0), _scrollS = _Spring(0);
  bool _glide = false;
  double _lastSet = double.nan;
  late final _Fade _lensFade = _Fade(this);
  late final _Fade _bubFade = _Fade(this);
  bool _lensOn = false, _bubOn = false;

  // geometry, in this widget's coordinates
  double _w = 0, _p = _pitch, _colTop = 0, _colH = 0, _top = 0, _h = 0;

  int? _pointer;
  int _active = -1;
  int _cur = 0;
  String _bubLetter = '';

  /// Selection ticks sent this session (for tests).
  @visibleForTesting
  int ticks = 0;

  List<RailSection> get _secs => widget.sections;
  int get _n1 => math.max(1, _secs.length - 1);
  bool get _reduce => MediaQuery.disableAnimationsOf(context);
  bool get _held => _pointer != null;

  @visibleForTesting
  int get active => _active;
  @visibleForTesting
  int get current => _cur;

  /// Where each letter is drawn right now, in this widget's coordinates.
  @visibleForTesting
  List<Rect> get letterRects => [
        for (var j = 0; j < _secs.length && j < _els.length; j++)
          () {
            final tp = _painter.glyph(_secs[j].letter, 0, false), o = _els[j];
            return Rect.fromCenter(
              center: Offset(_w - _gut / 2 + o.dx.x, _colTop + (j + 0.5) * _p + o.dy.x),
              width: tp.width * o.s.x,
              height: tp.height * o.s.x,
            );
          }(),
      ];

  /// The lens's opacity (0 hidden) and the bubble's.
  @visibleForTesting
  (double, double) get glass => (_lensFade.opacity, _bubFade.opacity);

  @override
  void initState() {
    super.initState();
    _reset();
    widget.controller.addListener(_spy);
    for (final f in [_lensFade, _bubFade]) {
      f.c.addListener(_frame.ping);
    }
  }

  @override
  void didUpdateWidget(S04MagnifierRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_spy);
      widget.controller.addListener(_spy);
    }
    if (oldWidget.sections.map((s) => s.letter).join() != widget.sections.map((s) => s.letter).join()) _reset();
    if (widget.hidden && !oldWidget.hidden) _up(null);
    if (!widget.hidden && oldWidget.hidden) WidgetsBinding.instance.addPostFrameCallback((_) => _spy());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_spy);
    _ticker.dispose();
    _lensFade.c.dispose();
    _bubFade.c.dispose();
    _frame.dispose();
    _painter.dispose();
    super.dispose();
  }

  void _reset() {
    _els = [for (final _ in _secs) (dx: _Spring(0), dy: _Spring(0), s: _Spring(1))];
    _live.clear();
    _active = -1;
    _cur = _cur.clamp(0, math.max(0, _secs.length - 1));
  }

  void _go(_Spring s, double to, double response, double damping) {
    if (_reduce) return _snap(s, to);
    s
      ..to = to
      ..k = math.pow(2 * math.pi / response, 2).toDouble()
      ..c = 4 * math.pi * damping / response;
    _live.add(s);
    _kick();
  }

  void _snap(_Spring s, double to) {
    s
      ..x = to
      ..to = to
      ..v = 0;
    _live.remove(s);
    _kick();
  }

  void _kick() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _frameTick(Duration elapsed) {
    final dt = math.min(0.05, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    // a finger on the list takes over from a glide still settling
    if (_glide && widget.controller.hasClients && (widget.controller.position.pixels - _lastSet).abs() > 0.5) _stopGlide();
    final steps = math.max(1, (dt * 240).ceil());
    final h = dt / steps;
    for (final s in _live.toList()) {
      for (var i = 0; i < steps; i++) {
        s.v += (-s.k * (s.x - s.to) - s.c * s.v) * h;
        s.x += s.v * h;
      }
      final big = math.max(1.0, s.to.abs());
      if ((s.x - s.to).abs() < 0.002 * big + 0.01 && s.v.abs() < 0.05 * big) {
        s
          ..x = s.to
          ..v = 0;
        _live.remove(s);
      }
    }
    if (_glide) {
      _setScroll(_scrollS.x);
      if (!_live.contains(_scrollS)) _glide = false;
    }
    _frame.ping();
    if (_live.isEmpty) _ticker.stop();
  }

  void _stopGlide() {
    _glide = false;
    _live.remove(_scrollS);
  }

  void _setScroll(double y) {
    final c = widget.controller;
    if (!c.hasClients) return;
    final pos = c.position;
    final v = y.clamp(pos.minScrollExtent, pos.maxScrollExtent);
    _lastSet = v;
    if ((pos.pixels - v).abs() > 0.01) c.jumpTo(v);
  }

  // ---------- geometry and the column ↔ scroll map ----------
  void _geom(Size size) {
    final n = math.max(1, _secs.length);
    _w = size.width;
    _top = _edge;
    _h = math.max(0, size.height - 2 * _edge);
    _p = math.max(1, math.min(_pitch, (_h / n).floorToDouble()));
    _colH = _p * _secs.length;
    _colTop = (_top + (_h - _colH) / 2).roundToDouble();
  }

  double _target(int i) {
    final c = widget.controller;
    final max = c.hasClients ? c.position.maxScrollExtent : 0.0;
    return widget.offsetOf(_secs[i].first).clamp(0, max).toDouble();
  }

  List<(double, double)> _k = const [(0, 0), (1, 0)];
  double _kMax = -1;
  void _knots() {
    final c = widget.controller;
    if (!c.hasClients || _secs.isEmpty) return;
    final max = c.position.maxScrollExtent, n = _secs.length;
    final k = <(double, double)>[];
    for (var i = 0; i < n; i++) {
      final y = _target(i);
      if (y >= max - 0.5) break;
      k.add((n > 1 ? i / (n - 1) : 0, y));
    }
    k.add((1, max));
    if (k.first.$1 > 0) k.insert(0, (0, 0));
    _k = k;
    _kMax = max;
  }

  double _tToScroll(double t) {
    for (var i = 1; i < _k.length; i++) {
      if (t <= _k[i].$1) {
        final (t0, y0) = _k[i - 1];
        final (t1, y1) = _k[i];
        return y0 + (t1 > t0 ? (t - t0) / (t1 - t0) : 0) * (y1 - y0);
      }
    }
    return _k.last.$2;
  }

  double _scrollToT(double y) {
    for (var i = 1; i < _k.length; i++) {
      if (y <= _k[i].$2) {
        final (t0, y0) = _k[i - 1];
        final (t1, y1) = _k[i];
        return t0 + (y1 > y0 ? (y - y0) / (y1 - y0) : 0) * (t1 - t0);
      }
    }
    return 1;
  }

  double _letterY(int i) => _colTop + (i + 0.5) * _p;

  // ---------- the current letter (ink) follows the list ----------
  void _spy() {
    final c = widget.controller;
    if (!mounted || _secs.isEmpty || !c.hasClients || widget.hidden) return;
    if (c.position.maxScrollExtent != _kMax) _knots();
    final k = (_scrollToT(c.position.pixels) * _n1).round().clamp(0, _secs.length - 1);
    if (k != _cur) {
      setState(() => _cur = k);
      _frame.ping();
    }
  }

  void _setActive(int i, bool haptic) {
    if (i == _active) return;
    final had = _active >= 0;
    setState(() {
      _active = i;
      if (i >= 0) _bubLetter = _secs[i].letter;
    });
    if (i >= 0 && had && haptic) {
      ticks++;
      HapticFeedback.selectionClick();
    }
  }

  // the dock layout: each letter takes p × (squeeze .. big) by its closeness to the finger, stacked in order, then shifted so the
  // point under the finger stays put. Positions are relative to the column's top.
  ({List<double> g, List<double> y}) _dock(double yc) {
    final n = _secs.length, p = _p;
    final g = List<double>.filled(n, 0), y = List<double>.filled(n, 0);
    var acc = 0.0;
    for (var j = 0; j < n; j++) {
      final d = ((j + 0.5) * p - yc) / p;
      g[j] = math.exp(-(d * d) / (2 * _sigma * _sigma));
      final h = p * (_squeeze + (_big - _squeeze) * g[j]);
      y[j] = acc + h / 2;
      acc += h;
    }
    final f = ((yc - p / 2) / p).clamp(0.0, n - 1.0);
    final j0 = f.floor(), j1 = math.min(n - 1, j0 + 1), fr = f - j0;
    final shift = yc - (y[j0] + (y[j1] - y[j0]) * fr);
    return (g: g, y: [for (final v in y) v + shift]);
  }

  void _at(double y, bool first) {
    final n = _secs.length;
    if (n == 0) return;
    if (_reduce) {
      // no swell: letter by letter, an instant jump, a static bubble beside the thumb
      final i = ((y - _colTop) / _p).floor().clamp(0, n - 1);
      if (i == _active && !first) return;
      _setActive(i, !first);
      _setScroll(_target(i));
      if (!_bubOn) {
        _bubOn = true;
        _bubFade.to(true, reduce: true);
      }
      _snap(_bubY, _letterY(i));
      return;
    }
    final p = _p, hh = _colH;
    final yc = (y - _colTop).clamp(p / 2, math.max(p / 2, hh - p / 2)).toDouble();
    final t = hh - p > 0 ? ((yc - p / 2) / (hh - p)).clamp(0.0, 1.0) : 0.0;
    final i = (t * _n1).round().clamp(0, n - 1);
    _setActive(i, !first);
    final l = _dock(yc);
    for (var j = 0; j < n; j++) {
      final o = _els[j], base = (j + 0.5) * p;
      _go(o.dx, -_bulge * l.g[j], 0.24, 0.9);
      _go(o.dy, l.y[j] - base, 0.24, 0.9);
      _go(o.s, 1 + (_big - 1) * l.g[j], 0.24, 0.9);
    }
    // the lens: behind the letter under the finger, at that letter's target place
    final lx = _w - _gut / 2 - _bulge * l.g[i], ly = _colTop + l.y[i];
    if (!_lensOn) {
      _snap(_lensX, lx);
      _snap(_lensY, ly);
      _lensOn = true;
      _lensFade.to(true, reduce: false, from: 0.6);
    } else {
      _go(_lensX, lx, 0.2, 1);
      _go(_lensY, ly, 0.2, 1);
    }
    // the list glides with the finger: a critically damped spring on the offset, re-targeted on every move
    if (!_glide) {
      _snap(_scrollS, widget.controller.hasClients ? widget.controller.position.pixels : 0);
      _lastSet = _scrollS.x;
      _glide = true;
    }
    _go(_scrollS, _tToScroll(t), 0.22, 1);
  }

  void _end() {
    for (final o in _els) {
      _go(o.dx, 0, 0.36, 0.86);
      _go(o.dy, 0, 0.36, 0.86);
      _go(o.s, 1, 0.36, 0.86);
    }
    if (_lensOn) {
      _lensOn = false;
      _lensFade.to(false, reduce: _reduce, out: 0.7);
    }
    if (_bubOn) {
      _bubOn = false;
      _bubFade.to(false, reduce: _reduce);
    }
  }

  // ---------- touch ----------
  void _down(PointerDownEvent e) {
    if (_pointer != null || widget.hidden || _secs.isEmpty) return;
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryButton) return;
    widget.onScrubStart?.call();
    _knots();
    setState(() => _pointer = e.pointer);
    _at(e.localPosition.dy + _top, true);
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    _at(e.localPosition.dy + _top, false);
  }

  void _up(PointerEvent? e) {
    if (_pointer == null || (e != null && e.pointer != _pointer)) return;
    setState(() => _pointer = null);
    _end();
    setState(() => _active = -1);
    _spy();
    _frame.ping();
  }

  // ---------- the adjustable: VoiceOver / TalkBack swipe up and down, an instant jump, no buzz ----------
  void _step(int d) {
    if (_secs.isEmpty) return;
    final i = (_cur + d).clamp(0, _secs.length - 1);
    _stopGlide();
    _setScroll(_target(i));
    setState(() => _cur = i);
    _frame.ping();
  }

  String _valueOf(int i) {
    if (i < 0 || i >= _secs.length) return '';
    final s = _secs[i];
    return '${s.letter}, ${s.count} ${s.count == 1 ? 'university' : 'universities'}';
  }

  late final _LettersPainter _painter = _LettersPainter(this);

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final n = _secs.length;
    final shownIndex = _active >= 0 ? _active : _cur;
    return AnimatedOpacity(
      opacity: widget.hidden ? 0 : 1,
      duration: PlixMotion.reduced.duration,
      curve: PlixMotion.reduced.curve,
      child: IgnorePointer(
        ignoring: widget.hidden,
        child: ExcludeSemantics(
          excluding: widget.hidden || n == 0,
          child: LayoutBuilder(builder: (context, box) {
            _geom(box.biggest);
            _painter.style(context, px, _p);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // the lens, behind the letters
                Positioned.fill(
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: _frame,
                      builder: (context, _) {
                        if (!_lensFade.shown) return const SizedBox.shrink();
                        return Stack(clipBehavior: Clip.none, children: [
                          Positioned(
                            left: _lensX.x - _lens / 2,
                            top: _lensY.x - _lens / 2,
                            width: _lens,
                            height: _lens,
                            child: Opacity(
                              opacity: _lensFade.opacity.clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: _lensFade.scale,
                                child: const PlixNavGlass(height: _lens, width: _lens, child: SizedBox.shrink()),
                              ),
                            ),
                          ),
                        ]);
                      },
                    ),
                  ),
                ),
                Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _painter))),
                // Remove animations: the static bubble, 12 dp left of the hit area
                Positioned.fill(
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: _frame,
                      builder: (context, _) {
                        if (!_bubFade.shown) return const SizedBox.shrink();
                        return Stack(clipBehavior: Clip.none, children: [
                          Positioned(
                            left: _w - _hit - PlixSpace.s5 - _bub,
                            top: _bubY.x - _bub / 2,
                            width: _bub,
                            height: _bub,
                            child: Opacity(
                              opacity: _bubFade.opacity.clamp(0.0, 1.0),
                              child: PlixNavGlass(
                                height: _bub,
                                width: _bub,
                                child: Center(
                                  child: Text(
                                    _bubLetter,
                                    textScaler: TextScaler.noScaling,
                                    style: PlixType.headlineLarge.copyWith(color: px.ink),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ]);
                      },
                    ),
                  ),
                ),
                // the hit area: the right 44 dp of the list area; one adjustable node
                Positioned(
                  right: 0,
                  top: _top,
                  height: _h,
                  width: _hit,
                  child: Semantics(
                    container: true,
                    slider: true,
                    label: 'Jump to letter',
                    value: _valueOf(shownIndex),
                    increasedValue: shownIndex + 1 < n ? _valueOf(shownIndex + 1) : null,
                    decreasedValue: shownIndex > 0 ? _valueOf(shownIndex - 1) : null,
                    onIncrease: shownIndex + 1 < n ? () => _step(1) : null,
                    onDecrease: shownIndex > 0 ? () => _step(-1) : null,
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _down,
                      onPointerMove: _move,
                      onPointerUp: _up,
                      onPointerCancel: _up,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  // painted by _LettersPainter
  void _paintLetters(Canvas canvas) {
    final held = _held;
    final cx = _w - _gut / 2;
    for (var j = 0; j < _secs.length && j < _els.length; j++) {
      final o = _els[j];
      final role = held && j == _active ? 2 : (!held && j == _cur ? 1 : 0);
      final tp = _painter.glyph(_secs[j].letter, role, held || o.s.x != 1);
      final cy = _colTop + (j + 0.5) * _p;
      canvas
        ..save()
        ..translate(cx + o.dx.x, cy + o.dy.x)
        ..scale(o.s.x);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }
}

class _Repaint extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// The letters: transform-only, repainted from the springs' ticker (no relayout).
class _LettersPainter extends CustomPainter {
  _LettersPainter(this.rail) : super(repaint: rail._frame);
  final S04MagnifierRailState rail;

  final Map<String, TextPainter> _cache = {};
  TextStyle? _base;
  List<Color> _colors = const [];
  Color _knock = Colors.transparent;
  TextScaler _scaler = TextScaler.noScaling;

  /// Label medium at the app's type scale, never taller than the pitch.
  void style(BuildContext context, PlixTheme px, double pitch) {
    final base = PlixType.labelMedium.copyWith(height: 1, fontFeatures: PlixType.tabular);
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: (pitch - PlixSpace.s1) / base.fontSize!);
    final colors = [px.inkMuted, px.ink, px.primary];
    if (base != _base || scaler != _scaler || px.background != _knock || !_same(colors, _colors)) {
      dispose();
      _base = base;
      _scaler = scaler;
      _knock = px.background;
      _colors = colors;
    }
  }

  static bool _same(List<Color> a, List<Color> b) => a.length == b.length && [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((x) => x);

  TextPainter glyph(String letter, int role, bool knockout) => _cache.putIfAbsent('$letter$role$knockout', () {
        final s = _base!.copyWith(
          color: _colors[role],
          // a knockout in the page colour, so moved letters read over the rows
          shadows: knockout ? [Shadow(color: _knock, blurRadius: PlixSpace.s2), Shadow(color: _knock, blurRadius: PlixSpace.s1)] : null,
        );
        return TextPainter(text: TextSpan(text: letter, style: s), textDirection: TextDirection.ltr, textScaler: _scaler, maxLines: 1)..layout();
      });

  void dispose() {
    for (final p in _cache.values) {
      p.dispose();
    }
    _cache.clear();
  }

  @override
  void paint(Canvas canvas, Size size) => rail._paintLetters(canvas);

  @override
  bool shouldRepaint(_LettersPainter old) => true;
}

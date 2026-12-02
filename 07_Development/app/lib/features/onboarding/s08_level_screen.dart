import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';
import 'onboarding_frame.dart';

/// S08 · What level are you? A drag dial (Mikky 2026-11-09; idea from Pinterest pin 112097478221225231, creator not
/// confirmed): a pale band on the right, the values inside it and a round handle that spins them, or a typed answer.
class S08LevelScreen extends StatefulWidget {
  const S08LevelScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S08LevelScreen> createState() => _S08LevelScreenState();
}

class _S08LevelScreenState extends State<S08LevelScreen> {
  static const _parts = ['Part 1', 'Part 2', 'Part 3', 'Part 4', 'Part 5', '6+'];
  static const _levels = ['100', '200', '300', '400', '500', '600+'];

  /// An untouched dial rests on the third value, with room to spin both ways.
  static const _middle = 2;

  bool _part = false;
  int _index = _middle;
  bool _touched = false;
  bool _typing = false;
  final TextEditingController _typed = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (!widget.isEdit) widget.session.setOnboardingStep('S08');
    // OAU's documents name its years as Parts; everywhere else the capsule opens on Level.
    _part = widget.session.chosenUniversity.startsWith('Obafemi Awolowo University');
    if (!widget.isEdit) return;
    final saved = widget.session.chosenLevel.trim();
    if (saved.isEmpty) return;
    if (saved.startsWith('Part ')) {
      final i = saved == 'Part 6+' ? 5 : _parts.indexOf(saved);
      if (i >= 0) {
        _part = true;
        _index = i;
        _touched = true;
        return;
      }
    }
    final m = RegExp(r'^(\d00)\+?( level)?$', caseSensitive: false).firstMatch(saved);
    final i = m == null ? -1 : _levels.indexWhere((l) => l.startsWith(m.group(1)!));
    if (i >= 0) {
      _part = false;
      _index = i;
      _touched = true;
    } else {
      _typing = true;
      _typed.text = saved;
    }
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  String get _label => _part ? (_index == 5 ? 'Part 6+' : _parts[_index]) : '${_levels[_index]} level';

  bool get _ready => _typing ? _typed.text.trim().isNotEmpty : _touched;

  void _done({required bool answered}) {
    final s = widget.session;
    if (answered) s.setChosenLevel(_typing ? _typed.text.trim() : _label);
    if (widget.isEdit) return context.pop();
    context.push(R.s08b); // next: Which semester? (S08b finishes onboarding)
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final spec = PlixMotion.of(PlixMotion.stateChange, reduce: MediaQuery.disableAnimationsOf(context));
    return OnboardingFrame(
      title: 'What level are you?',
      lede: 'Drag to yours. We’ll show its notes first.',
      isEdit: widget.isEdit,
      backTo: R.s04,
      scrolls: false,
      onSkip: () => _done(answered: false),
      onContinue: _ready ? () => _done(answered: true) : null,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s6, PlixSpace.insetScreen, 0),
              child: SizedBox(
                width: PlixSpace.s14 * 2 + PlixSpace.s2,
                child: PlixSegmented<bool>(
                  segments: const [PlixSegment(value: false, label: 'Level'), PlixSegment(value: true, label: 'Part')],
                  selected: _part,
                  onChanged: (v) => setState(() => _part = v),
                ),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: spec.duration,
                switchInCurve: spec.curve,
                switchOutCurve: spec.curve,
                child: _typing
                    ? Align(
                        key: const ValueKey('typed'),
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(PlixSpace.insetScreen, PlixSpace.s8, PlixSpace.insetScreen, 0),
                          child: TextField(
                            controller: _typed,
                            autofocus: true,
                            maxLength: 24,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(labelText: 'Your level', hintText: 'For example, HND 1', counterText: ''),
                          ),
                        ),
                      )
                    : ChoiceDial(
                        key: const ValueKey('dial'),
                        labels: _part ? _parts : _levels,
                        index: _index,
                        touched: _touched,
                        valueText: _label,
                        onPick: (i) => setState(() {
                          _index = i;
                          _touched = true;
                        }),
                      ),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _typing = !_typing),
              style: TextButton.styleFrom(
                foregroundColor: px.inkMuted,
                overlayColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
              ),
              child: Text(_typing ? 'Use the dial' : 'Mine’s different'),
            ),
          ],
        ),
      ],
    );
  }
}

/// The S08 dial, shared with S08b's semester question (Mikky, 2026-12-01: "something like this").
/// dial.js: dragging spins the list 1:1 with the thumb; on release it carries its momentum and springs onto the nearest
/// value. The handle rides the band while it's held and springs home. Everything can be grabbed mid-spin.
class ChoiceDial extends StatefulWidget {
  const ChoiceDial({super.key, required this.labels, required this.index, required this.touched, required this.valueText, required this.onPick});

  final List<String> labels;
  final int index;
  final bool touched;
  final String valueText;
  final ValueChanged<int> onPick;

  @override
  State<ChoiceDial> createState() => _DialState();
}

class _DialState extends State<ChoiceDial> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  // The list: x is the value sitting at the middle of the arc. The handle: its angle along the band, 0 at home.
  double _x = 0, _xv = 0, _xg = 0;
  double _h = 0, _hv = 0;
  bool _drag = false, _onHandle = false, _moved = false, _wasSpinning = false;
  double _y1 = 0, _pos0 = 0, _hOff = 0;
  int _shown = 0;

  double _bigR = 1, _cx = 0, _cy = 0, _r = 1, _half = 1, _step = 0.3;

  bool get _reduce => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _x = _xg = widget.index.toDouble();
    _shown = widget.index;
  }

  @override
  void didUpdateWidget(ChoiceDial old) {
    super.didUpdateWidget(old);
    if (old.labels.first != widget.labels.first && !_reduce) {
      _xv += 1.6; // Level / Part: the dial gives one small turn and settles back
      _wake();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _wake() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  bool get _settledX => (_x - _xg).abs() < 0.001 && _xv.abs() < 0.02;
  bool get _settledH => _h.abs() < 0.001 && _hv.abs() < 0.02;

  void _tick(Duration now) {
    final double dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = now;
    const a = PlixMotion.navLensTrail, b = PlixMotion.navLensLead;
    final n = math.max(1, (dt * 240).ceil());
    final h = dt / n;
    for (var i = 0; i < n; i++) {
      if (!_drag) {
        _xv += (-a.stiffness * (_x - _xg) - a.damping * _xv) * h;
        _x += _xv * h;
      }
      if (!(_drag && _onHandle)) {
        _hv += (-b.stiffness * _h - b.damping * _hv) * h;
        _h += _hv * h;
      }
    }
    if (!_drag && _settledX) {
      _x = _xg;
      _xv = 0;
    }
    if (!(_drag && _onHandle) && _settledH) _h = _hv = 0;
    _paint();
    if (!_drag && _settledX && _settledH) _ticker.stop();
  }

  void _paint() {
    final r = _x.round().clamp(0, widget.labels.length - 1);
    if (r != _shown) {
      _shown = r;
      HapticFeedback.selectionClick();
    }
    setState(() {});
  }

  double _rim(double dy) => math.asin(((dy - _cy) / _bigR).clamp(-1.0, 1.0));

  double _rubber(double x) {
    final end = widget.labels.length - 1.0;
    return x < 0 ? x * 0.35 : (x > end ? end + (x - end) * 0.35 : x);
  }

  void _spinTo(int i, [double? v]) {
    final t = i.clamp(0, widget.labels.length - 1);
    _xg = t.toDouble();
    if (_reduce) {
      _x = _xg;
      _xv = _h = _hv = 0;
      _paint();
    } else {
      if (v != null) _xv = v;
      _wake();
    }
    widget.onPick(t);
  }

  void _down(DragDownDetails d) {
    _wasSpinning = !_settledX || !_settledH;
    _drag = true;
    _moved = false;
    _xv = 0; // a grab mid-spin holds the list where it is
    final hx = _cx + _bigR * math.cos(_h), hy = _cy + _bigR * math.sin(_h);
    _onHandle = (d.localPosition - Offset(hx, hy)).distance < PlixSpace.s10;
    if (_onHandle) _hv = 0;
  }

  void _update(DragUpdateDetails d) {
    final y = d.localPosition.dy;
    if (!_moved) {
      _moved = true;
      _y1 = y;
      _pos0 = _x;
      _hOff = _h - _rim(y);
    }
    final raw = _pos0 - (y - _y1) / (_step * _bigR);
    if (_reduce) {
      final r = raw.round().clamp(0, widget.labels.length - 1);
      if (r != _x.round()) _spinTo(r);
      return;
    }
    _x = _xg = _rubber(raw);
    if (_onHandle) _h = (_rim(y) + _hOff).clamp(-_half, _half);
    _paint();
    final r = _x.round().clamp(0, widget.labels.length - 1);
    if (r != widget.index || !widget.touched) widget.onPick(r);
  }

  void _end(double velocity) {
    _drag = false;
    _onHandle = false;
    if (!_moved) return _wake();
    if (_reduce) return;
    final v = (-velocity / (_step * _bigR)).clamp(-24.0, 24.0);
    _spinTo((_x + v * 0.16).round(), v);
  }

  void _tapUp(TapUpDetails d) {
    _drag = false;
    _onHandle = false;
    if (_wasSpinning) return _wake();
    // A tap on a value spins to it; on the current value or the handle it says "this one".
    for (var i = 0; i < widget.labels.length; i++) {
      final a = (i - _x) * _step;
      final y = _cy + _r * math.sin(a);
      if ((d.localPosition.dy - y).abs() < PlixSpace.s8 && d.localPosition.dx < _cx + _r * math.cos(a)) return _spinTo(i);
    }
    widget.onPick(_shown);
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, box) {
      const double band = PlixSpace.s13;
      final double w = box.maxWidth, hgt = math.min<double>(box.maxHeight, PlixSpace.s14 * 6);
      final double apexX = w - PlixSpace.insetScreen - band / 2;
      final double hh = hgt / 2 - band / 2;
      final double bow = math.min<double>(w * 0.38, PlixSpace.s14 * 2);
      _bigR = (hh * hh + bow * bow) / (2 * bow);
      _cx = apexX - _bigR;
      _cy = hgt / 2;
      _r = _bigR - band / 2 - PlixSpace.s5;
      _half = math.asin((hh / _bigR).clamp(0.0, 1.0));
      _step = math.min<double>(PlixSpace.s14 * 1.1, hgt / 5.4) / _bigR;
      final double hx = _cx + _bigR * math.cos(_h), hy = _cy + _bigR * math.sin(_h);
      const double handle = PlixSpace.s12;
      return Center(
        child: SizedBox(
          width: w,
          height: hgt,
          child: Semantics(
            slider: true,
            label: 'Your level',
            value: widget.valueText,
            increasedValue: widget.valueText,
            decreasedValue: widget.valueText,
            onIncrease: () => _spinTo(_shown + 1),
            onDecrease: () => _spinTo(_shown - 1),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: _tapUp,
              onVerticalDragDown: _down,
              onVerticalDragUpdate: _update,
              onVerticalDragEnd: (d) => _end(d.primaryVelocity ?? 0),
              onVerticalDragCancel: () {
                _drag = false;
                _wake();
              },
              child: ClipRect(
                child: CustomPaint(
                  painter: _BandPainter(center: Offset(_cx, _cy), radius: _bigR, half: _half, width: band, color: px.surfaceContainerLow),
                  child: Stack(
                    children: [
                      for (var i = 0; i < widget.labels.length; i++)
                        () {
                          final double d = i - _x, a = d * _step;
                          final double s = 0.52 + 0.48 * math.exp(-1.6 * d * d);
                          final bool cur = i == _shown;
                          return Positioned(
                            right: w - (_cx + _r * math.cos(a)),
                            top: _cy + _r * math.sin(a) - PlixSpace.s8,
                            height: PlixSpace.s11,
                            child: Opacity(
                              opacity: (1 - 0.27 * d.abs()).clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: s,
                                alignment: Alignment.centerRight,
                                child: Center(
                                  child: AnimatedDefaultTextStyle(
                                    duration: PlixMotion.stateChange.duration,
                                    curve: PlixMotion.stateChange.curve,
                                    // The middle value waits in grey until the student has touched the dial.
                                    style: PlixType.displaySmall.copyWith(
                                      color: cur && !widget.touched ? px.inkMuted : px.ink,
                                      fontFeatures: PlixType.tabular,
                                    ),
                                    child: Text(widget.labels[i], maxLines: 1),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }(),
                      Positioned(
                        left: hx - handle / 2,
                        top: hy - handle / 2,
                        child: Container(
                          width: handle,
                          height: handle,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: cs.inverseSurface, shape: BoxShape.circle),
                          child: Icon(PhosphorIconsRegular.dotsSixVertical, size: PlixIcon.md, color: cs.onInverseSurface),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _BandPainter extends CustomPainter {
  const _BandPainter({required this.center, required this.radius, required this.half, required this.width, required this.color});

  final Offset center;
  final double radius;
  final double half;
  final double width;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -half,
      half * 2,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_BandPainter old) => old.center != center || old.radius != radius || old.half != half || old.color != color;
}

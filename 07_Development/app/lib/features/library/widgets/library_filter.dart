import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// The Library filter, n050 D "Fit capsule" (Mikky, 2026-11-09): one light capsule, every option has its icon; the chosen
/// one always shows its name on the white thumb, the others show theirs while the width lasts and fold to icons when it
/// runs out. Two edge springs move the thumb (the tapped side leads); dragging it follows the finger and snaps on release.
class LibraryFilter extends StatefulWidget {
  const LibraryFilter({super.key, required this.selected, required this.onSelected, this.sharedCount = 0});

  final int selected;
  final ValueChanged<int> onSelected;

  /// New received items: the only count that is news.
  final int sharedCount;

  static const labels = ['Documents', 'Shared', 'Bookmarks', 'Downloads'];

  @override
  State<LibraryFilter> createState() => _LibraryFilterState();
}

class _Spring {
  _Spring(this.x, this.cfg) : t = x;
  double x, v = 0, t;
  SpringDescription cfg;

  bool get rest => x == t && v == 0;

  void to(double target, [SpringDescription? c]) {
    t = target;
    if (c != null) cfg = c;
  }

  void snap(double to) {
    x = t = to;
    v = 0;
  }

  void step(double h) {
    v += (-cfg.stiffness * (x - t) - cfg.damping * v) * h;
    x += v * h;
  }

  void settle() {
    if ((x - t).abs() < 0.05 && v.abs() < 0.5) snap(t);
  }
}

class _LibraryFilterState extends State<LibraryFilter> with SingleTickerProviderStateMixin {
  static const _icons = [
    (PlixIcons.files, PlixIcons.filesFill),
    (PhosphorIconsRegular.users, PhosphorIconsFill.users),
    (PlixIcons.bookmark, PlixIcons.bookmarkFill),
    (PlixIcons.download, PlixIcons.downloadFill),
  ];

  /// Who gets a name when only some fit: Shared last, its count speaks for it.
  static const _priority = [2, 3, 0, 1];

  static const double _slotMax = PlixSpace.s11, _slotMin = PlixSpace.s10, _padL = PlixSpace.s5, _padR = PlixSpace.s6;
  static const double _gap = PlixSpace.s4, _icon = PlixIcon.md, _drift = PlixSpace.s3, _inset = PlixSpace.s2;

  late final Ticker _ticker;
  Duration _last = Duration.zero;

  final List<_Spring> _w = List.generate(4, (_) => _Spring(0, PlixMotion.navLensTrail));
  final _Spring _l = _Spring(0, PlixMotion.navLensLead);
  final _Spring _r = _Spring(0, PlixMotion.navLensLead);
  final _Spring _press = _Spring(1, PlixMotion.navLensLead);

  List<double> _label = List.filled(4, 0);
  List<double> _exp = List.filled(4, 0);
  double _countW = 0;
  double _slot = _slotMax;
  double _vw = 0;
  bool _placed = false;

  bool _dragging = false;
  double _grab = 0;
  int _hot = -1;

  bool get _reduce => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  @override
  void didUpdateWidget(LibraryFilter old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected && !_dragging) _place();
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

  void _tick(Duration now) {
    final double dt = ((now - _last).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _last = now;
    final int n = math.max(1, (dt * 240).round());
    final all = [..._w, _l, _r, _press];
    setState(() {
      for (final s in all) {
        for (var i = 0; i < n; i++) {
          s.step(dt / n);
        }
        s.settle();
      }
      // The press lives in 0.96 to 1, so it settles on its own scale.
      if ((_press.x - _press.t).abs() < 0.001 && _press.v.abs() < 0.01) _press.snap(_press.t);
    });
    if (all.every((s) => s.rest)) _ticker.stop();
  }

  void _measure(double vw) {
    final style = DefaultTextStyle.of(context).style.merge(PlixType.labelLarge);
    final scaler = MediaQuery.textScalerOf(context);
    double width(String t, TextStyle s) {
      final p = TextPainter(text: TextSpan(text: t, style: s), textDirection: Directionality.of(context), textScaler: scaler, maxLines: 1)..layout();
      final w = p.width;
      p.dispose();
      return w.ceilToDouble();
    }

    _vw = vw;
    _label = [for (final l in LibraryFilter.labels) width(l, style)];
    _countW = widget.sharedCount > 0
        ? math.max(PlixSpace.s6, width(PlixFormat.badge(widget.sharedCount), DefaultTextStyle.of(context).style.merge(PlixType.labelSmall)) + PlixSpace.s2 * 2)
        : 0;
    _exp = [
      for (var i = 0; i < 4; i++) _padL + _icon + _gap + _label[i] + (i == 1 && _countW > 0 ? _gap + _countW : 0) + _padR,
    ];
  }

  List<double> _plan() {
    final int cur = widget.selected;
    _slot = ((_vw - _exp[cur]) / 3).floorToDouble().clamp(_slotMin, _slotMax);
    final named = {cur};
    double room = _vw - _exp[cur] - 3 * _slotMax;
    if (_slot == _slotMax) {
      for (final i in _priority) {
        if (i == cur) continue;
        final cost = _exp[i] - _slotMax;
        if (cost <= room) {
          named.add(i);
          room -= cost;
        }
      }
    }
    final ws = [for (var i = 0; i < 4; i++) named.contains(i) ? _exp[i] : _slot];
    // fill the whole row so the switcher lines up with the screen edges like the search bar (Mikky, 2026-12-01)
    final spare = _vw - ws.fold<double>(0, (a, w) => a + w);
    return spare > 0 ? [for (final w in ws) w + spare / 4] : ws;
  }

  void _place({bool instant = false}) {
    if (_vw == 0) return;
    final ws = _plan();
    double left = 0;
    for (var i = 0; i < widget.selected; i++) {
      left += ws[i];
    }
    final double right = left + ws[widget.selected];
    if (instant || _reduce) {
      for (var i = 0; i < 4; i++) {
        _w[i].snap(ws[i]);
      }
      _l.snap(left);
      _r.snap(right);
      return;
    }
    for (var i = 0; i < 4; i++) {
      _w[i].to(ws[i], PlixMotion.navLensTrail);
    }
    final bool goingRight = left + right > _l.t + _r.t;
    _l.to(left, goingRight ? PlixMotion.navLensTrail : PlixMotion.navLensLead);
    _r.to(right, goingRight ? PlixMotion.navLensLead : PlixMotion.navLensTrail);
    _wake();
  }

  List<(double, double)> _cells() {
    double x = 0;
    return [
      for (final w in _w)
        () {
          final l = x;
          x += w.x;
          return (l, x);
        }(),
    ];
  }

  int _nearest(double c) {
    final cells = _cells();
    int best = 0;
    for (var i = 1; i < 4; i++) {
      final a = (cells[i].$1 + cells[i].$2) / 2 - c, b = (cells[best].$1 + cells[best].$2) / 2 - c;
      if (a.abs() < b.abs()) best = i;
    }
    return best;
  }

  void _select(int i, {bool tick = true}) {
    if (i == widget.selected) return _place();
    if (tick) HapticFeedback.selectionClick(); // the tick a segmented control gives on a new choice
    widget.onSelected(i);
  }

  void _dragStart(DragStartDetails d) {
    final p = d.localPosition.dx - _inset;
    if (p < _l.x || p > _r.x) return;
    _dragging = true;
    _grab = p - (_l.x + _r.x) / 2;
  }

  void _dragUpdate(DragUpdateDetails d) {
    if (!_dragging) return;
    final cells = _cells();
    double mid(int i) => (cells[i].$1 + cells[i].$2) / 2;
    double width(int i) => cells[i].$2 - cells[i].$1;
    double c = d.localPosition.dx - _inset - _grab;
    double w = width(0);
    if (c >= mid(3)) {
      w = width(3);
    } else if (c > mid(0)) {
      for (var i = 0; i < 3; i++) {
        if (c >= mid(i) && c <= mid(i + 1)) {
          w = width(i) + (width(i + 1) - width(i)) * ((c - mid(i)) / (mid(i + 1) - mid(i)));
          break;
        }
      }
    }
    c = c.clamp(cells.first.$1 + w / 2, math.max(cells.first.$1 + w / 2, cells.last.$2 - w / 2));
    final hot = _nearest(c);
    if (hot != _hot && _hot != -1) HapticFeedback.selectionClick(); // each option the dragged thumb passes over
    setState(() {
      _l.snap(c - w / 2);
      _r.snap(c + w / 2);
      _hot = hot;
    });
  }

  void _dragEnd(double velocity) {
    if (!_dragging) return;
    final i = _nearest((_l.x + _r.x) / 2);
    _dragging = false;
    _hot = -1;
    _l.v = _r.v = velocity.clamp(-1500, 1500);
    _select(i, tick: false); // the drag already ticked on it
    _wake();
  }

  void _setPress(bool down) {
    if (_reduce) return;
    _press.to(down ? PlixC.navCapsulePressScale : 1);
    _wake();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
      child: LayoutBuilder(builder: (context, box) {
        final double vw = box.maxWidth - _inset * 2;
        final oldExp = _exp;
        _measure(vw);
        if (!_placed) {
          _placed = true;
          _place(instant: true);
        } else if (!_dragging && oldExp.join() != _exp.join()) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _place());
          });
        }
        final double content = _w.fold<double>(0, (a, s) => a + s.x);
        final double squeeze = (_r.x - _l.x) * (1 - _press.x) / 2;
        const double thumbH = PlixC.segmentedHeight - PlixSpace.s4;
        final double thumbSqueeze = thumbH * (1 - _press.x) / 2;
        final double trackW = math.min(box.maxWidth, content + _inset * 2);
        final bool over = content > vw + 0.5;

        Widget capsule = SizedBox(
          width: math.max(trackW, content + _inset * 2),
          height: PlixSpace.s11,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: _inset,
                height: PlixC.segmentedHeight,
                // lighter track, the search bar's fill (Mikky, 2026-12-01: "whiter and neater, like our search bar")
                child: DecoratedBox(decoration: ShapeDecoration(color: px.surfaceContainerLow, shape: const StadiumBorder())),
              ),
              Positioned(
                left: _inset + _l.x + squeeze,
                top: PlixSpace.s4 + thumbSqueeze,
                width: math.max(0, _r.x - _l.x - squeeze * 2),
                height: math.max(0, thumbH - thumbSqueeze * 2),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: dark ? px.surfaceContainerHigh : px.surface,
                    shape: const StadiumBorder(),
                    shadows: [BoxShadow(color: PlixPalette.neutral950.withValues(alpha: dark ? 0.3 : 0.08), blurRadius: PlixSpace.s3, offset: const Offset(0, 1))],
                  ),
                ),
              ),
              ..._options(px, cs),
            ],
          ),
        );
        if (over) capsule = SingleChildScrollView(scrollDirection: Axis.horizontal, child: capsule);
        return Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: over ? null : _dragStart,
            onHorizontalDragUpdate: over ? null : _dragUpdate,
            onHorizontalDragEnd: over ? null : (d) => _dragEnd(d.primaryVelocity ?? 0),
            onHorizontalDragCancel: over ? null : () => _dragEnd(0),
            child: Listener(
              onPointerDown: (_) => _setPress(true),
              onPointerUp: (_) => _setPress(false),
              onPointerCancel: (_) => _setPress(false),
              child: FocusTraversalGroup(child: capsule),
            ),
          ),
        );
      }),
    );
  }

  List<Widget> _options(PlixTheme px, ColorScheme cs) {
    double x = _inset;
    return [
      for (var i = 0; i < 4; i++)
        () {
          final double left = x, w = _w[i].x;
          x += w;
          final bool on = _dragging ? _hot == i : widget.selected == i;
          final double e = ((w - _slot) / math.max(1, _exp[i] - _slot)).clamp(0.0, 1.0);
          final Color c = on ? px.ink : px.inkMuted;
          const double labelX = _padL + _icon + _gap;
          final hasCount = i == 1 && widget.sharedCount > 0;
          Widget count() => Container(
                height: PlixSpace.s6,
                constraints: const BoxConstraints(minWidth: PlixSpace.s6),
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s2),
                alignment: Alignment.center,
                decoration: ShapeDecoration(color: cs.inverseSurface, shape: const StadiumBorder()),
                child: Text(
                  PlixFormat.badge(widget.sharedCount),
                  style: PlixType.labelSmall.copyWith(color: cs.onInverseSurface, fontFeatures: PlixType.tabular),
                ),
              );
          return Positioned(
            left: left,
            top: 0,
            bottom: 0,
            width: math.max(0, w),
            child: Semantics(
              button: true,
              inMutuallyExclusiveGroup: true,
              selected: widget.selected == i,
              label: switch (i) {
                1 when hasCount => 'Shared with me, ${PlixFormat.count(widget.sharedCount)} new',
                1 => 'Shared with me',
                _ => LibraryFilter.labels[i],
              },
              excludeSemantics: true,
              onTap: () => _select(i),
              child: Focus(
                onKeyEvent: (node, ev) {
                  if (ev is! KeyDownEvent) return KeyEventResult.ignored;
                  final to = switch (ev.logicalKey) {
                    LogicalKeyboardKey.arrowRight => (widget.selected + 1) % 4,
                    LogicalKeyboardKey.arrowLeft => (widget.selected + 3) % 4,
                    LogicalKeyboardKey.home => 0,
                    LogicalKeyboardKey.end => 3,
                    LogicalKeyboardKey.enter || LogicalKeyboardKey.space => i,
                    _ => -1,
                  };
                  if (to < 0) return KeyEventResult.ignored;
                  _select(to);
                  return KeyEventResult.handled;
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _select(i),
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      minWidth: _exp[i],
                      maxWidth: _exp[i],
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: ((_slot - _icon) / 2) * (1 - e) + _padL * e,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  AnimatedSwitcher(
                                    duration: PlixMotion.stateChange.duration,
                                    child: Icon(on ? _icons[i].$2 : _icons[i].$1, key: ValueKey(on), size: _icon, color: c),
                                  ),
                                  if (hasCount)
                                    Positioned(top: -PlixSpace.s3, left: PlixSpace.s5, child: Opacity(opacity: 1 - e, child: count())),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: labelX - (1 - e) * _drift,
                            top: 0,
                            bottom: 0,
                            child: Opacity(
                              opacity: e * e,
                              child: Center(
                                child: Text(LibraryFilter.labels[i], maxLines: 1, softWrap: false, style: PlixType.labelLarge.copyWith(color: c)),
                              ),
                            ),
                          ),
                          if (hasCount)
                            Positioned(
                              left: labelX + _label[i] + _gap - (1 - e) * _drift,
                              top: 0,
                              bottom: 0,
                              child: Opacity(opacity: e * e, child: Center(child: count())),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }(),
    ];
  }
}

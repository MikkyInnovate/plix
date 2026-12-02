import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'switcher_kit.dart';

/// Switcher B · Filmstrip. Every page of the document on one reel, scrubbed under a fixed centre: the page under the
/// centre lifts and grows like a loupe (1.15), a bubble over it names the page while the finger is down, and each page
/// that passes ticks. The preview's pages are real; the ones after are blurred paper with a lock, and the line under
/// the reel says "Download to see all N" when one is in the middle. Each slot is a 48 dp target.
class FilmstripSwitcher extends StatefulWidget {
  const FilmstripSwitcher({super.key, required this.model});

  final SwitcherModel model;

  @override
  State<FilmstripSwitcher> createState() => _FilmstripSwitcherState();
}

/// One slot: a 48 dp target holding a 36 dp page.
const double _extent = PlixSpace.touchTarget;
const double _thumbW = PlixSpace.s9 + PlixSpace.s2;
const double _thumbH = _thumbW * PlixC.cardThumbnailRatio;
const double _loupe = 0.15;
const double _lift = PlixSpace.s3;
const double _reel = _thumbH * (1 + _loupe) + _lift + PlixSpace.s4;

class _FilmstripSwitcherState extends State<FilmstripSwitcher> {
  late final ScrollController _s = ScrollController(initialScrollOffset: _indexFor(widget.model.current.value) * _extent);
  late final ValueNotifier<int> _centre = ValueNotifier(_indexFor(widget.model.current.value));
  final ValueNotifier<bool> _bubble = ValueNotifier(false);
  bool _user = false; // the finger is on the reel (or its fling is still running)
  bool _syncing = false; // moving to follow the preview, so nothing is reported back
  Timer? _hide;

  SwitcherModel get _m => widget.model;

  int _indexFor(int slide) => slide < _m.shown ? slide : math.min(_m.shown, _m.total - 1);

  @override
  void initState() {
    super.initState();
    _s.addListener(_scrolled);
    _m.current.addListener(_follow);
  }

  @override
  void didUpdateWidget(FilmstripSwitcher old) {
    super.didUpdateWidget(old);
    if (old.model.current != widget.model.current) {
      old.model.current.removeListener(_follow);
      widget.model.current.addListener(_follow);
    }
  }

  @override
  void dispose() {
    _hide?.cancel();
    _m.current.removeListener(_follow);
    _s.dispose();
    _centre.dispose();
    _bubble.dispose();
    super.dispose();
  }

  bool get _reduce => MediaQuery.disableAnimationsOf(context);

  /// The preview moved by itself (a swipe on the page, the edge of the run): the reel follows.
  void _follow() {
    if (_user || !_s.hasClients) return;
    final int slide = _m.current.value;
    final int c = _centre.value;
    if (slide >= _m.shown && c >= _m.shown) return; // already among the locked pages
    _moveTo(_indexFor(slide), report: false);
  }

  void _moveTo(int i, {required bool report}) {
    if (!_s.hasClients) return;
    i = i.clamp(0, _m.total - 1);
    _syncing = true; // a tap or a follow moves the reel; only a finger on it reports page by page
    if (_reduce) {
      _s.jumpTo(i * _extent);
      _syncing = false;
    } else {
      _s
          .animateTo(i * _extent, duration: PlixMotion.tabSwitch.duration, curve: PlixMotion.tabSwitch.curve)
          .whenComplete(() => _syncing = false);
    }
    if (report) _show(i);
  }

  void _scrolled() {
    final int c = (_s.offset / _extent).round().clamp(0, _m.total - 1);
    final int was = _centre.value;
    if (c == was) return;
    _centre.value = c;
    if (_syncing || !_user) return;
    // Over the preview the page itself turns (and ticks, as a swipe does); over locked pages only the reel ticks.
    if (c >= _m.shown && was >= _m.shown) {
      plixHaptic(PlixHaptics.reorderSlot);
    } else {
      _show(c);
    }
  }

  void _show(int i) => _m.onShow(i < _m.shown ? i : _m.shown);

  bool _onNote(ScrollNotification n) {
    if (n is ScrollStartNotification && n.dragDetails != null) {
      _user = true;
      _hide?.cancel();
      _bubble.value = true;
    } else if (n is ScrollEndNotification && _user) {
      _user = false;
      _hide?.cancel();
      _hide = Timer(const Duration(milliseconds: 700), () => _bubble.value = false);
    }
    return false;
  }

  void _tap(int i) {
    if (i == _centre.value) {
      if (i < _m.shown) {
        _m.onPick(i);
      } else {
        _m.onLocked(i);
      }
      return;
    }
    plixHaptic(PlixHaptics.reorderSlot);
    _moveTo(i, report: true);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return LayoutBuilder(builder: (context, box) {
      final double side = math.max(0, (box.maxWidth - _extent) / 2);
      final Widget reel = NotificationListener<ScrollNotification>(
        onNotification: _onNote,
        child: ShaderMask(
          // The reel dissolves into the stage at both ends.
          blendMode: BlendMode.dstIn,
          shaderCallback: (r) => const LinearGradient(
            colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
            stops: [0, 0.16, 0.84, 1],
          ).createShader(r),
          child: ListView.builder(
            controller: _s,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: side),
            physics: const _SnapPhysics(extent: _extent),
            itemExtent: _extent,
            itemCount: _m.total,
            clipBehavior: Clip.none,
            itemBuilder: (context, i) => _slot(context, i),
          ),
        ),
      );

      return Semantics(
        container: true,
        label: 'Pages',
        child: ValueListenableBuilder<int>(
          valueListenable: _centre,
          builder: (context, c, child) => Semantics(
            value: _m.pageValue(c),
            increasedValue: c < _m.total - 1 ? _m.pageValue(c + 1) : null,
            decreasedValue: c > 0 ? _m.pageValue(c - 1) : null,
            onIncrease: c < _m.total - 1 ? () => _moveTo(c + 1, report: true) : null,
            onDecrease: c > 0 ? () => _moveTo(c - 1, report: true) : null,
            child: child,
          ),
          child: ExcludeSemantics(
            child: Column(
              children: [
                SizedBox(
                  height: _reel,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(child: reel),
                      // The bubble over the centre while the finger is down.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: -PlixSpace.s9 + PlixSpace.s2,
                        child: IgnorePointer(child: Center(child: _Bubble(show: _bubble, centre: _centre, shown: _m.shown))),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: PlixSpace.s2),
                SizedBox(
                  height: lineHeightOfStyle(PlixType.labelMedium),
                  child: ValueListenableBuilder<int>(
                    valueListenable: _centre,
                    builder: (context, c, _) {
                      final locked = c >= _m.shown;
                      return AnimatedSwitcher(
                        duration: _reduce ? PlixMotion.reduced.duration : PlixMotion.stateChange.duration,
                        child: locked
                            ? Row(
                                key: const ValueKey('locked'),
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(PhosphorIconsFill.lockSimple, size: PlixIcon.sm - 2, color: px.ink),
                                  const SizedBox(width: PlixSpace.s2),
                                  Text('Download to see all ${_m.total}', style: PlixType.labelMedium.copyWith(color: px.ink, fontFeatures: PlixType.tabular)),
                                ],
                              )
                            : Text.rich(
                                key: const ValueKey('open'),
                                TextSpan(children: [
                                  TextSpan(text: 'Page ${c + 1}', style: PlixType.labelMedium.copyWith(color: px.ink, fontFeatures: PlixType.tabular)),
                                  TextSpan(text: ' of ${_m.total}', style: PlixType.labelMedium.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
                                ]),
                              ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _slot(BuildContext context, int i) {
    final px = PlixTheme.of(context);
    final bool locked = i >= _m.shown;
    final Color edge = paperEdge(context);
    final Widget face = locked ? LockedPaper(seed: i) : widget.model.thumb(context, i);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tap(i),
      child: AnimatedBuilder(
        animation: _s,
        child: RepaintBoundary(
          child: ClipRRect(borderRadius: BorderRadius.circular(PlixRadius.small), child: face),
        ),
        builder: (context, child) {
          final double off = _s.hasClients && _s.position.hasPixels ? _s.offset : _centre.value * _extent;
          // 1 under the centre, 0 one slot away: the loupe grows the page and lifts it as it passes.
          final double near = (1 - ((i * _extent - off).abs() / _extent)).clamp(0.0, 1.0);
          final double k = Curves.easeOut.transform(near);
          final bool on = near > 0.5;
          return Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: PlixSpace.s2),
              child: Transform.translate(
                offset: Offset(0, -_lift * k),
                child: Transform.scale(
                  scale: 1 + _loupe * k,
                  alignment: Alignment.bottomCenter,
                  child: Opacity(
                    opacity: locked ? 0.75 + 0.25 * k : 0.8 + 0.2 * k,
                    child: Container(
                      width: _thumbW,
                      height: _thumbH,
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(PlixRadius.small),
                        border: Border.all(
                          color: on && !locked ? px.selectedBorder : edge,
                          width: on && !locked ? PlixSpace.s1 : PlixC.cardBorderWidth,
                          strokeAlign: BorderSide.strokeAlignOutside,
                        ),
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(PlixRadius.small),
                        boxShadow: [
                          if (k > 0)
                            BoxShadow(
                              color: px.liftKey.withValues(alpha: 0.2 * k),
                              blurRadius: PlixSpace.s4 * k,
                              offset: Offset(0, PlixSpace.s2 * k),
                            ),
                        ],
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

double lineHeightOfStyle(TextStyle s) => (s.fontSize ?? 12) * (s.height ?? 1.3);

/// The page number over the loupe while scrubbing: ink on the inverse surface, a lock on a page past the preview. Pops
/// in on a spring; Remove animations: fades.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.show, required this.centre, required this.shown});

  final ValueNotifier<bool> show;
  final ValueNotifier<int> centre;
  final int shown;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    return ValueListenableBuilder<bool>(
      valueListenable: show,
      builder: (context, on, _) => AnimatedOpacity(
        opacity: on ? 1 : 0,
        duration: reduce ? PlixMotion.reduced.duration : PlixMotion.stateChange.duration,
        child: AnimatedScale(
          scale: on || reduce ? 1 : 0.6,
          alignment: Alignment.bottomCenter,
          duration: on ? PlixMotion.stickerSettle.duration : PlixMotion.stateChange.duration,
          curve: on ? PlixMotion.stickerSettle.curve : PlixMotion.stateChange.curve,
          child: ValueListenableBuilder<int>(
            valueListenable: centre,
            builder: (context, c, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s4, vertical: PlixSpace.s1),
                  decoration: BoxDecoration(color: cs.inverseSurface, borderRadius: BorderRadius.circular(PlixRadius.chip)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (c >= shown) ...[
                        Icon(PhosphorIconsFill.lockSimple, size: PlixIcon.sm - 4, color: cs.onInverseSurface),
                        const SizedBox(width: PlixSpace.s1),
                      ],
                      Text('${c + 1}', style: PlixType.labelLarge.copyWith(color: cs.onInverseSurface, fontFeatures: PlixType.tabular)),
                    ],
                  ),
                ),
                CustomPaint(size: const Size(PlixSpace.s4, PlixSpace.s2), painter: _Tail(cs.inverseSurface)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tail extends CustomPainter {
  const _Tail(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_Tail old) => old.color != color;
}

/// Lands every fling on a slot, with the platform's own feel for the throw.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({required this.extent, super.parent});

  final double extent;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) => _SnapPhysics(extent: extent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final Tolerance tol = toleranceFor(position);
    final Simulation? free = super.createBallisticSimulation(position, velocity);
    double target = free?.x(double.infinity) ?? position.pixels;
    target = ((target / extent).round() * extent).clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < tol.distance && velocity.abs() < tol.velocity) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tol);
  }

  @override
  bool get allowImplicitScrolling => false;
}

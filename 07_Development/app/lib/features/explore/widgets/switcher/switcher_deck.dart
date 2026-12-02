import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'switcher_kit.dart';

/// Switcher A · Fanned deck. The preview's pages are a small stack of real paper, fanned a few degrees. A flick sends
/// the top page off to the left (it follows the finger, tilts, and the page under it rises into place on a spring); a
/// flick the other way brings it back. The pages that come with the download are the deck's thickness, under a last
/// card that says how many. Tap the top page to open it.
class PreviewDeck extends StatefulWidget {
  const PreviewDeck({
    super.key,
    required this.model,
    required this.page,
    required this.cardWidth,
    required this.onChanged,
    required this.onOpen,
  });

  final SwitcherModel model;

  /// A preview page at full size (the stage's own page, with its loading look).
  final Widget Function(BuildContext context, int page) page;
  final double cardWidth;

  /// The card on top changed (0 … shown; shown is the "more pages" card).
  final ValueChanged<int> onChanged;
  final VoidCallback onOpen;

  @override
  State<PreviewDeck> createState() => _PreviewDeckState();
}

/// The fan, by depth under the top card: tilt (radians), shift (in card widths), drop (dp), scale.
const List<double> _tilt = [0, 0.065, -0.05, 0.035];
const List<double> _shift = [0, 0.04, -0.035, 0.022];
const List<double> _drop = [0, 4, 8, 11];
const List<double> _scale = [1, 0.975, 0.95, 0.93];

double _at(List<double> v, double d) {
  final double c = d.clamp(0, v.length - 1.0);
  final int i = c.floor();
  if (i >= v.length - 1) return v.last;
  return lerpDouble(v[i], v[i + 1], c - i)!;
}

class _PreviewDeckState extends State<PreviewDeck> with SingleTickerProviderStateMixin {
  late final AnimationController _p = AnimationController.unbounded(vsync: this, value: widget.model.current.value.toDouble());
  late int _settled = _p.value.round();
  int _from = 0;
  Timer? _hintTimer;

  /// The swipe hint plays once a session: the top page lifts a little toward the left and drops back.
  static bool _hinted = false;

  /// A springy settle with a touch of overshoot (damping ratio ~0.72): the page under it rises and settles.
  static const SpringDescription _spring = SpringDescription(mass: 1, stiffness: 320, damping: 26);

  int get _last => widget.model.shown + (widget.model.more > 0 ? 1 : 0) - 1;
  double get _fly => widget.cardWidth * 1.3;

  @override
  void initState() {
    super.initState();
    _p.addListener(_tick);
    widget.model.current.addListener(_external);
    _hintTimer = Timer(const Duration(milliseconds: 900), _hint);
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    widget.model.current.removeListener(_external);
    _p.dispose();
    super.dispose();
  }

  bool get _reduce => MediaQuery.disableAnimationsOf(context);

  void _hint() {
    if (!mounted || _hinted || _reduce || _last < 1 || _p.isAnimating || _settled != 0) return;
    _hinted = true;
    _p
        .animateTo(0.14, duration: PlixMotion.stateChange.duration, curve: PlixEasing.emphasizedDecelerate)
        .then((_) => mounted ? _p.animateWith(SpringSimulation(_spring, _p.value, 0, 0)) : null);
  }

  /// A tick and a report each time a new card becomes the top one, as the finger passes the halfway point.
  void _tick() {
    final int r = _p.value.round().clamp(0, math.max(0, _last)).toInt();
    if (r == _settled) return;
    _settled = r;
    plixHaptic(PlixHaptics.reorderSlot);
    widget.onChanged(r);
  }

  /// Someone else moved the preview (the reader came back, the file's type turned out not to be a PDF).
  void _external() {
    final int v = widget.model.current.value.clamp(0, math.max(0, _last)).toInt();
    if (v == _settled || _p.isAnimating) return;
    _settled = v;
    _p.value = v.toDouble();
  }

  void _go(int target, [double velocity = 0]) {
    target = target.clamp(0, math.max(0, _last)).toInt();
    if (_reduce) {
      _p.animateTo(target.toDouble(), duration: PlixMotion.reduced.duration, curve: PlixMotion.reduced.curve);
    } else {
      _p.animateWith(SpringSimulation(_spring, _p.value, target.toDouble(), velocity));
    }
  }

  void _start(DragStartDetails _) {
    _hintTimer?.cancel();
    _hinted = true;
    _p.stop();
    _from = _p.value.round();
  }

  void _update(DragUpdateDetails d) {
    double dv = -d.delta.dx / _fly;
    final double next = _p.value + dv;
    // Past either end the paper resists.
    if (next < 0 || next > _last) dv *= 0.3;
    _p.value += dv;
  }

  void _end(DragEndDetails d) {
    final double v = -d.velocity.pixelsPerSecond.dx / _fly;
    final double moved = _p.value - _from;
    // A page goes once it is a fifth of the way off, or with any real flick; otherwise it drops back on the deck.
    int target = _from;
    if (v.abs() > 0.6) {
      target = _from + v.sign.toInt();
    } else if (moved.abs() > 0.2) {
      target = _from + moved.sign.toInt();
    }
    _go(target, v);
  }

  void _tap() {
    if (_settled < widget.model.shown) {
      widget.onOpen();
    } else {
      widget.model.onLocked(widget.model.shown);
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final m = widget.model;
    final double w = widget.cardWidth, h = w * PlixC.cardThumbnailRatio;
    final int thick = math.min(m.more, 8);
    final Color edge = paperEdge(context);

    Widget card(int i) {
      final bool end = i >= m.shown;
      final Widget face = end
          ? _EndFace(more: m.more, total: m.total, shown: m.shown)
          : KeyedSubtree(key: ValueKey('page$i'), child: widget.page(context, i));
      return SizedBox(
        width: w,
        height: h,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The rest of the document: sheet edges under the last card, and the brand's hard sticker shadow under them.
            if (end && thick > 0)
              for (var k = thick; k >= 1; k--)
                Positioned(
                  left: k * 0.6,
                  right: -k * 0.6,
                  top: k * 1.6,
                  bottom: -k * 1.6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: PlixPalette.grey0,
                      borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                      border: Border.all(color: edge, width: PlixC.cardBorderWidth),
                    ),
                  ),
                ),
            Positioned.fill(
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                  border: Border.all(color: edge, width: PlixC.cardBorderWidth),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                  child: ColoredBox(color: PlixPalette.grey0, child: face),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final Widget stack = AnimatedBuilder(
      animation: _p,
      builder: (context, _) {
        final double p = _p.value;
        final bool reduce = _reduce;
        final children = <Widget>[];
        for (var i = _last; i >= 0; i--) {
          final double f = p - i;
          if (f >= 1) continue; // flown off
          double dx, dy, rot, sc, lift;
          if (f > 0 || (i == 0 && f < 0)) {
            // Leaving (or, on the first page, pulled the wrong way): along an arc, tilting the way it goes.
            dx = -f * _fly;
            dy = f.abs() * f.abs() * h * 0.08;
            rot = reduce ? 0 : -f * 0.28;
            sc = 1;
            lift = 1;
          } else {
            final double d = -f;
            dx = _at(_shift, d) * w;
            dy = _at(_drop, d);
            rot = reduce ? 0 : _at(_tilt, d);
            sc = _at(_scale, d);
            lift = (1 - d).clamp(0.0, 1.0);
          }
          final double fade = (f <= 0 && -f > 3) ? (4 + f).clamp(0.0, 1.0) : 1.0;
          children.add(
            Transform(
              key: ValueKey(i),
              alignment: Alignment.bottomCenter,
              transform: Matrix4.translationValues(dx, dy, 0)
                ..rotateZ(rot)
                ..scaleByDouble(sc, sc, 1, 1),
              child: Opacity(
                opacity: fade,
                child: DecoratedBox(
                  // Soft lift for the card on top, so it reads as the one you hold.
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(PlixRadius.thumbnail),
                    boxShadow: [
                      BoxShadow(
                        color: px.liftKey.withValues(alpha: 0.06 + 0.1 * lift),
                        blurRadius: PlixSpace.s2 + PlixSpace.s6 * lift,
                        offset: Offset(0, PlixSpace.s1 + PlixSpace.s3 * lift),
                      ),
                    ],
                  ),
                  child: RepaintBoundary(child: card(i)),
                ),
              ),
            ),
          );
        }
        return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: children);
      },
    );

    return ValueListenableBuilder<int>(
      valueListenable: m.current,
      builder: (context, cur, child) => Semantics(
        container: true,
        label: 'Preview pages, a stack of ${m.shown}',
        hint: m.more > 0 ? '${PlixFormat.countNoun(m.more, 'more page', 'more pages')} after download' : null,
        value: m.slideValue(cur),
        increasedValue: cur < _last ? m.slideValue(cur + 1) : null,
        decreasedValue: cur > 0 ? m.slideValue(cur - 1) : null,
        onIncrease: cur < _last ? () => _go(cur + 1) : null,
        onDecrease: cur > 0 ? () => _go(cur - 1) : null,
        onTap: _tap,
        child: child,
      ),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: _start,
          onHorizontalDragUpdate: _update,
          onHorizontalDragEnd: _end,
          onTap: _tap,
          child: Padding(
            // Room under the stack for its thickness.
            padding: const EdgeInsets.only(bottom: PlixSpace.s5),
            child: Center(child: stack),
          ),
        ),
      ),
    );
  }
}

/// The deck's last card: what the download adds. Paper is white in both themes, so its words use the paper greys.
class _EndFace extends StatelessWidget {
  const _EndFace({required this.more, required this.total, required this.shown});

  final int more, total, shown;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(PlixSpace.s6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '+$more',
            style: PlixType.displayMedium.copyWith(color: PlixPalette.neutral900, fontFeatures: PlixType.tabular),
          ),
          const SizedBox(height: PlixSpace.s2),
          Text(
            more == 1 ? 'more page after download' : 'more pages after download',
            textAlign: TextAlign.center,
            style: PlixType.bodyMedium.copyWith(color: PlixPalette.neutral600),
          ),
          const SizedBox(height: PlixSpace.s6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(PlixIcons.download, size: PlixIcon.sm, color: PlixPalette.neutral600),
              const SizedBox(width: PlixSpace.s2),
              Text(
                'Pages ${shown + 1}–$total',
                style: PlixType.labelMedium.copyWith(color: PlixPalette.neutral600, fontFeatures: PlixType.tabular),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A's foot: one honest line under the deck: where you are, and what the preview holds.
class DeckFoot extends StatelessWidget {
  const DeckFoot({super.key, required this.model});

  final SwitcherModel model;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final strong = PlixType.labelMedium.copyWith(color: px.ink, fontFeatures: PlixType.tabular);
    final quiet = PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular);
    return ValueListenableBuilder<int>(
      valueListenable: model.current,
      builder: (context, cur, _) {
        final List<InlineSpan> spans = cur < model.shown
            ? [
                TextSpan(text: 'Page ${cur + 1} of ${model.total}', style: strong),
                if (model.more > 0) TextSpan(text: '  ·  first ${model.shown} in the preview', style: quiet),
              ]
            : [TextSpan(text: 'Pages ${model.shown + 1}–${model.total} come with the download', style: strong)];
        return ExcludeSemantics(
          child: Center(child: Text.rich(TextSpan(children: spans), maxLines: 1, overflow: TextOverflow.ellipsis)),
        );
      },
    );
  }
}

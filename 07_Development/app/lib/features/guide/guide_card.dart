import 'package:flutter/foundation.dart' show listEquals;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../router/routes.dart';
import '../../ui/plix_snack.dart';
import '../onboarding/widgets/semester_slider.dart' show ConfettiBurstPainter;
import 'guide_progress.dart';
import 'guide_tip.dart';

/// "How Plix works", the first-time guide's card at the top of Explore (09_Launch/picks/onboarding-guide.html,
/// version C · Tips in place, Mikky's pick). A segmented ring with the count, "5 things to try · N of 5 done" and a
/// caret; a tap opens the five steps in place. Each step ticks itself when the student really does it; a step not done
/// yet takes them there.
///
/// Mikky's note (parity 1796160548006): every step has its own Tag colour and icon, so the ring fills up like a set of
/// stickers. A step done while the card shows (or done elsewhere, the next time Explore shows) gets a moment: its
/// circle pops with a burst in its colour and a "Nice" banner. All five: the ring closes, confetti in every colour,
/// a heavy haptic and a tick, and the card turns into "You're all set" with a "Let's go" that puts it away for good.
/// Reduce motion: no pops, no confetti, just the finish state.
class GuideCard extends StatefulWidget {
  const GuideCard({super.key, required this.onSearch, required this.onOpenNote, this.progress});

  /// Puts the cursor in Explore's search.
  final VoidCallback onSearch;

  /// Opens the first course on the wall, so a note is a tap away.
  final VoidCallback onOpenNote;

  /// For tests; the app's [GuideProgress.instance] otherwise.
  final GuideProgress? progress;

  /// The steps' words (HTML `STEPS`).
  static const Map<GuideStep, (String, String)> words = {
    GuideStep.search: ('Search a course', 'Find yours by its code'),
    GuideStep.open: ('Open a note', 'Read it or download it free'),
    GuideStep.scanned: ('Scan or import', 'Tap the Scan button'),
    GuideStep.publish: ('Publish a note', 'Share one from your Library'),
    GuideStep.helped: ('Help someone', 'Happens when a student opens it'),
  };

  /// Each step's Tag colour and icon: the circle fills with the colour and its icon turns to ink once it's done.
  static final Map<GuideStep, (PlixTagColor, IconData)> looks = {
    GuideStep.search: (PlixTagColors.sky, PhosphorIconsBold.magnifyingGlass),
    GuideStep.open: (PlixTagColors.aqua, PhosphorIconsBold.bookOpen),
    GuideStep.scanned: (PlixTagColors.butter, PhosphorIconsBold.scan),
    GuideStep.publish: (PlixTagColors.apricot, PhosphorIconsBold.paperPlaneTilt),
    GuideStep.helped: (PlixTagColors.coral, PhosphorIconsBold.handHeart),
  };

  /// The finish state's words.
  static const finishTitle = "You're all set";
  static const finishLine = 'Time to enjoy the full experience of Plix.';
  static const finishAction = "Let's go";

  @override
  State<GuideCard> createState() => _GuideCardState();
}

class _GuideCardState extends State<GuideCard> with TickerProviderStateMixin {
  GuideProgress get _g => widget.progress ?? GuideProgress.instance;
  bool _open = false;

  /// The ring's little pulse when a step ticks (HTML `pulse`), with a burst in [_ringColor].
  late final AnimationController _pulse;
  Color? _ringColor;

  /// Each step's moment: its circle pops and its ring segment fills.
  final Map<GuideStep, AnimationController> _pops = {};

  /// The all-done moment: the confetti, the haptics and the turn to the finish state.
  late final AnimationController _finale;
  static const _morphAt = 0.22;
  static const _tickAt = 0.34;
  bool _heavyDone = false;
  bool _tickDone = false;
  bool _flushQueued = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: PlixDurations.longer);
    _finale = AnimationController(vsync: this, duration: PlixDurations.settle * 2.5)..addListener(_finaleTick);
    _g.addListener(_changed);
    _queueFlush();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _queueFlush(); // back on Explore (a tab switch or a closed screen): moments that waited play now
  }

  @override
  void dispose() {
    _g.removeListener(_changed);
    _pulse.dispose();
    _finale.dispose();
    for (final c in _pops.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Explore is on screen: its tab is live and nothing covers it.
  bool get _visible => TickerMode.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);

  void _changed() {
    if (!mounted) return;
    setState(() {});
    _queueFlush();
  }

  void _queueFlush() {
    if (_flushQueued) return;
    _flushQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _flushQueued = false;
      _flush();
    });
  }

  AnimationController _pop(GuideStep step) =>
      _pops.putIfAbsent(step, () => AnimationController(vsync: this, duration: PlixMotion.stickerSettle.duration * 1.4));

  /// Plays the moments of the steps done since the card last showed them.
  void _flush() {
    if (!mounted || !_g.showCard || !_visible) return;
    final fresh = _g.uncheered;
    if (fresh.isEmpty) return;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final n = _g.doneCount;
    final total = GuideStep.values.length;
    _g.cheer(fresh);
    if (!reduce) {
      for (final s in fresh) {
        _pop(s).forward(from: 0);
      }
      _ringColor = GuideCard.looks[fresh.last]!.$1.bg;
      _pulse.forward(from: 0);
    }
    final view = View.of(context);
    final dir = Directionality.of(context);
    if (_g.allDone) {
      _heavyDone = _tickDone = false;
      if (reduce) {
        _finaleTick(force: true);
      } else {
        _finale.forward(from: 0);
      }
      SemanticsService.sendAnnouncement(view, 'All $total done. ${GuideCard.finishTitle}. ${GuideCard.finishLine}', dir);
    } else {
      final title = GuideCard.words[fresh.last]!.$1;
      final what = fresh.length == 1 ? '$title: done' : '${fresh.length} more done';
      showPlixSnack(context, 'Nice. $what · $n of $total'); // the banner brings the light haptic
      SemanticsService.sendAnnouncement(
          view, fresh.length == 1 ? '$title done, $n of $total' : '${fresh.length} more done, $n of $total', dir);
    }
    setState(() {});
  }

  /// The finale's beats: a heavy haptic as the card turns, then a selection tick.
  void _finaleTick({bool force = false}) {
    final v = force ? 1.0 : _finale.value;
    if (!_heavyDone && v >= _morphAt) {
      _heavyDone = true;
      HapticFeedback.heavyImpact();
      if (mounted) setState(() {});
    }
    if (!_tickDone && v >= _tickAt) {
      _tickDone = true;
      HapticFeedback.selectionClick();
    }
  }

  /// The finish state shows once the finale has turned (or right away when it played before).
  bool get _finished => _g.celebrated && !(_finale.isAnimating && _finale.value < _morphAt);

  void _toggle() {
    GuideTips.hide();
    setState(() => _open = !_open);
  }

  void _go(GuideStep step) {
    switch (step) {
      case GuideStep.search:
        widget.onSearch();
      case GuideStep.open:
        widget.onOpenNote();
      case GuideStep.scanned:
        final open = GuideNav.openScan;
        open != null ? open() : context.push(R.s20);
      case GuideStep.publish:
        context.go(R.s10);
      case GuideStep.helped:
        context.go(R.s50);
    }
  }

  void _hide() {
    final g = _g;
    final done = g.allDone;
    g.hide();
    if (!done) showPlixSnack(context, 'Guide hidden.', action: 'Undo', onAction: g.unhide);
  }

  /// How full each step's ring segment is (0 to 1); a step having its moment draws its segment in.
  List<double> _fills() => [
        for (final s in GuideStep.values)
          if (!_g.isDone(s))
            0
          else if (_pops[s]?.isAnimating ?? false)
            Curves.easeOutCubic.transform(const Interval(0, 0.5).transform(_pops[s]!.value))
          else
            1,
      ];

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedSize(
      duration: reduce ? PlixMotion.reduced.duration : PlixMotion.sheetEnter.duration,
      curve: PlixMotion.sheetEnter.curve,
      alignment: Alignment.topCenter,
      child: _g.showCard ? _card(context, reduce) : const SizedBox(width: double.infinity),
    );
  }

  Color _ground(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // HTML .how: the card ground with a breath of brand (8%, 16% in dark)
    return Color.alphaBlend(px.brand.withValues(alpha: dark ? 0.16 : 0.08), px.surfaceContainerLow);
  }

  Widget _card(BuildContext context, bool reduce) {
    const radius = BorderRadius.all(Radius.circular(PlixRadius.sheet));
    final motion = reduce ? PlixMotion.reduced : PlixMotion.container;
    final finished = _finished;
    return Padding(
      padding: const EdgeInsets.only(bottom: PlixSpace.s5),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: _ground(context), borderRadius: radius),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: AnimatedSize(
                duration: motion.duration,
                curve: motion.curve,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: motion.duration,
                  switchInCurve: motion.curve,
                  switchOutCurve: Curves.easeIn,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      for (final w in previous) Positioned(top: 0, left: 0, right: 0, child: w),
                      if (current != null) current,
                    ],
                  ),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(scale: Tween(begin: reduce ? 1.0 : 0.96, end: 1.0).animate(a), child: child),
                  ),
                  child: finished
                      ? KeyedSubtree(key: const ValueKey('finish'), child: _finish(context, reduce))
                      : KeyedSubtree(key: const ValueKey('steps'), child: _list(context, reduce)),
                ),
              ),
            ),
          ),
          // the all-done confetti, from the middle of the card
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _finale,
                builder: (context, _) => _finale.isAnimating && _finale.value > _morphAt / 2
                    ? CustomPaint(
                        painter: ConfettiBurstPainter(t: const Interval(_morphAt / 2, 1).transform(_finale.value), seed: 23),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, bool reduce) {
    final px = PlixTheme.of(context);
    final n = _g.doneCount;
    final total = GuideStep.values.length;
    final motion = reduce ? PlixMotion.reduced : PlixMotion.sheetEnter;
    const radius = BorderRadius.all(Radius.circular(PlixRadius.sheet));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          label: 'How Plix works. $n of $total done',
          excludeSemantics: true,
          child: InkWell(
            onTap: _toggle,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: PlixSpace.s13),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s5, vertical: PlixSpace.s4),
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: Listenable.merge([_pulse, ..._pops.values]),
                      builder: (context, _) => Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          if (_pulse.isAnimating && _ringColor != null)
                            Positioned.fill(child: CustomPaint(painter: _Spark(_pulse.value, _ringColor!, reach: 16))),
                          Transform.scale(
                            scale: _pulse.isAnimating ? _popScale(_pulse.value, peak: 1.08) : 1,
                            child: _Ring(
                              fills: _fills(),
                              size: PlixSpace.s10,
                              center: Text(
                                '$n',
                                style: PlixType.labelMedium.copyWith(color: px.ink, fontWeight: FontWeight.w800, fontFeatures: PlixType.tabular),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: PlixSpace.s5),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('How Plix works', style: PlixType.titleMedium.copyWith(color: px.ink)),
                          Text(
                            '$total things to try · $n of $total done',
                            style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: motion.duration,
                      curve: motion.curve,
                      child: Icon(PlixIcons.down, size: PlixIcon.md, color: px.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: motion.duration,
          curve: motion.curve,
          alignment: Alignment.topCenter,
          child: _open ? _steps(context) : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _steps(BuildContext context) {
    final px = PlixTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.s3, 0, PlixSpace.s3, PlixSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final step in GuideStep.values)
            _StepRow(step: step, done: _g.isDone(step), pop: _pops[step], onTap: () => _go(step)),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _hide,
              style: TextButton.styleFrom(
                foregroundColor: px.inkMuted,
                overlayColor: Colors.transparent,
                minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget),
                padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s5),
                textStyle: PlixType.labelLarge,
              ),
              child: const Text('Hide this'),
            ),
          ),
        ],
      ),
    );
  }

  /// The finish state: the closed ring, the words, the five stickers earned and "Let's go".
  Widget _finish(BuildContext context, bool reduce) {
    final px = PlixTheme.of(context);
    final ground = _ground(context);
    final steps = GuideStep.values;
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlixSpace.s6, PlixSpace.s6, PlixSpace.s6, PlixSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Ring(
                fills: const [1, 1, 1, 1, 1],
                size: PlixSpace.s12,
                stroke: PlixSpace.s3,
                center: Icon(PhosphorIconsBold.check, size: PlixIcon.md, color: px.ink),
              ),
              const SizedBox(width: PlixSpace.s6),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(GuideCard.finishTitle, style: PlixType.headlineMedium.copyWith(color: px.ink)),
                ),
              ),
            ],
          ),
          const SizedBox(height: PlixSpace.s5),
          Text(GuideCard.finishLine, style: PlixType.bodyLarge.copyWith(color: px.inkMuted)),
          const SizedBox(height: PlixSpace.s7),
          Row(
            children: [
              // the five stickers earned, landing one after another as the card turns
              ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _finale,
                  builder: (context, _) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, s) in steps.indexed)
                        Align(
                          widthFactor: i == steps.length - 1 ? 1 : 0.78,
                          child: Transform.scale(
                            scale: reduce || !_finale.isAnimating
                                ? 1
                                : _popScale(
                                    Interval(_morphAt + i * 0.07, math.min(1, _morphAt + i * 0.07 + 0.3)).transform(_finale.value),
                                    from: 0,
                                    peak: 1.2,
                                  ),
                            child: _Sticker(step: s, size: PlixSpace.s9, edge: ground),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              FilledButton(
                onPressed: _g.hide,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(PlixSpace.touchTarget * 2, PlixSpace.touchTarget),
                  padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s7),
                  textStyle: PlixType.labelLarge,
                ),
                child: const Text(GuideCard.finishAction),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A spring pop for 0..1: up past [peak], a touch under, settle at 1. Starts at [from] (below 1 when it grows in).
double _popScale(double t, {double from = 1, double peak = 1.2}) {
  if (t <= 0) return from;
  if (t >= 1) return 1;
  if (t < 0.4) return from + (peak - from) * Curves.easeOut.transform(t / 0.4);
  if (t < 0.7) return peak + (0.96 - peak) * Curves.easeInOut.transform((t - 0.4) / 0.3);
  return 0.96 + 0.04 * Curves.easeOut.transform((t - 0.7) / 0.3);
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.done, required this.onTap, this.pop});

  final GuideStep step;
  final bool done;
  final VoidCallback onTap;

  /// Runs while this step has its moment.
  final AnimationController? pop;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final (title, hint) = GuideCard.words[step]!;
    final (tag, _) = GuideCard.looks[step]!;
    final circle = _circle(px, reduce);
    return Semantics(
      button: !done,
      label: '$title. $hint. ${done ? 'Done' : 'Not done yet'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: done ? null : onTap,
        borderRadius: const BorderRadius.all(Radius.circular(PlixRadius.control)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PlixSpace.s12 - PlixSpace.s2),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s4, vertical: PlixSpace.s3),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 28,
                  child: pop == null
                      ? circle
                      : AnimatedBuilder(
                          animation: pop!,
                          child: circle,
                          builder: (context, child) {
                            final t = pop!.value;
                            final live = pop!.isAnimating;
                            return Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                if (live) Positioned.fill(child: CustomPaint(painter: _Spark(t, tag.bg, reach: 14))),
                                Transform.scale(scale: live ? _popScale(t, from: 0.55, peak: 1.25) : 1, child: child),
                              ],
                            );
                          },
                        ),
                ),
                const SizedBox(width: PlixSpace.s5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: reduce ? Duration.zero : PlixMotion.stateChange.duration,
                        style: PlixType.titleSmall.copyWith(color: done ? px.inkMuted : px.ink),
                        child: Text(title),
                      ),
                      Text(hint, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                    ],
                  ),
                ),
                if (!done) ...[
                  const SizedBox(width: PlixSpace.s4),
                  Icon(PhosphorIconsBold.caretRight, size: PlixIcon.sm, color: px.inkMuted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _circle(PlixTheme px, bool reduce) {
    final (tag, icon) = GuideCard.looks[step]!;
    return AnimatedContainer(
      duration: reduce ? Duration.zero : PlixMotion.stateChange.duration,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? tag.bg : null,
        border: done ? null : Border.all(color: px.ink.withValues(alpha: 0.22), width: 2),
      ),
      child: Center(
        child: Icon(icon, size: PlixIcon.sm, color: done ? tag.on : px.ink.withValues(alpha: 0.4)),
      ),
    );
  }
}

/// A done step's coloured circle with its icon, for the finish state's row of five.
class _Sticker extends StatelessWidget {
  const _Sticker({required this.step, required this.size, required this.edge});

  final GuideStep step;
  final double size;

  /// The card ground, as a die-cut edge between overlapping stickers.
  final Color edge;

  @override
  Widget build(BuildContext context) {
    final (tag, icon) = GuideCard.looks[step]!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: tag.bg, border: Border.all(color: edge, width: 2.5)),
      child: Icon(icon, size: PlixIcon.sm, color: tag.on),
    );
  }
}

/// The segmented progress ring: one arc per step, filled in the step's Tag colour, on a quiet track.
class _Ring extends StatelessWidget {
  const _Ring({required this.fills, required this.size, required this.center, this.stroke = PlixSpace.s2 + 1});

  final List<double> fills;
  final double size;
  final double stroke;
  final Widget center;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          fills: fills,
          colors: [for (final s in GuideStep.values) GuideCard.looks[s]!.$1.bg],
          track: px.ink.withValues(alpha: 0.1),
          stroke: stroke,
        ),
        child: Center(child: center),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.fills, required this.colors, required this.track, required this.stroke});
  final List<double> fills;
  final List<Color> colors;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width / 2 - stroke / 2);
    final n = fills.length;
    const gap = 0.22; // radians between segments
    final seg = math.pi * 2 / n - gap;
    Paint arc(Color c) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = c;
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + gap / 2 + i * (seg + gap);
      canvas.drawArc(rect, start, seg, false, arc(track));
      if (fills[i] > 0) canvas.drawArc(rect, start, seg * fills[i], false, arc(colors[i]));
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.track != track || old.stroke != stroke || !listEquals(old.fills, fills) || !listEquals(old.colors, colors);
}

/// A step's little burst: a ring that widens and eight dots that fly out, in the step's colour, then fade.
class _Spark extends CustomPainter {
  const _Spark(this.t, this.color, {required this.reach});
  final double t;
  final Color color;
  final double reach;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final c = size.center(Offset.zero);
    final r0 = size.shortestSide / 2;
    final out = Curves.easeOutCubic.transform(t);
    final fade = 1 - Curves.easeIn.transform(t);
    canvas.drawCircle(c, r0 + (reach - 4) * out, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * fade
      ..color = color.withValues(alpha: 0.8 * fade));
    final dot = Paint()..color = color.withValues(alpha: fade);
    for (var i = 0; i < 8; i++) {
      final a = i / 8 * math.pi * 2 + math.pi / 8;
      final d = r0 + 2 + reach * out;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * d, 2.4 * (1 - 0.5 * t), dot);
    }
  }

  @override
  bool shouldRepaint(_Spark old) => old.t != t || old.color != color;
}

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../../../annotate/annotate.dart';
import '../../../../ui/plix_snack.dart';

/// The three loading looks on trial (Mikky, 2026-11-30: "show me three, I will pick"). Explore's wall and the S32 page
/// preview both follow it. A is the default; test builds (`annotateOn`) cycle it with a long-press on the Explore title
/// or on an S32 page. Release builds never change it.
enum LoadingLook {
  /// The wall's own shapes, one calm diagonal sweep; the content is uncovered by the same diagonal.
  a('A', 'Wall skeleton'),

  /// Sticker book: the course stickers land in their slots one by one while the words wait.
  b('B', 'Sticker book'),

  /// Content first: what the phone already knows shows at once; only what's still coming gets a tiny inline line.
  c('C', 'Content first');

  const LoadingLook(this.letter, this.label);
  final String letter;
  final String label;

  LoadingLook get next => LoadingLook.values[(index + 1) % LoadingLook.values.length];
}

/// The look in use. Only the test-build picker changes it.
final ValueNotifier<LoadingLook> loadingLook = ValueNotifier(LoadingLook.a);

/// How long the picker replays a loading state.
const Duration loadingReplay = Duration(seconds: 3);

/// Test builds only: moves to the next look and says so. Returns false (and does nothing) in release behaviour.
bool cycleLoadingLook(BuildContext context) {
  if (!annotateOn) return false;
  loadingLook.value = loadingLook.value.next;
  HapticFeedback.selectionClick();
  showPlixSnack(context, 'Loading ${loadingLook.value.letter} · ${loadingLook.value.label}');
  return true;
}

/// Size of one line of [style], so a placeholder takes exactly the room its words will.
double lineHeightOf(TextStyle style) => (style.fontSize ?? 14) * (style.height ?? 1.2);

/// A placeholder for one line of [style]: the line's real height, a bar about the height of its letters.
class LineBar extends StatelessWidget {
  const LineBar(this.style, {super.key, this.widthFactor = 0.5, this.color});

  final TextStyle style;
  final double widthFactor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final double h = lineHeightOf(style);
    return SizedBox(
      height: h,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: widthFactor,
          child: Container(
            height: math.max(PlixC.skeletonLineHeight * 0.75, (style.fontSize ?? 14) * 0.62),
            decoration: BoxDecoration(color: color ?? PlixTheme.of(context).skeleton, borderRadius: BorderRadius.circular(PlixC.skeletonRadius)),
          ),
        ),
      ),
    );
  }
}

/// A: one band of light crossing everything below it on a slant, then a rest. One controller for the whole screen, so
/// the shapes read as one surface instead of thirty blinking boxes. Remove animations: still.
class LoadSweep extends StatefulWidget {
  const LoadSweep({super.key, required this.child, this.onPaper = false});

  final Widget child;

  /// On the white S32 page in both themes, so the light is fixed.
  final bool onPaper;

  @override
  State<LoadSweep> createState() => _LoadSweepState();
}

class _LoadSweepState extends State<LoadSweep> with SingleTickerProviderStateMixin {
  // 1.1 s crossing, 0.7 s rest: slower than a heartbeat, so it reads as calm, not urgent.
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  static const Curve _cross = Interval(0, 0.6, curve: Cubic(0.4, 0, 0.2, 1));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final bool dark = !widget.onPaper && Theme.of(context).brightness == Brightness.dark;
    final Color light = Colors.white.withValues(alpha: dark ? 0.08 : 0.8);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final double t = _cross.transform(_c.value);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (b) {
            // The band is a third of the width, slanted ~20°, and travels from fully off the left to fully off the right.
            final double w = b.width;
            final double x = -w + t * 2 * w;
            return LinearGradient(
              begin: const Alignment(-1, -0.35),
              end: const Alignment(1, 0.35),
              colors: [light.withValues(alpha: 0), light, light.withValues(alpha: 0)],
              stops: const [0.35, 0.5, 0.65],
            ).createShader(Rect.fromLTWH(b.left + x, b.top, w, math.min(b.height, w * 1.2)), textDirection: Directionality.of(context));
          },
          child: child,
        );
      },
    );
  }
}

/// C's tiny inline indicator: a short hairline with a segment gliding along it, in the line where the words will land.
/// [value] shows real progress instead (S32's download). Remove animations: a still segment.
class InlineGlide extends StatefulWidget {
  const InlineGlide({super.key, this.width = PlixSpace.s13, this.value, this.color, this.track});

  final double width;
  final double? value;
  final Color? color;
  final Color? track;

  @override
  State<InlineGlide> createState() => _InlineGlideState();
}

class _InlineGlideState extends State<InlineGlide> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(InlineGlide old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.value != null || MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final color = widget.color ?? px.inkMuted;
    final track = widget.track ?? px.skeleton;
    return ExcludeSemantics(
      child: SizedBox(
        width: widget.width,
        height: 2,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _GlidePainter(
              t: Curves.easeInOut.transform(_c.value),
              value: widget.value,
              color: color,
              track: track,
              rtl: Directionality.of(context) == TextDirection.rtl,
            ),
          ),
        ),
      ),
    );
  }
}

class _GlidePainter extends CustomPainter {
  const _GlidePainter({required this.t, required this.value, required this.color, required this.track, required this.rtl});

  final double t;
  final double? value;
  final Color color;
  final Color track;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = track);
    double from, to;
    if (value != null) {
      from = 0;
      to = size.width * value!.clamp(0.0, 1.0);
    } else {
      final double seg = size.width * 0.32;
      from = -seg + t * (size.width + seg);
      to = from + seg;
    }
    from = from.clamp(0, size.width);
    to = to.clamp(0, size.width);
    if (to <= from) return;
    final rect = rtl ? Rect.fromLTRB(size.width - to, 0, size.width - from, size.height) : Rect.fromLTRB(from, 0, to, size.height);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, r), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_GlidePainter old) => old.t != t || old.value != value || old.color != color || old.track != track;
}

/// The hand-off from a loading state to the real thing, per look. A: the content is uncovered by the sweep's own
/// diagonal (650 ms). C on a page: top to bottom, as a page renders. Otherwise a short cross-fade. Remove animations:
/// the 150 ms cross-fade. The loader keeps its state through it (no restart), and the content is laid over the
/// screen's ground so the two never show through each other.
abstract final class LoadReveal {
  static Duration duration(LoadingLook look, {required bool reduce, bool topDown = false}) {
    if (reduce) return PlixMotion.reduced.duration;
    if (topDown) return PlixMotion.container.duration;
    return look == LoadingLook.a ? const Duration(milliseconds: 650) : PlixMotion.tabSwitch.duration;
  }

  /// The content coming in; [t] runs 0 → 1.
  static Widget content(LoadingLook look, double t, Widget child, {required bool reduce, required Color ground, bool topDown = false}) {
    final grounded = ColoredBox(color: ground, child: child);
    if (t >= 1) return child;
    if (reduce || (look != LoadingLook.a && !topDown)) {
      return Opacity(opacity: Curves.easeOut.transform(t), child: grounded);
    }
    final double p = Curves.easeInOut.transform(t) * 1.25; // the soft edge clears the far corner before t = 1
    const double soft = 0.25;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (b) => LinearGradient(
        begin: topDown ? Alignment.topCenter : Alignment.topLeft,
        end: topDown ? Alignment.bottomCenter : Alignment.bottomRight,
        colors: const [Colors.white, Colors.white, Color(0x00FFFFFF), Color(0x00FFFFFF)],
        stops: [0, (p - soft).clamp(0.0, 1.0), p.clamp(0.0, 1.0), 1],
      ).createShader(b),
      child: grounded,
    );
  }

  /// The loader going out; [t] runs 0 → 1 as the content comes in. Under A's wipe it holds, then fades at the end.
  static double loaderOpacity(LoadingLook look, double t, {required bool reduce, bool topDown = false}) {
    if (reduce || (look != LoadingLook.a && !topDown)) return 1 - t;
    return 1 - const Interval(0.55, 1).transform(t);
  }
}

/// Shows [loader] while [loading], then hands over to [child] with [LoadReveal]. Going back to loading is instant (a
/// load starting has nothing to animate). Both sides keep their state across the hand-off.
class LoadSwitch extends StatefulWidget {
  const LoadSwitch({super.key, required this.loading, required this.look, required this.loader, required this.child});

  final bool loading;
  final LoadingLook look;
  final Widget loader;
  final Widget child;

  @override
  State<LoadSwitch> createState() => _LoadSwitchState();
}

class _LoadSwitchState extends State<LoadSwitch> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, value: 1);
  final GlobalKey _loaderKey = GlobalKey();
  final GlobalKey _contentKey = GlobalKey();
  Widget? _leaving;
  LoadingLook _leavingLook = LoadingLook.a;

  @override
  void didUpdateWidget(LoadSwitch old) {
    super.didUpdateWidget(old);
    if (old.loading && !widget.loading) {
      _leaving = old.loader;
      _leavingLook = old.look;
      _c.duration = LoadReveal.duration(old.look, reduce: MediaQuery.disableAnimationsOf(context));
      _c.forward(from: 0).whenCompleteOrCancel(() {
        if (mounted) setState(() => _leaving = null);
      });
    } else if (!old.loading && widget.loading) {
      _c.stop();
      _leaving = null;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) return KeyedSubtree(key: _loaderKey, child: widget.loader);
    final content = KeyedSubtree(key: _contentKey, child: widget.child);
    final leaving = _leaving;
    if (leaving == null) return content;
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final ground = PlixTheme.of(context).background;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Stack(
        children: [
          IgnorePointer(
            child: Opacity(
              opacity: LoadReveal.loaderOpacity(_leavingLook, _c.value, reduce: reduce).clamp(0.0, 1.0),
              child: KeyedSubtree(key: _loaderKey, child: leaving),
            ),
          ),
          LoadReveal.content(_leavingLook, _c.value, content, reduce: reduce, ground: ground),
        ],
      ),
    );
  }
}

/// Runs [onDone] after the picker's replay, unless cancelled first.
class ReplayTimer {
  Timer? _t;
  bool get active => _t?.isActive ?? false;
  void start(VoidCallback onDone) {
    _t?.cancel();
    _t = Timer(loadingReplay, onDone);
  }

  void cancel() => _t?.cancel();
}

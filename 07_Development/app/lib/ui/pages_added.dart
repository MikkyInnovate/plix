import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'plix_snack.dart';
import 'spring_to.dart';

/// Pages just saved to a document: S21 leaves it here, S12 shows it (T1, B "Counted in", n082).
/// Exactly one of [undo] and [keep] runs, once.
class PagesAdded {
  PagesAdded({required this.docId, required this.count, required this.onUndo, this.onKept});

  final String docId;
  final int count;
  final FutureOr<void> Function() onUndo;
  final FutureOr<void> Function()? onKept;
  bool _settled = false;

  static final ValueNotifier<PagesAdded?> current = ValueNotifier(null);

  static void announce(PagesAdded a) {
    current.value?.keep();
    current.value = a;
  }

  FutureOr<void> undo() {
    if (_settled) return null;
    _finish();
    return onUndo();
  }

  void keep() {
    if (_settled) return;
    _finish();
    onKept?.call();
  }

  void _finish() {
    _settled = true;
    if (identical(current.value, this)) current.value = null;
  }
}

enum _Stage { arriving, shown, undoing, gone }

/// The moment itself: which of the new pages are counted, and whether the bar is up.
class PagesAddedRun extends ChangeNotifier {
  PagesAddedRun(this.added, {required this.reduce}) {
    plixHaptic(PlixHaptics.pageAdded);
    if (reduce) {
      _landed = added.count;
      _stage = _Stage.shown;
    } else {
      final beat = math.min(PlixDurations.fast.inMilliseconds.toDouble(), _span / added.count);
      final start = PlixMotion.snackbarEnter.duration.inMilliseconds / 2;
      for (var i = 0; i < added.count; i++) {
        _after(start + i * beat, () {
          _landed = i + 1;
          if (_landed == added.count) _stage = _Stage.shown;
          notifyListeners();
        });
      }
    }
    _arm();
  }

  static const double _span = 900; // a big add still counts inside about a second

  final PagesAdded added;
  final bool reduce;
  int _landed = 0;
  _Stage _stage = _Stage.arriving;
  final List<Timer> _timers = [];
  bool held = false;

  int get landed => _landed;
  bool get barUp => _stage != _Stage.gone;
  bool get undoing => _stage == _Stage.undoing;

  void _after(double ms, VoidCallback f) => _timers.add(Timer(Duration(microseconds: (ms * 1000).round()), f));

  void _arm() => _after(PlixDurations.snackbarAction.inMilliseconds.toDouble(), () => held ? _arm() : dismiss());

  void dismiss() {
    if (_stage == _Stage.undoing || _stage == _Stage.gone) return;
    _landed = added.count;
    _stage = _Stage.gone;
    added.keep();
    notifyListeners();
  }

  /// The arrival, reversed: newest page first, then the real undo.
  Future<void> undo() async {
    if (_stage == _Stage.undoing || _stage == _Stage.gone) return;
    for (final t in _timers) {
      t.cancel();
    }
    _stage = _Stage.undoing;
    final done = Completer<void>();
    if (reduce) {
      _landed = 0;
      _after(PlixMotion.reduced.duration.inMilliseconds.toDouble(), done.complete);
    } else {
      final gap = math.min<double>(80, _span / added.count); // nav.scan-liquid-ripple-stagger
      for (var i = 0; i < added.count; i++) {
        _after(i * gap, () {
          _landed = math.max(0, _landed - 1);
          notifyListeners();
        });
      }
      _after((added.count - 1) * gap + PlixDurations.fast.inMilliseconds, done.complete);
    }
    notifyListeners();
    await done.future;
    _stage = _Stage.gone;
    await added.undo();
    if (!_disposed) notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    for (final t in _timers) {
      t.cancel();
    }
    // Leaving the page is keeping the pages; leaving half way through an undo finishes the undo.
    undoing ? added.undo() : added.keep();
    super.dispose();
  }
}

/// One of the new pages in the grid: dimmed until it's counted, lifted out by Undo.
class AddedTile extends StatelessWidget {
  const AddedTile({super.key, required this.run, required this.index, required this.child});

  final PagesAddedRun run;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: run,
      child: child,
      builder: (context, child) {
        final on = index < run.landed;
        final out = run.undoing && !on;
        return AnimatedOpacity(
          opacity: on ? 1 : (run.undoing || (!run.barUp && run.landed == 0) ? 0 : PlixOpacity.disabledContent),
          duration: run.reduce ? PlixMotion.reduced.duration : PlixDurations.fast,
          child: SpringTo(
            to: out ? 1 : 0,
            spring: PlixMotion.navScanFall,
            child: child,
            builder: (context, v, child) => Transform.translate(
              offset: Offset(0, -PlixSpace.s9 * v),
              child: Transform.scale(scale: 1 - (1 - PlixC.navCapsulePressScale) * v, child: child),
            ),
          ),
        );
      },
    );
  }
}

/// The bar on Scan's line: a stack of the real new pages gains sheets as the count ticks. Swipe down sends it away.
class PagesAddedBar extends StatefulWidget {
  const PagesAddedBar({super.key, required this.run, required this.before, required this.page, required this.onUndo});

  final PagesAddedRun run;

  /// Pages the document had before: one of them is the bottom of the stack.
  final int before;

  /// Draws a page of the document, from 0.
  final Widget Function(int page) page;
  final VoidCallback onUndo;

  @override
  State<PagesAddedBar> createState() => _PagesAddedBarState();
}

class _PagesAddedBarState extends State<PagesAddedBar> {
  static const int _most = 4;
  double _drag = 0;
  bool _dragging = false;

  // PRD 7 / nav.css: Scan steps aside while a snackbar shows, so the bar counts as one (Mikky, 2026-11-30).
  bool _counted = false;

  void _sync() {
    final up = widget.run.barUp;
    if (up == _counted) return;
    _counted = up;
    plixSnackShowing.value += up ? 1 : -1;
  }

  @override
  void initState() {
    super.initState();
    widget.run.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  @override
  void dispose() {
    widget.run.removeListener(_sync);
    if (_counted) plixSnackShowing.value -= 1;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final run = widget.run;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final n = run.added.count;
    return ListenableBuilder(
      listenable: run,
      builder: (context, _) {
        final up = run.barUp;
        final double away = run.barUp ? (_dragging ? _drag : 0) : math.max<double>(_drag, PlixSpace.s5);
        Widget bar = Container(
          constraints: const BoxConstraints(minHeight: PlixC.navCapsuleScanSize),
          padding: const EdgeInsetsDirectional.fromSTEB(PlixSpace.s5, PlixSpace.s1, PlixSpace.s4, PlixSpace.s1), // Undo's text 16 in (components.css .px-snackbar)
          decoration: BoxDecoration(
            color: dark ? px.surfaceContainerLow : px.surface,
            borderRadius: BorderRadius.circular(PlixRadius.full),
            boxShadow: PlixNavPaint.of(context).shadow,
          ),
          child: Row(
            children: [
              ExcludeSemantics(child: _stack(px)),
              const SizedBox(width: PlixSpace.s4),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  label: 'Added ${PlixFormat.countNoun(n, 'page', 'pages')}',
                  excludeSemantics: true,
                  child: Text(
                    'Added ${run.undoing ? run.landed : math.max(1, run.landed)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlixType.titleSmall.copyWith(color: px.ink, fontFeatures: PlixType.tabular),
                  ),
                ),
              ),
              TextButton(
                onPressed: run.undoing ? null : widget.onUndo,
                style: TextButton.styleFrom(
                  foregroundColor: px.ink,
                  disabledForegroundColor: px.ink,
                  minimumSize: const Size(PlixSpace.touchTarget, PlixSpace.touchTarget),
                  padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s4),
                ),
                child: const Text('Undo'),
              ),
            ],
          ),
        );
        bar = SpringTo(
          from: run.reduce ? 0 : PlixSpace.s5,
          to: away,
          spring: up ? PlixMotion.navLensTrail : PlixMotion.navScanFall,
          builder: (context, y, child) => Transform.translate(offset: Offset(0, _dragging ? _drag : y), child: child),
          child: bar,
        );
        return IgnorePointer(
          ignoring: !up,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: up ? 1 : 0),
            duration: run.reduce
                ? PlixMotion.reduced.duration
                : up
                    ? PlixMotion.snackbarEnter.duration
                    : PlixMotion.snackbarExit.duration,
            builder: (context, o, child) => Opacity(opacity: o, child: child),
            child: GestureDetector(
              onVerticalDragStart: (_) => setState(() {
                _drag = 0;
                _dragging = run.held = true;
              }),
              onVerticalDragUpdate: (d) => setState(() => _drag += d.delta.dy * (_drag + d.delta.dy > 0 ? 1 : 0.2)),
              onVerticalDragEnd: (d) {
                run.held = false;
                final away = _drag > PlixSpace.s5 * 2 || (d.primaryVelocity ?? 0) > 400;
                setState(() => _dragging = false);
                if (away) run.dismiss();
              },
              onVerticalDragCancel: () => setState(() => _dragging = run.held = false),
              child: bar,
            ),
          ),
        );
      },
    );
  }

  Widget _stack(PlixTheme px) {
    final n = widget.run.added.count;
    final sheets = math.min(n, _most);
    const double w = PlixSpace.s8, h = PlixSpace.s8 * PlixC.pageGridTileRatio, step = PlixSpace.s1;
    Widget sheet(int i, int page) => Positioned(
          left: step * i,
          bottom: step * i,
          width: w,
          height: h,
          child: Container(
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PlixRadius.small),
              border: Border.all(color: px.line),
            ),
            child: ClipRRect(borderRadius: BorderRadius.circular(PlixRadius.small), child: widget.page(page)),
          ),
        );
    return SizedBox(
      width: w + step * 4,
      height: h + step * 4,
      child: Stack(
        children: [
          if (widget.before > 0) sheet(0, widget.before - 1),
          for (var j = 0; j < sheets; j++)
            Positioned.fill(
              child: _Drop(
                on: widget.run.landed >= ((j + 1) * n / sheets).ceil(),
                reduce: widget.run.reduce,
                lifting: widget.run.undoing,
                child: Stack(children: [sheet(j + 1, widget.before + (j * n / sheets).floor())]),
              ),
            ),
        ],
      ),
    );
  }
}

class _Drop extends StatelessWidget {
  const _Drop({required this.on, required this.reduce, required this.lifting, required this.child});

  final bool on, reduce, lifting;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: on ? 1 : 0,
        duration: reduce ? PlixMotion.reduced.duration : (on ? PlixDurations.instant : PlixDurations.fast),
        child: SpringTo(
          from: -PlixSpace.s4,
          to: on ? 0 : -PlixSpace.s4,
          spring: lifting ? PlixMotion.navScanFall : PlixMotion.navLensLead,
          builder: (context, y, child) => Transform.translate(offset: Offset(0, y), child: child),
          child: child,
        ),
      );
}

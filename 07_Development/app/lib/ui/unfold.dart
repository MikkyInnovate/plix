import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// Content that opens under a row and pushes what is below down (S30 n044 A, Unfold; S31 n084 C, In place). Its height
/// follows a nav-lens-trail spring that retargets from where it is; a new [id] crosses the old content while the height
/// moves. Nothing inside is squeezed: it is laid out whole and revealed by the clip.
class Unfold extends StatefulWidget {
  const Unfold({super.key, required this.id, required this.child, this.onSized, this.startOpen = false});

  /// Null closes. A different id swaps the content.
  final Object? id;
  final Widget? child;

  /// The content's full height, once it is known (for gliding the page to it).
  final ValueChanged<double>? onSized;

  /// Already there at first, with no opening.
  final bool startOpen;

  @override
  State<Unfold> createState() => _UnfoldState();
}

class _UnfoldState extends State<Unfold> with SingleTickerProviderStateMixin {
  late final AnimationController _h = AnimationController.unbounded(vsync: this, value: 0);
  double _goal = 0;
  Object? _sizedId;

  void _to(double goal) {
    if (_goal == goal) return;
    _goal = goal;
    if (MediaQuery.disableAnimationsOf(context) || (widget.startOpen && _h.value == 0)) {
      _h.value = goal;
    } else {
      _h.animateWith(SpringSimulation(PlixMotion.navLensTrail, _h.value, goal, _h.velocity, snapToEnd: true));
    }
  }

  void _sized(Object id, Size s) {
    if (!mounted || id != widget.id) return;
    if (_sizedId != id) {
      _sizedId = id;
      widget.onSized?.call(s.height);
    }
    _to(s.height);
  }

  @override
  void didUpdateWidget(Unfold old) {
    super.didUpdateWidget(old);
    if (widget.id == null) {
      _sizedId = null;
      _to(0);
    }
  }

  @override
  void dispose() {
    _h.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final id = widget.id;
    return AnimatedBuilder(
      animation: _h,
      builder: (context, child) => ClipRect(
        child: SizedBox(
          height: _h.value < 0 ? 0 : _h.value,
          width: double.infinity,
          child: OverflowBox(alignment: Alignment.topCenter, minHeight: 0, maxHeight: double.infinity, child: child),
        ),
      ),
      child: AnimatedSwitcher(
        duration: reduce ? PlixMotion.reduced.duration : PlixMotion.tabSwitch.duration,
        switchInCurve: PlixEasing.standard,
        switchOutCurve: PlixEasing.standard,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [
            // The old content fades where it is; it must not hold the height.
            for (final p in previous) Positioned(left: 0, right: 0, top: 0, child: IgnorePointer(child: p)),
            if (current != null) current,
          ],
        ),
        child: id == null
            ? const SizedBox(key: ValueKey('closed'), width: double.infinity)
            : KeyedSubtree(
                key: ValueKey(id),
                child: Measure(onSize: (s) => _sized(id, s), child: widget.child!),
              ),
      ),
    );
  }
}

/// Reports its child's size after layout.
class Measure extends SingleChildRenderObjectWidget {
  const Measure({super.key, required this.onSize, required super.child});

  final ValueChanged<Size> onSize;

  @override
  RenderProxyBox createRenderObject(BuildContext context) => _RenderMeasure(onSize);

  @override
  void updateRenderObject(BuildContext context, covariant RenderProxyBox renderObject) => (renderObject as _RenderMeasure).onSize = onSize;
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onSize);

  ValueChanged<Size> onSize;
  Size? _last;

  @override
  void performLayout() {
    super.performLayout();
    if (size == _last) return;
    _last = size;
    final s = size;
    WidgetsBinding.instance.addPostFrameCallback((_) => onSize(s));
  }
}

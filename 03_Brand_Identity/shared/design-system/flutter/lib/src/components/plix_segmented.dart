// Hand-written. Segmented control (component.segmented in tokens.json). S50 "This month · All time", A03.
// 2 or 3 options, single select. Light capsule (Mikky, n042, components.css `.px-seg`): a surface-container track with a
// white thumb (surface-container-high in dark) that springs across on nav-scan-rise, stretching 16% in flight, and gives
// to 0.96 under a press. Selected is the thumb plus ink, semibold words.
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';

/// One option of a [PlixSegmented].
class PlixSegment<T> {
  const PlixSegment({required this.value, required this.label});
  final T value;
  final String label;
}

class PlixSegmented<T> extends StatefulWidget {
  const PlixSegmented({super.key, required this.segments, required this.selected, required this.onChanged});

  /// 2 or 3 options (component.segmented.max-options).
  final List<PlixSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;

  @override
  State<PlixSegmented<T>> createState() => _PlixSegmentedState<T>();
}

class _PlixSegmentedState<T> extends State<PlixSegmented<T>> with SingleTickerProviderStateMixin {
  static const double _pad = PlixSpace.s2;
  static const double _stretch = 0.16;

  late final AnimationController _x = AnimationController.unbounded(vsync: this, value: _index.toDouble());
  bool _down = false;

  int get _index => widget.segments.indexWhere((s) => s.value == widget.selected).clamp(0, widget.segments.length - 1);

  @override
  void didUpdateWidget(PlixSegmented<T> old) {
    super.didUpdateWidget(old);
    final double to = _index.toDouble();
    if (old.selected == widget.selected) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _x.value = to;
    } else {
      // From where it is, at the speed it has: a tap mid-flight retargets.
      _x.animateWith(SpringSimulation(PlixMotion.navScanRise, _x.value, to, _x.velocity, snapToEnd: true));
    }
  }

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    assert(widget.segments.length >= 2 && widget.segments.length <= PlixC.segmentedMaxOptions, 'PlixSegmented takes 2 or 3 options.');
    final px = PlixTheme.of(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final int n = widget.segments.length;

    return SizedBox(
      height: PlixC.segmentedTouchTarget,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: PlixC.segmentedHeight,
            padding: const EdgeInsets.all(_pad),
            // the light track + lifted white thumb of the Library switcher (Mikky, 2026-12-01: "not our colour style")
            decoration: ShapeDecoration(color: px.surfaceContainerLow, shape: const StadiumBorder()),
            child: LayoutBuilder(builder: (context, box) {
              final double w = box.maxWidth / n;
              return AnimatedBuilder(
                animation: _x,
                builder: (context, child) {
                  // 1 at rest on an option, 1 + stretch half way between two.
                  final double part = _x.value - _x.value.floorToDouble();
                  final double bulge = 1 - (2 * part - 1).abs();
                  return Transform.translate(
                    offset: Offset((Directionality.of(context) == TextDirection.rtl ? -1 : 1) * _x.value * w, 0),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Transform.scale(scaleX: 1 + _stretch * bulge, scaleY: 1, child: child),
                    ),
                  );
                },
                child: AnimatedScale(
                  scale: _down && !reduce ? PlixC.navCapsulePressScale : 1,
                  duration: PlixMotion.stateChange.duration,
                  curve: PlixMotion.stateChange.curve,
                  child: Container(
                    width: w,
                    decoration: ShapeDecoration(
                      color: dark ? px.surfaceContainerHigh : px.surface,
                      shape: const StadiumBorder(),
                      shadows: [BoxShadow(color: PlixPalette.neutral950.withValues(alpha: dark ? 0.3 : 0.08), blurRadius: 12, offset: const Offset(0, 1))],
                    ),
                  ),
                ),
              );
            }),
          ),
          Row(
            children: [
              for (final s in widget.segments)
                Expanded(
                  child: Semantics(
                    button: true,
                    inMutuallyExclusiveGroup: true,
                    selected: s.value == widget.selected,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: widget.onChanged == null ? null : (_) => setState(() => _down = true),
                      onTapUp: (_) => setState(() => _down = false),
                      onTapCancel: () => setState(() => _down = false),
                      onTap: widget.onChanged == null || s.value == widget.selected
                          ? null
                          : () {
                              HapticFeedback.selectionClick(); // the tick as the thumb moves (Mikky, 2026-11-30)
                              widget.onChanged!(s.value);
                            },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: PlixMotion.stateChange.duration,
                          curve: PlixMotion.stateChange.curve,
                          style: PlixType.labelLarge.copyWith(color: s.value == widget.selected ? px.ink : px.inkMuted),
                          child: Text(s.label, maxLines: 1),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

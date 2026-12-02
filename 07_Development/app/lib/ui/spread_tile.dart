import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'press_feel.dart';

/// A white-grey tile that goes near-black when chosen: the press gives to 0.96, the dark grows out of the sticker and the
/// sticker pops (`wire.js` tileKit; S02, S03, S04 and the S30 wall share it). Interruptible springs; choosing another tile
/// runs this one back. Remove animations: a 150 ms cross-fade, nothing moves.
class SpreadTile extends StatefulWidget {
  const SpreadTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.art,
    required this.artRect,
    required this.builder,
    this.semanticLabel,
    this.radius = PlixRadius.card,
    this.color,
  });

  final bool selected;
  final VoidCallback? onTap;

  /// The sticker, drawn in [artRect] of the tile.
  final Widget art;
  final Rect Function(Size tile) artRect;

  /// The words. [ink] and [muted] follow the dark as it arrives.
  final Widget Function(BuildContext context, Color ink, Color muted) builder;
  final String? semanticLabel;
  final double radius;
  final Color? color;

  @override
  State<SpreadTile> createState() => _SpreadTileState();
}

class _SpreadTileState extends State<SpreadTile> with TickerProviderStateMixin {
  late final AnimationController _ink = AnimationController.unbounded(vsync: this, value: widget.selected ? 1 : 0);
  late final AnimationController _card = AnimationController.unbounded(vsync: this, value: 1);
  late final AnimationController _pop = AnimationController.unbounded(vsync: this, value: 0);

  bool get _reduce => MediaQuery.disableAnimationsOf(context);

  void _spring(AnimationController c, SpringDescription s, double to, [double? velocity]) =>
      c.animateWith(SpringSimulation(s, c.value, to, velocity ?? c.velocity, snapToEnd: true));

  @override
  void didUpdateWidget(SpreadTile old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    final double to = widget.selected ? 1 : 0;
    if (_reduce) {
      _ink.animateTo(to, duration: PlixMotion.reduced.duration);
      return;
    }
    _spring(_ink, PlixMotion.navScanFall, to);
    // A kick that peaks near page-grid.drag-scale, then settles.
    final double peak = (PlixC.pageGridDragScale - 1) * (widget.selected ? 1 : -1);
    final spring = PlixMotion.navScanSquash;
    final double w = math.sqrt(spring.stiffness / spring.mass), z = spring.damping / (2 * math.sqrt(spring.stiffness * spring.mass));
    final double q = math.sqrt(1 - z * z);
    _spring(_pop, spring, 0, peak * w * math.exp(z * math.atan2(q, z) / q)); // wire.js `kick`
  }

  void _press(bool down) {
    if (_reduce) return;
    _spring(_card, down ? PlixMotion.navLensLead : PlixMotion.navBarBob, down ? PlixC.navCapsulePressScale : 1);
  }

  @override
  void dispose() {
    _ink.dispose();
    _card.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final ground = widget.color ?? px.surfaceContainerLow;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: widget.onTap != null,
        mouseCursor: SystemMouseCursors.click,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            widget.onTap?.call();
            return null;
          }),
        },
        child: PressFeel(
          enabled: widget.onTap != null,
          onPress: _press,
          child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: Listenable.merge([_ink, _card, _pop]),
            builder: (context, _) => Transform.scale(
              scale: _card.value,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.radius),
                child: Builder(builder: (context) {
                  final t = _ink.value.clamp(0.0, 1.0);
                  // Light: the near-black spread (n025). Dark: inverse-surface is a light slab, so the spread is the
                  // lifted dark layer with light text, as iOS does and as the segmented thumb does (n042). 2026-11-30.
                  final night = Theme.of(context).brightness == Brightness.dark;
                  final fill = night ? cs.surfaceContainerHighest : cs.inverseSurface;
                  final onFill = night ? px.ink : cs.onInverseSurface;
                  return CustomPaint(
                    painter: _SpreadPainter(
                      t: t,
                      ground: ground,
                      dark: fill,
                      artRect: widget.artRect,
                      fade: _reduce,
                    ),
                    child: Stack(
                      fit: StackFit.passthrough,
                      children: [
                        widget.builder(
                          context,
                          Color.lerp(px.ink, onFill, t)!,
                          Color.lerp(px.inkMuted, onFill, t)!,
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomSingleChildLayout(
                              delegate: _ArtLayout(widget.artRect),
                              child: Transform.scale(scale: 1 + _pop.value, child: widget.art),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ),
        )),
      ),
    );
  }
}

class _ArtLayout extends SingleChildLayoutDelegate {
  const _ArtLayout(this.rect);
  final Rect Function(Size) rect;

  @override
  Size getSize(BoxConstraints constraints) => constraints.biggest;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => BoxConstraints.tight(rect(constraints.biggest).size);

  @override
  Offset getPositionForChild(Size size, Size childSize) => rect(size).topLeft;

  @override
  bool shouldRelayout(_ArtLayout old) => old.rect != rect;
}

class _SpreadPainter extends CustomPainter {
  const _SpreadPainter({required this.t, required this.ground, required this.dark, required this.artRect, required this.fade});

  final double t;
  final Color ground;
  final Color dark;
  final Rect Function(Size) artRect;
  final bool fade;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = ground);
    if (t <= 0) return;
    if (fade || t >= 1) {
      canvas.drawRect(rect, Paint()..color = dark.withValues(alpha: fade ? t : 1));
      return;
    }
    // From the sticker's centre to the farthest corner.
    final c = artRect(size).center;
    final double far = [rect.topLeft, rect.topRight, rect.bottomLeft, rect.bottomRight].map((p) => (p - c).distance).reduce(math.max);
    canvas.drawCircle(c, (far + 2) * t, Paint()..color = dark);
  }

  @override
  bool shouldRepaint(_SpreadPainter old) => old.t != t || old.ground != ground || old.dark != dark || old.fade != fade;
}

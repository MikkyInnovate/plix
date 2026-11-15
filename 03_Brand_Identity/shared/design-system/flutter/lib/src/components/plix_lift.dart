// Hand-written. The v0.1.2 button finish (semantic.elevation.lift + component.button.press):
// a 1.5 dp conic rim, two soft shadows, a 1 dp top light, a 1 dp hover lift and a press squish.
// Use it on the filled button and the Scan button only. Tonal, outlined, text and danger stay flat.
//
//   PlixLift(child: FilledButton(onPressed: publish, child: const Text('Publish')))
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../generated/plix_theme.g.dart';

class PlixLift extends StatefulWidget {
  const PlixLift({super.key, required this.child, this.enabled = true});

  /// A pill-shaped button (FilledButton from the Plix theme, or the Scan button's Material).
  final Widget child;

  /// Off for a disabled button: no rim, no lift, no squish.
  final bool enabled;

  @override
  State<PlixLift> createState() => _PlixLiftState();
}

class _PlixLiftState extends State<PlixLift> {
  bool _hover = false;
  bool _down = false;

  void _set({bool? hover, bool? down}) {
    if (!widget.enabled) return;
    setState(() {
      _hover = hover ?? _hover;
      _down = down ?? _down;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final px = PlixTheme.of(context);
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final PlixLiftState s = _down ? PlixLiftState.press : (_hover ? PlixLiftState.hover : PlixLiftState.rest);

    // Remove animations: keep the shadow change, drop the move and the squish.
    Matrix4 m = Matrix4.identity();
    if (!reduce) {
      if (_down) {
        m = Matrix4.translationValues(0, PlixPress.translateY, 0)..scaleByDouble(PlixPress.scaleX, PlixPress.scaleY, 1, 1);
      } else if (_hover) {
        m = Matrix4.translationValues(0, PlixPress.hoverTranslateY, 0);
      }
    }

    return MouseRegion(
      onEnter: (_) => _set(hover: true),
      onExit: (_) => _set(hover: false, down: false),
      child: Listener(
        onPointerDown: (_) => _set(down: true),
        onPointerUp: (_) => _set(down: false),
        onPointerCancel: (_) => _set(down: false),
        child: AnimatedContainer(
          duration: _down ? PlixPress.duration : PlixPress.releaseDuration,
          curve: _down ? PlixPress.curve : PlixPress.releaseCurve,
          transform: m,
          transformAlignment: Alignment.center,
          decoration: ShapeDecoration(shape: const StadiumBorder(), shadows: px.liftShadow(s)),
          child: CustomPaint(
            foregroundPainter: _RimPainter(base: px.rim, highlight: px.rimHighlight, top: px.liftTopLight(s)),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Conic rim (rim, with rim-highlight at 55-100 and 240-285 deg clockwise from the top) and the top light.
class _RimPainter extends CustomPainter {
  _RimPainter({required this.base, required this.highlight, required this.top});
  final Color base;
  final Color highlight;
  final Color top;

  static const List<double> _stops = [0, 55, 100, 170, 200, 240, 285, 345, 360];

  @override
  void paint(Canvas canvas, Size size) {
    final Rect r = Offset.zero & size;
    final double w = PlixPress.rimWidth;
    final RRect pill = RRect.fromRectAndRadius(r.deflate(w / 2), Radius.circular(size.height / 2));
    final Paint rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..shader = SweepGradient(
        colors: [base, highlight, highlight, base, base, highlight, highlight, base, base],
        stops: _stops.map((d) => d / 360).toList(),
        // SweepGradient starts at 3 o'clock; CSS conic-gradient starts at 12.
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(r);
    canvas.drawRRect(pill, rim);

    // 1 dp top light just inside the rim, clipped to the pill.
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(r.deflate(w), Radius.circular(size.height / 2)));
    canvas.drawRect(Rect.fromLTWH(0, w, size.width, 1), Paint()..color = top);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.base != base || old.highlight != highlight || old.top != top;
}

// Hand-written. The v0.1.2 button finish (semantic.elevation.lift + component.button.press):
// glossy orchid face (landing "Download app" button), two soft shadows and an orchid glow, a 1 dp hover lift and a press squish.
// Use it on the filled button and the Scan button only. Tonal, outlined, text and danger stay flat.
//
//   PlixLift(child: FilledButton(onPressed: publish, child: const Text('Publish')))
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';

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
        onPointerDown: (_) {
          HapticFeedback.lightImpact(); // the tap you feel (Mikky, 2026-11-30)
          _set(down: true);
        },
        onPointerUp: (_) => _set(down: false),
        onPointerCancel: (_) => _set(down: false),
        // The squish springs back past rest (settle); the shadow only eases (components.css: transform and box-shadow have
        // their own curves).
        child: AnimatedContainer(
          duration: _down ? PlixPress.duration : PlixPress.releaseDuration,
          curve: _down ? PlixPress.curve : PlixPress.releaseCurve,
          transform: m,
          transformAlignment: Alignment.center,
          // The glossy orchid face from the landing page's "Download app" button (Mikky, 2026-11-30): the gradient sits
          // under the label, the gloss and edges are painted over the button, and the button's own fill is cleared.
          child: AnimatedContainer(
            duration: _down ? PlixPress.duration : PlixPress.releaseDuration,
            curve: _down ? PlixPress.curve : PlixEasing.standard,
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _down
                    ? const [PlixPalette.orchid600, PlixPalette.orchid700, PlixPalette.orchid800]
                    : const [PlixPalette.orchid500, PlixPalette.orchid600, PlixPalette.orchid700],
                stops: const [0, 0.55, 1],
              ),
              shadows: [
                ...px.liftShadow(s),
                BoxShadow(color: PlixPalette.orchid700.withValues(alpha: _down ? 0.35 : 0.7), offset: Offset(0, _down ? 4 : 8), blurRadius: _down ? 10 : 18, spreadRadius: -8),
              ],
            ),
            child: CustomPaint(
              foregroundPainter: const _GlossPainter(),
              child: Theme(
                data: Theme.of(context).copyWith(
                  filledButtonTheme: FilledButtonThemeData(
                    style: (Theme.of(context).filledButtonTheme.style ?? const ButtonStyle()).copyWith(
                      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
                      foregroundColor: const WidgetStatePropertyAll(PlixPalette.neutral0),
                      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
                      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
                      elevation: const WidgetStatePropertyAll(0),
                      side: const WidgetStatePropertyAll(BorderSide.none),
                    ),
                  ),
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The gloss over the face: a white sheen on the top half, a light top edge, a dark bottom edge and a 1 dp orchid-800 line.
class _GlossPainter extends CustomPainter {
  const _GlossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Rect r = Offset.zero & size;
    final RRect pill = RRect.fromRectAndRadius(r, Radius.circular(size.height / 2));
    canvas.save();
    canvas.clipRRect(pill);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.48),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [PlixPalette.neutral0.withValues(alpha: 0.22), PlixPalette.neutral0.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.48)),
    );
    canvas.drawRect(Rect.fromLTWH(0, 1, size.width, 1), Paint()..color = PlixPalette.orchid200.withValues(alpha: 0.7));
    canvas.drawRect(Rect.fromLTWH(0, size.height - 3, size.width, 2), Paint()..color = PlixPalette.orchid900.withValues(alpha: 0.35));
    canvas.restore();
    canvas.drawRRect(
      pill.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = PlixPalette.orchid800,
    );
  }

  @override
  bool shouldRepaint(_GlossPainter old) => false;
}

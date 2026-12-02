import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'press_feel.dart';

/// A card or button that gives to nav-capsule.press-scale under the finger (`.res-card:active`). No fill, no ripple.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, required this.onTap, this.onLongPress, this.semanticLabel, this.behavior = HitTestBehavior.opaque});

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final HitTestBehavior behavior;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  bool _focus = false;

  void _set(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: widget.onTap != null,
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            widget.onTap?.call();
            return null;
          }),
        },
        child: PressFeel(
          enabled: widget.onTap != null,
          onPress: _set,
          child: GestureDetector(
          behavior: widget.behavior,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: AnimatedScale(
            scale: _down && !reduce ? PlixC.navCapsulePressScale : 1,
            duration: PlixDurations.fast,
            curve: PlixEasing.standard,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(PlixRadius.card),
                border: _focus ? Border.all(color: PlixTheme.of(context).ink, width: 2) : null,
              ),
              child: widget.child,
            ),
          ),
        )),
      ),
    );
  }
}

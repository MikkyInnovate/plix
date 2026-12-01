import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// Tells [onPress] when the finger is down, the moment it lands, and holds it for duration.instant so a quick tap still
/// gives (`wire.js` tileKit HOLD). A GestureDetector can't: inside a scroll view it reports a quick tap's down and up in
/// the same frame. A drag past the touch slop lets go.
class PressFeel extends StatefulWidget {
  const PressFeel({super.key, required this.onPress, required this.child, this.enabled = true});

  final ValueChanged<bool> onPress;
  final bool enabled;
  final Widget child;

  @override
  State<PressFeel> createState() => _PressFeelState();
}

class _PressFeelState extends State<PressFeel> {
  Timer? _timer;
  int? _pointer;
  Offset _from = Offset.zero;
  final Stopwatch _held = Stopwatch();

  void _down(PointerDownEvent e) {
    if (!widget.enabled || _pointer != null) return;
    _timer?.cancel();
    _pointer = e.pointer;
    _from = e.position;
    _held
      ..reset()
      ..start();
    widget.onPress(true);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    final left = PlixDurations.instant - _held.elapsed;
    if (left <= Duration.zero) return widget.onPress(false);
    _timer = Timer(left, () {
      if (mounted) widget.onPress(false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: _down,
        onPointerMove: (e) {
          if ((e.position - _from).distance > kTouchSlop) _up(e);
        },
        onPointerUp: (e) {
          if (e.pointer == _pointer) HapticFeedback.selectionClick(); // a real tap, not a scroll (Mikky, 2026-11-30)
          _up(e);
        },
        onPointerCancel: _up,
        child: widget.child,
      );
}

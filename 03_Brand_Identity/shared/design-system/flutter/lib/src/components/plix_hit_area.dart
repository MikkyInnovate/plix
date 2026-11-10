// Hand-written. The 48 dp hit area (component.hit-area, v0.2.3; inspector, 2026-11-06).
// A control drawn under 48 dp (Tag chip 28, chip 32, a small icon button) keeps its visual size and gets a minimum 48 x 48 tap target,
// centred on it. Material controls get this from ThemeData.materialTapTargetSize = padded (plixTheme sets it); hand-built controls wrap
// themselves in PlixHitArea. Like Material's padded target, the 48 dp is reserved in layout.
import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';

class PlixHitArea extends StatelessWidget {
  const PlixHitArea({super.key, required this.child, this.onTap});

  /// The control at its visual size. Its own InkWell still draws the press ripple when the tap lands on it.
  final Widget child;

  /// Taps in the padding around [child] (inside the 48 x 48 box) call this too. Null = not tappable (no padding taps).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget box = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: PlixC.hitAreaMin, minHeight: PlixC.hitAreaMin),
      child: Center(widthFactor: 1, heightFactor: 1, child: child),
    );
    if (onTap == null) return box;
    // Opaque, so the padding is hittable; excluded from semantics, because the child already carries the button node and label.
    return GestureDetector(behavior: HitTestBehavior.opaque, excludeFromSemantics: true, onTap: onTap, child: box);
  }
}

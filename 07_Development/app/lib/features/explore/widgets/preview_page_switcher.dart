import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// A quiet ‹ or › on the preview's edge: 48 dp target, a small disc on the surface, gone at the end of the run.
class PreviewEdgeButton extends StatelessWidget {
  const PreviewEdgeButton({super.key, required this.next, required this.visible, required this.onTap});

  final bool next;
  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final motion = MediaQuery.disableAnimationsOf(context) ? PlixMotion.reduced : PlixMotion.stateChange;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        duration: motion.duration,
        curve: motion.curve,
        opacity: visible ? 1 : 0,
        child: Semantics(
          button: true,
          label: next ? 'Next page' : 'Previous page',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(
              width: PlixSpace.touchTarget,
              height: PlixSpace.touchTarget,
              child: Center(
                child: Container(
                  width: PlixSpace.s9,
                  height: PlixSpace.s9,
                  decoration: BoxDecoration(
                    color: px.surface.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                    border: Border.all(color: px.line, width: PlixC.cardBorderWidth),
                  ),
                  child: Icon(next ? PhosphorIconsRegular.caretRight : PhosphorIconsRegular.caretLeft, size: PlixIcon.sm, color: px.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

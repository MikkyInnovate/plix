import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// The body of a routed sheet (S34, S40, S41, S42): surface-container-low, 22 corners, the handle, a scrolling middle and a
/// pinned foot that keeps clear of the keyboard and the gesture band.
class PlixSheetFrame extends StatelessWidget {
  const PlixSheetFrame({super.key, required this.children, this.foot = const [], this.title, this.onClose});

  final List<Widget> children;
  final List<Widget> foot;
  final String? title;

  /// Adds a close button beside the title (full-height sheets).
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Material(
      color: px.surfaceContainerLow,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.sheet)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: PlixSpace.s9,
                  height: PlixSpace.s2,
                  margin: const EdgeInsets.only(top: PlixSpace.s5, bottom: PlixSpace.s5),
                  decoration: ShapeDecoration(color: px.lineStrong, shape: const StadiumBorder()),
                ),
              ),
              if (title != null)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: onClose == null ? PlixSpace.insetSheet : PlixSpace.s4, end: PlixSpace.insetSheet, bottom: PlixSpace.s4),
                  child: Row(
                    children: [
                      if (onClose != null) ...[
                        IconButton(tooltip: 'Close', onPressed: onClose, icon: Icon(PlixIcons.close, color: px.ink)),
                        const SizedBox(width: PlixSpace.s2),
                      ],
                      Expanded(
                        child: Semantics(header: true, child: Text(title!, style: PlixType.headlineSmall.copyWith(color: px.ink))),
                      ),
                    ],
                  ),
                ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetSheet),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              ),
              if (foot.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(PlixSpace.insetSheet, PlixSpace.s5, PlixSpace.insetSheet, PlixSpace.s5),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: foot),
                )
              else
                const SizedBox(height: PlixSpace.s6),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sheet's one filled button, full width.
class PlixSheetButton extends StatelessWidget {
  const PlixSheetButton({super.key, required this.label, required this.onTap, this.icon, this.child});

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? child;

  @override
  Widget build(BuildContext context) => PlixLift(
        enabled: onTap != null,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(PlixC.buttonHeight),
            side: onTap == null ? BorderSide.none : null,
          ),
          child: child ??
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: PlixC.buttonIconSize), const SizedBox(width: PlixC.buttonGap)],
                  Text(label),
                ],
              ),
        ),
      );
}

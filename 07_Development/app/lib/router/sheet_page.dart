import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// Sheet motion (motion.sheet-enter / sheet-exit): 400 ms emphasized-decelerate in, 200 ms emphasized-accelerate out.
AnimationStyle plixSheetMotion(BuildContext context) {
  final bool reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  final enter = PlixMotion.of(PlixMotion.sheetEnter, reduce: reduce);
  final exit = PlixMotion.of(PlixMotion.sheetExit, reduce: reduce);
  return AnimationStyle(
    duration: enter.duration,
    curve: enter.curve,
    reverseDuration: exit.duration,
    reverseCurve: exit.curve,
  );
}

Color plixSheetScrim(BuildContext context) => Theme.of(context).colorScheme.scrim.withValues(alpha: PlixOpacity.scrim);

/// A go_router page that shows as a bottom sheet over the current screen,
/// so sheets (S05, S21, S34, S40, S42) are deep-linkable and Android back
/// closes them first (FS Navigation "Android back: close the sheet → …").
/// Sheets sit over the nav bar (PRD §7 v0.6).
class SheetPage<T> extends Page<T> {
  const SheetPage({required this.child, this.fullHeight = false, super.key, super.name});

  final Widget child;

  /// S40 has up to 9 fields, so it's full height (ARCH G6, PRD §13b).
  final bool fullHeight;

  @override
  Route<T> createRoute(BuildContext context) {
    return ModalBottomSheetRoute<T>(
      settings: this,
      isScrollControlled: fullHeight,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      modalBarrierColor: plixSheetScrim(context),
      sheetAnimationStyle: plixSheetMotion(context),
      elevation: 0,
      builder: (context) => child,
    );
  }
}

/// A sheet opened from feature code: over the nav bar, sheet motion, the 32 x 4 handle, 22 corners, 24 inset.
/// [title] names the action (component.bottom-sheet).
Future<T?> showPlixSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
  EdgeInsets padding = const EdgeInsets.fromLTRB(PlixSpace.insetSheet, 0, PlixSpace.insetSheet, PlixSpace.s6),
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: plixSheetScrim(context),
    sheetAnimationStyle: plixSheetMotion(context),
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null) ...[
                Semantics(
                  header: true,
                  child: Text(title, style: PlixType.headlineSmall.copyWith(color: PlixTheme.of(context).ink)),
                ),
                const SizedBox(height: PlixSpace.s5),
              ],
              builder(context),
            ],
          ),
        ),
      ),
    ),
  );
}

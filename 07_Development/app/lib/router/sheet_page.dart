import 'package:flutter/material.dart';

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
      elevation: 0,
      builder: (context) => child,
    );
  }
}

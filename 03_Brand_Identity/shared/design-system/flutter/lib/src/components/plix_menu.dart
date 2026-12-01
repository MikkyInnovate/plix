// Hand-written. Menu and dropdown (component.menu in tokens.json, CR-08): the overflow menu (⋯), a button
// menu (Add pages ▾, Share ▾) and the dropdown field (folder, subject, type, licence). menuTheme styles the
// surface (Mikky, n092: white, no outline, ink tick, one soft shadow; no grey block on press). Items are 48 dp; a destructive item is error + icon + words.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';

/// One menu item.
class PlixMenuItem {
  const PlixMenuItem({required this.label, required this.onSelected, this.icon, this.destructive = false, this.selected = false});

  final String label;
  final VoidCallback? onSelected;

  /// Optional leading `PlixIcons.*` value (Phosphor, icons.md §4) (20 dp).
  final IconData? icon;

  /// Block, Delete: error colour.
  final bool destructive;

  /// The current choice: primary-container ground + a tick.
  final bool selected;
}

List<Widget> _menuChildren(BuildContext context, List<PlixMenuItem> items) {
  final cs = Theme.of(context).colorScheme;
  final px = PlixTheme.of(context);
  return [
    for (final it in items)
      MenuItemButton(
        onPressed: it.onSelected,
        style: MenuItemButton.styleFrom(
          foregroundColor: it.destructive ? cs.error : px.ink,
          minimumSize: const Size(PlixC.menuMinWidth, PlixC.menuItemHeight),
          maximumSize: const Size(PlixC.menuMaxWidth, double.infinity),
          padding: const EdgeInsets.symmetric(horizontal: PlixC.menuItemPaddingX),
          textStyle: PlixType.bodyLarge,
          splashFactory: NoSplash.splashFactory,
        ),
        leadingIcon: it.icon == null ? null : plixGlyph(it.icon!, it.destructive ? cs.error : px.ink, size: PlixC.menuIconSize),
        trailingIcon: it.selected ? plixGlyph(PlixIcons.tick, px.ink, size: PlixC.menuIconSize) : null,
        child: Semantics(selected: it.selected, child: Text(it.label)),
      ),
  ];
}

/// The ⋯ overflow menu on app bars, rows and cards. A 48 dp icon button with a TalkBack label.
class PlixOverflowMenu extends StatelessWidget {
  const PlixOverflowMenu({super.key, required this.items, this.tooltip = 'More options', this.icon, this.color});

  final List<PlixMenuItem> items;
  final String tooltip;

  /// Another glyph than ⋯, for a sort or share button that opens a menu.
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return MenuAnchor(
      useRootOverlay: true, // over the floating nav
      menuChildren: [_MenuEnter(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: _menuChildren(context, items)))],
      builder: (context, controller, child) => IconButton(
        tooltip: tooltip,
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        icon: plixGlyph(icon ?? PlixIcons.more, color ?? px.inkMuted),
      ),
    );
  }
}

/// The menu's contents arrive from 0.9 over motion.tab-switch (components.css `px-menu-in`, n092).
class _MenuEnter extends StatelessWidget {
  const _MenuEnter({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: PlixMotion.tabSwitch.duration,
      curve: PlixMotion.tabSwitch.curve,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.scale(scale: 0.9 + 0.1 * v, alignment: AlignmentDirectional.topEnd.resolve(Directionality.of(context)), child: child),
      ),
      child: child,
    );
  }
}

/// A button that opens a menu: S12 "Add pages ▾" (Scan · Import), S32 "Share ▾". Tonal by default.
class PlixButtonMenu extends StatelessWidget {
  const PlixButtonMenu({super.key, required this.label, required this.items, this.outlined = false});

  final String label;
  final List<PlixMenuItem> items;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return MenuAnchor(
      menuChildren: _menuChildren(context, items),
      builder: (context, controller, child) {
        final Color fg = outlined ? cs.primary : cs.onPrimaryContainer;
        final Widget content = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            const SizedBox(width: PlixC.buttonGap),
            Transform.rotate(
              angle: controller.isOpen ? math.pi : 0,
              child: plixGlyph(PlixIcons.down, fg, size: PlixC.buttonIconSize),
            ),
          ],
        );
        void toggle() => controller.isOpen ? controller.close() : controller.open();
        return Semantics(
          expanded: controller.isOpen,
          child: outlined
              ? OutlinedButton(onPressed: toggle, child: content)
              : FilledButton.tonal(style: PlixButtonStyles.tonal(context), onPressed: toggle, child: content),
        );
      },
    );
  }
}

/// One choice in a [PlixDropdownField].
class PlixDropdownEntry<T> {
  const PlixDropdownEntry({required this.value, required this.label});
  final T value;
  final String label;
}

/// The dropdown field: looks like a text field and always shows its value (folder ▾, subject ▾, type ▾, licence ▾).
class PlixDropdownField<T> extends StatelessWidget {
  const PlixDropdownField({
    super.key,
    required this.label,
    required this.entries,
    required this.value,
    required this.onChanged,
    this.errorText,
    this.helperText,
  });

  final String label;
  final List<PlixDropdownEntry<T>> entries;
  final T? value;

  /// Null disables the field.
  final ValueChanged<T>? onChanged;

  /// Say what to do: "Add a course code so people can find this."
  final String? errorText;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return DropdownMenu<T>(
      label: Text(label),
      initialSelection: value,
      enabled: onChanged != null,
      expandedInsets: EdgeInsets.zero,
      errorText: errorText,
      helperText: helperText,
      requestFocusOnTap: false,
      trailingIcon: plixGlyph(PlixIcons.down, px.inkMuted, size: PlixIcon.md),
      selectedTrailingIcon: Transform.rotate(angle: math.pi, child: plixGlyph(PlixIcons.down, px.inkMuted, size: PlixIcon.md)),
      onSelected: (T? v) {
        if (v != null) onChanged?.call(v);
      },
      dropdownMenuEntries: [for (final e in entries) DropdownMenuEntry<T>(value: e.value, label: e.label)],
    );
  }
}

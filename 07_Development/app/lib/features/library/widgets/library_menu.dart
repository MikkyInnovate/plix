import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:plix_design_system/plix_design_system.dart';

/// One row of a [LibraryMenu]. [divider] draws the hairline separator instead (`'-'` in app.js menuItems).
class LibraryMenuEntry {
  const LibraryMenuEntry({required this.label, required this.onSelected, this.icon, this.checked, this.destructive = false, this.caption, this.accent = false})
      : divider = false;

  const LibraryMenuEntry.divider()
      : label = '',
        onSelected = null,
        icon = null,
        checked = null,
        destructive = false,
        caption = null,
        accent = false,
        divider = true;

  final String label;

  /// Null shows the item dimmed and does nothing.
  final VoidCallback? onSelected;
  final IconData? icon;

  /// Non-null makes this a choice of one (menuitemradio); true draws the ink tick after the label.
  final bool? checked;
  final bool destructive;
  final bool divider;

  /// A second line under the label. Any entry with one turns the whole menu into the rounder "action" look
  /// (Mikky, 2026-12-01, the Scan / Import menu): 24 dp corners, icons on tinted tiles, one card, rows aligned.
  final String? caption;

  /// The main action: its icon tile is Orchid instead of the tint.
  final bool accent;
}

/// The Plix menu as the prototype draws it (Mikky n092; components.css `.px-menu`, app.css `.app-menu--top`,
/// app.js `menu`): white (dark: surface-container), no outline, card radius, the soft lift shadow; 48 dp rows,
/// 20 dp ink icons, the tick right after a chosen label, hairline dividers. It hangs from the top-right corner just
/// under the button that opened it and arrives from 0.9 and 4 dp up over motion.tab-switch; it leaves at once.
/// Pressing a row fades it to the disabled opacity, never a grey block. Over the floating nav, no scrim.
abstract final class LibraryMenu {
  /// [header] rides over the menu (the first-time guide's Scan tip), coming and going with it.
  static Future<void> show(BuildContext anchorContext, List<LibraryMenuEntry> items, {bool above = false, Widget? header}) async {
    final box = anchorContext.findRenderObject() as RenderBox?;
    final nav = Navigator.of(anchorContext, rootNavigator: true);
    final overlay = nav.overlay?.context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null || !box.hasSize) return;
    final anchor = MatrixUtils.transformRect(box.getTransformTo(overlay), Offset.zero & box.size);
    HapticFeedback.selectionClick();
    final picked = await nav.push<VoidCallback>(_MenuRoute(anchor: anchor, items: items, above: above, header: header, label: MaterialLocalizations.of(anchorContext).modalBarrierDismissLabel));
    picked?.call();
  }
}

/// An app-bar button that opens a [LibraryMenu] (the sort ↓↑ on S10, ⋮ on S11 and S12).
class LibraryMenuButton extends StatelessWidget {
  const LibraryMenuButton({super.key, required this.items, required this.tooltip, this.icon, this.color});

  final List<LibraryMenuEntry> Function() items;
  final String tooltip;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return Builder(
      builder: (context) => IconButton(
        tooltip: tooltip,
        style: IconButton.styleFrom(overlayColor: Colors.transparent),
        onPressed: () => LibraryMenu.show(context, items()),
        icon: Icon(icon ?? PlixIcons.more, color: color ?? px.ink),
      ),
    );
  }
}

class _MenuRoute extends PopupRoute<VoidCallback> {
  _MenuRoute({required this.anchor, required this.items, required this.label, this.above = false, this.header});

  final Widget? header;

  final Rect anchor;
  final List<LibraryMenuEntry> items;

  /// Opens upward from the anchor's top (the Scan button's menu, `app-menu--fab`).
  final bool above;
  final String label;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => label;
  @override
  Duration get transitionDuration => PlixMotion.tabSwitch.duration;
  @override
  Duration get reverseTransitionDuration => Duration.zero; // app.js closeMenu removes it at once

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final media = MediaQuery.of(context);
    final reduce = media.disableAnimations;
    final top = above ? anchor.top - PlixSpace.s4 : anchor.bottom + PlixSpace.s1;
    // the Scan menu lines up with the Scan button's right edge (the screen inset), never running into the screen edge
    final right = above ? PlixSpace.insetScreen : PlixSpace.s4;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return CustomSingleChildLayout(
      delegate: _Place(top: top, right: right, rtl: rtl, bottomClear: media.padding.bottom + PlixSpace.s6, above: above),
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          if (reduce) return FadeTransition(opacity: animation, child: child);
          final t = PlixMotion.tabSwitch.curve.transform(animation.value);
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, (above ? PlixSpace.s2 : -PlixSpace.s2) * (1 - t)),
              child: Transform.scale(
                scale: 0.9 + 0.1 * t,
                alignment: above ? (rtl ? Alignment.bottomLeft : Alignment.bottomRight) : (rtl ? Alignment.topLeft : Alignment.topRight),
                child: child,
              ),
            ),
          );
        },
        child: header == null
            ? _MenuSurface(items: items)
            : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [header!, _MenuSurface(items: items)]),
      ),
    );
  }
}

class _Place extends SingleChildLayoutDelegate {
  const _Place({required this.top, required this.right, required this.rtl, required this.bottomClear, this.above = false});

  final bool above;

  final double top;
  final double right;
  final bool rtl;
  final double bottomClear;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) =>
      BoxConstraints(maxWidth: c.maxWidth - right * 2, maxHeight: (above ? top : c.maxHeight - top - bottomClear).clamp(0, double.infinity));

  @override
  Offset getPositionForChild(Size size, Size child) => Offset(rtl ? right : size.width - right - child.width, above ? top - child.height : top);

  @override
  bool shouldRelayout(_Place old) => old.top != top || old.right != right || old.rtl != rtl || old.bottomClear != bottomClear || old.above != above;
}

class _MenuSurface extends StatelessWidget {
  const _MenuSurface({required this.items});

  final List<LibraryMenuEntry> items;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // the Plix menu standard (Mikky, 2026-12-01): every action menu is the glass card with icon tiles; only choice
    // menus with ticks (sort) keep the plain list
    final rich = items.any((i) => i.caption != null) ||
        (items.every((i) => i.divider || i.icon != null) && items.every((i) => i.checked == null));
    final radius = BorderRadius.all(Radius.circular(rich ? PlixRadius.sheet : PlixRadius.card));
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'Menu',
      child: DecoratedBox(
        decoration: BoxDecoration(
          // the action menu is Liquid Glass (Mikky's pick, 2026-12-01): no solid fill here, the glass is drawn inside
          color: rich ? null : (dark ? px.surfaceContainer : px.surface),
          borderRadius: radius,
          // glass: a neutral shadow drawn only OUTSIDE the card. The Orchid lift shadow showed through the see-through
          // glass as a purple haze (Mikky, 2026-12-01: "this purple stuff that shows, that's off").
          boxShadow: rich
              ? [
                  BoxShadow(
                    color: PlixPalette.neutral950.withValues(alpha: dark ? 0.45 : 0.14),
                    blurRadius: PlixSpace.s7,
                    offset: const Offset(0, PlixSpace.s2),
                    blurStyle: BlurStyle.outer,
                  ),
                ]
              : px.liftShadow(PlixLiftState.rest),
        ),
        // the lift's 1 dp top light (an inset shadow in CSS)
        position: DecorationPosition.background,
        child: ClipRRect(
          borderRadius: radius,
          child: _Glass(
            on: rich,
            dark: dark,
            radius: radius,
            child: CustomPaint(
            // the top light reads as a broken white edge on the dark surface (Mikky, 2026-11-30): light mode only
            foregroundPainter: dark || rich ? null : _TopLight(px.liftTopLight(PlixLiftState.rest)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: PlixC.menuMinWidth, maxWidth: PlixC.menuMaxWidth),
              child: IntrinsicWidth(
                child: SingleChildScrollView(
                  padding: rich ? const EdgeInsets.all(PlixSpace.s2) : const EdgeInsets.symmetric(vertical: PlixC.menuPaddingY),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final it in items)
                          if (it.divider)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: PlixC.menuPaddingY),
                              child: Container(height: PlixC.menuBorderWidth, color: px.line),
                            )
                          else if (rich) ...[
                            // one card, rows aligned: the hairline starts under the text, not under the icon tile
                            // no hairline before the first row or right after a section divider (no double lines)
                            if (it != items.firstWhere((e) => !e.divider) && !items[items.indexOf(it) - 1].divider)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(start: _RichRow.textStart, end: PlixSpace.s3),
                                child: Container(height: PlixC.menuBorderWidth, color: px.line),
                              ),
                            _RichRow(item: it, onChoose: () => Navigator.of(context).pop<VoidCallback>(it.onSelected)),
                          ] else
                            _MenuRow(item: it),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}

/// Liquid Glass for the action menu: the feed behind blurs and saturates through a thin milky layer, with a bright
/// top edge and a hairline rim. Off: just the child (the ordinary menu).
class _Glass extends StatelessWidget {
  const _Glass({required this.on, required this.dark, required this.radius, required this.child});

  final bool on;
  final bool dark;
  final BorderRadius radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!on) return child;
    final base = dark ? PlixPalette.neutral900 : PlixPalette.neutral0;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [base.withValues(alpha: dark ? 0.62 : 0.72), base.withValues(alpha: dark ? 0.52 : 0.58)],
          ),
          border: Border.all(color: PlixPalette.neutral0.withValues(alpha: dark ? 0.12 : 0.6), width: PlixC.menuBorderWidth),
        ),
        child: Stack(children: [
          child,
          // the specular top edge
          Positioned(
            left: PlixSpace.s5,
            right: PlixSpace.s5,
            top: 0,
            height: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  PlixPalette.neutral0.withValues(alpha: 0),
                  PlixPalette.neutral0.withValues(alpha: dark ? 0.35 : 0.95),
                  PlixPalette.neutral0.withValues(alpha: 0),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _TopLight extends CustomPainter {
  const _TopLight(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 1), Paint()..color = color);

  @override
  bool shouldRepaint(_TopLight old) => old.color != color;
}

class _MenuRow extends StatefulWidget {
  const _MenuRow({required this.item});

  final LibraryMenuEntry item;

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final it = widget.item;
    final on = it.onSelected != null;
    final fg = it.destructive ? Theme.of(context).colorScheme.error : px.ink;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: PlixC.menuItemHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PlixC.menuItemPaddingX),
        child: Row(
          children: [
            if (it.icon != null) ...[
              Icon(it.icon, size: PlixC.menuIconSize, color: fg),
              const SizedBox(width: PlixC.menuItemGap),
            ],
            Flexible(child: Text(it.label, style: PlixType.bodyLarge.copyWith(color: fg))),
            if (it.checked == true) ...[
              const SizedBox(width: PlixC.menuItemGap),
              Icon(PlixIcons.tick, size: PlixC.menuIconSize, color: px.ink),
            ],
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: on,
      selected: it.checked ?? false,
      inMutuallyExclusiveGroup: it.checked != null,
      onTap: on ? _choose : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => setState(() => _down = true) : null,
        onTapCancel: on ? () => setState(() => _down = false) : null,
        onTap: on ? _choose : null,
        child: ExcludeSemantics(
          child: AnimatedOpacity(
            // components.css: a pressed row drops to the disabled opacity at once and comes back over state-change
            opacity: !on || _down ? PlixOpacity.disabledContent : 1,
            duration: _down ? Duration.zero : PlixMotion.stateChange.duration,
            curve: Curves.linear,
            child: row,
          ),
        ),
      ),
    );
  }

  void _choose() {
    HapticFeedback.selectionClick();
    Navigator.of(context).pop<VoidCallback>(widget.item.onSelected);
  }
}


/// A row of the rounder action menu: a 44 dp rounded icon tile, the label over a muted caption, 64 dp tall.
class _RichRow extends StatefulWidget {
  const _RichRow({required this.item, required this.onChoose});

  final LibraryMenuEntry item;
  final VoidCallback onChoose;

  static const double _tile = 40; // between the first (44) and "too small" (36), Mikky 2026-12-01
  static const double _pad = PlixSpace.s3;

  /// Where the text starts (row padding + tile + gap): the separators line up with it.
  static const double textStart = _pad + _tile + PlixSpace.s3;

  @override
  State<_RichRow> createState() => _RichRowState();
}

class _RichRowState extends State<_RichRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final it = widget.item;
    final on = it.onSelected != null;
    // quiet tiles (Mikky, 2026-12-01: "too colourful"): a soft neutral square and an ink icon for every row;
    // a destructive row (Delete) keeps its error red
    final err = Theme.of(context).colorScheme.error;
    final tileBg = it.destructive ? err.withValues(alpha: PlixOpacity.hover) : px.ink.withValues(alpha: PlixOpacity.hover);
    final tileFg = it.destructive ? err : px.ink;
    return Semantics(
      button: true,
      enabled: on,
      label: it.caption == null ? it.label : '${it.label}, ${it.caption}',
      onTap: on ? _choose : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => setState(() => _down = true) : null,
        onTapCancel: on ? () => setState(() => _down = false) : null,
        onTap: on ? _choose : null,
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: _down ? Duration.zero : PlixMotion.stateChange.duration,
            decoration: BoxDecoration(
              // pressed: a soft rounded wash inside the card, never a grey block
              color: _down ? px.ink.withValues(alpha: PlixOpacity.hover) : null,
              borderRadius: BorderRadius.circular(PlixRadius.control),
            ),
            constraints: const BoxConstraints(minHeight: PlixSpace.touchTarget + PlixSpace.s3),
            padding: const EdgeInsets.symmetric(horizontal: _RichRow._pad, vertical: PlixSpace.s2),
            child: Row(
              children: [
                Container(
                  width: _RichRow._tile,
                  height: _RichRow._tile,
                  decoration: BoxDecoration(color: tileBg, borderRadius: BorderRadius.circular(PlixRadius.control)),
                  child: Icon(it.icon, size: PlixC.menuIconSize, color: tileFg),
                ),
                const SizedBox(width: PlixSpace.s3),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(it.label, style: PlixType.titleSmall.copyWith(color: it.destructive ? err : px.ink, fontWeight: FontWeight.w600)),
                      if (it.caption != null)
                        Text(it.caption!, style: PlixType.bodySmall.copyWith(color: px.inkMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: PlixSpace.s4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _choose() {
    HapticFeedback.selectionClick();
    widget.onChoose();
  }
}

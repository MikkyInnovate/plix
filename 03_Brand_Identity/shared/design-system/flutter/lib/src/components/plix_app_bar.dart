// Hand-written. App bar, small and large-title (component.app-bar in tokens.json, CR-01).
// Tone only: the bar is the page colour and gets a 1 dp `line` border once content scrolls under it.
// Never a shadow. Up to 2 actions plus the overflow menu.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../generated/plix_icons.g.dart';
import '../generated/plix_components.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_support.dart';

/// One app-bar action: a Hugeicons glyph with a TalkBack label (also the tooltip).
class PlixAppBarAction {
  const PlixAppBarAction({required this.icon, required this.label, required this.onPressed});

  /// A `PlixIcons.*` value (Phosphor, icons.md §4).
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
}

List<Widget> _actionButtons(List<PlixAppBarAction> actions, Color color) => [
      for (final a in actions)
        SizedBox.square(
          dimension: PlixC.appBarActionSize,
          child: IconButton(tooltip: a.label, onPressed: a.onPressed, icon: plixGlyph(a.icon, color, size: PlixC.appBarIconSize)),
        ),
    ];

/// Small app bar for pushed screens: back, title (headlineSmall), up to 2 actions, overflow.
class PlixAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PlixAppBar({
    super.key,
    required this.title,
    this.onBack,
    this.actions = const <PlixAppBarAction>[],
    this.overflow,
    this.scrolled = false,
  });

  final String title;

  /// Shows the back arrow when set (usually `() => Navigator.maybePop(context)`).
  final VoidCallback? onBack;

  /// At most 2 (component.app-bar.max-actions). Everything else goes in [overflow].
  final List<PlixAppBarAction> actions;

  /// Usually a [PlixOverflowMenu].
  final Widget? overflow;

  /// True once content scrolls under the bar: draws the 1 dp line.
  final bool scrolled;

  @override
  Size get preferredSize => const Size.fromHeight(PlixC.appBarHeight);

  @override
  Widget build(BuildContext context) {
    assert(actions.length <= PlixC.appBarMaxActions, 'PlixAppBar: at most ${PlixC.appBarMaxActions} actions; use the overflow menu.');
    final px = PlixTheme.of(context);
    return AppBar(
      toolbarHeight: PlixC.appBarHeight,
      automaticallyImplyLeading: false,
      backgroundColor: px.background,
      foregroundColor: px.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: onBack == null
          ? null
          : IconButton(tooltip: 'Back', onPressed: onBack, icon: plixGlyph(PlixIcons.back, px.ink, size: PlixC.appBarIconSize)),
      titleSpacing: onBack == null ? PlixSpace.insetScreen : PlixC.appBarTitleGap,
      title: Text(title, style: PlixType.headlineSmall.copyWith(color: px.ink), maxLines: 2),
      actions: [
        ..._actionButtons(actions, px.ink),
        if (overflow != null) overflow!,
        const SizedBox(width: PlixC.appBarPaddingX),
      ],
      shape: scrolled ? Border(bottom: BorderSide(color: px.line, width: PlixC.appBarScrolledBorderWidth)) : null,
    );
  }
}

/// Large-title app bar for the tab roots (Library, Explore, Leaderboard, Me). A sliver: put it first in a
/// CustomScrollView. The headlineLarge title scrolls away and the small title fades in, with the line.
class PlixLargeTitleAppBar extends StatelessWidget {
  const PlixLargeTitleAppBar({
    super.key,
    required this.title,
    this.actions = const <PlixAppBarAction>[],
    this.overflow,
  });

  final String title;
  final List<PlixAppBarAction> actions;
  final Widget? overflow;

  @override
  Widget build(BuildContext context) {
    assert(actions.length <= PlixC.appBarMaxActions, 'PlixLargeTitleAppBar: at most ${PlixC.appBarMaxActions} actions.');
    final double line = MediaQuery.textScalerOf(context).scale(PlixType.headlineLarge.fontSize! * PlixType.headlineLarge.height!);
    return SliverPersistentHeader(
      pinned: true,
      delegate: _PlixLargeTitleDelegate(
        title: title,
        actions: actions,
        overflow: overflow,
        topPadding: MediaQuery.paddingOf(context).top,
        titleBlock: PlixC.appBarLargeTitlePaddingTop + line + PlixC.appBarLargeTitlePaddingBottom,
        reduce: MediaQuery.disableAnimationsOf(context),
      ),
    );
  }
}

class _PlixLargeTitleDelegate extends SliverPersistentHeaderDelegate {
  _PlixLargeTitleDelegate({
    required this.title,
    required this.actions,
    required this.overflow,
    required this.topPadding,
    required this.titleBlock,
    required this.reduce,
  });

  final String title;
  final List<PlixAppBarAction> actions;
  final Widget? overflow;
  final double topPadding;
  final double titleBlock;
  final bool reduce;

  @override
  double get minExtent => topPadding + PlixC.appBarHeight;

  @override
  double get maxExtent => minExtent + titleBlock;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final px = PlixTheme.of(context);
    final double moved = math.min(shrinkOffset, titleBlock);
    final double t = titleBlock <= 0 ? 1 : moved / titleBlock;
    final PlixMotionSpec spec = PlixMotion.of(PlixMotion.stateChange, reduce: reduce);
    final bool collapsed = t >= 1;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: px.background,
        border: collapsed || overlapsContent ? Border(bottom: BorderSide(color: px.line, width: PlixC.appBarScrolledBorderWidth)) : null,
      ),
      child: Padding(
        padding: EdgeInsets.only(top: topPadding),
        child: ClipRect(
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: PlixC.appBarHeight,
                child: Row(
                  children: [
                    const SizedBox(width: PlixSpace.insetScreen),
                    Expanded(
                      child: AnimatedOpacity(
                        opacity: collapsed ? 1 : 0,
                        duration: spec.duration,
                        curve: spec.curve,
                        child: ExcludeSemantics(
                          excluding: !collapsed,
                          child: Text(title, style: PlixType.headlineSmall.copyWith(color: px.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ),
                    ..._actionButtons(actions, px.ink),
                    if (overflow != null) overflow!,
                    const SizedBox(width: PlixC.appBarPaddingX),
                  ],
                ),
              ),
              Positioned(
                left: PlixC.appBarLargeTitlePaddingX,
                right: PlixC.appBarLargeTitlePaddingX,
                top: PlixC.appBarHeight + PlixC.appBarLargeTitlePaddingTop - moved,
                child: Opacity(
                  opacity: 1 - t,
                  child: Semantics(header: true, child: Text(title, style: PlixType.headlineLarge.copyWith(color: px.ink))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _PlixLargeTitleDelegate old) =>
      old.title != title || old.actions != actions || old.overflow != overflow || old.topPadding != topPadding || old.titleBlock != titleBlock || old.reduce != reduce;
}

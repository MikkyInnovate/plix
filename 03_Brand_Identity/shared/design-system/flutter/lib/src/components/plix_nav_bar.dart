// Hand-written. The app nav bar (component.nav-capsule + component.nav-lens, v0.2.6; Mikky's locked nav, n009 S1, 2026-11-08).
// Replaces Material's NavigationBar for the app (it can't blur, slide a lens or show the Tag). Web reference:
// css/components.css .px-nav / .px-navrow, and 06_Mobile_App/UI_Screens/_shared/nav.js + nav.css. Material recipe:
// 04_UI_Research/liquid-glass-spec.md "Recipe for Plix" (section 4 has the Flutter notes).
//
// Glass  A floating capsule across the whole bottom (the screen minus 16 dp gutters, 68 dp tall, radius full, 6 dp inset):
//        ClipRRect + BackdropFilter(ImageFilter.blur(10, 10)) under the tint gradient (PlixNavPaint.glassTop -> glassBottom),
//        a bottom bevel shade, the 1 dp rim (a white border ShaderMask'd brightest top-left), a 0.5 dp hairline and the
//        soft shadow outside the clip. Web-only for now: saturate(180 %) and brightness(), which need a ColorFilter compose
//        that hasn't been compiled yet (spec section 4).
// Lens   The active slot sits on the Orchid glass lens (PlixNavPaint.lensTint, Orchid 600 at 88 %, its sheen in the top
//        40 %), an AnimatedPositioned pill that slides to the new slot in state-change (200 ms, M1). No blur (no glass on
//        glass). The Fill glyph and the label on it are nav-on-lens (white, 5.07:1 at worst).
// Labels Under each glyph: labelMedium size and line at medium weight, nav-label at rest. Fixed size (iOS tab bars don't
//        scale with text size); the long-press tooltip is the large view and never switches the tab.
// Badge  16 dp on the glyph (never the label), Orchid (nav-badge) ringed in nav-surface; on the lens it flips to white
//        with Orchid numerals.
// Me     guest = user-circle; signed in = the person's Tag as a round 24 dp avatar, with a white ring on the lens.
// Fallbacks: Increase Contrast (MediaQuery.highContrastOf) and `solid: true` (the app's own Reduce Transparency setting:
// Flutter has no flag for it) draw the opaque nav-surface; Increase Contrast adds a 1.5 dp ink ring and the solid
// Orchid 700 lens. Remove animations makes all of it instant.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../generated/plix_components.g.dart';
import '../generated/plix_icons.g.dart';
import '../generated/plix_theme.g.dart';
import '../generated/plix_tokens.g.dart';
import '../generated/plix_type.g.dart';
import 'plix_format.dart';
import 'plix_support.dart';

/// The four tabs, in order (component.nav-capsule.tabs).
enum PlixNavTab { explore, library, leaderboard, me }

/// The signed-in person, drawn as their Tag on the Me tab.
@immutable
class PlixNavMe {
  const PlixNavMe({required this.emoji, required this.color, required this.handle});
  final String emoji;
  final PlixTagColor color;

  /// With the "@", e.g. "@tolu". Read by TalkBack as "Me, @tolu".
  final String handle;
}

/// The Liquid Glass material shared by the nav capsule and the Scan button (component.nav-capsule.glass).
/// [height] sets the corner radius (a stadium; a circle when [width] == [height]).
class PlixNavGlass extends StatelessWidget {
  const PlixNavGlass({super.key, required this.height, this.width, this.solid = false, required this.child});

  final double height;
  final double? width;

  /// The app's Reduce Transparency setting: the opaque nav-surface, no blur.
  final bool solid;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final PlixNavPaint paint = PlixNavPaint.of(context);
    final bool hc = MediaQuery.highContrastOf(context);
    final bool opaque = solid || hc;
    final BorderRadius radius = BorderRadius.circular(height / 2);

    return Container(
      width: width,
      height: height,
      // outside the clip: the soft shadow, and the hairline (Increase Contrast: the ink ring)
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: paint.shadow,
        border: Border.all(
          color: hc ? px.navIcon : paint.hairline,
          width: hc ? PlixC.navCapsuleGlassHcRingWidth : PlixC.navCapsuleGlassHairlineWidth,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!opaque)
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: PlixC.navCapsuleGlassBlur, sigmaY: PlixC.navCapsuleGlassBlur),
                child: const SizedBox.expand(),
              ),
            DecoratedBox(
              decoration: opaque
                  ? BoxDecoration(color: px.navSurface)
                  : BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [paint.glassTop, paint.glassBottom],
                      ),
                    ),
            ),
            if (!opaque) ...[
              // the bottom bevel shade: thickness
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                height: PlixC.navCapsuleGlassShadeBlur,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [paint.shade, paint.shade.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
              ),
              // the rim: a 1 dp white ring, faded brightest top-left -> dim -> a soft glint bottom-right
              IgnorePointer(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (Rect b) => LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [paint.rimHi, paint.rimLo, paint.rimLo, paint.rimMid],
                    stops: const [0, 0.38, 0.7, 1],
                  ).createShader(b),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(color: paint.rimHi.withValues(alpha: 1), width: PlixC.navCapsuleGlassRimWidth),
                    ),
                  ),
                ),
              ),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// The floating glass capsule. Put it in a [PlixNavDock] with the [PlixScanButton], and end every list on these tabs with
/// `PlixNavDock.listBottomPad(context, scan: true)` of bottom padding where Scan shows (Library, Explore, S12), else
/// without `scan`, so nothing finishes under the bar or Scan.
class PlixNavBar extends StatelessWidget {
  const PlixNavBar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.libraryBadge = 0,
    this.meDot = false,
    this.me,
    this.solid = false,
  });

  final PlixNavTab selected;
  final ValueChanged<PlixNavTab> onSelected;

  /// Received items not yet opened (real count; 0 hides it; caps at 99+).
  final int libraryBadge;

  /// A status change on Me (no count).
  final bool meDot;

  /// null = guest (the user-circle glyph).
  final PlixNavMe? me;

  /// The app's Reduce Transparency setting: draws the opaque nav-surface instead of glass.
  final bool solid;

  static const Map<PlixNavTab, String> _names = {
    PlixNavTab.library: 'Library',
    PlixNavTab.explore: 'Explore',
    PlixNavTab.leaderboard: 'Top', // Mikky, 2026-12-01 (was Leaderboard, then Leaders)
    PlixNavTab.me: 'Me',
  };
  static const Map<PlixNavTab, (IconData, IconData)> _glyphs = {
    PlixNavTab.library: (PlixIcons.navLibrary, PlixIcons.navLibraryFill),
    PlixNavTab.explore: (PlixIcons.navExplore, PlixIcons.navExploreFill),
    PlixNavTab.leaderboard: (PlixIcons.navRank, PlixIcons.navRankFill),
    PlixNavTab.me: (PlixIcons.navMe, PlixIcons.navMeFill),
  };

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final PlixNavPaint paint = PlixNavPaint.of(context);
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final bool hc = MediaQuery.highContrastOf(context);
    final int index = selected.index;
    final BorderRadius lensRadius = BorderRadius.circular((PlixC.navCapsuleHeight - 2 * PlixC.navCapsuleInset) / 2);

    final BoxDecoration lens = hc
        ? BoxDecoration(
            color: px.navLensHc,
            borderRadius: lensRadius,
            border: Border.all(color: px.navOnLens, width: PlixC.navCapsuleGlassHcRingWidth),
          )
        : BoxDecoration(
            borderRadius: lensRadius,
            // Orchid 600 at 88 %, with the white sheen in the top 40 % only, so it never costs the glyph contrast
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.alphaBlend(paint.lensSheen, paint.lensTint), paint.lensTint, paint.lensTint],
              stops: const [0, 0.4, 1],
            ),
            border: Border.all(color: paint.lensRim, width: PlixC.navCapsuleGlassHairlineWidth),
            boxShadow: [BoxShadow(color: paint.lensGlow, offset: const Offset(0, PlixC.navLensGlowY), blurRadius: PlixC.navLensGlowBlur)],
          );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Main',
      child: PlixNavGlass(
        height: PlixC.navCapsuleHeight,
        solid: solid,
        child: Padding(
          padding: const EdgeInsets.all(PlixC.navCapsuleInset),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              final double slot = c.maxWidth / PlixC.navCapsuleSlotCount;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // the Orchid lens, slid by M1. Directional so it follows the slot order in RTL too.
                  AnimatedPositionedDirectional(
                    duration: reduce ? Duration.zero : PlixMotion.stateChange.duration,
                    curve: PlixMotion.stateChange.curve,
                    start: slot * index,
                    top: 0,
                    bottom: 0,
                    width: slot,
                    child: IgnorePointer(child: DecoratedBox(decoration: lens)),
                  ),
                  Row(
                    children: [
                      for (final PlixNavTab t in PlixNavTab.values)
                        Expanded(
                          child: _PlixNavSlot(
                            selected: t == selected,
                            name: _names[t]!,
                            semanticLabel: _label(t),
                            glyphs: _glyphs[t]!,
                            me: t == PlixNavTab.me ? me : null,
                            badge: t == PlixNavTab.library ? libraryBadge : 0,
                            dot: t == PlixNavTab.me && meDot,
                            onTap: () => onSelected(t),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _label(PlixNavTab t) {
    final String name = _names[t]!;
    if (t == PlixNavTab.library && libraryBadge > 0) return '$name, ${PlixFormat.count(libraryBadge)} new';
    if (t == PlixNavTab.me && me != null) return '$name, ${me!.handle}${meDot ? ', new' : ''}';
    if (t == PlixNavTab.me && meDot) return '$name, new';
    return name;
  }
}

/// The capsule with the Scan button floating above its right end: 16 dp margins, the capsule 12 dp above the gesture band,
/// Scan 12 dp above the capsule with its right edge on the capsule's (component.nav-capsule). Scan's place is always
/// reserved, so nothing moves when it hides. Use it as the last child of a Stack over the page:
/// `Positioned(left: 0, right: 0, bottom: 0, child: PlixNavDock(...))`.
class PlixNavDock extends StatelessWidget {
  const PlixNavDock({super.key, required this.bar, this.scan});

  final PlixNavBar bar;

  /// A [PlixScanButton] on Library, Explore and S12; null (or visible: false) elsewhere.
  final Widget? scan;

  /// On iPhone the bar sits 28 from the screen's bottom, as in the prototype (Mikky 2026-11-30): the home indicator
  /// shows in the gap, so its whole 34 inset isn't added. Android keeps clear of its real system bar.
  static double _gesture(BuildContext context) {
    if (Theme.of(context).platform == TargetPlatform.iOS) return PlixC.navCapsuleGestureHeight;
    final double band = MediaQuery.viewPaddingOf(context).bottom;
    return band > PlixC.navCapsuleGestureHeight ? band : PlixC.navCapsuleGestureHeight;
  }

  /// Bottom of the screen to the top of the capsule (clear-height, over this phone's real gesture band).
  static double clearHeight(BuildContext context) =>
      _gesture(context) - PlixC.navCapsuleGestureHeight + PlixC.navCapsuleClearHeight;

  /// How much padding a list under the bar ends with (list-bottom-pad; with [scan], list-bottom-pad-scan). The tokens
  /// assume the 16 dp gesture band; a taller one (Android's buttons) adds the difference.
  static double listBottomPad(BuildContext context, {bool scan = false}) =>
      _gesture(context) -
      PlixC.navCapsuleGestureHeight +
      (scan ? PlixC.navCapsuleListBottomPadScan : PlixC.navCapsuleListBottomPad);

  @override
  Widget build(BuildContext context) {
    final double gesture = _gesture(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: PlixC.navCapsuleMarginX,
        end: PlixC.navCapsuleMarginX,
        bottom: gesture + PlixC.navCapsuleAboveGesture,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          scan ?? const SizedBox.square(dimension: PlixC.navCapsuleScanSize),
          const SizedBox(height: PlixC.navCapsuleScanLift),
          bar,
        ],
      ),
    );
  }
}

class _PlixNavSlot extends StatefulWidget {
  const _PlixNavSlot({
    required this.selected,
    required this.name,
    required this.semanticLabel,
    required this.glyphs,
    required this.me,
    required this.badge,
    required this.dot,
    required this.onTap,
  });

  final bool selected;
  final String name;
  final String semanticLabel;
  final (IconData, IconData) glyphs;
  final PlixNavMe? me;
  final int badge;
  final bool dot;
  final VoidCallback onTap;

  @override
  State<_PlixNavSlot> createState() => _PlixNavSlotState();
}

class _PlixNavSlotState extends State<_PlixNavSlot> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final bool hc = MediaQuery.highContrastOf(context);
    final Duration fadeOut = reduce ? Duration.zero : PlixMotion.snackbarExit.duration;
    final Duration fadeIn = reduce ? Duration.zero : PlixMotion.stateChange.duration;
    final Duration press = reduce ? Duration.zero : Duration(milliseconds: PlixC.navCapsulePressDuration.round());
    final bool sel = widget.selected;
    final Color rest = hc ? px.navIcon : px.navLabel;

    final Widget glyph = widget.me != null
        ? _PlixNavMeAvatar(me: widget.me!, selected: sel, duration: fadeIn)
        : Stack(
            alignment: Alignment.center,
            children: [
              AnimatedOpacity(
                opacity: sel ? 0 : 1,
                duration: fadeOut,
                curve: Curves.linear,
                child: plixGlyph(widget.glyphs.$1, px.navIcon, size: PlixC.navCapsuleIconSize),
              ),
              AnimatedOpacity(
                opacity: sel ? 1 : 0,
                duration: sel ? fadeIn : fadeOut,
                curve: Curves.linear,
                child: plixGlyph(widget.glyphs.$2, px.navOnLens, size: PlixC.navCapsuleIconSize),
              ),
            ],
          );

    return Semantics(
      selected: sel,
      button: true,
      inMutuallyExclusiveGroup: true,
      label: widget.semanticLabel,
      child: Tooltip(
        message: widget.name,
        // A 500 ms long-press names the tab and never switches it (the tooltip wins the gesture, so onTap doesn't fire).
        triggerMode: TooltipTriggerMode.longPress,
        showDuration: Duration(milliseconds: PlixC.navCapsuleTooltipHideDuration.round()),
        excludeFromSemantics: true,
        preferBelow: false,
        verticalOffset: PlixC.navCapsuleSlotHeight / 2 + PlixC.navCapsuleInset + PlixC.navCapsuleTooltipGap,
        decoration: BoxDecoration(color: cs.inverseSurface, borderRadius: BorderRadius.circular(PlixC.navCapsuleTooltipRadius)),
        textStyle: PlixType.labelMedium.copyWith(color: cs.onInverseSurface),
        padding: const EdgeInsets.symmetric(horizontal: PlixC.navCapsuleTooltipPaddingX, vertical: PlixC.navCapsuleTooltipPaddingY),
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (bool v) => setState(() => _pressed = v),
          customBorder: const StadiumBorder(),
          // Calm chrome: no ripple and no state layer; press = the 0.96 squeeze, keyboard focus = a focus-tinted slot.
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: px.focus.withValues(alpha: PlixOpacity.focus),
          child: AnimatedScale(
            scale: _pressed && !reduce ? PlixC.navCapsulePressScale : 1,
            duration: press,
            curve: PlixMotion.stateChange.curve,
            child: SizedBox(
              height: PlixC.navCapsuleSlotHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // the badge rides on the glyph, never on the label
                  SizedBox.square(
                    dimension: PlixC.navCapsuleIconSize,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        glyph,
                        if (widget.badge > 0 || widget.dot)
                          PositionedDirectional(
                            top: widget.badge > 0 ? -PlixC.navCapsuleBadgeOffsetTop : -PlixSpace.s1,
                            start: PlixC.navCapsuleIconSize / 2 + (widget.badge > 0 ? PlixC.navCapsuleBadgeOffsetFromCentre : PlixSpace.s4),
                            child: _PlixNavBadge(count: widget.badge, dot: widget.badge == 0 && widget.dot, onLens: sel),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: PlixC.navCapsuleLabelGap),
                  // the name is already the tab's Semantics label, so the visible label is excluded
                  ExcludeSemantics(
                    child: AnimatedDefaultTextStyle(
                      duration: fadeIn,
                      curve: PlixMotion.stateChange.curve,
                      style: PlixType.labelMedium.copyWith(fontWeight: FontWeight.w500, color: sel ? px.navOnLens : rest),
                      child: Text(
                        widget.name,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        // fixed size, as an iOS tab bar: the long-press tooltip is the large view
                        textScaler: TextScaler.noScaling,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 16 dp count (or the 8 dp dot) in nav-badge with on-brand numerals, ringed in nav-surface. On the active lens it flips
/// to a nav-on-lens disc with nav-lens numerals and no ring. Decorative: the count is in the tab's TalkBack name.
class _PlixNavBadge extends StatelessWidget {
  const _PlixNavBadge({required this.count, required this.dot, required this.onLens});
  final int count;
  final bool dot;
  final bool onLens;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final Color bg = onLens ? px.navOnLens : px.navBadge;
    final Border? ring = onLens
        ? null
        : Border.fromBorderSide(BorderSide(color: px.navSurface, width: PlixC.navCapsuleBadgeRingWidth, strokeAlign: BorderSide.strokeAlignOutside));
    if (dot) {
      return ExcludeSemantics(
        child: Container(
          width: PlixC.badgeDotSize,
          height: PlixC.badgeDotSize,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: ring),
        ),
      );
    }
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minWidth: PlixC.navCapsuleBadgeSize),
        height: PlixC.navCapsuleBadgeSize,
        padding: const EdgeInsets.symmetric(horizontal: PlixC.badgePaddingX),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(PlixC.navCapsuleBadgeSize / 2), border: ring),
        child: Text(
          PlixFormat.badge(count),
          maxLines: 1,
          softWrap: false,
          textScaler: TextScaler.noScaling,
          style: PlixType.labelSmall.copyWith(color: onLens ? px.navLens : px.onBrand, fontWeight: FontWeight.w600, height: 1, fontFeatures: PlixType.tabular),
        ),
      ),
    );
  }
}

/// The signed-in Me tab: the person's Tag as a round 24 dp avatar (emoji on the Tag colour, untilted in the nav).
/// Active (on the lens): a 2 dp nav-on-lens ring with a 2 dp clear gap, painted outside the avatar so the lens shows through.
class _PlixNavMeAvatar extends StatelessWidget {
  const _PlixNavMeAvatar({required this.me, required this.selected, required this.duration});
  final PlixNavMe me;
  final bool selected;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: selected ? 1 : 0),
      duration: duration,
      curve: PlixMotion.stateChange.curve,
      builder: (BuildContext context, double t, Widget? child) => CustomPaint(
        foregroundPainter: _PlixRingPainter(
          color: px.navOnLens.withValues(alpha: px.navOnLens.a * t),
          width: PlixC.navCapsuleMeRingWidth,
          gap: PlixC.navCapsuleMeRingGap,
        ),
        child: child,
      ),
      child: ExcludeSemantics(
        child: Container(
          width: PlixC.navCapsuleMeAvatarSize,
          height: PlixC.navCapsuleMeAvatarSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: me.color.bg, shape: BoxShape.circle),
          child: Text(me.emoji, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: PlixC.navCapsuleMeEmojiSize, height: 1)),
        ),
      ),
    );
  }
}

class _PlixRingPainter extends CustomPainter {
  const _PlixRingPainter({required this.color, required this.width, required this.gap});
  final Color color;
  final double width;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a == 0) return;
    final Offset c = size.center(Offset.zero);
    final double r = size.shortestSide / 2 + gap + width / 2;
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color);
  }

  @override
  bool shouldRepaint(_PlixRingPainter old) => old.color != color || old.width != width || old.gap != gap;
}

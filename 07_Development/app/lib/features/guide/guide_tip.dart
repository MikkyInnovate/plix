import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import 'guide_progress.dart';

/// One tip's words (09_Launch/picks/onboarding-guide.html, version C `TIPS`): a bold lead, then one sentence.
class GuideTipCopy {
  const GuideTipCopy(this.icon, this.lead, this.body);
  final IconData icon;
  final String lead;
  final String body;

  static const Map<GuidePlace, GuideTipCopy> of = {
    GuidePlace.explore: GuideTipCopy(PlixIcons.search, 'Start here.', 'Search your course code to find notes and past questions from your school.'),
    GuidePlace.scan: GuideTipCopy(PlixIcons.scan, 'Two ways in.', 'Scan pages with your camera, or bring in a PDF or Drive link. It all goes to your Library.'),
    // the HTML's "Tap ⋮ and Publish" is for a list with ⋮ on each row; the app's Library is a shelf, so the brief's line
    GuidePlace.library: GuideTipCopy(PhosphorIconsRegular.lockSimple, 'Only you see these.', 'Everything you save lives here. Private until you publish.'),
    GuidePlace.top: GuideTipCopy(PhosphorIconsRegular.handHeart, 'Points come from helping.', 'When students open your notes, you earn points and climb Top at your school.'),
  };
}

/// Never two tips at once: the one showing, if any.
abstract final class GuideTips {
  static _GuideTipAnchorState? _current;
  static bool get showing => _current != null;

  /// Puts away the tip that's showing (the card opening, a search, the Scan menu opening).
  static void hide() => _current?._dismiss();
}

/// Points a one-time tip at [child] the first time its place is reached: under it, or over it with [above]. It waits
/// until the screen is the one in front (no sheet or menu over it, its tab showing), and leaves on a tap anywhere, ✕,
/// a scroll, or when the screen is covered or the tab changes.
class GuideTipAnchor extends StatefulWidget {
  const GuideTipAnchor({super.key, required this.place, required this.child, this.above = false, this.delay = const Duration(milliseconds: 450)});

  final GuidePlace place;
  final Widget child;
  final bool above;
  final Duration delay;

  @override
  State<GuideTipAnchor> createState() => _GuideTipAnchorState();
}

class _GuideTipAnchorState extends State<GuideTipAnchor> {
  final LayerLink _link = LayerLink();
  final GlobalKey<_TipOverlayState> _tipKey = GlobalKey();
  final GuideProgress _guide = GuideProgress.instance;
  Timer? _wait;
  OverlayEntry? _entry;
  ScrollPosition? _scroll;
  bool _tickerOn = true;
  bool _routeOn = true;

  @override
  void initState() {
    super.initState();
    _guide.addListener(_maybe);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerOn = TickerMode.of(context);
    _routeOn = ModalRoute.of(context)?.isCurrent ?? true;
    if (!_tickerOn || !_routeOn) {
      _wait?.cancel();
      _dismiss(now: true);
    } else {
      _maybe();
    }
  }

  @override
  void dispose() {
    _guide.removeListener(_maybe);
    _wait?.cancel();
    _remove();
    super.dispose();
  }

  /// Every route between this screen and the app's root is the top one: no sheet, dialog or menu over it.
  bool _inFront() {
    if (!_tickerOn || !_routeOn) return false;
    // each navigator's own route in the navigator above it (the tab's page in the shell, the shell in the app's root)
    NavigatorState? nav = ModalRoute.of(context)?.navigator;
    while (nav != null) {
      final route = ModalRoute.of(nav.context);
      if (route == null) return true;
      if (!route.isCurrent) return false;
      nav = route.navigator;
    }
    return true;
  }

  void _maybe() {
    if (!mounted || _entry != null || (_wait?.isActive ?? false)) return;
    if (!_guide.wantsTip(widget.place) || GuideTips.showing) return;
    _wait = Timer(widget.delay, _show);
  }

  void _show() {
    if (!mounted || _entry != null || GuideTips.showing || !_guide.wantsTip(widget.place) || !_inFront()) return;
    final overlay = Overlay.maybeOf(context);
    final box = context.findRenderObject() as RenderBox?;
    final over = overlay?.context.findRenderObject() as RenderBox?;
    if (overlay == null || box == null || over == null || !box.hasSize || !box.attached) return;
    final at = box.localToGlobal(Offset.zero, ancestor: over);
    final width = over.size.width - PlixSpace.insetScreen * 2;
    // the arrow sits over the start of the thing (HTML: x + min(w / 2, 60)), kept clear of the bubble's corners
    final arrow = (at.dx - PlixSpace.insetScreen + (box.size.width / 2).clamp(0, 60)).clamp(PlixSpace.s9, width - PlixSpace.s9).toDouble();
    final copy = GuideTipCopy.of[widget.place]!;
    _entry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // a tap anywhere puts it away and still lands where it was aimed
          Positioned.fill(child: Listener(behavior: HitTestBehavior.translucent, onPointerDown: (_) => _dismiss())),
          Positioned(
            left: 0,
            top: 0,
            width: width,
            child: CompositedTransformFollower(
              link: _link,
              showWhenUnlinked: false,
              targetAnchor: widget.above ? Alignment.topLeft : Alignment.bottomLeft,
              followerAnchor: widget.above ? Alignment.bottomLeft : Alignment.topLeft,
              offset: Offset(PlixSpace.insetScreen - at.dx, widget.above ? -PlixSpace.s2 : PlixSpace.s2),
              child: _TipOverlay(
                key: _tipKey,
                above: widget.above,
                arrowX: arrow,
                width: width,
                child: GuideBubble(copy: copy, arrowX: arrow, arrowDown: widget.above, onClose: _dismiss),
              ),
            ),
          ),
        ],
      ),
    );
    GuideTips._current = this;
    overlay.insert(_entry!);
    _guide.seenTip(widget.place);
    _scroll = Scrollable.maybeOf(context)?.position;
    _scroll?.addListener(_onScroll);
  }

  void _onScroll() => _dismiss();

  void _dismiss({bool now = false}) {
    if (_entry == null) return;
    _scroll?.removeListener(_onScroll);
    _scroll = null;
    if (GuideTips._current == this) GuideTips._current = null;
    final tip = _tipKey.currentState;
    if (now || tip == null) return _remove();
    tip.leave().then((_) => _remove());
  }

  void _remove() {
    _scroll?.removeListener(_onScroll);
    _scroll = null;
    if (GuideTips._current == this) GuideTips._current = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  @override
  Widget build(BuildContext context) => CompositedTransformTarget(link: _link, child: widget.child);
}

/// The tip's arrival (HTML `.tip`: from 0.9 at the arrow, with a spring) and its quick fade away.
class _TipOverlay extends StatefulWidget {
  const _TipOverlay({super.key, required this.above, required this.arrowX, required this.width, required this.child});

  final bool above;
  final double arrowX;
  final double width;
  final Widget child;

  @override
  State<_TipOverlay> createState() => _TipOverlayState();
}

class _TipOverlayState extends State<_TipOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: PlixMotion.stickerSettle.duration, reverseDuration: PlixMotion.snackbarExit.duration)
    ..forward();

  Future<void> leave() async {
    if (!mounted) return;
    await _c.reverse().orCancel.catchError((_) {});
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final v = _c.value;
        final fade = Curves.linear.transform((v * 2).clamp(0.0, 1.0));
        if (reduce || _c.status == AnimationStatus.reverse) return Opacity(opacity: reduce ? v : fade, child: child);
        final s = 0.9 + 0.1 * PlixMotion.stickerSettle.curve.transform(v);
        return Opacity(
          opacity: fade,
          child: Transform.scale(
            scale: s,
            alignment: Alignment(-1 + 2 * widget.arrowX / widget.width, widget.above ? 1 : -1),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// The tip bubble: Liquid Glass as the Scan menu draws it (library_menu `_Glass`: blur 18, a milky layer, a hairline
/// rim, a soft neutral shadow), with a small arrow at [arrowX] pointing at the thing.
class GuideBubble extends StatelessWidget {
  const GuideBubble({super.key, required this.copy, required this.arrowX, required this.onClose, this.arrowDown = false});

  final GuideTipCopy copy;

  /// The arrow's centre, from the bubble's left edge.
  final double arrowX;

  /// The arrow on the bottom edge (the tip sits over the thing), else on the top.
  final bool arrowDown;
  final VoidCallback onClose;

  static const double _arrow = 7;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? PlixPalette.neutral900 : PlixPalette.neutral0;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final shape = _BubbleShape(arrowX: arrowX, down: arrowDown, rtl: rtl);
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Tip',
      child: CustomPaint(
        painter: _BubbleShadow(shape, PlixPalette.neutral950.withValues(alpha: dark ? 0.45 : 0.16)),
        foregroundPainter: _BubbleRim(shape, PlixPalette.neutral0.withValues(alpha: dark ? 0.14 : 0.7)),
        child: ClipPath(
          clipper: shape,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [base.withValues(alpha: dark ? 0.66 : 0.78), base.withValues(alpha: dark ? 0.56 : 0.66)],
                ),
              ),
              child: Padding(
                padding: EdgeInsets.only(top: arrowDown ? 0 : _arrow, bottom: arrowDown ? _arrow : 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: PlixSpace.s6, top: PlixSpace.s5 + PlixSpace.s1, end: PlixSpace.s4),
                      child: Icon(copy.icon, size: PlixIcon.md, color: px.brand),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: PlixSpace.s5),
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: copy.lead, style: const TextStyle(fontWeight: FontWeight.w700)),
                            TextSpan(text: ' ${copy.body}'),
                          ]),
                          style: PlixType.bodyMedium.copyWith(color: px.ink),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Dismiss tip',
                      onPressed: onClose,
                      style: IconButton.styleFrom(overlayColor: Colors.transparent, minimumSize: const Size.square(PlixSpace.touchTarget)),
                      icon: Icon(PlixIcons.close, size: PlixIcon.md, color: px.inkMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bubble: a rounded card with a small rounded arrow on one edge.
class _BubbleShape extends CustomClipper<Path> {
  const _BubbleShape({required this.arrowX, required this.down, required this.rtl});

  final double arrowX;
  final bool down;
  final bool rtl;

  Path pathFor(Size size) {
    const a = GuideBubble._arrow;
    final body = Rect.fromLTRB(0, down ? 0 : a, size.width, size.height - (down ? a : 0));
    final x = (rtl ? size.width - arrowX : arrowX).clamp(PlixRadius.sheet + a, size.width - PlixRadius.sheet - a).toDouble();
    final card = Path()..addRRect(RRect.fromRectAndRadius(body, const Radius.circular(PlixRadius.sheet)));
    final tip = Path();
    if (down) {
      tip
        ..moveTo(x - a - 2, body.bottom - 1)
        ..quadraticBezierTo(x - 2, body.bottom + a - 2, x, body.bottom + a)
        ..quadraticBezierTo(x + 2, body.bottom + a - 2, x + a + 2, body.bottom - 1)
        ..close();
    } else {
      tip
        ..moveTo(x - a - 2, body.top + 1)
        ..quadraticBezierTo(x - 2, body.top - a + 2, x, body.top - a)
        ..quadraticBezierTo(x + 2, body.top - a + 2, x + a + 2, body.top + 1)
        ..close();
    }
    return Path.combine(PathOperation.union, card, tip);
  }

  @override
  Path getClip(Size size) => pathFor(size);

  @override
  bool shouldReclip(_BubbleShape old) => old.arrowX != arrowX || old.down != down || old.rtl != rtl;
}

class _BubbleShadow extends CustomPainter {
  const _BubbleShadow(this.shape, this.color);
  final _BubbleShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = shape.pathFor(size);
    // drawn only outside the glass, so it never tints through it (library_menu: BlurStyle.outer)
    canvas.drawPath(
      path.shift(const Offset(0, PlixSpace.s2)),
      Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.outer, PlixSpace.s5),
    );
  }

  @override
  bool shouldRepaint(_BubbleShadow old) => old.color != color || old.shape.shouldReclip(shape);
}

class _BubbleRim extends CustomPainter {
  const _BubbleRim(this.shape, this.color);
  final _BubbleShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
        shape.pathFor(size),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = PlixC.menuBorderWidth
          ..color = color,
      );

  @override
  bool shouldRepaint(_BubbleRim old) => old.color != color || old.shape.shouldReclip(shape);
}

/// The Scan menu's tip, the first time it opens (HTML: over the menu, the arrow at its right end). It rides in the
/// menu's own route ([LibraryMenu.show] `header`), so it comes and goes with the menu.
class GuideScanTip extends StatefulWidget {
  const GuideScanTip({super.key});

  /// The header for the Scan menu, or null when its tip has been seen.
  static Widget? maybe() => GuideProgress.instance.wantsTip(GuidePlace.scan) ? const GuideScanTip() : null;

  @override
  State<GuideScanTip> createState() => _GuideScanTipState();
}

class _GuideScanTipState extends State<GuideScanTip> {
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      GuideTips.hide(); // never two at once
      GuideProgress.instance.seenTip(GuidePlace.scan);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduce ? PlixMotion.reduced.duration : PlixMotion.snackbarExit.duration,
      child: _gone
          ? const SizedBox(width: double.infinity)
          : GestureDetector(
              key: const ValueKey('tip'),
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _gone = true),
              child: Padding(
                padding: const EdgeInsets.only(bottom: PlixSpace.s4),
                child: LayoutBuilder(
                  builder: (context, box) => GuideBubble(
                    copy: GuideTipCopy.of[GuidePlace.scan]!,
                    arrowX: box.maxWidth - PlixSpace.s12 + PlixSpace.s2,
                    arrowDown: true,
                    onClose: () => setState(() => _gone = true),
                  ),
                ),
              ),
            ),
    );
  }
}

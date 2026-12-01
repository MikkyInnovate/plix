import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:plix_design_system/plix_design_system.dart';

import 'liquid_logo.dart';

/// Counts what sits on the bottom edge over the nav (the Pages-added bar): Scan steps aside while it's up
/// (PRD §7; nav.css `.has-snack .pn-scan`). The app's messages no longer count: they are top banners now.
final ValueNotifier<int> plixSnackShowing = ValueNotifier(0);

/// The Plix message (Mikky, 2026-12-01: "Can we have it at the top like the notification"): an iOS-notification-like
/// glass banner under the status bar. 4 s, or 6 s with an action. It replaces one already showing; swipe it up to
/// dismiss; tap it to run its action.
///
/// [above] is kept for older callers (it used to lift the bottom snackbar over a screen's own bottom bar). A top
/// banner has nothing to clear, so it's ignored unless the old snackbar fallback runs.
void showPlixSnack(BuildContext context, String message, {String? action, VoidCallback? onAction, double? above}) {
  if (!context.mounted) return;
  final overlay = _rootOverlayFrom(context);
  if (overlay != null) {
    _showBanner(overlay, message, action: action, onAction: onAction);
    return;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger != null) _showSnackBar(messenger, message, action: action, onAction: onAction, above: above);
}

/// For code that outlives its context (a sheet that has already closed).
void showPlixSnackOn(ScaffoldMessengerState messenger, String message, {String? action, VoidCallback? onAction, double? above}) {
  if (!messenger.mounted) return;
  final overlay = _rootOverlayFrom(messenger.context);
  if (overlay != null) {
    _showBanner(overlay, message, action: action, onAction: onAction);
  } else {
    _showSnackBar(messenger, message, action: action, onAction: onAction, above: above);
  }
}

/// Takes the banner showing now off the screen at once (tests, sign-out).
void hidePlixSnack() => _current?.removeNow();

/// The root navigator's overlay, so a banner shows above bottom sheets and dialogs too. MaterialApp's
/// ScaffoldMessenger sits above the Navigator, so from its context the overlay is found by looking down.
OverlayState? _rootOverlayFrom(BuildContext context) {
  final up = Overlay.maybeOf(context, rootOverlay: true);
  if (up != null) return up;
  NavigatorState? nav;
  void visit(Element e) {
    if (nav != null) return;
    if (e is StatefulElement && e.state is NavigatorState) {
      nav = e.state as NavigatorState;
      return;
    }
    e.visitChildren(visit);
  }

  context.visitChildElements(visit);
  return nav?.overlay;
}

_BannerHandle? _current;

class _BannerHandle {
  _BannerHandle(this.entry);
  final OverlayEntry entry;
  bool _gone = false;

  void removeNow() {
    if (_gone) return;
    _gone = true;
    if (identical(_current, this)) _current = null;
    try {
      if (entry.mounted) entry.remove();
      entry.dispose();
    } catch (_) {
      // the overlay went with its app (a test that tore the tree down)
    }
  }
}

void _showBanner(OverlayState overlay, String message, {String? action, VoidCallback? onAction}) {
  _current?.removeNow(); // one at a time: the new one replaces it
  late final _BannerHandle handle;
  final entry = OverlayEntry(
    builder: (_) => _PlixBanner(
      message: message,
      action: action,
      onAction: onAction,
      duration: action == null ? PlixDurations.snackbar : PlixDurations.snackbarAction,
      onGone: () => handle.removeNow(),
    ),
  );
  handle = _BannerHandle(entry);
  _current = handle;
  overlay.insert(entry);
  plixHaptic(PlixHaptic.light);
}

/// The old bottom snackbar: only when there's no overlay to put the banner in.
void _showSnackBar(ScaffoldMessengerState messenger, String message, {String? action, VoidCallback? onAction, double? above}) {
  messenger.removeCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: action == null ? PlixDurations.snackbar : PlixDurations.snackbarAction,
      persist: false,
      behavior: above == null ? null : SnackBarBehavior.floating,
      margin: above == null ? null : EdgeInsets.fromLTRB(PlixSpace.insetScreen, 0, PlixSpace.insetScreen, above + PlixSpace.s4),
      action: action == null ? null : SnackBarAction(label: action, onPressed: onAction ?? () {}),
    ),
    snackBarAnimationStyle: AnimationStyle(
      duration: PlixMotion.snackbarEnter.duration,
      reverseDuration: PlixMotion.snackbarExit.duration,
    ),
  );
}

/// The banner card on its own (no motion, no placement), for offscreen renders and tests.
class PlixBannerCard extends StatelessWidget {
  const PlixBannerCard({super.key, required this.message, this.action, this.onAction});

  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? PlixPalette.neutral900 : PlixPalette.neutral0;
    const radius = BorderRadius.all(Radius.circular(PlixRadius.sheet));
    return DecoratedBox(
      // the menu's glass recipe (library_menu.dart _Glass): a neutral shadow drawn only outside the card, so no tint
      // shows through the see-through surface
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: PlixPalette.neutral950.withValues(alpha: dark ? 0.32 : 0.10),
            blurRadius: PlixSpace.s9,
            offset: const Offset(0, PlixSpace.s1),
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [base.withValues(alpha: dark ? 0.68 : 0.78), base.withValues(alpha: dark ? 0.58 : 0.66)],
              ),
              border: Border.all(color: PlixPalette.neutral0.withValues(alpha: dark ? 0.12 : 0.6), width: PlixC.menuBorderWidth),
            ),
            child: Stack(children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: PlixC.snackbarMinHeight + PlixSpace.s4),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: PlixSpace.s6,
                    end: action == null ? PlixSpace.s6 : PlixSpace.s2,
                    top: PlixSpace.s4,
                    bottom: PlixSpace.s4,
                  ),
                  child: Row(children: [
                    const ExcludeSemantics(child: PlixSymbol(size: PlixSpace.s7)),
                    const SizedBox(width: PlixSpace.s5),
                    Expanded(
                      child: Text(
                        message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: PlixType.bodyMedium.copyWith(color: px.ink, fontWeight: FontWeight.w500),
                      ),
                    ),
                    if (action != null) ...[
                      const SizedBox(width: PlixSpace.s2),
                      TextButton(
                        onPressed: onAction ?? () {},
                        style: TextButton.styleFrom(
                          foregroundColor: px.link, // Orchid: 600 on light, 300 on dark
                          textStyle: PlixType.labelLarge,
                          minimumSize: const Size(PlixC.snackbarMinHeight, PlixC.snackbarMinHeight),
                          padding: const EdgeInsets.symmetric(horizontal: PlixSpace.s5),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(action!),
                      ),
                    ],
                  ]),
                ),
              ),
              // the specular top edge
              Positioned(
                left: PlixSpace.s7,
                right: PlixSpace.s7,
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
        ),
      ),
    );
  }
}

class _PlixBanner extends StatefulWidget {
  const _PlixBanner({required this.message, required this.duration, required this.onGone, this.action, this.onAction});

  final String message;
  final String? action;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onGone;

  @override
  State<_PlixBanner> createState() => _PlixBannerState();
}

class _PlixBannerState extends State<_PlixBanner> with SingleTickerProviderStateMixin {
  // 0 = tucked above the screen, 1 = in place. Unbounded so the spring can overshoot a touch.
  late final AnimationController _c = AnimationController.unbounded(vsync: this);
  Timer? _timer;
  double _drag = 0; // dp, negative = pulled up
  double _height = 96;
  bool _leaving = false;
  bool _reduce = false;
  bool _started = false;

  /// Quick, a touch of overshoot, like an iOS banner dropping in (the nav lens's lead spring: response 0.3 s, ζ 0.68).
  static const SpringDescription _in = PlixMotion.navLensLead;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (_reduce) {
        _c.value = 0;
        _c.animateTo(1, duration: PlixMotion.reduced.duration, curve: Curves.linear); // reduce motion: fade only
      } else {
        _c.animateWith(SpringSimulation(_in, 0, 1, 0));
      }
      _arm();
    }
  }

  void _arm() {
    _timer?.cancel();
    _timer = Timer(widget.duration, _leave);
  }

  Future<void> _leave() async {
    if (_leaving || !mounted) return;
    _leaving = true;
    _timer?.cancel();
    final spec = _reduce ? PlixMotion.reduced : PlixMotion.snackbarExit;
    try {
      await _c.animateTo(0, duration: spec.duration, curve: spec.curve).orCancel;
    } on TickerCanceled {
      return;
    }
    if (mounted) widget.onGone();
  }

  void _tap() {
    if (_leaving) return;
    final run = widget.onAction;
    _leave();
    if (widget.action != null && run != null) run();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // under the status bar (and the Dynamic Island), never over it
    final top = MediaQuery.paddingOf(context).top + PlixSpace.s4;
    return Positioned(
      left: 0,
      right: 0,
      top: top,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen),
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, child) {
                  final v = _c.value;
                  final dy = _reduce ? _drag : -(1 - v) * (_height + top) + _drag;
                  return Opacity(
                    opacity: (_reduce ? v : v * 1.6).clamp(0.0, 1.0),
                    child: Transform.translate(offset: Offset(0, dy), child: child),
                  );
                },
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _tap,
                    onVerticalDragStart: (_) => _timer?.cancel(),
                    onVerticalDragUpdate: (d) => setState(() {
                      final next = _drag + d.delta.dy;
                      // up follows the finger; down only gives a little
                      _drag = next < 0 ? next : next * 0.25;
                    }),
                    onVerticalDragEnd: (d) {
                      if (_leaving) return;
                      final v = d.primaryVelocity ?? 0;
                      if (_drag < -PlixSpace.s8 || v < -400) {
                        // flick it away upward, from where the finger left it
                        _c.value = 1 + _drag / (_height + top);
                        setState(() => _drag = 0);
                        _leave();
                      } else {
                        setState(() => _drag = 0);
                        _arm();
                      }
                    },
                    child: Material(
                      type: MaterialType.transparency,
                      child: _MeasureHeight(
                        onHeight: (h) => _height = h,
                        child: PlixBannerCard(message: widget.message, action: widget.action, onAction: _tap),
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

class _MeasureHeight extends SingleChildRenderObjectWidget {
  const _MeasureHeight({required this.onHeight, super.child});
  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasureHeight(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasureHeight renderObject) => renderObject.onHeight = onHeight;
}

class _RenderMeasureHeight extends RenderProxyBox {
  _RenderMeasureHeight(this.onHeight);
  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../core/session.dart';
import '../ui/plix_snack.dart';
import '../features/guide/guide_progress.dart';
import '../features/guide/guide_tip.dart';
import '../features/library/widgets/library_menu.dart';
import 'routes.dart';

/// The tab shell: Explore · Library · Leaderboard · Me + the floating Scan / Add
/// button (PRD §7, option B; ARCH §2.1).
///
/// Embeds the Liquid Glass bottom capsule with the Orchid lens pill and
/// the expandable animated Add button.
class PlixShell extends StatefulWidget {
  const PlixShell({
    super.key,
    required this.shell,
    required this.session,
    required this.topScreenId,
    this.docId,
  });

  final StatefulNavigationShell shell;
  final AppSession session;

  /// The name (screen ID) of the top route in the current tab, e.g. "S10", "S30".
  final String? topScreenId;

  /// The open document on S12, so "Add pages" knows its target.
  final String? docId;

  @override
  State<PlixShell> createState() => _PlixShellState();
}

class _PlixShellState extends State<PlixShell> with SingleTickerProviderStateMixin {
  final GlobalKey<PlixScanButtonState> _scanKey = GlobalKey<PlixScanButtonState>();
  bool _menuExpanded = false;

  /// 0 = the dock is up, 1 = the pushed page without a nav (S32) has covered it.
  late final AnimationController _cover = AnimationController(
    vsync: this,
    duration: PlixDurations.long,
    reverseDuration: PlixDurations.medium,
    value: _hidesNav(widget.topScreenId) ? 1 : 0,
  );

  static bool _hidesNav(String? id) => id == 'S32' || id == 'S05';

  @override
  void initState() {
    super.initState();
    GuideNav.openScan = () => _scanPressed(widget.topScreenId ?? ''); // the guide's "Scan or import"
  }

  // Mikky, 2026-11-30: Scan asks what to do first, everywhere (the design's app-menu--fab: Scan · Import PDF).
  // On a document (S12) both add pages to it.
  void _scanPressed(String id) {
    final target = id == 'S12' && widget.docId != null ? '?target=${widget.docId}' : '';
    final ctx = _scanKey.currentContext;
    if (ctx == null) {
      context.push('${R.s20}$target');
      return;
    }
    LibraryMenu.show(ctx, [
      LibraryMenuEntry(label: 'Scan', caption: 'Use your camera', accent: true, icon: PlixIcons.scan, onSelected: () => context.push('${R.s20}$target')),
      LibraryMenuEntry(label: 'Import', caption: 'Any document or a Drive link', icon: PlixIcons.fileImport, onSelected: () => context.push('${R.s22}$target')),
    ], above: true, header: GuideScanTip.maybe());
  }

  @override
  void dispose() {
    GuideNav.openScan = null;
    _cover.dispose();
    super.dispose();
  }

  void _onTab(int index) {
    HapticFeedback.selectionClick(); // the tick you feel on a tab (Mikky, 2026-11-30)
    if (_menuExpanded) {
      _scanKey.currentState?.collapse();
    }
    widget.shell.goBranch(index, initialLocation: index == widget.shell.currentIndex);
  }

  @override
  void didUpdateWidget(PlixShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.topScreenId != widget.topScreenId && _menuExpanded) {
      _scanKey.currentState?.collapse();
    }
    final hide = _hidesNav(widget.topScreenId);
    if (hide != _hidesNav(oldWidget.topScreenId)) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _cover.value = hide ? 1 : 0;
      } else if (hide) {
        _cover.forward();
      } else {
        _cover.reverse();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.topScreenId ?? '';
    final showScan = scanVisibleOn.contains(id);

    final currentIndex = widget.shell.currentIndex.clamp(0, PlixNavTab.values.length - 1);
    final activeTab = PlixNavTab.values[currentIndex];

    final hasTag =
        widget.session.signedIn && widget.session.tagEmoji != null && widget.session.tagColour != null && widget.session.tagHandle != null;

    final meInfo = hasTag
        ? PlixNavMe(
            emoji: widget.session.tagEmoji!,
            color: PlixTagColors.byId(widget.session.tagColour!),
            handle: widget.session.tagHandle!,
          )
        : null;

    final theme = Theme.of(context);
    final hideNav = _hidesNav(id);

    // Snackbars sit snackbar-margin above the capsule (nav.css `.app-snack`), never over it.
    return Theme(
      data: theme.copyWith(
        snackBarTheme: theme.snackBarTheme.copyWith(
          insetPadding: EdgeInsets.fromLTRB(
            PlixSpace.s4,
            PlixSpace.s4,
            PlixSpace.s4,
            PlixSpace.s4 + (hideNav ? 0 : PlixNavDock.clearHeight(context) - MediaQuery.viewPaddingOf(context).bottom),
          ),
        ),
      ),
      child: Scaffold(
        // The keyboard covers the bar, as on iOS; each screen's own Scaffold makes room for it.
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            // Screen content
            widget.shell,

            // Dimmed backdrop barrier to dismiss when expanded
            if (_menuExpanded)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _scanKey.currentState?.collapse(),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    builder: (context, value, child) => Container(
                      color: Colors.black.withValues(alpha: 0.28 * value),
                    ),
                  ),
                ),
              ),

            // Floating Liquid Glass Navigation Dock
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedBuilder(
                animation: _cover,
                builder: (context, dock) {
                  final curve =
                      _cover.status == AnimationStatus.reverse ? PlixMotion.stateChange.curve.flipped : PlixMotion.container.curve;
                  final double v = curve.transform(_cover.value);
                  if (v == 1) return const SizedBox.shrink();
                  if (v == 0) return dock!;
                  // The dock belongs to the page under the push: it moves left with it and the new page covers it.
                  return ClipRect(
                    clipper: _CoveredFromEnd(v, Directionality.of(context)),
                    child: FractionalTranslation(translation: Offset(-0.28 * v, 0), child: dock),
                  );
                },
                child: ValueListenableBuilder<int>(
                  valueListenable: plixSnackShowing,
                  builder: (context, snacks, _) => PlixNavDock(
                    scan: PlixScanButton(
                      key: _scanKey,
                      visible: showScan && snacks == 0,
                      addPages: addPagesOn.contains(id),
                      onExpandedChanged: (expanded) {
                        if (mounted) {
                          setState(() => _menuExpanded = expanded);
                        }
                      },
                      onPressed: () => _scanPressed(id),
                    ),
                    bar: PlixNavBar(
                      selected: activeTab,
                      onSelected: (tab) => _onTab(tab.index),
                      libraryBadge: widget.session.libraryBadge,
                      meDot: widget.session.hasStatusChange,
                      me: meInfo,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clips away the part of the dock that the page coming in from the end side has covered.
class _CoveredFromEnd extends CustomClipper<Rect> {
  const _CoveredFromEnd(this.covered, this.direction);

  final double covered;
  final TextDirection direction;

  @override
  Rect getClip(Size size) {
    const double spill = 64; // the dock's shadow and Scan paint past its box
    final double w = size.width * (1 - covered);
    return direction == TextDirection.rtl
        ? Rect.fromLTRB(size.width - w, -spill, size.width, size.height + spill)
        : Rect.fromLTRB(0, -spill, w, size.height + spill);
  }

  @override
  bool shouldReclip(_CoveredFromEnd old) => old.covered != covered || old.direction != direction;
}

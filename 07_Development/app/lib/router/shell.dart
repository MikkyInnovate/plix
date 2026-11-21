import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../core/session.dart';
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

class _PlixShellState extends State<PlixShell> {
  final GlobalKey<PlixScanButtonState> _scanKey = GlobalKey<PlixScanButtonState>();
  bool _menuExpanded = false;

  void _onTab(int index) {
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
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.topScreenId ?? '';
    final showScan = scanVisibleOn.contains(id);
    final hideNav = id == 'S32' || id == 'S05';

    final currentIndex = widget.shell.currentIndex.clamp(0, PlixNavTab.values.length - 1);
    final activeTab = PlixNavTab.values[currentIndex];

    final hasTag = widget.session.signedIn &&
        widget.session.tagEmoji != null &&
        widget.session.tagColour != null &&
        widget.session.tagHandle != null;

    final meInfo = hasTag
        ? PlixNavMe(
            emoji: widget.session.tagEmoji!,
            color: PlixTagColors.byId(widget.session.tagColour!),
            handle: widget.session.tagHandle!,
          )
        : null;

    return Scaffold(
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
          if (!hideNav)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: PlixNavDock(
                scan: PlixScanButton(
                  key: _scanKey,
                  visible: showScan,
                  addPages: addPagesOn.contains(id),
                  onExpandedChanged: (expanded) {
                    if (mounted) {
                      setState(() => _menuExpanded = expanded);
                    }
                  },
                  onUploadPressed: () {
                    final target = id == 'S12' ? widget.docId : null;
                    context.push(target == null ? R.s22 : '${R.s22}?target=$target');
                  },
                  onCapturePressed: () {
                    final target = id == 'S12' ? widget.docId : null;
                    context.push(target == null ? R.s20 : '${R.s20}?target=$target');
                  },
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
        ],
      ),
    );
  }
}

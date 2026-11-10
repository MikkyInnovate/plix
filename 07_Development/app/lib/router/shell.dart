import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../core/session.dart';
import 'routes.dart';

/// The tab shell: Library · Explore · Leaderboard · Me + the floating Scan
/// button (PRD §7, option B; ARCH §2.1). Each tab keeps its own stack
/// (StatefulShellRoute.indexedStack).
///
/// TODO(DS v0.2.2): the locked nav is E1 clean white capsule + G1 lens + M1
/// slide (Decision_Log 2026-11-06). It's being ported into the DS Flutter
/// package now. Swap this Material NavigationBar for the DS nav widget when it
/// lands; keep the destinations, icons and rules below.
class PlixShell extends StatelessWidget {
  const PlixShell({
    super.key,
    required this.shell,
    required this.session,
    required this.topScreenId,
    this.docId,
  });

  final StatefulNavigationShell shell;
  final AppSession session;

  /// The name (screen ID) of the top route in the current tab, e.g. "S12".
  final String? topScreenId;

  /// The open document on S12, so "Add pages" knows its target.
  final String? docId;

  void _onTab(int index) {
    // Re-tapping the current tab returns to its root (ARCH §2.2 "Re-tap a tab");
    // scroll-to-top is the root screen's job.
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final id = topScreenId ?? '';
    final showScan = scanVisibleOn.contains(id);

    return Scaffold(
      body: shell,
      // Lists add bottom padding so Scan never hides the last item (PRD §7).
      floatingActionButton: PlixScanButton(
        visible: showScan,
        addPages: addPagesOn.contains(id),
        onPressed: () {
          // S12 "Add pages" fixes the target document (FR-DOC-03); otherwise the save sheet preselects
          // the most recent one (FR-DOC-02).
          final target = id == 'S12' ? docId : null;
          context.push(target == null ? R.s20 : '${R.s20}?target=$target');
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _onTab,
        destinations: [
          // Library badge for new received items (FS Navigation) comes with S16 (PlixNavBadge).
          NavigationDestination(
            icon: Icon(PhosphorIconsRegular.bookOpen),
            selectedIcon: Icon(PhosphorIconsFill.bookOpen),
            label: 'Library',
          ),
          NavigationDestination(
            icon: Icon(PhosphorIconsRegular.compass),
            selectedIcon: Icon(PhosphorIconsFill.compass),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(PhosphorIconsRegular.ranking),
            selectedIcon: Icon(PhosphorIconsFill.ranking),
            label: 'Leaderboard',
          ),
          NavigationDestination(
            icon: _MeIcon(session: session, selected: false),
            selectedIcon: _MeIcon(session: session, selected: true),
            label: 'Me',
          ),
        ],
      ),
    );
  }
}

/// Guests see the outline Me icon; members see their own Tag (FR-PRF-02,
/// AC-PRF-02). The Me dot after a status change (FR-PUB-08) is added in step 2.
class _MeIcon extends StatelessWidget {
  const _MeIcon({required this.session, required this.selected});

  final AppSession session;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final emoji = session.tagEmoji;
    final colour = session.tagColour;
    final handle = session.tagHandle;
    if (session.signedIn && emoji != null && colour != null && handle != null) {
      return PlixTagAvatar(emoji: emoji, color: PlixTagColors.byId(colour), handle: handle, size: 24);
    }
    return Icon(selected ? PhosphorIconsFill.userCircle : PhosphorIconsRegular.userCircle);
  }
}

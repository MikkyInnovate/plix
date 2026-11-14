import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../core/session.dart';
import 'routes.dart';

/// The tab shell: Explore · Library · Leaderboard · Me + the floating Scan
/// button (PRD §7, option B; ARCH §2.1).
///
/// Embeds the Liquid Glass bottom capsule with the Orchid lens pill and
/// the floating glass Scan button.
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

  /// The name (screen ID) of the top route in the current tab, e.g. "S10", "S30".
  final String? topScreenId;

  /// The open document on S12, so "Add pages" knows its target.
  final String? docId;

  void _onTab(int index) {
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final id = topScreenId ?? '';
    final showScan = scanVisibleOn.contains(id);
    final hideNav = id == 'S32' || id == 'S05';

    final currentIndex = shell.currentIndex.clamp(0, PlixNavTab.values.length - 1);
    final activeTab = PlixNavTab.values[currentIndex];

    final hasTag = session.signedIn &&
        session.tagEmoji != null &&
        session.tagColour != null &&
        session.tagHandle != null;

    final meInfo = hasTag
        ? PlixNavMe(
            emoji: session.tagEmoji!,
            color: PlixTagColors.byId(session.tagColour!),
            handle: session.tagHandle!,
          )
        : null;

    return Scaffold(
      body: Stack(
        children: [
          // Screen content
          shell,

          // Floating Liquid Glass Navigation Dock
          if (!hideNav)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: PlixNavDock(
              scan: PlixScanButton(
                visible: showScan,
                addPages: addPagesOn.contains(id),
                onPressed: () {
                  final target = id == 'S12' ? docId : null;
                  context.push(target == null ? R.s20 : '${R.s20}?target=$target');
                },
              ),
              bar: PlixNavBar(
                selected: activeTab,
                onSelected: (tab) => _onTab(tab.index),
                libraryBadge: session.libraryBadge,
                meDot: session.hasStatusChange,
                me: meInfo,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

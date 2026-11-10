import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/session.dart';
import 'placeholder_page.dart';
import 'routes.dart';
import 'shell.dart';
import 'sheet_page.dart';

/// Router for the approved architecture (ARCH §2, PRD §7 v0.6 nav rules):
/// * 4 tab stacks in a StatefulShellRoute; screens open in the current tab's
///   stack, except S12 (always Library) and links/pushes (the owning tab).
/// * Task and full-screen surfaces sit on the ROOT navigator, so the nav bar is
///   hidden there: S01–S06, S13, S20, S33, S63, T4. Sheets (S05, S21, S34,
///   S40, S42) and S22/S41 also use the root navigator and sit over the bar.
/// * Landing (ARCH §2.2): waiting link/referrer → the 3 questions on first
///   launch → Explore until there's a document → Library.
/// NOT COMPILED (no Flutter SDK on this machine).
final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter buildRouter(AppSession session) {
  GoRoute screen(String path, String id, String name, {List<RouteBase> routes = const []}) => GoRoute(
        path: path,
        name: id,
        builder: (context, state) => PlaceholderPage(
          screenId: id,
          name: name,
          params: {...state.pathParameters, ...state.uri.queryParameters},
        ),
        routes: routes,
      );

  // Nav bar hidden: full screens on the root navigator.
  GoRoute task(String path, String id, String name) => GoRoute(
        path: path,
        name: id,
        parentNavigatorKey: _rootKey,
        builder: (context, state) => PlaceholderPage(
          screenId: id,
          name: name,
          params: {...state.pathParameters, ...state.uri.queryParameters},
        ),
      );

  // Sheets over everything, nav bar included.
  GoRoute sheet(String path, String id, String name, {bool fullHeight = false}) => GoRoute(
        path: path,
        name: id,
        parentNavigatorKey: _rootKey,
        pageBuilder: (context, state) => SheetPage<void>(
          key: state.pageKey,
          name: id,
          fullHeight: fullHeight,
          child: PlaceholderPage(
            screenId: id,
            name: name,
            params: {...state.pathParameters, ...state.uri.queryParameters},
          ),
        ),
      );

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/',
    refreshListenable: session,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      // Admin screens: UI gate only. The server refuses non-admins anyway (AC-SEC-02).
      if (loc.startsWith('/me/admin') && !session.isAdmin) return R.s60;
      // Requests can't be reached as a guest (FR-SND-04 v0.6, AC-SND-04b).
      if (loc == R.s17 && !session.signedIn) return R.s16;
      return null;
    },
    routes: [
      // Landing rule (ARCH §2.2, FS Navigation "Landing tab").
      GoRoute(
        path: '/',
        redirect: (context, state) {
          final link = session.pendingLink;
          if (link != null) return link;
          if (!session.onboardingSeen) return R.s01;
          return session.documentCount > 0 ? R.s10 : R.s30;
        },
      ),
      // E-link: an App Link to useplix.app/r/<slug> opens S32 in Explore (FR-SHR-03, AC-SHR-03).
      GoRoute(
        path: R.shareLink,
        redirect: (context, state) => '/explore/r/slug:${state.pathParameters['slug']}',
      ),

      // ---- Nav hidden (PRD §7 v0.6) ----
      task(R.s01, 'S01', 'Splash'),
      task(R.s02, 'S02', 'What are you studying?'),
      task(R.s03, 'S03', 'What are you looking for?'),
      task(R.s04, 'S04', 'Which university?'),
      sheet(R.s05, 'S05', 'Sign in'), // listed as nav-hidden; it's a sheet over everything
      task(R.s06, 'S06', 'Create your Tag'),
      task(R.s13, 'S13', 'Edit pages'),
      task(R.s20, 'S20', 'Scanner'), // ML Kit system UI; Plix doesn't draw it (FS S20)
      task(R.s33, 'S33', 'Viewer'),
      task(R.s63, 'S63', 'Delete account'),
      task(R.t4, 'T4', 'Top 10 this month'),

      // ---- Sheets and pushed task surfaces over the shell ----
      sheet(R.s21, 'S21', 'Save'),
      task(R.s22, 'S22', 'Import'),
      sheet(R.s34, 'S34', 'Report'),
      sheet(R.s40, 'S40', 'Publish to community', fullHeight: true),
      task(R.s41, 'S41', 'Published'),
      sheet(R.s42, 'S42', 'Send to a handle', fullHeight: true),

      // ---- The four tabs ----
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => PlixShell(
          shell: navigationShell,
          session: session,
          topScreenId: state.topRoute?.name,
          docId: state.pathParameters['docId'],
        ),
        branches: [
          StatefulShellBranch(routes: [
            screen(R.s10, 'S10', 'Library', routes: [
              // Child paths are relative to /library.
              screen('folder/:folderId', 'S11', 'Folder'),
              screen('doc/:docId', 'S12', 'Document'),
              screen('saved', 'S14', 'Saved'),
              screen('downloads', 'S15', 'Downloads'),
              screen('shared', 'S16', 'Shared with me', routes: [
                screen('requests', 'S17', 'Requests'),
              ]),
            ]),
          ]),
          StatefulShellBranch(routes: [
            screen(R.s30, 'S30', 'Explore', routes: [
              screen('results', 'S31', 'Results'),
              screen('r/:resourceId', 'S32', 'Resource'),
              screen('profile/:profileId', 'S61', 'Profile'),
            ]),
          ]),
          StatefulShellBranch(routes: [
            screen(R.s50, 'S50', 'Top contributors', routes: [
              screen('how-points-work', 'S51', 'How points work'),
              screen('profile/:profileId', 'S61-leaderboard', 'Profile'),
            ]),
          ]),
          StatefulShellBranch(routes: [
            screen(R.s60, 'S60', 'Me', routes: [
              screen('settings', 'S62', 'Settings'),
              screen('profile/:profileId', 'S61-me', 'Profile'),
              screen('admin/review', 'A01', 'Review queue'),
              screen('admin/reports', 'A02', 'Reports and takedowns'),
              screen('admin/points', 'A03', 'Points audit'),
              screen('admin/catalogue', 'A04', 'Catalogue'),
            ]),
          ]),
        ],
      ),
    ],
  );
}

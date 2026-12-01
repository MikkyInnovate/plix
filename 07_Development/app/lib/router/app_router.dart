import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/session.dart';
import '../features/admin/a00_review_screen.dart';
import '../features/auth/s05_sign_in_sheet.dart';
import '../features/auth/s06_create_tag_screen.dart';
import '../features/capture/s20_scanner_screen.dart';
import '../features/capture/s21_save_sheet.dart';
import '../features/capture/drive_import_screen.dart';
import '../features/capture/s22_import_screen.dart';
import '../features/explore/s30_explore_screen.dart';
import '../features/explore/s31_results_screen.dart';
import '../features/explore/s32_resource_screen.dart';
import '../features/explore/s33_viewer_screen.dart';
import '../features/explore/s34_report_sheet.dart';
import '../features/leaderboard/s50_leaderboard_screen.dart';
import '../features/leaderboard/s51_how_points_work_screen.dart';
import '../features/leaderboard/t3_helped_moment.dart';
import '../features/library/s10_library_screen.dart';
import '../features/library/s11_folder_screen.dart';
import '../features/library/s12_document_screen.dart';
import '../features/library/s13_edit_pages_screen.dart';
import '../features/library/s17_requests_screen.dart';
import '../features/me/legal_screen.dart';
import '../features/me/s60_me_screen.dart';
import '../features/me/s61_public_profile_screen.dart';
import '../features/me/s62_settings_screen.dart';
import '../features/me/s66_activity_screen.dart';
import '../features/me/s63_delete_account_screen.dart';
import '../features/onboarding/onboarding_frame.dart';
import '../features/onboarding/s01b_intro_screen.dart';
import '../features/onboarding/s02_studying_screen.dart';
import '../features/onboarding/s03_looking_for_screen.dart';
import '../features/onboarding/s04_university_screen.dart';
import '../features/onboarding/s07_welcome_screen.dart';
import '../features/onboarding/s08_level_screen.dart';
import '../features/onboarding/s08b_semester_screen.dart';
import '../features/onboarding/tutorial/tutorial_screen.dart';
import '../features/publish/s40_publish_sheet.dart';
import '../features/publish/s41_published_screen.dart';
import '../features/send/s42_send_sheet.dart';
import '../features/splash/s01_splash_screen.dart';
import '../features/video/focus_player_screen.dart';
import 'routes.dart';
import 'sheet_page.dart';
import 'shell.dart';

/// Router for Plix app architecture:
/// * 4 tab stacks in a StatefulShellRoute aligned with PlixNavTab (Explore, Library, Leaderboard, Me).
/// * Task and full-screen surfaces sit on the root navigator so the liquid glass nav bar is hidden:
///   S01–S06, S13, S20, S33, S63, T4.
/// * Modal sheets (S05, S21, S34, S40, S42) and task overlays (S22, S41) sit over the root navigator.
/// * Landing rule: waiting link/referrer -> 3 questions on first launch -> Explore until 1st document -> Library.
final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter buildRouter(AppSession session) {
  GoRoute screen(
    String path,
    String id,
    Widget Function(BuildContext context, GoRouterState state) builder, {
    List<RouteBase> routes = const [],
  }) =>
      GoRoute(
        path: path,
        name: id,
        builder: builder,
        routes: routes,
      );

  // Nav bar hidden: full screens on the root navigator.
  GoRoute task(
    String path,
    String id,
    Widget Function(BuildContext context, GoRouterState state) builder,
  ) =>
      GoRoute(
        path: path,
        name: id,
        parentNavigatorKey: _rootKey,
        builder: builder,
      );

  // Onboarding questions: the next card comes up from below (Mikky n020). From Me they're ordinary pushes.
  GoRoute question(
    String path,
    String id,
    Widget Function(BuildContext context, GoRouterState state) builder,
  ) =>
      GoRoute(
        path: path,
        name: id,
        parentNavigatorKey: _rootKey,
        pageBuilder: (context, state) => state.uri.queryParameters['edit'] == '1'
            ? MaterialPage<void>(key: state.pageKey, name: id, child: builder(context, state))
            : RisePage<void>(key: state.pageKey, name: id, child: builder(context, state)),
      );

  // Sheets over everything, nav bar included.
  GoRoute sheet(
    String path,
    String id,
    Widget Function(BuildContext context, GoRouterState state) builder, {
    bool fullHeight = false,
  }) =>
      GoRoute(
        path: path,
        name: id,
        parentNavigatorKey: _rootKey,
        pageBuilder: (context, state) => SheetPage<void>(
          key: state.pageKey,
          name: id,
          fullHeight: fullHeight,
          child: builder(context, state),
        ),
      );

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/', // the landing rule below; a deep link the app was opened with replaces it
    refreshListenable: session,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      // Admin screens: UI gate only. Server refuses non-admins anyway.
      if (loc.startsWith('/me/admin') && !session.isAdmin) return R.s60;
      // Requests cannot be reached as a guest.
      if (loc == R.s17 && !session.signedIn) return '${R.s10}?tab=shared';
      // S14, S15 and S16 are the Library's own filters (n050 D): they replace each other, they don't push.
      if (loc == R.s14) return '${R.s10}?tab=bookmarks';
      if (loc == R.s15) return '${R.s10}?tab=downloads';
      if (loc == R.s16) return '${R.s10}?tab=shared';
      return null;
    },
    routes: [
      // Landing rule
      GoRoute(
        path: '/',
        redirect: (context, state) {
          final link = session.takePendingLink();
          if (link != null) return link;
          if (session.needsOnboarding) return R.s01;
          return R.s30; // the app always opens on Explore (Mikky, 2026-12-01: "every time I open it takes me to Library")
        },
      ),
      // E-link: an App Link to useplix.app/r/<slug> opens S32 in Explore
      GoRoute(
        path: R.shareLink,
        redirect: (context, state) => '/explore/r/slug:${state.pathParameters['slug']}',
      ),

      // ---- Nav hidden (Full-screen tasks on root navigator) ----
      task(R.s01, 'S01', (context, state) => S01SplashScreen(session: session)),
      GoRoute(
        path: R.s01b,
        name: 'S01b',
        parentNavigatorKey: _rootKey,
        pageBuilder: (context, state) => FadePage<void>(key: state.pageKey, name: 'S01b', child: S01bIntroScreen(session: session)),
      ),
      question(R.s07, 'S07', (context, state) => S07WelcomeScreen(session: session)),
      GoRoute(
        path: R.tutorial,
        name: 'Tutorial',
        parentNavigatorKey: _rootKey,
        pageBuilder: (context, state) => TutorialRoutePage<void>(key: state.pageKey, name: 'Tutorial', child: const TutorialScreen()),
      ),
      question(
        R.s02,
        'S02',
        (context, state) => S02StudyingScreen(
          session: session,
          isEdit: state.uri.queryParameters['edit'] == '1',
        ),
      ),
      question(
        R.s03,
        'S03',
        (context, state) => S03LookingForScreen(
          session: session,
          isEdit: state.uri.queryParameters['edit'] == '1',
        ),
      ),
      question(
        R.s04,
        'S04',
        (context, state) => S04UniversityScreen(
          session: session,
          isEdit: state.uri.queryParameters['edit'] == '1',
        ),
      ),
      question(
        R.s08,
        'S08',
        (context, state) => S08LevelScreen(
          session: session,
          isEdit: state.uri.queryParameters['edit'] == '1',
        ),
      ),
      question(
        R.s08b,
        'S08b',
        (context, state) => S08bSemesterScreen(
          session: session,
          isEdit: state.uri.queryParameters['edit'] == '1',
        ),
      ),
      sheet(
        R.s05,
        'S05',
        (context, state) {
          final reasonParam = state.uri.queryParameters['reason'];
          final reason = SignInReason.values.firstWhere(
            (r) => r.name == reasonParam,
            orElse: () => SignInReason.publish,
          );
          return S05SignInSheet(session: session, reason: reason);
        },
        // sizes to its content and rises above the keyboard; not capped at 9/16, which made the email form scroll
        fullHeight: true,
      ),
      task(
        R.s06,
        'S06',
        (context, state) => S06CreateTagScreen(
          session: session,
          isEdit: state.uri.queryParameters['edit'] == '1',
        ),
      ),
      task(
        R.s13,
        'S13',
        (context, state) => S13EditPagesScreen(
          session: session,
          docId: state.pathParameters['docId']!,
        ),
      ),
      task(
        R.s20,
        'S20',
        (context, state) => S20ScannerScreen(
          session: session,
          targetDocId: state.uri.queryParameters['target'],
        ),
      ),
      task(
        R.s33,
        'S33',
        (context, state) => S33ViewerScreen(
          session: session,
          kind: state.pathParameters['kind']!,
          id: state.pathParameters['id']!,
          initialPage: int.tryParse(state.uri.queryParameters['page'] ?? '1') ?? 1,
        ),
      ),
      task(R.s63, 'S63', (context, state) => S63DeleteAccountScreen(session: session)),
      task(R.t4, 'T4', (context, state) => T4Top10Screen(session: session)),
      task(R.video, 'VIDEO', (context, state) => FocusPlayerScreen.fromState(state)),

      // ---- Sheets and pushed task surfaces over the shell ----
      sheet(
        R.s21,
        'S21',
        (context, state) => S21SaveSheet(
          session: session,
          pageCount: int.tryParse(state.uri.queryParameters['pages'] ?? '4') ?? 4,
          initialTitle: state.uri.queryParameters['title'],
          initialMb: double.tryParse(state.uri.queryParameters['mb'] ?? '0.46'),
          initialCourse: state.uri.queryParameters['course'],
          initialFolder: state.uri.queryParameters['folder'],
          initialLevel: state.uri.queryParameters['level'],
          targetDocId: state.uri.queryParameters['target'],
          filePath: state.uri.queryParameters['file'],
        ),
        fullHeight: true,
      ),
      sheet(
        R.s22,
        'S22',
        (context, state) => S22ImportScreen(
          session: session,
          targetDocId: state.uri.queryParameters['target'],
        ),
        fullHeight: true, // sized to its content; full-height mode lets the Drive field rise with the keyboard
      ),
      task(R.driveImport, 'DRIVE', (context, state) => DriveImportScreen.fromState(session, state)),
      sheet(
        R.s34,
        'S34',
        (context, state) => S34ReportSheet(
          session: session,
          resourceId: state.pathParameters['resourceId']!,
        ),
        fullHeight: true,
      ),
      sheet(
        R.s40,
        'S40',
        (context, state) => S40PublishSheet(
          session: session,
          docId: state.pathParameters['docId']!,
        ),
        fullHeight: true,
      ),
      sheet(
        R.s41,
        'S41',
        (context, state) => S41PublishedScreen(
          session: session,
          resourceId: state.pathParameters['resourceId']!,
        ),
        fullHeight: true,
      ),
      sheet(
        R.s42,
        'S42',
        (context, state) => S42SendSheet(
          session: session,
          docId: state.uri.queryParameters['doc'],
          resourceId: state.uri.queryParameters['resource'],
        ),
        fullHeight: true,
      ),

      // ---- The four tabs (order matches PlixNavTab: 0: explore, 1: library, 2: leaderboard, 3: me) ----
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => PlixShell(
          shell: navigationShell,
          session: session,
          topScreenId: state.topRoute?.name,
          docId: state.pathParameters['docId'],
        ),
        branches: [
          // Branch 0: Explore (PlixNavTab.explore)
          StatefulShellBranch(routes: [
            screen(
              R.s30,
              'S30',
              (context, state) => S30ExploreScreen(session: session),
              routes: [
                screen(
                  'results',
                  'S31',
                  (context, state) => S31ResultsScreen(
                    session: session,
                    initialQuery: state.uri.queryParameters['q'] ?? '',
                  ),
                ),
                screen(
                  'r/:resourceId',
                  'S32',
                  (context, state) => S32ResourceScreen(
                    session: session,
                    resourceId: state.pathParameters['resourceId']!,
                  ),
                ),
                screen(
                  'profile/:profileId',
                  'S61',
                  (context, state) => S61PublicProfileScreen(
                    session: session,
                    profileId: state.pathParameters['profileId']!,
                  ),
                ),
              ],
            ),
          ]),

          // Branch 1: Library (PlixNavTab.library)
          StatefulShellBranch(routes: [
            screen(
              R.s10,
              'S10',
              (context, state) => S10LibraryScreen(
                session: session,
                initialTab: switch (state.uri.queryParameters['tab']) {
                  'shared' => 1,
                  'bookmarks' => 2,
                  'downloads' => 3,
                  _ => 0,
                },
              ),
              routes: [
                screen(
                  'folder/:folderId',
                  'S11',
                  (context, state) => S11FolderScreen(
                    session: session,
                    folderId: state.pathParameters['folderId']!,
                  ),
                ),
                screen(
                  'doc/:docId',
                  'S12',
                  (context, state) => S12DocumentScreen(
                    session: session,
                    docId: state.pathParameters['docId']!,
                  ),
                ),
                screen(
                  'saved',
                  'S14',
                  (context, state) => const SizedBox.shrink(), // redirected to S10's filter
                ),
                screen(
                  'downloads',
                  'S15',
                  (context, state) => const SizedBox.shrink(), // redirected to S10's filter
                ),
                screen(
                  'shared',
                  'S16',
                  (context, state) => const SizedBox.shrink(), // redirected to S10's filter
                ),
                screen(
                  'shared/requests',
                  'S17',
                  (context, state) => S17RequestsScreen(session: session),
                ),
                screen(
                  'deleted',
                  'S67-library',
                  (context, state) => S67RecentlyDeletedScreen(session: session),
                ),
              ],
            ),
          ]),

          // Branch 2: Leaderboard (PlixNavTab.leaderboard)
          StatefulShellBranch(routes: [
            screen(
              R.s50,
              'S50',
              (context, state) => S50LeaderboardScreen(session: session),
              routes: [
                screen(
                  'how-points-work',
                  'S51',
                  (context, state) => const S51HowPointsWorkScreen(),
                ),
                screen(
                  'profile/:profileId',
                  'S61-leaderboard',
                  (context, state) => S61PublicProfileScreen(
                    session: session,
                    profileId: state.pathParameters['profileId']!,
                  ),
                ),
              ],
            ),
          ]),

          // Branch 3: Me (PlixNavTab.me)
          StatefulShellBranch(routes: [
            screen(
              R.s60,
              'S60',
              (context, state) => S60MeScreen(session: session),
              routes: [
                screen(
                  'settings',
                  'S62',
                  (context, state) => S62SettingsScreen(session: session),
                  routes: [
                    if (plixLegalLive) ...[
                      screen('privacy', 'S64', (context, state) => const LegalScreen.privacy()),
                      screen('terms', 'S65', (context, state) => const LegalScreen.terms()),
                    ],
                  ],
                ),
                screen(
                  'activity',
                  'S66',
                  (context, state) => S66ActivityScreen(session: session),
                  routes: [
                    screen('deleted', 'S67', (context, state) => S67RecentlyDeletedScreen(session: session)),
                  ],
                ),
                screen(
                  'profile/:profileId',
                  'S61-me',
                  (context, state) => S61PublicProfileScreen(
                    session: session,
                    profileId: state.pathParameters['profileId']!,
                  ),
                ),
                screen(
                  'admin',
                  'A00',
                  (context, state) => A00ReviewScreen(session: session),
                  routes: [
                    screen(
                      'review',
                      'A01',
                      (context, state) => A01ReviewQueueScreen(session: session),
                    ),
                    screen(
                      'reports',
                      'A02',
                      (context, state) => A00ReviewScreen(session: session),
                    ),
                    screen(
                      'points',
                      'A03',
                      (context, state) => A00ReviewScreen(session: session),
                    ),
                    screen(
                      'catalogue',
                      'A04',
                      (context, state) => A00ReviewScreen(session: session),
                    ),
                  ],
                ),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
}

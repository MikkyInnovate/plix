/// Every routed screen, with its PRD / App_Architecture ID.
/// Paths are the deep-link contract; names are the screen IDs, so the shell
/// can decide nav-bar and Scan visibility from the top route's name.
///
/// Not routes (shown from feature code over the current screen): the menus,
/// dialogs and toasts S10-folder, S11-dialogs, S12-add, S12-more, S12-move,
/// S32-share, S62-icon, SYS-perm, T1, T2, T3, ICON, S43 (ARCH §4 surfaces).
abstract final class R {
  // ---- Root navigator: the nav bar is hidden (PRD §7 v0.6 nav rules) ----
  static const s01 = '/splash'; // S01 Splash
  static const s01b = '/onboarding/intro'; // S01b Intro (first run)
  static const s07 = '/welcome'; // S07 Welcome unboxing (first run, once)
  static const tutorial = '/tutorial'; // How Plix works: the sign-up tutorial (after S07's setting-up, once; Settings replays it)
  static const s02 = '/onboarding/studying'; // S02 Q1 (?edit=1 from Me)
  static const s03 = '/onboarding/looking-for'; // S03 Q2
  static const s04 = '/onboarding/university'; // S04 Q3
  static const s08 = '/onboarding/level'; // S08 What level are you? (?edit=1)
  static const s08b = '/onboarding/semester'; // S08b Which semester? (?edit=1)
  static const s05 = '/sign-in'; // S05 sheet (?reason=publish|backup|report|send)
  static const s06 = '/tag'; // S06 Create your Tag (?edit=1)
  static const s13 = '/edit-pages/:docId'; // S13 Edit pages
  static const s20 = '/scan'; // S20 Scanner (?target=<docId>, app shortcuts E-scan / E-addpages)
  static const s21 = '/save'; // S21 Save sheet
  static const s22 = '/import'; // S22 Import (share intent E-sharein lands here)
  static const driveImport = '/import/drive'; // From Google Drive (?url=<pasted link>&target=<docId>&sub=1 for a subfolder)
  static const s33 = '/viewer/:kind/:id'; // S33 Viewer (kind = doc | resource)
  static const s34 = '/report/:resourceId'; // S34 Report sheet
  static const s40 = '/publish/:docId'; // S40 Publish (full-height sheet, ARCH G6)
  static const s41 = '/published/:resourceId'; // S41 Published (opens with T2 or ICON)
  static const s42 = '/send'; // S42 Send sheet (?doc= or ?resource=)
  static const s63 = '/delete-account'; // S63 Delete account
  static const t4 = '/moment/top10'; // T4 full screen
  static const video = '/video'; // Study videos: focus player (?v=<YouTube id>&t=<start seconds>&title=)

  // ---- Library tab (S12 always opens here: PRD §7 v0.6) ----
  static const s10 = '/library'; // S10 Documents
  static const s11 = '/library/folder/:folderId'; // S11 Folder
  static const s12 = '/library/doc/:docId'; // S12 Document
  static const s14 = '/library/saved'; // S14 Saved (a Library tab)
  static const s15 = '/library/downloads'; // S15 Downloads (a Library tab)
  static const s16 = '/library/shared'; // S16 Shared with me (a Library tab)
  static const s17 = '/library/shared/requests'; // S17 Requests (members only, FR-SND-04)

  // ---- Explore tab ----
  static const s30 = '/explore'; // S30 Explore home
  static const s31 = '/explore/results'; // S31 Results (?q=…)
  static const s32 = '/explore/r/:resourceId'; // S32 Resource detail
  static const s61Explore = '/explore/profile/:profileId'; // S61 from an uploader Tag (FR-EXP-07)

  // ---- Leaderboard tab ----
  static const s50 = '/leaderboard'; // S50 "Top contributors"
  static const s51 = '/leaderboard/how-points-work'; // S51
  static const s61Leaderboard = '/leaderboard/profile/:profileId'; // S61 from a row (FR-LDB-01)

  // ---- Me tab ----
  static const s60 = '/me'; // S60 Me
  static const s62 = '/me/settings'; // S62 Settings
  static const s66 = '/me/activity'; // S66 Activity (local history of the student's actions)
  static const s67 = '/me/activity/deleted'; // S67 Recently deleted (30 days)
  static const s67Library = '/library/deleted'; // S67 from the bottom of the Library's Documents
  static const s64 = '/me/settings/privacy'; // S64 Privacy (off: plixLegalLive)
  static const s65 = '/me/settings/terms'; // S65 Terms (off: plixLegalLive)
  static const s61Me = '/me/profile/:profileId'; // S61
  static const a00 = '/me/admin'; // A00 Admin menu
  static const a01 = '/me/admin/review'; // A01 Review queue (admins)
  static const a02 = '/me/admin/reports'; // A02 Reports + takedowns + People
  static const a03 = '/me/admin/points'; // A03 Points audit
  static const a04 = '/me/admin/catalogue'; // A04 Catalogue

  // ---- Ways in ----
  static const shareLink = '/r/:slug'; // E-link: useplix.app/r/<slug> → S32 (FR-SHR-03)
}

/// Screen IDs where the floating Scan button shows (PRD §7 v0.6;
/// FS Navigation). S12 shows it as "Add pages". Hidden on S17, S31, S32,
/// Leaderboard and Me, and while a toast shows (feature code handles toasts).
const scanVisibleOn = {'S10', 'S11', 'S12', 'S14', 'S15', 'S16', 'S30'};
const addPagesOn = {'S12'};

# Plix: App architecture

**v0.1 · 2026-11-04 · Phase 05 Step 3 · Product Designer · waiting on Mikky's gate.**
**Sources:** PRD v0.5 (`02_PRD/`), the Flow Lab (`02_PRD/flows/`, 39 screens, 21 flows), `flows/navigation.html` (nav option B), `04_UI_Research/Selected_References.md`, design system v0.1.1 (`03_Brand_Identity/shared/design-system/`), `05b_Illustration/inventory.md` and `svg/`, `07_Development/Technical_Feasibility.md` with the PM defaults (Decision_Log 2026-11-04).
**Interactive map:** `navigation-map.html` (same data, click a screen for its details).
**Regenerate:** the tables marked *generated* come from `_src/architecture-data.mjs`. Edit that file, then run `node 05_Design_System/_src/build-architecture.mjs`. It fails on a dangling link, a missing PRD screen, an unknown component or a missing illustration file.

> **Scope:** nothing here adds a feature. Every screen is from PRD v0.5. The extra IDs (`S12-more`, `T1`, `SYS-perm`…) name sheets, menus, dialogs, toasts and moments the PRD already describes inside a screen, so Phase 06 can design and name them. Function names are **proposed** architecture names for Phase 07. Anything **assumed** is marked.

---

## 1. At a glance

| | |
|---|---|
| Screens | **39 PRD IDs**: 32 app (S01–S63), 4 admin (A01–A04), 3 web (W01–W03) |
| Surfaces inside screens | 13 menus, dialogs, toasts, moments and the notification ask that the PRD describes inside screens, plus the Scan button and 3 Android hand-offs (63 map nodes in all) |
| Ways in | 7: cold launch, 2 home-screen shortcuts, share link, install referrer, push, "Share to Plix" |
| Navigation | 4 tabs (**Library · Explore · Leaderboard · Me**) + a floating **Scan** button. Me shows the person's Tag once signed in |
| Sign-in | One gate (S05) for publish, back up, report and send. Everything else works as a guest |
| New components needed | 22 requests (CR-01, CR-02, CR-04 to CR-23) in `03_Brand_Identity/shared/TOKEN-REQUESTS.md`. CR-03 segmented control was already open |

## 2. Navigation model

### 2.1 Tabs and stacks
| Tab | Root | Pushed screens | Over the screen (sheets, menus, toasts) | Scan button | Nav marker |
|---|---|---|---|---|---|
| **Library** | S10 Documents | S11 Folder · S12 Document · S13 Edit pages · S14 Saved · S15 Downloads · S16 Shared with me → S17 Requests · S33 Viewer | S10-folder · S11-dialogs · S12-add · S12-more · S12-move · T1 · S21 · S40 · S41 · S42 · S43 | Shown. "Add pages" on S12 | Count badge for new received items |
| **Explore** | S30 Explore home | S31 Results · S32 Resource · S33 Viewer · S61 Public profile | S32-share · S34 · S42 · S43 | Shown on S30 | — |
| **Leaderboard** | S50 Top contributors | S51 How points work · S61 Public profile | T3 · T4 | Hidden | — |
| **Me** | S60 Me | S06 (edit) · S02–S04 (edit) · S61 · S62 Settings · S63 Delete account · A01–A04 (admins) | S62-icon · ICON | Hidden | Dot when a publication changes status. Signed in: the person's own Tag replaces the icon |
| **Scan** (floating, not a tab) | FAB | S20 Scanner → S21 Save sheet → S12 | T1 | — | — |

S14, S15 and S16 are tabs *inside* Library (Documents · Shared with me · Saved · Downloads), not separate destinations.

### 2.2 Rules
| Rule | Behaviour | Source |
|---|---|---|
| Landing | A waiting link or referrer first → the 3 questions on first launch → Explore until the person has 1 document → Library after | PRD §7, F15 |
| Back | Close the sheet → pop the stack → go to the landing tab → exit | Feature spec |
| Re-tap a tab | Scrolls to the top | navigation.html |
| Which stack | **Proposed:** a screen opens in the stack of the tab you're on. Two exceptions: S12 always opens in the Library stack (saving a scan from Explore switches to Library, Back goes to S10), and links and pushes open in the tab that owns the target (S32 → Explore, S16/S17 → Library, S60 → Me) | Decided here (small) |
| Nav bar | **Proposed:** shown on tab roots and the screens pushed from them. Hidden on task and full-screen surfaces: S01–S06, S13, S20, S33, S63, T4. Sheets sit over it | Decided here (small) |
| Scan button | On Library and Explore, "Add pages" on S12. Shrinks on scroll down, grows on scroll up. Hidden on Leaderboard and Me and while a toast shows. Opens the scanner directly. **Proposed** for the unspecified screens: shown on S11, S14, S15, S16 (Library lists); hidden on S17, S31, S32 (S31's empty state has its own Scan) | PRD §7 + decided here |
| Sign-in gate | Publish, back up, report, send → S05 with the matching reason → Google → S06 (new member) → notification ask → back to the action, which carries on | FR-ONB-06, AC-ONB-06 |
| Offline | Thin banner. Every tab opens. Network-only actions explain themselves. Publish queues, Send waits | Feature spec, H3 |
| Sync (members) | Per row: synced (no icon) · waiting (clock) · failed (warning, tap to retry) | Feature spec |
| Motion | Tab switch 300 ms. Sheets 400 in / 200 out. No entrance animation on content. Remove animations → 150 ms cross-fade | Design system |

### 2.3 Ways in (deep links)
| Way in | Trigger | Lands on | Guest | Member | Built with |
|---|---|---|---|---|---|
| Cold launch | Tap the icon | S01 → the landing rule | Explore (or the questions) | Library once they have a document | drift (document count) |
| Shortcut "Scan" | Long-press the icon | S20 → S21 | Same | Same | Static `shortcuts.xml` |
| Shortcut "Add pages to &lt;last document&gt;" | Long-press the icon | S20 → S21 with the target fixed → S12 | Same | Same | Dynamic shortcut (`quick_actions`). Hidden until a document exists (assumed) |
| Share link `https://<domain>/r/<slug>` | Tap a link in WhatsApp | Installed: S32 (App Link). Not installed: W01 | Same | Same | App Links + `assetlinks.json` on Vercel. Domain TBD (PRD §15) |
| Install from a link | W01 → Play → install → first launch | S32, questions skipped (offered later on S30) | Same | Same | Play Install Referrer, read once |
| Push | Tap a notification | S16 · S17 · S60 · T3 · T4 · ICON | None (guests have no push token) | After the notification ask | FCM, `notify` function (proposed) |
| Share to Plix | Android share sheet from WhatsApp or Files | S22 → S21 | Same | Same | Share intent |

### 2.4 Guest vs member paths
| Action | Guest | Member |
|---|---|---|
| Explore, search, preview, download | Yes, no account (AC-ONB-01) | Yes |
| Save a resource | On the device (S14) | Across devices |
| Scan, import, add pages, organise, export | Yes, on the device | Yes, plus background backup (Wi-Fi-only option) |
| Back up | S10 card after the 3rd document → S05 "back up" | Automatic |
| Publish | S12 → S05 → Google → S06 → notification ask → S40 | S12 → S40 |
| Send | S12 or S32 → S05 → … → S42 | S42 |
| Receive files | Not possible: only members receive (FR-SND-08). S16 guest state is a gap | S16, S17 |
| Report | S32 ⋯ → S05 → … → S34 | S34 |
| Leaderboard | Guest card → Library ("You join by publishing") | Pinned "You" row |
| Me | Outline Me icon. S60 guest card, interests, settings | Own Tag on the tab. S60 profile and publications |
| Admin | — | Admin role only: S60 Review row → A01–A04 |

## 3. Feature groupings
*Generated.*
<!-- gen:groups -->

| Feature group | FR family | Screens and surfaces |
|---|---|---|
| First run and identity | FR-ONB | S01, S02, S03, S04, S05, S06, SYS-perm, SYS-google |
| Notebook: library and capture | FR-DOC | S10, S10-folder, S11, S11-dialogs, S12, S12-add, S12-more, T1, S12-move, S13, FAB, S20, S21, S22, E-scan, E-addpages, E-sharein |
| Community library: explore and keep | FR-EXP | S30, S31, S32, S33, S14, S15 |
| Publish | FR-PUB | S40, S41, T2 |
| Send to a handle | FR-SND | S42, S43, S16, S17 |
| Recognition: leaderboard, profiles, earned icons | FR-LDB, FR-PRF | S50, S51, T3, T4, S61, ICON, S62-icon |
| Account and settings | FR-PRF-02, FR-ONB-09 | S60, S62, S63, W03 |
| Sharing and links | FR-SHR | S32-share, E-link, E-referrer, W01, SYS-share, SYS-play |
| Trust and moderation | FR-MOD | S34, A01, A02, A03, A04, W02 |
| Notifications | FR-SND-06, FR-PUB-08, FR-LDB-07 | E-push, SYS-perm |

<!-- /gen:groups -->

## 4. Screen inventory
*Generated.* Every PRD screen (S, A, W) plus the surfaces that open over them. "Entry points" lists every screen that leads here, with the trigger. Components marked `CR-xx` aren't in the design system yet. Illustration IDs are files in `05b_Illustration/svg/` (light + `-dark`).
<!-- gen:inventory -->

### Ways in
Cold start, home-screen shortcuts, links, pushes and the Android share sheet.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **E-launch** | Cold launch | Way in · Everyone | Picks the first screen (F15): a waiting link or referrer wins, then the 3 questions on first launch, then Explore until the person has a document, then Library. | — | First launch: S01 → S02<br>No documents: Explore<br>Has a document: Library<br>Link or referrer waiting: S32 | — | none |
| **E-scan** | Shortcut: Scan | Way in · Everyone | Static long-press shortcut on the Plix icon. One tap from the home screen to the scanner. | — | Works before first run<br>Label ≤ 10 characters | — | none |
| **E-addpages** | Shortcut: Add pages to &lt;last document&gt; | Way in · Everyone | Dynamic shortcut that follows the last edited document. The save sheet opens with that target fixed. | — | Hidden until a document exists (Flow Lab, assumed)<br>Title cut to fit 25 characters<br>Renamed document updates the label | — | none |
| **E-link** | Share link /r/&lt;slug&gt; | Way in · Everyone | Someone taps a Plix link in WhatsApp. Installed: Android App Link opens S32. Not installed: the web preview. | SYS-share (A friend taps the link) | Installed + verified: opens S32, no chooser<br>Not installed: W01<br>Resource removed: "No longer available" | — | none |
| **E-referrer** | First launch after a shared link | Way in · Everyone | Play Install Referrer is read once on first launch and opens the shared resource. The 3 questions are skipped and offered later as a card on Explore. | SYS-play (Install, then first launch) | Referrer found: S32<br>No referrer (sideloaded): normal first run | — | none |
| **E-push** | Push notification | Way in · Members | Only things that concern the person: a file sent to them, a publication status change, a resource earning its point, a top 10 month, an earned icon. Never reminders. | — | "@tolu sent you a file"<br>"@tolu wants to send you a file"<br>"Your MTH 101 notes are live" / "One fix needed…"<br>"Your MTH 101 notes helped 5 students 🎉"<br>"You're in this month's top 10"<br>"You earned the {icon} icon" | — | none |
| **E-sharein** | Share to Plix | Way in · Everyone | A PDF or image shared from WhatsApp or Files through the Android share sheet. | — | — | — | none |

### First run and sign-in
The 3 skippable questions, and the one sign-in interrupt.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **S01** | Splash | Screen · Everyone | Logo only, under 1 s (Android 12+ splash API). Then the landing rule. | E-launch (Every cold start) | — | — | none |
| **S02** | Q1 What are you studying? | Screen · Everyone | Pick 1–3 subjects. Shapes "For you". Skippable. | S01 (First launch)<br>S30 (Finish your picks (card))<br>S60 (Edit interests) | Default (1 of 3)<br>Search, no match<br>Edit mode from Me | Search bar (CR-06), Chip, Button | `s02-studying` |
| **S03** | Q2 What are you looking for? | Screen · Everyone | Pick any of the 4 resource types. Skippable. | S02 (Continue or Skip) | Default (2 of 3)<br>Edit mode from Me | Chip, Button | `s03-looking-for` |
| **S04** | Q3 Which university? | Screen · Everyone | Optional. Used to rank results, never to limit them. "Not listed" keeps the typed name for the catalogue. | S03 (Continue or Skip) | Default (3 of 3)<br>No match: "Not listed"<br>Edit mode from Me | Search bar (CR-06), List row (CR-04), Button | `s04-university` |
| **S05** | Sign-in sheet | Sheet · Guests only | The only sign-in interrupt. The reason line names the action (publish, back up, report, send). Afterwards the person is back where they were and the action carries on. | S10 (Back up (guest card))<br>S60 (Sign in (guest card)) | Reason: Publish<br>Reason: Back up<br>Reason: Report<br>Reason: Send<br>Cancelled or failed: stay, inline error, nothing lost | Bottom sheet, Button, Empty and error state (CR-12) | `s05-reason-publish` `s05-reason-backup` `s05-reason-report` `s05-reason-send` |
| **S06** | Create your Tag | Screen · Members | Handle (suggested, checked live), emoji and colour, with a live Tag preview. Name and email are never shown. | S60 (Edit Tag)<br>SYS-google (New member) | Default<br>Handle taken: 3 suggestions within 1 s<br>Edit mode from Me (Save) | App bar (CR-01), Text field, Tag maker (emoji + colour) (CR-17), Tag avatar, Tag chip, Button | `s06-tag-peel` `s06-tag-edit` |
| **SYS-perm** | Notification ask | Sheet · Members | Plix pre-permission ask, then the Android 13 dialog. First ask: on S41 In review / Live ("We'll tell you when it's live"), taking over the S41 sheet, never at cold start or right after the Tag (Decision_Log 2026-11-06). Second chance: the S16 inline prompt; the system dialog only follows an accept. | S16 (Inline prompt: Allow (second chance))<br>S41 (In review or Live: first notification ask) | "Get told when someone sends you a file or your notes help people"<br>Allow · Not now<br>Denied: Library badge and Me dot still work | Bottom sheet, Button | `not-permission` `not-permission-again` |

### Library
Your own space: Documents, Shared with me, Saved, Downloads.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **S10** | Library · Documents | Screen · Everyone | Folders row, then documents with first-page thumbnail, pages, size, updated time and sync state. The landing tab once you have a document. | S01 (Has documents)<br>SYS-perm (Resume: back up)<br>S11-dialogs (Folder deleted)<br>S12-more (Deleted)<br>S50 (Guest: Go to Library) | Empty: "Scan your first class" + Scan, Import PDF<br>Populated<br>Loading skeleton<br>Offline banner<br>Guest: backup card after the 3rd document<br>After sign-in: guest notes kept, offered for backup<br>Row sync: synced · waiting · failed (tap to retry)<br>Library badge for new received items | App bar (CR-01), Tabs (CR-02), Search bar (CR-06), Chip, List row (CR-04), Banner and prompt card (CR-11), Empty and error state (CR-12), Nav badge and dot (CR-13), Skeleton, Scan button, Nav bar | `s10-empty-library` `s10-backup-offer` |
| **S10-folder** | New folder | Dialog · Everyone | Name a folder. One level of folders only. | S10 (New folder) | — | Dialog (CR-07), Text field, Button | none |
| **S11** | Folder | Screen · Everyone | The documents inside one folder. Rename or delete the folder. | S10 (Open a folder)<br>S10-folder (Create)<br>S12-more (Move to folder) | Empty: "Move documents here."<br>Populated | App bar (CR-01), List row (CR-04), Menu and dropdown (CR-08), Empty and error state (CR-12), Scan button, Nav bar | `s11-empty-folder` |
| **S11-dialogs** | Rename / delete folder | Dialog · Everyone | Rename the folder, or delete it. | S11 (Rename or delete) | — | Dialog (CR-07), Text field, Button | none |
| **S12** | Document | Screen · Everyone | One document, many sessions. Pages grouped by quiet session dividers ("Tue 9:00"). Add pages, edit, publish, send, export. | S10 (Open a document)<br>S11 (Open a document)<br>T1 (Undo)<br>S12-move (Pages moved)<br>S13 (Done)<br>S16 (Save to my Library)<br>S21 (Save) | Default with session dividers<br>Just added: new pages tinted 1.5 s + T1 snackbar<br>Large document loads in pages<br>Published badge (snapshot version)<br>Offline: Send disabled with the reason, Publish queues<br>Sync waiting or failed | App bar (CR-01), Page grid and session divider (CR-15), Scan button, Menu and dropdown (CR-08), Button, Status, Snackbar | `s12-first-document` |
| **S12-add** | Add pages: Scan or Import | Menu · Everyone | The Add pages button on S12 offers Scan or Import. New pages always go at the end. | S12 (Add pages) | — | Menu and dropdown (CR-08) | none |
| **S12-more** | Document menu and dialogs | Menu · Everyone | Rename, Move to folder, Subject, Export, Share file, Delete. Each edit is a small dialog. | S12 (More (⋯)) | Delete: "A published version stays public until you make it private." | Menu and dropdown (CR-08), Dialog (CR-07), Text field, Button | none |
| **T1** | Pages added (tier 1, micro) | Toast · Everyone | "Added 4 pages to MTH 101 notes · Undo · Move…" over S12 while the new pages are tinted. Light haptic. No emoji. | S21 (Pages added) | Undo: the document goes back exactly as it was<br>Move…: only the new pages move | Snackbar | `t1-pages-added` |
| **S12-move** | Move the new pages to… | Dialog · Everyone | Pick another document. Only the just-added pages move, in one step, nothing lost. | T1 (Move…) | — | Dialog (CR-07), List row (CR-04) | none |
| **S13** | Edit pages | Screen · Everyone | Grid of pages: drag to reorder, rotate, delete with an undo snackbar. | S12 (Edit pages) | Grid<br>Dragging (dragged page uses the sticker shadow)<br>Deleted: undo snackbar | App bar (CR-01), Page grid and session divider (CR-15), Snackbar, Button | none |
| **S16** | Library · Shared with me | Screen · Members | A Requests row at the top, then received items: sender Tag, title, note, pages, size, time. Save to my Library. | E-push (Sent you a file)<br>S10 (Shared with me tab)<br>S17 (Accept) | Empty: "Files your friends send you land here."<br>Requests row hidden when there are none<br>Second-chance notification ask: inline prompt (Allow · Not now); the system dialog only after Allow<br>Reference removed: "No longer available"<br>Guest: not specified (gap) | Tabs (CR-02), List row (CR-04), Tag chip, Button, Nav badge and dot (CR-13), Empty and error state (CR-12) | `s16-empty-shared` `s16-requests-row` `toast-saved-library` |
| **S17** | Requests | Screen · Members | First-time senders wait here: sender, first-page preview, title, size. Accept, Decline, or ⋯ Block / Report. | E-push (Wants to send you a file)<br>S16 (Requests) | Incoming request<br>Accepted: moves to Shared with me, sender becomes accepted<br>Declined: silent<br>Blocked: future sends fail quietly | App bar (CR-01), Request card (CR-22), Button, Menu and dropdown (CR-08) | `s17-request` |
| **S14** | Library · Saved | Screen · Everyone | Bookmarked resources. On the device for guests, across devices for members. | S10 (Saved tab)<br>S32 (Save) | Empty: "Save resources from Explore."<br>Row after a takedown: "No longer available" | Tabs (CR-02), List row (CR-04), Empty and error state (CR-12) | `s14-empty-saved` `s14-removed-row` |
| **S15** | Library · Downloads | Screen · Everyone | Offline copies, the storage they use, delete. | S10 (Downloads tab) | Empty: "Downloads you make show up here, ready offline."<br>Populated with storage meter | Tabs (CR-02), List row (CR-04), Progress and storage meter (CR-14), Empty and error state (CR-12) | `s15-empty-downloads` |

### Scan
Opens the scanner straight away. Long-press the app icon for shortcuts.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **FAB** | Scan button | Control · Everyone | Extended floating button "Scan" on Library and Explore, "Add pages" on S12. Shrinks to an icon on scroll down, grows back on scroll up. Hidden on Leaderboard and Me and while a toast shows. Opens the scanner straight away, no menu. | S10 (Scan button)<br>S30 (Scan button) | Extended<br>Collapsed (scrolling down)<br>Add pages (S12)<br>Hidden | Scan button | none |
| **S20** | Scanner | System UI · Everyone | The ML Kit Document Scanner (system UI): auto-capture, crop, filters. Plix doesn't draw it. | E-scan (Opens the scanner)<br>E-addpages (Scanner, target fixed)<br>S12-add (Scan)<br>FAB (Opens the scanner)<br>S31 (Scan (no results)) | Cancel: back, nothing saved<br>First run: module downloads<br>Play services missing or under 1.7 GB RAM: fallback scanner, or Import<br>Fallback scanner: camera ask, camera denied | — | `s20-no-scanner` `s20-camera-ask` `s20-camera-denied` |
| **S21** | Save sheet | Sheet · Everyone | Where the pages go. The target document shows large with the last 3 documents as chips. Add to it (default) or start a new one. Folder, subject, Standard or Text mode. | S20 (Pages captured)<br>S22 (File checked) | Add to most recent (preselected)<br>Switch target with a chip<br>New document with a suggested title<br>Target fixed (shortcut or S12)<br>Storage full: error, nothing lost<br>Over 300 pages | Bottom sheet, Radio and checkbox (CR-09), Chip, Menu and dropdown (CR-08), Page grid and session divider (CR-15), Button | `s21-storage-full` |
| **S22** | Import | System UI · Everyone | Android file picker or a share intent. The file is checked, then the save sheet opens (add to existing or new). | E-sharein (Share to Plix)<br>S10 (Import PDF (empty state))<br>S12-add (Import PDF or images)<br>S20 (No scanner: import instead)<br>S31 (Import (no results)) | Unsupported or corrupt: "We can't open that file. Try another."<br>Too big: "That file is over 50 MB."<br>Password-protected: refused kindly<br>300-page cap | Empty and error state (CR-12) | `s22-too-big` `s22-password` `s22-corrupt` |

### Explore
The community library. Landing tab until you have a document.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **S30** | Explore home | Screen · Everyone | Search, then the Fresher shelf, For you, Popular this week, New. No account needed. | S01 (No documents yet)<br>S04 (Continue, Skip or Not listed)<br>S63 (Deleted: back as a guest (assumed)) | Cached shelves first, then fresh<br>Loading skeleton<br>Offline: cached shelves + banner<br>Search offline: "Connect to the internet to search Explore."<br>Finish-questions card if skipped (or arrived by link) | App bar (CR-01), Search bar (CR-06), Shelf (CR-16), Resource card, Banner and prompt card (CR-11), Skeleton, Scan button, Nav bar | `s30-fresher-shelf` `s30-finish-picks` `s30-offline-banner` `s30-offline` `res-card-fresher` |
| **S31** | Results | Screen · Everyone | Rows with type, title, course code, subject, university, pages, size and uploader. Filters: type, subject, university, level, year. | S30 (Search) | Results<br>No results: "Nobody has shared this yet. Be the first." + Scan, Import<br>Loading<br>Offline | Search bar (CR-06), Chip, Menu and dropdown (CR-08), List row (CR-04), Tag chip, Empty and error state (CR-12) | `s31-no-results` |
| **S32** | Resource detail | Screen · Everyone | 3-page preview, metadata, licence for textbooks, uploader Tag, downloads, date. Download (size shown), Save, Share, Report. | E-link (Installed: App Link)<br>E-referrer (Opens the shared resource)<br>S01 (Link waiting)<br>S14 (Open a saved resource)<br>S30 (Open a resource)<br>S31 (Open a result)<br>S34 (Thanks)<br>S60 (Open a publication (assumed))<br>S61 (Open a resource)<br>S40 (Duplicate: view it)<br>W01 (Open in Plix (installed)) | Default<br>Downloading<br>Download failed: "Download stopped at 40%. Retry?"<br>Downloaded: "Saved. It's ready offline."<br>Saved<br>Hidden or removed: "This resource is no longer available." | App bar (CR-01), Page preview strip (CR-19), Button, Tag chip, Menu and dropdown (CR-08), Snackbar | `s32-unavailable` `s32-download-failed` `toast-ready-offline` `toast-saved` |
| **S32-share** | Share: Link or Send | Menu · Everyone | Link opens the Android share sheet, WhatsApp first. Send to @handle opens the send sheet. | S32 (Share) | — | Menu and dropdown (CR-08) | none |
| **S33** | Viewer | Screen · Everyone | PDF viewer: pinch zoom, page jump, share. Works offline once downloaded. | S16 (Open an item)<br>S15 (Open offline)<br>S32 (Download, then open) | Online<br>Offline (downloaded) | App bar (CR-01), Chip, Menu and dropdown (CR-08) | none |
| **S34** | Report sheet | Sheet · Members | Pick a reason, add a note, send. Three reports from different members hide the resource until it's reviewed. | SYS-perm (Resume: report)<br>S32 (Report, guests sign in first) | Reasons<br>Sent: "Thanks. We'll take a look."<br>Guest: sign-in sheet first | Bottom sheet, Radio and checkbox (CR-09), Text field, Button | `s34-report-sent` |

### Publish and send
Sheets opened from S12 and S32.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **S40** | Publish sheet | Sheet · Members | Type, title, subject, course code and university (required for past questions), level, year. Textbooks add licence and source link. One confirmation tick. First-page preview. | S06 (Done (first Tag): back to the publish form)<br>SYS-perm (Resume: publish)<br>S12 (Publish to community, guests sign in first) | Default<br>Past questions: course code + university required<br>Textbook: licence + source link<br>Required field missing (inline)<br>Duplicate: "Someone already shared this. View it."<br>Near-duplicate title warning<br>Daily limit reached (20)<br>Offline: queues<br>Publishing suspended | Bottom sheet, Menu and dropdown (CR-08), Text field, Radio and checkbox (CR-09), Page grid and session divider (CR-15), Button | `s40-duplicate` `s40-limit` |
| **S41** | Published | Sheet · Members | Live: "It's live. Share it." In review: "Usually within 24 h." Queued when offline. Explains points: "You earn a point when 5 people open it." | S40 (Publish) | Live<br>In review<br>Queued or failed: retries on its own<br>Needs a fix<br>Removed (with a reason) | Bottom sheet, Resource card, Status, Status: more states (CR-21), Button, Celebration toast | `s41-live` `s41-in-review` `s41-queued` `s41-needs-fix` `s41-removed` `toast-queued` |
| **T2** | Published toast (tier 2, small) | Toast · Members | The Orchid celebration toast. Light haptic when the Tag sticks. No emoji, no auto-share. | S41 (Live or in review) | — | Celebration toast | `s41-live` |
| **S42** | Send sheet | Sheet · Members | Search handles (avatar, handle, university), up to 10 recipients, optional note (140). Says "Private copy, not published" or "Public resource". | SYS-perm (Resume: send)<br>S12 (Send to @handle, guests sign in first)<br>S32-share (Send to @handle, guests sign in first) | Results as you type ("@to")<br>No match: "No one with that handle"<br>Not accepting: "@x isn't accepting files"<br>Daily limit (30)<br>Offline: "Sending needs a connection." | Bottom sheet, Search bar (CR-06), Text field, Chip, List row (CR-04), Tag chip, Button | `s42-no-match` `s42-limit` `s42-offline` |
| **S43** | Sent | Toast · Members | "Sent to @tolu and 2 others · Unsend". Unsend works until the recipient saves it. | S42 (Send) | Sent<br>Unsent<br>Can't unsend (already saved) | Snackbar | `toast-sent` |

### Leaderboard
Heading "Top contributors". Celebrations live here.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **S50** | Top contributors | Screen · Everyone | This month / All time. Top 3 large, then the list that says thank you. Your row pinned at the bottom: "You · #142 · 7 pts 🎉". | — | Member: pinned You row<br>Guest: "Share your notes to join the thank-you wall." + Go to Library<br>Empty month: "Be first this month."<br>Loading<br>Offline | App bar (CR-01), Segmented control (CR-03), Rank row, Tag avatar, Banner and prompt card (CR-11), Empty and error state (CR-12), Nav bar | `s50-guest` `s50-empty-month` |
| **S51** | How points work | Screen · Everyone | The qualifying rules and the fair-play rules in plain words. "You earn a point when 5 people open something you shared." | S50 (How points work)<br>S41 (How points work) | — | App bar (CR-01), List row (CR-04) | `s51-points` |
| **T3** | Helped 5 students (tier 3, big) | Moment · Members | "Your MTH 101 notes just helped 5 students 🎉". A moment card over the current screen. One tap dismisses. Sharing is an offer. | E-push (Helped 5 students) | In-app moment<br>Push (can be turned off)<br>Share: 9:16 and 4:5 cards | Celebration moment, Tag avatar, Button | `t3-helped` `t3-card-story` `t3-card-feed` |
| **T4** | Top 10 this month (tier 4, huge) | Moment · Members | "You're in this month's top 10. Thank you, @ade." Full screen, the Tag is the hero. | E-push (Top 10 this month) | In-app full screen<br>Push (can be turned off)<br>Share: 9:16 card first | Celebration moment, Tag avatar, Button | `t4-top10` `t4-card-story` `t4-card-feed` |

### Me
Guests see the outline icon. Members see their own Tag.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **S60** | Me | Screen · Everyone | Your Tag, rank, points, helped N students, My publications with status, interests, settings. Admins also see a Review row. | E-push (Status changed)<br>S06 (Save (edit mode))<br>S41 (Queued: see My publications) | Member<br>Guest: "You never need an account to explore or download." + Sign in with Google, interests, settings<br>My publications empty: "Nothing published yet. Share what helped you."<br>Waiting to publish (offline)<br>Me dot after a status change<br>Admin: Review row | App bar (CR-01), Profile header and stats (CR-20), Tag avatar, Status, Status: more states (CR-21), List row (CR-04), Settings row (CR-05), Banner and prompt card (CR-11), Nav badge and dot (CR-13), Empty and error state (CR-12), Nav bar | `s60-guest-card` `s60-empty-publications` `s41-needs-fix` `s41-removed` `prf-contributor-mark` |
| **S61** | Public profile | Screen · Everyone | Someone's Tag, university, rank, points, students helped, downloads of their work, and their live resources. | S32 (Tap the uploader)<br>S50 (Tap a contributor (assumed)) | Default<br>Nothing published yet<br>Contributor mark (1 point or more) | App bar (CR-01), Profile header and stats (CR-20), Tag avatar, List row (CR-04), Tag chip, Empty and error state (CR-12) | `s61-empty` `prf-contributor-mark` |
| **S62** | Settings | Screen · Everyone | App icon, who can send me files, blocked handles, notification switches, Wi-Fi-only backup, Text mode default, storage, sign out, delete account, privacy, terms. | S60 (Settings)<br>S62-icon (Icon switched)<br>ICON (Use it) | App icon: current ticked, earned, not yet earned with "62 of 100 students"<br>Who can send me files: Anyone · Only people I've accepted · No one<br>Guest: which rows show is not specified | App bar (CR-01), Settings row (CR-05), Switch (CR-10), Radio and checkbox (CR-09), App icon tile (CR-18), Progress and storage meter (CR-14), Button | `s62-icon-earned-1` `s62-icon-earned-2` `s62-icon-slot` |
| **S62-icon** | Launcher note / how to earn | Dialog · Everyone | Before switching: a note that some launchers move the icon. A not-yet-earned icon opens a sheet that says how to earn it. Copy always says "earned". | S62 (Pick an app icon) | Launcher note<br>How to earn<br>App icon changed | Dialog (CR-07), Bottom sheet, Button | none |
| **ICON** | Earned an app icon (tier 3) | Moment · Members | "You earned the {icon} icon 🎉" with Use it / Not now. The icon stays earned either way. | E-push (Earned an icon) | — | Celebration moment, Button | `app-icons (Ship Six)` |
| **S63** | Delete account | Screen · Members | Choose what happens to public resources (remove, or keep as "Deleted user"), type DELETE. | S62 (Delete account) | Choose<br>Confirm (type DELETE)<br>Deleted: "Your account is deleted." | App bar (CR-01), Radio and checkbox (CR-09), Text field, Button | `s63-deleted` |

### Admin
Role-gated. Reached from the Review row in Me.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **A01** | Review queue | Screen · Admins | Oldest first. Textbooks flagged with licence and source link. Approve, Reject with a reason, Edit metadata. | S60 (Review (admins)) | — | App bar (CR-01), Resource card, Radio and checkbox (CR-09), Button, Status | none |
| **A02** | Reports + takedowns | Screen · Admins | Grouped by resource. Takedowns show a 48 h timer. Hide, Remove (uphold), Dismiss. | S60 (Review (admins))<br>W02 (Lands with a 48 h timer) | — | App bar (CR-01), Resource card, Status, Button | none |
| **A03** | Points audit | Screen · Admins | Top ranks with their opener mix and ledger entries. Reverse a point, Suspend. | S60 (Review (admins)) | — | App bar (CR-01), Segmented control (CR-03), List row (CR-04), Button | none |
| **A04** | Catalogue | Screen · Admins | Subjects, universities, the "Not listed" queue. Add, Merge. | S60 (Review (admins)) | — | App bar (CR-01), Tabs (CR-02), List row (CR-04), Button | none |

### Web pages
Next.js on Vercel. Share links land here when Plix is not installed.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **W01** | Share preview /r/&lt;slug&gt; | Web page · Everyone | Title, type, thumbnail, size, uploader Tag, Open in Plix, Get it on Google Play. Open Graph tags for a rich WhatsApp preview. Under 100 KB. | E-link (Not installed) | Default<br>Hidden or removed: "This resource is no longer available."<br>Unknown link: 404 | Web page shell (CR-23), Button, Resource card, Tag chip | `w01-og` `w01-hero` `w01-unavailable` `w-404` |
| **W02** | Takedown form | Web page · Everyone | For rights holders: name, email, role, link, statement, declaration. Valid requests are acted on within 48 h. | — | Form<br>Received | Web page shell (CR-23), Text field, Radio and checkbox (CR-09), Button | `w02-received` `w-404` |
| **W03** | Account deletion (web) | Web page · Everyone | The Play-required web route: Google sign-in, choose what happens to public resources, type DELETE. | — | Sign in<br>Confirm<br>Deleted | Web page shell (CR-23), Radio and checkbox (CR-09), Text field, Button | `s63-deleted` `w-404` |

### Android system
Not drawn by Plix. Hand-offs must feel instant.

| ID | Name | Kind · access | Purpose | Entry points | States | Components | Illustration |
|---|---|---|---|---|---|---|---|
| **SYS-google** | Google account picker | System UI · Everyone | Credential Manager sheet after "Continue with Google". New Google account: create a Tag. Existing Tag: straight back to the action. | S05 (Continue with Google) | — | — | none |
| **SYS-share** | Android share sheet | System UI · Everyone | Out of Plix: share links (WhatsApp first), exported PDFs and celebration cards. | S12-more (Export or share file)<br>S32-share (Link)<br>T3 (Share a card)<br>T4 (Share a card)<br>S41 (Share) | — | — | none |
| **SYS-play** | Google Play listing | System UI · Everyone | Opened from W01 with the referrer (slug + source only, never personal data). | W01 (Get it on Google Play) | — | — | none |

<!-- /gen:inventory -->

### Global states (every screen)
| State | Pattern | Art |
|---|---|---|
| Loading | Skeleton in the layout's shape. Cached shelves show at once | — |
| Offline | Thin banner "Offline: your documents and downloads still work." | `s30-offline-banner` |
| Error | Inline: what happened + Retry. Never a raw code | per screen (see inventory) |
| Sign-in needed | S05 with the reason; back to the same place after | `s05-reason-*` |
| Remove animations | 150 ms cross-fade, stills for every Lottie | — |
| 1.3× font scale | Rows grow, names never truncate | — |

## 5. Screen-to-screen relationships
*Generated.* Every outgoing link. "Guests sign in first" means a guest passes through S05 (and S06 if they have no Tag) before reaching the target.
<!-- gen:relationships -->

| From | Goes to |
|---|---|
| **E-launch** Cold launch | S01 (Every cold start) |
| **E-scan** Shortcut: Scan | S20 (Opens the scanner) |
| **E-addpages** Shortcut: Add pages to &lt;last document&gt; | S20 (Scanner, target fixed) |
| **E-link** Share link /r/&lt;slug&gt; | S32 (Installed: App Link) · W01 (Not installed) |
| **E-referrer** First launch after a shared link | S32 (Opens the shared resource) |
| **E-push** Push notification | S16 (Sent you a file) · S17 (Wants to send you a file) · S60 (Status changed) · T3 (Helped 5 students) · T4 (Top 10 this month) · ICON (Earned an icon) |
| **E-sharein** Share to Plix | S22 (Share to Plix) |
| **S01** Splash | S02 (First launch) · S30 (No documents yet) · S10 (Has documents) · S32 (Link waiting) |
| **S02** Q1 What are you studying? | S03 (Continue or Skip) |
| **S03** Q2 What are you looking for? | S04 (Continue or Skip) |
| **S04** Q3 Which university? | S30 (Continue, Skip or Not listed) |
| **S05** Sign-in sheet | SYS-google (Continue with Google) |
| **S06** Create your Tag | S40 (Done (first Tag): back to the publish form) · S60 (Save (edit mode)) |
| **SYS-perm** Notification ask | S40 (Resume: publish) · S42 (Resume: send) · S34 (Resume: report) · S10 (Resume: back up) |
| **S10** Library · Documents | S11 (Open a folder) · S10-folder (New folder) · S12 (Open a document) · S16 (Shared with me tab) · S14 (Saved tab) · S15 (Downloads tab) · FAB (Scan button) · S22 (Import PDF (empty state)) · S05 (Back up (guest card)) |
| **S10-folder** New folder | S11 (Create) |
| **S11** Folder | S12 (Open a document) · S11-dialogs (Rename or delete) |
| **S11-dialogs** Rename / delete folder | S10 (Folder deleted) |
| **S12** Document | S12-add (Add pages) · S13 (Edit pages) · S40 (Publish to community, guests sign in first) · S42 (Send to @handle, guests sign in first) · S12-more (More (⋯)) |
| **S12-add** Add pages: Scan or Import | S20 (Scan) · S22 (Import PDF or images) |
| **S12-more** Document menu and dialogs | SYS-share (Export or share file) · S11 (Move to folder) · S10 (Deleted) |
| **T1** Pages added (tier 1, micro) | S12-move (Move…) · S12 (Undo) |
| **S12-move** Move the new pages to… | S12 (Pages moved) |
| **S13** Edit pages | S12 (Done) |
| **S16** Library · Shared with me | S17 (Requests) · S33 (Open an item) · S12 (Save to my Library) · SYS-perm (Inline prompt: Allow (second chance)) |
| **S17** Requests | S16 (Accept) |
| **S14** Library · Saved | S32 (Open a saved resource) |
| **S15** Library · Downloads | S33 (Open offline) |
| **FAB** Scan button | S20 (Opens the scanner) |
| **S20** Scanner | S21 (Pages captured) · S22 (No scanner: import instead) |
| **S21** Save sheet | S12 (Save) · T1 (Pages added) |
| **S22** Import | S21 (File checked) |
| **S30** Explore home | S31 (Search) · S32 (Open a resource) · S02 (Finish your picks (card)) · FAB (Scan button) |
| **S31** Results | S32 (Open a result) · S20 (Scan (no results)) · S22 (Import (no results)) |
| **S32** Resource detail | S33 (Download, then open) · S61 (Tap the uploader) · S32-share (Share) · S34 (Report, guests sign in first) · S14 (Save) |
| **S32-share** Share: Link or Send | SYS-share (Link) · S42 (Send to @handle, guests sign in first) |
| **S34** Report sheet | S32 (Thanks) |
| **S40** Publish sheet | S41 (Publish) · S32 (Duplicate: view it) |
| **S41** Published | SYS-perm (In review or Live: first notification ask) · T2 (Live or in review) · SYS-share (Share) · S51 (How points work) · S60 (Queued: see My publications) |
| **S42** Send sheet | S43 (Send) |
| **S50** Top contributors | S51 (How points work) · S61 (Tap a contributor (assumed)) · S10 (Guest: Go to Library) |
| **T3** Helped 5 students (tier 3, big) | SYS-share (Share a card) |
| **T4** Top 10 this month (tier 4, huge) | SYS-share (Share a card) |
| **S60** Me | S06 (Edit Tag) · S02 (Edit interests) · S62 (Settings) · S32 (Open a publication (assumed)) · S05 (Sign in (guest card)) · A01 (Review (admins)) · A02 (Review (admins)) · A03 (Review (admins)) · A04 (Review (admins)) |
| **S61** Public profile | S32 (Open a resource) |
| **S62** Settings | S62-icon (Pick an app icon) · S63 (Delete account) |
| **S62-icon** Launcher note / how to earn | S62 (Icon switched) |
| **ICON** Earned an app icon (tier 3) | S62 (Use it) |
| **S63** Delete account | S30 (Deleted: back as a guest (assumed)) |
| **W01** Share preview /r/&lt;slug&gt; | S32 (Open in Plix (installed)) · SYS-play (Get it on Google Play) |
| **W02** Takedown form | A02 (Lands with a 48 h timer) |
| **SYS-google** Google account picker | S06 (New member) |
| **SYS-share** Android share sheet | E-link (A friend taps the link) |
| **SYS-play** Google Play listing | E-referrer (Install, then first launch) |

<!-- /gen:relationships -->

## 6. Shared component requirements
*Generated.* Components each screen needs, against design system v0.1.1. Every "No" is a component request in `03_Brand_Identity/shared/TOKEN-REQUESTS.md` (CR-03 is the segmented control already requested by the Design System Agent).
<!-- gen:components -->

| Component | In design system v0.1.1? | Used on |
|---|---|---|
| Button | Yes | S02, S03, S04, S05, S06, SYS-perm, S10-folder, S11-dialogs, S12, S12-more, S13, S16, S17, S21, S32, S34, T3, T4, S62, S62-icon, ICON, S63, S40, S41, S42, A01, A02, A03, A04, W01, W02, W03 |
| Scan button | Yes | S10, S11, S12, FAB, S30 |
| Nav bar | Yes | S10, S11, S30, S50, S60 |
| Text field | Yes | S06, S10-folder, S11-dialogs, S12-more, S34, S63, S40, S42, W02, W03 |
| Chip | Yes | S02, S03, S10, S21, S31, S33, S42 |
| Status | Yes | S12, S60, S41, A01, A02 |
| Resource card | Yes | S30, S41, A01, A02, W01 |
| Bottom sheet | Yes | S05, SYS-perm, S21, S34, S62-icon, S40, S41, S42 |
| Tag chip | Yes | S06, S16, S31, S32, S61, S42, W01 |
| Tag avatar | Yes | S06, S50, T3, T4, S60, S61 |
| Rank row | Yes | S50 |
| Snackbar | Yes | S12, T1, S13, S32, S43 |
| Celebration toast | Yes | S41, T2 |
| Celebration moment | Yes | T3, T4, ICON |
| Skeleton | Yes | S10, S30 |
| App bar | **No:** requested CR-01 | S06, S10, S11, S12, S13, S17, S30, S32, S33, S50, S51, S60, S61, S62, S63, A01, A02, A03, A04 |
| Tabs | **No:** requested CR-02 | S10, S16, S14, S15, A04 |
| Segmented control | **No:** requested CR-03 | S50, A03 |
| List row | **No:** requested CR-04 | S04, S10, S11, S12-move, S16, S14, S15, S31, S51, S60, S61, S42, A03, A04 |
| Settings row | **No:** requested CR-05 | S60, S62 |
| Search bar | **No:** requested CR-06 | S02, S04, S10, S30, S31, S42 |
| Dialog | **No:** requested CR-07 | S10-folder, S11-dialogs, S12-more, S12-move, S62-icon |
| Menu and dropdown | **No:** requested CR-08 | S11, S12, S12-add, S12-more, S17, S21, S31, S32, S32-share, S33, S40 |
| Radio and checkbox | **No:** requested CR-09 | S21, S34, S62, S63, S40, A01, W02, W03 |
| Switch | **No:** requested CR-10 | S62 |
| Banner and prompt card | **No:** requested CR-11 | S10, S30, S50, S60 |
| Empty and error state | **No:** requested CR-12 | S05, S10, S11, S16, S14, S15, S22, S31, S50, S60, S61 |
| Nav badge and dot | **No:** requested CR-13 | S10, S16, S60 |
| Progress and storage meter | **No:** requested CR-14 | S15, S62 |
| Page grid and session divider | **No:** requested CR-15 | S12, S13, S21, S40 |
| Shelf | **No:** requested CR-16 | S30 |
| Tag maker (emoji + colour) | **No:** requested CR-17 | S06 |
| App icon tile | **No:** requested CR-18 | S62 |
| Page preview strip | **No:** requested CR-19 | S32 |
| Profile header and stats | **No:** requested CR-20 | S60, S61 |
| Status: more states | **No:** requested CR-21 | S60, S41 |
| Request card | **No:** requested CR-22 | S17 |
| Web page shell | **No:** requested CR-23 | W01, W02, W03 |

<!-- /gen:components -->

**Patterns (no new component, but Phase 06 must apply them the same way everywhere):** the sign-in gate and resume, empty states (spot art 160–240 dp + one line + at most 2 actions), offline reasons on disabled actions, the session divider in S12, status (icon + words, never colour alone), Tag display (colour + emoji + handle), the 88 dp list padding under the Scan button.

## 7. Data and integration dependencies
*Generated.* Supabase tables are from PRD §10 unless marked. "(gap)" means the PRD data model has nothing for it yet (see §8).
<!-- gen:data -->

| ID | Supabase tables and views | Functions (names proposed) | Device and integrations | FR |
|---|---|---|---|---|
| **E-launch** | — | — | Local DB (drift) + app files<br>Play Install Referrer | ONB-01, PRD §7 |
| **E-scan** | — | — | App shortcuts | PRD §7, F21 |
| **E-addpages** | — | — | App shortcuts<br>Local DB (drift) + app files | PRD §7, F21 |
| **E-link** | share_links (visits) | — | App Links | SHR-01, SHR-03 |
| **E-referrer** | share_links (installs) | — | Play Install Referrer | SHR-03, AC-SHR-03 |
| **E-push** | devices (FCM tokens, gap)<br>sends<br>resources<br>points_ledger | notify (proposed) | FCM | SND-06, PUB-08, LDB-07, PRF-06 |
| **E-sharein** | — | — | File picker / share intent | DOC-04 |
| **S01** | — | — | Local DB (drift) + app files | ONB-01 |
| **S02** | subjects (read, cached)<br>installs.onboarding_answers | — | Local DB (drift) + app files | ONB-02, ONB-05 |
| **S03** | installs.onboarding_answers | — | Local DB (drift) + app files | ONB-03, ONB-05 |
| **S04** | institutions (read)<br>installs.onboarding_answers<br>"Not listed" queue (gap: no table) | — | Local DB (drift) + app files | ONB-04, ONB-05 |
| **S05** | profiles (does this Google account have a Tag?) | — | Google sign-in | ONB-06, AC-ONB-06 |
| **S06** | profiles | check_handle() RPC (proposed) | Local DB (drift) + app files | ONB-07, ONB-08, PRF-03 |
| **SYS-perm** | devices (FCM token, gap) | — | FCM | AC-NOT-01, PRD §11 |
| **S10** | documents<br>folders<br>pages | backup sync (client, Storage RLS) | Local DB (drift) + app files<br>Supabase Storage | DOC-06, DOC-08, ONB-08 |
| **S10-folder** | folders | — | Local DB (drift) + app files | DOC-08 |
| **S11** | folders<br>documents | — | Local DB (drift) + app files | DOC-08 |
| **S11-dialogs** | folders | — | Local DB (drift) + app files | DOC-08 |
| **S12** | documents<br>pages<br>resources (published version) | backup sync (client, Storage RLS) | Local DB (drift) + app files<br>PDF engine (pdfrx_engine)<br>PDF viewer (pdfrx) | DOC-03, DOC-07, DOC-09, PUB-01, PUB-06, SND-01 |
| **S12-more** | documents<br>folders | — | Local DB (drift) + app files<br>Android share sheet | DOC-08, DOC-09 |
| **T1** | — | — | Local DB (drift) + app files | DOC-02, DOC-07, AC-DOC-02b |
| **S12-move** | — | — | Local DB (drift) + app files<br>PDF engine (pdfrx_engine) | DOC-02, AC-DOC-02b |
| **S13** | — | — | Local DB (drift) + app files<br>PDF engine (pdfrx_engine) | DOC-07 |
| **S16** | sends<br>contacts<br>documents (saved copy) | save to Library (Storage copy, proposed) | Supabase Storage<br>FCM | SND-04, SND-05 |
| **S17** | sends<br>contacts<br>reports (sender report) | respond_request() RPC (proposed) | — | SND-04, SND-07 |
| **S14** | saves (members) | — | Local DB (drift) + app files | EXP-06 |
| **S15** | — | — | Local DB (drift) + app files | EXP-05 |
| **FAB** | — | — | ML Kit scanner | PRD §7, DOC-01 |
| **S20** | — | — | ML Kit scanner<br>Fallback scanner (CAMERA) | DOC-01, AC-DOC-01 |
| **S21** | documents<br>pages | — | Local DB (drift) + app files<br>PDF engine (pdfrx_engine) | DOC-02, DOC-03, DOC-05, NFR Limits |
| **S22** | — | — | File picker / share intent<br>PDF engine (pdfrx_engine) | DOC-04 |
| **S30** | resources (live)<br>subjects<br>institutions<br>installs.onboarding_answers | shelf queries (views or RPC, proposed) | Local DB (drift) + app files<br>Analytics (PostHog / Sentry) | EXP-01 |
| **S31** | resources<br>subjects<br>institutions | search_resources() RPC (proposed) | — | EXP-02, EXP-03 |
| **S32** | resources<br>saves<br>resource_opens<br>public_profiles (view) | record_open (proposed) → award_points | Supabase Storage<br>Local DB (drift) + app files | EXP-04, EXP-05, EXP-06, EXP-07, SHR-01 |
| **S32-share** | share_links (slug) | — | Android share sheet | SHR-01, SND-01 |
| **S33** | resource_opens | record_open (proposed) | PDF viewer (pdfrx)<br>Local DB (drift) + app files | EXP-05 |
| **S34** | reports | report_resource (proposed; auto-hide at 3) | — | MOD-02, MOD-03 |
| **S40** | resources<br>subjects<br>institutions<br>profiles (trust) | publish_resource (proposed): hash check, limit, review routing, snapshot, thumbnail, slug | PDF engine (pdfrx_engine)<br>Supabase Storage<br>Local DB (drift) + app files | PUB-02, PUB-03, PUB-04, PUB-05, PUB-06, PUB-07, PUB-09, MOD-01 |
| **S41** | resources (status) | — | — | PUB-08 |
| **S42** | public_profiles (view)<br>privacy_settings<br>contacts<br>sends | send_file (proposed): snapshot copy or reference, privacy and block checks, limit<br>notify (proposed) | Supabase Storage<br>FCM | SND-01, SND-02, SND-03, SND-08 |
| **S43** | sends | unsend() RPC (proposed) | — | SND-08 |
| **S50** | leaderboard (materialised view over points_ledger)<br>public_profiles (view) | refresh_leaderboard (pg_cron, 15 min) | — | LDB-01, LDB-05, LDB-07 |
| **T3** | points_ledger<br>resource_opens<br>seen state (gap) | award_points<br>notify (proposed) | FCM<br>Android share sheet | LDB-07, AC-LDB-07 |
| **T4** | leaderboard (materialised view)<br>seen state (gap) | notify (proposed) | FCM<br>Android share sheet | celebration.md (no FR yet) |
| **S60** | profiles<br>resources (own, every status)<br>points_ledger (own)<br>leaderboard (view) | my_totals() RPC (proposed) | Local DB (drift) + app files | PRF-02, PUB-08, LDB-05, MOD-04 |
| **S61** | public_profiles (view)<br>resources (live)<br>leaderboard (view) | — | — | PRF-01, EXP-07 |
| **S62** | privacy_settings<br>contacts (blocked)<br>notification settings (gap)<br>earned totals (gap) | my_totals() RPC (proposed) | Activity-alias icons<br>FCM<br>Local DB (drift) + app files | PRF-02, PRF-06, SND-07, DOC-06 |
| **S62-icon** | — | — | Activity-alias icons | PRF-06, AC-PRF-06 |
| **ICON** | earned totals (gap) | my_totals() RPC (proposed) | FCM | PRF-06, celebration.md |
| **S63** | profiles<br>resources<br>documents<br>pages<br>sends<br>contacts<br>saves | delete_account (proposed; private files purged within 24 h) | Supabase Storage | ONB-09, AC-ONB-09 |
| **A01** | resources (in_review)<br>profiles (trust, approved_count) | moderate (proposed, admin only)<br>notify (proposed) | — | MOD-01, MOD-04, PUB-04 |
| **A02** | reports<br>takedown_requests<br>resources<br>points_ledger<br>profiles (trust) | moderate (proposed, admin only) | — | MOD-02, MOD-03, MOD-05, MOD-06 |
| **A03** | points_ledger<br>resource_opens<br>installs<br>profiles | moderate (proposed, admin only) | — | LDB-03, LDB-04, LDB-06 |
| **A04** | subjects<br>institutions<br>"Not listed" queue (gap) | moderate (proposed, admin only) | — | ONB-02, ONB-04 |
| **W01** | resources (public read)<br>share_links (visits)<br>public_profiles (view) | share page (Next.js server render) | Next.js on Vercel<br>App Links<br>Play Install Referrer | SHR-02, AC-SHR-01/02 |
| **W02** | takedown_requests | takedown intake (web route, proposed) | Next.js on Vercel | MOD-05 |
| **W03** | profiles<br>resources<br>documents<br>pages | delete_account (proposed) | Next.js on Vercel<br>Google sign-in | ONB-09 |
| **SYS-google** | — | — | Google sign-in | ONB-06 |
| **SYS-share** | — | — | Android share sheet | SHR-01, DOC-09 |
| **SYS-play** | — | — | Play Install Referrer | SHR-03 |

<!-- /gen:data -->

### Functions (names proposed)
| Function | Kind | Does | Called from |
|---|---|---|---|
| `check_handle()` | RPC | Case-insensitive uniqueness + 3 suggestions within 1 s | S06 |
| `search_resources()` | RPC | Normalised course code, university ranks but never filters | S31 |
| `record_open` | Edge Function | One row per resource and opener (member id or install id), farm check (FR-LDB-04), then `award_points` on the 5th | S32, S33 |
| `award_points` | Edge Function (named in Technical_Feasibility) | The only writer of `points_ledger`, idempotent | `record_open`, `moderate` |
| `publish_resource` | Edge Function | SHA-256 duplicate block, near-duplicate warning, 20/day limit, review vs live routing, snapshot PDF, thumbnail, slug | S40 (and the offline queue) |
| `send_file` | Edge Function | Snapshot copy or reference, who-can-send and block checks, 30/day, Requests vs direct | S42 |
| `respond_request()` / `unsend()` | RPC | Accept, decline, block; unsend until saved | S17, S43 |
| `report_resource` | Edge Function or trigger | 3 distinct members auto-hide | S34 |
| `moderate` | Edge Function, admin only | Approve, reject, hide, remove, reverse point, suspend (ledger −1, trust) | A01–A04 |
| `notify` | Database webhook → FCM HTTP v1 | Pushes for sends, requests, status, helped 5, top 10, earned icon | Server events |
| `refresh_leaderboard` | pg_cron, every 15 min | Materialised view by month and all time | — |
| `my_totals()` | RPC | Running totals that never go down (published, helped, sent, pages) for earned icons | S60, S62, ICON |
| `delete_account` | Edge Function | Remove or keep as "Deleted user", purge private files within 24 h | S63, W03 |
| Share page, takedown intake | Next.js routes on Vercel | W01 server render with Open Graph, W02 to `takedown_requests` | W01, W02 |

### Device and services
| Integration | Screens | Note |
|---|---|---|
| ML Kit Document Scanner | S20, FAB, shortcuts | No camera permission on Play-services phones |
| Fallback scanner (CAMERA) | S20 | PM default: accept the CAMERA permission. Needs a PRD line (§8) |
| File picker / share intent | S22, E-sharein | Copies into the app's `inbox/` |
| PDF engine (`pdfrx_engine`) | S12, S13, S21, S12-move, S22, S40 | Append, build from scans, snapshot. Week-1 spike S1 |
| PDF viewer (`pdfrx`) | S12, S33 | Spike S3 on a low-end phone |
| Local DB (drift) + app files | Library, capture, onboarding answers, offline publish queue | `append_ops` makes adding pages atomic and Undo exact |
| Google sign-in | S05, SYS-google, W03 | Native flow with `supabase_flutter` |
| FCM | SYS-perm, E-push, S16, S42, T3, T4, ICON, S62 | Asked right after S06 only |
| App Links / Play Install Referrer | E-link, E-referrer, W01, SYS-play | Fingerprints right before launch (7-day re-verify on Android 15+) |
| App shortcuts | E-scan, E-addpages | Static "Scan" + dynamic "Add pages to…" |
| Activity-alias icons | S62, S62-icon, ICON | Own Kotlin channel, launcher warning |
| Supabase Storage | S10, S12, S16, S32, S40, S42, S63 | `backups/{uid}` owner-only; public resources by public bucket or signed URL |
| Analytics (PostHog / Sentry) | Events in Acceptance_Criteria | Disclosed in Data safety |

## 8. Gaps and conflicts found
PRD conflicts are also added to `02_PRD/Product_Requirements.md` §15 (items 9–17).

| # | Severity | Where | Gap | Recommended fix |
|---|---|---|---|---|
| G1 | Medium | Feature_Specifications "Totals" | Says 33 app screens. The list (and the Flow Lab) has 32 | Change the total to 32 |
| G2 | Medium | FR-DOC-01, AC-DOC-01, S20 | "No camera permission" vs the PM default that accepts CAMERA for the fallback scanner. S20 has no fallback, camera-ask or denied states, though 05b drew the art | Scope the claim to Play-services phones and add the fallback states to S20 |
| G3 | Medium | S22, NFR Limits | Import cap is 50 MB in the spec, but the PM default refuses PDFs over 100 MB | Pick one import cap (recommend 50 MB, same as publishing) |
| G4 | Medium | celebration.md, 05b | Tier 4 "top 10 this month" and the earned-icon moment have art and copy but no FR | Add them to FR-LDB-07 and FR-PRF-06, or cut them |
| G5 | Medium | PRD §10 data | No home for: FCM tokens (`devices`, in Technical_Feasibility), notification switches (S62), earned-icon running totals, the "Not listed" university queue (A04), "seen" state for T3/T4 moments and the Me dot | Add the tables, or columns on `profiles` and `installs` |
| G6 | Medium | S40 vs design system | The publish sheet has up to 9 fields; the bottom-sheet rule is ≤ 4 | Phase 06: a full-height sheet (or a pushed screen) for S40 |
| G7 | Low | FR-PUB-01 | "Back to private is one tap away" has no location (S12 ⋯ or the S60 publication row). Its effect on points, Saved and sent references is still audit M4 | Put it in S12 ⋯ and the S60 row; answer M4 |
| G8 | Low | S16, S17, S62 | Guest states aren't specified (only members receive) | S16 guest: an empty state that says files need a Tag, with no sign-in wall |
| G9 | Low | FR-SND-07, A02 | Sender reports go "to admin", but A02 only handles resource reports | Add a sender section to A02 |
| G10 | Low | PRD §7 | Scan button on S11, S14–S17, S31, S32 isn't specified | Use the proposal in §2.2 |
| G11 | Low | S50 → S61 | Tapping a leaderboard row to open a profile is implied (icons.md has a row chevron) but not in the PRD | Confirm (recommend yes, same as FR-EXP-07) |
| G12 | Low | Domain | PRD §15 says TBD. Technical_Feasibility and the package id assume useplix.app, not bought yet | Mikky buys it (already in Open_Picks "later") |
| G13 | Low | 05b inventory | Rows `s62-icon-earned-1/2` predate the Ship Six pick; S62 uses `05b_Illustration/app-icons/` | Illustrator updates the two rows |
| G14 | Low | S60 guest card, S63 | Which S05 reason the Me card uses (assumed "back up"), and where people land after deleting (assumed Explore as a guest) | Confirm in Phase 06 |
| G15 | Low | Technical_Feasibility §6 | Its "Have a link? Paste it" fallback for sideloaded installs isn't in the PRD | Not adopted (PM default: Play first, no APK) |
| G16 | Low | voice-and-tone §4.5 | "Waiting to upload" (spec) vs "Waiting to publish" (voice deck open question 5; "upload" is banned copy) | Use "Waiting to publish" |

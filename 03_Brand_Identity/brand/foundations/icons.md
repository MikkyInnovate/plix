# Plix icons (P4c)

**Status:** delivered 2026-11-04 by the Design System Agent. **Waiting on Mikky's approval.**
**Sheet:** `foundations/icons/index.html` (8 sheets; screenshots `icons/sheet-1280.png`, `icons/sheet-375.png`). **Build:** `icons/src/build.py` is the master for every custom and nav icon.

> **2026-11-06 — the app library is now Phosphor.** Mikky picked Phosphor on the nav rounds (`06_Mobile_App/UI_Screens/_nav-round/`). **Hugeicons is retired for the app** (screens, nav, Flutter). §1–§3 and §5 below are kept as history and as the meaning map; the live key → Phosphor mapping is in §4 and in `06_Mobile_App/UI_Screens/_shared/icons.js`. The custom brand icons (§3) are not used in the app until they're redrawn in Phosphor's weight; the brand guide and print may still use them.

## The idea
Hugeicons does the everyday work. Six icons that only Plix needs are drawn in the same stroke and carry the **Tag sticker and its peel** from logo B. That's the same object as the Sticker book illustrations, so icons, art and logo speak one language. Tabs use an outline at rest and a filled glyph when selected.

## 1. Base set: Hugeicons (verified 2026-11-04; **retired for the app 2026-11-06**, see §4)
| Fact | Value | Source |
|---|---|---|
| Flutter package | `hugeicons` **4.4.0**, published 2026-10-30 by verified publisher hugeicons.com | https://pub.dev/packages/hugeicons (and the pub.dev API `/api/packages/hugeicons`) |
| Licence | **MIT**, "Copyright (c) 2024 Halal Labs" (LICENSE file in the 4.4.0 archive) | https://pub.dev/packages/hugeicons/license |
| Repo | `hugeicons/hugeicons`, licence detected by GitHub as MIT. Flutter source in `packages/flutter` with the same LICENSE text | https://github.com/hugeicons/hugeicons/tree/main/packages/flutter |
| Free set | **6,052** icons, all **stroke rounded** (counted from `lib/styles/stroke_rounded.dart` in 4.4.0; the pubspec says "6,000+") | package source |
| Drawn at | 24 × 24, stroke 1.5, round caps and joins. The widget has `size` (default 24) and `strokeWidth` overrides | `lib/hugeicons.dart` |
| Web (W01–W03) | npm `@hugeicons/core-free-icons` 4.4.0, MIT, same glyphs | https://registry.npmjs.org/@hugeicons/core-free-icons |

Every icon name below was checked programmatically against the 4.4.0 package. `build.py --refresh` re-runs that check and fails if any name is missing. In Flutter, a name `X` is `HugeIcons.strokeRoundedX`. The 77 glyphs we use are saved unmodified in `icons/hugeicons/` with a credit line in each file.

**Credit (required, MIT):** "Icons by Hugeicons (hugeicons.com), MIT License, © 2024 Halal Labs." Put it on the in-app Licences page (Flutter's `showLicensePage` picks up the package LICENSE automatically) and in the brand guide.

**Pro:** solid (filled), bulk, duotone and other styles are Pro only. Hugeicons' Flutter docs list a Pro package with a Solid Rounded style (https://hugeicons.com/docs/integrations/flutter). **Price is unverified:** hugeicons.com/pricing returned an error (HTTP 526) on 2026-11-04. We don't need Pro: the 5 filled nav states are drawn by us (see §4).

## 2. Grid, stroke, corners
- **Canvas 24 × 24 dp. Live area 2–22** (2 dp padding). Keylines: circle ⌀ 20, square 18, portrait 16 × 20, landscape 20 × 16.
- **One stroke weight: 1.75 dp** at 24 dp, for every icon (Hugeicons via `HugeIcon(strokeWidth: 1.75)`). It's heavier than Hugeicons' 1.5 so it sits with Plix Sans ExtraBold and the chunky sticker art. 2.0 was tested and rejected because small details close up (the Ranking star, the Discover needle). The test is on sheet 02.
- The stroke is in 24-unit viewBox units (`HugeIcon` rewrites the SVG's `stroke-width`), so it scales with the icon: `strokeWidth: 1.75` at every size gives 1.75 dp at 24 and about 1.46 dp at 20.
- **Round caps and round joins only.**
- **Corners:** Hugeicons' smooth (continuous-curvature) corner, never a plain arc. On big shapes the corner extent is 4–6, on small parts 2–3. The cut and fold joints round at about 1.
- **Spacing:** gaps between strokes ≥ 1.25. Knock-outs in filled glyphs ≥ 1.3 wide. Tilt is **−8°** (logo B) for any Tag.
- **Sizes:** 24 dp default. Custom icons are 20 dp at the smallest, Hugeicons 16 dp. Touch targets are always 48 dp.

## 3. Custom brand icons (`icons/custom/`, outline, 1.75)
| File | Means | Drawing | Nearest Hugeicon (why not that one) |
|---|---|---|---|
| `scan.svg` | Scan (FAB, empty states, app shortcut) | Scan frame around a page with a folded corner | `Scan` frames a line, not a page |
| `stack.svg` | **Add pages** (S12 FAB, S21 "Add to existing"). The brand word is Stack; the UI says Add pages | A page with a plus, with a page peeking out behind it | `FileAdd` reads as "new file", the opposite of appending |
| `tag.svg` | A person's Tag (S06, uploader and sender chips, the Me tab for guests) | Tag sticker at −8° with logo B's peel and an emoji slot | `Tag01` is a price tag, and in Plix *Tag* means a person |
| `rank.svg` | Leaderboard, rank | A podium with a Tag on the top step | `Ranking` has a star (prize). Ours puts a person on top |
| `send.svg` | Send to @handle (S12, S32, S42) | A paper plane folded from a page, with a round-cap trail | `Send` is close. Ours adds the trail and matches the weight |
| `celebrate.svg` | Celebration moments (S41 live, S50 top 3, earned app icons) | A Tag that just popped: three round-cap rays | `PartyPopper` is fine but generic. No sparkles or stars (brand ban) |

The Tag icon **is not the logo**: it has no P counter and is never used as the mark. The logo rules still apply to the mark itself.

## 4. App icons and nav: Phosphor (shipped 2026-11-06)
**Library:** `@phosphor-icons/core` **2.1.1**, MIT, "Copyright (c) 2023 Phosphor Icons" (https://github.com/phosphor-icons/core). Flutter: `phosphor_flutter` (same glyphs; check the version when the app is built). Every name below was checked against the 2.1.1 package files. Licence kept at `06_Mobile_App/UI_Screens/_shared/vendor/phosphor/LICENSE`. **Credit (required, MIT):** "Icons by Phosphor Icons (phosphoricons.com), MIT License, © 2023 Phosphor Icons" on the in-app Licences page and in the brand guide.

- **Weights:** **Regular** at rest, **Fill** for active and selected. No other weights in the app. 256 viewBox, `fill="currentColor"`, drawn at 24 dp (16 dp minimum). Touch targets stay 48 dp.
- **Exception:** `tick` stays Regular when selected (Phosphor's `check-fill` is a filled box, not a tick).

| Tab / use | Rest (Regular) | Active (Fill) |
|---|---|---|
| Library | `book-open` | `book-open-fill` |
| Explore | `compass` | `compass-fill` |
| Leaderboard | `ranking` | `ranking-fill` |
| Me (guest) | `user-circle` | `user-circle-fill`. Signed in: the person's own Tag as a 24 dp avatar, with a ring when active |
| Scan button | `scan` | (always the glyph, ink on white) |
| Add pages (S12 button) | `file-plus` | — |

Other keys used by the screens: search `magnifying-glass` · sort `arrows-down-up` · folderAdd `folder-simple-plus` · folder `folder-simple` · clock `clock` · alert `warning` · more `dots-three-vertical` · fileImport `file-arrow-down` · publish `upload-simple` · globe `globe-simple` · rename/edit `pencil-simple` · move `folder-open` · subject `books` · export `export` · share `share-network` · del `trash` · chev `caret-right` · close `x` · offline `wifi-slash` · back `arrow-left` · download `download-simple` · pq `question` · note `note` · files `files` · book `book` · tick `check` · down `caret-down` · uni `graduation-cap` · bookmark `bookmark-simple` · cloud `cloud-arrow-up` · refresh `arrow-clockwise` · info `info` · send `paper-plane-tilt` · tagIcon `user-circle`. Any key can be called as `<key>Fill`.

**Nav bar (final pick, E1 + G1 + M1):** a floating, icon-only capsule, 264 × 56 at 360 dp, four 64 × 48 slots, 4 dp inset; a separate 56 dp Scan circle to its right (Library and Explore only). Both are **opaque white** (`surface`; dark `surface-container`), **no border**, soft shadow only. The active tab sits on a **lens**: a very light neutral fill (grey-100 at 40→65 %) with a white inset rim (dark: white 10→7 % fill, 22 % / 9 % rim), no blur. The active glyph is the **Fill** weight in Orchid 600 (dark Orchid 400, the only step ≥ 3:1 on the dark lens). The lens slides between tabs (200 ms, standard easing; no motion under reduced motion). Names come from TalkBack labels and a long-press tooltip. The Library badge (16 dp) sits clear of the lens. Full spec and exceptions: the plix-design-system skill (nav section) and `_nav-round/README.md`.

The old Hugeicons nav files (`icons/nav/`) are history.

## 5. Every screen's icons (PRD v0.4 screen IDs)
`plix:x` = a custom icon in `icons/custom/x.svg`. Everything else is a Hugeicons free name.

| Screen | Icons (role → name) |
|---|---|
| **Global** App bar, sheets, states | Back → `ArrowLeft02`; Close / clear → `Cancel01`; More (overflow) → `MoreVertical`; Search → `Search01`; Dropdown → `ArrowDown01`; Row chevron → `ArrowRight01`; Offline banner → `WifiOff01`; Sync waiting → `Clock01`; Sync failed → `Alert02`; Retry → `Refresh`; Inline error → `AlertCircle`; Selected / done → `Tick02`; Undo → `Undo` |
| **Resource types** S03, S31, S40 type chips and row tags | Past questions → `FileQuestionMark`; Lecture notes → `Note01`; Study materials → `Files02`; Textbook → `Book02`; Other → `File01` |
| **S01** Splash | No icons (logo only) |
| **S02** Q1 Studying | Search fields → `Search01`; Clear → `Cancel01`; Picked chip → `Tick02` |
| **S03** Q2 Looking for | Type chips → see Resource types; Picked chip → `Tick02` |
| **S04** Q3 University | Search → `Search01`; University row → `University`; Clear → `Cancel01` |
| **S05** Sign-in sheet | Continue with Google → OFFICIAL Google "G" mark (not a Hugeicon); Close → `Cancel01`; Inline error → `AlertCircle` |
| **S06** Create your Tag | Tag preview → plix:tag; Colour picker → `Palette`; Emoji tab → `Smile`; Handle free → `Tick02`; Handle taken → `Alert02`; Suggest another → `Shuffle` |
| **S10** Library · Documents | Nav → plix nav; Search → `Search01`; Sort → `ArrowUpDown`; New folder → `FolderAdd`; Folder row → `Folder01`; Sync waiting / failed → `Clock01` / `Alert02`; Row more → `MoreVertical`; Empty: Scan → plix:scan; Empty: Import PDF → `FileImport`; Scan FAB → plix:scan (filled) |
| **S11** Folder | Back → `ArrowLeft02`; Rename → `PencilEdit02`; Delete → `Delete02`; More → `MoreVertical` |
| **S12** Document | Add pages FAB → plix:stack; Add pages ▾ Scan → plix:scan; Add pages ▾ Import → `FileImport`; Publish to community → `Upload04`; Published badge → `Globe02`; Send to @handle → plix:send; Rename → `PencilEdit02`; Move → `FolderMoveTo`; Subject → `BookOpen01`; Export PDF → `FileExport`; Share file → `Share08`; Delete → `Delete02` |
| **S13** Edit pages | Drag handle → `DragDropVertical`; Rotate → `RotateClockwise`; Delete → `Delete02`; Undo snackbar → `Undo`; Done → `Tick02` |
| **S14** Library · Saved | Saved → `Bookmark02`; Search → `Search01` |
| **S15** Library · Downloads | Downloaded → `Download04`; Storage used → `HardDrive`; Delete → `Delete02` |
| **S16** Library · Shared with me | Requests row → `Inbox`; Save to my Library → `FileImport`; Sender → plix:tag (their Tag) |
| **S17** Requests | Accept → `Tick02`; Decline → `Cancel01`; Block → `UserBlock01`; Report → `Flag02`; More → `MoreVertical` |
| **S20** Scanner | ML Kit system UI → none; Play services missing → import → `FileImport` |
| **S21** Save sheet | Add to existing → plix:stack; New document → `FileAdd`; Folder → `Folder01`; Subject → `BookOpen01`; Quality: Standard → `Image01`; Quality: Text mode → `TextFont`; Dropdown → `ArrowDown01` |
| **S22** Import | Import → `FileImport`; Error → `Alert02` |
| **S30** Explore home | Nav → plix nav; Search → `Search01`; Shelf: see all → `ArrowRight01`; Dismiss onboarding card → `Cancel01`; Offline banner → `WifiOff01`; Scan FAB → plix:scan (filled) |
| **S31** Results | Search → `Search01`; Filters → `FilterHorizontal`; Remove filter chip → `Cancel01`; Type tags → see Resource types; Empty: Scan / Import → plix:scan / FileImport |
| **S32** Resource detail | Download → `Download04`; Save → `Bookmark02`; Share ▾ → `Share08`; Share ▾ Link → `Link04`; Share ▾ Send to @handle → plix:send; Report → `Flag02`; Licence → `License`; University → `University`; Year → `Calendar03`; Uploader chip → plix:tag (their Tag) |
| **S33** Viewer | Back → `ArrowLeft02`; Share → `Share08`; Go to page → `ArrowDown01` |
| **S34** Report sheet | Report → `Flag02`; Sent / thanks → `Tick02` |
| **S40** Publish sheet | Publish → `Upload04`; Types → see Resource types; University → `University`; Level → `Mortarboard02`; Year → `Calendar03`; Licence → `License`; Source link → `Link04`; Duplicate / missing field → `Alert02` |
| **S41** Published | Live moment → plix:celebrate; Share → `Share08`; In review → `Clock01`; How points work → `InformationCircle`; Queued (upload failed) → `CloudUpload` |
| **S42** Send sheet | Send → plix:send; Handle search → `Search01`; Handle field → `AtSign`; Remove recipient → `Cancel01`; Private copy → `Lock`; Public resource → `Globe02`; Can't send → `Alert02` |
| **S43** Sent toast | Sent → `Tick02`; Unsend → `Undo` |
| **S50** Leaderboard (Top contributors) | Nav → plix:rank; Top 3 moment → plix:celebrate; How points work → `InformationCircle`; Row chevron → `ArrowRight01` |
| **S51** How points work | Rule met → `Tick02`; Anti-gaming rules → `ShieldCheck`; Info → `InformationCircle` |
| **S60** Me | Nav → plix:tag; Edit Tag → `PencilEdit02`; Rank stat → plix:rank; Helped N students → `UserMultiple`; My publications → `Files02`; Status: in review → `Clock01`; Status: live → `Globe02`; Status: hidden → `ViewOff`; Status: removed → `Alert02`; Status: waiting to upload → `CloudUpload`; Interests → `BookOpen01`; Settings → `Settings01`; Admin: Review → `CheckList`; Guest sign-in card → OFFICIAL Google "G" mark |
| **S61** Public profile | Their Tag → plix:tag; University → `University`; Rank → plix:rank; Helped N students → `UserMultiple`; Downloads of their work → `Download04`; Share profile (P1) → `Share08` |
| **S62** Settings | App icon → `DashboardSquare02`; Current icon → `Tick02`; Earned icon, not yet earned → plix:celebrate (never a lock); Who can send me files → `Inbox`; Blocked handles → `UserBlock01`; Wi-Fi-only backup → `Wifi01`; Text mode default → `TextFont`; Storage → `HardDrive`; Privacy → `Shield01`; Terms → `File02`; Sign out → `Logout01`; Delete account → `UserRemove01` |
| **S63** Delete account | Delete → `Delete02`; Warning → `Alert02` |
| **A01** Review queue | Queue → `CheckList`; Approve → `Tick02`; Reject → `Cancel01`; Edit metadata → `PencilEdit02`; Licence → `License`; Source link → `Link04` |
| **A02** Reports + takedowns | Report → `Flag02`; Hide → `ViewOff`; Remove → `Delete02`; Dismiss → `Cancel01`; 48 h timer → `Timer01` |
| **A03** Points audit | Audit → `Audit01`; Opener mix → `UserMultiple`; Reverse point → `Undo`; Suspend → `UserBlock01` |
| **A04** Catalogue | Universities → `University`; Subjects → `BookOpen01`; Add → `Add01`; Merge → `Merge` |
| **W01** Share preview (web) | Open in Plix / Get it on Google Play → OFFICIAL Google Play badge; Pages / size → `File01` |
| **W02** Takedown form (web) | Header → `Flag02` |
| **W03** Account deletion (web) | Delete → `UserRemove01` |

## 6. Rules
- **Do** tint through the theme (`ColorScheme`), never hard-code colours in the SVGs (they use `currentColor`). In Flutter: `SvgPicture.asset(..., colorFilter: ColorFilter.mode(cs.primary, BlendMode.srcIn))`.
- **Do** give every icon-only button a TalkBack label and a 48 dp target.
- **Do** use filled glyphs only for the selected tab and on the Scan FAB. Everything else is outline.
- **Don't** mix 1.5 and 1.75 on one screen.
- **Don't** use a lock for not-yet-earned app icons. "Unlock" is a banned word, so show `plix:celebrate` and how to earn it.
- **Don't** use Hugeicons `Tag01/02/Tags/Label` for subjects or categories. *Tag* means the person.
- **Don't** use fire (reads as streaks), trophies, medals, crowns, stars or sparkles.
- **Official marks stay official:** the Google "G" on sign-in (S05, S60 guest card) and the Google Play badge on W01 come from Google's own asset files under their branding rules. Hugeicons' `Google` glyph is not used.

## 7. Files
```
foundations/icons.md                this file
foundations/icons-HANDOFF.md        handoff note
foundations/icons/index.html        icon sheet (brand document style)
foundations/icons/sheet-1280.png, sheet-375.png
foundations/icons/custom/*.svg      6 custom icons
foundations/icons/nav/*.svg         5 nav icons × outline + filled
foundations/icons/hugeicons/*.svg   77 Hugeicons we use (unmodified, credited)
foundations/icons/icons-data.js     generated data for the sheet
foundations/icons/downloads/plix-icons.zip   custom + nav SVGs
foundations/icons/src/build.py      master (needs skia-pathops); hugeicons-subset.json
```

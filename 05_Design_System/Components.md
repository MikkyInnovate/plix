# Plix components (v0.2.0)

Every component Phase 06 screens may use. A screen built from anything else is off-system, so ask in `03_Brand_Identity/shared/TOKEN-REQUESTS.md`.

**Where things live.** All paths are under `03_Brand_Identity/shared/design-system/`.
- Tokens: `tokens.json` → `component.*`
- Web: `css/components.css` (`.px-*`)
- Flutter: `flutter/lib/src/components/` + the generated theme
- Docs: `docs/index.html#/<page>`. The hub serves it at http://localhost:10012/f/03_Brand_Identity/shared/design-system/docs/index.html. Every page has the same nine sections: Preview, Variants, States, Anatomy, Usage, Do and don't, Tokens, Accessibility, Code.

**"Used on"** comes from `App_Architecture.md` §6.

**Status key**
- **Built**: tokens, web CSS, Flutter and a docs page, with every state shown in light, dark and at 1.3× text.
- **Web only**: there is no Flutter equivalent because the surface is a web page.

The Flutter code isn't compiled yet, because there is no Flutter SDK on this machine. That's a week-1 Phase 07 spike.

## Inventory
| Component | Used on | Docs page | Web | Flutter | Status |
|---|---|---|---|---|---|
| Button (filled, tonal, outlined, text, danger) | S02–S06, SYS-perm, S10-folder, S11-dialogs, S12, S12-more, S13, S16, S17, S21, S32, S34, T3, T4, S62, S62-icon, ICON, S63, S40–S42, A01–A04, W01–W03 | `#/button` | `.px-btn--*` | theme + `PlixLift`, `PlixButtonStyles.tonal/danger` | Built v0.1.2 (final) |
| Scan button | S10, S11, S12, S30 | `#/scan-button` | `.px-fab` (no label child) | `PlixScanButton` | v0.2.2: 56 dp white circle beside the nav capsule (Mikky's locked nav) |
| Navigation bar | S10, S11, S30, S50, S60 | `#/navigation-bar` | `.px-navrow` > `.px-nav` + `.px-nav__lens` | `PlixNavBar` in `PlixNavDock` | v0.2.6: full-width Liquid Glass capsule with labels, Orchid glass lens, Scan floating above (Mikky n009 S1, 2026-11-08). v0.2.7 motion: L1 droplet stretch (two edge springs, the lens stretches like a droplet; Scan falls into the bar and rises back on a neck; Mikky n010 L1, 2026-11-08). Web `_shared/nav.js`, live demo `docs/nav-motion.html` |
| Text field | S06, S10-folder, S11-dialogs, S12-more, S34, S63, S40, S42, W02, W03 | `#/text-field` | `.px-field` | theme `InputDecoration` | Built v0.1.0 |
| Chip | S02, S03, S10, S21, S31, S33, S42 | `#/chip` | `.px-chip` | theme `FilterChip` | Built v0.1.0 |
| Resource card | S30, S41, A01, A02, W01 | `#/card` | `.px-card` | theme `Card` | Built v0.1.0 (thumbnail width token v0.2.0) |
| Bottom sheet | S05, SYS-perm, S21, S34, S62-icon, S40, S41, S42 | `#/bottom-sheet` | `.px-sheet` | theme `showModalBottomSheet` | Built v0.1.0 |
| Tag chip and avatar | S06, S16, S31, S32, S50, T3, T4, S60, S61, S42, W01 | `#/tag` | `.px-tag`, `.px-avatar` | `PlixTagChip`, `PlixTagAvatar` | Built v0.1.0 |
| Rank row | S50 | `#/rank-row` | `.px-rank` | `PlixRankRow` | Built v0.1.0 |
| Snackbar (tier 1) | S12, T1, S13, S32, S43 | `#/snackbar` | `.px-snackbar` | theme `SnackBar` | Built v0.1.0 |
| Celebration toast (tier 2) | S41, T2 | `#/celebration-toast` | `.px-toast` | `PlixCelebrationToast` | Built v0.1.0 |
| Celebration moment (tiers 3–4) | T3, T4, ICON | `#/celebration-moment` | `.px-moment` | composition (`celebration.md`) | Built v0.1.0 |
| **App bar** (CR-01) | S06, S10–S13, S17, S30, S32, S33, S50, S51, S60–S63, A01–A04 | `#/app-bar` | `.px-appbar`, `.px-appbar-large` | `PlixAppBar` (+ `PlixAppBarAction`), `PlixLargeTitleAppBar` | Built v0.2.0 |
| **Tabs with count** (CR-02) | S10, S14, S15, S16, A04 | `#/tabs` | `.px-tabs`, `.px-tab__count` | `tabBarTheme` + `PlixTabLabel` | Built v0.2.0 |
| **Segmented control** | S50, A03 | `#/segmented-control` | `.px-seg` | `PlixSegmented` | Built v0.2.0 |
| **List row** (CR-04) | S04, S10, S11, S12-move, S14–S16, S31, S42, S51, S60, S61, A03, A04 | `#/list-row` | `.px-row`, `.px-sync` | `PlixListRow`, `PlixSyncState` | Built v0.2.0 |
| **Settings row** (CR-05) | S60, S62 | `#/settings-row` | `.px-set`, `.px-set-section` | `PlixSettingsRow`, `PlixSettingsSection` | Built v0.2.0 |
| **Search bar** (CR-06) | S02, S04, S10, S30, S31, S42 | `#/search-bar` | `.px-search` | `searchBarTheme` + `PlixSearchField` | Built v0.2.0 |
| **Dialog / modal** (CR-07) | S10-folder, S11-dialogs, S12-more, S12-move, S62-icon, S63 | `#/dialog` | `.px-dialog`, `.px-dialog-scrim` | `dialogTheme` + `showPlixConfirmDialog` / `showPlixTextFieldDialog` | Built v0.2.0 |
| **Menu and dropdown** (CR-08) | S11, S12, S12-add, S12-more, S17, S21, S31, S32, S32-share, S33, S40 | `#/menu` | `.px-menu`, `.px-field.is-open` | `PlixOverflowMenu`, `PlixDropdownField` | Built v0.2.0 |
| **Checkbox and radio** (CR-09) | S21, S34, S40, S62, S63, A01, W02, W03 | `#/checkbox-radio` | `.px-check` | `PlixCheckboxRow`, `PlixRadioRow` | Built v0.2.0 |
| **Switch** (CR-10) | S62 | `#/switch` | `.px-switch` | `PlixSwitch`, `PlixSwitchRow` | Built v0.2.0 |
| **Banner and prompt card** (CR-11) | Offline everywhere, S10, S30, S50, S60 | `#/banner` | `.px-banner--offline/--error`, `.px-prompt` | `PlixOfflineBanner`, `PlixErrorBanner`, `PlixPromptCard` | Built v0.2.0 |
| **Empty and error state** (CR-12) | S05, S10, S11, S14–S16, S20, S22, S31, S32, S50, S60, S61 | `#/empty-state` | `.px-empty` (+ `--compact`), `.px-inline-error` | `PlixEmptyState`, `PlixInlineError` | Built v0.2.0 |
| **Nav badge and dot** (CR-13) | S10 (Library tab), S16 Requests row, S60 (Me tab) | `#/badge` | `.px-badge` (+ `--dot`, `--inline`) | `badgeTheme` + `PlixNavBadge` | Built v0.2.0 |
| **Progress** (CR-14: linear, storage meter, earn) | S15, S32, S62, imports | `#/progress` | `.px-progress` (+ `--meter`, `--earn`, `--indeterminate`) | `PlixLinearProgress`, `PlixStorageMeter`, `PlixEarnProgress` | Built v0.2.0 |
| **Loading** (skeleton, spinner) | S10, S30 and every list that loads | `#/loading` | `.px-skel`, `.px-spinner` | `PlixSkeleton`, `PlixSkeletonRow`, `PlixSkeletonCard` | Built v0.2.0 |
| **Page grid and session divider** (CR-15) | S12, S13, S21, S40 | `#/page-grid` | `.px-pages`, `.px-page`, `.px-session` | `PlixPageTile`, `PlixSessionDivider`, `PlixDropSlot` | Built v0.2.0 |
| **Shelf** (CR-16) | S30 | `#/shelf` | `.px-shelf`, `.px-shelf-card` | `PlixShelf`, `PlixShelfCard` | Built v0.2.0 |
| **Tag maker** (CR-17) | S06 | `#/tag-maker` | `.px-tagmaker`, `.px-emoji`, `.px-swatch` | `PlixTagMaker` | Built v0.2.0 |
| **App icon tile** (CR-18) | S62 | `#/app-icon-tile` | `.px-icontile` | `PlixAppIconTile` | Built v0.2.0 |
| **Page preview and counter** (CR-19, document preview) | S32, S33 | `#/page-preview` | `.px-strip`, `.px-counter` | `PlixPageStrip`, `PlixPageCounter` | Built v0.2.0 |
| **Profile header and stats** (CR-20) | S60, S61 | `#/profile-header` | `.px-profile`, `.px-stats` | `PlixProfileHeader`, `PlixStat` | Built v0.2.0 |
| **Status, six states** (CR-21) | S12, S41, S60, A01, A02 | `#/status-badge` | `.px-status--*` | `PlixStatus` | Built v0.2.0 |
| **Request card** (CR-22) | S17 | `#/request-card` | `.px-request` | `PlixRequestCard` | Built v0.2.0 |
| **Web page shell** (CR-23) | W01, W02, W03, 404 | `#/web-shell` | `.px-web`, `.px-play-slot` | n/a (Next.js) | Web only, v0.2.0 |
| **Tag sticker** | Share cards 04.01/04.03, banners 17.02–17.05, S06 | `#/tag-sticker` | `.px-tag-sticker` | `PlixTagSticker` | Built v0.2.0 |
| **File import** (scan and import, "upload" in the workflow) | S12, S20, S22 | `#/file-import` | `.px-row--import` | `PlixImportRow` | Built v0.2.0 |

## Contract check (Agent_Deliverables, Phase 05 `Components.md`)
| Asked for | Covered by |
|---|---|
| Buttons, inputs, nav bar | Button, Scan button, Text field, Search bar, Checkbox and radio, Switch, Menu and dropdown, Navigation bar |
| Bottom sheets, modals | Bottom sheet, Dialog (its page has a "Dialog or bottom sheet?" table) |
| Cards, lists, tabs | Resource card, Request card, Shelf, List row, Settings row, Tabs, Segmented control |
| Search | Search bar (+ handle variant) |
| Scan and import, document preview | Scan button, File import, Page grid, Page preview and counter |
| Empty, loading and feedback | Empty and error state, Loading, Progress, Banner and prompt card, Snackbar, Status badge, Nav badge |
| Tag chip, rank row, celebration toast | Tag chip and avatar, Tag maker, Tag sticker, Profile header, Rank row, Celebration toast and moment |

## Orchid budget (v0.2.1)

**Orchid budget (v0.2.1, Mikky).** App surfaces are pure white in light (`background` = `surface` = #FFFFFF) and neutral near-black in dark, with hue-neutral grey containers, lines, fills and skeletons (`primitive.color.grey`). Orchid appears only on: the Scan / primary action, the active nav tab, selected states (tab indicator, checked controls, selected chips, rows and segments), badges and the Me dot, links and text buttons, and celebration moments. Everything else is ink on white: headers, cards, banners, prompt and info cards (grey ground, Orchid action only), empty-state grounds, chips at rest, the You rank row. Tag colours stay on Tags. Never tint a surface, line or card with Orchid; the plum `neutral` ramp is for brand and marketing outputs only.

## Patterns Phase 06 applies the same way everywhere
These are compositions, not new components.
- **Sign-in gate and resume:** the bottom sheet.
- **Offline:** the banner plus inline reasons on disabled actions.
- **The S12 session divider.**
- **Status:** always an icon and words.
- **Tag display:** colour, emoji and handle together.
- **Nav padding (v0.2.6):** lists end with 112 dp (`--plix-nav-capsule-list-bottom-pad`), or 188 dp where Scan shows (`list-bottom-pad-scan`), so nothing finishes under the glass bar or Scan. App screens: `.app-pad`.
- **Empty states:** hero or compact, with at most 2 actions.
- **Counts and plurals:** every number shown goes through `PlixFormat` (Flutter) or `fmt` / `cn` (docs): "1 student", "0 students", "99,999", badges cap at "99+". Tabular figures.
- **Long text:** names never truncate (handles wrap, the chip grows); document titles clamp at 2 lines in rows and cards. Check any new screen against the docs **Stress test** page (`#/stress-test`): Worst case, One, Empty, 300 pages, and 1.3×.

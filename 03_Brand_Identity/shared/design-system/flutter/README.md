# plix_design_system (Flutter)

Generated from `../tokens.json` by `../build.mjs` (v0.2.2). **Don't edit `lib/src/generated/`**; edit tokens.json and rebuild.

```yaml
# app pubspec.yaml
dependencies:
  plix_design_system:
    path: ../03_Brand_Identity/shared/design-system/flutter   # or copy the folder into the app repo
```
```dart
import 'package:plix_design_system/plix_design_system.dart';
MaterialApp(theme: plixTheme(Brightness.light), darkTheme: plixTheme(Brightness.dark));
```

| File | What |
|---|---|
| `generated/plix_tokens.g.dart` | `PlixPalette`, `PlixTagColors`, `PlixSpace`, `PlixRadius`, `PlixTilt`, `PlixOpacity`, `PlixDurations`, `PlixEasing`, `PlixMotion` (+ `PlixMotion.of(spec, reduce:)`), `PlixIcon`, `PlixFont` |
| `generated/plix_type.g.dart` | `PlixType` (15 roles, `PlixType.tabular`) |
| `generated/plix_theme.g.dart` | `PlixColorSchemes`, `PlixTheme` (ThemeExtension, now with `navSurface`, `navIcon`, `navActive`, `navBadge`), `PlixNavPaint` (capsule shadow + G1 lens, per theme), `plixTheme(Brightness)` |
| `generated/plix_components.g.dart` | `PlixC`: every numeric `component.*` value (sizes, counts, durations). Widgets read sizes here, never literals |
| `generated/plix_icons.g.dart` | `PlixIcons`: the Phosphor keys of icons.md §4 (`PlixIcons.search`, `PlixIcons.searchFill`, …) from `primitive.icon.phosphor.map`, via `phosphor_flutter` 2.1.0 (v0.2.2) |
| `generated/plix_celebration.g.dart` | `PlixHaptic` + `plixHaptic()`, `PlixHaptics`, `PlixCelebrations` (micro/small/big/huge) |
| `components/` | `PlixNavBar` + `PlixNavDock` (v0.2.2 nav), `PlixTagAvatar`, `PlixTagChip`, `PlixScanButton`, `PlixLift`, `PlixRankRow`, `PlixCelebrationToast`, plus the v0.2.0 library below |
| `fonts/`, `assets/icons/` | v0.2.5: Inter 400–800 + Inter Display 600–800 TTFs (the app face; `PlixType` uses Inter Display from 20 sp) and Plix Sans TTFs (brand face, `PlixFont.brand`, share cards only), OFL texts included; v0.2.9: `PlixEmoji-Regular.ttf`, Noto Color Emoji COLRv1 subset to the Tag picker's emoji (73 KB, OFL 1.1, `fonts/SOURCES.md`), used by `PlixEmoji.style` for Tag emoji from 28 pt; `assets/icons/` holds the retired Hugeicons-era nav + custom SVGs (history, no widget uses them since v0.2.2) |

**Not verified yet:** this package hasn't been compiled. There was no Flutter SDK on the machine that generated it. It targets Flutter ≥ 3.29 (v0.2.0 adds `TabBarThemeData`) (`WidgetStateProperty`, `CardThemeData`, `DialogThemeData`, `Color.withValues`, `PredictiveBackPageTransitionsBuilder`). The first Phase 07 build spike must:
1. run `flutter analyze` and fix any API drift;
2. check that `flutter_svg` renders the 05b peel (`<clipPath>`);
3. check the Phosphor glyphs (`phosphor_flutter` 2.1.0 icon fonts, Regular + Fill) against the web's `@phosphor-icons/core` 2.1.1 SVGs at 24 dp on a 2x budget phone, and that the Fill weight cross-fade has no baseline jump;
4. check the haptics on a real device, with system touch feedback on and off.

## v0.2.0 widgets

**Not compiled: no Flutter SDK on this machine.** Written against Flutter 3.29 (v0.2.2: icons are Phosphor via `plixGlyph(PlixIcons.<key>, color)`, an `Icon` from `phosphor_flutter`; `hugeicons` is gone); run `flutter analyze` first in the Phase 07 spike. The theme (`plixTheme`) now also styles tabs, segmented buttons, switches, checkboxes, radios, progress, search bars, menus, dropdowns, badges, dialogs and list tiles. `PlixButtonStyles.tonal(context)` / `.danger(context)` fix `FilledButton.tonal` inheriting the filled rim, and give Material a danger button.

**Illustration assets:** widgets that show 05b art (`PlixPromptCard`, `PlixEmptyState`, `PlixAppIconTile`) load `illustration/<id>.svg` and `illustration/<id>-dark.svg` from the **app's** bundle. Copy `05b_Illustration/svg/` into the app as `illustration/` and list it under `flutter: assets:`. The files stay untouched.

| Widget | File | Use |
|---|---|---|
| `PlixAppBar`, `PlixAppBarAction` | `plix_app_bar.dart` | `appBar: PlixAppBar(title: 'MTH 101 notes', onBack: () => Navigator.maybePop(context), overflow: PlixOverflowMenu(items: [...]), scrolled: s)` |
| `PlixLargeTitleAppBar` | `plix_app_bar.dart` | `CustomScrollView(slivers: [const PlixLargeTitleAppBar(title: 'Library'), ...])` |
| `PlixTabLabel` | `plix_tabs.dart` | `Tab(child: PlixTabLabel(label: 'Shared with me', count: 3, selected: i == index))` |
| `PlixSegmented<T>`, `PlixSegment<T>` | `plix_segmented.dart` | `PlixSegmented(segments: [PlixSegment(value: 0, label: 'This month'), PlixSegment(value: 1, label: 'All time')], selected: p, onChanged: setP)` |
| `PlixListRow`, `PlixRowThumb`, `PlixRowIcon`, `PlixSyncState` | `plix_list_row.dart` | `PlixListRow(leading: PlixRowThumb(child: page), title: 'MTH 101 notes', meta: '2.1 MB · 18 pages', sync: PlixSyncState.waiting)` |
| `PlixImportRow` | `plix_list_row.dart` | `PlixImportRow(fileName: 'week3.pdf', progress: 0.4, sizeLabel: '0.8 of 2.1 MB', onCancel: cancel)` |
| `PlixSettingsSection`, `PlixSettingsRow` | `plix_settings_row.dart` | `PlixSettingsRow(label: 'Wi-Fi-only backup', switchValue: wifi, onSwitchChanged: setWifi)` |
| `PlixSearchField` | `plix_search_field.dart` | `PlixSearchField(hint: 'Search for a handle', handle: true, onChanged: q)` |
| `PlixDialog`, `showPlixConfirmDialog`, `showPlixTextFieldDialog` | `plix_dialog.dart` | `await showPlixConfirmDialog(context, title: 'Delete account', body: '…', confirmLabel: 'Delete account', destructive: true)` |
| `PlixOverflowMenu`, `PlixButtonMenu`, `PlixMenuItem`, `PlixDropdownField<T>`, `PlixDropdownEntry<T>` | `plix_menu.dart` | `PlixButtonMenu(label: 'Add pages', items: [PlixMenuItem(label: 'Scan', onSelected: scan), PlixMenuItem(label: 'Import', onSelected: import)])` |
| `PlixCheckboxRow`, `PlixRadioRow<T>`, `PlixSwitch`, `PlixSwitchRow` | `plix_selection.dart` | `PlixCheckboxRow(label: 'I made this, or I have the right to share it.', value: ok, onChanged: setOk)` |
| `PlixOfflineBanner`, `PlixErrorBanner`, `PlixPromptCard` | `plix_banner.dart` | `const PlixOfflineBanner()` · `PlixPromptCard(art: 's30-finish-picks', title: 'Finish your picks to see better matches.', actionLabel: 'Continue', onAction: go, onDismiss: hide)` |
| `PlixEmptyState`, `PlixInlineError` | `plix_empty_state.dart` | `PlixEmptyState(art: 's14-empty-saved', headline: 'Save resources from Explore.', compact: true)` |
| `PlixNavBadge` | `plix_badge.dart` | A badge on a row or icon button (`PlixNavBadge(count: 3, child: requestsIcon)`). The nav's own 16 dp badge is drawn by `PlixNavBar(libraryBadge:)` |
| `PlixLinearProgress`, `PlixStorageMeter`, `PlixEarnProgress` | `plix_progress.dart` | `PlixEarnProgress(current: 62, target: 100)` → "62 of 100 students" |
| `PlixSkeleton`, `PlixSkeletonRow`, `PlixSkeletonCard` | `plix_skeleton.dart` | `ListView(children: const [PlixSkeletonCard(), PlixSkeletonCard()])` |
| `PlixPageTile`, `PlixSessionDivider`, `PlixDropSlot` | `plix_page_grid.dart` | `PlixPageTile(pageNumber: 3, isNew: true, child: pageImage)` · `PlixSessionDivider(label: 'Tue 9:00')` |
| `PlixShelf`, `PlixShelfCard` | `plix_shelf.dart` | `PlixShelf(title: 'Popular', onSeeAll: all, children: [PlixShelfCard(title: t, meta: m, thumbnail: p)])` |
| `PlixTagMaker` | `plix_tag_maker.dart` | `PlixTagMaker(emojis: set, emoji: e, color: c, handle: '@tolu', onEmojiChanged: setE, onColorChanged: setC)` |
| `PlixAppIconTile`, `PlixAppIconState` | `plix_app_icon_tile.dart` | `PlixAppIconTile(name: 'Aww Tag', state: PlixAppIconState.notYet, earnLine: 'Earn this icon by helping 100 students.', current: 62, target: 100)` |
| `PlixPageStrip`, `PlixPageCounter` | `plix_page_strip.dart` | `PlixPageStrip(pages: firstThree, totalPages: 18)` · `PlixPageCounter(current: 3, total: 18)` |
| `PlixProfileHeader`, `PlixStat` | `plix_profile_header.dart` | `PlixProfileHeader(emoji: '🦊', color: PlixTagColors.butter, handle: '@ade', stats: [PlixStat(value: '#142', label: 'Rank')])` |
| `PlixStatus`, `PlixStatusKind` | `plix_status.dart` | `const PlixStatus(kind: PlixStatusKind.needsFix)` |
| `PlixRequestCard` | `plix_request_card.dart` | `PlixRequestCard(senderEmoji: '🐙', senderHandle: '@tolu', senderColor: PlixTagColors.aqua, title: t, meta: '2.1 MB · 18 pages', onAccept: a, onDecline: d, onBlock: b, onReport: r)` |
| `PlixTagSticker` | `plix_tag_sticker.dart` | `PlixTagSticker(emoji: '🦊', handle: '@ade', color: PlixTagColors.butter)` (share cards, S06; never in app chrome) |

Assumed copy (not in voice-and-tone yet, flagged for the copy-deck owner): the list-row sync words "Backed up", "Waiting for Wi-Fi", "Couldn't back up"; the storage meter "Almost full"; Tag maker section labels "Emoji" and "Colour"; menu "More options", "Dismiss", "Clear search".

## v0.2.2 nav and icons (Mikky's locked nav, 2026-11-06)

**Not compiled: no Flutter SDK on this machine.** Run `flutter analyze` first. Material's `NavigationBar` can't float, slide a lens or show the Tag, so the app uses `PlixNavBar`; `navigationBarTheme` only keeps a stray `NavigationBar` on the capsule's colours (icon-only, no pill).

| Widget | File | Use |
|---|---|---|
| `PlixNavBar`, `PlixNavTab`, `PlixNavMe` | `plix_nav_bar.dart` | `PlixNavBar(selected: tab, onSelected: setTab, libraryBadge: 2, me: PlixNavMe(emoji: '🐙', color: PlixTagColors.aqua, handle: '@tolu'))`. E1 capsule (opaque, no border, `PlixNavPaint.shadow`), G1 lens (`CustomPainter`: gradient + white inset rim), M1 slide (`AnimatedPositionedDirectional`, 200 ms; instant under Remove animations). Regular → Fill glyph cross-fade in `navActive`. TalkBack: "Library, 2 new", "Me, @tolu", selected; long-press tooltip (500 ms, never switches) |
| `PlixNavDock` | `plix_nav_bar.dart` | `Stack(children: [page, Positioned(left: 0, right: 0, bottom: 0, child: PlixNavDock(bar: navBar, scan: PlixScanButton(onPressed: scan, visible: tab == PlixNavTab.library \|\| tab == PlixNavTab.explore)))])`. 16 dp margins, 8 dp gap, 12 dp above the gesture band; the Scan slot is always reserved. End lists with `PlixC.navCapsuleListBottomPad` (100) |
| `PlixScanButton` | `plix_scan_button.dart` | `PlixScanButton(onPressed: scan, addPages: isS12, visible: !snackbarShowing)`. A 56 dp white circle, ink Phosphor `scan` (S12: `file-plus`, "Add pages"), the capsule's shadow, no rim or Lift. **API change:** `extended` is gone (the circle never extends); `visible` is new |

Phosphor credit (MIT, required on the in-app Licences page; `showLicensePage` picks up the package LICENSE): "Icons by Phosphor Icons (phosphoricons.com), MIT License, © 2023 Phosphor Icons." The `phosphor_flutter` package's own LICENSE reads "Copyright (c) 2020-2021 Phosphor Icons".

Hugeicons (retired for the app 2026-11-06) is history; its credit line stays only where the brand guide or print still use it.

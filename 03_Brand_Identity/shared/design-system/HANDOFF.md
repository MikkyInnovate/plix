# P4d Design system (the gate): HANDOFF

## 2026-11-04 · Design System Agent

**Status:** delivered, waiting on **Mikky's approval** (gate). Version **0.1.0**.
**Open it:** `shared/design-system/index.html` (11 sheets, light + dark at 360 dp, live nav and celebration demos). Screenshots: `sheet-1280.png`, `sheet-375.png`.

### Delivered (P4d row, Agent_Deliverables.md)
| Contract item | Path | Check |
|---|---|---|
| tokens.json: colour, type scale, spacing, radii, elevation, motion, light + dark, **three tiers** | `tokens.json` (primitive → semantic → component) | Every hex traced to `colour.tokens.json`, plus one from `05b/style.md`. No new colours invented |
| **Haptics tokens** | `tokens.json` → `primitive.haptic`, `semantic.haptic` | Light only; Flutter + Android mapping |
| **Celebration tier spec** (micro, small, big, huge: motion, haptic, copy, art) | `celebration.md` + `component.celebration` + `PlixCelebrations` | Copy verbatim from voice-and-tone §4.10. Art = real 05b files (#56, #39, #57, #60) |
| Exports: **Flutter** ThemeData + ThemeExtension | `flutter/` package `plix_design_system` (`lib/src/generated/*.g.dart` + 5 widgets) | Generated. **Not compiled** (no Flutter SDK here; see below) |
| Exports: **CSS variables** | `css/tokens.css`, `css/fonts.css`, `fonts/` (+ `css/components.css`) | Lint-clean |
| Generator (reproducible) | `build.mjs` → `node shared/design-system/build.mjs` | Also writes `contrast-report.json` and `sheet-data.js`. **Fails the build under 4.5:1 / 3:1** |
| Contrast passes, computed in code | `contrast-report.json` | **74 pairs, all pass.** Lowest text pair: white on Orchid 500 at 4.64 (Scan, toast: text ≥ 14 sp). Field border moved to `neutral.500` (new `field-border` role) so it passes 3:1 |
| Design-system sheet: tokens, buttons, inputs, chips, cards, sheets, nav bar (Scan extended + shrunk), Tag chip, rank row, celebration toast, every state | `index.html` | Playwright at 1280 and 375: **no JS errors, no horizontal scroll**. Interactions tested: Scan shrinks on scroll down and grows on scroll up, hidden on Leaderboard/Me, all 4 tiers play and fire their haptic marker |
| CHANGELOG with versioning | `CHANGELOG.md` | semver rules written |
| Skill `plix-design-system` | `Plix/.claude/skills/plix-design-system/SKILL.md` | **Test:** `_tests/s50-leaderboard/` (S50 Top contributors, light + dark): lint clean, screenshots in the folder |
| Skill `plix-brand-asset-builder` | `Plix/.claude/skills/plix-brand-asset-builder/` (SKILL.md, `presets.json` from audit §C, `scripts/asset.mjs`) | **Test:** `_tests/09-01-og/` (09.01 W01 OG). Check passes, exported 1200 × 630 at 59 KB and 2400 × 1260 at 140 KB. A negative test confirmed it blocks a wrong logo ground and banned copy |
| Shared lint (both skills) | `lint.mjs` | Catches hex/rgb/named colours, other fonts, unknown `--plix-*`, Dart colour literals, exclamation marks and banned words |

### Mikky's decisions applied (via PM, 2026-11-04)
- **No Material 3 indicator pill.** `indicatorColor: transparent`. Selection shows as the filled glyph, primary icon and ink 700 label.
- **The Me tab shows the person's own Tag** when signed in: 22 dp, −8°, a hairline ring at rest and a 2 dp primary ring with a surface gap when selected. Guests see the outline Me icon. Both states are on sheet 08 and in the S50 test.
- Icons approved as-is. No Hugeicons Pro.
- Uses the current re-rendered logo files in `shared/brand/logo/`.
- **Earned-icon thresholds proposed** in `celebration.md`:
  - Icon 1 (#69): **helped 25 students**
  - Icon 2 (#70): **helped 100 students**
  - Both use a lifetime counter that never goes down and are never taken back (M18).

### Decisions I made (small; Mikky can overrule)
- **Superseded by v0.1.2: buttons and Scan are pills** (see buttons/HANDOFF.md). Other controls use the Tag corner (0.32 × height): button 16, Scan 18, chip 10. Sheets and celebration moments use the 22 dp sticker backing radius. That's where the system rhymes with logo B and the 05b art.
- **Elevation:** tone first, then a single flat (2, 3) offset in `sticker-shadow`, only on things that float (Scan, toast, dragged page). No blur anywhere.
- **Motion:**
  - Material 3 published curves throughout.
  - `sticker-settle`, the only overshoot, is reserved for the Tag and stickers.
  - Remove animations swaps everything for a 150 ms linear cross-fade.
- **Haptics:**
  - light on page added, published and tier 3
  - light × 2 for tier 4
  - tick on reorder
  - nothing else
- **New semantic roles** built from existing primitives: `field-border`, `highlight-new`, `sticker-shadow/backing/cut`, `skeleton`, `inverse-*`. Plus `neutral.1000` (`#0B070B`), which was already the M3 dark `surfaceContainerLowest`.
- **Card thumbnails are paper** (white) in dark mode too, because a scan is paper.
- **The squirrel orange** stays only as M3 `tertiary` (locked in `colour.tokens.json`). No component uses it.

### Open questions for Mikky
1. **Approve the gate:** tokens v0.1.0 and the sheet.
2. **Earned-icon thresholds: 25 and 100 students helped?** Should a removed resource lower that lifetime counter? I recommend no; FR-LDB-03 only removes the *point*. And should A03 fraud reversals happen before an icon is granted?
3. **The earned-icon moment needs a copy-deck line.** Proposal: "You earned a new app icon. You've helped 25 students 🎉".
4. **Dark status containers** (TOKEN-REQUESTS): accept neutral 800, or have the colour owner add tinted hexes?
5. **Tier-2 toast art:** raise 05b #76 `push-live` to P1, or commission a `toast-live` micro sticker?
6. **The Me tab when signed in:** is 22 dp with a ring readable enough as a tab on a real budget phone? I checked it only in Chromium.

### Not done / limits (honest)
- **The Flutter package wasn't compiled.** There's no Flutter or Dart SDK on this machine. It targets Flutter ≥ 3.27. Phase 07's first spike must:
  - run `flutter analyze`
  - check `flutter_svg` on the filled nav icons and the 05b peel `<clipPath>`
  - check `HugeIcon(strokeWidth: 1.75)` on a 2x device
  - check haptics with system touch feedback on and off
- **Not checked on a real device.** Contrast, the 12 sp meta text and 1.3× font scale were checked in code and Chromium only.
- **Hub:** I didn't edit `hub/hub.config.json` (PM-owned). **The PM should add** `03_Brand_Identity/shared/design-system/index.html` (page), `celebration.md`, `CHANGELOG.md`, `HANDOFF.md` and the two `_tests/` folders.
- **Not touched** (PM-owned): Decision_Log, Roadmap, TRACKER, README status line.
- **Phase 05 still needs components** that aren't here yet:
  - a segmented control (requested)
  - an app bar
  - list rows and settings rows
  - a dialog
  - a progress / storage meter
  - the page grid (S13)
  - the moment component in Flutter
  - the share cards (04.x) via the asset builder

### What the next agent must know
- **Edit only `tokens.json`, then run `node shared/design-system/build.mjs`.** Never hand-edit `css/tokens.css`, `*.g.dart` or `sheet-data.js`. Bump the version and add a CHANGELOG entry.
- Every screen or asset agent loads **`plix-design-system`**; every brand-asset agent also loads **`plix-brand-asset-builder`**; both run `lint.mjs`. Missing values go to `shared/TOKEN-REQUESTS.md`.
- The sheet loads 05b art live from `05b_Illustration/svg/`. If 05b renames a file, update `index.html` and `component.celebration.*.art`.

---

## Update 2026-11-04 · v0.1.1 · Ship Six (PM)
- **Earned icons:** the 25/100 proposal is replaced in `celebration.md` by Mikky's Ship Six:
  - Peek Tag: 1 published
  - Blep Tag: helped 5
  - Wink Flat: 5 sent
  - Dog-ear Tag: 10 published
  - Chill Tag: 100 pages
  - Aww Tag: helped 100

  These are running totals and never go down. **Every icon is flat, and there's no gloss rung** (Mikky's correction).
- **Earned-icon moment drafted** (tier 3): "You earned the {icon} icon 🎉" plus a reason line ("You've helped 5 students. It's in Settings › App icon."), with **Use it** / **Not now** buttons. Push: "You earned the {icon} icon". It also has rules for when it lands with another moment: Peek replaces the tier-2 toast, and Blep rides inside the first-point tier-3 moment.
- **Accepted by the PM:** dark status containers stay on neutral 800, and the tier-2 toast art is `s41-live`. TOKEN-REQUESTS rows 1 and 3 are closed.
- `build.mjs` re-run (v0.1.1, 74/74 contrast pass). The sheet was re-checked at 1280 and 375: no errors, no horizontal scroll. `CHANGELOG.md` has the v0.1.1 entry.
- **The earned-icon questions above are now superseded.** Still open:
  - the copy-deck owner approves the moment lines
  - Mikky confirms the points vs counter split (FR-LDB-03) and counting openers after the farm check (A03)
  - `05b_Illustration/app-icons/src/kept.json` still lists the dropped gloss rungs, so the 05b owner should remove them

---

## 2026-11-04 · Design System Docs builder (docs website)

**Why:** Mikky asked for the design system as a standard docs website (like Material 3, Polaris or Primer), not a brand-document sheet. The old `index.html` sheet is kept as it was.

### Delivered
| Item | Path |
|---|---|
| Docs site (static, no build step, hash routing, 30 pages) | `docs/index.html` + `docs/docs.css`, `docs/docs.js`, `docs/pages-*.js` |
| Data generator, keeps the site in sync with tokens | `docs/build-docs.mjs` → `docs/docs-data.js` (reads tokens.json, contrast-report.json, css, celebration.md, CHANGELOG.md, flutter/, icons, 05b) |
| How to rebuild | `docs/README.md` |
| Screenshots | `docs/_shots/` (Overview, Colour, Button, Navigation bar at 1280 and 375, light and dark, plus the mobile drawer) |
| Token requests | 4 rows added to `shared/TOKEN-REQUESTS.md` (empty state, dialog, status badge, card thumbnail width) |

**Pages:** Getting started (Overview, How to use, Changelog) · Foundations (Colour, Typography, Spacing, Radius, Elevation, Iconography, Illustration, Motion, Haptics) · Components (Button, Scan button, Text field, Chip, Resource card, Bottom sheet, Navigation bar, Tag chip and avatar, Rank row, Snackbar, Celebration toast, Celebration moment, Empty state, Dialog, Status badge), each on the same nine-section template · Patterns (Celebration tiers, Earned app icons, Empty states).

### Checks (real output)
- Playwright: 30 routes × 1280/375 × light/dark: 0 console errors or warnings, 0 failed requests, 0 broken images, no horizontal scroll.
- Interactions: theme switch (also swaps 05b art to `-dark`), search and Enter, mobile drawer, nav phone (tab switch, Scan hidden on Leaderboard/Me, shrinks on scroll down and grows on scroll up, guest/signed-in), code copy, TOC, deep links, reduced motion (150 ms linear cross-fade).
- `node lint.mjs docs/index.html docs/docs.css`: clean.

### What the next agent must know
- **After any token change:** `node build.mjs`, then `node docs/build-docs.mjs`. The second refuses to run if the CSS or contrast report are from another version.
- **Button redesign (PM, 2026-11-04):** every button on the site is drawn only from `component.button` and the `.px-btn` classes. No docs-side button styles, so the new style needs only a token and CSS change. The Button page carries a "style under review" note to remove afterwards.
- Docs chrome uses Plix neutral primitives and system UI body text (two `lint-ok` lines for the system and code fonts). Previews use `css/components.css` untouched.
- Empty state, Dialog and Status badge are marked "proposed" or "web only": they're compositions of existing tokens until the requested component tokens exist.
- Flutter has no danger button style in `plixTheme`; the docs show mapping `cs.error` / `cs.onError` explicitly. Worth adding in `build.mjs`.

### Not done / for the PM
- **Hub:** not touched (rule). Please add `03_Brand_Identity/shared/design-system/docs/index.html` to `hub/hub.config.json`, ideally in place of the old sheet's slot.
- README, Decision_Log, Roadmap and TRACKER not touched (rule). No deploy.
- Open question for Mikky: is `displaySmall` (32/800) right for one-line empty states? It's what tokens.json says, but it's heavy for "Save resources from Explore." (TOKEN-REQUESTS).

## Update 2026-11-04 · v0.1.2 · Final button (Plix Button Designer)

- Pill buttons with a tinted conic rim and the `lift` shadow on the filled button and Scan; every other button is a flat pill.
- New tokens: `rim`, `rim-highlight`, `lift-key`, `lift-ambient`, `elevation.lift`, `radius.button`, `button.press`. Also `radius.fab` → full.
- Flutter adds `PlixLift`, `PlixPress` and `PlixTheme.liftShadow()`.
- Full detail, checks and open items: `buttons/HANDOFF.md` and `CHANGELOG.md` 0.1.2.
- The filled button stays `primary` (600), not 500, so Scan remains the only Orchid 500 control. This needs Mikky's confirmation.
- The `plix-design-system` skill and `brand/foundations/colour.md` still say "no pills, no blur". They weren't edited here; the PM or skill owner should update them.

## Update 2026-11-05 · v0.2.0 · Component library (Design System Agent, Phase 05 Step 2)

**Delivered.** 31 new `component.*` token groups + `card.thumbnail.width`; `.px-*` CSS for each; Flutter theme entries + 23 hand-written widget files + `PlixFormat`; a nine-section docs page per component (54 docs routes); 14 new contrast pairs (102, all pass, lowest UI pair 3.29). All 29 TOKEN-REQUESTS rows closed. CHANGELOG + docs Changelog at 0.2.0; `05_Design_System/Design_Tokens.md` and `Components.md`; `plix-design-system` skill at v0.2.0. Progress: `docs/PROGRESS.md`.

**Checks (real output).** `node lint.mjs` on docs, CSS, flutter and _tests: 52 files clean. `node build.mjs`: all contrast pairs pass. Playwright: 54 routes × 1280/375 × light/dark = 216 runs, 0 console errors, 0 failed requests, 0 broken images, no horizontal scroll; every component page has 9 sections. `_tests/s50-leaderboard` at 1280 and 375: 0 errors, no horizontal scroll. Stress page: 5 data states × 2 widths × light/dark/1.3×: nothing overflows or squashes.

**Craft pass (emil-design-eng + break-ui) changed:**
- Dialog enters on `snackbar-enter` 200 ms ease-out from scale 0.96, centred; menus grow from their trigger (`--px-origin`, `.px-menu--from-start/--from-above`) from 0.95; tab indicator moves on `state-change`; indeterminate progress linear. No second squish (Lift stays the only one).
- Sticky hover cancelled on touch (`@media (hover: none)`).
- `PlixFormat` (Flutter) and `fmt/pl/cn` (docs): grouped, pluralised counts everywhere (tabs, badge 99+, earn progress, page strip, rank row "1 pt").
- flex-shrink 0 on Tag chips, avatars, counts, badges, row leads, status; `minmax(0,1fr)` text columns (card, card body, rank).
- Names never truncate (typography.md wins over break-ui): handles wrap and the Tag chip grows (Flutter minHeight). Row and card titles clamp at 2 lines, shelf at 3.
- Stress fixes: page strip no longer scrolls (tiles shrink, "+297 pages" always visible, CSS + Flutter); profile stats 4-up or 2 × 2, never 3 + 1 (`stats.min-cell` 72 → 96, Flutter FittedBox); earn value never wraps; two snackbar actions drop together under a long message; nav icon anchors its badge; lone page tiles fill their cell.
- New docs page: Patterns → Stress test (`#/stress-test/worst`).
- Disagreements logged in TOKEN-REQUESTS.md (motion > 300 ms, uniform press scale, dialog borrowing snackbar motion, name truncation, no handle limit, lint `Colors.` false positive).

**Not finished.**
- Flutter is uncompiled (no SDK on this machine); needs `flutter analyze` first thing in Phase 06.
- Flutter: the Material Badge has no ring; dialog width tokens aren't applied directly (theme insetPadding approximates them); two-action snackbar overflow is CSS-only (Flutter's SnackBar handles one action).
- At 1.3× with worst-case data, a list row's sync label leaves the title about 85 px; readable, but worth a look on device.
- Copy not yet in the voice deck: "Backed up", "Waiting for Wi-Fi", "Couldn't back up", "Almost full", "Back up", "Folder name / Create", the 404 headline, the W02 legal wording, the "Hidden" meaning.

**For the PM.** The hub config wasn't touched (rule): please add `docs/index.html`, `05_Design_System/Components.md` and `Design_Tokens.md`. `App_Architecture.md` §6 still says v0.1.1 "No" for these components; its owner should regenerate it. `_tests/s50-leaderboard` should switch from its interim chips to `.px-seg`. TRACKER/README not touched. No deploy, no push.

## Update 2026-11-05 · v0.2.1 · White app, Orchid budget (Design System Agent)

- **Why:** Mikky wants a neat white app where Orchid shows only in a few places. App surfaces came from the plum-tinted `neutral` ramp, so screens read lavender.
- **Changed:**
  - New `primitive.color.grey` (R = G = B).
  - Every app semantic surface, line, fill, skeleton and ink role, plus the Material 3 surfaces, now maps to the grey ramp. Light `background` is #FFFFFF; dark is #111111 / #1A1A1A.
  - `prompt-card.bg` → `surface-container-low`, and `rank-row.you-pinned` is now neutral (CSS + Flutter `PlixPromptCard` / `PlixRankRow`).
  - The Orchid budget rule is in `tokens.json` (`semantic.color.$orchid-budget`), the docs Colour page, Components.md, Design_Tokens.md and the skill.
  - Full old → new values are in CHANGELOG 0.2.1.
- **Checks:**
  - `build.mjs`: 102/102 contrast pairs pass. Lowest text pair is 4.64, lowest UI pair 3.31 light / 3.55 dark.
  - Lint: 52 files clean.
  - Playwright: 54 docs routes × 1280/375 × light/dark, 0 problems.
  - S10 `a-pile.html` in light and dark: the lavender is gone. The only hue left is the badge, the Me Tag, the live status and the tab/nav selection.
- **Screen-level, for the purple audit:**
  - `UI_Screens/_shared/pile.css:7` draws the sheet edge with `--plix-neutral-300`, which is plum-tinted. Switch it to `--plix-line-strong`.
  - `_shared/app.css:41–55` paper art uses `--plix-neutral-*`. Switch it to `--plix-grey-*` or the roles.
  - The 05b micro art in prompt cards carries its own pink ground. That's art I wasn't allowed to touch, so it shows as a pink tile on the grey card.
- **Brand freeze (follow-up, approved):** `css/tokens-brand.css` is the frozen v0.2.0 tokens, plus `--plix-grey-*` aliases to the plum neutrals. Every brand template, generator (`_src/*.mjs`, `email.mjs`, Python builders), the guide and the brand-asset skill scaffolder now link it; that's 397 files and 0 left on `tokens.css`. Verified: 17.05 R1 is pixel-identical, 09.01 is within JPEG noise, the 15.02 control is identical (app tokens would shift it), and the guide is pixel-identical to the v0.2.0 baseline with 0 errors. No finals re-exported. **Rule from now on:** brand work links `tokens-brand.css`; app work links `tokens.css`. Never regenerate or edit `tokens-brand.css`. A brand change is a deliberate new snapshot.
- **Brand (before the freeze):** I didn't edit any brand or marketing file. But the guide and the live brand HTML templates link the same `css/tokens.css`. They'll show the new greys when re-rendered unless they pin a v0.2.0 snapshot (I saved one in my scratchpad). Exported PNGs are unchanged.

## Update 2026-11-06 · v0.2.2 · Locked nav + Phosphor (Design System Agent)

**Status:** delivered. Mikky's locked nav (E1 Clean white + G1 lens + M1 slide, `06_Mobile_App/UI_Screens/_nav-round/README.md`) and Phosphor (icons.md §4) are now the design-system default. See `CHANGELOG.md` 0.2.2 for the full list. Nothing in `06_Mobile_App/` was edited.

### Delivered
| Item | Path | Check |
|---|---|---|
| Tokens: `primitive.icon.phosphor`, roles `nav-surface` / `nav-icon` / `nav-active` / `nav-badge`, `component.nav-capsule`, `component.nav-lens` | `tokens.json` → `node build.mjs` | Builds clean; 114 contrast pairs, all pass (lens pairs composited: 5.85 light / 4.22 dark) |
| Web: `.px-navrow`, `.px-nav` + `.px-nav__lens`, `.px-fab` circle, badge, Me avatar, tooltip, states, reduced motion | `css/components.css` | Lint clean. Legacy markup still draws the retired bar/pill (scoped with `:where()`, same specificity) |
| Flutter: `PlixNavBar`, `PlixNavTab`, `PlixNavMe`, `PlixNavDock`, `PlixScanButton` (white circle), `PlixIcons` (gen), `PlixNavPaint` (gen), theme nav/FAB, 14 widgets moved to `PlixIcons`, `phosphor_flutter: ^2.1.0` | `flutter/` | Lint clean (48 files). Every Phosphor name checked against the 2.1.0 package source. **Not compiled** |
| Docs: Navigation bar, Scan button, Iconography rewritten; phone demo, badge, stress pages, overview, colour/spacing/radius/elevation wording, Flutter code samples | `docs/*.js`, `docs/docs.css`, `docs-data.js` | 54 routes × 375/1280 × light/dark = 216 loads: 0 console errors, 0 broken images, no sideways scroll. Nav page checked by eye at both widths and themes |
| Skill test | `_tests/s50-leaderboard/` (new nav, Scan hidden on Leaderboard, shots re-taken) | Lint clean, 0 errors, no sideways scroll at 1280 / 375 |
| Skill, Components.md, TOKEN-REQUESTS | `Plix/.claude/skills/plix-design-system/SKILL.md`, `05_Design_System/Components.md`, `../TOKEN-REQUESTS.md` | Nav rows 54–77 closed; two new rows (dark badge contrast, `eye-slash` glyph) |

### Brand freeze proof (hard rule)
- `css/tokens-brand.css` sha256 `f005642bf5237f8065bf9c10c5f4c04370941db3123a33293ccc89212a390059`, the same before and after.
- All 384 brand HTML pages were rendered with Playwright (1280 wide, 1× DPR, full page) before any change and again after the last change. **384 / 384 PNG hashes are identical.**
- All 2545 files under `03_Brand_Identity/brand/` have identical sha256s.
- Re-proved after the PM follow-up (badge, glyphs, nav-map, v0.1 sheet): `tokens-brand.css` and the 2545 brand files are unchanged. 381 / 384 pages matched on the first pass. The other 3 (`X2`/`X3`-x-profile in 17.01 and `P1`-x-profile in 02.01) hash differently run to run with identical inputs while the machine was at load average 27–45 (parallel agents). Each one re-rendered to its exact baseline hash on a retry, so 384 / 384 match.

### What the next agent must know
- **Flutter is uncompiled.** Run `flutter pub get && flutter analyze` in `flutter/` first. API change: `PlixScanButton(extended:)` is gone; use `visible:` / `addPages:`.
- **`eye-slash` added** (PM follow-up): `hidden` / `hiddenFill` appended to `06_Mobile_App/UI_Screens/_shared/icons.js` (stock Phosphor 2.1.1, append only; the earlier bytes are unchanged). `docs/build-docs.mjs` now reads icons.js in a `vm` sandbox, so appended keys count.
- **No Hugeicons left in the docs.** The last 13 names map to Phosphor in `docs.js` `HZ2PH`. Ten glyphs icons.js doesn't carry (file, flag, hard-drives, lock, sign-out, palette, text-aa, prohibit, users, wifi-high) are vendored unmodified in `vendor/phosphor/` (MIT, LICENSE there) and merged by `build-docs.mjs` (`PH_EXTRA`). The only retired glyphs still drawn are deliberate: the Iconography history grid and the retired-bar "Don't" examples.
- **`05_Design_System/navigation-map.html`** (rebuilt with `_src/build-architecture.mjs`, which now takes Phosphor from icons.js; `App_Architecture.md` is byte-identical) and **the v0.1 sheet `index.html`** (sheet 08 + hero) now show the icon-only capsule, lens and Scan circle. The sheet's 52 pre-existing lint findings are v0.1 chrome; this change adds none.
- **Dark badge (fixed, PM call):** dark `nav-badge` is now Orchid 500: the disc is 3.43:1 on the dark capsule and the numerals are 4.64:1, both gated in `build.mjs`.
- `lint.mjs css` flags the frozen `tokens-brand.css` (pre-existing; it isn't in SKIP). Lint your own files by path.

## Update 2026-11-06 · v0.2.3 · 48 dp hit area (Design System Agent)

**Status:** delivered (closes TOKEN-REQUESTS row 50). Controls drawn under 48 dp keep their size and get an invisible, centred 48 × 48 minimum target. Details are in `CHANGELOG.md` 0.2.3. Nothing in `06_Mobile_App/` was edited; the PM merges the snippet below into `_shared` in the merge pass.

- **Token:** `component.hit-area.min` (48) → `--plix-hit-area-min`, `PlixC.hitAreaMin`.
- **Web** (`css/components.css`): `.px-chip`, `.px-tag` and the `.px-hit` utility. Measured in the docs: chips 32 and Tags 28 tall, each with a 48 dp-tall `::after`, and a tap 2 px inside the 48 band hits the control. On a brand page the `::after` is 0 × 0, because the token is undefined in the frozen `tokens-brand.css`.
- **Flutter:** `materialTapTargetSize: padded` in `plixTheme`, plus the new exported `PlixHitArea` (used by `PlixTagChip`). Still not compiled.
- **Merge snippet for the app screens** (`_shared/app.css`, after components.css; needs tokens.css v0.2.3):
  ```css
  .px-chip, .px-tag, .px-hit { position: relative; }
  .px-chip::after, .px-tag::after, .px-hit::after { content: ""; position: absolute; top: 50%; left: 50%; transform: translate(-50%, -50%);
    width: max(100%, var(--plix-hit-area-min)); height: max(100%, var(--plix-hit-area-min)); }
  .px-chip.is-disabled::after, .px-chip[disabled]::after, .px-tag[disabled]::after, .px-hit[disabled]::after { display: none; }
  ```
  An app-only chip class with its own `::after` (for example `.app-chip…`) needs `.px-hit` or the same rule.
- **Brand freeze (v0.2.3):** `tokens-brand.css` sha256 unchanged (`f005642b…0059`); 2545 / 2545 brand files identical. 383 / 384 pages matched the pre-change baseline on the first pass; the 384th (`X3-x-profile`, one of the three known run-to-run-flaky mocks) matched its exact baseline hash on a retry. Lint clean (docs, components.css, Flutter 49 files, s50, navigation-map); docs sweep 216 / 216 clean.

## Update 2026-11-08 · v0.2.4 · Selected state: white + Orchid outline (fixer agent, Mikky n005)

**Status:** delivered. Mikky on the bench (S03, n005): "when I click on anything, everything doesn't have to be purple. I just need neat white, maybe a pink (our brand colour) outline." Details in `CHANGELOG.md` 0.2.4.

- **Token level, once:** new role `selected-border` (Orchid 500 light, 4.64:1 on white; Orchid 400 dark, 6.26:1 on `surface`). `chip`, `segmented`, `list-row`, `card`, `tag-maker.emoji-selected`, `app-icon-tile.current` now resolve to `surface` + `ink` + that outline; `menu.selected` has no fill and an Orchid tick. `checkCircle` added to the icon map.
- **Web:** `components.css` (chip and segment ticks Orchid, `.px-row` outline from the new tokens, `.px-row__check` = bare 24 dp Orchid glyph, selected row meta stays muted, menu and icon-tile ticks Orchid). App screens: `slice-1/s1.css` (S03 option + an empty circle the same size as the check-circle, so the toggle never moves), `slice-3/s3.css` (T3/T4 share-card picker), S03 and S04 pass `checkCircleFill`, and `Prototypes/wire.js` (bench toggles) does the same.
- **Flutter (not compiled, no toolchain here):** generated `chipTheme`, `segmentedButtonTheme`, `listTileTheme`, `PlixTheme.selectedBorder`, `PlixIcons.checkCircleFill`; hand-written `PlixListRow`, `PlixAppIconTile`, `PlixTagMaker`, `PlixSegmented`, `PlixMenu`.
- **Kept Orchid:** filled button, active nav tab, badges, checkbox and radio, tab underline and count, page-grid tick, card tick badge, swatch ring, `primary-container` for the tonal button and the pinned You row. `css/tokens-brand.css` md5 unchanged (`bef992c2…de`).
- **Clean whites (Mikky, same day):** `.px-search` is white + a 1 dp `line-strong` hairline, Orchid 2 dp on focus; text-field focus is the same Orchid outline; input chips are white. Text fields keep the 3:1 `field-border` at rest (only boundary an empty field has). Flutter: `searchBarTheme`, `inputDecorationTheme.focusedBorder`, `PlixSearchField`.
- **Open:** the S21 save target card (`.s1-target`) still uses `primary-container` + a primary border. It shows the destination rather than a toggle, so it was left alone; say if it should go white too.

## Update 2026-11-08 · v0.2.6 · Liquid Glass nav (Design System Agent, Mikky n009 S1)

**Status:** delivered. Full details are in `CHANGELOG.md` 0.2.6. Note: tokens were already at 0.2.5 (the app font is Inter) with no changelog entry. That came from another agent and isn't mine to log.

**Tokens and build**
- New roles: `nav-label`, `nav-lens`, `nav-lens-hc`, `nav-on-lens`.
- `nav-capsule` has a new geometry, plus `glass`, `label` and `list-bottom-pad-scan`. `gap-to-scan` is removed.
- `nav-lens` is rewritten.
- `build.mjs` emits the glass and lens paints and the composited contrast rows (128 pairs, all pass).

**Web**
- `css/components.css`: `.px-navrow` / `.px-nav` / `.px-fab` use the glass recipe, with labels and an opaque fallback for reduced transparency, increased contrast and no backdrop-filter.
- App screens: `06_Mobile_App/UI_Screens/_shared/nav.css` + `nav.js`.
  - Labels are `aria-hidden`; the name stays on the tab.
  - The badge and Me dot sit inside `.pn-ico`.
  - Scan is `position: fixed`, which fixes an 18 px offset in the iPhone bench.
  - The prototype navclone matches without changes.

**Flutter (not compiled, no toolchain here)**
- `PlixNavGlass` and `PlixNavBar` (AnimatedPositioned lens, labels, the badge on the glyph, `solid`).
- `PlixNavDock` is a Column: Scan, the lift, then the bar.
- `PlixScanButton` uses glass with the press glow.
- `saturate` and `brightness` are web-only. Flutter gets blur and tint.

**Docs**
- The nav and Scan pages are rewritten (v0.2.6), the specimen has labels, and `docs-data.js` is rebuilt.
- The skill `SKILL.md` has a new "Nav bar (locked 2026-11-08)" section.

**Checks**
- **Pixel diff:** 817 light review frames, before vs after. Every change is either the nav, overlays that now sit 6 dp higher (`clear-height` 84 → 96), the parallel S02 work, or animated spinners.
- **DOM checks:** about 1,560 light and dark frames. The lens is aligned everywhere, labels fit, list ends clear both the bar and Scan, there's no sideways scroll and there are 0 console errors.
- **Contact sheet:** 37 frames.
- **Bench:** tabs, push and pop with the navclone, a sheet, and Scan to the scanner stand-in. 0 errors.
- Lint is clean, and the brand hash is unchanged.

**Open**
1. **"Leaderboard" at 360 dp.** It fits its 79 dp slot (72.4 dp), but only 3.3 dp from each end of the pill lens, so the "L" and "d" sit on the curve. The n009 reference has the same geometry. Fix options:
   - (a) inset 6 → 4 below 390 dp, plus −0.2 px tracking on labels: about 6 dp clear
   - (b) a shorter label, "Ranks" (copy, Mikky's call)
   - (c) accept it
2. **The "99+" badge** with worst-case data runs 0.5 dp past the Library slot edge. It's invisible, so I left it.
3. **Scan during pushes.** It still slides with the page in prototype pushes (pre-existing). The navclone covers the bar only.

## Update 2026-11-08 · v0.2.7 · L1 liquid nav motion (nav motion agent, Mikky n010 L1)

**Status:** delivered. The look is unchanged (v0.2.6); only the motion is new. Full notes: `06_Mobile_App/UI_Screens/_shared/HANDOFF-nav-motion.md`. Token list: `CHANGELOG.md` 0.2.7.

**Design system**
- `tokens.json` 0.2.7:
  - `primitive.spring` has six nav springs.
  - `component.nav-lens.liquid` and `component.nav-capsule.scan.liquid` were added.
  - `motion`, `motion-out` and `motion-reduced` now name them.
- `build.mjs` emits the springs: CSS `--plix-spring-*` and Flutter `PlixMotion.nav*` (`SpringDescription`).
- **Docs:** the Navigation bar page embeds `docs/nav-motion.html`, which runs the app's real `nav.js`. Its text is now L1, not M1.
- `CHANGELOG.md` has 0.2.7, plus the 0.2.5 entry that was missing.
- `SKILL.md` and `05_Design_System/Components.md` are updated.
- `css/tokens-brand.css` md5 `bef992c232d3146b35d418a95526b0de` is unchanged.

**Flutter (not compiled, no toolchain here)**
- `PlixNavBar` drives two `SpringSimulation`s (the lead and trail edges) into a `CustomPainter` droplet. The white row sits in a `ClipPath` on the same shape. Remove animations gives a 150 ms cross-fade.
- `PlixScanButton(liquid: true)`: a height spring, a kicked squash spring, the neck path and a 520 ms ripple controller.

**Open**
- In light mode the white glass Scan and its neck are subtle on a white page. That's inherent to n010.
- The `$note`s in `tokens.json` still say the app face is Inter; the value is Plix Sans (see CHANGELOG 0.2.5).

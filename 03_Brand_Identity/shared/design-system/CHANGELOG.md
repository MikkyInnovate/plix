# Plix design system changelog

Versioning: **semver on `tokens.json`**. MAJOR = a token is renamed or removed, or a role changes meaning (screens must change). MINOR = new tokens or components (nothing breaks). PATCH = a value tweak inside the same role (for example a contrast fix). Every release: bump `$meta.version`, run `node build.mjs`, add an entry here. Generated files carry the version they came from.

## 0.2.9 · 2026-11-09 · Segmented control: the near-black pick (Mikky, n026) — component note, no token change

- `.px-seg` (css/components.css): track `neutral-50` (dark `neutral-850`), no outline or shadow. The chosen segment is one `inverse-surface` thumb with an `on-inverse-surface` label and no check, its radius the track radius minus the inner padding (concentric), sliding between options on `state-change` motion (200 ms standard); reduced motion: no slide, a 150 ms colour cross-fade. Rest label stays `ink-muted`. `px-sl` is neutralised inside the control (no hover or press tint). Height 40 and the 48 dp target are unchanged.
- **Supersedes** n005's white + Orchid outline + tick for segments (a later pick of the same day, after the S02 subject card, S03 rows and S04 rows moved to the near-black chosen state). Chips and settings rows keep the Orchid outline rule.
- Used by: S50 period toggle, the onboarding / sheet segments in `slice-1/s1.js`, A03, the prototype's own settings panel. Tokens are unchanged (the `component.segmented` token values `bg`, `border`, `selected.*` are no longer read by the web CSS and should be retired in the next token release); `tokens.json` is still 0.2.8.
- Flutter `PlixSegmented` not updated here (see HANDOFF).
- n032 (same day, supersedes the n026 look above): `.px-seg` is now a round near-black capsule (`inverse-surface`) with a round white thumb (`surface`) inset 4 dp, ink semi-bold label on the thumb, a light neutral on the track, no tint; the thumb slides on the `nav-scan-rise` spring (a 25-point `linear()` sample of it, duration 1.19 x response) and stretches up to 16 % in travel (a local value, not a token), driven by a registered `--seg-x`. Reduced motion: no slide or stretch, 150 ms label fade. Dark mode inverts (light track, dark thumb). Height 40 and the 48 dp target are unchanged.
- n030 (same day): the tinted `neutral-50` / `neutral-850` fills read pink-lilac, so the track and the S02 / S03 cards now use `surface-container-low` (grey.50 #F5F5F5 light, #222222 dark; R=G=B). No token change.

## 0.2.8 · 2026-11-09 · App face is SN Pro (Mikky, n013)

- `family.sans` = **SN Pro** (google/fonts, OFL 1.1, `fonts/OFL-SNPro.txt`, source in `vendor/snpro/`). Brand face stays Plix Sans.
- Web: `fonts/SNPro-Variable.woff2` (wght 400-800, Latin, Latin Extended, IPA, combining marks, ₦; mark, mkmk and tnum kept). Flutter: `SNPro-*.ttf` static 400-800; `PlixFont.display` is the same family because SN Pro has no optical sizes.
- `UI_Screens/_shared/emoji.css` gains an SN Pro emoji face so emoji keep rendering in Noto.
- Tracking is unchanged from v0.2.5 and was tuned for Inter. Inter files are left in `vendor/inter`, `fonts/` and `flutter/fonts/` but are no longer referenced by `fonts.css` or `pubspec.yaml`.

## 0.2.7 · 2026-11-08 · The nav moves like a liquid: L1 droplet stretch (Mikky, n010 L1)

Mikky picked L1 · Droplet stretch from the n010 motion round (`06_Mobile_App/Prototypes/versions/n010-liquid-nav/`). **Only the motion changes.** The v0.2.6 look and layout are the same (rest pose checked old against new at 360 and 402, light, dark and Increase Contrast). It replaces M1's 200 ms `translateX` slide. L2 and L3 were not ported.

**The motion**
- **Lens:** two edge springs. The edge on the side you tapped leads (0.30 s, damping 0.68), and the other trails (0.40 s, 0.9).
  - It's drawn as a droplet: a full-radius head, and a tail that thins to 72 % as it stretches.
  - The stretch is capped at 1.7 slots (surface tension).
  - Its height follows its width, from −14 % to +5 %.
  - The white glyphs and labels are a copy of the row, clipped to the lens. There's no colour cross-fade.
- **Scan out** (to Leaderboard and Me): it falls into the bar (0.40 s, 1.0) and squashes on contact. It then sinks behind a gradient mask at the capsule's edge, sends two rings through the glass (520 ms, 80 ms apart) and bobs the bar about 2 dp.
- **Scan back** (to Library and Explore): it rises out of the bar (0.50 s, 0.72) on an hourglass neck that pinches 240 ms after it surfaces, then wobbles round.
- **Order:** the lens leads. Scan follows 60 ms behind going out and 90 ms coming back.
- **Interruptible:** every tap retargets from where things are, velocity included.
- **Remove animations:** a 150 ms linear cross-fade of the old and new lens and Scan. Nothing moves.

**Added**
- **`primitive.spring`:** `nav-lens-lead`, `nav-lens-trail`, `nav-scan-fall`, `nav-scan-rise`, `nav-scan-squash` (0.32 / 0.42, the contact squash) and `nav-bar-bob` (0.34 / 0.45). Each is `{response, damping}`.
  - CSS: `--plix-spring-<name>-response` (ms) and `-damping`.
  - Flutter: `PlixMotion.navLensLead` … `navBarBob` as `SpringDescription`s.
- **`component.nav-lens.liquid`:**

  | Token | Value |
  |---|---|
  | `stretch-max-ratio` | 1.7 |
  | `tail-min-ratio` | 0.72 |
  | `height-min-ratio` | 0.86 |
  | `height-max-ratio` | 1.05 |
  | `height-exponent` | −0.3 |
  | `edge-give` | 3 |

- **`component.nav-capsule.scan.liquid`:**

  | Token | Value |
  |---|---|
  | `gone-y` | −60 |
  | `follow-out-duration` | 60 |
  | `follow-back-duration` | 90 |
  | `neck-hold-duration` | 40 |
  | `neck-pinch-duration` | 240 |
  | `ripple-duration` | 520 |
  | `ripple-stagger-duration` | 80 |
  | `bob-max` | 2 |

- **`component.nav-capsule`:** `motion-reduced` was added, and `motion` / `motion-out` now name the springs.
- **`build.mjs`:** emits the springs (CSS and Flutter). `exponent` is unitless.

**Screens and code**
- `06_Mobile_App/UI_Screens/_shared/nav.js` + `nav.css`:
  - One rAF loop that sleeps when settled. It animates only transform, opacity, clip-path and mask.
  - The narrow-phone rule (≤ 389.98 px: inset 4 px, tracking −0.2 px) is kept.
- **The prototype** (`Prototypes/proto.js`): the shell runs the nav too. The held bar keeps moving through pushes and pops, and Scan no longer slides with the page.
- **Docs:** the Navigation bar page embeds `docs/nav-motion.html`, which runs the real `nav.js`.
- **Flutter:** `PlixNavBar` (two `SpringSimulation`s into a `CustomPainter` droplet, with the white row in a `ClipPath`) and `PlixScanButton` (height and squash springs, the neck path and the ripple). **Not compiled here** (no Flutter SDK).

`css/tokens-brand.css` is untouched (md5 `bef992c232d3146b35d418a95526b0de` before and after).

## 0.2.5 · 2026-11-08 · App and brand faces split (entry added in 0.2.7)

This entry was missing when 0.2.5 shipped.
- **`primitive.type.family`** has two roles:
  - **`sans`** is the **app** face (`--plix-font-sans`, the Flutter theme).
  - **`brand`** is the brand and marketing face (`--plix-font-brand`, `css/tokens-brand.css`, frozen).
- **`semantic.type`** carries the app tracking.
- **`semantic.type-brand`** keeps the v0.2.4 Plix Sans tracking for brand outputs.
- **The app is currently on Plix Sans** (`family.sans = "Plix Sans"`). The Inter files are mapped in `fonts.css`, but browsers resolve the static Plix Sans faces and never fetch Inter.

Note: some `$note` texts in `tokens.json` (`$meta.sources.type`, `primitive.type`) still say the app face is Inter. The value is Plix Sans; the notes are stale.

## 0.2.6 · 2026-11-08 · Liquid Glass nav (Mikky, n009 S1)

Mikky approved n009 S1 (`06_Mobile_App/Prototypes/versions/n009-nav-ref/`). It replaces the 2026-11-06 nav (E1 white capsule + G1 grey lens + white Scan on the same row). It reverses three logged exceptions: the nav was opaque with no blur, it was icon-only, and the active state was a Fill glyph on a grey lens.

**The nav now**
- **Capsule:** full width minus 16 dp gutters, 68 dp tall, inset 6 dp, so it's 328 dp wide at 360 with 79 dp slots.
- **Glass (iOS 26 Liquid Glass recipe):** white tinted 84 → 76 % (dark: grey-900 70 → 74 %), over `blur(10px) saturate(180%) brightness(1.05 / 0.9)`, with a bright top-left rim, 1 dp specular lines, a bevel glow, a bottom shade, a faint hairline and the existing soft shadow.
- **Labels under the icons:** labelMedium 12/16, weight medium, `nav-label` (grey-700; dark grey-200).
- **Active tab:** an Orchid 600 glass lens at 88 % with a sheen in the top 40 %, and a white Fill glyph and label (`nav-on-lens`).
- **Scan:** the same glass as a 56 dp circle, floating 12 dp above the capsule's right end. It glows from under the finger on press.

**Added**
- **Semantic roles:** `nav-label`, `nav-lens` (Orchid 600), `nav-lens-hc` (Orchid 700) and `nav-on-lens` (white). Flutter: `PlixTheme.navLabel` / `navLens` / `navLensHc` / `navOnLens`.
- **`component.nav-capsule`:**
  - `glass` (shared, light and dark recipe values)
  - `label` (type, weight, gap, fg, fg-active)
  - `list-bottom-pad-scan` (188 dp)
  - `scan.size`, `scan.lift`
  - `badge.bg-on-lens` / `fg-on-lens`
- **Contrast pairs:**
  - `nav-label` on `nav-surface`
  - `nav-on-lens` on `nav-lens-hc`
  - composited worst-case rows `nav-glass` (the tint over black or white) and `nav-lens` (88 % over white)
  - Worst cases: label on glass 5.47 (dark 4.66), icon on glass 9.77 (dark 6.39), white on the lens 5.07.
- **Generated CSS:** `--plix-nav-glass-bg`, `-filter`, `-fallback`, `-edge`, `-rim` and `-press`, plus `--plix-nav-lens-fill` and `-rim`, per theme.
- **Flutter:** `PlixNavGlass` (ClipRRect + BackdropFilter blur 10, the tint gradient, a bottom shade and the rim) and a regenerated `PlixNavPaint` (glass, rim, press glow and lens paints).

**Changed**
- **Geometry:**
  - height 56 → 68
  - inset 4 → 6
  - `clear-height` 84 → 96
  - `list-bottom-pad` 100 → 112
  - `slot-height` 56
  - `width-at-360` 328
- **`nav-lens`:** the G1 grey fill and white rim fields are replaced by accent, alpha, sheen, rim, depth and glow fields.
- **Badge:** sits on the glyph (4 dp above it, 12 dp right of centre) and flips to white with Orchid numerals on the lens.
- **Me:** the ring on the active Tag is `nav-on-lens`.
- **Dark glass tint top stop:** 66 % in n009 → 70 %, so the grey-200 label clears 4.5:1 over a white page (4.06 → 4.66).

**Removed**
- `nav-capsule.gap-to-scan`. Scan is no longer on the capsule's row.

**Fallbacks**
- `prefers-reduced-transparency`, `prefers-contrast: more` and no `backdrop-filter` all give an opaque `nav-surface` at 94 %+ with no blur.
- Increase Contrast swaps the lens to `nav-lens-hc` and adds an ink ring.
- Flutter takes `solid: true`.

**Screens**
- `_shared/nav.css` and `nav.js` draw the glass bar with labels. Scan is `position: fixed`, 16 dp from the right and 108 dp from the bottom.
- `.app-pad` is 112, or 188 when Scan shows.
- The prototype's navclone needed no change.
- `css/tokens-brand.css` is untouched (sha256 `f005642b…0059`).

## 0.2.4 · 2026-11-08 · Selected state: white + Orchid outline (Mikky, n005)

Mikky on the iPhone bench (S03, feedback n005): "when I click on anything, everything doesn't have to be purple. I just need neat white, maybe a pink (our brand colour) outline." Selected chips, rows, segments and tiles no longer fill with `primary-container`.

**Added**
- Semantic role `selected-border`: Orchid 500 in light (4.64:1 on white, the brand pink), Orchid 400 in dark (6.26:1 on `surface`). Three new contrast pairs at 3:1 (UI) on `surface`, `background` and `surface-container-low`. Flutter: `PlixTheme.selectedBorder`.
- Icon key `checkCircle` (Phosphor `check-circle`), so Flutter has `PlixIcons.checkCircleFill` (the web already had it).
- `component.list-row.selected.border` / `border-width` (2 dp), and a `tick` colour on chip, segmented, menu and app-icon-tile selected.

**Changed (values only, no renames)**
- `chip`, `segmented`, `list-row`, `card`, `tag-maker.emoji-selected` and `app-icon-tile.current`: `bg` → `surface`, `fg` → `ink`, `border` → `selected-border`. Chips and segments keep a 1.5 dp outline, rows, cards, emoji cells and icon tiles 2 dp. All drawn as an inset box-shadow (web) or a `BorderSide` (Flutter), so nothing moves when a selection toggles.
- `menu.selected`: no fill (`bg` = the menu's own `surface-container-low`), ink label, Orchid trailing tick.
- `.px-row__check` is now a bare 24 dp Orchid glyph: screens pass Phosphor `checkCircleFill`. A selected row's meta stays `ink-muted`.
- Flutter: `chipTheme`, `segmentedButtonTheme` and `listTileTheme` (generated), and `PlixListRow`, `PlixAppIconTile`, `PlixTagMaker`, `PlixSegmented`, `PlixMenu` (hand-written) follow the same rule.

**Clean whites (same day, Mikky: "I need clean whites", on the grey search field)**
- `search`: `bg` `surface-container` → `surface`, plus a 1 dp `line-strong` hairline at rest (`border`, `border-width`); the magnifier and placeholder stay `ink-muted`. Focus: 2 dp `selected-border`.
- `input.focused.border` → `selected-border` (text fields, open dropdown fields). Text fields keep their 1 dp `field-border` at rest: it is the only thing that marks an empty field (no icon), and it is the WCAG 1.4.11 3:1 boundary.
- `chip.input` (collected handles in Send): `surface-container-low` → `surface` with the normal chip hairline.
- Kept grey on purpose: the offline banner, info and prompt cards in sheets (`.s1-card`, `.px-prompt`), status pills, the dialog and menu tone, skeletons, disabled and pressed states, the nav lens, small step and icon discs.

**Not changed:** the filled button, the active nav tab, badges, checkbox and radio fills, the tab underline and count, the page-grid tick and the swatch ring. `primary-container` stays for the tonal button and the pinned You row. `css/tokens-brand.css` is untouched.

## 0.2.3 · 2026-11-06 · 48 dp hit area (inspector)

The inspector found that chips, Tag chips and any control drawn under 48 dp had no 48 dp hit area (the token `chip.touch-target` existed, but nothing used it). Controls now keep their visual size and get an invisible, centred minimum 48 × 48 target. This closes TOKEN-REQUESTS row 50.

**Added**
- `component.hit-area.min` = `{semantic.space.touch-target}` (48), emitted as `--plix-hit-area-min` / `PlixC.hitAreaMin`.
- Web (`css/components.css`): `.px-chip::after`, `.px-tag::after` and a `.px-hit` utility for any other small control. The `::after` is absolutely positioned and centred, sized `max(100%, 48px)`, so it changes no layout and leaves the `::before` state layer alone. It's hidden on disabled chips.
- Flutter: `plixTheme` sets `ThemeData.materialTapTargetSize: MaterialTapTargetSize.padded` (chips, small icon buttons, checkbox and radio). New `PlixHitArea(onTap:, child:)` (exported) gives hand-built controls a 48 × 48 minimum box. `PlixTagChip` uses it, so taps just outside the 28 dp chip count. Like Material's padded target, the 48 dp is reserved in layout.
- Docs: the Chip and Tag pages say how the hit area works. The skill's accessibility rule names `.px-hit` and `PlixHitArea`.

**Brand outputs:** unchanged. `--plix-hit-area-min` is new, so under the frozen `tokens-brand.css` it's undefined: width and height fall back to `auto` and the `::after` is a 0 × 0 box. That was measured at 0 × 0 on a brand page and at 48 dp tall in the docs.

New token, nothing renamed: MINOR in shape, versioned 0.2.3 at the PM's call.

## 0.2.2 · 2026-11-06 · The locked nav and Phosphor icons (Mikky)

Mikky locked the app nav (`06_Mobile_App/UI_Screens/_nav-round/README.md`: E1 Clean white capsule + G1 lens + M1 slide) and the icon library (Phosphor, `brand/foundations/icons.md` §4). This release makes both the design-system default. It closes the `nav-capsule` and `nav-lens` rows in `shared/TOKEN-REQUESTS.md`.

**Added: tokens**
- `primitive.icon.phosphor`: the library (web SVG, `phosphor_flutter` 2.1.0, MIT) and the §4 key map (`navLibrary` book-open, `navExplore` compass, `navRank` ranking, `navMe` user-circle, `scan`, `stack` file-plus, `search` magnifying-glass … `hidden` eye-slash). Regular at rest, Fill for the active tab.
- Four semantic roles, light / dark: `nav-surface` (white / `grey.850`), `nav-icon` (ink / white), `nav-active` (Orchid 600 / Orchid 400), `nav-badge` (Orchid 600 / Orchid 500).
- `component.nav-capsule` (57 CSS variables): a 264 × 56 capsule at 360 dp, 4 dp inset, 16 dp margins, 8 dp to Scan, floating 12 dp above a 16 dp gesture band (clear height 84, lists end with `list-bottom-pad` 100). It also holds the soft two-layer shadow (light 8 % + 6 %, dark 45 % + 35 %; no border), the long-press tooltip (500 ms hold, 1.5 s hide), the 16 dp badge (2 dp down, 12 dp right of the slot centre, so it stays clear of the lens), the Me 24 dp Tag avatar with a 2 dp `nav-active` ring, and the 56 dp Scan circle (`scan` / `file-plus`, 0.9 gone scale). Press is 0.96 in 100 ms.
- `component.nav-lens`: the G1 lens. Light is a `grey.100` fill, 40 → 65 %, with a white rim, 80 % top / 60 % around. Dark is white at 10 → 7 % with a 22 % / 9 % rim. No grey ring, no blur. It slides in `state-change`.
- Per-theme paints are generated as `--plix-nav-capsule-shadow`, `--plix-nav-lens-fill` and `--plix-nav-lens-rim`, and in Flutter as `PlixNavPaint`.

**Added: web** (`css/components.css`)
- `.px-navrow` (`--float`) is the row: `.px-nav` with a `.px-nav__lens` child, then `.px-fab`.
- The tab parts are `.px-nav__glyph` / `--on` (the Regular → Fill cross-fade), `.px-nav__me`, `.px-nav__badge` and `.px-nav__tip`.
- States: `.is-tip`, `.is-pressed`, `.is-focus`, and `.is-gone` on Scan.
- The lens index comes from `aria-selected`.
- Under Remove animations everything is instant.

**Added: Flutter**
- `PlixNavBar` with `PlixNavTab`, `PlixNavMe` and `PlixNavDock` (`plix_nav_bar.dart`). The selected Semantics sit in a mutually exclusive group, and a long-press shows a Tooltip.
- `PlixIcons` (`plix_icons.g.dart`, generated, `<key>` / `<key>Fill`) and `PlixNavPaint` (in `plix_theme.g.dart`).
- The `phosphor_flutter: ^2.1.0` dependency replaces `hugeicons`. All 14 widgets that drew Hugeicons now use `PlixIcons`.
- The theme: `navigationBarTheme` uses the capsule colours, hides labels and has a transparent indicator. `floatingActionButtonTheme` is the white circle.

**Changed**
- **`PlixScanButton` API (breaking for callers):** `extended` is removed, and `addPages` and `visible` are added. It's now the white circle, with no label, rim or Lift.
- The docs Navigation bar, Scan button and Iconography pages are rewritten, and the phone demo, badge and stress pages use the new row.
- `_tests/s50-leaderboard`, `05_Design_System/navigation-map.html` (and its build script) and the v0.1 sheet (`index.html`, sheet 08) use the new nav.
- The docs draw no Hugeicons now. The last 13 names map to Phosphor; 10 glyphs the app's icons.js lacks are vendored unmodified in `vendor/phosphor/` (MIT). `hidden` (`eye-slash`) is appended to `06_Mobile_App/UI_Screens/_shared/icons.js`.
- Notes in `nav-bar`, `fab` and `elevation.lift` now mark the labelled bar and the Orchid pill as **retired** for the app.

**Retired, not removed:** `component.nav-bar` and `component.fab`, plus the legacy `.px-nav` (no lens child) and `.px-fab` (with a `<span>` label) rules. They stay byte-for-byte in effect, with the same specificity via `:where()`, so the frozen brand outputs keep rendering.

**Contrast:** 114 pairs, all pass.
- Composited lens rows: `nav-active` on the lens is 5.85 light and 4.22 dark.
- Badge numerals are 6.55.
- The badge disc against the capsule is gated at 3:1: 6.55 light, 3.43 dark. Dark `nav-badge` is Orchid 500 (PM call, same day): Orchid 600 was 2.43 there, and 500 is the one step that clears 3:1 while keeping white numerals at 4.5:1 (4.64). Its 2 dp capsule-coloured ring keeps that edge where the badge overlaps the lens.

**Brand freeze proof:**
- `css/tokens-brand.css` sha256 is unchanged (`f005642b…0059`).
- 384 / 384 brand HTML pages under `brand/` re-render with byte-identical PNGs against a pre-change baseline (Playwright, 1× DPR, full page).
- The 2545 files under `03_Brand_Identity/brand` have identical hashes.

**Versioning:** The change is additive in tokens: no token was renamed or removed. That would make it MINOR, but it ships as 0.2.2 at the PM's call. The `PlixScanButton` constructor change is the one break for Dart callers. Phase 06 has no compiled callers yet.

## 0.2.1 · 2026-11-05 · White app, Orchid budget (Mikky)

Mikky: "I want a neat white background, the nav too. The purple colour is only used in some places." The app read as purple because every surface, line and fill came from the plum-tinted neutral ramp.

**Added**
- `primitive.color.grey`: 15 hue-neutral greys (R = G = B), emitted as `--plix-grey-*` and `PlixPalette.grey*`.
- The **Orchid budget** rule (`semantic.color.$orchid-budget`, docs Colour → Orchid budget, the skill): Orchid only on Scan / the primary action, the active nav tab, selected states, badges and the Me dot, links and text buttons, and celebration moments. Everything else is ink on white.

**Changed (app semantic layer only)**
- Light: `background` #FDF9FC → **#FFFFFF** (= `surface`); `surface-container-low` #F8F4F7 → #F5F5F5; `surface-container` / `skeleton` #ECE8EB → #EBEBEB; `surface-container-high` / `line` #DED6DD → #DCDCDC; `line-strong` #C2BBC1 → #C2C2C2; `outline` #9D969C → #9C9C9C; `field-border` #797278 → #767676; `ink-muted` #5F585E → #5C5C5C; `ink` #1A151A → #1A1A1A; `inverse-surface` #241E23 → #222222.
- Dark: `background` #110C11 → #111111; `surface` #1A151A → #1A1A1A; containers #241E23 / #2F292E / #464045 → #222222 / #2D2D2D / #444444; lines, `ink`, `ink-muted` and `field-border` likewise go hue-neutral.
- Material 3 `ColorScheme` surfaces, outlines and secondary follow the same greys; light `surface` is white.
- `prompt-card.bg` sticker-backing → `surface-container-low` (grey card, Orchid action). `rank-row.you-pinned` primary-container → `surface-container-low` + `ink` (CSS and Flutter).
- Paper thumbnails in `components.css` and the docs chrome use the grey ramp.
- Unchanged: Orchid ramp, `primary`, `brand`, `primary-container` (now only on selected states and tonal actions), `highlight-new`, `sticker-backing` (Tag sticker, share cards), the button rim and lift, Tag colours, status colours, and the plum `neutral` primitives that brand and marketing outputs use.

**Contrast:** 102 pairs, all pass. Lowest text pair: white on `brand` 4.64 (unchanged). Lowest UI pair: `field-border` on `surface-container-high` 3.31 light / 3.55 dark.

**Brand outputs frozen (approved by the coordinator, same day).** New `css/tokens-brand.css`: the v0.2.0 `tokens.css` frozen for brand and marketing, with a header comment, plus `--plix-grey-*` aliased to `--plix-neutral-*` so `components.css` and the docs chrome render exactly as before. build.mjs never regenerates it. 397 brand files now link it instead of `tokens.css`: 384 HTML templates and variations under `brand/assets/**` and `brand/guide/`, 8 `_src/*.mjs` generators (including `email.mjs`, which bakes the CSS), and 5 Python builders. The `plix-brand-asset-builder` scaffolder and skill also point there now. The app (`06_Mobile_App/**`, `05_Design_System/navigation-map.html`), the docs site and Flutter stay on `tokens.css`. Checks: no brand file links `tokens.css`. 17.05 R1 re-renders pixel-identical to `R1-DRAFT.png` and `final/…-r1-DRAFT.png`. 09.01 matches `og@1x/@2x.jpg` to within JPEG noise (max 19/255). As a control, 15.02 is identical on the brand file and shifts on app tokens (mean 3.2). The guide renders pixel-identical to its v0.2.0 baseline in light and dark, with 0 console errors at 1280 and 375. No finals were re-exported.

Values re-mapped, no token renamed or removed: PATCH.

## 0.2.0 · 2026-11-05 · The component library (Phase 05 Step 2)

The foundations Mikky approved in v0.1.2 are unchanged: no primitive or semantic colour, type size, radius, elevation or motion value moved. This release adds the component tier every Phase 06 screen needs. It closes every open row in `shared/TOKEN-REQUESTS.md`.

**Added: 31 component token groups** (`tokens.json` → `component.*`, each pointing at semantic roles)
- Navigation and structure: `app-bar` (CR-01, small + large-title, a 1 dp line once scrolled), `tabs` (CR-02, count container), `segmented` (S50, Tag corner, fill + border + tick).
- Lists: `list-row` (CR-04, 56/72 min, sync state as icon + words), `settings-row` (CR-05), `import-row`, `shelf` (CR-16, 144 dp cards that snap), `request-card` (CR-22, tonal Accept).
- Input: `search` (CR-06, filled field, handle variant), `menu` (CR-08, overflow, button menu, dropdown field), `checkbox` and `radio` (CR-09), `switch` (CR-10, a Tag-cornered track with a Tag-shaped thumb), `tag-maker` (CR-17).
- Feedback: `dialog` (CR-07), `banner` and `prompt-card` (CR-11, offline is neutral, never red), `empty-state` and `error-state` (CR-12), `badge` (CR-13, primary, never red), `progress` (CR-14, linear, storage meter, earn progress), `skeleton`, `status` (CR-21, six states).
- Pages and people: `page-grid` and `session-divider` (CR-15), `page-strip` and `page-counter` (CR-19), `profile-header` (CR-20), `app-icon-tile` (CR-18, never a lock), `tag-sticker`, `web-shell` (CR-23, W01–W03 and the 404).
- `component.card.thumbnail.width` = 72 (the resource card column was hard-coded).

**Added: contrast pairs.** 14 new pairs, so the report now checks 102, and all of them pass. They include `primary` on `sticker-backing` (5.40 light, 7.68 dark), `ink` on `sticker-backing` (14.83 / 13.48), `ink-muted` on `sticker-backing` (5.68 / 5.09), the status labels on their containers, and the progress and switch UI pairs. The lowest new UI pair is `field-border` on `surface-container-high` at 3.29 (switch off thumb, needs 3:1).

**Added: web.** `css/components.css` gets a `.px-*` class family for every component above, plus `.px-iconbtn`, `.px-spinner` and `.px-vh`. `css/tokens.css` gets a `.plix-font-scale-130` specimen helper that scales every type role 1.3×.

**Added: Flutter.**
- `plix_components.g.dart` (`PlixC`): every numeric component value as a constant.
- Theme entries for tabs, segmented button, switch, checkbox, radio, progress, search bar, popup menu, menu, dropdown menu, badge and list tile, and the dialog now reads `component.dialog`.
- `PlixButtonStyles.tonal` and `.danger`. This fixes `FilledButton.tonal` inheriting the primary fill and rim, and Material having no danger style.
- `PlixTheme` now carries `surfaceContainerLow`, `surfaceContainer` and `surfaceContainerHigh`.
- Hand-written widgets for every component (see `flutter/README.md`).
- Flutter 3.29+ is now required, for `TabBarThemeData`. None of the Dart is compiled yet, because there is no Flutter SDK on this machine.

**Changed**
- **Empty-state headline:** hero empty states use `headlineMedium` (24/700) and compact ones use `titleLarge` (18/600). `displaySmall` (32/800) stays the onboarding headline. At 32/800, a one-line state like "Save resources from Explore." read as a shout and needed two lines at 360 dp. Only the role's `use` note changed, not its value.
- `.px-status` reads `component.status` and adds Needs a fix, Removed, Hidden and Waiting to publish.
- `.px-card` reads `--plix-card-thumbnail-width`.
- `build.mjs`:
  - unitless counts and ratios, and tilt in degrees
  - the new pairs, `PlixC` and the theme entries
- Docs:
  - a page for every new component, on the nine-section template
  - Empty and error state, Dialog and Status badge are no longer "proposed" or "web only"
  - the Components sidebar is sorted A–Z

**Craft pass and stress test** (Emil Kowalski cheatsheets + break-ui; disagreements logged in TOKEN-REQUESTS.md, Plix tokens won each one)
- Motion: the dialog enters on `snackbar-enter` (200 ms ease-out, from scale 0.96, origin centre); menus grow from their trigger (`--px-origin`, from scale 0.95); the tab indicator moves on `state-change`; indeterminate progress is linear. The Lift squish stays the only press squish.
- Sticky hover is cancelled on touch screens (`@media (hover: none)`).
- Counts: new `PlixFormat` in Flutter (`count`, `plural`, `countNoun`, `badge`) and `fmt` / `pl` / `cn` in the docs, so nothing prints "1 students", "+1 pages" or "99999". Tabs, badge, earn progress, page strip and rank row use it.
- Never squash: `flex-shrink: 0` on Tag chips, avatars, the tab count, row leads, badges, the page counter and status; text columns get `minmax(0, 1fr)` / `min-width: 0`.
- Long text: handles wrap inside the Tag chip, which grows (Flutter `PlixTag` uses minHeight now); names never truncate. List-row and card titles clamp at 2 lines, shelf at 3. The badge grows outward so "99+" never covers the icon.
- Stress-test fixes: the page strip never scrolls, its tiles shrink so "+297 pages" stays on screen (CSS and `PlixPageStrip`); profile stats go 4-up or 2 × 2, never 3 + 1, and values never wrap (`stats.min-cell` 72 → 96, Flutter `FittedBox`); the earn-progress value never wraps; two snackbar actions drop to their own line together when the message is long; the nav icon anchors its badge; a page tile fills its cell (`width: 100%`).
- Docs: a Stress test page (Patterns) with Demo / Worst case / One / Empty / 300 pages and a 1.3× switch.

New tokens and components only, nothing renamed or re-valued: MINOR.

## 0.1.2 · 2026-11-04 · The final button

Mikky picked the button in the lab (`buttons/index.html`): **pill + A2 tinted rim + S3 Lift**.

**Added**
- Semantic colours `rim` (Orchid 200), `rim-highlight` (Orchid 100 light, 50 dark), `lift-key` (Orchid 900 light, black dark) and `lift-ambient` (Orchid 700 light, black dark). Flutter reads them on `PlixTheme`.
- `semantic.elevation.lift`: a crisp key shadow, a long soft ambient shadow and a 1 dp top light, with rest, hover and press values and their own light and dark opacities. CSS: `--plix-elevation-lift-rest`, `-hover`, `-press`. Flutter: `PlixTheme.liftShadow(state)` and `liftTopLight(state)`.
- `semantic.radius.button` = `radius.full` (999).
- `component.button`: `rim-width` 1.5, `filled.rim`, `filled.rim-highlight`, `filled.elevation: lift`, and `press` (hover −1 dp, press +1 dp and 1.04 × 0.92 in 100 ms emphasized-decelerate, release over 600 ms settle). Flutter: `PlixPress`.
- `component.fab`: the same rim, lift and press, and `state-layer: lift-key`, so Scan's state layer darkens and its white label never drops below 4.64:1.
- Flutter `PlixLift` widget: paints the conic rim and top light, applies the lift shadow and the press squish, and turns the move off under Remove animations.

**Changed**
- Every button is a pill, and so is the Scan button (`radius.fab` 18 → 999). The pill ban now applies everywhere except buttons. Chips, cards, fields and sheets keep the Tag corner.
- `.px-btn--filled` and `.px-fab` use the rim, the lift and the press squish. Tonal, outlined, text and danger stay flat, in the pill shape.
- Flutter theme: Filled, Outlined, Text and the FAB use `StadiumBorder`. The filled button gets a 1.5 dp `rim` side, and `PlixScanButton` is wrapped in `PlixLift`.
- `level2` no longer lists the Scan button. The elevation note allows one soft shadow, `lift`, on those two controls only.
- `build.mjs`: component durations are now emitted in ms (they had been unitless), and `scale` keys are unitless.
- Docs: Button, Scan button, Radius, Elevation and this page.

The filled button stays `primary` (Orchid 600 light, 300 dark), so Scan is still the only Orchid 500 control. The light label is at 6.55:1, and 5.29:1 under the hover layer. New tokens, so this is a MINOR change in spirit. It is numbered 0.1.2 as the coordinator asked.

## 0.1.1 · 2026-11-04 · Ship Six + PM decisions

**Changed**
- `celebration.md`: the 25/100 proposal is replaced by Mikky's **Ship Six** earned icons (FR-PRF-06 v0.5). They are Peek Tag (1 published), Blep Tag (helped 5), Wink Flat (5 sent), Dog-ear Tag (10 published), Chill Tag (100 pages) and Aww Tag (helped 100). Every total is a running total that never goes down, and every icon is flat, with no gloss.
- `celebration.md`: adds the **earned-icon moment** (tier 3). It covers the draft copy ("You earned the {icon} icon 🎉" + one reason line + Use it / Not now), the push line, and the rules for when it lands with another tier.
- Tier-2 celebration toast art = 05b **`s41-live`** at micro size (`component.celebration.small.toast-art`; sheet section 09 specimen). This closes TOKEN-REQUESTS row 3.
- Dark success/warning containers stay on `neutral.800`, accepted by the PM. This closes TOKEN-REQUESTS row 1.
- `index.html`: v0.1.1, and the celebration note points to Ship Six.

No token renamed or re-valued (PATCH).

## 0.1.0 · 2026-11-04 · P4d gate (waiting on Mikky's approval)

First release. Built by the Design System Agent from the locked P4a–P4c and 05b inputs.

**Added**
- `tokens.json`, three tiers:
  - **primitive:** Orchid ramp, plum neutrals (+ `neutral.1000` from the M3 dark scheme), status, 10 Tag colours + their text colours, the 05b dark sticker shadow, the shelved squirrel colours (only because M3 tertiary maps to them), Plix Sans, a 4 dp space scale, radii, the Tag radius ratio 0.32, the −8° Tag tilt, borders, state opacities, durations, easings, a settle spring, haptics, icon sizes and the 1.75 stroke.
  - **semantic:** light and dark colour roles (adds `field-border`, `highlight-new`, `sticker-shadow`, `sticker-backing`, `sticker-cut`, `skeleton`, `inverse-*`), the M3 ColorScheme (dynamic colour off), 15 type roles + tabular figures, space, radius, elevation (tone + flat offset, no blur), state layers, motion, haptics.
  - **component:** button, fab (Scan), nav-bar (no indicator pill; Me shows the person's Tag), input, chip, card, sheet, tag-chip, tag-avatar, rank-row, snackbar, celebration-toast, celebration (4 tiers), icon.
- `build.mjs`: generates `css/tokens.css`, `css/fonts.css`, `fonts/`, Flutter `lib/src/generated/*.g.dart` (tokens, type, ThemeData + `PlixTheme` ThemeExtension, haptics + celebration specs), Flutter fonts and icon assets, `sheet-data.js` and `contrast-report.json`. It fails the build if any of the 74 contrast pairs is under 4.5:1 (text) or 3:1 (UI).
- `css/components.css`: the web reference components (tokens only).
- Flutter package `flutter/` (`plix_design_system`): generated theme plus hand-written `PlixTagAvatar`, `PlixTagChip`, `PlixScanButton`, `PlixRankRow`, `PlixCelebrationToast`.
- `celebration.md`: the four tiers (motion, haptic, copy, 05b art) and proposed earned-icon thresholds (25 and 100 students helped).
- `index.html`: the design-system sheet (11 sections, light + dark at 360 dp, live nav and celebration demos).
- Skills `.claude/skills/plix-design-system` and `.claude/skills/plix-brand-asset-builder`, with tests in `_tests/`.

**Decisions recorded** (Mikky, 2026-11-04, via PM): no M3 indicator pill · the Me tab shows the signed-in person's own Tag · icons approved as-is · no Hugeicons Pro.

**Known gaps:** dark success/warning containers map to neutral 800 (TOKEN-REQUESTS #1). The Flutter code wasn't compiled (no Flutter SDK on this machine).

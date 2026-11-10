# Button lab: HANDOFF

## 2026-11-04 · Plix Button Designer

**Delivered:** `buttons/index.html` (served at http://localhost:10012/f/03_Brand_Identity/shared/design-system/buttons/index.html). Status: **waiting on Mikky's pick.**

- 4 versions: A Liquid (breaks the flat rule), B Liquid tamed (bends it), C Flat rim (sticker cut edge), D Sticker press (offset shadow, press lands on it).
- For each version: primary, tonal, ghost, icon-only, Scan extended and shrunk; every state live (hover, press, focus, disabled, loading, success) plus a forced-state matrix; S10 empty Library + S05 sheet phone mocks at 360 dp; contrast computed in code (light and dark); the version's `--btn-*` set printed from the stylesheet.
- Switches: theme, shape (pill vs Tag corner), motion (full vs reduced). Reduced motion is also picked up from the OS.
- Checked with Playwright at 1280 and 375, light and dark: 0 errors, no horizontal scroll, every live target ≥ 48 px, press transforms confirmed. `lint.mjs` prints clean.

**Recommendation:** D for filled and tonal buttons, plus C's white cut edge on the Scan button only. Reasons are on the page.

**For the design-system docs agent (after Mikky picks):**
- Each version is only its `[data-v="x"]` block (and the dark override) in `<style id="btn-tokens">`, on top of the shared `[data-v]` defaults. The `.b` component reads nothing else.
- If D wins: dark mode maps the shadow to Orchid 700 (the `sticker-shadow` token, #2A0C28, is near-invisible on the dark ground). That needs a token decision.
- Scan state layer: every version darkens it (Orchid 950). A white state layer on Orchid 500 drops the label below 4.5:1.

**Open questions for Mikky:** pill or Tag corner (the system currently says no pills); adopt the dark shadow mapping; hide the floating Scan button while Library is empty (it repeats the empty state's Scan button).

**Not touched:** tokens.json, docs site, Decision_Log, Roadmap, TRACKER, hub config. The lab isn't in `hub.config.json` yet. It's reachable by URL only, so add it if Mikky wants it in the sidebar.

## 2026-11-04 · Round 2: A refined

**Mikky's decisions (from the coordinator):** A Liquid, pill shape (the no-pill rule is reversed for buttons). The glow goes on primary and Scan only; tonal, ghost and small buttons stay flat. Feedback: "a thinner outline, and that white is too obvious now."

**Delivered (same file):** a new **A refined** section at the top of the page. It shows A as picked next to A1, A2 and A3 at the same size (Publish, icon button, Scan), one live S10 phone mock each, a contrast table (light and dark) and the A1–A3 `--btn-*` sets. Section A stays below, open. The side-by-side strip and versions B, C and D are collapsed in a `<details>`, and their contrast is computed when it's opened. The shape switch is gone because the pill is decided. Status: **waiting on Mikky's pick.**

| Version | Edge | Lowest label (light / dark) |
|---|---|---|
| A1 · Hairline | 1px rim, white at 60% | 4.64 / 4.64 |
| A2 · Tinted edge | 1.5px conic rim, Orchid 200 with Orchid 100 light, no white | 4.64 / 4.64 |
| A3 · No stroke | no rim; inset top light (1px hairline + soft sheen) and a softer outer glow | 4.64 / 4.64 |

All three keep A's glow, A's squish on press (1.04 × 0.92, settle curve) and flat tonal. The 4.64 floor is white on Orchid 500 (Scan), which is the system's own floor. The model's numbers were checked against real rendered pixels under each label.

**Recommendation:** A2. It has no white, the edge reads as light, and it keeps a defined edge on white sheets, where A3's glow-only edge fades.

**Other changes:**
- `.b` now paints the body's edge colour under the rim, so a translucent rim (A1) reads as light on the glass, not grey on the ground. Opaque rims (B, C) are unaffected.
- A's set now uses `[data-v^="a"]` so A1–A3 inherit it; A1–A3 only override what changes.

**For the docs agent after the final pick:** copy A's `[data-v^="a"]` block, the shared tonal-flat block and the chosen `[data-v="a2"]`-style block (light + dark). Flutter: the inset glow, A3's top light and A2's conic rim need a custom painter or a gradient border, because `BoxShadow` has no inset. Spike that first. `colour.md` (no glows) and the design-system skill (no pills) need updating when Mikky picks.

**Checks:** Playwright at 1280 and 375, light and dark: 0 errors, no horizontal scroll, every live target ≥ 48 px, A2 press transform confirmed, the old round computes once opened. `lint.mjs` prints clean. Temporary scripts were deleted.

**Not touched:** tokens.json, docs site, Decision_Log, Roadmap, TRACKER, hub.

## 2026-11-04 · Round 3: A2 shadow

**Mikky's decision (from the coordinator):** A2, Tinted edge. Note: "now let's fix the shadow." Rim, fill, squish and pill stay as A2.

**Delivered (same file):** a new **A2 shadow** section at the top. A2 as picked, S1, S2 and S3 are shown at the same size (Publish, icon button, Scan), each on the page and on a white sheet. Below that is one live S10 Library phone per version, a contrast table and the S1–S3 `--btn-*` sets. Every earlier round (A1–A3, A in full, B/C/D) is collapsed in one `<details>`. The recommendation sits right under the new section. Status: **waiting on Mikky's pick.**

| Version | Light | Dark | On press | Lowest label L / D |
|---|---|---|---|---|
| S1 · Grounded | No halo. `0 7 16 -4` Orchid 700 25% + `0 1 2` Orchid 900 22% contact | Near-black (scrim 65% / 55%), no pink | Shrinks to `0 2 6 -2` + `0 0 1` | 4.64 / 4.64 |
| S2 · Tight glow | `0 3 8 0` Orchid 300 35%, biased down; vignette halved (edge = Orchid 500/600 mix) | Orchid 500 30% close glow + black contact; vignette halved | Shrinks to `0 1 4 0` | 4.64 / 4.64 |
| S3 · Lift | No glow, no inner glow or vignette; flat Orchid 500 with a 1px inset top light; `0 2 4` + `0 10 24 -6` | Flat Orchid 300, black shadows | Shrinks to `0 1 2` + `0 4 10 -6` | 4.64 / 4.64 |

**Recommendation:** S1 with S2's half-strength vignette, which is a one-token swap: `--btn-primary-edge` and `--btn-fab-edge` set to `color-mix(in srgb, var(--plix-brand) 50%, var(--plix-orchid-600))`. S1 gives the light a direction and keeps the glass, and its dark mode uses black shadows instead of pink. S3 is the cleanest, but its flat fill loses the liquid look Mikky picked.

**Code changes:**
- S1–S3 use `data-v="a2-s1|s2|s3"`, so they inherit A (`^="a"`), A2's rim (`^="a2"`, was `="a2"`) and the flat tonal.
- Contrast bug fixed: version dark rules are written as `[data-theme="dark"] [data-v]`, so with the page in dark mode they leaked into the light-mode probes and the Light column showed wrong numbers. `compute()` now sets the root theme to match each probe while it reads (synchronous, never painted).

**Checks:** Playwright at 1280 and 375, light and dark: 0 errors, no horizontal scroll, every live target ≥ 48 px. Press confirmed on all four (squish 1.04 × 0.92, shadows shrink, light and dark). The older rounds compute correctly once opened. `lint.mjs` prints clean. Temporary scripts were deleted.

**For the docs agent after the final pick:** copy A's `[data-v^="a"]` block (light + dark), the flat-tonal block, A2's `[data-v^="a2"]` rim (light + dark) and the chosen S block (light + dark). In Flutter, S1's outer shadows are plain `BoxShadow`s. The inner glow and the conic rim still need a custom painter or a gradient border.

**Not touched:** tokens.json, docs site, Decision_Log, Roadmap, TRACKER, hub.

**Credit:** reference pin pinterest.com/pin/858709853990355810 (Are.na board "The Life of A Liquidboy"), creator not verified.

## 2026-11-04 · Round 4 · Final, shipped as tokens v0.1.2 · Plix Button Designer

**Mikky's pick:** pill + A2 tinted rim + S3 Lift. Status: **shipped in the design system (v0.1.2).**

**Delivered**
- `tokens.json` v0.1.2:
  - Semantic colours `rim`, `rim-highlight`, `lift-key` and `lift-ambient`.
  - `semantic.elevation.lift` (key, ambient and top light; rest, hover and press; light and dark opacities).
  - `semantic.radius.button` = full, and `radius.fab` = full. The radius note now bans pills everywhere except buttons.
  - `component.button`: `rim-width`, `filled.rim` and `rim-highlight`, `filled.elevation: lift`, `press`.
  - `component.fab`: rim, lift, press and `state-layer: lift-key`.
- `build.mjs`:
  - Emits `--plix-elevation-lift-*` for each theme.
  - Component durations in ms (bug fix: "duration" matched the `ratio` regex) and unitless scale values.
  - Flutter: `PlixLiftState`, `PlixPress`, `PlixTheme.liftShadow()` and `liftTopLight()`, a `StadiumBorder` on every button and the FAB, and a 1.5 dp `rim` side on FilledButton.
- `css/components.css`: `.px-btn--filled` and `.px-fab` get the conic rim, lift and press squish (transform off under reduced motion). Scan's state layer darkens. Tonal, outlined, text and danger stay flat.
- Flutter: new `PlixLift` widget (conic rim painter, top light, shadows, squish) and `PlixScanButton` wrapped in it. Not compiled: there is no Flutter SDK here.
- Docs pages rebuilt: Button, Scan button, Radius, Elevation and Changelog. `CHANGELOG.md` has the 0.1.2 entry. I also refreshed four stale lines of button copy on the sheet (`index.html`).
- Lab: a **Final** banner at the top uses the real `.px-btn` and `.px-fab` in light and dark, on the page and on a sheet. Contrast is read from `contrast-report.json`. Rounds 1–3 stay below as history.

**One deviation from the lab (please confirm):** the filled button uses `primary` (Orchid 600 light, 300 dark), not Orchid 500. This keeps Scan as the only Orchid 500 control, and the light label goes from 4.64 to 6.55:1. It's a one-token swap back if Mikky wants 500.

**Checks:**
- `build.mjs`: 74 contrast pairs pass. The lowest is 4.64 (Scan); filled is 6.55 light and 9.27 dark.
- Lint is clean on components.css, the lab, `_tests`, docs and Flutter.
- Playwright on docs Button at 1280 and 375, light and dark, plus Scan, Elevation, Radius, Changelog, the lab (×4) and both `_tests`: 0 errors and no horizontal scroll.
- Press measured at `matrix(1.04,0,0,0.92,0,1)`, hover at `translateY(-1px)`.

**Known:**
- In Flutter, `FilledButton.tonal` shares `filledButtonTheme`, so it inherits the primary background and the rim side. This is pre-existing for the background. Needs a `PlixTonalButton` or a style override.
- At DPR 1, Chrome draws the 1.5 dp rim as 1 px.
- Still open from round 3: the colour.md and skill rule text on pills and blur, and hiding Scan on the empty Library.

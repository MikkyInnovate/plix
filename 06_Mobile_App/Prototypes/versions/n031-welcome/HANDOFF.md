# n031 · Welcome to Plix unboxing (one version, 2026-11-09)

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n031-welcome/index.html
Files: `index.html`, `index.css`, `index.js`, `art.js` (generated art sizes) here; art in `05b_Illustration/svg/welcome/` (28 SVGs, light + dark, plus `build_welcome.py`). Nothing live changed, nothing committed.

**Credit.** The idea (a finger-driven unboxing that ends on the logo) comes from Pinterest pin 667517976059648025, "Animación caja 3D top view (Diegui)", posted by Angel Villadiego (as displayed; original creator unverified). No assets or exact staging copied. The art is ours (05b Sticker book).

## What it does
Sealed box from above, Butter tape, Coral tab. Drag the tab down: the tape peels and follows the finger with a short stick at the start, then gives. Let go before 55% and it springs back; past it (or a flick, or a tap/Enter on the tab) it finishes itself. The flaps open onto a bed of torn lecture notes and past questions (handwriting, highlighter, printed question numbers, [5] marks, a coffee ring on Sky paper). The view folds to the front, the logo rises out on a spring and settles, the box falls away, the shreds land, "Welcome to Plix", one line, "Start exploring" in near-black. Tap to button: about 2.5 s.

Replay button and a Dark toggle sit beside the phone (`?theme=dark` also works). `?speed=0.25` slows the whole moment for checking feel.

## Decisions
- **Logo.** `shared/brand/logo/symbol/plix-symbol.svg` (S1), untouched, on white (neutral.0, approved). The rules forbid a turn: "No new tilt, never upright", no stretching, no shadows or glows (`logo.html`). So instead of the reference's spin, it's only ever moved, scaled evenly and mask-revealed by the box: it rises from behind the front wall, then floats a slow few dp and you can tug it and it springs back. It never sits on a non-approved ground: only the wall and shreds cover it, and it only ever shows on white.
- **Copy.** "Free to explore. Free to download. No account." is verbatim from the voice deck. Button is the requested "Start exploring".
- **Skip** (top right, quiet) and **Start exploring** go to a placeholder "Explore opens here in the app".
- **No Orchid in the UI** apart from the logo, per "I need white". The button is `inverse-surface`.

## Where this departs from style.md (brief overrides, needs Mikky's nod if it ever spreads)
No Orchid backing sheet (white screen is the ground); shadows are true neutral greys (`grey-300` light, `grey-800` dark), not Orchid 300; inner shading goes toward Cocoa, not Orchid 900, so nothing turns purple. White cut edge on a white page means the edge only reads through the shadow; that's by design here. Numerals only on the shreds (no words), per the text rule.

## Tokens
Lint clean (`lint.mjs`). Durations and easing are DS tokens. Spring tokens are reused from the nav because the DS has no others: `nav-lens-trail` (tape spring-back and auto-finish), `nav-scan-rise` (logo rise and tug-back). The DS says springs are nav-only without a request; **please log** a `welcome-*` spring request in `shared/TOKEN-REQUESTS.md` (out of my scope to edit). Flaps and shreds use `sticker-settle` easing.

## Haptics (`window.__haptics` logs them in the prototype)
- `primitive.haptic.tick` when the peel crosses the threshold (or on tap/keyboard start).
- `semantic.haptic.celebration-land` (light) when the logo arrives.
Nothing else: no haptic on the release or button. A `welcome.*` semantic haptic would be cleaner; the threshold tick has no semantic of its own yet.

## Wiring it in
After S04 (Continue or Skip) and before Explore (S30): `GoRouter` redirect to `/welcome` when `prefs.welcomeSeen != true`, set `welcomeSeen = true` on Start exploring or Skip. First run only: never shown again, with no entry point from Me. Replay exists only in this prototype.

## Flutter
All 2D layers from `05b_Illustration/svg/welcome/` via `flutter_svg`, stacked: `box-bed`, `flap-*-in`, `flap-*-out`, `tape`, logo, `box-front`, `shred-*`, `tape-flap`. No shaders, no 3D.
- Peel: `GestureDetector` on the tab, `AnimationController.unbounded` driving tape travel `t`; `ClipRect`/`Align` for the tape and flap clips; `SpringSimulation` for the return and auto-finish.
- Flaps: `Transform(scale)` around the hinge (outer face scales out, inner face scales in). View change: `Transform(scale: y)` on the top plane and the wall with `Curves` from the DS. Logo: `SpringSimulation` on translate + uniform scale.
- Reduced motion: `MediaQuery.disableAnimationsOf` → 150 ms cross-fade (`PlixMotion`), no peel.
- `prefers-reduced-motion` and Dark are handled; pre-cache the SVGs before the screen shows.

## Checked (real mouse drag in Chromium, 402 x 874)
Partial drag and spring back; full peel by drag; tap on the tab; keyboard Enter; Replay from the middle of the reveal; logo tug; Start exploring; reduced motion (cross-fade, caption becomes "Tap the tab to open"); dark (opening frame viewed, end state confirmed by state and pixel checks only); 620 px short window (phone scales to fit). 0 console errors. The last art fix (the seam) was confirmed by pixel sampling and a full re-run, not by another look.

## Unverified
- Real touch on a real device; touch went through pointer events only in Chromium. Feel (peel resistance, spring rise) needs a finger.
- Dark logo ground: the app's dark background is `grey-950` #111111, the approved ground is `neutral.950` #110C11. Visually the same, not formally listed.
- `flutter_svg` rendering of the shred pile's `clipPath` (per style.md's note).

## Unfinished
Not wired into the prototype flow or S04. Explore hand-off is a placeholder screen. No Decision_Log or Roadmap row added (out of scope; PM to log).

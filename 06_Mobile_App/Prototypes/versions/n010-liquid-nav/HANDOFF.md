# n010 · Liquid nav (2026-11-08)

**Open:** http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n010-liquid-nav/index.html

Mikky approved n009 S1 and asked for the interaction to "feel liquid… maybe it falls like a liquid". This page is S1's look, unchanged, over the real S10, S30, S50 and S60 pages, with four motions in the switcher: Today (n009's rigid 200 ms slide), L1, L2 and L3. There are also controls for slow-mo ×4, light/dark, reduced motion, the goo filter (L2), and three demo buttons: a lens move, Scan out and back, and fast taps.

- **L1 · Droplet stretch (pick):**
  - **Lens:** two edge springs. The leading edge uses response 0.30 s / damping 0.68 and the trailing edge 0.40 / 0.9. The lens is drawn as a teardrop: a full-radius head and a tail that thins to 72 % as it stretches. The stretch is capped at 1.7 slots (surface tension). Height follows width (−14 % to +5 %).
  - **Scan out:** it falls on a 0.40 / 1.0 spring, squashes on contact (a kicked squash spring), sinks behind a mask at the capsule's edge, sends two rings through the glass and bobs the bar about 2 dp.
  - **Scan back:** it rises on 0.50 / 0.72, with an hourglass neck from the bar that pinches about 240 ms after it emerges. Then it wobbles round.
- **L2 · Gooey merge:**
  - **Lens:** a crisp lens on 0.38 / 0.8, plus a metaball tail on 0.6 / 1.0 and a bridge that thins with distance and snaps on long jumps. This uses an SVG `feGaussianBlur` + `feColorMatrix` threshold on inline shapes.
  - **Scan:** melts in and out through a goo strand clipped to outside the capsule.
  - **Fallback:** without the filter primitives, or with Increase Contrast or Reduce Transparency on, L2 plays L1. The panel switch shows this.
- **L3 · Water lens:**
  - **Lens:** one spring (0.42 / 0.78) whose speed swells the lens by up to 7 % and magnifies the white glyphs under it by up to 1.2×.
  - **Scan:** sinks *through* the glass. Above the surface it stays crisp. Below it, a copy clipped to the capsule is refracted (shifted up ¼ of its depth, 6 % wider) and blurred more with depth, then dissolves.
- **All:**
  - **Technique:** one sim clock, springs throughout (Today is a tween that restarts from the current value), written as transform, opacity, clip-path, mask and filter only.
  - **Tab colour:** the white tab content is a copy of the row clipped to the lens shape, so passing tabs turn white exactly where the lens covers them, with no colour cross-fade.
  - **Choreography:** the lens leads. Scan follows 60 ms behind going out and 90 ms behind coming back.
  - **Reduced motion:** a 150 ms linear cross-fade of the lens (old and new) and of Scan. Nothing moves.
  - **Flutter:** one line per version is on the page.

**Checked:**
- **Frames:** every 40 ms (zoomed at 20–25 ms) through a 3-tab lens move with Scan hiding (Library → Me) and returning (Me → Library), for every version, light and dark. Also a fast-tap run: 6 taps at 110 ms, captured every 40 ms. No jumps, no doubled lens, no leftover blobs, and everything settles.
- **Reduced motion and fallback:** both captured.
- **Labels:** stay white and readable on the lens at rest. Mid-flight they're clipped at the lens edge by design.
- **Browser:** 0 console errors and no sideways scroll at 1440×900 and 390×844 (touch). The rAF loop measured 61 fps. Lint is clean.

**Bugs found and fixed while testing:**
- Chrome lets a `backdrop-filter` leak past a `polygon()` or `path()` clip-path, but not past a mask. That's why Scan uses a gradient mask.
- The white copy of the row was taking taps.
- Today's tween started from the new tab.

**Open:**
- **Tokens:** the springs aren't tokens. If Mikky picks L1, the DS needs `nav-lens-lead` (0.30 / 0.68), `nav-lens-trail` (0.40 / 0.9), `nav-scan-fall` (0.40 / 1.0) and `nav-scan-rise` (0.50 / 0.72). These replace M1's 200 ms slide for this nav (TOKEN-REQUESTS row needed).
- **Light mode:** white glass on a white app makes Scan's liquid parts subtle. They read through soft edges and the disc's squash, and much more strongly in dark.
- **Hub:** n010 isn't in `hub/hub.config.json` (n009 wasn't either).
- **Untouched:** n009, `_shared`, the DS, the screens and proto.js.

**Files:** `index.html`, `n10.css`, `n10.js` (and this note). Debug hook: add `?clock=manual` to the URL, then call `__n10.advance(ms)` to step frames.

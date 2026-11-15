# Logo handoff

## 2026-11-04 · P4 Identity: route B final files · Brand Designer agent (`logo-designer` + `brand-system-studio` P4 + `project-hub` document)

### Delivered
- **`shared/brand/logo/`**: the final kit, 54 files, indexed in `README.md`.
  - Symbol: 5 colourways plus 2 small-drawing files.
  - Wordmark: 3 files.
  - Horizontal lockup: 5 files.
  - Android adaptive icon:
    - foreground, background and monochrome layers as SVG, 432 px PNG and drop-in `res/` XML
    - a `mipmap-anydpi-v26/ic_launcher.xml`
  - Notification icon: SVG, VectorDrawable and 5 density PNGs.
  - Favicon: SVG, an ICO with 16, 32 and 48, the PNGs and the apple-touch 180.
  - Play Store icon: 512 px, 32-bit PNG, 16 KB.
  - `png/` exports.
- **`brand/guide/logo-colourways.json`**: 14 colourways (S1–S5, W1–W3, L1–L5, A1) with the approved ground pairs, token names and hex values, the WCAG contrast for every pair, and a list of banned pairs.
- **`brand/guide/logo.html`**: a 10-sheet brand document in the project-hub template. It covers:
  - cover
  - clear space in c
  - minimum sizes
  - symbol and lockup colourways
  - the adaptive icon in circle, squircle and square masks, plus themed mode
  - a home-screen row in light, dark and themed
  - do and don't
  - files
- **Screenshots:** `brand/guide/logo-1280.png` and `logo-375.png`. Both have 0 console errors, 0 broken images and no sideways scroll.
- **Downloads:** `brand/guide/downloads/plix-logo-kit.zip` (the kit plus the colourways JSON) and `plix-logo-guide.pdf` (10 pages).
- **Generator:** `Logo/p4-src/`:
  - `build_final.py`: SVG, XML and JSON
  - `render.mjs` + `finalize_png.py`: PNG and ICO
  - `doc_final.py`: the guide

  It imports the approved concept geometry unchanged from `Logo/concepts/src/`.

### Decisions I made (small, reversible)
- **c = the peel leg** (34 of the sticker's 100 units). Clear space is 1c, or 0.5c in tight UI. The skill's default unit is cap height, but the wordmark is lowercase and the symbol often travels alone, so I used a measure that exists in both.
- **Two drawings:** the regular drawing from 32 px up, the small drawing (6-unit gap) from 16 to 31 px. The 16 px option without the p was tested and rejected: it reads as a blank sticky note.
- **Favicon = the app-icon tile** (orchid rounded square with the white sticker), not the bare orchid sticker. The bare sticker faded on dark browser tabs in testing.
- **Lockup fixed:** the concept lockup's viewBox clipped the p descender (272 vs 280). The final file uses the true ink box. The proportions are the concept's.
- **Play Store icon** shows the 72 dp launcher window, so it matches the home screen. The sticker sits at about 75 % width, inside Play's 30 % corner radius.
- **The knocked-out p stays transparent everywhere.** On photos, put the symbol on a plate (the app-icon tile). I didn't make a "filled p" variant.

### Checks run
- **SVGs:**
  - Grep for `<text`, transform, filter, mask, gradient, `<image>` and font: none found.
  - Every hex value in the SVG and XML files is a token primitive (checked in code).
- **Android:**
  - The foreground ink box is 53.85 × 54.55 dp with a max radius of 31 dp. That's inside the 66 dp safe zone and above the 48 dp minimum logo size.
  - Spec read on developer.android.com on 2026-11-04 (Adaptive icons; Google Play icon design specifications).
- **Contrast:** every sticker and wordmark pair is 3:1 or better on its approved grounds. The lowest is S1 on neutral.900 at 3.88:1.

### Not done, or caveats
- **Not tested on a real device.** The home-screen and mask views are simulations. Themed tints use Plix tokens, but the real tint comes from the user's wallpaper.
- **No legacy PNG launcher icons** for API < 26 (`mipmap-mdpi…xxxhdpi/ic_launcher.png`). Generate them in the Flutter build from the 432 px layers (`flutter_launcher_icons`) or ask me to render them.
- **Print minimums are assumed** (8 mm, 5 mm, 30 mm). Proof them with the printer.
- **No token requests:** every colour needed exists. `shared/TOKEN-REQUESTS.md` is unchanged.
- **I didn't touch** `Decision_Log`, `Roadmap`, `TRACKER`, `hub` or the project `README.md`. The PM needs to:
  - add a hub section with `"page": "03_Brand_Identity/brand/guide/logo.html"` (it already renders at `/f/03_Brand_Identity/brand/guide/logo.html`)
  - point the hub `logo` and `favicon` at `shared/brand/logo/favicon/favicon.svg`
  - update the P4 status

### Open questions for Mikky
1. **Approve the colourways** (S1–S5, W1–W3, L1–L5, A1)? This is the P4 gate.
2. **App-icon flap is now orchid.200, not orchid.300.** On the orchid ground, orchid.300 measured 2.43:1 and orchid.200 measures 3.16:1. The concept icon used 300 and the concept reversed mark used 200, so I unified on 200. OK?
3. **Do you want a stacked lockup** (symbol above the wordmark) for the splash screen, square avatars and merch? Route B only defined horizontal.
4. **Wordmark:** keep the drawn "plix" (current), or redraw it to match Plix Sans once you confirm the typeface? This has been open since P3b.
5. **Flap on light grounds** is orchid.300 on white at 1.91:1. It's decorative (the sticker edge passes at 4.64), but it's faint on cheap screens. Keep it, or use S3 (one colour) at small sizes on light?

### What the next agent must know
- **P5 assets and the design system:** take logo files from `shared/brand/logo/` only. Pick the colourway from `logo-colourways.json` by ground. Never recolour, re-tilt or re-space.
- **On a person's Tag colour,** sign with S4 or S5, using that Tag's `tagText` token. Never put orchid on a Tag colour.
- **P4d tokens** can reference the colourway IDs (for example `logo.onLight = S1`).
- **Flutter developer:**
  - Copy `app-icon/android/res/` into `android/app/src/main/res/`.
  - Set the notification small icon to `ic_stat_plix`.
  - Keep dynamic colour off.
- **The colourways depend on `colour.tokens.json` v0.1.0,** which is still waiting on Mikky's approval. If a token changes, re-run `build_final.py`, then `render.mjs` and `doc_final.py`.

## 2026-11-04 · P4 update: approvals + stacked lockup · Brand Designer agent
**Mikky approved** (relayed by the PM):
- all 14 colourways
- the peel colour change from orchid.300 to orchid.200
- keeping the drawn wordmark

`logo-colourways.json` is now v1.1.0 with status approved. Open questions 1, 2 and 4 above are closed.

**Added: the stacked lockup** (open question 3; Mikky asked for it).
- **Files:** `lockup/plix-lockup-stacked{,-on-dark,-reversed,-mono-ink,-mono-white}.svg` (colourways L1–L5) plus `png/*-stacked-*-1600.png`.
- **Colourways:** `logo-colourways.json` gives L1–L5 a `file_stacked` field. No new colourway IDs; the approved 14 are unchanged.
- **Guide:** a new sheet 06, "Stacked lockup", in `brand/guide/logo.html` (now 11 sheets). README, ZIP, PDF and `logo-1280.png` / `logo-375.png` are regenerated. No console errors, broken images or sideways scroll at either width.
- **Construction:**
  - The sticker is centred on the wordmark's ink box. It's a step larger than in the horizontal lockup (fit radius 56 vs 46), so the symbol leads when stacked. I tested 46 and 56 side by side; 46 looked timid.
  - The gap is 0.928c in both lockups.
  - Ink box 6.082c × 7.775c.
  - Minimum size: 64 px wide on screen, 16 mm in print (assumed).
- **Generator:** `stacked_geometry()` / `stacked_file()` in `Logo/p4-src/build_final.py`. `render.mjs` exports stacked lockups at 1600 px.

**Kept: the PM's `SAFE_R = 27`** (Mikky: the icon was too big). The foreground ink box is now **46.9 × 47.5 dp**. That's about 1 dp under the "logo at least 48 × 48 dp" guidance on developer.android.com (Adaptive icons, read 2026-11-04). It isn't a hard rule, but the guide's adaptive sheet quotes "48 dp min". **For Mikky:** either accept it as is, or use `SAFE_R = 27.7`, which gives exactly 48 dp and is visually almost identical.

**Still open:**
- the flap on light grounds (question 5)
- a real-device test
- legacy PNG mipmaps
- the hub section (PM)

# n009 · Nav from the reference (2026-11-08)

**Open:** http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n009-nav-ref/index.html

Mikky sent a reference nav: a soft grey pill of icon-only tabs, the active icon filled in the accent colour, and a separate solid accent circle with a "+". Three versions in Plix tokens and Phosphor, over the real S10, S30, S50 and S60 pages (`?proto=1`, as n007-look does), plus today's E1 in the switcher and a side-by-side strip of all four at rest.

- **R1 · Faithful:** opaque `surface-container` pill (dark `surface-container-low`), no edge, shadow or lens. Active = Phosphor Fill in Orchid (`nav-active`). Scan = a 56 dp `brand` circle with a white `scan` glyph and the nav shadow. Tab switch: Regular fades out in 150 ms, Fill fades in over 200 ms and scales 0.88 → 1.
- **R2 · Faithful + fold:** R1 plus n007 B's fold. At the top of a page the grey runs edge to edge (92 dp) with Scan docked in the fifth column. The columns are solved so that column's centre is Scan's resting centre, so Scan never moves; only its shadow fades in. One clipped surface on a 500 ms critically damped spring.
- **R3 · Ink + dot (pick):** R1, with the active glyph as the ink Fill and a 4 dp Orchid dot that slides under it (200 ms, M1). Me active = the Tag + the dot (no ring, which would touch the dot).
- Files: `index.html`, `n9.css`, `n9.js` (new files only). `_shared`, nav.js/nav.css, the screens, proto.js and the DS are untouched. Lint is clean (it checks the html and css; it skips js). Inter is loaded for the preview only.
- Checked at 1440×900 and 390×844 (touch): 0 console errors, no sideways scroll. Light and dark, Pro (402) and Pro Max (440), mid-fold frames at 200 and 600 ms (×4 slow) and mid-unfold, mid-switch for R1 and R3, long-press tooltip, the Me tab, the end of the list clearing the bar, and reduced motion (instant swap, focus ring visible). Measured: icon, tab and dot centres all at 57.25; Scan glyph centred in its disc (358, 818); badge 12 right of the slot centre, inside the pill.
- **Changed from the brief:** I tried R1 at 86 % over a 20 px backdrop blur first. Text under the bar ghosted through as grey smudges, so the pill is opaque, which matches the DS "no glass" exception. My first R3 twist (the pill lifts to white once content is under it) didn't hold up either: content sits under the bar at the top of most pages too, so it would almost always be lifted. I replaced it with ink + dot.
- **Open:** if Mikky picks one, the DS needs token rows before it ships: a `nav-surface` change to `surface-container` and Scan back to `brand`, which reverses logged exception (4). R3 also needs a nav-dot size and an offset. Scan stays hidden on Leaderboard and Me (PRD §7). n009 isn't listed in `hub/hub.config.json` (the brief allowed new files only).

## Round 2 (2026-11-08): Scan off the row, after Mikky's R1 note

Mikky liked R1. His change: the pill becomes a plain, centred iOS tab bar, and Scan comes off its row to float above it. Added to the same page as S1, S2 and S3 (R1–R3 and Today stay). It opens on S1.
- **Pill:** the full width minus 16 dp gutters, centred (iOS 26's tab bar), not a narrower capsule. At 402 that's four 90.5 × 48 slots; R1's grey and Orchid Fill.
- **S1 (pick):** Scan floats 12 dp above the pill, its right edge on the pill's right edge (measured 330–386 at 402).
- **S2:** Scan centred 12 dp above the pill.
- **S3:** Scan centred on the pill's top edge at the right end, with a 4 dp page-colour ring. The pill keeps a 68 dp seat for it, so the tabs are 73.5 dp. On Leaderboard and Me, Scan leaves first and the tabs then slide into its seat; on the way back the tabs make room first, then Scan fades in.
- **Scroll:** Scan stays put and does **not** shrink: a target that changes size under the thumb is harder to hit. Lists end 24 dp above Scan: 176 dp of padding for S1 and S2, 140 for S3, against 116 for round 1. Measured: the last card ends at 698 against Scan's top at 722 (S1, S2), and at 734 against 758 for S3.
- **Also:** Scan hides while a toast shows (PRD §7). A long-pressed tab's name now shows above S2's Scan.
- **Checked:** light and dark, Pro and Pro Max, end of list, tooltip, mid-frame of S3's reflow, the strip. 0 errors and no sideways scroll at 1440×900 and 390×844. Lint clean.

## Round 3 (2026-11-08): today's nav, only the layout changes

Mikky: "The only thing we are changing is the interaction. Use the same nav we had before." The grey pill and the solid Orchid Scan are gone. S1–S3 now draw today's E1 exactly, using nav.css's values: white capsule (dark `surface-container`), the soft shadow, the G1 glass lens with its white rim and the M1 200 ms slide, Phosphor Regular → Fill in Orchid 600 (dark 400) as a plain cross-fade, the locked badge spot, and the white Scan circle with its ink glyph.
- The switcher is now Today, S1, S2, S3; R1–R3 are out of the UI (their code stays in n9.js). The strip shows Today first.
- **S1 (pick):** today's 306 dp capsule, centred (48 dp margins); Scan 12 dp above it, its right edge on the capsule's (Scan at 298–354).
- **S2:** the same capsule; Scan centred 12 dp above it.
- **S3:** the capsule runs the full width minus 16 dp gutters, with a 68 dp seat so the slots stay 73.5 (today's are 74.5); Scan is centred on the top edge at the right end. No ring: the white-on-white is separated by Scan's own shadow.
- **Checked:** the lens is aligned with the active slot (S1 at 52/794, 74.5 × 48, glyph centred), Scan's glyph centred, its shadow not clipped, and the list's end 24 dp above Scan. Light and dark, Pro and Pro Max, a mid lens-slide frame. 0 errors and no sideways scroll at 1440×900 and 390×844. Lint clean.

## Round 4 (2026-11-08): glass, full width, labels, Orchid droplet

Mikky: "Restore the glassy vibe, and make it bigger so it takes the entire bottom part; it looks cramped in the middle now." Then he added: the lens changes colour instead of the icon, labels go under the icons, and "the outline isn't glassy enough. Look at iOS 26." This is in S1, S2 and S3. Today (E1) hasn't changed.
- **Glass:** white at 72 % (dark: `surface-container` at 72 %) with `backdrop-filter: blur(20px) saturate(180%)` (plus `-webkit-`), on the capsule and Scan elements themselves. They sit above the page iframes in the same document and stacking context, and no ancestor creates a backdrop root. Measured: the computed filter is `blur(20px) saturate(1.8)`, and handwriting under the bar blurs to soft tone. Reduced transparency makes it solid.
- **Rim (first pass, iOS 26):** a 1 dp white catch-light on the top and left at 70 %, a 1 dp darker bottom edge at 6 %, and an outer half-dp hairline at 8 % (dark: 24 % / 40 % / white 10 %), over today's soft shadow. Scan has the same rim.
- **Active = Orchid glass droplet:** the lens is Orchid 600 at 86 %, deepening to 700 at 92 %, with a white catch-light on top and a deeper lip at the bottom. The Fill glyph and label on it go white (4.77:1 at worst, over a white backdrop). Rest icons and labels are ink. The badge on the active tab flips to white with Orchid numerals, and Me active gets a white ring. The focus ring sits 2 dp outside the droplet, so it shows on the glass. M1 slide unchanged.
- **Labels:** Library, Explore, Leaderboard, Me in 12 px medium under each 24 dp glyph. They replace the long-press tooltip in S versions.
- **Size:** 68 dp tall, full width minus 16 dp gutters (370 at Pro, 408 at Pro Max), inset 6. Lenses are 89.5 × 56 pills (99 at Pro Max) with concentric corners (34 − 6 = 28). Scan is 12 dp above the capsule, right edges aligned (330–386 at Pro). Lists end 24 dp above Scan (last card 686 vs Scan top 710). S50's pinned You row now ends on the capsule's top edge rather than under it.
- **S3:** the lens and tabs now widen into Scan's seat when it hides. Before, "Leaderboard" clipped on its droplet. Seated tabs are 73 dp, and the label only just fits.
- **Checked:** S1 at rest, mid-scroll over the busiest notes and at the end, in light and dark, at Pro and Pro Max. Also S2 and S3 mid-scroll in both themes, every tab active in both themes, S3 on Leaderboard, keyboard focus and the strip. 0 console errors and no sideways scroll at 1440×900 and 390×844 (an empty favicon link stops the server's /favicon.ico 404). Lint clean.
- **Open:** the iOS 26 spec (`04_UI_Research/liquid-glass-spec.md`) didn't exist when I handed back, so its "Recipe for Plix" hasn't been applied. The rim above is the coordinator's first pass. Glass, the Orchid droplet and labels reverse logged nav exceptions (1)–(3), so they need DS token rows before they ship.

## Round 5 (2026-11-08): the Liquid Glass recipe applied

`04_UI_Research/liquid-glass-spec.md` "Recipe for Plix" v0.1, in tokens (white = grey-0, black = scrim; lint clean), on S1, S2 and S3.
- **Capsule (`.r-lift.lg-capsule`):** the recipe's layers, applied as written:
  - `blur(10px) saturate(180%) brightness(1.05)` (dark 0.9), with literal `-webkit-` values
  - a 1 dp angular rim (`::before`, `mask-composite`), brightest top-left
  - 1 dp specular lines top and bottom, a bevel glow and a bottom bevel shade
  - a 0.5 dp hairline over today's soft shadow

  **Tint nudged:** white 84 → 76 % instead of the recipe's 80 → 72 %, so the PM's bug (page text reading through the labels) is gone at 10 px blur. Dark is the recipe's grey-900 66 → 74 %.
- **Lens:** Orchid 600 at 88 %, with a white sheen in the top 40 % only, a hairline rim, a bottom thickness shade and the recipe's soft Orchid light underneath. It has no backdrop-filter. The white glyph and label hold 5.09:1 at worst.
- **Labels and badge:** rest labels are grey-700 (dark grey-200). The badge is white with Orchid numerals on the lens.
- **Scan (`.r-disc.lg-button`):** the same material. On press it glows from the pointer's position (`--lg-press-x/y`).
- **Fallbacks:** with no backdrop-filter, 94 % opaque. Reduce Transparency gives `nav-surface`. Increase Contrast gives a solid surface with an ink ring, a solid Orchid 700 lens and ink labels. Tab motion stays M1 (200 ms). The recipe's 300 ms settle with the droplet stretch isn't applied, because the brief locked M1.
- **Not done:** the optional Chromium-only SVG edge refraction. Everything here works without it, including in Safari.
- **Dark-mode bug:** the screens *are* themed. Every frame loads with `?theme=dark` and reports `data-theme=dark` with a #111 body, on first load and on toggle. The white behind the bar is the page thumbnails, which are paper in both themes (DS page-grid rule). If Mikky wants them dimmed in dark, that's a screens/DS change, not a nav one.
- **Checked:** S1 at rest, mid-scroll (busiest notes) and at the end, in light and dark, at Pro and Pro Max. Also S2 and S3 mid-scroll and Leaderboard in both themes, plus the strip. Labels stay crisp over the busy notes, and nothing clips. 0 console errors and no sideways scroll at 1440×900 and 390×844. Lint clean.

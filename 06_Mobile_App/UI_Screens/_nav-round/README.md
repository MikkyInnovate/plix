# Nav round (2026-11-05)

## Final pick, shipped (2026-11-06)

**T3 icon-only capsule + E1 Clean white edge (Mikky) + G1 lens with the white rim (Mikky) + M1 Slide (PM) + Phosphor glyphs (Mikky).** It now lives in the real screens: `_shared/nav.js` + `_shared/nav.css` (all 96 frames of the A board, light and dark), and every app icon moved to Phosphor in `_shared/icons.js` (Regular at rest, Fill for active and selected; MIT licence in `_shared/vendor/phosphor/LICENSE`).

- 264 × 56 capsule at 360 dp, four 64 × 48 slots, 4 dp lens inset, 56 dp Scan beside it. Opaque white (dark: surface-container), no border, soft shadow only.
- Lens: grey-100 40→65 % fill with a white inset rim (dark: white 10→7 % with a 22 % / 9 % rim), no blur. Active glyph is Phosphor Fill in Orchid 600 (dark Orchid 400).
- M1: the lens slides between tabs in 200 ms; off under reduced motion.
- Icon-only with TalkBack names and a 500 ms long-press tooltip; 16 dp badge clear of the lens; Me is the person's 24 dp Tag.
- Logged exceptions: no border, opaque white, filled Fill glyph on active, white Scan (DS skill, Nav bar section; icons.md §4).
- E2 / E3, G2 / G3, M2 / M3 and the earlier rounds below stay on this board as history.


## Capsule edge: E1 / E2 / E3 (2026-11-06, current, top of the board)

Mikky, on the Phosphor G1 bar at 3×: "the outside outline of the nav bar… that's not totally white. It should be neat and glassy." The cause was the grey hairline (`--r3-line`) around the capsule and the Scan circle. All three treatments remove it from both. The G1 lens and Phosphor glyphs are unchanged. Turn it on with `NavR3.bottom({ edge: 1|2|3 })` / `mount()`, or `&edge=N` on screen.html.

- **E1 Clean white:** opaque white with no border. The edge is a soft neutral shadow, `0 8 24` at 8% + `0 1 4` at 6% (dark 45% / 35%).
- **E2 Glass (recommended):**
  - White 72% (dark: 86% of surface-container) with a 22 px backdrop blur and saturate 1.8.
  - A white inset rim, 80% on the top edge and 60% around (dark: 22% / 9% white, never grey), plus the E1 shadow.
  - Dark started at 72% too, but white pages under the bar turned it mid-grey, so it's 86%.
- **E3 Liquid glass:** E2 plus a specular top gradient (white 70% fading to clear by 45%) and a bright bottom rim (white 70%; dark 12%).
- **G1 lens on the E bars (PM at 3×: "a grey pill with a grey ring"):**
  - The 6% black rim and the outer shadow are gone.
  - The fill is a very light neutral glass well: grey-100 at 40→65% over the capsule, about #F5F5F5 to #F0F0F0. Orchid 600 Fill on it is 5.6:1 or better.
  - It has the same white inset rim as the E2 capsule (80% on top, 60% around). Dark: white 10→7% fill with a white 22% / 9% rim; Orchid 400 holds at least 3.4:1.
  - The lens's own blur is off. Its 20 px blur reached past the capsule edge, which is only 4 dp away, and pulled the page into a dark or pale ring. The capsule is the glass now, so the bar has one blur instead of two.
  - Pixel rows at the lens edge go 255 → 250 → 244 in light and 45 → 75 (rim) → 62 in dark, never darker than the fill.
- **Why E2:**
  - Over white, it reads as pure white with no line. Over the piles, the blur turns the handwriting into a soft wash, so it's glass.
  - E1 is neat but never glassy.
  - E3's specular band starts to read as a shiny button at 56 dp.
- **The board:** each treatment is shown over the real S10 piles (live screen.html crops, so the blur has content to work on) and over a plain area, in light and dark. 3× zooms show the piles in light and dark.
- **Live demo:** it now runs G1 on the E2 bar.
- **Performance:**
  - Blur is a nav-only exception, applied to one static capsule and one static circle.
  - The lens animates inside them, transform only.
  - There's a solid fallback without backdrop-filter.
- **Checks:**
  - Every frame viewed at 1× and 3× with no grey line on the capsule or Scan edge.
  - The board at 390 and 1440: 0 errors and no sideways scroll.
  - Lint clean.

## Phosphor, the Orchid icon on a glass lens (2026-11-06)

Mikky picked **Phosphor** on the icon-library board ("this is cool"). His one issue: "when it's clicked, you don't show the purple icon." So the selected tab is now the icon itself in Orchid on a glass lens, like his iOS pins, with no solid disc. Turn it on with `NavR3.bottom({ ph: 1|2|3 })` / `mount()`, or `&ph=N` on screen.html.

- **Icons:** stock Phosphor, `@phosphor-icons/core` 2.1.1 (MIT, `vendor/PHOSPHOR-LICENSE.txt`), in `ph-icons.js` (`PlixPH.reg` / `PlixPH.fill`). The paths are unmodified, and every file was compared byte for byte with the npm package and with `_icon-libraries/vendor/phosphor/`: `book-open`, `compass`, `ranking`, `scan`, `user-circle` (Regular + Fill) and `file-plus` (Regular, Add pages).
- **At rest:** Regular in ink at 24 dp (`nav-bar-icon-size`), Phosphor's design size, so the 16/256 stroke lands at 1.5 dp. The capsule is pure white.
- **Active:** the same icon in Fill. Orchid 600 in light mode, 5.3–5.9:1 on the lenses. In dark mode, Orchid 400 is the only step that holds 3:1 on every dark lens (3.2–3.5:1); 500 gets 2.0:1. There's no disc.
- **Lenses:**
  - **G1 Clear glass (recommended):** a scrim 8→4% gradient fill (dark: white 15→9%), a 20 px backdrop blur with saturate 1.8, a 1 px top highlight, a hairline rim and a soft shadow.
  - **G2 Orchid glass:** the same glass with Orchid 12→8%.
  - **G3 Grey lens:** flat surface-container, no blur.
- **Why G1:** it matches the iOS pin, with neutral glass and the colour only in the selected icon. G2's tint spends the Orchid twice and drifts toward the lilac look Mikky rejected. G3 loses the glass.
- **Me, signed in:** the 24 dp Tag. Active, a 2 dp Orchid outline with a 2 dp clear gap, so the glass shows through the gap.
- **Badge and dot:** unchanged (the slot-pinned 16 dp count; the dot on the Tag), with a capsule-colour ring in both states.
- **Scan:** Phosphor `scan` Regular in ink, inside the 56 dp white circle.
- **Grid:** unchanged. Capsule 264 × 56 at 360 dp, inset 4, four 64 × 48 slots, and the lens is one slot.
- **Glass is a nav-only exception.** For performance:
  - The blur is limited to the 64 × 48 lens, and the lens only animates transform (opacity on M3).
  - There's a solid fallback without backdrop-filter.
  - On an opaque capsule the blur samples white, so the fill, highlight and rim carry the look.
- **Live demo:** now runs G1, with the M1/M2/M3 switcher, slow motion, reduced motion and dark. The timeline tables were rewritten for the disc-less glyph swap (Regular ink ↔ Fill Orchid).
- **Collapsed on the board:** the Hugeicons glyph picker and the Hugeicons I1/I2/I3 pass are now collapsed archives.
- **Checks:**
  - Strips (5 states × G1/G2/G3, light and dark) and 3× zooms viewed by eye.
  - Playwright (M1, M2, M3, slow, reduced motion, dark M1 and M2) with fast taps and a long-press: 0 errors, the lens centred on the selected slot, Fill opacity 1 in Orchid 600 or 400, and the long-press names the tab without switching.
  - The board at 390 and 1440: 0 errors and no sideways scroll.
  - Lint clean.

## Glyph picker (2026-11-06; superseded by Phosphor, collapsed)

Mikky wants **different glyphs**, keeping the I1 Disc style and size (1.5 stroke, 22 dp, white glyph in the 32 dp Orchid disc). The board's `#gp` section shows 4–5 stock Hugeicons free candidates per tab (stroke-rounded 4.4.0, unmodified paths, every name checked against `dist/esm/<Name>Icon.js`). Each one sits in the real bar at 1×, active and at rest (Scan: light and dark), plus a 3× tile, labelled with its exact name. Below them are two full bars, Recommended and Most familiar, in light and dark with 3× zooms. The candidates live in `hg-picker.js` (`PlixHGP`, each with its optical scale) and render through `NavR3.bottom({ g })`, a new optional per-key glyph override. Leaving `g` out keeps `hg-icons.js`.

| Tab | Candidates | Recommended | Most familiar |
|---|---|---|---|
| Library | Book02 (now), BookOpen01, Library, Notebook, Folder01 | **BookOpen01** | Library |
| Explore | DiscoverCircle (now), DiscoverSquare, Search01, Globe02, Navigation03 | **DiscoverCircle** | Search01 (repeats the header search icon) |
| Leaderboard | Chart01 (now), ChartBarLine, Ranking*, Champion*, Crown* | **Chart01** | Champion* |
| Scan | Scan (now), ScanText, ScanImage, FileScan, Camera01 | **ScanText** | Camera01 |
| Me, guest | User (now), User02, UserCircle, UserAccount | **UserCircle** | UserCircle |

\* Breaks the icons.md §6 ban (star, trophy, crown). Tagged on the board as "Mikky can lift it".

**Not shown, and why:** `Compass01` is a drawing compass and `Compass` looks like a stopwatch; `DocumentScan` doesn't exist in the free set.

**Optical scales** (from measured bounding boxes): Ranking and Champion 1.04 (sparse); DiscoverSquare, Notebook 0.94; Library, Folder01, ChartBarLine, Camera01, UserAccount 0.96; Navigation03 1.06; the rest as before or 1.

## The neat icon pass: stock Hugeicons, I1 / I2 / I3

Mikky: "I need neat icons, these are not neat." The custom filled nav glyphs were blobby at 24 dp, Explore's thin stroke clashed with the others, the badge covered the disc and the Tag read bigger than the icons. The bar now uses **stock Hugeicons free glyphs** (`@hugeicons/core-free-icons` 4.4.0, stroke-rounded, MIT, licence in `vendor/HUGEICONS-LICENSE.md`). The paths are unmodified and every name was checked against the package's `dist/esm/<Name>Icon.js`. Turn it on with `ic: 1|2|3` in `NavR3.bottom()` / `mount()`, or `&ic=N` on screen.html.

**Glyphs:**

| Tab | Glyph | Optical scale | Why |
|---|---|---|---|
| Library | `Book02` | 0.96 | The cleanest book. It's tall (16 × 20 box), so it's trimmed |
| Explore | `DiscoverCircle` | 1 | Compass in a circle, 20 × 20, the reference size |
| Leaderboard | `Chart01` | 1.08 | Three bars, middle tallest. It's short (17 × 16), so it's lifted. `Podium` is a trophy cup and `Ranking` has a star, both banned by icons.md §6 |
| Scan | `Scan` | 1 | 18 × 18 corners, 22 dp, ink, in the white circle |
| Me (guest) | `User` | 1.04 | 16 × 18, so it's lifted slightly |
| Add pages | `FileAdd` | 0.96 | For the Scan-sheet state |

The scales come from each glyph's measured bounding box in its 24-unit grid. They're kept in `PlixHG_SCALE` (`hg-icons.js`) and applied as `--s`.

**Treatments (all 22 dp glyphs, ink at rest):**
- **I1 Disc (recommended):** 1.5 stroke. The active tab shows the same line glyph in white inside a 32 dp Orchid disc (space-9) on the grey lens, so nothing changes shape when you switch tabs.
- **I2 Tint:** 1.5 stroke. The active tab is the Orchid line glyph on the lens, with no disc. It's the lightest of the three, but a thin Orchid line is a weak "you are here", especially in dark mode.
- **I3 iOS weight:** 2.0 stroke with the I1 disc. It's closer to iOS, but at 22 dp the book's text lines and the compass needle start to clog.

**Shared details:**
- **Badge:** 16 dp, pinned to the slot (top 2, left = centre + 12) rather than the glyph, so it sits clear of the 32 dp disc. A ring in the bar or lens colour separates the two.
- **Me avatar:** kept at 24 dp (`nav-bar-icon-size`) rather than the 26–28 asked for. A filled photo circle reads optically larger than a 22 dp line glyph, and its active ring then lands at 32 = the disc. The dot sits on the Tag's top-right.
- **Live demo:** now runs I1 (`ic=1`).

**Checks:**
- Light, dark and tooltip strips viewed at 1×, and 3× zooms of all three treatments.
- Playwright (M1, M2, M3, slow, reduced motion, dark) with fast taps and a long-press: 0 errors, the lens settles on the right slot, and the long-press shows the name without switching.

## T3 picked, icon-only, plus three tab-switch motions

Mikky picked T3 ("love this"): outline black glyphs at rest; the active tab's filled white glyph in a solid Orchid 600 disc on a grey lens; a white Scan circle with a black glyph. He then asked to "remove the labels in the nav", so T3 is now **icon-only**. This is `NavR3.bottom({ t: 3, io: true })`, and `&io=1` on screen.html.

**Icon-only grid (360 dp, spacing tokens only):**
- **Capsule:** 360 − 16 − 16 (margins, space-6) − 56 (Scan, space-12) − 8 (gap, space-4) = **264 × 56** (space-12). That's 8 dp shorter than the labelled bar. Scan stays the capsule's height: a 56 dp circle.
- **Inner padding = lens inset = 4** (space-2) on every side. The lens radius is 24, concentric with the capsule's 28.
- **Slots:** (264 − 8) ÷ 4 = **four identical 64 × 48 slots**. Every target is at least 48 dp, and the lens is one slot.
- **Disc:** 36 dp, centred in its slot, with 6 above and below and 14 either side. The 24 dp glyph is centred in the disc. Badges sit on the glyph's top-right corner, the Me dot on the Tag's, and signed in, Me is still the round Tag.
- **Measured with Playwright:** the capsule is 264 × 56, the lens 64 × 48 with a 4 dp inset at the top and bottom, and the lens lines up exactly with the selected slot.

**Names without labels:**
- Every tab keeps its aria-label for TalkBack: "Library, 2 new", "Explore", "Leaderboard" and "Me, @ifeoma, publication status changed".
- A long-press (500 ms) shows the name in an inverse-surface tooltip above the bar, which hides 1.5 s after release. A long-press only names the tab and doesn't switch to it, as on Android.
- The "Leaderboard vs Ranks" question is moot and has been removed.

**Motion** (live demo on the board, with an M1/M2/M3 switcher, 0.25× slow motion, reduce-motion and dark toggles; on screen.html, use `?round=3&t=3&m=1|2|3&slow=1&rm=1`):
- **M1 Slide (recommended):** the shared lens slides to the new slot (200 ms, state-change easing). The disc scales 0.8 → 1 in place on the new tab while the old one fades out (150 ms).
- **M2 Liquid stretch:** the lens stretches leading edge first, then settles, with no overshoot. The disc travels with it (260 ms, a token request). It's driven by WAAPI, starting from the live transform.
- **M3 Quiet:** nothing travels. Each slot's lens and disc fade and scale in place.

**Shared by all three:**
- Transform and opacity only, plus the label colour.
- Press scales the tapped slot to 0.96 for 100 ms.
- Interruptible. Playwright tapped through all four tabs every 40–55 ms: no errors, every animation settled on the right slot, and there were no jumps between frames.
- Haptic is `haptic.everyday` = none.
- Reduced motion is instant, with only the colour changing.

**Files:**
- `r3.js`: `NavR3.bottom()` for static frames and `NavR3.mount()` for the live controller.
- `r3.css`: the geometry and motion.
- `vendor/app.js`: mounts the live controller for `round=3`.

## Round 3 explorations (collapsed on the board)

Mikky rejected round 2 (thin, grey, outlined, lilac). His primary target is now an iOS notes-app tab bar (`refs-mikky/refs.md`, ref 4), with the finance-app bar (ref 3) as the alternative. He wants "a neat white app, including the nav", with purple in only a few places.

The round is built from `r3.css`, `r3.js` and `nav-icons.js`. The live S10 version is at `screen.html?round=3&t=1|2|3`.

| Version | Idea |
|---|---|
| **T1 Accent only (recommended, ref 4)** | A pure white capsule with a soft neutral shadow. Every tab uses its approved **filled** glyph in black, with an 11 sp semibold black label. The active tab is the same glyph and label in Orchid, with no circle and no lens. Scan is a solid Orchid 600 circle with the white `scan-filled` glyph, using the neutral shadow and no Lift. |
| T2 Accent + lens | T1 plus a neutral grey lens behind the active tab. |
| T3 Orchid circle (ref 3) | Outline glyphs at rest. The active tab's white filled glyph sits in a 36 dp Orchid 600 circle on a grey lens. Scan is a white circle with a black glyph. |

Glass is dropped from this round and kept only in round 2's archive.

**Dark mode:**
- A neutral dark grey capsule (#2B2B2B) with white filled glyphs.
- The active tab uses Orchid 400. Orchid 600 is only 2.2:1 and Orchid 500 3.05:1, which is too low for an 11 sp label. Orchid 400 is 5.1:1.
- The same Orchid 600 Scan circle.

**Badge:** Orchid 600 with white numerals, in both themes.

**Nav-only exceptions:**
- No sticker cut, flat Orchid offset or Lift.
- A neutral shadow.
- Filled glyphs at rest on T1 and T2. icons.md §4 keeps filled for the selected tab only.
- Neutrals mixed from white and black, to be swapped for DS v0.2.1's neutral surfaces.
- A round Tag avatar.

**Icons:** Plix's approved nav set (`03_Brand_Identity/brand/foundations/icons/nav/`, icons.md §4), copied untouched into `nav-icons.js` at 24 dp. Library and Explore come from Hugeicons, and plix:rank and plix:tag are Plix's own. Add pages uses `plix:stack`. The S10 header uses Hugeicons `Search01` and `ArrowUpDown`. No trophies (§6).

Everything above is logged in `TOKEN-REQUESTS.md`.

## Round 2: a standard tab bar (not picked: "not the iOS icons and colours", collapsed on the board)

Mikky's verdict on round 1: "please give me the normal iOS standard nav, I don't need anything gamey."

Round 2 drops every sticker, slab, Lift, tilt and chunky icon. It offers three plain tab bars, built from `r2.css`, `r2.js` and `nav-icons.js`. The live S10 version is at `screen.html?round=2&r=1|2|3`.

| Version | Idea |
|---|---|
| **R1 Floating capsule, solid (recommended)** | A white capsule (dark: an elevated neutral) with a hairline and a soft neutral shadow. Thin line icons. The active tab is an Orchid icon and label on a very light lens. Scan is a plain white circle with an Orchid icon. |
| R2 Floating capsule, glass | R1 as frosted glass: the surface at 66% (88% in dark) over a 24 dp backdrop blur. Flutter's BackdropFilter cost on budget phones is the catch. |
| R3 Classic docked tab bar | Full width with a hairline top border. Four icon and label tabs, the active one tinted Orchid. Scan is a plain round button above the bar, bottom right. |

The board also offers two Scan styles: plain (picked) or a solid Orchid circle.

**Nav-only exceptions (Mikky asked for standard):**
- No sticker cut, flat Orchid offset or Lift on the nav or on Scan. They use a soft neutral ambient shadow instead.
- Blur on R2 only.
- The Me avatar is round and untilted in the nav.

**Icons:** now the approved Plix nav set (outline at rest, filled when active), like round 3.

All of this is logged in `03_Brand_Identity/shared/TOKEN-REQUESTS.md`.

## Round 1: the floating capsule (not picked: "too gamey", collapsed at the bottom of the board)

**Brief.** Mikky rejected the stock bottom nav and floating Scan ("we need something better") and set a standard: his two pins in `refs-mikky/` show a floating capsule tab bar with the active tab in a lens and a separate round action button. We cooked 3 versions on that structure, flat (no glass).

**Board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/_nav-round/index.html (T3 with the live motion demo on top; the round 3 explorations and rounds 2 and 1 collapsed)

| Version | Idea |
|---|---|
| V1 Labelled capsule | Labelled tabs, a neutral lens with an Orchid icon and label, and a round Lift Scan beside the capsule. The capsule keeps its place when Scan leaves. Nothing collapses on scroll. |
| V2 Expandable capsule | Icon-only tabs. The active tab opens to icon + label in a tonal lens. On scroll down it folds to the active tab and Scan stays. It re-centres when Scan leaves. |
| **V3 Sticker lens (recommended)** | V1 on a toned capsule, but the active tab becomes a 42 dp die-cut Tag sticker (Tag corner, white cut, flat Orchid offset) turned −8° with its icon and label. On Me the sticker takes the person's Tag colour. Scan is a round sticker too. |

**Recommendation: V3.** It's the only version that gives the nav a Plix identity, and it keeps labels on every tab and the tabs in fixed positions. It costs V1 plus about half a day in Flutter. It needs Mikky's yes on two rule exceptions: the Tag sticker in app chrome, and the sticker finish replacing the Lift on Scan. Fallback: V1.

## Decisions it reopens

These are also logged in `03_Brand_Identity/shared/TOKEN-REQUESTS.md`:

- The lens reverses two rules: "no indicator pill" (Decision_Log 2026-11-04) and "pills are for buttons only" (PRD §13b).
- Round Scan drops its visible label.
- V1 only: the selected label turns primary.
- V2 only: drops "labels always".
- V3 only: the sticker exceptions above.

## Files

| File | What it is |
|---|---|
| `index.html`, `board.css` | The board: 3 columns (V1 · V2 · V3) holding phones in context, every state at 360 dp, the specs, and the glass exception (light and dark). |
| `nav-round.css`, `nav-round.js` | The capsule component. `NavRound.row({ v, active, guest, badge, dot, scan, scanKind, condensed, translucent, pressed })`. |
| `screen.html` | A copy of `S10-library/a-pile.html` wearing the capsule. Params: `?v=1\|2\|3&theme=&active=&scroll=1&st=&glass=1&state=guest` (`glass=1` = the blur exception). |
| `vendor/` | Copies of the `_shared/` files taken on 2026-11-05. `vendor/app.js` is edited: `mount()` draws the capsule, nav taps switch in place, scroll folds V2, and doc and Scan taps stay on the page. |
| `r2.css`, `r2.js` | Round 2: `NavR2.bottom({ r, active, guest, badge, dot, scan, scanKind, scanStyle, pressed })`. On screen.html, use `?round=2&r=1\|2\|3`. |
| `r3.css`, `r3.js` | Round 3: `NavR3.bottom({ t, active, guest, badge, dot, scan, scanKind, pressed })`. On screen.html, use `?round=3&t=1\|2\|3`. |
| `nav-icons.js` | The approved Plix nav SVGs, copied untouched from `foundations/icons/nav/` plus `custom/stack.svg`. |
| `ph-icons.js` | Phosphor Regular + Fill nav glyphs (`PlixPH`), used by `ph=1\|2\|3`. Licence in `vendor/PHOSPHOR-LICENSE.txt`. |
| `hg-picker.js` | Glyph-picker candidates (`PlixHGP`: stock Hugeicons free SVG + optical scale per name), passed to `NavR3.bottom({ g })`. |
| `hg-icons.js` | Stock Hugeicons free glyphs (`PlixHG`) and their optical scales (`PlixHG_SCALE`), used by `ic=1\|2\|3`. Licence in `vendor/HUGEICONS-LICENSE.md`. |
| `refs-mikky/` | Mikky's pins and notes. |

**Adopting the pick.** `_shared/nav.js` now defines a swappable contract (`PlixNav.bottom` / `PlixNav.fab`). The picked version can drop in there:

- `bottom` returns `NavRound.row(...)` plus the gesture handle.
- `fab` returns `''`, because Scan lives in the row.
- The `.cap-app` rules in `nav-round.css` move with it.

## Checks (2026-11-05)

- Lint: `node 03_Brand_Identity/shared/design-system/lint.mjs 06_Mobile_App/UI_Screens/_nav-round` is clean.
- Playwright at 390 and 1440 wide: no console errors, no failed requests, no sideways scroll.
- Every phone and strip was screenshotted at 2× and checked by eye.

## Credits

- Structure from Mikky's Pinterest pins 1071012355153208692 ("Expandable Tab Bar") and 874965033869981103. The creators aren't verified. Both are iOS Liquid Glass renders, and only their layout is used.
- Native grounding: the Material 3 Expressive floating toolbar + FAB. This comes from memory and wasn't re-checked.
- Labelled tabs as in Google Classroom (`04_UI_Research/Categorized_References/navigation/`).
- Nav glyphs: Phosphor Icons 2.1.1 (MIT, (c) 2023 Phosphor Icons), unmodified (current). Earlier passes: Hugeicons free 4.4.0 (MIT, (c) 2025 Hugeicons), unmodified.
- Nothing is copied.

## Status

Done. Final pick E1 + G1 + M1 + Phosphor, shipped to `_shared/` on 2026-11-06 and checked on all 96 A-board frames.

# n012 · S04 A–Z index (2026-11-08)

**Open:** http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n012-s04-index/index.html
(`?v=a|b|c&theme=light|dark&w=360|402&slow=4&rm=1`; add `&bare=1` for the screen alone at 1:1)

Mikky: "let's do this indexing but we need to make the interaction neeeat". He showed an iOS-style vertical letter index. This round has three structurally different versions on the **real S04** (`UI_Screens/S04-university/index.html`, untouched). The bench loads S04 in an iframe and injects the index. Live S04, `s1.css`, `wire.js`, the nav files and `proto.js` were not edited.

## Delivered
- `index.html` + `bench.css` + `bench.js`: the switcher. It has A/B/C, light/dark, 360/402, 1×/slow ×4 and reduce motion, plus a line per version, my pick and notes.
- `rail.js` + `rail.css`: the index module, all three versions behind `window.N12CFG.ver`. This is the code to port.
- `s04-wire.js`: bench only. It's the part of `wire.js SETUP.S04` the bench needs (typing narrows, a tap picks in place). Don't port it.
- A row in `03_Brand_Identity/shared/TOKEN-REQUESTS.md` (glass outside the nav, spring tokens).

## The three versions
All three share the following:
- **Letters:** only the 19 that exist (A B C D F G I K L M N O P R S T U W Z), taken from `key` (the name without "University of").
- **Jump target:** the first row of the letter, flush under the pinned search, so no sliver of the row above shows.
- **Search:** the index hides (150 ms fade, `aria-hidden`, out of the tab order) while results show, and comes back when the search is cleared.
- **Haptic:** `navigator.vibrate(5)` on each new letter during a drag only, never on keyboard.
- **Motion:** springs use Apple's response/damping, integrated per frame and re-targeted from the live value, so they're interruptible. They move transform and opacity only.

- **A · Section index (my pick):**
  - **List:** sticky section headers. Each section is its own group, so the next header pushes the last one off.
  - **Rail:** 12 dp letters in a 32 dp gutter, centred in the list area and always below where the search sits at rest. The hit area is 44 dp. The scroll-position letter is ink.
  - **Scrub:** touch or drag jumps the list section by section (instant, as iOS). The letter under the finger turns Orchid and swells to 1.5× (0.22 s / 0.75 spring).
  - **Bubble:** a 64 dp glass bubble, 12 dp left of the hit area, snaps from letter to letter on a 0.2 s / 1.0 spring. Its glyph rolls in the direction of travel (160 ms).
- **B · Magnifier:**
  - **Swell:** dock-style layout. Each letter's height runs from 0.86p to 2.2p, set by a Gaussian (σ 1.1 letters) of its distance to the finger. The stack is anchored so the point under the finger stays put. Near letters swell and arc 44 dp away from the edge, and far ones squeeze a little without ever touching.
  - **Lens:** a 48 dp glass lens sits behind the letter under the finger.
  - **Scroll:** the list glides continuously with the finger (a 0.22 s / 1.0 spring on the scroll offset). It uses a piecewise-linear map from the column to the scroll, with letter i's centre at its section. The last letters, which can't reach the top, share the final stretch.
  - **Release:** settles on 0.36 s / 0.86.
- **C · Letter thumb:**
  - **At rest:** nothing shows, and rows keep today's full width (no gutter).
  - **Scrolling:** a 24 × 40 dp glass thumb carrying the current letter rides the right edge, placed by the same column↔scroll map as B. It hides 1.5 s after scrolling stops.
  - **Grab:** the thumb has a 44 × 56 dp hit area. It lifts 48 dp left and grows to 1.5× (0.3 s / 0.8), the A–Z map fades in where it sat, and the list follows the finger 1:1, respecting where it was grabbed.
- **Reduce motion:** every spring snaps and fades are 150 ms linear opacity. B and C fall back to A's static bubble with instant jumps. C's thumb doesn't lift or slide.
- **Keyboard / a11y:**
  - **Role:** the rail is `role="slider"` (vertical). That's one tab stop, right after the search field. iOS exposes its table index the same way, as an "adjustable" element. A list of 19 links would mean 19 tab stops before the rows.
  - **Keys:** arrows, Page Up/Down (±5), Home/End, or type a letter. `aria-valuetext` reads "L, 3 universities".
  - **Behaviour:** keyboard jumps never animate (a static bubble, B's shape snapped, C's thumb shown lifted). The focus ring is a 2 dp `focus` outline round the letter column.

## Why A
- **It's what he asked for:** the letters are always visible, so people can see the list can jump.
- **You always know where you are:** sticky headers show it even without the rail.
- **Fast scrubs stay readable:** the bubble moves in clear steps, and the tick lands on the same letter as each step.
- **Why not B:** it's the most delightful to touch, but continuous scrolling makes it harder to stop exactly on a letter, and while you drag, the swelling letters cover the ends of the rows.
- **Why not C:** it's the calmest and keeps full-width rows, but with nothing on screen at rest, nothing shows the list can jump. Fine for 37 rows, weak as a "this is an index" signal.
- **If Mikky wants more delight:** A with B's lens behind the active letter is an easy hybrid.

## Flutter, per version
- **A:**
  - **List:** `CustomScrollView` with one `SliverMainAxisGroup` per letter, each with a pinned `SliverPersistentHeader` and its rows, so headers push off natively.
  - **Rail:** a 44 dp `GestureDetector` (`onVerticalDragStart/Update/End`, `onTapDown`) in a `Stack` over the list. The jump is `controller.jumpTo(offsetOf(section))`, with offsets from each group's `GlobalKey` → `RenderSliver.constraints.precedingScrollExtent`.
  - **Bubble:** in the same `Stack` (or an `OverlayPortal`). Its y comes from `AnimationController.unbounded` + `animateWith(SpringSimulation(SpringDescription.withDampingRatio(mass: 1, stiffness: (2π/0.2)², ratio: 1.0), …))`. The glyph roll is an `AnimatedSwitcher` with a direction-aware `SlideTransition`.
  - **Feedback:** `HapticFeedback.selectionClick()` per new letter.
  - **Semantics:** `Semantics(slider: true, value: 'L, 3 universities', increasedValue/decreasedValue, onIncrease/onDecrease)`.
  - **Reduce motion:** `MediaQuery.disableAnimationsOf(context)`.
- **B:**
  - **Letters:** use a `Flow` widget with a `FlowDelegate` (`paintChildren` with `Matrix4` translate + scale per letter), repainted from one `Ticker` that steps a spring per letter (dx, dy, scale). That's transform-only, with no relayout.
  - **Lens and scroll:** the lens is a `Positioned` glass circle (the nav's `PlixNavGlass` material). The scroll follows by `controller.jumpTo(springValue)` on the same ticker.
- **C:**
  - **Thumb:** a custom thumb in a `Stack` that listens to `ScrollController` and `ScrollNotification` to show and place it (`AnimatedOpacity` plus a 1.5 s `Timer` to hide). Dragging it sets `controller.jumpTo(map(t))`. The lift is a spring on a `Transform`.
  - **Why custom:** Flutter's `Scrollbar(interactive: true)` / `RawScrollbar` gives the drag but not the letter or the map.

## To apply the winner (PM)
- **Headers:** generate them in S04's `listHtml()` (non-search branch), grouped as `.n12-sec`, instead of regrouping the DOM with a `MutationObserver`. That also fixes the one wrinkle below.
- **Styles:** move the `rail.css` rules for the picked version into `s1.css` (S04 section), renamed `s04-*`. Keep the `.s04-list` right gutter for A/B.
- **Code:** move `rail.js`'s shared core (springs, sections, map, slider) plus the picked version into the S04 page script. Mount the rail inside `.s04-stick` (it's `position: fixed`, so it sits on the screen edge, but the DOM order is search → index → rows).
- **Prototype:** `wire.js` needs nothing new, because the index only reads `#s04-list`.

## Open issues
- **Glass outside the nav:** the bubble, lens and thumb use the nav's Liquid Glass, but the DS allows backdrop blur only on the nav and Scan. Logged in TOKEN-REQUESTS for a DS call. The fallback is opaque `nav-surface` plus the nav shadow.
- **No spring tokens:** the DS has no response/damping tokens, so the values live in `rail.js` (listed above). Logged.
- **B and C knockout:** a 4 dp `background`-colour text-shadow under moved letters, so they read over rows. Invisible on white. It's not a glow, but say so if it reads as one.
- **A, back from search:** S04's own FLIP measures rows before the headers go back in, so on that one transition the index cancels the row FLIP and fades the list in (150 ms). It goes away once headers are drawn in `listHtml()`.
- **C, thumb over the row edge:** while the thumb is visible during a scroll, its 44 dp hit area overlaps the row's end padding and, at the drawn edge, touches the check zone. Taps there grab the thumb. It hides 1.5 s after scrolling.
- **Haptics:** `navigator.vibrate` only buzzes on Android Chrome. Desktop and iOS Safari ignore it, which is expected.
- **Assumed:** a 37-row list is short enough that an index is a nicety, not a need. It earns its keep as the list grows.

## Checked (Playwright, Chromium, touch via CDP `Input.dispatchTouchEvent`)
- **Captures:** A, B and C in light and dark at 360 × 800 and 402 × 874: rest, mid-scrub (finger on M) and after release, plus C's scrolling frame. Every scrub landed on M with a tick per letter (9 from A, 8 for C from B), and the first row under the search was Makerere University.
- **Layout:** no sideways scroll. The rail's hit area starts at or after every row check's right edge in A and B (358 vs 356 at 402; 316 vs 314 at 360).
- **Reduce motion:** captured at 360 for all three (no swell, static bubble, instant jump).
- **Search, pick, keyboard and mouse:** search hides the rail and clearing brings back all 19 letters. A pick keeps the scroll position. Keyboard: Tab from the search lands on the rail, then Home, ↓↓ = C and "p" = P, with no haptic, and Tab away clears the bubble. A desktop mouse drag on the scaled bench (A, B, slow ×4) reached M.
- **Errors and lint:** 0 console errors on every run. Lint is clean (`index.html`, `bench.css`, `rail.css`). The bench has no sideways scroll at 375.

## Ported (2026-11-08)
Mikky picked **B · Magnifier**. B alone is live in `UI_Screens/S04-university/index.html` (`makeRail()`, sections from `data-l` in `listHtml`, no MutationObserver), `_shared/slice-1/s1.css` (`.s04-rail*`, `.s04-lens`, `.s04-bub`, `.s04-glass`) and `Prototypes/wire.js` `SETUP.S04` (a scrub puts the keyboard away). A and C stay here only. The rAF loop sleeps when the springs settle.

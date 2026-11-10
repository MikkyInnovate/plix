# Phase 06 · Slice 0 · UI review (Inspector pass)

**Inspector:** independent senior UX/UI reviewer (did not build these screens) · **Date:** 2026-11-05 · **Scope:** S10 Library, S12 Document and S30 Explore in the three directions A "The pile", B "Class by class" and C "The index".

**Review page:** http://localhost:10012/f/06_Mobile_App/UI_Screens/index.html. Files are in `06_Mobile_App/UI_Screens/`.

**Skills loaded:** `plix-design-system` (wins every disagreement), `senior-ux-designer`, `emil-design-eng`, `break-ui` and `mobile-native`. `review-animations` can only be run by the user, so I couldn't load it. I reviewed motion against `emil-design-eng` and the Plix motion tokens instead. Mikky can run `/review-animations` on the picked direction.

**How it was checked:**
- **Playwright sweep:** 9 screens × 360 and 412 dp × light and dark × populated, empty and guest × demo, worst case and one, which is 324 frames. Each frame was scrolled to the bottom twice, once with Scan shrunk and once with Scan grown back.
- **What the sweep tests:** console errors and failed requests, sideways overflow, anything under the Scan button at the end of the list, tap targets under 48 dp, any use of Orchid 500 other than Scan, and the rendered copy, including screen-reader labels. The copy check covers "!", banned words, "1 pages"-style plurals and em dashes.
- **Visual check:** I looked at screenshots of every direction in each state and theme (contact sheets at 360, spot checks at 412).
- **Moments:** I also captured the tier-1 "pages added" moment, the Add pages menu, the sort menu and the whole page at full height.

---

## Fixes that apply to every direction

These are in the shared files (`_shared/*`), or the same fix was made in all three directions.

| # | Issue (before) | Fix (after) | Where |
|---|---|---|---|
| S1 | **Right-to-left titles broke.** The Arabic worst-case title "الكيمياء العامة ١٠١ – ملاحظات المحاضرة" rendered with its two halves swapped and was left-aligned. This is a real risk for a global launch (Cairo, Nairobi Swahili/Arabic, and so on). | Every title a user types (document titles in rows, cards and S12 headers, resource titles, the app-bar title) now has `dir="auto"`. Arabic reads in the right order and right-aligns, and Latin titles are unchanged. | S10, S12 and S30 in A, B and C, plus `_shared/index.js` |
| S2 | **Chips were 32 dp tap targets.** `component.chip.touch-target` is 48 in tokens.json, but `.px-chip` in components.css never extends the hit area. This affects the folder chips (A S10, C S10) and the course chips (C S30). | A `::after` hit area of (48 − 32) / 2 above and below each chip in `.app-chiprow`. The row's bottom padding went from space-2 to space-4 so the scroller doesn't clip it. Checked with `elementFromPoint` at 7 dp outside the chip. **Logged as a design-system bug** in TOKEN-REQUESTS. | `_shared/app.css` |
| S3 | **The sort menu wasn't a real choice.** The current sort was shown by `aria-checked` on a `role="menuitem"`, with a tick as its *leading* icon and a "sort" icon on the other options. Tapping Name or Size changed nothing. | Last updated, Name and Size are now `menuitemradio`, with the tick trailing on the chosen one (CR-08 selected style), and the choice sticks. New folder stays a plain action under the separator. | `_shared/app.js`, `_shared/common.js` |
| S4 | **TalkBack couldn't hear sync or publish state.** Each row's `aria-label` replaces its children, so "Backup failed · Retry", "Waiting to back up", "Live" and "In review" were silent on S10 rows. | A new `P.flagWords(d)` appends ", Live", ", Backup failed" and so on to each row's label. Guests get no sync words, matching what's on screen. | A S10 pile items, B S10 rows, C S10 ledger rows |
| S5 | **It felt like a website.** Controls had no `touch-action: manipulation` (so taps could wait for a double-tap), button labels could be long-press-selected, and the page could overscroll. | Root `overscroll-behavior: none` and `text-size-adjust`. Every button and tab gets `touch-action: manipulation`, `user-select: none` and no touch callout. Content text stays selectable. The tap-highlight flash was already off. | `_shared/app.css` |
| S6 | **Cards made from real pages had no press feedback.** The design-system shelf card's press and hover styles target `.px-shelf-card__thumb`, which these covers replace with real paper. | On press, the paper's hairline thickens to `border-strong` in `line-strong`. Hover is the same at `border-default`, gated behind `(hover: hover) and (pointer: fine)`. This uses no scale: the Lift squish is the only press transform in the system. | A S30, B S30 shelves and A S10 piles (`_shared/app.css`) |
| S7 | **Demo class times looked wrong.** Back-filled sessions in the worst-case data read "1 Nov 4:12" and "13 Jun 13:48". | Back-filled classes now start on the hour. | `_shared/data.js` |
| S8 | **The S12 first-document prompt card had no action.** The design system's prompt card is art, words, one action and dismiss. | Added an "Add pages" text action that opens the same Add pages menu (Scan, Import) as the floating button. | S12 A, B and C (empty state) |

**Verified as not a bug: Scan over C's page-count column.** In all 36 C S10 frames, the 88 dp list pad (`--plix-list-bottom-pad-under-fab`) leaves the last row's page count clear, with Scan both shrunk and grown back. The sweep's "under Scan at end of list" check found nothing in any of the 324 frames. While the list is scrolling, Scan covers one row's count. Every floating button does that, and Scan shrinks as soon as you scroll down, so I added no extra padding.

---

## A · The pile

**Verdict.** A has the strongest single idea and the most ownable look. It reads in a store screenshot with no words, and the S12 hero with "46 pages" in displaySmall is the best moment in the set. As a daily tool it is the weakest of the three:
- **S10 density.** At 360 dp, S10 shows only two documents above the fold (four with a scroll). Someone with eight courses scrolls through four screens of piles.
- **S12 order.** S12 lists pages oldest first, so the class you just had sits at the bottom of a 46-page grid.

**What works.**
- Pile depth is a real, glanceable measure of how much you've kept up with a subject.
- The grid, hero and shelf all use the same object, so the idea is consistent.
- Pages added gains a sheet (tier 1 + pile).
- Real paper stays paper in dark mode.

**What's weak.**
- **Density.** See the verdict.
- **Newest pages last on S12.** See the verdict.
- **Send is an icon only** in the S12 app bar. The PRD lists "Send to @handle" as a first-class action, and here it's the hardest to find of the three directions.
- **Two places spend the boldness.** The Fresher shelf on S30 sits on `sticker-backing`, which is the same pink as `highlight-new`. That's a second place where A spends boldness, and it uses the colour that means "new pages" on S12.

**Issues found and fixed (4 specific to A, plus shared S1–S8)**

| # | Before | After | Why |
|---|---|---|---|
| A1 | Pile sheets turned ±0.6–0.8° | Flat sheets, offset only | tokens.json page-grid: "never tilts (only the Tag tilts)". The offset alone still reads as a pile. I updated the stack-depth request so Mikky can ask for the turn back as a named exception. |
| A2 | The S12 hero always added 2 sheets, so a **1-page** first document was drawn as a 3-sheet pile | 1 page is 1 sheet. The hero adds its 2 extra sheets only when the document already has depth | The idea is "height = page count". On the first-document state, the very first impression, the pile was lying. |
| A3 | S12 meta "0.2 MB · 1 class since Thu" | "0.2 MB · 1 class" | "Since" only makes sense for more than one class. |
| A4 | The S10 pile press rule was local, with an outer shadow, and there was no hover gate | One shared rule (S6) that thickens the paper's own hairline; hover gated | Consistent press feedback across S10 and S30 |

**Left open (A)**
- Newest-first ordering on S12, or a "Latest class" jump. This changes the direction's structure, so it's Mikky's call.
- S10 density at 360 dp.
- The Fresher shelf's pink band.
- Send's visibility.
- Paper brightness in dark mode, logged for every direction.

---

## B · Class by class

**Verdict.** B is the most useful direction for the moment Plix exists for: the class just ended and the pages go in.
- **S10.** The "This week" card puts the latest document, "+4 pages this class" and a tonal **Add pages** in one place.
- **S12.** S12 opens on the newest class, shown large.
- **S30.** S30 is the only Explore that puts people first: the uploader's Tag is stuck on each cover, Popular this week thanks a person with a real "Helped N students", and New is led by who shared it. That is the brand's "the leaderboard celebrates people", applied to Explore.

B is less ownable than A. A card plus rows looks like a well-made productivity app.

**What works.**
- First eye-landing on S10 is the right one: the card. On S12 it's the right one too: the latest class.
- Add pages is one tap from Library.
- "Show 12 older classes" pages large documents in.
- The worst case held: 300 pages, 86 classes, Yoruba titles, a 40-character handle.

**What's weak.**
- **Text buttons in ink.** The S12 tools row (Publish · Send · Edit pages) recolours the text buttons to ink. That's quiet, but it overrides the component's primary colour.
- **Nested scrolling.** Every class row scrolls sideways, so a 12-class document has 12 horizontal scrollers inside a vertical one. That's fine with a thumb and costly with TalkBack. In Flutter it needs `SliverList` with lazy horizontal `ListView`s.
- **Popular reads like a leaderboard.** The numbered Popular list (1, 2, 3 in primary) borders on a mini-leaderboard. It ranks resources, not people, so it's allowed, but keep the numbers quiet.

**Issues found and fixed (3 specific to B, plus shared S1 and S3–S8)**

| # | Before | After | Why |
|---|---|---|---|
| B1 | S10 row thumbnail "fan": the previous page turned 4° | Offset only, not turned | Only the Tag tilts (tokens.json page-grid). A 4° turn in every row was the loudest tilt in the set. |
| B2 | The S10 "This week" card's open area had no press state | Design-system state layer (`px-sl`) on the card's open area | Every tappable surface needs press feedback. The card is the most-tapped thing on the screen. |
| B3 | The S30 Fresher shelf didn't say who it's for (A and C do) | Subtitle "100-level courses, shared by students" under the shelf title | The PRD defines the Fresher shelf as shared 100-level courses. Without the line it's just another shelf, and a first-week student doesn't know it's theirs. |

**Left open (B)**
- The ink-coloured text buttons: accept this as a local quiet variant, or use primary.
- Paper brightness in dark mode.
- The class-row component request (already logged by the builder).

---

## C · The index

**Verdict.** C is the fastest way to find one of eight courses in exam week:
- Search is pinned.
- Folder chips filter in place.
- The code label and the right-hand page-count column make a list you can scan in one pass.
- S12's stat row and 4-column numbered contact sheet suit a student hunting for "page 23".

It's the cheapest to build. But it is the least Plix: it hides the real pages, Plix's best visual asset, behind 48 dp labels and numbers. Its S30 is a list of rows, which is efficient but has the least pull of the three.

**What works.**
- **Density.** Six documents above the fold at 360 dp.
- **Course chips on S30.** The course-code chips that filter the Fresher shelf are the right idea for S31 search whichever direction wins.
- **The ledger held up under worst case.** It held 99,999 counts, Chinese course codes, the Arabic title and 300 pages.

**What's weak.**
- **First launch looks empty.** With one document, the ledger is one row of numbers.
- **Little sense of the semester.** "12 classes" is a number, not something you can see.
- **New pattern.** The icon-over-label action row on S12 is a pattern the design system doesn't have yet (now logged).

**Issues found and fixed (2 specific to C, plus shared S1–S5, S7 and S8)**

| # | Before | After | Why |
|---|---|---|---|
| C1 | The S12 app bar read **"Library"**, the Back destination, while the screen was the document | The document title fades into the app bar once the header scrolls away, the same as A and B (large-title pattern, CR-01) | A back-destination label is an iOS pattern. Skills_Map says never import iOS patterns into Plix (Android/Material), and in Material the app bar names the current screen. |
| C2 | Folder chip "New" (its screen-reader label said "New folder") | Visible label "New folder" | "New" next to "All" reads as a filter for new documents. The visible text should match the action (2 words, verb-led). |

**Left open (C)**
- The action-row and course-code-label components (logged).
- `page-grid.columns-dense` (logged by the builder).
- Paper brightness in dark mode.

---

## Craft (Emil) and design-system checks, all directions

| Before | After | Why |
|---|---|---|
| Thumbnails tilted (A ±0.8°, B 4°) | Flat, offset only | Only the Tag tilts; UI chrome never wobbles |
| Shelf and pile cards with no `:active` | Hairline thickens on press; hover gated behind `(hover: hover) and (pointer: fine)` | Press feedback without a second squish (Lift is the only press transform) |
| Buttons without `touch-action: manipulation` / `user-select: none` | Added to controls only | No tap delay, no selected labels on long-press; content stays selectable |
| Root could overscroll | `overscroll-behavior: none` on root (inner `.scroll` already `contain`) | The phone frame feels installed, not like a page |
| Chip hit area 32 dp | 48 dp | PRD NFR, chips included |

**Already right, so left alone:**
- **Easing and timing.** State changes use `state-change` (200 ms, standard), menus 200 ms from their trigger corner (top right for ⋯ and sort, bottom right above Scan), and the snackbar 200 ms in and 150 ms out. Scan shrinking and growing uses `state-change`. Nothing uses ease-in.
- **Reduced motion.** It switches to the 150 ms linear cross-fade from tokens.css. The pile-in animation is off, and scroll-to-new-pages is instant.
- **No entrance animations on content.**
- **Tabular figures** on every count (page counts, MB, tab counts, folder counts, "Helped N", ranks).
- **Visible focus ring** on every control.
- **No layout shift.** Pages reserve their 1:1.414 box before they're drawn, and the emoji face is `font-display: block`.
- **Orchid 500 on Scan only.** The sweep found no other element in `brand` in any of the 324 frames.
- **Handles only.** Every Tag on screen is a handle; there are no real names.
- **Noto emoji subset**, Tag corner on chips.
- **Copy.** No "!", banned words or em dashes in any rendered string or screen-reader label. Plurals hold at 0, 1 and 99,999.

**Still open on craft:**
- The T1 snackbar ("Added 4 pages to MTH 101 notes · Undo · Move…") wraps to two lines at 360 dp. Logged as a snackbar layout rule.
- The emoji Tag on the Me tab doesn't show its −8° turn clearly at 22 dp. That's the design system's nav component, not these screens.
- **Real hardware.** Tap delay, sticky hover and overscroll fixes are verified from code and in Playwright with touch emulation only. Confirm them on a phone.

---

## Comparison

Scores are 1–5 (5 is best). "Build cost" scores how cheap the direction is to build in Flutter, so 5 means cheapest.

| Criterion | A · The pile | B · Class by class | C · The index |
|---|---|---|---|
| Clarity on day 1 (one thin document, guest) | **4**: a single sheet with "1 page" is honest and inviting | **4**: "This week" + Add pages says what to do next | **3**: one row of numbers looks like an empty admin screen |
| Showing the semester stack | **5**: the stack is literally visible on every screen | **4**: one row per class makes the semester's rhythm visible on S12 | **2**: "12 classes" is a number, not a picture |
| Speed for a returning student | **2**: 2 piles per screen; newest pages at the bottom of S12 | **5**: Library → Add pages in one tap; S12 opens on the last class | **4**: pinned search, chips, 6 rows per screen; S12 is still oldest first |
| Community pull (S30) | **3**: beautiful piles; the uploader is a small Tag at the bottom | **5**: people first (Tag on the cover, "Helped N", who shared it) | **3**: efficient rows, and the course chips are a good idea |
| Ownability | **5**: no reference app does this | **3**: a well-made card-and-rows pattern | **2**: reads as a file manager |
| Build cost in Flutter (5 = cheapest) | **3**: custom pile widget with depth and the add-sheet animation; a grid of piles | **3**: nested lazy horizontal lists in slivers, plus the "This week" card | **5**: list rows and a `SliverGrid` |
| **Total (of 30)** | **22** | **24** | **19** |

---

## Recommendation (independent)

**I recommend B · Class by class, using A's pile in one place: the S12 header and the S10 "This week" card's cover.** I disagree with the builder's "A + B's card".

**Why B leads.**
- **It wins the moment Plix is built around.** Plix's loop is "add pages after every class", and the moment that matters most is the one straight after the lecture. B wins it on both S10 and S12.
- **A's S12 order works against that loop.** Newest pages sit at the end, so after a class the student scrolls past the whole semester to reach today.
- **A's density cost doesn't go away.** It holds even with B's card on top: under the card, eight courses still take four screens of piles.
- **B's S30 is the only Explore that delivers the locked fact** that the community celebrates people.

**Why A's pile still belongs.**
- It is the most ownable thing across all nine screens. Spend it once, where it means the most: the S12 header (the pile growing as pages are added is the tier-1 reward) and the "This week" card.
- That keeps "spend the boldness in one place" and gives store screenshots their hero.

**What the builder's pick gets right.** A wins ownability and store screenshots outright. If Mikky values launch attention over daily use, A + B's card is defensible. If so, make S12 newest-first before Flutter.

**Not C,** but take two things from it:
- the course-code chips, for S31 results;
- the numbered page grid, for S13 Edit pages.

---

## Check results (after fixes)

- `node 03_Brand_Identity/shared/design-system/lint.mjs 06_Mobile_App/UI_Screens`: **clean (14 files)**.
- **Playwright sweep after fixes:** 324 of 324 frames passed (9 screens × 2 widths × 2 themes × 3 states × 3 datasets). In every frame:
  - 0 console errors, 0 page errors, 0 failed requests;
  - no sideways overflow;
  - nothing under Scan at the end of a list, with Scan shrunk or grown back;
  - no tap target under 48 dp (chips measured by their real hit area);
  - no Orchid 500 outside Scan;
  - no copy violations.

  Before the fixes, the sweep flagged 22 chips under 48 dp. Its copy and screen-reader checks didn't exist yet.
- **Review page** at 390 and 1440: no sideways scroll (`scrollWidth` = viewport) and 0 console errors.

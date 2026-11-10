# Handoff · Phase 06 Slice 1: onboarding and the core loop

Date: 2026-11-06 (S03/S04 frame + S04 version C: 2026-11-08) · Agent: Phase 06 UI Design (slice 1) · Status: fix pass 2 done (inspector `UI_Review-slice-1.md`: 8 major and 17 minor, all fixed except #8, which is the DS owner's), checked, waiting for PM review

## Delivered

| Path (under `06_Mobile_App/UI_Screens/`) | States (`?v=`) |
|---|---|
| `index-slice-1.html` | Board: journey strip, S01 landing rules, every state below at 360 × 780 and 412 × 915, light and dark |
| `S01-splash/` | **C “Resolve”** (n001, Mikky 2026-11-08): start (the system-splash frame, the default) · mid (0.18 s) · end (the lockup) · play (plays it; tap replays). The prototype plays it at first launch (`Prototypes/wire.js` `REVEAL.S01`); build notes in `07_Development/app/README.md` “Splash: version C” |
| `S02-studying/` | **B+ “Grid with art”** (n002-s02, Mikky approved 2026-11-08): default (none) · picking (2) · full (3) · search · nomatch · edit · worst. Same 7 states, so the board count is unchanged |
| `S03-looking-for/` | default · picked · edit · picked at 130 % text (`&scale=130`). **In S02's frame** since 2026-11-08 (no progress bar; back arrow; Skip bottom-left) |
| `S04-university/` | **C “Search first”** (n006-s04, Mikky 2026-11-08), in S02's frame: default (browse) · results (“lag”) · short (“knust”) · picked · nomatch · notlisted · offline · edit · worst. `loading` is gone (the list ships with the app) and `short` replaces it, so the board count is unchanged. Crests in `S04-university/crests/` (+ `SOURCES.md`), **prototype only** |
| `S05-sign-in/` | publish · backup · report · send · busy · failed |
| `S06-create-tag/` | default · checking · taken · offline · edit · worst · moment (the live Tag, peeled in UI). The board adds “After Back” (S12 guest) |
| `SYS-perm-notifications/` | review (first ask after a publish goes to review) · live (first ask after the Peek moment closes). The S41 sheet hands over to it, so two sheets never stack |
| `S20-scanner/` | download · camera (fallback) · ask · denied · none |
| `S21-save-sheet/` | default · switched · new · first · fixed · import · textmode · storage · over300 · worst |
| `S22-import/` | checking · images · toobig · password · corrupt · cap |
| `T1-pages-added/` | existing · first · one · worst (opens at the newest class, so every new page shows above the snackbar) |
| `S40-publish/` | default · ready · pq · textbook · missing · duplicate · near · limit · offline · suspended · busy · worst |
| `S41-published/` | peek (first publish: ICON Peek moment) · first (after Use it / Not now) · live · review · queued · failed · fix · removed · worst |
| `T2-published-toast/` | live only. In review and Waiting to publish get no toast |
| `S12-first-document/` | NEW. The fresher's first document (MTH 101 notes, 4 pages, 0.7 MB): guest · member · live · waiting (neutral “Waiting to publish” snackbar; Publish has left the actions and the frame opens at the class, so all 4 pages show). The backdrop for S05 publish/send/busy/failed, S40, S41 and Peek |
| `S30-explore-picks-done/` | NEW. A copy of Slice 0 `S30-explore/a-pile.html` with the “Finish your picks” card off (picks are done). Journey step 5 and the first-time backdrops (S05 report, S21 first) |
| `_shared/slice-1/` | `s1.css`, `s1.js` (builders + `S1.fold` + `coverCut`), `s41.js` (S41 and T2 share it), `doc.js` (`S1.firstDoc` + `S1.docScreen`: the first document, drawn the way Slice 0 draws S12), `icons-s1.js`, `fonts/s1-emoji.woff2` + OFL licence, `google/google-g.svg` + `SOURCE.md` |

86 states × 4 = 344 frames, plus the 17-step journey strip (14 screens and 3 grey system tiles): 362 iframes on the board (S01 went from 1 state to 3 on 2026-11-08). Every page takes `&theme=dark`. Worst-case pages also take `&data=worst`.

Checks (fix pass 2): `lint.mjs` clean on every slice file. All 354 board frames were re-rendered at their board size (360 × 780 and 412 × 915, light and dark) and checked by eye, plus an automated pass for console errors, sideways scroll and text cut at a scroll edge: 0 issues. The board was checked in Playwright at 390 and 1440. Temp Playwright scripts were deleted.

## Decisions (made here, small)

### Order and structure
- **Journey order** (PM 2026-11-06, inspector #11): S12+T1 → S05 → Google → S06 → Tag moment → S40 → S41 + Peek → S41 → SYS-perm → Android dialog. A guest taps Publish, signs in, makes a Tag, then fills the form, with no notification ask in between. The first ask comes on S41 (In review or Live), when there is something to be told about. App_Architecture still shows the old order; the PM is updating it.
- **S01 is a splash** (logo only, about 1 s), per PRD and Feature spec. It isn't a welcome screen. **2026-11-08 (n001): version C “Resolve”.** The Android 12+ system splash shows the symbol (112 dp, centred). Flutter holds that frame for 100 ms, then the icon glides into the horizontal lockup as the wordmark slides out from behind it (500 ms, emphasized decelerate; the wordmark fades in from 160 to 360 ms, standard). At 700 ms the lockup leaves (150 ms, opacity to 0 and scale to 0.96, standard), and only then does the next screen fade in over the bare ground, so logo and content never show together (PM, 2026-11-08). A tap skips it: the lockup leaves from where it is. Reduced motion: a 150 ms linear cross-fade in, then at 400 ms a 150 ms linear fade out, then the hand-off. The journey tile shows the end frame (`?v=end`). The landing rules are drawn on the board in E-launch order:
  1. link or referrer → S32
  2. first launch → S02
  3. no documents → S30
  4. has a document → S10
- **S20:**
  - Entry is Scan, or Add pages on S12.
  - Hand-off: Done in ML Kit opens S21.
  - **No pre-scan hint**, because it would add a tap before every scan.
  - The ML Kit UI is not drawn. Only Plix's parts are drawn: module download, the fallback camera where ML Kit can't run, camera ask and denied, and no scanner.

### Onboarding (S02–S06)
- **S03 and S04 use S02's frame** (PM 2026-11-08, after Mikky on the old top bar: “I don't like this concept here”). Onboarding now reads as one flow:
  - No progress bar. A plain back arrow top-left in a 48 dp row (`.s1-backrow`, the glyph on the 16 dp edge) and nothing else in that row. S02 has none, it's the first step.
  - Title and subtitle left on the 16 dp edge below it (`.s1-qhead`; S03 keeps its 05b art above the title).
  - Skip bottom-left (`.s1-skip`, label on the 16 dp edge), Continue bottom-right, the same footer as S02. Edit from Me keeps Back to Me + “Interests” + Save, no Skip.
  - Selected states unchanged: white + Orchid outline + check.
  - The old `.s1-qbar` CSS is now unused by S02–S04 (left in `s1.css`; safe to delete in a clean-up pass).
- **S04 is version C “Search first”** (n006-s04, `Prototypes/versions/n006-s04/?v=c`; Mikky picked 2026-11-08). It replaces search-then-results:
  - Head: “Which university?” + “Used to rank results, never to hide any. You can change this any time in Me.” (the second sentence is dropped in Edit).
  - A compact “Search universities” field, the same skin as S02 (44 dp drawn inside the 48 dp hit area, hairline, 2 dp Orchid outline on focus, `xCircleFill` clear). It stays pinned while the list scrolls under it, with a hairline once stuck. Hint under it: “Try UNILAG or a city” (hidden while typing).
  - The whole list (37 real institutions, A–Z by the name without “University of”) is under the field from the start. Typing narrows it in place: short names (UNILAG, KNUST, Wits), names, cities and countries, and a few aliases (Akoka, Legon, Ife) match; accents are ignored; exact short name ranks first, then starts-with, then contains, then city or country. The matched letters are bold and titles drop to regular while searching. “{n} results” above the list. Rows that stay glide to their new place and new rows fade in (FLIP, 220 ms ease-out; off under reduced motion).
  - Rows: white, 64 dp min, card radius, a 40 dp leading tile (the crest on white in both themes, or a monogram), title (titleMedium) and “SHORT · City, Country” (bodySmall). Long names wrap, never truncate (worst case: KNUST, Wits). Selected = white + the DS 2 dp outline + `checkCircleFill`.
  - **A–Z rail: B “Magnifier”** (n012-s04-index, Mikky picked 2026-11-08; ported 2026-11-08). Only the 19 letters that exist, in a 32 dp gutter right of the rows (44 dp hit area, ends where a row's check ends). Drag: letters near the finger swell and arc out like a dock, a 48 dp glass lens sits behind the letter under it, the list glides with the finger, a tick per new letter. A vertical `role="slider"` (one tab stop after the search; arrows, Page Up/Down, Home/End, a letter key; “L, 3 universities”). Hidden while results show. Reduce motion: no swell, instant jumps, a static glass bubble. Code: `makeRail()` in `S04-university/index.html` (sections from `data-l` on each letter's first row in `listHtml`), styles at the end of the S04 section in `s1.css`. Glass outside the nav: PM exception 2026-11-08 (TOKEN-REQUESTS); spring tokens still open. Flutter notes: n012 `HANDOFF.md` (B).
  - **The pick rises into the confirm row** above Continue (“Your university” + Clear, then the pick as a selected row): a clone of the row flies there on a spring (response 0.48, damping 0.82; a new pick mid-flight takes over) while the confirm row slides up from behind the footer (300 ms ease-out). Clear slides it back down (200 ms). Reduced motion: 150 ms cross-fades. Continue turns on with a pick.
  - **No match:** “No university matches “{q}” yet.” then a “Not listed? Use “{q}”” row (“Kept as you typed it. We add it to the list.”). Picked, the confirm row shows what they typed (“Not listed yet · kept as you typed it”). Not listed appears only when nothing matches (inspector #13 still holds).
  - **Offline:** the list ships with the app, so search keeps working. A neutral card under the subtitle: “You’re offline. The saved list still works, and a new name is sent when you’re back.” (replaces the old “Connect to the internet…” state; there is no loading state).
  - **Crests:** 23 real crests from Wikipedia / Wikimedia Commons (`S04-university/crests/`, copied from n006 with `SOURCES.md`: source URL and licence status per file); the other 14 show a monogram. A crest that fails to load drops to its monogram, never a broken image. Static frames wait for the visible crests to decode.
  - **Prototype only: university logos need each university's permission before launch.** Most files are non-free logos that Wikipedia hosts under fair use for the article only, and the Commons “CC”/“public domain” tags on logos are user claims (see `crests/SOURCES.md` flags). For launch, either get written permission from each university or ship the monogram tiles only. Not shown on screen.
  - Build: the list is a local asset (JSON with name, short name, city, country, aliases), searched on device. In Flutter, a `CustomScrollView` with the field as a pinned `SliverPersistentHeader`; the confirm row lives above the footer in the same `Column`, so the list ends above it. Pre-cache the visible crests on the first frame.
- **S02–S04 edit mode:**
  - Back to Me, the "Interests" title, and Save.
  - One question per screen.
  - No progress bar or Skip.
- **S02 is version B+ “Grid with art”** (n002-s02, `Prototypes/versions/n002-s02/?v=BP`; Mikky approved 2026-11-08, “this is cool”). It replaces the chip layout:
  - No top bar and no progress: the title and subtitle sit left on the 16 dp edge, 24 dp below the status bar.
  - A compact white search field (“Search subjects”) right under the subtitle: 44 dp drawn inside a 48 dp hit area, 1 dp `search-border` hairline, 2 dp Orchid outline on focus, clear (`xCircleFill`) once there is text.
  - “Popular” (`s1-label`) over two even columns of white tiles (12 dp padding, card radius, `line-strong` hairline). Each tile: the 05b subject sticker top-left (`05b_Illustration/svg/subjects/<slug>.svg`, `-dark.svg` in dark; a 48 dp file pulled 4 dp up and left so the object reads at ~40 dp and lines up with the label), the label below at full tile width (titleSmall), so long names wrap between words. The pink sticker shadow stays (it's part of the art).
  - Selected = white (`card-selected-bg`) + 2 dp `card-selected-border` + a `checkCircleFill` in the top-right corner (`list-row-selected-tick`), fading in over `state-change`. Press = 0.97 scale (off under reduced motion). “n of 3” sits right of “Popular”.
  - **At 3 of 3** the other tiles are disabled (content at the disabled opacity, `aria-disabled` + `aria-describedby` the reason) and the label becomes “That’s 3. Remove one to pick another.” A tap on a disabled tile pulses that line. While searching at 3, “Results for …” stays and the reason sits on its own line under it.
  - **Search** filters the tiles live, art and all: matches anywhere in the name, ones that start with the word first, the match in bold. No match: “No subject matches “{q}”.” + “Try a shorter word, or pick the closest field.” A pick that isn't in Popular is shown first in the grid.
  - Skip bottom-left (text button, its label on the 16 dp edge), Continue bottom-right (filled, off until one is picked). Edit from Me: back + “Interests”, Save on the right, no Skip.
  - Build: one subject list (48 subjects, all with art). In Flutter, a `GridView` of 2 columns with each tile as its own widget keyed by subject, so filtering moves tiles rather than rebuilding their images; precache the 48 SVGs on S02's first frame. The web page does the same (`window.S02.update` moves the same `<li>`s; `Prototypes/wire.js` `SETUP.S02` keeps `{ picks, query }`).
- **S06:**
  - **Colour comes before Emoji**, so the preview changes most visibly first.
  - The s06-tag-edit art isn't used: its baked-in Tag would fight the live preview.
  - **Back arrow, top left, in create mode** (PM 2026-11-06). It returns to where the action started (Publish, Back up, Report or Send). The student stays a guest and nothing is lost, the same as S05 Not now. The Tag is offered again at the next publish, back up, report or send. The board shows the “After Back” frame (S12 guest).
  - **The Tag moment shows the student's live Tag** (PM 2026-11-06), not the baked s06-tag-peel art. It uses the DS Tag sticker at 1.25× its scale, with the top-right corner peeled in CSS (`.s1-peel`: the corner cleared to the ground, plus a white folded flap with a fold line). Build: `is-landing` (sticker-settle) and a light haptic.

### Sign-in, save and publish
- **S05:**
  - **Google button uses Google's official G mark.**
    - It's cut from the official Sign in with Google asset zip, with the paths untouched. Source: `_shared/slice-1/google/SOURCE.md`.
    - It's shown at 20 dp in our outlined button.
    - For Flutter, use Google's own button assets or the platform button, and re-check the branding guidelines at build time.
  - The "report" backdrop is S30, standing in for S32, which isn't built yet.
- **S21 over 300 pages** (PM 2026-11-06, inspector #7): the copy and the button agree. "Add to a document" is disabled with the reason inline, New document is selected with a suggested title ("MTH 101 notes, part 2"), and the button says "Save as a new document".
- **T1:**
  - First document: Undo only. Move… is dropped because there's nowhere to move pages.
  - Members see Undo · Move….
- **S41 vs T2:**
  - On a later publish, T2 carries the celebration line ("It’s live. Share it.") and nothing else; Share is the sheet's filled button only (inspector #19). S41 says where the resource is ("Your MTH 101 notes are live"), so the two never repeat.
  - **T2 fires only when a publish is really live** (PM 2026-11-06, inspector #4 and #20). In review gets no toast: the sheet now says "Usually within 24 h. We’ll tell you when it’s live." A publish made offline gets no celebration: S41 says "Waiting to publish", and back on S12 a neutral snackbar says "Waiting to publish. It goes live when you’re back online." T2 fires later, when it goes live. "Queued" is gone from every surface the user sees.
  - The points line shows only for live and in review.
- **First publish = Peek** (FR-PRF-06 v0.6, PM 2026-11-06):
  - The ICON moment replaces T2, and the S41 card itself says "It’s live. Share it."
  - The moment reuses slice 3's `ICON-earned-icon` exactly: `s3-overlay` + `px-moment` + `s3-moment-icon`. S41 links `_shared/slice-3/s3.css` read only.
    - Art: the V3 Peek Tag composite at 160 dp.
    - Copy: "You earned the Peek icon 🎉", "Your first resource is live. It’s in Settings › App icon.", Use it / Not now.
  - The card moves the least distance needed so its edges never slice a line or a button behind it.
- **s41-live → `s41-live-slot`** (05b slots.json): the student's live Tag sticker sits on the slot centre (62.82 %, 72.73 %), tilted −8° by the sticker, at Tag height 54/312 of the art width, with max width 200/312.
  - The T2 toast uses `s41-live-slot` without a chip: at 40 dp the chip would be about 7 dp tall (05b HANDOFF).

### Demo data
- **Demo student is @tolu 🐝 Butter** (`S1.ME`), the same person as `data.js` `people.tolu` (PM 2026-11-06), so one person never has two emoji. No baked-@tolu art is left in this slice.

### Fix pass 2 (inspector review, PM 2026-11-06)
- **One fresher, one document** (#1, #2, #3): the journey and every first-time backdrop use the same student (@tolu 🐝) and the same first document (MTH 101 notes, 4 pages; 5 after Add pages). S05 publish/send, S40, S41 and Peek sit over `S12-first-document/`, never the 46-page document. Journey step 5 uses `S30-explore-picks-done/` with `fit=` so nothing sits under the nav, and Explore no longer says "Finish your picks" after all three picks.
- **S40 blocked states** (#5): in Already published, Daily limit and Publishing paused, the rights tick and Publish are disabled and the reason sits above the footer ("You can’t publish the same file twice." / "You can publish again tomorrow." / "Publishing is paused until Thu 12 Nov."). Only a real next step stays live: "View it" on a duplicate, "Done" otherwise. Paused now gives its end date (#22).
- **S40 Publishing** (#23): "Publishing…" with a spinner; the fields, chips and tick are disabled. **S40 forms** (#21) no longer fold: the next field runs under the sticky footer as the scroll cue.
- **T1 worst case** (#6, #18): the S12 hero title clamps to 2 lines, the app bar title to 1 line, and the snackbar to 2 lines (the title ellipsises inside it). T1 opens scrolled to the newest class, so all the new pages show above the snackbar at 360 and 412.
- **Journey** (#9, #10): grey "System UI, not drawn" steps for the Google account picker and the Android permission dialog, and a last step for S41 after Use it / Not now. 17 steps.
- **S04** (#12–#15): offline keeps the typed query, greyed, with no focus border. "Not listed" shows only when nothing matches. Edit shows the current pick above the search, with no helper. The selected row is inset to the gutter. *(Superseded 2026-11-08 by version C: offline search works, and Edit shows the pick in the confirm row. #13 still holds.)*
- **S06 taken** (#16): "@tolu is taken. Pick one of these, or try another."
- **SYS-perm moved to S41** (#11, PM 2026-11-06): the first ask is "We’ll tell you when it’s live" (In review) or "We’ll tell you when your notes help people" (Live), with the reason line "Get told when someone sends you a file or your notes help people." It is out of the Publish → form path, and the journey ends S41 → SYS-perm → Android dialog.
- **Second chance** (#17, PM 2026-11-06): Slice 2's inline prompt on S16 (`v=ask`) wins. The SYS-perm "again" frame is removed.
- **Small targets** (#24): See why and How points work get a 48 dp hit area without moving the text.
- **S41 Live and Peek** (#25): the sheet sizes to its content; the screen behind scrolls instead, so the sheet's top edge never slices a line (page thumbnails may run under it, never as a thin sliver). On Peek, Share and Done sit below the card. Behind every S41 state, S12 has no Publish button (it is already published), as on Slice 0.
- **Google G and the lint:** the lint now walks SVGs, so the 8 lines of the official G that carry Google's colours have `lint-ok` comments (paths and colours untouched; noted in `SOURCE.md`).
- **Not done here:** #8 (the 48 dp chip hit area) is the DS owner's. #11 was the PM's call and is now done (above).

## New copy (not in voice-and-tone §4; please add or replace)

S02:
- "{n} of 3" (beside Popular; was "{n} of 3 picked" by Continue)
- "That’s 3. Remove one to pick another."
- "Results for “{q}”"
- "No subject matches “{q}”." + "Try a shorter word, or pick the closest field."

S03:
- "Pick as many as you like."

S04 (version C, 2026-11-08; replaces the old Not listed and offline lines):
- "Used to rank results, never to hide any. You can change this any time in Me."
- "Search universities" + hint "Try UNILAG or a city"
- "{n} results" / "1 result"
- "No university matches “{q}” yet."
- "Not listed? Use “{q}”" + "Kept as you typed it. We add it to the list."
- "Your university" · "Clear" · "Not listed yet · kept as you typed it"
- "You’re offline. The saved list still works, and a new name is sent when you’re back."

S06:
- "@tolu is taken. Pick one of these, or try another." (taken)
- checking line
- offline line
- "That’s how people will see you on Plix." (after "{handle} is yours.")

SYS-perm (first ask, on S41):
- "We’ll tell you when it’s live" (In review) · "We’ll tell you when your notes help people" (Live)
- "Get told when someone sends you a file or your notes help people." (now the reason line under the title)

S20:
- download copy
- camera ask copy
- camera denied copy

S22:
- "This PDF has 412 pages. A document holds up to 300."

S40:
- "You can’t publish the same file twice." · "You can publish again tomorrow." · "Publishing is paused until {date}." (the reason next to a disabled Publish)
- "Publishing…" (busy)
- near-duplicate line
- suspended line
- personal-info note
- textbook review line
- offline helper

S41:
- "Sent for review"
- "Usually within 24 h. We’ll tell you when it’s live."
- "Waiting to publish"
- "It goes live on its own when you’re back online."
- "Needs a fix"
- "Removed"

S21:
- "MTH 101 notes has 298 of 300 pages. Save these as a new document." · "Save as a new document" · suggested title "{title}, part 2"

S12 (back on the document after an offline publish):
- "Waiting to publish. It goes live when you’re back online." · action "See"

T2:
- "It’s live. Share it." only. The In review and Queued toasts are retired.

## Merge requests (core `_shared/`, not edited)

1. **Icons:** fold the `icons-s1.js` keys into `_shared/icons.js`. These are generated from `@phosphor-icons/core` 2.1.1, each with a Fill version:
   - bell, google, camera, cameraOff, checkCircle, xCircle, warnCircle, plus, at
   - image, filePdf, link, arrowRight, hourglass, flash, pause, gear, clipboard
2. **Emoji font:** replace the `_shared/fonts` emoji subset with `slice-1/fonts/s1-emoji.woff2`. It's a superset that adds the 40-emoji Tag palette from brand asset 15.02.
3. **Fold helpers:** promote `S1.fold()` (moves any line cut by the bottom edge, nav or snackbar below the frame) and `coverCut()` (a short sheet grows until its top edge does not slice a button or line on the screen behind) into `app.js` if other slices want them.
4. **Tag peel and slot overlay:**
   - Promote `.s1-peel` to a DS modifier (`px-tag-sticker--peel`).
   - Promote `.s1-slot` with the slot sizing in `s41.js` (the live Tag on any `-slot` art, from slots.json) to shared code. Slices 2 and 3 have slot art too.
5. **ICON overlay CSS:** move the `s3-overlay` and `s3-moment-*` rules into shared CSS so S41 can drop its read-only link to `slice-3/s3.css`.
6. **Disabled checkbox in the DS:** `components.css` has no disabled `.px-check` style. Slice 1 adds `.px-check:has(.px-check__input:disabled)` in `s1.css` (S40 blocked and busy). Please add it to the DS.
7. **S12 title clamps (Slice 0 core):** clamp the S12 hero title at 2 lines and the app bar title at 1 line. `s1.css` does this for `.s1-doc` only (inspector #6).
8. **S30 `picks=done`:** add a `picks=done` option to core `S30-explore` that drops the finish card (`P.finishCard`). Then point the board at it and delete `S30-explore-picks-done/` (a copy made so core stays untouched).
9. **S12 `doc=first`:** add a `doc=first` option to core `S12-document` (the 4-page first document from `doc.js`), then retire `S12-first-document/`.
10. **Scroll helpers:** if 3 is merged, take the newer `scrollTo` with it (sticky-app-bar aware, tucks a sliver under the bar, adds room at the end of a short list) and the `atoms()` rule that ignores lines a clamp or ellipsis hides.

## Unresolved / open

- **S01 dark ground is neutral.950** (PM 2026-11-06), with the status bar included. The rest of the app's dark ground stays grey.950.
- **Peek on S41 depends on `_shared/slice-3/s3.css`.** If the PM merges the `s3-overlay` and `s3-moment-*` rules into shared CSS, drop that link.
- Some long forms (S06 taken) fold their lower fields below the frame, so no line is half cut. S40 instead lets the next field run under the sticky footer (inspector #21).
- **App_Architecture** still puts SYS-perm after the Tag moment and the second chance on S16. The PM is updating it to match this board (S41 first ask; Slice 2's inline prompt for the second chance).
- **#8 chip hit area** is left to the DS owner (`components.css`), as asked.

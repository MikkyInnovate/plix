# n044 · Course wall opening, three versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n044-course-open/index.html (`index.*` is the review shell; the phone loads `screen.html?v=a|b|c`, `screen.css`, `screen.js`). Nothing is live. Picks POST to `/api/feedback` as `course-open: <A|B|C> · <name>`. Loads on C each time; the choice isn't kept.

The problem Mikky named: at the top of Explore the list sits below the fold, so a tap showed nothing opening. The wall and the near-black chosen tile are unchanged in all three.

| | Idea | How it tells them it opened | Changing course | Closing |
|---|---|---|---|---|
| A Unfold | Notes open under the tile's row, the wall moves down. MTH, CHM and GST share a row block because MTH spans two rows, so their notes open under that block | The space opens right below the tile and the page glides just enough to show it | One panel closes as the other opens; a tile below an open panel keeps its place on screen | Tap the tile again, or Esc |
| B Sheet | The tile grows into a sheet (near-black header, white list). Sticker and course code travel with it | The tile itself becomes the screen | Sticker row in the sheet, the notes slide sideways | X, the strip above the sheet, Esc. Lands back on the tile, then the dark runs back |
| C Glide (top pick) | The wall stays put. The page glides and the cards come out from under the tile to their places below the wall | The cards leave the tile you touched and land in view | Old cards fade where they are, new ones come from the new tile | Tap the tile again, or Esc. Cards go back into the tile and the page glides back unless the student scrolled |

Opening a resource shows the prototype's "Resource (S32) isn't in this slice yet" snackbar.

## Motion
- One spring loop (same maths and tokens as `tileKit` in `wire.js`, copied because it isn't exported). Every value retargets from its current position and velocity, so a tap mid-motion doesn't restart anything.
- No height animates. Panels are absolutely placed and revealed with `clip-path`; what sits below moves by `transform`. B's sheet clips a rectangle from the tile to the sheet. `scrollTop` is set by the same spring and a finger or wheel cancels it.
- Each course's notes are built once at load, so no art loads mid-motion.
- Remove animations: the state changes inside one 150 ms cross-fade (View Transition). No fallback animation where that API is missing; the state just changes.
- Keyboard: tiles are buttons, Esc closes, B moves focus into the sheet and back to the tile.

## Tokens
No colour invented. `lint.mjs` is clean on the CSS and HTML; it doesn't scan JS, so the JS was not linted. Needs a decision if one ships:
- DS says springs are nav-only. Borrowed: `nav-lens-trail` (opening), `nav-scan-fall` (closing, dark spread), `nav-lens-lead` (press, B's sticker row), `nav-bar-bob` (release), `nav-scan-squash` (sticker pop). Worth one `course-open` spring token.
- DS says no entrance animation on content. All three animate content in, as asked for this interaction.
- Borrowed from n025: `nav-capsule-press-scale` (press), `page-grid-drag-scale` (pop), near-black chosen state outside S02.
- B's header height (272) is a sum of space tokens; there is no sheet header token. The disc in B is a fixed 1800 px circle, scaled.

## Checked (Chromium, 402 x 874)
- From the top of the page, every tile in every version: 500 ms after the tap the first card is fully visible, above Scan, with the tile still on screen.
- Six quick taps in A and C: largest move in one frame about 30 px, no jump. B: quick taps on its sticker row end on the last course; once the sheet covers the wall, wall tiles can't be tapped, by design.
- Esc, Enter, opening a resource, Remove animations, 0 console errors, no failed art, Pick with fetch stubbed.

## Not done
- Not felt on a real phone. Springs are judged from frames and 0.25× only.
- Light theme only; dark, 1.3× text and worst-case data not run.
- B has no drag-to-dismiss, so it has no grab handle.
- A: CHM's notes open below GST, not directly below CHM, because of the tall MTH tile.
- BIO 101's sticker is `microbiology` (no biology sticker in 05b), carried over from n025.

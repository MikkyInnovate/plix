# S21 Save sheet, three versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/s21-save/index.html (`index.*` is the review shell, the phone loads `screen.html?v=a|b|c&state=…&theme=…`). Nothing is live: `UI_Screens/S21-save-sheet` and `wire.js` are untouched. Picks POST to `/api/feedback` as `s21-save: <A|B|C> · <name>`. No pick was sent while testing.

| | Idea | Choosing | Finish |
|---|---|---|---|
| A The pile (top pick) | Fanned pile you can tap, drag or arrow through (`1 / 4`), title large and edited in place, grey sheet with white grouped rows | Pull-down menu from each row, Quality as a two-way switch in its row | The fan squares up, a tick lands on the pile, Save turns to Saved |
| B One sentence | Floating card, page reel on top, the form as one sentence with each choice a word | The reel swaps for the options in the same space, so the card never changes height | The reel gathers into a stack, the words settle into plain text, "Save" becomes "Saved" |
| C The folder | Pages stand in an open folder, title on its front, destinations on a shelf below | Shelf tiles for folder or document, menus for Subject and Quality | Pages drop behind the front, the folder gives, a tick lands |

Every live S21 state is kept and in the State switch: first, add, new, fixed, import (18 pages, file line, no Quality), textmode, storage, over300 (the full document is shown disabled in A's picker), worst (34 pages, longest titles and folders). "Switched" is any second document picked in a version. After Save the sheet leaves, Library shows and the deck's snackbar appears ("Added 4 pages to MTH 101 notes" with Undo); "Open the sheet again" or Undo replays it.

## Decisions to check
- "None" reads as "Library" in B's sentence and on C's folder front, because "Save 4 pages to None" doesn't read. The option in the list is still None.
- Sentence wording is new copy, not from the voice deck: "Save {4 pages} as {title} in {Library} under {subject}, {Standard} quality." / "Add {4 pages} to {doc}, in {Text mode}."
- "Saved" on the button and "All documents opens here." are also new. All documents is a stub, as it is in the live prototype.
- Backdrop is S20's camera frame dimmed by the 32% scrim, as asked. The live sheet opens over Library.

## If one ships: the design system disagrees with this taste
- Selected is white + Orchid outline in the DS (rule 4, 2026-11-08); here it's near-black `inverse-surface`, per Mikky's brief. The filled button is Orchid in the DS; here it's near-black with no rim or lift. Both would need a DS decision.
- Springs are nav-only in the DS. The finishes borrow `nav-scan-rise` (A) and `nav-scan-fall` (B, C); a sheet spring token is worth requesting. C's folder give is `sticker-settle`, which the DS keeps for Tag and stickers.
- Also borrowed: `nav-capsule-press-scale` for press, `nav-capsule-shadow` for the floating menu (the only shadow). Rotation angles have no token. Lint is clean (it doesn't scan JS). No colour or size invented. The 05b storage art has its Orchid backing removed at load, as the live screens do.

## Checked (Chromium via agent-browser)
All 3 versions × 9 states at 360×640 (Save on screen, 0 sideways scroll, no text past the edges). First, worst, over300 and storage at 360×740, 402×874, 440×956 in light and dark. Every control in each version, title editing, mode switches, the Save finish, Undo, reduced motion finishes, Tab focus ring, shell A/B/C, state, theme and width. 0 page errors or console errors.

## Unfinished
- Not tried on a real phone. The on-screen keyboard over the title isn't simulated.
- 1.3× text not checked.
- Reviewed by eye at 360 only. 402 and 440 were checked by measurement.
- Worst-case folder names clamp at 2 lines on C's shelf tiles (the full name shows on the folder front).

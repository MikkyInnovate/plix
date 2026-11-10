# Interests section, 3 versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/interests/index.html (`index.html`, `interests.css`, `interests.js`). Nothing is live. Loads on A, the choice isn't saved.

## The versions
| | Structure | Not set |
|---|---|---|
| A · Tiles (top pick) | Subjects full width, University two thirds, Level one third. Answer is the big text, stickers top right, up to 3 subject stickers. | The tile recedes to `surface-container` with "Not set" and a small near-black plus. |
| B · Sentence | One white card: "Studying Mathematics at University of Lagos, 200 Level." Each answer is underlined and tappable. | A grey blank in the sentence, "+ your university". |
| C · Grouped list | n029 B settings group, answer first, field name under it, round arrow. | Field name, "Not set", near-black plus in place of the arrow. |

The phone is n029 B's guest Me, the page Mikky was on when he asked. It scrolls just enough to show the whole section above the nav. Taps leave a snackbar naming the screen they open (S02, S04, level).

"Not set" on the switch is today's real case: a subject chosen, University and Level missing. Nothing answered at all is at `?s=empty` and was checked too.

## Decisions
- One press for all three: the touched thing goes near-black at once and eases back. Plain CSS, because B's answers wrap across lines and n029's spreading press can't clip those. Reduced motion: 150 ms linear fade.
- Stickers: `s02-studying` and `s04-university` have a full pale-pink card behind the art, so they are not used. Subjects use their real subject stickers.

## Needs a decision if this ships
- No micro sticker exists for University or Level. Borrowed: `subjects/public-administration` (columned building) and `s30-finish-picks` (book with a flag). Illustration may want its own.
- Stickers keep their small pink die-cut edge, as drawn. The nav lens stays Orchid (locked).
- Level has no edit screen named yet; its tap only shows "Edit level".
- B's answers are text-height targets (28 dp lines), under the 48 dp rule, because lines can't be spaced further without loosening the sentence.

## Tokens
Nothing new. Used without a dedicated role: `radius-2xl` for cards and `grey-300` on the banner (both as n029), and `type-headline-small-line` as the line height of B's sentence.

## Checks
Chromium 1280 and 390 wide. A, B, C in Filled, Not set, Long names (and empty): no clipped text, no overflow, all art loaded, section clears the nav by 16 dp or more. Press confirmed on each version. Pick POST stubbed, so no fake pick reached the queue; payload matches the brief. Reduced motion confirmed. 0 console errors. Lint clean. Dark mode and 1.3× text not checked.

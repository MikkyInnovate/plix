# n016 + n018 · S02 subject card, 3 concepts

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n016-s02-selected/index.html (`index.html`, `bench.css`, `bench.js`). Nothing is live until Mikky picks. Picks POST to /api/feedback as `s02-card: <A|B|C> · <name>`.

## The concepts (no outline or shadow at rest in any of them)
| | Resting | Chosen | The tap |
|---|---|---|---|
| A Pale grey cards (top pick) | white page, `surface-container-low` card | `surface` + 2 dp `selected-border` + Orchid disc check | Press, release on `nav-scan-rise`; layer cross-fades; disc settles, tick wipes in left to right |
| B Grey page | `surface-container-low` page, `surface` card | 2 dp `ink` ring + ink check | Press, release on `nav-lens-lead`; sticker swings to `tag-tilt` and back; ring closes from `page-grid-drag-scale` to 1 |
| C Warm cards | white page, `neutral-50` card | `inverse-surface` card, `on-inverse-surface` label + check | Press, release on `nav-bar-bob`; a circle spreads from the sticker on `nav-scan-fall`; sticker pops by `page-grid-drag-scale` |

Deselect runs the same parts backwards (B swings the opposite way, C's dark collapses into the sticker, A's tick wipes out). Springs are interruptible. Transform and opacity only. Reduced motion: no springs or scale, 150 ms cross-fade.

## Why the card was grey
`.s02-tile` carries `.px-sl`. `.px-sl:hover::before` paints ink at 8% (`--plix-state-hover`) and the mouse stays on the card after a click. Measured on the live page: fill white, `::before` `rgb(26,26,26)` at 0.08, `:hover` true. `@media (hover: none)` only gates it on touch. The card token itself is white. Whichever concept ships, take `px-sl` off the tile or the grey comes back, and press has no tint (rule 4 of the DS says press is a neutral tint; this is a deliberate exception).

## Token notes for the build
- No colour or size is invented. No "needs a new token" values on the page.
- Requests to log in `shared/TOKEN-REQUESTS.md` if a concept ships (this agent was scoped to this folder only):
  - The `spring-nav-*` tokens are nav-only; the subject card needs its own or a licence to reuse them.
  - `nav-capsule-press-scale`, `nav-capsule-scan-gone-scale`, `page-grid-drag-scale` are borrowed for the card.
  - C's ink spread uses a layout width of 240% of the card and `scale(0)` as its rest state.
- Rule conflicts Mikky needs to accept per concept: B changes the page from `background`; B's selected uses `ink`, not `selected-border`, so other selected states would differ; B tilts a sticker for a moment (tokens say only the Tag tilts); C uses the plum `neutral` ramp, kept for brand work, on a card.
- `neutral.25` was left out: 1.04:1 against white, too faint for the "aren't visible" note. `neutral.50` and `grey.50` are both 1.09:1, so A and C compare temperature only.

## Unfinished
- Light theme only; dark not checked. Not at 1.3× text.
- Bench differs from the app on purpose: 8 of the 10 popular subjects, no search, and a fourth pick drops the oldest so every card stays tappable. The app disables the rest at 3.
- Motion checked by sampled values and code, not by feel on a real phone.

## Open question for Mikky
Pick A, B or C.

## Next agent
After a pick: port the concept into `.s02-tile` in `UI_Screens/_shared/slice-1/s1.css` and the tile markup in `S02-studying/index.html`, port the spring from `bench.js`, drop `px-sl`.

# n019 · C · Warm cards shipped to the live S02

Mikky picked C (his pick is the OK for `neutral.50` on the card).

**Changed:** `.s02-tile` rules in `UI_Screens/_shared/slice-1/s1.css`; tile markup and the label update in `UI_Screens/S02-studying/index.html`; `SETUP.S02` in `Prototypes/wire.js` (press, spreading dark, sticker pop). `.px-sl` is off the S02 tile only and stays everywhere else. The real rule stays: pick up to 3, Continue enables.

**Differences from the concept page:** the dark circle is 300% of the card width (240% on the bench) so it still fills tall cards with long labels. Dark mode rests on `neutral.850` through `light-dark()`, because `neutral.50` has no dark value; chosen is `inverse-surface`, which flips to light by itself.

**Borrowed tokens, still to log in `shared/TOKEN-REQUESTS.md` (not done, out of scope):** `spring-nav-lens-lead` (press), `spring-nav-bar-bob` (release), `spring-nav-scan-fall` (spread), `spring-nav-scan-squash` (pop) are nav-only; `nav-capsule-press-scale`, `nav-capsule-scan-gone-scale`, `page-grid-drag-scale` are borrowed for the tile. The tile has no token entry of its own; `neutral.50` / `neutral.850` on a card is outside the brand-only ramp rule and needs a role (Mikky approved the look).

**Exception to DS rule 4:** selected here is near-black, not white + Orchid outline, and press has no tint. Other selected states (S03, S04, chips) stay Orchid outline.

**Not done:** Flutter tile; the bench's standalone page has no motion by design (the springs live in the prototype wiring). Motion not felt on a real phone.

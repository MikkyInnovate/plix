# n020 · The move to the next page, 3 versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n020-continue-motion/index.html (`index.html`, `bench.css`, `bench.js`). Harness copied from n004-onboarding-motion (untouched). A 402 × 874 phone runs S02 → S03 → S04, cloned from the real pages in hidden frames, with the live warm cards and their tap. Nothing is live until Mikky picks. Picks POST `continue-motion: <A|B|C> · <name>`.

| | Plain words | Spring |
|---|---|---|
| A Opens from Continue (top pick) | Continue gives, then the next page opens out of the button in a growing circle | `nav-scan-rise`, button kick `nav-bar-bob` |
| B Stickers come with you | Other cards clear; the chosen stickers ride up to the end of the back row and stay on S03 and S04 | `nav-lens-trail` |
| C Picks hold, then push | Unchosen clear, chosen pop, then an iOS push with the old page drifting under | `nav-scan-rise` |

One number p (0 earlier page, 1 later) drives each move, so Back is the exact reverse and either direction can interrupt the other. Reduced motion: 150 ms cross-fade, old out then new in.

## For the build
- A animates `clip-path` on the new page (no transform-only way to reveal a page through a circle). B and C are transform and opacity.
- Borrowed tokens to log in `shared/TOKEN-REQUESTS.md` when one ships: the `spring-nav-*` tokens, `nav-capsule-press-scale`, `page-grid-drag-scale`. The fractions of p and the 0.3 iOS parallax in `bench.js` are choreography with no tokens yet.
- B adds a new element to S03 and S04 (a 32 dp sticker stack at the end of the back row). It needs a component request and a TalkBack name if picked.
- `wire.js` / `proto.js` own the real page change (`A.push(..., { inLayer: true })`); porting needs a page-swap hook that hands over both pages.

## Unfinished
- Dark not built on this bench. S04's Continue stays disabled here, so S04 is the end of the demo. Motion not felt on a real phone.

# n020 outcome: none of A, B, C. The next page rises from below

Mikky: "no, I want the next card to come from below". Built into `Prototypes/proto.js` (`rise`, used by `push` / `pop` only when both pages are S02, S03 or S04, inside a stack layer). The card rises with a 22 dp top radius, the page behind scales to `dialog-enter-from-scale` under a whole-screen 12 % dim, on `spring-nav-scan-fall` (critically damped, so it can't pass the top), sampled into a `linear()` easing. Back plays it the other way. Reduced motion uses `slide`'s 150 ms cross-fade. A tap on Continue mid-move is ignored in `push`.
The dim lifts over the last 15 % of the travel so the corners can square off with nothing darker behind them. `border-radius` is set once, not animated.
Still to log in `shared/TOKEN-REQUESTS.md`: `spring-nav-scan-fall` is nav-only; 12 % dim is the same literal `slide` uses.

# 05b · Illustration routes (sketch round 1)

**Brief:** the squirrel is shelved. Sketch 3 illustration routes for the whole app, each on the same 3 screens (B1 Library empty, E1 Helped 5 students, A4 Create your Tag) with identical copy, so Mikky can pick one.

**View:** http://localhost:10012/f/05b_Illustration/routes/index.html (cover → one sheet per route → compare → pick).

| Route | Idea | Files |
|---|---|---|
| 01 Sticker book | Every object is a die-cut sticker (white edge, tilt, flat offset shadow, logo B's peel). The Tag is a sticker in the scene. | `svg/r1-*.svg` |
| 02 Desk scenes | Top-down flat-lay on an Orchid desk. Hands from deep brown to light scan, peel and celebrate. | `svg/r2-*.svg` |
| 03 Students | Flat young people at a real moment. Tolu (Nigerian, afro puff) recurs as the user, and a global mix of classmates appears around her. | `svg/r3-*.svg` |

**Recommendation:** 01 Sticker book (see the Pick sheet). Runner-up: 02.

## Decisions made in this round
- Shadows are each mass's own colour mixed 22% toward Orchid 900, so every shadow in the system is plum. Light comes from the top-left.
- The 🌻 is drawn as vector (Apricot petals, Cocoa disc). `@tolu` is outlined from Plix Sans ExtraBold, so the SVGs contain no `<text>`.
- The skin tones in route 2 and route 3 are illustration-only values (`SKIN` in `src/build.py`), not UI tokens.
- Tilts: the hero Tag uses logo B's −8° wherever it is at rest.

## Files
- `src/build.py` is the generator. To rebuild, run `python3 05b_Illustration/routes/src/build.py` from `Plix/` (it needs fontTools).
- `svg/` holds the 9 SVGs (3–14 KB each).
- `routes.jpg` is the contact sheet. `compare-sheet.png` is a screenshot of the compare sheet.
- `downloads/plix-illustration-routes.zip` holds the 9 SVGs.

**Credits:** all art is original. The bar comes from `05b_Illustration/standard/` (study only, nothing copied).
**Status:** round 1 delivered 2026-11-04. Round 2: Route 1 is the direction, re-rendered as `svg/r1v2-*` (pin 07 bar, `src/r1v2.py`).

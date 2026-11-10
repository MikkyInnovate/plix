# Icon libraries for Plix (2026-11-06)

**Board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/_icon-libraries/index.html
**Status:** delivered for Mikky's review. Nothing has been decided, and `icons.md` is unchanged.

## Brief
Find free icon libraries as neat as Hugeicons, first for the bottom nav and then as the app's icon set. Verify each one from its primary sources, then show it in the real nav bar.

## What the board shows
- **Recommendation** (top 3 with trade-offs), an at-a-glance table, then one section per library. Hugeicons comes first as the baseline.
- Each section has a fact row (licence, commercial use, attribution, free styles, line + filled, count and version, Flutter package, stroke and grid) and its sources.
- **The real nav bar** (`NavR3.bottom` from `../_nav-round/r3.js`, I1 Disc, icon-only, guest, Library active) in light and dark at 1× and 3×.
- 12 everyday icons at 24 dp, the **filled twins** of the 5 nav glyphs (line at rest, filled in the Orchid disc), and the library's own leaderboard glyph. If that glyph has a star, trophy, medal or crown, it's tagged "breaks icons.md §6 ban".
- Toggle: **As drawn** (native weights) or **All at 1.5** (stroke-based sets set to the nav weight).

## Ranking
1. **Phosphor.** MIT, official Flutter package, every weight free including Fill, and its `ranking` podium sits inside the ban. It has 1,512 icons, and the last release was in 2024.
2. **MingCute.** Apache 2.0, with line and filled complete (2,263 each), released 2026-11-04. It's a little heavier, and the Flutter package is third party.
3. **Iconoir.** It's closest to today's look (1.5 stroke), MIT, with an official Flutter package. Only 288 solid icons, and there's no document-scan glyph.

Staying on Hugeicons is still fair. Solar is the prettiest match, but its licence is unverified at the source and it needs a CC BY credit.

## Verification notes
- Checked against npm packages (`npm pack`), GitHub repos and LICENSE files, and the pub.dev API.
- **Unverified:** Solar's licence. The official repo has no LICENSE, the Figma page returned 403, and Iconify says CC BY 4.0 (see `vendor/solar/LICENSE-NOTE.txt`).
- **Contradictions:** the npm `package.json` for Untitled UI ("MIT"), Iconsax ("MIT") and Remix 4.9.1 ("Apache-2.0") disagree with the licence each one actually ships or publishes. Remix moved to its own licence in January 2026.
- **MingCute v3** (`@mingcute/svg` 3.1.0) renamed every icon. The older `mingcute_icon` npm package (2.9.x) is superseded.
- **Myna UI Icons** is the extra find.

## Files
```
index.html, il.css, il.js   the board (reuses ../_nav-round/r3.js, r3.css, nav-round.css, board.css)
libraries.js                verified facts per library
icons-data.js               generated: display-normalised SVG strings
tools/picks.py              chosen glyph names per library
tools/build-data.py         vendor/ -> icons-data.js (python3 -I tools/build-data.py)
vendor/<lib>/               the SVGs used, as downloaded (unmodified), LICENSE file(s), SOURCE.json
```
Display normalisation only: the root `<svg>` loses width, height and class; fixed colours become `currentColor`; and Iconsax's full-canvas clipPaths are dropped. Paths are never edited, and no optical scaling is applied.

`vendor/` fails the design-system lint (146 hard-coded colours). That's expected, because these are third-party originals. `index.html` and `il.css` lint clean.

## Credits
Hugeicons, Phosphor Icons, MingCute (mingcute-design), Iconoir (Luca Burgio), Solar (480 Design), Fluent UI System Icons (Microsoft), Tabler Icons (Paweł Kuna), Lucide, Myna UI Icons (Praveen Juge), Material Symbols (Google), Remix Icon (Remix Design), Iconsax, Untitled UI, and Heroicons (Tailwind Labs). Licences are in `vendor/<lib>/`.

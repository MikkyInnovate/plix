# How points work, three versions (S51)

**Delivered:** `index.html` (review page: A/B/C, Replay, Pick), `screen.html/.js/.css` (the phone), `art/` (crops of real 05b stickers). Opens on A. `screen.html?v=a|b|c&final=1` shows the end state.

**Versions:** A One stage (note goes live, five Tags open it, a repeat open does not count, the point pays out). B Story cards (four swipeable cards, one stage each). C Board (five-slot equation hero, every rule a tile).

**Rules:** all S51 strings are kept, incl. Fair play, This month and all time, and the fix/removed reasons. Checked in the DOM for all three.

**Wording:** the hero says "5 people = 1 point", not "5 opens = 1 point": five opens by one person earn nothing, so "opens" would misstate the rule.

**For the build:**
- `art/` holds `note`, `plane`, `copies`, `removed`, cut from `s41-in-review`, `s05-reason-publish`, `s40-duplicate`, `s14-removed-row` with the Orchid backing sheet removed and the viewBox cropped. The stickers keep their Orchid 300 flat shadow; no other Orchid on the page apart from the nav lens and the Library badge.
- Light only; the picked version needs the `-dark` art cut the same way.
- "MTH 101 notes" and the Tags are demo data.
- No new tokens. No live screens, tokens or components changed. Hub config not edited (out of scope).
- Back arrow and nav are shown but stay on this page.

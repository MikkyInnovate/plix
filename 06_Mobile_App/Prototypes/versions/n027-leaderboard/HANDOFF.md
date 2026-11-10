# n027 Leaderboard redesign: handoff

**Delivered:** `index.html` (bench: A/B/C, Replay, You row / Share prompt, Pick), `screen.html` + `screen.js` + `screen.css` (the phone: real app shell, Liquid Glass nav and dock in an iframe, ?v=A|B|C), `bench.css`, `bench.js`. Demo handles, points, universities and students helped come from the live data file.

**Versions**
- A, The stage: Orchid stage on this one screen, engraved Orchid blocks, white sheet with a handle. The one version that keeps colour. Orchid and the grey ramp only, no gradients (the light is a flat beam shape).
- B, The plinth: pale grey plinths on white, names engraved on the faces, Tag is the only colour. Ranks on the right of each row.
- C, The pile (recommended): the podium is piles of pages in each person's Tag colour, height from real points, Tag on top, a white label carries the rank.

**Change made during the work (Mikky):** `neutral.50` read purple, so every card, sheet and segment track here uses `surface-container-low` (grey.50). No plum neutrals in any file. On B and C the You word and focus ring are ink. The nav's Orchid lens is the locked nav and is unchanged. The DS `.px-seg` still has the neutral.50 track: overridden locally only, the live component would need the same change if this is picked.

**Needs a new token** (primitives or px used for now): podium stage, floor and beam; block top and face colours; block heights (A 214/170/134, B 276/236/200); the first-place numeral at 72 (display-large × 1.5); pile sheet thickness (5) and tallest pile (150); pile label; the row-press Tag scale and tilt.

**Exceptions to flag if picked**
- C puts Tag colours on the pile, and today Tag colours stay on Tags. It needs Mikky's OK and a DS note.
- The DS says no entrance animations on content. The top 3 entrance is here on request, only on arrival, never on a period change.
- Sticker-settle overshoot is used on Tags only; blocks use `sheet-enter`.

**Not done:** dark mode, 1.3× text, worst-case data, and the loading, error and empty states (live S50 has them, they would carry over on the pick). Rows, info and the You row do nothing here; tabs don't route. Nothing went live.

**Next:** PM reads Mikky's pick (POST to /api/feedback, mode "pick"), then ports the chosen version into `UI_Screens/S50-top-contributors/` and logs it in `Decision_Log.md`.

**Credits:** the two podium references were supplied by Mikky, source unverified. Used for the idea of a raised centre, an occasion for the top 3 and a sheet rising over it; neither is copied.

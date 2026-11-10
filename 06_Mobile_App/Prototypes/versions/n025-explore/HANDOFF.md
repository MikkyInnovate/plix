# n025 · Explore (S30), three versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n025-explore/index.html (`index.html`, `index.css`, `index.js`; the phone loads `screen.html?v=a|b|c`, `screen.css`, `screen.js`). Nothing is live. Picks POST to `/api/feedback` as `explore: <A|B|C> · <name>`.

## The versions
| | Idea | The problem it answers | Interaction |
|---|---|---|---|
| A Course wall (top pick) | Fresher shelf becomes a bento of course sticker tiles, sized by how many students each helped. For you, Popular and New stay as rows | You hunt by paper thumbnail when you already know the course code | Press, dark spreads from the sticker with a small pop, that course's resources open under the wall |
| B One list | One column of rows with a Fresher, For you, Popular, New switch that stays pinned while you scroll | Items are large, so you see two or three per screen and scroll sideways to compare | Press, dark spreads from the page, the row opens in place with its first pages, Save and Open |
| C Need first | Search leads, three tiles for what you need (past questions, lecture notes, study materials), results as a two-column grid of real first pages | Search is a small field on the way past | Typing narrows the page live; a need tile goes dark from its sticker and filters |

All three keep the Liquid Glass nav, Scan, Tag chip, `P.exploreSearch` and the 05b art. Data is `_shared/data.js`, unchanged.

## Token notes (no colour or size invented; `lint.mjs` clean)
- Borrowed: `nav-capsule-press-scale` (press), `page-grid-drag-scale` (sticker pop), `motion-container` for the spread. No card press token exists, so these are stand-ins.
- Tile and card sizes are sums of space tokens (for example `space-14 + space-9` = 112). There is no bento tile size token. Worth a request if one ships.
- Exceptions if one ships: `neutral-50` cards and near-black chosen state outside S02 (the warm ramp was picked for S02 only); search with `neutral-50` fill and no hairline, focus ring in ink rather than the DS Orchid; the near-black section switch in B instead of `.px-seg` (which allows 2 to 3 options).

## Unfinished
- Light theme only; dark and 1.3× text not checked. Worst-case data not run.
- A's subject sticker for BIO 101 is `microbiology` and its course names (Mathematics, Use of English) are written by this agent from the codes; there is no biology sticker in 05b. Assumed.
- Not built: finish-picks card, offline, loading and error states. "Textbook" has no demo items, so C shows three need tiles only.
- See all, row taps in A and C, nav tabs and Scan show the prototype's "isn't in this slice yet" snackbar; S31 and S32 are unchanged.
- Motion checked in code and settled frames, not on a real phone.

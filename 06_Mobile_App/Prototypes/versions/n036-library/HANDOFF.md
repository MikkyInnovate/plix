# n036 · Library (S10, S14, S15, S16), three versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n036-library/index.html (`index.html`, `index.css`, `index.js`; the phone loads `screen.html?v=a|b|c&s=docs|saved|empty`, `screen.css`, `screen.js`). Nothing is live. Always opens on A, no memory of the last choice. Picks POST to `/api/feedback` as `library: <A|B|C> · <name>`.

## The versions
| | Idea | The problem it answers |
|---|---|---|
| A Course wall (top pick) | Bento of course tiles with big codes and sticker art; the last class is the big tile with its latest page and a round Add pages button. Four-way capsule for Documents, Shared, Saved, Downloads. | You hunt through lookalike page thumbnails for a course you already know by code. |
| B Grouped list | No tabs. iOS grouped white cards on a pale page; Shared, Saved, Downloads are rows that push their own pages; subjects by This week and Earlier; search always visible. | Four equal tabs give Downloads the same weight as your notes. |
| C Pick up | Two-way switch, My notes and From others. Hero card with the last class, its last four real pages and Add pages; subjects as paper cards; From others stacks Shared, Saved, Downloads with See all. | You have to find the document before you can add to it, though most visits are to add today's class. |

Press (all three): scales down, near-black spreads from the sticker or page on a dark copy of the tile or row, the sticker pops. Reduced motion: 150 ms fade, no spread, no scale, no pop.

Kept: search (live filter), sort menu and New folder, the four tabs' content, folders, Scan and Import PDF on empty, documents opening, sync and Live flags, Tags, Ready offline, Requests, storage meter, removed items.

## Token notes (no colour or size invented; lint clean)
- `.px-seg` allows 2 to 3 options; A uses 4 with a local `--seg-n` and `--seg-i`. Needs a DS decision if A ships.
- `.px-seg` changed in components.css at 14:16 while this was being built (track is now `surface-container`, not near-black). These versions inherit whatever the DS has.
- Repointed on this page only: `menu-selected-tick` to ink, `menu-selected-bg` transparent, `progress-indicator` to inverse-surface, `px-status` chip without its tint. In B, `background` and `app-bar-bg` go to `surface-container-low`.
- Borrowed: `nav-capsule-press-scale` (press), `page-grid-drag-scale` (pop), `motion-container` (spread). No card press token exists.
- Tile sizes are sums of space tokens. No bento tile size token exists.

## Unfinished and assumed
- Light theme only; dark and 1.3× text not checked; worst-case data not run. Loading, offline and error banners not built.
- "Nothing here matches that." is new copy (no deck line for Library search).
- The document, folder and See all pages are simple stand-ins so opening works in the phone. Scan, Import, Add pages, Requests, Explore, other nav tabs show the prototype's "isn't in this slice yet" snackbar. Sort does not reorder (same as live).
- BIO 101 uses the `microbiology` sticker (no biology art in 05b), same assumption as n025. Stickers keep their own coloured sticker shadow; only the pink tile is removed (`P.untile`).
- Saved in C opens From others at its Saved section; the Empty switch shows Documents, and the phone's own tabs or rows show Saved, Shared and Downloads empty.

# n028 · S03 bento, two smaller versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n028-s03-bento/index.html (`index.html`, `bench.css`, `bench.js`). Nothing is live until Mikky picks. Picks POST to /api/feedback as `s03-bento: <A|B> · <name>`.

| | Grid | Tile at 402 | Art | Block height |
|---|---|---|---|---|
| A · Even 2 x 2 (top pick) | 2 equal columns | 181 x 132, 16 padding | 72 | 272 |
| B · Offset rows | 5 columns, rows split 3+2 then 2+3 | 219 or 143 x 116, 12 padding | 64 | 240 |

Both: 16 dp gutter, 8 dp gaps, art top-left with the label directly under it in every tile. Tile language and tap are the live S03's (neutral.50 rest, inverse-surface chosen, press, spread, sticker pop). Label is `title-small`, as on S02.

**Next agent, after a pick:** port the grid and tile sizes into the `.s03-*` rules in `UI_Screens/_shared/slice-1/s1.css` and the markup in `UI_Screens/S03-looking-for/index.html`. `.s03-bento` then stops filling the height (`flex: none`) and the tile size classes go. Art stays in `05b_Illustration/svg/looking-for/`.

**Not done:** light theme only on this page (the app has dark art ready). Not checked at 360 or 1.3x text here; tiles are content-sized and labels wrap, so they should hold, but check after the port. Motion not felt on a real phone. The bench's dark value for the tile isn't set; the live rule uses `light-dark()` with `neutral.850`.

# Document page header (S12), two versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/s12-head/index.html (`index.*` is the review shell, the phone loads `screen.html?v=a|b&mode=short|long|worst`, plus `status=live|review`, `state=guest|empty|offline|error|loading` and `theme=dark`). Nothing is live. Picks POST to `/api/feedback` as `s12-head: <A|B> · <name>`. Not pressed in testing.

| | Idea | First class divider at | Publish | Edit pages |
|---|---|---|---|---|
| A Book (top pick) | The Library cover (colour, sticker, page edge from the real count; no words on it) beside the title, facts and status | 276 | Near-black, in a row under the header | Pale, same row |
| B Album | No picture, the grid is the picture. Title, one quiet line, status | 170 (106 higher) | Near-black pill floating on Scan's line, right edge on the Added bar's | Pale pill beside the facts |

## Kept from the live page
Title (2-line clamp), page count, size, classes, status (Live, In review) and helped count, sync state (hidden for guests), Send, More, Add pages, the first-run prompt, offline and backup-failed banners, loading skeletons, page grid and dividers. Guest Publish and Send go to sign-in. Live removes Publish. The Added-pages bar is the real `S12-document/added.js`: it counts into `.hero__count` in the facts line, and in B Publish hides while the bar or a snackbar shows.

## Decisions to check
- The giant number is gone: the count leads the facts line, "4 pages · 0.7 MB · 1 class".
- "since 15 Sep" is dropped from the classes fact. The dates are on the dividers right below. Say if you want it back.
- Status keeps icon and words but loses its coloured pill, so the header stays white and neutral. Same markup as `P.status`.
- Book colour comes from the Library's subject map, so it's the only colour on the page. The sticker and edge are the same as the shelf; only the size differs (56 × 112).
- The first-run prompt's "Add pages" is near-black here, matching the Library's prompt cards.

## Question for Mikky
The live page still shows Publish while a document is In review (only Live removes it). I kept that. It reads oddly; worth removing if you pick either version.

## Tokens
Lint clean on CSS and HTML (it doesn't scan JS). No value invented. Borrowed: `nav-capsule-press-scale` for the press, as S32 does. If A ships, a header book size token is worth adding; shelf.js's edge per page (0.4) is still the proposed token from the Library pick.

## Checked (Chromium via agent-browser, hub on 10012)
A and B at 360, 402, 440, light and dark, Short, Long title and Worst case: no horizontal scroll, nothing past the 16 inset, Publish clear of Scan, 0 console and page errors. Worst case is 300 pages, 49.9 MB, 86 classes, Yoruba title, Live, helped 99,999, backup failed. Every state and the Added bar with Undo (count, grid, Publish all return) on both, at 402 light. Guest Publish and Send route to sign-in. Keyboard focus shows a 2 px ink ring. Reduced motion: the count lands at once, 150 ms fades. Shell switches work with no errors.

## Unfinished
Not reviewed at 1.3× text. States other than the default were only eyeballed at 402 light.

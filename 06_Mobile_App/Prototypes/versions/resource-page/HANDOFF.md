# Resource page, three versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/resource-page/index.html (`index.*` is the review shell; the phone loads `screen.html?v=a|b|c&d=short|long|worst&st=<state>`). Nothing is live. Picks POST to `/api/feedback` as `resource-page: <A|B|C> · <name>`. Loads on A; the choice isn't kept.

| | Layout | Page interaction | Details |
|---|---|---|---|
| A Viewer (top pick) | Pages first in a pale card, then title, Tag, helped count | Swipe the rail; neighbours recede as they leave the centre; dots window to 7 on long papers | Pale card, value over its name |
| B Deck | Title first, then a stack of pages | Flick the top page off (or arrows); the next rises from the stack | One sentence in a pale card, facts in ink |
| C Reader | Small title above full-width pages | Reads down; the top bar says which page you've reached | Folded under Details |

## Kept from the live page
Download with size, downloading, stopped, downloaded (Open + Ready offline), offline (disabled + reason + banner), Bookmark / Bookmarked with its snackbar, Share, More > Report, every page, Tag to profile, course code, subject, university, level, year, pages, size, downloads, helped, shared date, textbook licence and source, loading skeleton, unavailable. All states are on the review page's States switch.

## Decisions to check
- **The nav bar is hidden on this page.** Pinned Download plus the floating capsule stack up badly. Live S32 keeps the nav. If it has to stay, the actions move above the capsule and the page loses 96 dp.
- **All pages are previewed.** PRD FR-EXP-04 says a 3-page preview; the brief asks for all page previews, so these show every page. Worth settling before build.
- Download and Bookmark sit in their own row under the scroll area, so they can't cover content.
- Wording changes: Save is now Bookmark, "Download stopped at 40%. Retry?" is now the line "Download stopped at 40%." plus a Retry button.
- Year on Short and Long is demo data: the live page leaves it blank for those two resources, so the field wouldn't have shown.
- Share, Report, profile, Back and opening a page show a plain snackbar saying where they go, since this is one screen.

## Tokens
No new tokens; lint is clean on the CSS and HTML (it doesn't scan JS). Near-black is `inverse-surface`. Borrowed `nav-capsule-press-scale` for the press, as the resource card did. Page width uses `space-14` x 3; a detail-page width token is worth adding if one ships.

## Checked (Chromium, fetch stubbed)
A/B/C with Short, Long and Worst case, top and scrolled, at 402 and 360, plus Loading, Unavailable and Textbook: no clipped text, no sideways scroll, all page art drew, 0 console errors. Fixed along the way: worst-case Download label widened the page at 360. Tapped through with a real mouse: rail drag, tap a neighbouring page, deck flick both ways, deck arrows, fold, download to done, Bookmark, Report, Pick. Fixed: a click on a page in A was being swallowed by the drag.

## Unfinished
Dark mode wasn't reviewed (not asked for). Swipe and flick were tested with a mouse, not on a touch device.

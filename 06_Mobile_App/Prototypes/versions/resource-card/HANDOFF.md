# Resource card, three versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/resource-card/index.html (`index.*` is the review shell, the phone loads `screen.html?v=a|b|c&mode=normal|worst`). Nothing is live. Picks POST to `/api/feedback` as `resource-card: <A|B|C> · <name>`. Loads on A; the choice isn't kept. The switches redraw the list in place, so the scroll position stays between versions.

| | Arrangement | Tag | Normal height |
|---|---|---|---|
| A Byline (top pick) | Page 64 wide on the left; title on top; type · size · pages and the byline pinned to the page's foot | 24 avatar + handle | 114, every card, 402 and 360 |
| B Foot row | Page 56 and title above; a full-width row under it with the Tag left and university right | 28 chip, stacks over the university when both can't fit | 143 |
| C Headline | Title across the card; page 56, details, and the person (avatar + handle over university) under it | 32 avatar + handle | 133 |

Same data in all three: type, title, size, pages, Tag, university, helped count or time. The list runs For you, Popular this week and New (New is added because it's the only place the time variant shows).

## Decisions to check
- The stacked pile is gone from the row. Its depth shrank the page by up to 18 px and made every card's page a different width, which is why nothing lined up. The page count stays in words. The pile stays everywhere else.
- A Tag is still colour + emoji + handle. In A and C the handle sits beside the avatar in ink instead of inside a chip, the rank row's pattern.

## Tokens
Lint is clean on the CSS and HTML (it doesn't scan JS). No colour or size invented. Borrowed: `nav-capsule-press-scale` for the press, as live S30 already does. Page widths use `space-12` and `space-13`; if one ships, a resource-row page width token is worth adding.

## Checked (Chromium, stubbed fetch)
402 and 360 wide, Normal and Worst, A/B/C, top and scrolled to the end: no text past the card edge, no horizontal scroll, titles hold at 2 lines (DS clamp), last card is 24 above Scan, every page drew, 0 console errors. Normal heights are identical down the list in each version at both widths. Worst case grows only by its own wrapped lines; the longest handle wraps, never cuts.

## Unfinished
Dark mode wasn't reviewed (not asked for). The 360 worst-case bug fixes after the last sheet (title clamp, C's university wrap) were checked by measurement, not by eye.

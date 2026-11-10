# S31 filter menu, three versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/s31-menu/index.html (`index.*` is the review shell; the phone loads `screen.html?ver=a|b|c&theme=light|dark&mode=normal|long`, `mode=long` also takes `data=worst`). Review only: the live S31 and `_shared` are untouched. Picks POST to `/api/feedback` as `s31-menu: <A|B|C> · <name>`. Pick was not pressed.

| | Idea | Layer | Motion |
|---|---|---|---|
| A Unfold (top pick) | Popover unfolds from the chip's own footprint, even 48 rows, near-black tick | Floats, soft `nav-capsule-shadow`, clamped 16 from the edges, stops above the nav, scrolls inside if tall | `nav-lens-lead` open, `nav-scan-fall` close |
| B Thumb sheet | Short detached sheet over the 32% scrim, covers the nav, drag down to dismiss | Tone + scrim, no shadow | `nav-lens-trail` open, `nav-scan-fall` close |
| C In place | The chip row becomes the name plus wrapped option chips, results are pushed down | None | `nav-lens-trail`; results move by transform, so layout changes once |

Same in all three: chips are tone with no outline; a set chip is near-black (`inverse-surface`) and shows its value; press is a small move or scale, never a fill; ring is ink, not Orchid. Tap outside closes and swallows the tap; tapping another chip switches menus (A). `role=menu` + `menuitemradio`, arrows, Home/End, Tab and Esc close, focus returns to the chip.

## Decisions to check
- **Springs are outside their token rule.** The DS says springs are nav only until requested. The brief asked for spring feel from DS tokens, so these reuse the `--plix-spring-nav-*` response and damping, turned into CSS `linear()` at load. Nothing invented. If one ships, it needs a `menu` spring token request. `shared/TOKEN-REQUESTS.md` wasn't touched (review only).
- **This departs from the DS** on purpose, per Mikky: no chip outline, chosen = near-black rather than Orchid outline + tick, menu has no line. If one ships, `component.chip`, `component.menu` and the Selected state rule need updating, and `Decision_Log.md` needs a row.
- **`--sm-float`** is white in light and `surface-container` in dark, because `surface` in dark would disappear against the cards. Both are existing tokens.
- A's rows stay at 48 (`menu-item-height`) because the DS target rule is non-negotiable; "tight" comes from 14 sp type and padding.

## Tokens
Lint is clean on the CSS and HTML (it doesn't scan JS). No colour or size invented. Borrowed: `nav-capsule-press-scale` and `nav-capsule-shadow`.

## Checked (Chromium, agent-browser)
All three, 360 and 402 wide, light and dark, Normal and Long names, all five chips: open inside the screen, A above the nav, no label clipped, no horizontal scroll; arrows, Home, End, Esc; focus returns; choosing updates the chip; Any clears it; tap outside closes without opening a card; 0 console errors. Reduced motion: opacity only, no transform, closes and returns focus. B drag: past the threshold dismisses, a short drag springs back. Eyeballed in two contact sheets.

## Unfinished
- Results don't re-filter; only the chip changes. Subject, University, Level and Year options are demo data.
- After the sheets, two small fixes were checked by measurement only: a long value already set on load scrolls into view, and long chip text is left-aligned.
- Real Subject and University lists will be long. A and B scroll inside the layer; C grows into a wall and would need a search or a limit.
- Tested with a mouse in desktop Chromium, not on a real phone.

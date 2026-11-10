# Pages added, three versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/pages-added/index.html (`index.*` is the review shell; the phone loads `screen.html?v=a|b|c&theme=&title=long`). Nothing is live: `P.addPages` / the S12 snackbar in `common.js` are unchanged. Picks POST `mode: pick`, note `pages-added: <A|B|C> · <name>`. Tap Add pages in the phone or Replay in the shell to run it again. Loads on C.

| | The moment | Undo |
|---|---|---|
| A Make room | Grid opens (FLIP on the existing pages), pages land one by one, a bar on Scan's line holds "Added 4 pages · Undo · Move…", times out at 6 s | Bar leaves, pages lift out newest first, grid closes |
| B Counted in | Pages are in the grid already, dimmed; a stack of real page thumbs in the bar gains four sheets as "Added 1…4" ticks and each page comes up to full; bar slips away at 6 s, swipe down dismisses | Sheets lift off the stack as their pages leave, count ticks down, grid closes |
| C Marked in place (top pick) | No bar. Session row reads "Thu 12:00 · 4 new" with an Undo / Move… pill; new page numbers carry a quiet grey marker; nothing times out | Pill row fades, the four marked pages lift out, grid closes |

## Decisions to check
- **Copy:** the document name is dropped from the bar ("Added 4 pages", B ticks "Added 1…4"; Mikky's "less text"). You're already in that document. The voice deck row (S12 snackbar, "Added 4 pages to MTH 101 notes") needs updating if one of these ships.
- **Bar sits on Scan's line, to its left** (A, B), so Scan stays visible and the nav is never covered. The DS says Scan hides while a snackbar shows; this bar doesn't need that.
- **C has no timeout.** Undo stays until you leave the screen. Live logic would need the same.
- The review page swaps the Publish and Edit buttons to the neutral grey fill and the focus ring to ink (role swaps, this page only). The nav's Orchid lens is the locked nav and stays.
- `highlight-new` (tint) isn't used: it's Orchid tinted, so the marker in C is grey. If C ships, the tier-1 "1.5 s tint" in `celebration.md` needs updating to the marker.
- The screen starts scrolled so the four new pages sit between the app bar and Scan. The real return from the scanner should land there too (live uses `scrollIntoView`).

## Tokens
Lint clean on the CSS and HTML (it doesn't scan JS). No colour or size invented; everything is a DS token or a role swap. **For TOKEN-REQUESTS if one ships** (borrowed from the nav, per the "springs are nav-only" rule):
- page settle spring (uses `nav-lens-lead` 0.30/0.68) and grid-shift spring (`nav-lens-trail` 0.40/0.9); page exit (`nav-scan-fall` 0.40/1.0)
- page stagger (uses `nav-capsule-scan-liquid-ripple-stagger` 80 ms); stack count beat (uses `duration-fast` 150)
- arrival scale (uses `nav-capsule-press-scale`, 0.96), dimmed page opacity in B (uses `state-disabled-content`)

## Checked (Chromium, agent-browser)
Frame-by-frame in `?manual=1` (a stepped clock): 360 and 402 wide, light and dark, long title, A/B/C, arrive, Undo, Undo mid-arrival, timeout, replay. No overflow or clipped text in the bar or pill on any frame, the bar never overlaps Scan or the capsule, no tile leaves the grid edges, Undo returns a clean grid (no pages, no leftover styles, count 46). Reduced motion (`?rm=1`): no transforms, 150 ms cross-fades, same end states. Real-time clicks: Undo (A, C), Move…, swipe-down on B, Add pages replay, the shell's tabs, theme, long title and Replay. 0 console errors. Focus ring visible on the actions (ink). Pick was not pressed.

## Unfinished
Move… is a note in the shell (S12-move isn't in this review). Only checked in Chromium; the pointer swipe was exercised with mouse events, not touch.

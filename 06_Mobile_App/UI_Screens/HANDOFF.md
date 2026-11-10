# Phase 06 · Slice 0 · Direction A "The pile": hand-off

**Agent:** UI Design Agent · **Date:** 2026-11-05 (demo "today" is Thu 5 Nov 2026) · **Status:** A is finished across S10, S12 and S30 in every state. The final nav (E1 + G1 + M1, Phosphor icons) shipped into `_shared/` on 2026-11-06. Ready for the inspector and the PM.

## Review pages

**Design board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/index.html
- S10, S12 and S30, each in 8 groups: populated, empty, guest, loading, offline, error, worst-case data and end of the list.
- Each group has 4 static frames: 360 light, 360 dark, 412 light and 412 dark. That's 96 frames.
- There are no toggles; Mikky asked for design only.

**Archive:** `index-directions.html` keeps the old A/B/C comparison, with the reference credits.

## Files

| Screen | File |
|---|---|
| S10 Library · Documents | `S10-library/a-pile.html` |
| S12 Document | `S12-document/a-pile.html` |
| S30 Explore home | `S30-explore/a-pile.html` |

**URL parameters**

| Parameter | Values |
|---|---|
| `theme` | `light`, `dark` |
| `state` | `populated`, `empty`, `guest`, `loading`, `offline`, `error` |
| `data` | `demo`, `worst`, `one` |
| `scroll` | `end` |
| `fit` | `minH-maxH`, used by the board |

The B and C files still work, but they are no longer maintained.

**Shared pieces in `_shared/`**

| File | What it holds |
|---|---|
| `nav.js` + `nav.css` | **The bottom nav bar and the Scan button, as one component.** Since 2026-11-06 it's the final nav from `_nav-round/`: floating icon-only white capsule (E1), white-rim lens (G1), sliding lens (M1), Phosphor glyphs. Contract unchanged: `PlixNav.bottom(active, ctx)` and `PlixNav.fab(label, icon, aria, ctx)`, keeping `data-nav` and `data-fab`. |
| `icons.js` | Phosphor 2.1.1 (Regular; every key also as `<key>Fill`), same keys as the old Hugeicons set, so no screen changes. Licence in `vendor/phosphor/LICENSE`. |
| `app.js` | The shell, states, menus, snackbar, the scroll behaviour, and `fitFrame` (see the review rule below) |
| `common.js` | Library tabs, empty states, banners, Add pages, the more menu, Explore helpers |
| `pile.*` | The pile |
| `pages.js` | The scanned pages |
| `data.js` | The demo data |

## Fixes from Mikky's review (A S10)

- **Folder chips cut at the left edge.**
  - The folders are now a wrapping chip group, so nothing scrolls and nothing can be sliced. Names that are too long ellipsise inside the chip, and each chip keeps its 48 dp tap area.
  - Every remaining horizontal scroller (the S30 shelves) starts on the 16 dp gutter, with `scroll-padding`. Its scroll position is reset to 0 on load and on `pageshow`, so it is never restored mid-scroll.
- **Tabs running off the right edge ("Dow…").**
  - Library now uses 4 fixed tabs that share the width: **Documents · Shared · Saved · Downloads**. All four read whole at 360 dp, including with "99+" on Shared.
  - "Shared" is the short tab label; its screen-reader label is "Shared with me, 3 new".
- **Shelves peek on purpose.** Card width is now max(144, the list width ÷ 2.35). At both 360 and 412 dp you see two whole cards and about a third of the next.
- **Text under Scan in static frames (PM spot-check, 360 × 640).** I solved this at frame level, not by restyling Scan; see the review rule below.

## Review rule: how the frames are composed

`fitFrame` in `app.js` checks every frame on the board before it is shown.

1. It looks at every readable line, plus every field, chip, Tag, button, banner, status and prompt card, using their real boxes.
2. It reads the real Scan and nav boxes. With the floating capsule, the nav box (the bar plus the gesture band, full width) floats over the content, so nothing readable may sit in that 84 dp band.
3. It picks the tallest frame height between 640 and 780 (360 dp) or 732 and 915 (412 dp) where every item is either:
   - fully visible and clear of Scan and the nav, or
   - fully below the fold.
4. If no height works at rest, it scrolls a little. It never leaves a line or a control (such as the search field) half under the app bar, even one whose top has scrolled away.
4b. If nothing works in range at all, it may go up to 24 dp shorter at rest. Only S30 guest at 360 dp needs this (360 × 630): its shelf cards have no 84 dp gap for the floating bar to sit in.
5. End-of-list frames start at the bottom and back up until nothing is cut.

**Result (2026-11-06, new nav):** 96 of 96 frames composed with no clash. A few frames use a slightly scrolled crop, such as S30 populated and worst-case at 360 and S30 guest at 412.

**Checked by eye (again on 2026-11-06 after the nav ship):** I screenshotted each frame at its composed size and looked at all 96, on 12 contact sheets (screen × width × theme). Nothing is clipped, cut or overflowing, and no readable text sits under Scan or the nav. The only partly shown items are the intentional third-card peeks on the S30 shelves. PM then spotted hairline marks between the status bar and the app bar on the board's scrolled end-of-list frames (a 0.7× scale and fractional-scroll render gap above the sticky header). Fixed in `_shared/app.css`: `.app-bar` and `.app-top` paint a solid 4 dp extension upward in their own colour. I rechecked all 12 end-of-list frames on the board at 3× and they're clean.

## States delivered (S10, S12, S30 · light and dark · 360 and 412)

| State | S10 Library | S12 Document | S30 Explore |
|---|---|---|---|
| Populated | 8 documents, 3 folders | MTH 101 notes, 46 pages, **newest class first** (PM default) | Fresher shelf, For you, Popular this week, New |
| Empty | "Scan your first class." + Scan / Import PDF (05b s10-empty-library) | First document: 1 page, 1 sheet, "Add pages after every class" card above the pages (05b micro t1-pages-added) | "Nobody from your courses has shared yet. Be the first." + Scan / Import (05b s31-no-results), then Popular this week |
| Guest | Backup offer (05b micro s05-reason-backup), no sync states, outline Me | No sync state; Publish and Send go to sign-in | Finish-your-picks card (05b s30-finish-picks) |
| Loading | Skeleton chips and piles at their real size | Skeleton pile, count and page grid | Skeleton shelves |
| Offline | Neutral banner "Offline: your documents and downloads still work." The newest document shows "Waiting to back up" | Same banner. Send is disabled ("Sending needs a connection." in its label). Publish still queues | Banner, search disabled, "Connect to the internet to search Explore." (05b s30-offline) |
| Error | Error banner "3 documents didn't back up." (counts the real failures) + Retry, and the rows show "Backup failed · Retry" | Error banner "Backup failed. Your pages are safe on this phone." + Retry | "Explore didn't load." / "Check your connection, then try again." + Retry |
| Worst case | 300-page Yoruba title, 212-page title, Chinese, Arabic (right-to-left) and Hindi titles, "Q", a long folder name, 99,999 | 300 pages / 86 classes, live, helped 99,999, backup failed | 40-character handle, long university names, counts of 0, 1 and 99,999, non-Latin titles |

## Other changes in this pass

**S12**
- Newest class first, so pages added after a class land on top. Page numbers stay in reading order.
- The first-document card moved above the pages.
- "since 15 Sep" no longer breaks across lines.

**S30**
- The Fresher shelf lost its pink band. That pink is `highlight-new` and means "new pages" on S12, as the inspector noted.
- The shelf is now marked only by its art and its line.

**App bar**
- The small title now appears only once the large title (or the S12 document title) has scrolled fully under the header, so there are never two titles at once and never an empty bar.

## New copy (please add to the voice deck)

**Library**

| Copy | Where |
|---|---|
| "Shared" | Tab label for Shared with me |
| "{N} documents didn't back up." | S10 error banner |
| "Backup failed. Your pages are safe on this phone." | S12 error banner |

**Explore**

| Copy | Where |
|---|---|
| "Nobody from your courses has shared yet. Be the first." | S30 empty, adapted from S31 "Nobody has shared this yet. Be the first." |
| "Explore didn't load." / "Check your connection, then try again." | S30 error |

**Unchanged.** Earlier new copy still stands: "Updated {time}", "Waiting to back up", "Backup failed · Retry", "Back up your documents" / "Back up", "Add pages after every class" and its body, "{N} classes since {date}", "100-level courses, shared by students", "Course code or topic" and "See all".

**Review-only notes.** "X isn't in this slice yet" is review-only copy, not product copy.

## Token and component requests (`03_Brand_Identity/shared/TOKEN-REQUESTS.md`)

**New**
- A fixed-tabs variant.
- A shelf card width rule (a third-card peek at any width).
- A wrapping chip group.

**Updated**
- "Stack depth" is now needed, since A was picked.
- The B and C-only requests are withdrawn: class row, course code label and dense page-grid columns.

**Still open**
- Emoji font face.
- Page-art palette.
- The inspector's rows.

## Unresolved

1. ~~The nav and Scan swap~~: done 2026-11-06 (E1 + G1 + M1 + Phosphor). Open: the Flutter `NavigationBar` / `PlixScanButton` and `.px-nav` / `.px-fab` in the DS CSS still show the old labelled design; the DS owner should port the capsule.
2. The handle maximum length is still open (suggested: 24).
3. The inspector's open items for A:
   - **S10 density.** The PM kept two per row.
   - **Send is an icon only** on S12.
   - **Paper brightness in dark mode.**
4. Retry and other actions show the review-only note. Real flows come in the prototype step.

## Purple audit (DS v0.2.1 Orchid budget, 2026-11-05)
- Paper art and pile sheets use `--plix-grey-*`; sheet edge is `--plix-line-strong` (`_shared/app.css`, `_shared/pile.css`).
- 05b art shows without its Orchid backing sheet. The 05b files are untouched: `P.art()` fetches the SVG, drops the first-layer sheet (inset 8, radius 22) and shows it as a blob image (`P.untile`, awaited by `fitFrame`). Micro art has no sheet and passes through.
- Prompt cards use micro-tier art (64 dp) with no sheet: S10 backup `s05-reason-backup` (same line as s10-backup-offer), S12 first document `t1-pages-added`, S30 `s30-finish-picks`. Card ground is the DS grey; only the text action is Orchid.
- Fresher shelf head shows `s30-fresher-shelf` without its sheet at its own 2:1 shape (80 dp wide).
- S12 Publish tonal → outlined. S10 and S30 empty-state Scan → outlined, so Scan (FAB) stays the one Orchid action.
- Orchid left (after the 2026-11-06 nav, Scan is white with an ink glyph): active nav glyph, Library tab underline, badges, text actions and "See all" links. Tag chips keep Tag colours; status colours (error banner, Backup failed, Live) are status, not Orchid. Nav and Scan untouched.

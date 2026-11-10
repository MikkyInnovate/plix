# Phase 06 · Slice 3 · Leaderboard, Me and the web pages: hand-off

**Agent:** UI Design Agent (slice 3) · **Date:** 2026-11-06 · **Direction:** A "The pile" (approved) · **Status:** every screen and state in the slice is designed and checked by eye. The inspector's review (`../UI_Review-slice-3.md`: 0 blockers, 15 major, 27 minor) has been worked through: 14 major and 27 minor are fixed. #15 (Plix Sans Yoruba tone marks) is a font fix the PM tracks separately. Ready for the PM. A01–A04 are out of scope.

## Review page

**Board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/index-slice-3.html

- **App:** 10 screens in two groups (Leaderboard, Me), **60 states**, each shown as 4 static frames (360 light, 360 dark, 412 light, 412 dark). That's **240 frames**. Each one is composed by the approved `fitFrame` and then refined by the slice-3 `refineFit` (see Decisions, item 10). Results: 0 clashes, 0 fallbacks, 0 console errors, no sideways scroll.
- **Web:** 4 pages, **13 states**, each at 375, 768 and 1280 in light plus 375 in dark. That's **52 frames**, built as responsive pages (not phone frames) inside the CR-23 web shell.
- **Checks run after the review fixes:**
  - All 240 app frames and all 52 web frames re-shot and checked by eye.
  - Playwright on the board and all 14 pages at 390 and 1440: 0 errors, no sideways scroll.
  - DS lint: 17 hand-written files clean (the two built CSS bundles are covered by merge request 6).

## Files (all new; no core file edited)

| Screen | Folder (`index.html`) | States (`?v=` / `?state=` / `?data=`) |
|---|---|---|
| S50 Top contributors | `S50-top-contributors/` | populated · `v=alltime` · `v=top10` · `v=unranked` · guest · empty · loading · offline · error · worst · `scroll=end` |
| S51 How points work | `S51-how-points-work/` | default · end (moderation reasons; `?at=reasons` jumps there) · `fs=130` |
| T3 Helped 5 students (tier 3) | `T3-helped/` | moment · `v=blep` · `v=push` · `v=share` · worst |
| T4 Top 10 this month (tier 4) | `T4-top10/` | full screen · `v=push` · `v=share` · worst |
| S60 Me | `S60-me/` | member · guest · empty · offline (waiting to publish) · `v=dot` · `v=menu` · `v=private` · `v=admin` · loading · error · worst · end |
| S61 Public profile | `S61-public-profile/` | default · empty · loading · offline · error · worst |
| S62 Settings | `S62-settings/` | member · guest · worst (all earned) · end · `fs=130` |
| S62-icon Launcher note / how to earn | `S62-icon-launcher-earn/` | `v=launcher` · `v=earn&icon=<k>` (+ guest) · `v=changed` |
| ICON Earned an app icon | `ICON-earned-icon/` | moment · `v=two` · `v=push` |
| S63 Delete account | `S63-delete-account/` | `v=choose` · `v=mismatch` · `v=confirm` · `v=deleting` · offline · error · `v=deleted` |
| W01 Share preview `/r/<slug>` | `W01-share-preview/` | default · `data=worst` · `state=unavailable` |
| W02 Takedown | `W02-takedown/` | form · `state=error` · `state=sending` · `state=received` |
| W03 Account deletion | `W03-account-deletion/` | sign in · `state=error` · `state=confirm` · `state=deleting` · `state=deleted` |
| 404 | `W-404/` | not found |

Every page also takes `theme=dark`. The app pages take `data=demo|worst|one`, `state=guest`, `scroll=end` and `s3focus=<selector>` (board framing).

**Shared code for this slice:** `_shared/slice-3/`
- `s3.js` (`S3.mount`) wraps `P.mount`:
  - It swaps in the right nav tab (Leaderboard or Me, with the Tag avatar), adds the dock and the Me dot, draws overlays and pushes at body level, and routes between slice screens.
  - It holds the builders: rows, chips (including Private), stats, sheets and buttons.
  - It holds `S3.slotArt` and `sizeSlots` (live Tag on 05b `-slot` art, see Decisions, item 11).
  - It runs `refineFit` after the core fit.
  - `pts(n)` gives "1 pt" and "2 pts". Counts pluralise through `P.pl` everywhere.
- `s3.css` holds the slice compositions: compact title, podium, slim dock and pinned row, profile, publication rows and row menu, icon tiles (default row + 3 + 3), moment and huge-moment layouts, slot chips, sheets and the S63 form.
- `s60.js` and `s62.js` render S60 and S62. They're shared because T3, ICON, T4 push and S62-icon draw over the real screen.
- `data-s3.js` holds the demo leaderboard, Me, profile and running totals in the `demo · worst · one` sets.
  - All handles and numbers are made up.
  - The worst set uses 40-character, Yoruba, Arabic and Chinese handles, 99,999 counts and all seven statuses.
- `icons-s3.js` adds 26 stock Phosphor 2.1.1 glyphs (Regular + Fill; `lock` is new for Private / Make private). It never overrides an existing key.
- `web/`:
  - `build-web-css.mjs` tree-shakes `tokens.css` + `components.css` down to the classes and variables the pages use, then appends `web-s3.css`. It outputs `web.css` (38 KB, for W02, W03 and the 404) and `web-w01.css` (28 KB).
  - `fonts/` holds Latin subsets of Plix Sans Regular, SemiBold and Bold (woff2, about 21 KB each), with the OFL.
  - `web.js` handles the theme param and the logo swap.

**W01 weight:** re-measured after the fixes. The default page loads **81.3 KB** uncompressed in total: HTML, CSS, two font weights, the logo and the official Play badge. The unavailable state is 83.6 KB. Both are under 100 KB before gzip.

## Decisions taken in this slice (small, PM-level; reversible)

1. **S50 header (review #1, PM call).**
   - The page title is a compact large title that steps down on scroll, iOS-style.
   - The rule line moved out of the header. An ⓘ "How points work" button in the title bar opens S51, which leads with "You earn a point when 5 people open something you shared."
   - The podium dropped the university (each profile has it).
   - Result: **5 rank rows at 360** in the default state, 3 in the worst case, never 0. Nothing is cut at 412.
2. **The slim dock.**
   - Your row on S50 is a 48 dp one-line row ("You · #142 · 7 pts" + chevron, opens Me) on a white dock just above the floating nav.
   - The dock is hidden when you're in the top 10 (your row is already in the list, marked grey with no white block), and while loading, on error and on an empty month.
   - S51, S60, S61 and S62 keep an empty band of the same height, so long lists never end under the nav.
3. **"Nothing gamey" leaderboard.**
   - The podium is three equal columns on one baseline: #1 is a size larger, with no medals, steps or crowns.
   - Reading and focus order is #1, #2, #3 (the DOM order). The 2-1-3 look is CSS only.
   - Each row reads "Thank you, @x" with "Thank you," muted. Orchid appears only on the selected period, the top-3 rank numbers, the word "You" and links.
4. **Your row is grey, not Orchid.** The DS token `rank-row-you-pinned-bg` is surface-container-low, so only the word "You" is Orchid.
5. **Guest and unranked S50.**
   - Guests get one line where your row would be: "Share your notes to join the thank-you wall." + Go to Library (PRD: S50 guest goes to Library).
   - Unranked members get the same invite as a tappable row. It never scolds.
6. **S60 statuses (review #4).**
   - **Private** is its own status, distinct from Hidden: a lock chip and "Out of Explore. The people it helped still count."
   - Hidden reads "Hidden until we review the reports."
   - Live rows have a ⋯ menu with Make private (`v=menu`). Making a resource private shows a snackbar with Undo (`v=private`).
   - **See why** is a real link on Needs a fix and Removed rows. It opens S51 at the moderation reasons.
   - The status-change dot sits on the row's thumbnail as well as the Me tab.
   - The guest button is "Sign in with Google", as in the PRD.
7. **S62 app icons.**
   - The default Plix icon sits on its own row ("Current" with a tick). Then come "Earned icons" (or "Icons members earn" for guests) as a 3 + 3 grid.
   - Not-yet tiles show progress and open a how-to-earn sheet. Never a lock, never "unlock".
   - Every notification switch is on by default (FR-NOT-03).
8. **S63:** the field has no placeholder. The label says "Type DELETE to confirm", so nothing looks already typed (review #4).
9. **T3 / T4 copy and layout.**
   - T3 cuts long resource titles at a word (36 characters), so the moment stays a line.
   - In T4, the facts read helped, then points, then rank.
   - In T4, the headline steps down a size for handles over 14 characters.
10. **`refineFit` (slice-3 board framing).**
    - It runs after the core `fitFrame`. Rows, avatars, tiles, buttons, chips, art and skeletons are kept whole or pushed fully out of view, and a section heading never sits alone at the bottom.
    - It allows for the gesture band, the dock and a visible snackbar.
    - `scroll=end` frames the true end of a page. `s3focus=<selector>` frames a given row (S60 offline, dot, menu and private).
    - The board reads `window.__s3Fit`.
11. **Art with the live Tag (review #5).**
    - Every piece that had @tolu baked in now uses its 05b `-slot` version, with the signed-in user's live Tag chip placed and sized from `05b_Illustration/svg/slots.json`. The pieces are `t3-helped-slot`, the `t3-card-*-slot` and `t4-card-*-slot` cards, `t4-rank-hero`, `s60-empty-publications-slot`, `s61-empty-slot` and `s62-icon-slot`.
    - On share cards, a short handle scales up to 45 % of the card width, capped by the slot's max width.
12. **S61 empty** shows a made-up member (@ugo) with no mark and no rank. The offline banner on the empty state was dropped, because the empty line already says it.
13. **Web.**
    - W01 uses a semibold title and a split, smaller CSS bundle to stay under 100 KB.
    - W02's error summary is a list of links to the fields that need a fix.
    - W02 received and W03 deleted have a way back ("Back to Plix", Play badge).
    - The skip link has a focus ring. "Not you?" has a 48 dp hit area.
    - W02 and W03 are task pages without "Get the app" in the header.
    - W03's Google button is an outlined placeholder. Production uses the Google Identity Services button.

## New copy (please add to the voice deck)

Taken from the deck verbatim: "Be first this month.", "You never need an account to explore or download.", "Your notes helped people when it mattered.", "This resource is no longer available.", the launcher note and the S63 lines.

New or adapted copy:

| Copy | Where |
|---|---|
| "How points work" (ⓘ) · "See all time" · "Loading more" · "Offline · showing the list from 9:15" · "You · #142 · 7 pts" | S50 |
| "Share your notes to join the thank-you wall." · "Go to Library" | S50 guest and unranked |
| "The leaderboard didn't load." / "This profile didn't load." / "Your publications didn't load." + "Check your connection, then try again." | S50, S61, S60 errors |
| "You earn a point when 5 people open something you shared." · the 3 steps and the 5 fair-play rules (e.g. "Each person counts once", "Copies don't earn points", "Making it private keeps the point") | S51 |
| "Why something needs a fix or is removed" + Needs a fix: "Details are missing or wrong", "Pages are hard to read"; Removed: "Copyright, or it's being sold", "Personal information", "Unsafe or offensive", "Duplicate or spam"; "A removed resource loses its point." (FR-MOD-02) | S51 reasons |
| "You earned the Blep icon." (added line) · "Use it" | T3 v=blep |
| "Share a card" · "Your Tag and the number, nothing else." · "Story 9:16" · "Post 4:5" | T3/T4 share sheet |
| "Publishes when you're back online." · "Usually within 24 h." · "Add the course code, then publish again." · "See why" · "Private" · "Out of Explore. The people it helped still count." · "Hidden until we review the reports." · "Make private" · "It's private now. The people it helped still count." + Undo · "Sign in with Google" | S60 |
| "Your launcher may take a moment to show the new icon." · "Earned icons" / "Icons members earn" · "Plix never sends reminders." · "App icon changed to Blep" | S62 |
| "Earn the {icon} icon" + the per-total explanations · "Members earn icons. Sign in to start counting." | S62-icon earn |
| "Type DELETE in capital letters." · "Deleting needs a connection." · "We couldn't delete your account. Nothing has changed. Try again." | S63 |
| "Free. No account needed to download." · "Plenty of other notes are free on Plix. No account needed." | W01 |
| The W02 lede, the field helpers and errors, "2 fields need a fix", "Request received." + "We'll review it within 48 hours and reply to the email you gave." (FR-MOD-05), "Back to Plix". The good-faith declaration is marked **draft, waiting on legal review** (review #35, tracked). | W02 |
| The W03 lede, "Sign-in didn't finish. Nothing has changed. Try again." and "Private files are cleared within 24 h." (AC-ONB-09) | W03 |
| "We can't find that page." + "Check the link, or find notes from students in the Plix app." (draft) | 404 |

## Token and component requests (for `03_Brand_Identity/shared/TOKEN-REQUESTS.md`; not edited here, it's shared)

- **Podium** (S50 top 3), the **compact large title** that steps down on scroll, and the **slim pinned-row dock** above the floating nav.
- **Publication row:** page thumb (with status dot), size and pages, status chip (including Private), a reason line with an optional See why link, and a ⋯ menu (S60).
- **Slot art:** a 05b `-slot` SVG with the live Tag chip, placed from `slots.json` (centre, height and max width as percentages), with the share-card scale-up.
- **Huge moment layout** (T4): art with a live-Tag slot, a display headline, a facts line and actions, plus a long-handle step-down.
- **Share-card picker** (radio cards in a sheet).

## Merge requests (for whoever owns `_shared/`)

1. **Icons:** fold `_shared/slice-3/icons-s3.js` (26 Phosphor glyphs, Regular + Fill, now including `lock`) into `_shared/icons.js`.
2. **`app.js mount()`:**
   - Accept `rank` and `me` as the active tab. Today only Library and Explore light up, so slice 3 swaps the bar in `S3.mount`.
   - Add the slice-3 folders to `FOLDERS` so `P.go()` reaches them.
3. **`nav.js`:** add a Me dot option (a publication status change puts a dot on the Tag; slice 3 draws `.s3-medot`). **`app.css`/fitFrame:** adopt the dock, a static row between the scroll and the nav, so pinned content never clashes.
4. **fitFrame:** fold the `refineFit` rules from `s3.js` into the core `fitFrame`:
   - keep rows, tiles, buttons, chips and art whole;
   - keep headings with their first row;
   - allow for the snackbar and the gesture band;
   - support `scroll=end` and a focus selector.
   Then every slice gets frames that don't cut mid-row.
5. **`nav.css`:** the 99+ count badge on a nav tab sits too high and crops at the top. Slice 3 sets `.pn-tab .pn-badge { top: var(--space-2) }` in `s3.css`.
6. **`app.css`:** `.px-iconbtn.px-sl { position: relative; }` overrides absolutely placed icon buttons. T4's close button is re-pinned in `s3.css`, which is the same issue as slice 2 #3.
7. **Lint:** skip the two built bundles `_shared/slice-3/web/web.css` and `web-w01.css`, or honour a generated marker. They're tree-shaken copies of `tokens.css` and `components.css` made by `build-web-css.mjs`, so they carry the token hex values and `@font-face`. Every hand-written slice-3 file lints clean.

## Open questions for Mikky (only this needs you)

1. **Your row on the leaderboard:** it's a slim grey row with only "You" in Orchid (the DS token), pinned on a white dock above the nav and hidden when you're in the top 10. Keep it, or tint the whole row Orchid as the brief first said?

## Not done / unresolved

- **Review #15 (Plix Sans Yoruba tone marks):** a font fix, tracked by the PM. It isn't fixed here.
- **Review #35:** the W02 good-faith declaration is still draft legal text, marked as such and waiting on legal review.
- **Review #38:** W03's Google button stays an outlined placeholder by design. Production uses the Google Identity Services button.
- **Prototype wiring:** buttons route between slice-3 screens. Flows into other slices (S05, S10, S20, S40, S42) show the review-only note.
- **W01:** the Play link uses a `PLIX_APP_ID` placeholder, and the OG image points at the 09.01 asset path.
- **Not touched** (parallel-wave rule): `README.md`, `../TRACKER.md`, the hub and the PM files.

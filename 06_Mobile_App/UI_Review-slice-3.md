# UI review: Phase 06 Slice 3 (Leaderboard, Me, web pages)

**Inspector:** independent (did not build it) · **Date:** 2026-11-06 · **Board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/index-slice-3.html

**How it was checked**
- All 284 frames (232 app, 52 web) were rendered at the board's fitted size and checked by eye. Frame IDs (`f0`–`f283`) follow the board's order.
- Crops at 1.5–3× were used where something looked off.
- Automated checks: console errors, sideways overflow, text overflow, sub-48 dp targets, Orchid usage per element, contrast of key text, and a Tab-order walk on W01–W03, 404, S50 and S63.
- Each screen was checked against the PRD (Feature_Specifications v0.6, Product_Requirements, Acceptance_Criteria), `App_Architecture.md` and the Slice 0 board.

**Totals:** 0 blocker · 15 major · 27 minor.

## Issues

| # | Frame / screen | Issue | Severity | Fix |
|---|---|---|---|---|
| 1 | S50 worst case, 412 (f38, f39); 360 (f36, f37) | **A row is cut by the dock.** At 412, row #6 "Thank you, @李小龙_学习笔" shows its title, but its avatar, rank and points are hidden under the dock hairline, so it reads as a broken row. At 360, no list row is visible at all, and a coral avatar sliver pokes above the dock. | major | Have fitFrame treat the dock like `[data-fab]`: count `.px-rank` rows and `.px-avatar` as whole-or-hidden. Then re-frame. |
| 2 | S50 at 360, every populated state (f0, f4, f8, f12, f16, f28) | **Too little list on a small phone.** The empty 64 dp app bar, large title, podium, dock card and nav leave only 2 rank rows (1 for guests, f16) and 0 in the worst case. The leaderboard is mostly chrome. | major | Use the compact app-bar title, as S30 Explore does in Slice 0, instead of a large title under an empty bar. Trim the podium padding (`space-10`/`space-8` → `space-6`/`space-5`). Make the guest dock a single-line row: 40 dp art, title and a text button inline. |
| 3 | S50 `v=top10`, 412 (f10, f11) | **White block on the grey row.** The in-list You row (#7) has a white block about 96 dp wide over its left side. The grey only starts after the avatar. Cause: the inset-hairline trick (`.s3-group > li + li > .px-rank` box-shadow with an x offset in `list-row-bg`) paints over `rank-row-you-pinned-bg`. The pressed state layer will show the same band on every row. | major | Draw the inset divider with a positioned `::before` (left = inset, height = hairline) instead of an offset inset box-shadow. Or exclude `.s3-inlist-you`. |
| 4 | S50 worst case (f36–f39) | **"1 pts".** Row #4 @x reads "1 pts". `S3.pts()` never makes the unit singular. | major | `pts = (n) => \`${num(n)} ${n === 1 ? 'pt' : 'pts'}\`` in `s3.js:22`. |
| 5 | S50 podium (all states) | **Reading and focus order starts at #2.** The DOM order is #2 → #1 → #3 (`podium()` renders `list[1], list[0], list[2]`). The Tab walk confirms it, and TalkBack will read "Rank 2" first. | major | Put the DOM in 1, 2, 3 order and place them visually with `grid-column` (or `order`). |
| 6 | S51 at 1.3× text, 360 (f52, f53); S51 end, 360 (f48) | **Content under the nav.** At 1.3×, the step "3" circle is cut by the capsule and "That's 1 point. Each resource" sits on the capsule's top edge. On the end frame, the last paragraph ends about 4 dp above the capsule. The "empty dock" doesn't reserve the clear band on S51. | major | S51 is a pushed list: give it the standard 100 dp list-bottom pad (`.app-pad` / `--plix-nav-capsule-list-bottom-pad`). Re-frame the 1.3× state. |
| 7 | S51 (all) | **Missing content (PRD).** Feature_Specifications v0.6 says S51 also holds "the short list of moderation reasons that 'See why' links to". It isn't there. | major | Add a "Why something gets removed" section (the list S60's "See why" deep-links to), using copy from the voice deck. |
| 8 | S60 statuses (f124–f127 and all S60) | **Missing state (PRD).** S60's statuses should include **Private** (In review, Live, Needs a fix, Removed, Private, Waiting to publish). The worst case shows "Hidden" instead. No frame shows "Make private" on a live row (it exists only in the ⋯ menu, not drawn) or its result. | major | Add a Private status (needs a `px-status--private` and a token request if it's missing). Add a `v=private` state: a row marked Private, plus the snackbar "It's private now. The people it helped still count." Show the ⋯ menu open once. |
| 9 | S60 Removed row (worst case, f126, f127) | **"See why" looks like a link but isn't one.** It's an Orchid `<span class="s3-link">`: not focusable, not tappable, no target. | major | Make it a text button or link to the S51 reasons with a 48 dp hit area (`s60.js` `reason()`). |
| 10 | S60 offline, 360 (f104, f105) | **The state's point is hidden.** The "Waiting to publish" row sits on top of the nav, and its line "Publishes when you're back online." is hidden, so at 360 you can't read what the frame is meant to show. | major | Frame it scrolled so the waiting row and its reason sit clear of the nav, or put the waiting row first with a shorter header. |
| 11 | S60 end of the page, 412 (f130, f131) | **Not at the end.** fitFrame backed off to scroll 175, so the last row ("University") sits under the nav. The frame doesn't show the end it's named for, and suggests the page can't be scrolled clear. | major | Re-frame at the true scroll end. Check that `.app-pad` gives 100 dp below Interests. |
| 12 | T3 worst case, 360 (f72, f73) | **The moment card covers the nav.** Its bottom covers the capsule's icons. The resource title runs to 6 headline lines. | major | Clamp the resource title inside the headline to 2 lines (or use the short course code, "Your BCH 101 notes…"). Cap the card at the area above the nav with a 16 dp gap. |
| 13 | T3 moment (f56–f63), T3 and T4 share sheets (f68–f71, f84–f87), S60 empty (f100–f103) | **Wrong person's handle.** The art bakes in **@tolu**, but the screens belong to @ifeoma. A celebration showing someone else's handle as yours breaks trust. Already open as handoff Q2 and art requests. | major | 05b no-handle versions with a live-Tag slot (as #98 `t4-rank-hero` already has). Until then, label these frames "template art" on the board. |
| 14 | S63 Choose (f204–f207) | **The placeholder looks typed.** The placeholder "DELETE" is ink-muted at 6.69:1, so the empty field reads as already filled. Choose and Ready (f212) look almost the same, and people will wonder why Delete is off. | major | Drop the placeholder. The label already says "Type DELETE to confirm". If a hint is wanted, use the field helper. |
| 15 | S60, S61 worst case (f124–f127, f152–f155); W01 worst case (f236–f239) | **Plix Sans misplaces Yoruba tone marks.** At 3× render: the grave on "Ẹ̀" is missing, and the acutes and graves on "kọ́", "ọ̀sẹ̀" and "àtijọ́" float to the right of their letters. These are core strings for a Nigerian audience. (Owner: DS font, not slice-3 code.) | major | Font owner: add GPOS mark/mkmk anchors for U+0300/U+0301 over U+0323 combinations (Ẹ Ọ Ṣ ẹ ọ ṣ), or ship precomposed fallbacks. Web: make sure the Latin subset keeps U+0300–036F and U+1EB8–1ECD. Add a Yoruba line to the docs Stress test page. |
| 16 | T3, T4 and ICON push (f64–f67, f80–f83, f200–f203) | **Stray marks above the push.** The heads-up card overlaps the status bar, leaving the top halves of "9:30" and the status icons peeking above it. | minor | `.s3-push { top: calc(status-bar height + space-4) }`, or hide the status bar under the push. |
| 17 | S50 at 360 (f0, f1, f12, f13); S51 at 412 (f46, f47); S60 loading at 360 (f116); S60 member at 360 (f92) | **Slivers at the dock and nav edge.** The top of the next avatar, an icon or a chevron peeks above the dock hairline or capsule, and thumbnails are cut by the capsule. Text is whole, so fitFrame passed them. | minor | Add `.px-avatar, .px-row__lead, .px-set svg` to fitFrame's whole-or-hidden set for slice 3. Or end frames on a row boundary. |
| 18 | S50 `v=top10`, 412 (f10, f11) | **The You row repeats itself.** The in-list You row shows "#7" twice and "14 pts" twice (rank column, title, trailing). The pinned row then repeats it directly underneath. | minor | In-list row: the word "You" plus meta, with rank and points shown once. Hide the pinned row while the in-list row is on screen. |
| 19 | S50 unranked (f12–f15) | **No sign the row is tappable.** The pinned invite row goes to Library, but there's no chevron or action. | minor | Add a trailing text button or a chevron. |
| 20 | S50 guest (f16–f19) | **Button label doesn't match where it goes.** "Share notes" goes to Library. App_Architecture says "Go to Library". | minor | "Go to Library", or route Share notes to the publish flow. |
| 21 | S50 end of the list (f40–f43) | **No rule for the rest of the list.** The list ends at #14 while you're #142. Nothing says how it continues. | minor | Specify paging (load more on scroll, plus a skeleton row) and show it in one frame. |
| 22 | S60 Me dot (f108–f111) | **The dot looks detached.** The inline Orchid dot is centred on a 2-line title and indents the whole title. | minor | Align the dot with the first line (`align-self: start`, offset to cap height), or move it to the thumbnail's corner. |
| 23 | S60 guest (f96–f99) | **Button copy differs from the PRD.** The PRD says "[Sign in with Google]"; the frames say "Sign in". | minor | Use the PRD label. |
| 24 | S60 Needs a fix (f108, f126) | **Missing link.** PRD: "Removed and Needs a fix rows have See why". The Needs-a-fix row only has Fix. | minor | Add "See why" next to the reason line. |
| 25 | S60 end of the page, 360 (f128, f129) | **Orphan labels.** The stat labels "Rank · Points · Students helped" sit under the app bar with their numbers scrolled away. | minor | Re-frame at a row boundary. |
| 26 | T3 and ICON moments at 360 (f56, f60, f192) | **Card too close to the nav.** The card sits about 8 dp above the capsule, and the underlying row text is cut by the card edge. | minor | Centre the card in the space above the nav with at least 16 dp clear. |
| 27 | T3 Blep, dark, 360 (f61) | **Stray mark.** A page thumbnail peeks at the card's bottom-left corner. | minor | Same fix as #26. |
| 28 | T4 (f76–f79, f88–f91) | **Fact order and a line break.** The facts read rank · pts · helped; the PRD says "students helped, then points". At 412 worst case the headline breaks "Thank / you,". | minor | Order: helped → pts (rank optional). Use a non-breaking space in "Thank you,". |
| 29 | S62 member (f156–f159) | **One switch is off.** "Earned icons" is off by default; FR-NOT-03 says all are on once permission is granted. | minor | Default it on. |
| 30 | S62 app icon grid (f156–f175) | **An orphan tile.** 7 tiles in 3 columns leave Aww alone on a third row. | minor | Give Plix (default) its own row with the 6 earned icons as 3 + 3, or use a 4-column grid at 412. |
| 31 | S63 and W03 Deleting (f216–f219, f272–f275) | **Spinner barely visible.** The spinner is Orchid on the red danger button, so it's nearly invisible, and Orchid in a destructive context. | minor | `.px-btn--danger .px-spinner { color: currentColor }` (on-error). |
| 32 | S63 vs W03 | **Quote marks differ.** S63 uses straight quotes ("Deleted user"); W03 uses curly ones (“Deleted user”). | minor | Use curly quotes everywhere. |
| 33 | S61 empty (f136–f139) | **Demo data contradicts itself.** The empty profile is @ade, who is #1 with 42 pts on S50 and the default S61. | minor | Use another handle. |
| 34 | W02 error state (f248–f251) | **Error summary and focus.** The summary "2 fields need a fix." isn't linked to the fields, and a focused error field looks the same as an unfocused one. | minor | Make the summary a list of in-page links. Add the focus ring outside the error border. |
| 35 | W02 (all) | **Draft text on the page.** "Draft wording, waiting on legal review." is printed on the page. | minor | Fine for review. Remove before deploy and track it in the HANDOFF. |
| 36 | W01–W03, 404 | **Skip link uses the browser's ring.** It uses the default 1 px blue outline, not the DS focus ring. | minor | `.w-skip:focus-visible` with the DS `--plix-focus` ring. |
| 37 | W03 confirm (f268–f271); S50 rule line | **Small targets.** "Not you?" is 60 × 20 and "How points work" is 114 × 24. | minor | Pad both to a 48 dp hit area (`display: inline-block; padding-block`). |
| 38 | W03 sign in (f260–f267) | **Not Google's button.** "Continue with Google" uses an Orchid Phosphor glyph, which isn't Google-compliant. The handoff already notes it's a placeholder. | minor | Keep it in review. Production uses the GIS button. |
| 39 | W02 received, W03 deleted (f256–f259, f276–f279) | **Dead end.** No next step. | minor | Add a quiet "Back to Plix" link, or the Play badge on W03 deleted. |
| 40 | W01 at 768 and 1280 (f233, f234) | **Undersized on wide screens.** The title is titleMedium at 768+, and the page reads small and empty on desktop. | minor | Step the title up to headlineSmall at ≥ 768. |
| 41 | Nav `99+` badge (f36, f38) | **Badge breaks the capsule edge.** The pill pokes above the capsule's top edge. (Owner: core `nav.css`.) | minor | Merge request to core: clamp the badge's top offset for the wider 99+ pill. |
| 42 | S50 and S61 offline (f28–f31, f144–f147) | **Generic offline copy.** The banner says "your documents and downloads still work", which doesn't describe this screen. | minor | On S50, fold it into the "Updated 9:15" line ("Offline · showing the list from 9:15"). |

## What held up

- **Board:** 284 frames, 0 console errors, 0 failed requests, no sideways scroll, and no fitFrame clash.
- **Lint:** clean on all slice-3 files.
- **Orchid budget kept.** Orchid only appears on:
  - the selected period
  - the top-3 numbers and the word "You"
  - links and text buttons
  - nav active, badges and the Me dot
  - selected icon tiles and share cards
  - earn progress
  - the celebration art

  The pinned You row is a grey card with only "You" in Orchid, as the PM confirmed. You is Orchid 600 on grey at 6.01:1, and 8.32:1 in dark.
- **Nothing gamey in the chrome:** no medals, steps, crowns, deltas or metal colours, and every row says "Thank you".
- **Phosphor only:**
  - `icons-s3.js` holds stock Phosphor 2.1.1.
  - The Google mark is Phosphor `google-logo`.
  - The contributor mark is 05b art, not an icon.
- **Contrast:** every measured text pair is at least 6.3:1 in both themes.
- **Focus rings** show on every web control, including radios and checkboxes (the DS ring on the box) and fields (`focus-within`). All 48 dp targets pass except #37.
- **Copy matches the PRD and voice deck** for S50 (pinned row, empty month, guest line), T3, T4, ICON (including the no-emoji push), S62 guest rows (AC-PRF-02b), S63 and W01's unavailable line.
- **Earned icons** never show a lock or "unlock".
- **Long handles** wrap and never truncate. The T4 long-handle step-down works.

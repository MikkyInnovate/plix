# Phase 06 · Slice 4 · Admin and the ways in: hand-off

**Agent:** UI Design Agent (slice 4) · **Date:** 2026-11-06 (demo "today" is Thu 5 Nov 2026) · **Direction:** A "The pile" (approved) · **Status:** every screen and state is designed and checked by eye, and all 21 findings in `../UI_Review-slice-4.md` are fixed (decisions 17–21 and the PM's three calls). Ready for the PM. This is the last slice of Phase 06 screens.

## Review page

**Board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/index-slice-4.html

- **Admin:** A00 (new, see Decisions 1), the Review row on Me and A01–A04, **64 states**. **Ways in:** E-push, E-scan, E-sharein, **8 states**. Each state is 4 frames (360 light, 360 dark, 412 light, 412 dark): **288 frames**, composed by the core `fitFrame` in `'whole'` mode (through `S3.mount`).
- **Journeys (28 steps: 20 frames and 8 grey system tiles):** Into review (S60 → A00 → A01 → Reject → Sent back), E-scan, E-sharein, E-link (installed), E-referrer (not installed, then first launch), plus **7 push → landing pairs** (14 frames).
- **Checks:** every frame rendered on its own at its board size and checked by eye; Playwright on the board (322 iframes) at 390 and 1440: 0 page errors, 0 console errors, no sideways scroll; `lint.mjs` clean on every slice-4 HTML and CSS file (the lint doesn't read `.js`; the JS copy was grepped for banned words by hand).

## Files (all new; no core or other-slice file edited)

| Screen | Folder (`index.html`) | States (`?v=` / `?tab=` / `?state=` / `?data=` / `?k=`) |
|---|---|---|
| A00 Review (admin home) | `A00-review/` | default · `state=empty` (all clear) · `v=soon` (takedown at 5 h) · offline · loading · error · worst (overdue) |
| The Review row on Me | `A00-review/from-me.html` | `scroll=end` (31 h left: the count) · `due=soon` (warning chip) · `data=worst` (error chip). S60's shell, unchanged; this page swaps in the row |
| A01 Review queue | `A01-review-queue/` | queue · `v=approved` · `v=reject` (send back for a fix) · `v=reject-remove` (don't publish) · `v=rejected` · `v=edit` · empty · loading · error · offline · worst |
| A02 Reports and takedowns | `A02-reports-takedowns/` | Resources · `focus=r-a2g1` (the auto-hidden reports group) · `tab=people` · `v=hidden` (takedown met) · `v=restore` (dialog) · `v=restored` · `v=dismissed` · `v=remove` · `v=removed` · `v=uphold` (pause sending) · `v=paused` · empty · loading · error · offline · worst · `tab=people&data=worst` |
| A03 Points audit | `A03-points-audit/` | this month (Needs a look first) · `v=alltime` · `v=person` (+ `scroll=end`: Suspend publishing) · `v=reverse` · `v=reversed` · `v=suspend` · `v=suspended` (+ `scroll=end&snack=off`: Restore publishing) · empty · loading · error · offline · worst |
| A04 Catalogue | `A04-catalogue/` | Not listed · `tab=subjects` · `tab=unis` · `v=merge` · `v=merged` · `v=dismissed` · `v=add` · empty · loading · error · offline · worst |
| E-push | `E-push-notifications/` | files and status · `v=celebrate` · `v=batched` · worst · `k=send\|request\|live\|fix\|removed\|helped\|icon\|top10` (one push, expanded and pressed, for the landing pairs). Landings: `land-me.html?land=<publication>` (S60 with that row tinted and in view; `v=dot` for the fix push) `land-helped.html` (the T3 moment over Me) and `land-icon.html` (the earned-icon moment for Wink) |
| E-scan | `E-scan-shortcut/` | default · `v=first` · worst |
| E-sharein | `E-sharein-import/` | default |
| Board | `index-slice-4.html` | journeys, pairs, every state above |

E-link and E-referrer have no new folder: Plix draws nothing new there. Their journeys reuse S32, S30, S01 and W01 with grey tiles for WhatsApp and Google Play.

**Shared code:** `_shared/slice-4/`
- `land-s4.js`: one set of numbers for every push landing (#7 this month, 14 pts, 70 helped: 65 from CHM 101 lab notes, 5 from GST 111, which just reached 5; PHY 101 just live), so S60, T3, T4 and the icon moment agree.
- `s4.js` (`S4`): the audit line (`S4.audit`: who, when, the date), what's waiting (`S4.waiting`: item counts and the takedown clock, shared by A00 and the Review row), `?focus=<id>` (opens on an item, under the app bar and tabs), and `clipTop` (S60-based pages start on whole rows). `S4.admin()` wraps `S3.mount` (Me tab lit, pushed, Back) and holds a snackbar for review frames; builders for the admin item, chips, the takedown timer, the waiting chip, grey fact boxes, warning lines, sheets, dialogs, "What they see", the consequence list; the labelled system-UI ground and the notification card.
- `s4.css`: tokens only. Dense admin list, ledger, audit rows, sheets, the system-UI ground, notification cards, launcher-shortcut icon.
- `data-s4.js`: made-up queue, reports, sender reports, audit, ledger and catalogue in the `demo · worst · one` sets. Links use `example.org`.
- `icons-s4.js`: 10 stock Phosphor 2.1.1 glyphs, Regular + Fill (undo, merge, timer, restore, installs, chartBar, sealWarn, handTap, up, quotes). Adds only missing keys.

## Decisions taken in this slice (small, PM-level; reversible)

1. **A00 Review is a new surface.** App_Architecture routes S60's single Review row to A01–A04, so the four need a home: a pushed iOS Settings-style list, one row per screen with what is waiting, and a line that every action is logged with the admin's handle. It is not a PRD ID. **PM: add it to App_Architecture, or fold it into S60 as four rows.**
2. **Confirm and Undo rule for admin actions** (the PRD sets none). Reversible, low-cost actions are one tap with an Undo snackbar: Approve, Hide, Dismiss. Anything that costs someone something asks first: Reject (a sheet with the reason the publisher will read), Remove (a sheet with the reason and what it costs), Pause sending, Reverse a point, Suspend (dialogs, Cancel first, danger button). **Restoring a takedown-hidden resource asks too** (a dialog with a reason kept with the request), because it puts back what a rights holder asked us to take down. A04 Dismiss is one tap with Undo. These also get Undo afterwards; Restore sending and Restore publishing undo them later. Add and Merge are sheets, then Undo. Offline, every action is disabled and the banner says why.
3. **Reject has two outcomes**, matching the statuses publishers see: "Send back for a fix" (Needs a fix, with the specific fix) or "Don't publish" (the four S51 removal reasons). The sheet shows exactly what the publisher will read, built from the voice deck lines.
4. **Waiting time turns to warning past 24 h**, because the publisher was told "Usually within 24 h". The takedown timer is neutral, warning at 6 h or less, and error once overdue; always icon + words.
5. **A02 Remove spells out the cost before it happens:** the point, trusted status, and when it's the third upheld report, that publishing is suspended (FR-MOD-06; the same word as A03). Auto-hidden groups say "Hidden on its own after 3 reports from different members" (FR-MOD-03).
6. **A02 People:** the action is labelled **Pause sending** (the PRD's "Uphold: pause sending" in 2 words), with Restore sending afterwards. Only the reported copy opens (FR-SND-07); reporters are never named.
7. **A03 without a chart:** each rank row reads "42 pts · 1,204 openers" and "Members 71 % · installs 29 %"; a farm signature gets a warning line. The member view shows Members / Installs / Left out (the farm check), then the ledger. Reversing adds a −1 row and marks the original Reversed (append-only). "Students helped doesn't change" (PRD §15 #4, Mikky still to confirm).
8. **A04 Not listed rows** carry a plain graduation-cap glyph, never a Tag (no person is attached, AC-ONB-04b). Merge is the tonal action when there is a close match; Add when there isn't; every row also has Dismiss. A name flagged as junk ("Doesn't look like a university name": no close match and not a name, e.g. "x", "idk") gets Dismiss as the tonal action.
9. **Pushes: the sender's Tag is the large icon** on send and request pushes, and the earned icon on the ICON push. The small icon (`ic_stat_plix`, untouched) and the app name take Orchid 600 as the notification accent colour.
10. **System UI is honest.** The shade, launcher menu and share sheet sit on a grey ground with a label ("System UI, approximate" or "not drawn"); inside is only what Plix supplies. Journeys use grey tiles for WhatsApp, the share sheet, Google Play and the ML Kit scanner.
11. **Launcher shortcut long label is "Add to {document}"** (PRD: "Add pages to <last document>"), so a normal title fits Android's 25-character long label; longer titles are cut on a whole letter (grapheme-safe, so Yoruba tone marks survive). Short labels: "Scan", "Add pages". The shortcut icons are one bitmap on a light ground, so they are pinned to light tokens in both themes.
12. **Share to Plix is one target labelled "Plix"**, no Direct Share rows. (Idea for later, not built: Direct Share targets for the 3 latest documents would skip a choice on S21.)
13. **"What they see" is the message itself, editable.** Picking a reason fills in the words the publisher reads; the admin edits that one field to add the specifics (the missing course code, the duplicate's title). One field instead of a reason field plus a preview. The prototype swaps the drawn box for a textarea.
14. **Admin sheets have one action and no Cancel button.** The scrim, the handle and Back close them (as on S62-icon). The action row is sticky at the sheet's foot, so the tall Reject sheet never hides its button at 360 dp. Dialogs keep Cancel first.
15. **Review frames show whole items only** (`S4` `trim()` and `cover()`, after the core fit): an item that would run under the snackbar or the frame's last row is left out, and a sheet's top edge grows to the next gap rather than slicing a button or a line behind it. This is the Slice 1 `coverCut` and Slice 2 at-rest rules, re-done for in-page overlays.
16. **Flagged things come first** where order is free: A02 takedowns by time left, the "Maths" duplicate at the top of Subjects, and A03's flagged members under "Needs a look" above the ranks (keeping their real rank). A01 stays oldest first (FR-MOD-01).
17. **Every moderation state names who and when** (`S4.audit`): "Hidden by @ifeoma · just now · Thu 5 Nov, 9:42 · 17 h after the request", and the same for Restored (with the reason), Dismissed, Removed (with the reason), Sending paused, Suspended (on the chip and on Restore publishing) and Merged. Changed items stay in place until the admin leaves the screen, so the frame shows the state.
18. **Counts are items, everywhere:** A02's tabs count resources and handles still open; A00's number is the sum of the two tabs; the Review row on Me counts everything waiting (the sum of A00). Points audit shows its flagged count like the others, and nothing when nothing is flagged.
19. **The takedown clock shows outside A02** (FR-MOD-05): A00 and the Review row on Me show a warning chip at 6 h or less and an error chip once late, icon + words. With time to spare A00 says it in plain words and Me shows only the count.
20. **Orchid budget on admin cards:** one tonal pill per card; the other actions (Reject, Edit, Remove, Dismiss, the second of Add/Merge) are ink text buttons. Links stay Orchid and get a 48 dp target. This moves away from S17's Orchid Decline, so it's a system call: apply it to S17 too (merge request 7).
21. **Each push lands on its own thing:** the live and fix pushes land on Me with the named publication tinted (`highlight-new`) and in view; the Wink push lands on the Wink moment ("You've sent 5 files"). Pair landings and the E-link and E-referrer screens are fitted like every other frame.

## New copy (please add to the voice deck)

| Copy | Where |
|---|---|
| **"CSC 101 notes was removed"** + "It didn't meet our rules. See why in Me." (**draft**: FR-NOT-02 lists a Removed push, the deck has no string) | E-push removed |
| "You've sent 5 files. It's in Settings › App icon." (from FR-PRF-06 "{reason}. It's in Settings › App icon.") | E-push icon |
| "Review" · "Review queue" · "Reports and takedowns" · "Points audit" · "Catalogue" · "Oldest first. Textbooks always come here." · "A takedown is due in {n} h" · "A takedown is overdue by {n} hours" · "No takedowns waiting" · "1 flagged this month" · "6 names typed under Not listed" · "Every action here is logged with your handle, @ifeoma, and the time." · "Review didn't load." · Review row on Me: "{n} waiting" | A00 |
| Audit line: "{Hidden / Restored / Dismissed / Removed / Sending paused / Suspended / Merged into {name}} by {handle} · {just now / 2 h ago} · {Thu 5 Nov, 9:42}" (+ " · {reason}") | A02–A04 |
| "{n} waiting · oldest first" · "Waiting {time}" · "New member · publication {n} of 3" · "Textbook" · "Licence" · "Source" · Approve · Reject · Edit · "Nothing to review." + "New members' first 3 publications and every textbook land here, oldest first." · "The review queue didn't load." | A01 |
| "Reject with a reason" · "Send back for a fix" · "Don't publish" · "What they see" (an editable field) · Send back · "Edit details" · "Fix small things yourself, then approve. {handle} sees the new details." · "Approved. It's live in Explore." · "Sent back to {handle} with the fix" | A01 |
| "Takedowns first, by time left" · "Hide within {n} h" · "Overdue by {n} hours" · "Takedown request · {role}" · "From the web form, {time}" · "Read the full request" · "Hidden on its own after 3 reports from different members." · Hide · Remove · Dismiss · Restore · "Restore {title}?" + "It goes back into Explore, search and its link. Someone asked us to take it down, so the reason stays with their request." · "Reason, kept with the request" · "Restored to Explore and its link" · "Takedown dismissed" · "The requester gets an email saying it was dismissed." · "Add a reason" | A02 Resources |
| "Remove this resource" + "It leaves Explore, search and its link." · "{handle} loses this resource's point and trusted status." · "{handle} has 2 upheld reports. This makes 3, which suspends publishing." · "Removed. {handle} can see why." · "Hidden from Explore and its link" | A02 |
| "Sender reports, grouped by handle" · "Only this reported copy can be opened." · "Open this copy" · Pause sending · Restore sending · "Pause {handle}'s sending?" + "They can't send files until an admin restores it. Publishing and downloads still work. They won't know who reported them." · "Sending paused" · "Sending paused for {handle}" · "No sender reports." · "No reports right now." + "Takedowns from the web form land here with a 48 h timer." | A02 People |
| "Opens count after the farm check." · "Needs a look" · "Ranks" · "{n} % of opens come from new installs that open only {handle}'s work" · "Who opened their notes" · Members · Installs · "Left out" · "Ledger" · Reverse · "Reversed" · "Reverse this point?" + "{handle} loses 1 point for {title}. The ledger keeps both rows. Students helped doesn't change." · "Reason, kept in the ledger" · "Point reversed. {handle} has {n} pts" · "Suspend publishing" · "Suspend {handle}?" + "Publishing pauses until an admin restores it. Their live resources stay up, and points already earned stay." · "Publishing suspended" · "Restore publishing" · "No points this month yet." | A03 |
| "Not listed" · "Typed on the university question. No name or email is attached." · "{n} people typed this · first {time}" · "Closest: {name}" · "No close match" · Merge · Add · "Merge into a university" · "Their pick becomes the one you choose." · "Add a university" · "They'll see the name you add." · "Short name" · "Shown on results and profiles" · "Merged into {name}" · "Looks like {name}" · Dismiss · "Doesn't look like a university name" · "Dismissed “{name}”" · "Merged" · "Dismissed" · "Nothing waiting." + "Names students type under Not listed land here, so you can add, merge or dismiss them." | A04 |
| "Looks like a copy of {title} · {handle}, live since {date}" (links to the original) | A01 Reject |
| Launcher: "Scan" / "Scan notes"; "Add pages" / "Add to {document}" | E-scan |
| Offline banners: "Offline · {the queue / reports / the audit / the catalogue / counts} from 9:15. {Reviewing / Reversing / Changes} needs a connection." | A00–A04 |

## Merge requests (core `_shared/`, not edited)

1. **Icons:** fold `_shared/slice-4/icons-s4.js` (11 Phosphor glyphs, Regular + Fill) into `_shared/icons.js`.
2. **`app.js FOLDERS`:** add `A00-review`, `A01-review-queue`, `A02-reports-takedowns`, `A03-points-audit`, `A04-catalogue`, `E-push-notifications`, `E-scan-shortcut`, `E-sharein-import`, so `P.go()` reaches them. Light the Me tab for A00–A04 in `P.mount` (slice 4 passes `nav: 'me', pushed: true` through `S3.mount`).
3. **S60 Review row** (Slice 3 `s60.js`): draw it as `A00-review/from-me.html` does: `go:` `A00-review/index.html`, the value is everything waiting (`S4.waiting().total`), and the takedown clock as a status chip under the label at 6 h or less (`S4.urgent`). Also let S60 take `?land=<publication id>` to tint and scroll to a row (what `E-push-notifications/land-me.html` does from outside), and move `land-s4.js`'s numbers into data-s3 if the PM wants one set everywhere.
4. **A notification card component** (`s4-notif`) and a **system-UI ground** (`s4-sys`) are useful to Slice 3's `v=push` frames (T3, T4, ICON), which draw a heads-up with `s3-push`. Suggest one shared pattern, so every push frame says it's system UI and shows the Tag as the large icon.
5. **Token/component requests** (for `03_Brand_Identity/shared/TOKEN-REQUESTS.md`, not edited here): an **admin item** (lead + chips + title + meta + fact box + inline actions), a **countdown chip** (the takedown timer reuses `px-status` tones: neutral / review / removed), a **ledger row** (delta + entry + action), the **notification accent colour** as a token (`notification-accent` = `primary`), an **audit line** (icon + "{what} by {handle} · {when}"), and a neutral **ink text button** variant (`button-text-neutral-fg` = `ink`) for decision 20.
6. **ICON-earned-icon** (Slice 3): take `?icon=<key>` so one page draws any earned icon with its own reason; `E-push-notifications/land-icon.html` is the Wink copy until then. Likewise T3-helped: `land-helped.html` is a copy that loads the landing numbers.
7. **S17 Decline** (Slice 2): make the secondary text action ink, to match decision 20, if the PM agrees it's a system rule.

## Open questions for Mikky (only these need you)

None open. The PM settled both earlier questions: admins reach A00 from one Review row on Me, and the Removed push copy stands.

## Not done / unresolved

- **The requester email on a dismissed takedown** ("The requester gets an email saying it was dismissed") follows the inspector's reading of `takedown_requests` (it stores the email and a status). Backend to confirm the email is sent.
- **Push title length:** long titles are truncated by Android (PM decision); the template is unchanged.
- **Batched group:** opens the tab that owns its newest item (PM decision); each line keeps its own target.
- **Students helped never goes down after a reversal** (PM decision, PRD §15 #4).
- **Prototype wiring:** admin buttons route between slice-4 screens; actions show the review-only note. Reverse and the other actions are static frames.
- **Not touched** (parallel-wave rule): `review.html`, `README.md`, `../TRACKER.md`, the hub, the PM files, core `_shared/`, and every other slice's files.

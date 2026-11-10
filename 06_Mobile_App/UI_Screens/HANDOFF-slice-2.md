# Phase 06 · Slice 2 · Library and Explore in depth: hand-off

**Agent:** UI Design Agent (slice 2) · **Date:** 2026-11-06 (demo "today" is Thu 5 Nov 2026) · **Direction:** A "The pile" (approved) · **Status:** every screen and state in the slice is designed and checked. Ready for the inspector and the PM.

## Review page

**Board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/index-slice-2.html

- 18 screens in three groups (Library, Explore, Sending), **126 states**, each as 4 static frames (360 light, 360 dark, 412 light, 412 dark): **504 frames**.
- Every frame is composed by the approved `fitFrame` (nothing readable under Scan or the nav, nothing cut by an edge). Sheets, dialogs, menus and snackbars are drawn over the **real** screen they open from, which runs inside the frame and is composed the same way, so the screen behind a scrim is never sliced either.
- **Slice-2 frame rule, in `s2.js` (in-slice override, see merge request 8):** a frame shows its state, and the state lives at the top (offline banners, the S15 meter and "Almost full", S31's filters, S32's hero, S16's prompt). So an at-rest frame is **never scrolled**: when `fitFrame` would scroll or reports a clash, or a snackbar floats over the list, the frame stays at the top and leaves out whole items that would reach the bar or the snackbar (visibility only, layout unchanged), choosing the height in range that leaves the least blank above the bar. An item's padding may sit under the bar, never its ink. One exception: S16's "Save to my Library" line is marked `data-s2-tail` and may hide under the bar on its own, so a tall shared item still shows. End-of-list frames (`scroll=end`) keep `fitFrame`'s scroll and get a few dp more end space when needed.
- **Checked (after the inspector's round, `../UI_Review-slice-2.md`, all 29 fixed):** every frame eyeballed again; Playwright over the board: 504 frames, 0 page errors, 0 sideways scroll, 0 clashes; pages at 390 and board at 1440 clean; `lint.mjs` clean on all slice files.

## Files (all new)

| Screen | Folder (`a-pile.html` in each) | States (`?v=` / `?state=` / `?data=`) |
|---|---|---|
| S10-folder New folder | `S10-folder-new-folder/` | empty name · named · name taken · worst case |
| S11 Folder | `S11-folder/` | populated · empty · folder menu · loading · offline · worst · end of list |
| S11-dialogs Rename / delete folder | `S11-dialogs-folder/` | rename · name taken · delete · delete empty folder · worst · deleted (snackbar on S10) |
| S12-add Add pages | `S12-add-pages/` | open · open on a first document · worst |
| S12-more Document menu and dialogs | `S12-more-menu/` | menu · menu (published) · rename · move to folder · subject · delete · delete (published) · made private · worst |
| S12-move Move the new pages to… | `S12-move-pages/` | pick · picked · worst · moved |
| S13 Edit pages | `S13-edit-pages/` | grid · selected · dragging · deleted · loading · worst |
| S14 Library · Saved | `S14-saved/` | populated (incl. a "No longer available" item) · empty · guest · loading · offline · worst · end |
| S15 Library · Downloads | `S15-downloads/` | populated · empty · phone almost full · deleted · loading · offline · worst · end |
| S16 Library · Shared with me | `S16-shared-with-me/` | populated (Requests row, new, in Library, no longer available) · no requests · first-open notification ask · saved · empty · guest · loading · offline · worst · end |
| S17 Requests | `S17-requests/` | incoming · card menu · accepted · declined · blocked · empty · loading · offline · worst |
| S31 Results | `S31-results/` | results · filtered · filter menu · no results · loading · offline · error · worst · end |
| S32 Resource | `S32-resource/` | default · downloading · download failed · downloaded · saved · more menu · textbook · no longer available · loading · offline · worst · end |
| S32-share Share: Link or Send | `S32-share-menu/` | open · offline |
| S33 Viewer | `S33-viewer/` | reading · zoomed · go to page · from Shared with me · saved to Library · offline (downloaded) · opening · worst |
| S34 Report sheet | `S34-report-sheet/` | reasons · picked with note · sent · offline · guest (S05 report reason first) · report a sender · text at 1.3× |
| S42 Send sheet | `S42-send-sheet/` | start (recents) · typing "@to" (incl. not accepting) · 3 picked + note · no match · daily limit · offline · public resource · worst: 10 people · text at 1.3× |
| S43 Sent | `S43-sent/` | sent · sent to one · unsent · can't unsend · sent from a resource · worst |

**Shared code for this slice (new files only):** `_shared/slice-2/`
- `s2.css`: S10's pile-grid styles (copied verbatim from S10's inline `<style>`), resource tiles and rows with a small pile, overlay layer (sheet + gesture band, dialog), static menus, pick lists.
- `s2.js`: routing between slice-2 screens, the Explore nav state for S31–S34, the Library header with any tab selected, builders, and `S2.host()`: a review page that runs a real screen in a frame and draws its overlay into that screen's document (menus use the screen's own `P.menu` / `P.moreMenu` / `P.addMenu`, snackbars its own `P.snackbar`).
- `s2-data.js`: demo data for folder, Saved, Downloads, Shared with me, Requests, Results, the resource detail and Send. Reuses `data.js` people and resources so a resource looks the same on S30, S31, S32, Saved and Downloads. Same `demo · worst · one` sets.
- `icons-s2.js` + `phosphor/`: 11 extra stock Phosphor 2.1.1 glyphs (Regular + Fill): link-simple, flag, prohibit, arrow-clockwise (rotate), dots-six-vertical, lock-simple, device-mobile, arrow-square-out, check-circle, tray, hash.
- `head.txt`, `scripts.txt`, `host-*.txt`: the include blocks each page uses.

## Decisions taken in this slice (small, PM-level; reversible)

1. **Same grid, same chrome.** S11 Folder and S14 Saved use S10's pile grid exactly; S14, S15 and S16 render S10's own app bar, large title and the fixed four tabs (`P.libTabs()`), only the selected tab changes.
2. **Rows where there's something to read or manage.** Downloads (sizes, Delete), Shared with me (sender + note), Results and Requests are rows or cards, each led by a small pile so the direction still reads.
3. **Deleting a folder never deletes documents.** They go back to Library, and the dialog says so. (PRD FR-DOC-08 is silent; safest default.)
4. **Make private is one tap + Undo snackbar**, not a dialog (it's reversible). Delete stays a dialog (can't be undone).
5. **S13 shows pages in reading order** (page 1 first) with the session dividers, while S12 shows newest class first. Reordering has to be literal; numbers renumber after a delete.
6. **Block a sender = snackbar with Undo**, no confirmation (reversible in Settings).
7. **S16 guest:** an explanation, no sign-in wall (FR-SND-04 v0.6). **S16 second-chance notification ask** is an inline prompt card, not a sheet.
8. **Scan:** shown on S11, S14, S15, S16; hidden on S17, S31, S32 (App_Architecture §2.2). **Nav:** hidden on S13 and S33 (task surfaces); S31–S34 light Explore.
9. **S32 Download carries its size** ("Download · 2.1 MB") and is the one filled action; Save is outlined and becomes "Saved" with the Fill icon when pressed.
10. **S17 art uses `s17-request-slot`** (no baked handle) with the live Tag sticker on the slot, sized and placed from `05b_Illustration/svg/slots.json` (centre, 15.38% of width, −8°, max 268/312 width; the die-cut scales with the chip). The Tag is the reader's own (@ifeoma): the request is addressed to them. Helper: `S2.slotArt()` / `S2.fitSlots()` in `s2.js`, ready to reuse for the other -slot art.
11. **S42 picked people take two rows at most**, then a "+N more" chip (tap shows all), so the note, its counter and Send always fit; fields wrap their whole value (no inner scroll).
12. **Edit and delete dialogs say "Cancel"** ("Not now" stays for the S05 and permission dismissals). **Save stays off until the value changes** (Rename, Subject).
13. **S32 textbooks lead the facts with Licence and Source**; the S32 hero title is never clamped (it's the detail screen).
14. **S31 rows carry the subject** ("MTH 101 · Mathematics · UNILAG", PRD S31). Filter chips are off while search is off.
15. **Ranges never break at the dash**: slice-2 data joins "2015–2023" with word joiners.
16. **The Library badge and Shared count only clear when Shared with me itself is empty or loading** (an empty folder, tab or search keeps them).
17. **S33:** the counter has the DS 48 dp hit area (`.px-hit`); the title gets two lines; the page art's footer shows the real page count; Opening is a white page shape on the viewer's grey ground.

## New copy (please add to the voice deck)

| Copy | Where |
|---|---|
| "Downloaded. It's ready offline." (was "Saved. It's ready offline.": Save means saved to Library) | S32 Downloaded snackbar · **deck change** |
| "@tolu already saved this, so it can't be unsent." (deck said "opened"; PRD FR-SND-08 says saved) | S43 Can't unsend · **deck change, PM to confirm** |
| "+{N} more" | S42 picked chips |
| "Open a document, then choose Move to folder in its menu." | S11 empty body |
| "{N} documents · {size}" / "No documents yet" | S11 header line |
| "You already have a {name} folder. Try another name." | S10-folder, S11-dialogs |
| "The {N} documents inside go back to Library. None of them are deleted." / "This folder is empty." | S11 delete |
| "Folder deleted. Its {N} documents are in Library." | S10 snackbar |
| "This deletes all {N} pages from this phone and your backup. This can't be undone." | S12 delete |
| "Made private. It's out of Explore." | S12 snackbar |
| "Helps you find it when you search your Library." | S12 subject helper |
| "Only the {N} pages you just added move. Nothing else changes." / "Moved {N} pages to {doc}" | S12-move |
| "Tap pages to select them. Hold one to move it." / "Nothing selected" / "{N} selected" / "Deleted {N} pages" | S13 |
| "Saved on this phone" | S14 guest |
| "Phone storage" / "{N} downloads use {size}" / "Almost full" / "Delete downloads you don't need to free up space." / "Download deleted" | S15 |
| "Requests ({N})" meta: "@x and {N} others want to send you files" | S16 Requests row |
| "Private copy" / "Public resource" / "In your Library" / "Save to my Library" / "Saving needs a connection." / "Saved to your Library" | S16 |
| "People send files to a Tag. You get yours the first time you publish or send." | S16 guest |
| "Friends send to your Tag, {handle}." | S16 empty |
| "Get told when someone sends you a file" + "Nothing else. No reminders." | S16 second-chance ask (from the deck's permission strings) |
| "New senders wait here. Nothing opens until you accept." / "No requests right now." / "When someone new sends you a file, it waits here until you say yes." | S17 |
| "Answering needs a connection." / "Accepted. It's in Shared with me." / "Declined" / "Blocked {handle}" | S17 |
| "Search didn't load." | S31 error |
| "Downloads need a connection." / "Saved. Find it in Library." / "Ready offline · {size}" / "Downloading" | S32 |
| "Go to page" / "1 to {N}" / "Becomes your own document. Add pages, organise it, publish it." / "In your Library · Open" | S33 |
| "Send report" / "Reporting needs a connection." / "Report {handle}" / "They won't know who reported them." / sender reasons "Spam or scam · Unsafe or offensive · Something else" | S34 |
| "Recent" / "That's the most for one send: 10 people." | S42 |
| "Unsent. They won't see it." | S43 |

Strings used verbatim from the deck: S11/S14/S15/S16 empty lines, S31 no results, S32 removed, download failed, ready offline, S34 title/reasons/note/thanks, S42 title/search/note/private/public/not accepting/no match/limit/offline, S43 sent and can't unsend, S17 incoming/actions/reassure, S05 report reason.

## Token and component requests (for `03_Brand_Identity/shared/TOKEN-REQUESTS.md`; not edited here, it's shared)

- **Edit-pages toolbar** (S13): a bottom tool row (count + icon text buttons). Built from tokens only; worth a DS component.
- **Resource row with a pile** (S31, S15, S16, S42): list-row layout with a 56 dp pile lead.
- **Shared item** (S16): Tag + time + note + file block + one action.
- **Request card thumbnail:** `px-request` expects `.px-card__thumb` lines; slice 2 puts the real first page (pile) in the thumb area.
- **Dialog pick list** (S12-move, Move to folder): radio rows with a thumbnail inside a dialog, scrolling past 4 rows.
- **Menu item with a reason line** (S32-share offline): disabled item + sub-line.

## Merge requests (for whoever owns `_shared/`)

1. **Icons:** fold `_shared/slice-2/icons-s2.js` (11 Phosphor glyphs, Regular + Fill) into `_shared/icons.js`.
2. **app.js `mount()`:** light the Explore tab for S31–S34 (today it lights Explore only for S30; slice 2 swaps the bar in `S2.nav('explore')`), and add the slice-2 folders to `FOLDERS` so `P.go()` reaches them.
3. **app.css:** `.px-iconbtn.px-sl { position: relative; }` overrides the request card's pinned ⋯ (`components.css`). Slice 2 re-pins it in `s2.css`; better scoped in app.css.
4. **common.js `libTabs(active)`:** take the selected tab as an argument (slice 2 sets it after mount with `S2.libSelect()`), and `libPanels()` can point at S14–S16 now they exist.
5. **data.js demo folders:** "Past questions" shows 1 document on S10, but S11 opens it with 4 (MTH 101, CHM 102, PHY 101, GST 111 past questions). Set its count to 4 (and add the three documents) so S10 and S11 agree.
6. **P.menu:** support a disabled item with a reason line (S32-share offline draws a static menu instead).
7. **app.js `navCtx` / common.js `libTabs()`:** clear the Library badge and the Shared count only when Shared with me itself is empty or loading (today any empty or loading screen clears the badge). Slice 2 does this in `s2.js` (`sharedEmpty()`, and re-draws the nav after mount).
8. **app.js `fitFrame`:** never scroll an at-rest frame; trim whole items at the end instead, count a snackbar as a floating band, and pick the height with the least blank above the bar (slice 2's `refit()` in `s2.js`, plus `data-s2-tail` for an item's last line). Lets every frame show the content that defines its state.
9. **pages.js `examPage`:** take the document's page count for the "Page n of N" footer (it prints "of 4"). S33 patches it in-slice.
10. **P.menu disabled item with a reason** (request 6): dim only the label and icon; the reason stays `ink-muted` at full opacity (≥ 4.5:1). Done in-slice in `s2.css`.

## Open questions for Mikky (only these need you)

1. **Deleting a folder:** documents go back to Library (my default). OK, or should Delete folder also offer "Delete the documents too"?
2. **Keyboard in frames:** S42 typing and the field dialogs are drawn without the Android keyboard, so the sheet shows whole. Keep them keyboard-free for review, or show the keyboard in the prototype step only?

## Not done / unresolved

- Prototype wiring: buttons route between slice screens where both exist; flows into other slices (S05, S20–S22, S40, S61) show the review-only note.
- S34 "Report a sender" (from S17) uses three people reasons that aren't in the deck yet.
- Field dialogs draw the value as text (so it wraps whole) but it is a labelled `role="textbox"` with its helper as description and `data-autofocus`; the prototype step swaps in real `<input>`/`<textarea>` with initial focus.
- `README.md` and `../TRACKER.md` were not touched (parallel-wave rule: PM files are the PM's).

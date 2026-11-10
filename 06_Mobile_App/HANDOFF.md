# Phase 06 handoff notes

(Screen slices hand off in `UI_Screens/HANDOFF*.md`. Append new sections below.)

## 2026-11-06 · Step 3: the clickable prototype

**Delivered**
- `Prototypes/index.html` (+ `proto.js`, `wire.js`, `proto.css`, `frame.css`): one phone-sized app built from the approved screen pages, with 4 tab stacks, Back (incl. browser back), pushes, sheets with drag-to-dismiss, live dialogs, snackbars with Undo, system stand-ins and a prototype settings drawer. Hub: http://localhost:10012/f/06_Mobile_App/Prototypes/index.html
- `Prototypes/README.md`: how to open it, what's real and what's stubbed, known gaps.
- Prototype-only hooks (run only with `?proto=1`; the review boards are unchanged): `UI_Screens/_shared/app.js`, `data.js`, `slice-1/s1.js`, `slice-2/s2.js`, `slice-3/s3.js`, `slice-2/s2-data.js`, `slice-3/data-s3.js`, `slice-3/s62.js`, `S40-publish/index.html`, `S51-how-points-work/index.html`, `S61-public-profile/index.html`.

**Checked:** flows 1–4 (plus tabs, stacks, browser back, dark, offline, guest, T3/T4, reset) clicked through in Playwright at 390 × 844 and 1440 × 900, every step screenshotted and looked at, 0 console errors. Design-system lint is clean on the HTML and CSS.

**Unfinished:** Import (S22) and a few secondary rows are snackbar stubs; gaps are listed in the README. The workflow row asks for 360 and 412 dp: tested at 360, 390 and 412 wide in Chromium, not on a real phone yet.

**PM calls (2026-11-06), done**
1. The returning user is the same student a week later (same Tag, MTH 101 notes grown to 14 pages over 4 classes, 2 saved, 2 received): `data.js` / `s2-data.js` / `data-s3.js` hook `fresh=week`.
2. Use it on the Peek moment opens S62 with Peek current (`s62.js` hook `cur=`).
3. Explore shelf cards, results and saved items open their own S32 (`s2-data.js` hook `res=`).
4. Desktop frame: screen radius 48 px and the status bar inset 40 px, so nothing sits in the rounded corners (checked at 1440 × 900 and 1280 × 720).

**Next agent:** routing lives in `proto.js` (`route()`, `R`, `OWNER`); screen behaviour in `wire.js` (`SETUP` / `REVEAL` per screen ID, `W.note` for the notes pages leave). Slice-2 overlays are drawn by their own review host pages into the live screen (`runHost` → `S2.host` → `hosted`), so a change to a host page shows up in the prototype too.

---

## 2026-11-08 · Prototype performance pass (perf agent)

**Delivered:** `Prototypes/PERF.md` (before/after table, causes, every changed line). Changed: `hub/server.mjs` (versioned immutable caching, ETag/304, gzip, Content-Length, no leaked file descriptors, feedback GET ETag), `Prototypes/proto.js` (lazy tab roots loaded in idle time, frame.css from the shell's cached copy, switchTab waits for the whole stack), `Prototypes/wire.js` (S21 preloaded while the scanner is up), `Prototypes/device.js` (Reload same screen reuses pages; rAF loop sleeps; 304 poll), `Prototypes/index.html` (one `frame.css` link, `media="not all"`), `hub/hub.config.json` (App screens lists the prototype README and PERF.md), `Prototypes/README.md` (Performance line). Hub restarted (`node hub/server.mjs`, about 1 s down).

**Result (4× CPU, Fast-4G-like, phone path of device.html):** first screen 4.2 s → 1.1 s cold, 4.1 s → 0.48 s on reload; 147 requests / 4.7 MB → 53 / 562 KB cold, 9 / 2 KB warm; Reload same screen 8.5 s → 0.58 s; Capture → S21 1.1 s → 0.16 s; a never-preloaded Library tab 1.07 s → 0.25 s. Pixel diff on 22 frames (10 screens + bench, light and dark): 0 px.

**Unfinished:** crest PNGs could shrink about 29 % (236 → 167 KB) only with lossy resizing to 64 px (needs the PM's OK); on-device feel check on the iPhone.

**Next agent must know:** the server stamps `?v=` on local `<link>`/`<script>` in HTML and `url()` in CSS at send time, so keep those paths relative and query-free. `create(id, p, kind, true)` makes a lazy page that loads when `e.ready` is first read. The paused nav-motion and S04 agents: see PERF.md "Exact lines touched"; nav.* and S04 were not touched.

## 2026-11-09 · S03 Offset rows live

n028 pick B is live on S03: `UI_Screens/S03-looking-for/index.html` and the `.s03-*` rules in `UI_Screens/_shared/slice-1/s1.css` now draw 5 columns split 3+2 then 2+3 (219 or 143 × 116 at 402, 64 art, `title-small`), with `SETUP.S03` in `wire.js` unchanged because the class hooks `tileKit` reads stayed the same.

## 2026-11-09 · Explore A live

n025 pick A (Course wall) is live in `UI_Screens/S30-explore/a-pile.html`: the Fresher shelf is the course-sticker bento, For you, Popular and New are rows; search, See all, `res=` resource routing and the offline, loading, error, empty and guest states all stay, and no `wire.js` or `frame.css` edits were needed.

---

## 2026-11-09 · Welcome unboxing live

S07 Welcome to Plix (`UI_Screens/S07-welcome/`, n031 unchanged; S05 is sign-in, so S07) plays once after S04 Continue or Skip and hands over to Explore; first-run only, seen flag `welcomeSeen` in `plix-proto-v1`, wired in `wire.js` (`SETUP.S04`, `SETUP.S07`) and `proto.js` (`R`, `ONBOARD`).

---

## 2026-11-09 · Leaderboard A live

The stage (n027 A, Orchid stage) is live in `UI_Screens/S50-top-contributors/` (`index.html`, new `s50.css`) with the period-switch motion (n045); `Prototypes/wire.js` `SETUP.S50` turns the shell's status bar white over the stage.

---

## 2026-11-09 · S02 full course list

S02 search now covers 802 NUC and JAMB degree programmes (`UI_Screens/S02-studying/courses.js`, sources and gaps in `SOURCES.md`) with ranked, alias-aware search and one-tap "Add" on no match, while the 10 Popular tiles, tile design, tap and entrance stay as they were (`wire.js` `SETUP.S02`, `.s02-none` rules in `s1.css`).

---

## 2026-11-09 · Course open A live

n044 pick A (Unfold) is live in `UI_Screens/S30-explore/a-pile.html`: a course's notes open under its row and the wall moves down, in place of the old list below the wall; no `wire.js` edit, and the opening spring still borrows the nav-only `nav-lens-trail` (token owed, as in the n044 handoff).

---

## 2026-11-09 · Resource card A live

Resource card A (Byline) is the row on Explore and Results, drawn once by `P.resCard` (`UI_Screens/_shared/common.js`, rules `.res-card` in `app.css`); `S2.resRow` and S30's `row` call it, the Library's `S2.resTile` is untouched.

---

## 2026-11-09 · Interests tiles live

Review pick A (Tiles) replaced the Interests rows on Me (`UI_Screens/_shared/slice-3/s60.js`, rules at the end of `s3.css`), on `surface-container-low` because Me is still white; Level reads `S.myLevel` from S08, painted through `window.S60Level` by a one-line `paintLevel` change in `Prototypes/wire.js`.

---

## 2026-11-09 · How points C live

Mikky's pick C (Board) is live in `UI_Screens/S51-how-points-work/` (`index.html`, new `s51.css`, `art/` with light and dark sticker crops): the meter fills once on reveal (it waits for `html.proto-in` because the prototype preloads S51), the final state shows under reduced motion, deep links and static frames, every S51 rule and hook is kept, and `wire.js` was not touched.

## 2026-11-09 · Library filter live

The Library tab row is now D, the Fit capsule (`P.libTabs` + `wireLibFilter` in `_shared/common.js`, CSS in `_shared/app.css`, DS 2-3 option limit waived for Library by Mikky); the thumb's moving state is handed across the page swap (`window.PlixLibFilter` snapshot/adopt, `libTabSwap` in `Prototypes/proto.js`, no lock, newest tap wins), n050 holds the versions.

---

## 2026-11-09 · University crests

S04 now shows real crests for 34 of 37 universities (`UI_Screens/S04-university/crests/`, sources in `SOURCES.md`); Covenant, FUTA and UNIBEN stay as monograms because no confirmed file could be reached (their official sites sit behind Cloudflare).

---

## 2026-11-09 · Level step and filters

S08 What level are you? (`UI_Screens/S08-level/`, a drag dial inspired by Pinterest pin 112097478221225231 sent by Mikky, creator not confirmed) sits between S04 and the S07 unboxing, saved in `ob` and `plix-proto-v1` (`myUni`, `myLevel`), editable from Me with `v: 'edit'`; S31 drops the University and Level chips once answered and ranks the student's own notes first, and the web tick is `navigator.vibrate(8)` for want of a token (no vibrate on iOS Safari).

---

## 2026-11-09 · Library Covers live

S10, S14, S15 and S16 now show covers on shelves (Mikky's pick, library-shelf B) through new `UI_Screens/_shared/shelf.css`, `shelf.js` and `_shared/covers/`, with tap-to-pull opening, long-press details, and every existing state kept; thickness and subject colours are token requests, and Add pages does not thicken a shelved book yet.

## 2026-11-09 · S62 Settings redesign live
S62 rebuilt from Mikky's two references: Light / System / Dark capsule (really themes the prototype; `themeMode` saved in plix-proto-v1, `SETUP.S62` in wire.js), one scrolling app-icon row with a near-black ring and badge, iOS-style grouped rows. Code: `_shared/slice-3/s62.js`, `.s62-*` in `slice-3/s3.css`. System follows the OS only once Settings has been opened; "Who can send me files" keeps its three options.

## 2026-11-09 · S32 Resource: version A "Viewer" live
S32 now follows the picked review design (`UI_Screens/S32-resource/a-pile.html`): swipeable page rail capped at 3 pages with a quiet "+N pages in the download" end slide, pinned Bookmark and Download row, no nav or Scan on this page; every live state and route kept; `REVEAL.S32` drives the new progress pill and `SETUP.S32` wires Cancel and Retry in `Prototypes/wire.js`. Worst-case data was checked on the page directly (`?data=worst`), since the prototype shell has no worst-case switch.

## 2026-11-09 · S64 Privacy and S65 Terms pages
Settings › About rows now open real draft pages (`UI_Screens/S64-privacy`, `S65-terms`, shared `_shared/legal.css`, routes in proto.js). Copy only from PRD, Decision_Log, W02 and W03; placeholders in [square brackets] (company, address, contact email, date, governing law) wait for Mikky and a lawyer.

## 2026-11-09 · S21 Save sheet: version A "The pile" live
S21 now follows Mikky's pick (`UI_Screens/S21-save-sheet/index.html`, `.s21-*` in `_shared/slice-1/s1.css`, `SETUP.S21` in wire.js): fanned pile you tap, drag or arrow through, title edited in place, grouped rows (Folder and Subject use the live `pickList`), near-black Save. Save plays the fan-squares-up and tick finish, then `saveScan` runs unchanged. All states kept; checked at 360/402/440, light and dark, 0 console errors. Token requests added.

## 2026-11-09 · Pages added: B "Counted in" live
The S12 snackbar "Added N pages to …" is now the picked bar (stack of the real new pages, count ticks capped to about 1 s, swipe down, 6 s hold): `UI_Screens/S12-document/added.js` + `added.css`, called from `a-pile.html` and, for the first scan and T1, from `SETUP.T1` in `Prototypes/wire.js`. Undo runs the old undo; Move… runs `P.note('Move the new pages (S12-move)')` / `moveNew(e)`. Visible text is "Added 4" as in B (full words for screen readers); the voice deck row needs updating. S12 b-term and c-index and the shared `addPages` in `common.js` are unchanged.

## 2026-11-09 · S31 filter C "In place" live
`UI_Screens/S31-results/a-pile.html` now uses the picked review version C (the chip row turns into the filter name plus its options) and really filters the list on type, subject, university, level and year with the count and the empty state following; filters with more than 8 options (University) get one sideways chip row with a compact search first; level comes from the result's `level` or its course code, year from `year` or the year range in the title; `P.menu`, `wire.js` and `_shared` are untouched, and the two token requests are logged in `03_Brand_Identity/shared/TOKEN-REQUESTS.md`.

## 2026-11-09 · S30 course wall for later years
Explore shows the same wall to students past first year ("Your courses", their own level in the sub line): `window.S30Wall` in `UI_Screens/S30-explore/a-pile.html` re-renders it in place, called by `paintWall` in `Prototypes/wire.js` (SETUP.S30 and the S08 finish); mock courses for years 2-5+ are demo data in `UI_Screens/S30-explore/demo-levels.js`. Mock resources are not in `PlixData`, so tapping one is a stub note, not S32.

## 2026-11-09 · S01b intro screen live
`UI_Screens/S01b-intro/index.html` is new, between S01 and S02: 19 untouched 05b stickers, the text and Get started there from the first frame, the notes page bounces in (760 ms) and the rest burst out of it nearest first on the sticker-settle curve, about 1.9 s in all. Reduced motion is a 150 ms fade. Routing: `R`, `ONBOARD`, `NEXT` and the boot preload in `Prototypes/proto.js`; the S01 hand-off, `SETUP.S01b` and `REVEAL.S01b` in `Prototypes/wire.js`. Motion reference credit: Family iOS app splash (pinterest.com/pin/1110770695616667533). **Checked:** lint clean; 390 x 844 light, 360 x 640 dark (measured: nothing off screen or over the text), first-run flow clicked through to S02 in Chromium with no errors. **Not done:** the Flutter app (`07_Development/app`) doesn't have this screen yet; not tried on a real iPhone.

## 2026-11-09 · S02 one course, onboarding button size, Import live in the prototype
**S02:** one pick only, in `S02-studying/index.html` (`update`) and `SETUP.S02`; a new tap moves the pick. **Buttons:** `.s1-foot:has(.s1-skip, .s02-skip) .px-btn--filled` in `s1.css`, `.wl-cta` in S07, `[data-cap]` in `proto.css`. **Import:** `A.filePicker()` stand-in in `proto.js`, `importStart` and `SETUP.S22` in `wire.js`, `?imp=1` on S21 shows the sheet as an imported file and it saves through `saveScan`. Note: `SETUP.*` must sit below `const SETUP`, or wire.js fails at load. **Checked in Chromium:** one-course swap; Library Import PDF → picker → too big → Try another → good file → checking → S21 → Save → T1, no errors. **Not clicked:** Import from S12's Add pages menu (`importStart(e, 'add')`), Cancel while checking, Start exploring at S07's end state (size measured only). **Not done:** Flutter.

## 2026-11-09 · Make private with a password (prototype)
S12-more `v=password` dialog, `moreAction` and `markPrivate` in `wire.js`, S60's row menu now goes through it, W01 `?state=locked` is the viewer's gate (demo checks the prototype's password or `plix101`). Share notes and the other S62i actions are near-black (`.s62i-act`). **Not done:** PRD/AC update, Flutter, the real server-side password check, forgotten password, and any moderation rule for password links.

## 2026-11-10 · Five PDF tools in the prototype (feature ideas from plud.app/tools)
`S40-publish/index.html`: Pages and Cover up steps (self-contained overlays) and the footer stamp note. W01's first page shows the stamp. `S21-save-sheet/index.html`: Make file smaller switch on imports. `S22-import/index.html` `v=password` plus `SETUP.S22`: asks for the password (demo `plix101`). **Checked in Chromium:** page pick updates count and size, drawing a cover box, Undo enabled, Done keeps the sheet open, wrong and right password, switch updates the size line, no errors. **Mock only:** the selected pages, cover boxes and stamp don't change a real file, the 1.2 MB figure is fixed text, and the stamp isn't drawn in the S33 viewer. **Real build needs:** PDF stamping at publish, true redaction that removes underlying pixels and text, image compression that keeps the text layer, PDF decryption, PRD and AC updates, Flutter.

## 2026-11-10 · Gap pass
Private state: `S.privateDoc` goes to S60 and S12 as `?priv=`; `moreAction` handles Change password, Make public and Share link; publishing clears it. New: `S62-blocked/index.html` (route S62b, `SETUP.S62b`, count via `?blocked=`), `retry()` in `wire.js`, `openAll()` in S21, the reader stamp in S33 (`--stamp`). Copy deck §4.8 has the sender reasons. Library search, Privacy, Terms and S31 filters were already built; only the README was stale. **Checked in Chromium:** private row and menu, change password, share reminder, make public, Unblock, Retry, All documents with 8 docs, stamp in the reader, no errors. **Not clicked:** Undo on Make private from Me, Settings' count after going back from Blocked handles, the S12 route of the private menu. **Font:** SN Pro and Plix Sans contain every Yoruba and Hausa character tested; how stacked tone marks look still needs an eye on a real phone.

## 2026-11-10: Ask for notes in the prototype (PRD v0.8, FR-ASK)
**Built:** `UI_Screens/S70-course-timeline/` (timeline, offline, empty, `data=worst`), `UI_Screens/S71-ask-notes/` (ask, `v=answer`, `v=limit`), `UI_Screens/W04-ask-preview/` (open, `state=filled`, `state=closed`). Ways in: Explore's "Missed class?" row and Lectures on an open course. S05 has an `ask` reason. S40 takes `?ask=<date>`. State is `asks` and `asksAnswered` in `plix-proto-v1`. Prototype settings has "A classmate adds the notes", standing in for someone else answering.
**Checked:** ask, join and already-has-notes states, share sheet, classmate fills, Thank, answer by Library then publish, guest sign-in, offline, light and dark. Lint clean.
**Not done:** Scan as the answer route wasn't clicked. W04's buttons are demo links and don't open the prototype. S72 Pass it on isn't designed. App_Architecture and the copy deck still need these strings.
**Open for Mikky:** whether answers skip review, and whether send to handle and earned icons leave the first release.

## 2026-11-10: Ask for notes removed (Mikky)
Replaces the entry above. S70, S71 and W04 are out of the prototype and the PRD, archived in `Prototypes/versions/removed-ask-for-notes/`. Their relative paths won't resolve from there. Pass it on stays in the PRD at P1 and isn't designed.

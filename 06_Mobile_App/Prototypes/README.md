# Plix clickable prototype (Phase 06 Step 3)

One phone-sized app built from the approved screen pages in `../UI_Screens/`. Nothing is redesigned: the prototype runs each page in a frame, moves between them like a native app, and switches on the states the pages already draw. All data is made up for the demo.

**Open it:** http://localhost:10012/f/06_Mobile_App/Prototypes/index.html

- **Desktop:** a centred 390 × 844 phone that scales down to fit short windows. The prototype's settings are behind the **Prototype** button (bottom right).
- **Real phone (440 px wide or less):** full screen, padded for the notch and home bar, no frame. To open the settings, tap the **top-left corner of the status band** (the button stays invisible until it has keyboard focus).
- The first visit starts at the first run. The settings remember theme, account and network on this browser.

## Files

| File | What it does |
|---|---|
| `index.html` | The shell: device, status bar and home indicator, system stand-ins, prototype settings |
| `proto.js` | The router: four tab stacks, sheets and full-screen tasks above them, Back (incl. browser back and the Android back gesture), motion, preloading, saved state |
| `wire.js` | Screen behaviour: chips, fields, pickers, the scan → save → tier 1 path, sign-in → Tag → publish, the slice-2 dialogs and sheets, drag-to-dismiss, the notes pages leave for later screens |
| `proto.css` | Shell styles (tokens only) |
| `frame.css` | Added to each screen page in the prototype only: hides the page's own status-bar text and home indicator (the shell draws one of each so they never slide), makes sheet pages see-through, and lets sheets, overlays and drawn snackbars enter and leave |
| `device.html` · `device.css` · `device.js` | The iPhone test bench: the prototype in an iPhone 18 Pro / Pro Max frame, Point mode and the Notes panel (see **Test bench** below). Not part of Plix |

Small hooks were added to `_shared` and two screens. Each one runs only when a page is opened with `?proto=1`, so the review boards are unchanged (checked: `review.html` and the slice boards load with 0 console errors):
`app.js` (`P.nav` / `P.back` / `P.note` hand off to the prototype; the static-frame fold is skipped; `go()` stops passing `v`, `tab` and `picks` on), `slice-1/s1.js` (`?me=` Tag; no backdrop frame behind sheets), `slice-2/s2.js` (`S2.go` through `P.nav`; `S2.host()` draws its overlay into the live screen), `slice-3/s3.js` (routing through `P.nav`), `data.js` (`?me=` and the fresher's one-document Library), `S51` and `S61` (`?tab=` so they can be pushed from Explore, Library or Me).

## Navigation

- **Tabs:** Library · Explore · Leaderboard · Me plus the floating Scan. The lens slides first (locked M1, 200 ms), then the tab shows. Each tab keeps its own stack. Tapping the tab you're on goes back to its root, or scrolls to the top if you're already there. A long press shows the tooltip and doesn't switch.
- **Push:** iOS-style. The new page slides in from the right (400 ms, container easing), the old one moves a third left and dims, and the nav holds still (a frozen copy of the bar sits over both pages, so there's never a double nav). Pop is the reverse in 300 ms.
- **Sheets** rise over the live screen (400 ms in, 200 ms out). Drag the handle or the top of the sheet down to dismiss: a flick (faster than 0.11 px/ms) or past a third of its height. Dragging up meets friction. Two sheets never stack: the next state replaces the sheet in place (S41 → notification ask).
- **Back order:** open system stand-in → the page's own menu, dialog, sheet or moment → the sheet → the top pushed page → the landing tab. A full-screen first-run question can't be backed out of at its root. Browser back and the Android back gesture follow the same order. On the landing tab, Back leaves the prototype, as Back leaves the app.
- **Nav hidden** on S01–S06, S13, S20, S33, S63 and T4 (those pages draw no nav).
- **Reduced motion:** pushes, pops and fades become a 150 ms cross-fade, sheets fade instead of rising, and the Tag doesn't bounce in.
- **Performance:** a page is fully loaded and laid out off screen before it moves (no layout jank). Only `transform` and `opacity` animate. The tab on screen loads first; the other three tab roots load one at a time in idle time after it shows (or the moment you tap one). The next likely page is preloaded (S30 → S32 and S31, S10 → S12, S16 → S17, S50 → S61 and S51, S60 → S62, S62 → S63), and S21 while the scanner stand-in is up. The hub caches and gzips files and cache-busts them on edit, so a reload still shows every change: see `PERF.md`.

## The four flows

1. **First run:** S01 splash (C “Resolve”, n001: the icon glides into the lockup, about 1 s; a tap skips it) → S01b intro (the notes page bounces in, the stickers burst out, Get started) → S02 (pick up to 3, search filters, Skip or Continue) → S03 (Back, Skip or Continue) → S04 (C “Search first”: the whole list under the search, typing narrows it, short names and cities match; a pick stays selected in place; the A–Z rail (B “Magnifier”, n012) scrubs the list, hides while results show and never changes the pick; nothing matches → keep what you typed as Not listed; Back returns to S03 and the pick is kept) → Explore (S30) → Scan → **scanner stand-in** → S21 (first document) → Save → Library with T1 (tint fades after 1.5 s, snackbar with Undo) → Publish → S05 → **Google account picker stand-in** → S06 (live: the handle, colour and emoji change the Tag; @tolu, @ade, @kemi and @plix are taken, with suggestions) → the Tag moment → S40 (pick a type, tick the rights box) → Publish → S41 with the Peek icon moment → Done → notification ask → Allow → **Android permission stand-in**.
2. **A week later** (Prototype settings → A week later): the same student, same Tag, now Thu 12 Nov. Library holds the MTH 101 notes grown to 4 classes (14 pages), 2 saved, 2 received and 1 request. A document (S12), Add pages → Scan → S21 → Save (pages land, tint, Undo or Move…), Edit pages (S13: select, rotate, delete with Undo), More (Rename, Move to folder, Subject, Make private, Delete, Export and Share file → share stand-in), New folder, Saved, Downloads, Shared with me, Requests (Accept, Decline, Report).
3. **Explore:** search (Enter) → S31 → S32 → Download (runs to 100 %, then Ready offline) → Save → Share → Share link (share stand-in, Link copied) or Send to a handle (S42 live: recents, type to search, pick up to 10, note with counter, Send → Sent snackbar with Unsend) → More → Report (S34: reason, note, Send report, thanks) → the uploader's profile (S61) and back.
4. **Leaderboard and Me:** S50 (This month / All time) → a profile (S61), How points work (S51), your pinned row → Me (S60) → Settings (S62) → app icon picker (Use it → snackbar; earn sheets for icons not earned yet) → Delete account (S63: pick an option, type DELETE, deleting, deleted) → Continue as a guest in Explore.

## Prototype settings (not part of Plix)

Theme (light, dark) · Account (guest, member) · Network (online, offline) · A week later (the same student) · Show "Helped 5 students" (T3) · Show "Top 10 this month" (T4) · Reset to first run. Changing a setting rebuilds every screen with the new state and keeps each tab's stack.

## Real and stubbed

**Stand-ins** (system UI that Plix doesn't draw; each one is labelled "Stand-in" on screen): the ML Kit scanner (one tap captures 4 pages), Google's account picker (a made-up Demo Student, demo.student@example.com), the Android 13 notification dialog, the Android share sheet.

**Not in the prototype yet** (a snackbar says so): the A01 review queue.

## Known gaps

- **One student.** The first run and "A week later" are the same person: the Tag made in S06 (or the demo @ifeoma if they never signed in) and the same MTH 101 notes. The leaderboard and other people's profiles still use the demo data.
- **Pages added aren't kept forever.** The document shows its new pages, tint and snackbar, but if a setting changes, the page is rebuilt from the demo data (a fresher's document goes back to its first 4 pages).
- **Resources:** every Explore shelf card, search result and saved item opens its own S32 (title, type, size, uploader and details; dates and download counts are made up per resource) and its viewer. Shared-with-me and Downloads rows still open the MTH 101 past questions, and the viewer's pages are drawn from the demo art.
- **S40** shows the student's own document at its real size; publishing turns S12 Live and refreshes Me (0 points, unranked until someone opens it).
- **S21 New document** for a member opens S12's one-page "first document" state, not the 4 scanned pages. A guest fresher adding pages lands on T1's member state (Undo · Move…).
- **Move…** lists no other documents (the student only has one).
- **Use it on the Peek moment** opens Settings (S62) with Peek as the current icon; Use it in the icon picker makes the picked icon current.
- **Not tested on a real phone.** Safe areas, the keyboard, the Android back gesture and touch feel need a device. Checked in Chromium with Playwright at 390 × 844 (touch), 1440 × 900 and 1280 × 720 (desktop frame; the status bar and home indicator are inset to clear the screen's corner radius), and flows 1–5 with 0 console errors.

## Test bench (iPhone mock-up + Point mode)

**Start over from the splash:** add `?fresh=1` to the bench link; it wipes the prototype's saved state.

**Open it:** http://localhost:10012/f/06_Mobile_App/Prototypes/device.html · on a real iPhone (same Wi-Fi): http://192.168.0.140:10012/f/06_Mobile_App/Prototypes/device.html

The prototype in an **iPhone 18 Pro** frame (402 × 874 pt; **Pro Max** 440 × 956 pt from the rail). Those two screen sizes are Apple's published numbers (2622 × 1206 and 2868 × 1320 px at 3×); the corner radius, Dynamic Island, bezel and buttons are drawn by us as an approximation (no Apple artwork, no logo). The phone scales to fit the window and never upscales; **Fit / 1:1** on the rail switches to actual size.

- **Point (P, Esc leaves):** hover lights up the element under the cursor inside the app (through every frame), click opens a note: *What's off?* → **Fix it** or **3 versions** (⌘↩ = Fix it; the ⌃ button selects the element around it). The wheel still scrolls the app while pointing.
- Each note is `POST /api/feedback` with `{ mode, note, screen, selector, text, rect, state }`: `screen` is the screen page's path + query, `selector` a unique CSS path in that page, `rect` the box in that page, `state` the prototype's theme, account and network (plus persona and device). The hub writes it to `feedback/notes.json` and a line to `feedback/queue.log` for the PM's Monitor.
- **Pins:** each note drops a numbered pin on its element while that screen is showing (ink = sent, Orchid = fixing / 3 versions ready, green = fixed, amber = needs Mikky). Click a pin to find the note.
- **Notes panel** (rail): every note and its status, polled every 3 s. `done` shows the agent's `reply` and reloads the app **on the same screen** (each tab's stack and any full-screen task are rebuilt; an open sheet closes). `versions-ready` shows **Open the 3 versions** (`link`). `needs-mikky` shows the agent's question. A reload never interrupts a note being written.
- **Start over** (the reload icon on the rail) wipes the prototype's state and starts from the splash; a finished note still reloads on the same screen; **Prototype settings** (rail) opens the prototype's own settings inside the phone.
- **Real phone (500 px wide or less):** no frame, the prototype runs full screen inside the real safe areas, and a small floating button (drag it anywhere) holds **Point** and **Notes**. Tap Point, tap the element, write the note in the bottom sheet.

**Hooks (only with `?device=iphone18pro|iphone18promax`, which device.html adds):** `index.html` sets `html.dev-ios` and carries an iOS-style signal/Wi-Fi/battery set (hidden otherwise); `proto.css` draws the status bar either side of the island (59 pt band) and the home indicator (34 pt band), and pads the shell's scanner and system sheets; `proto.js` pads each page's body past its own status and gesture bands so scrims and full-bleed pages still reach the glass. The plain prototype is pixel-identical with and without the hooks (checked at 390 × 844 and 1440 × 900). Inside device.html the pages' `window.top.PlixProto` is passed through from the app frame.

**Checked** in Chromium (Playwright) at 1440 × 900, 1280 × 720 and 390 × 844 touch: 0 console errors, no sideways scroll; point → POST → pin → PATCH `fixing` → `done` → reload kept S12 (and S03 mid-onboarding); 3 versions and needs-Mikky states; Esc / P from inside the app; dark theme; scanner, S21 sheet and S12 menu inside the frame. **Not checked on a real iPhone yet** (safe areas, keyboard lift of the note sheet, touch feel).

## Credits

Every screen, illustration and icon is the project's own approved work (`../UI_Screens/`, `05b_Illustration/`, Phosphor icons, MIT). The motion values are the design-system tokens; the drag-to-dismiss velocity rule follows Emil Kowalski's sheet guidance (0.11 px/ms).

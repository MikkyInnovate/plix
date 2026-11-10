# UI review: Phase 06 Slice 4 (admin, push and system entry points)

**Inspector:** independent (did not build it) · **Date:** 2026-11-06 · **Board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/index-slice-4.html

**How it was checked**
- All 278 iframes (244 state frames, the 5 journeys and the 7 push → landing pairs) were rendered at board size, each on its own page, and checked by eye on contact sheets. Crops were zoomed where something looked off.
- Automated checks: console errors, sideways scroll, text cut at the frame edge and targets under 48 dp. Keyboard focus was checked by tabbing through A01, A02 and A03: every control shows the 2 px Orchid ring.
- Lint: clean on all 9 slice-4 files (A00–A04, E-push, E-scan, E-sharein, `s4.css`, `s4.js`).
- Checked against Product_Requirements (FR-MOD-01 to 06, FR-SND-07, FR-LDB-03, AC-NOT-02), User_Flows F7 and F9, the push deck, `HANDOFF-slice-4.md`, the Slice 0 board and Mikky's rules.
- Admin safety: every action was checked for a confirm or an Undo, and for who, what and when.
- Frame IDs follow the board's iframe order:
  - `f0`–`f4`: the admin journey
  - `f5`–`f216`: A00–A04
  - `f217`–`f231`: the E-scan, E-sharein and E-link journeys
  - `f232`–`f245`: the push pairs
  - `f246`–`f277`: E-push, E-scan and E-sharein states

**Not re-raised (PM decisions):**
- Admins reach A00 from one Review row on Me.
- The Removed push copy.
- Students helped never goes down after a reversal.
- A batched group opens the tab that owns its newest item.
- Long push titles are truncated.
- Approve, Hide and Dismiss are one tap with Undo. Destructive actions ask first.

**Totals:** 0 blocker · 10 major · 11 minor.

## Issues

| # | Frame or screen | Issue | Severity | Fix |
|---|---|---|---|---|
| 1 | Pair: ICON push → landing (`f244` → `f245`) | The push says "You earned the **Wink** icon. You've sent 5 files." The tap lands on "You earned the **Blep** icon 🎉. You've helped 5 students." Different icon, different reason. A developer copying this pair wires the wrong moment. | major | Point the landing at the Wink variant of `ICON-earned-icon` (pass the icon in the URL). Or change the push to Blep and "helped 5 students". |
| 2 | Pair: "Your PHY 101 notes are live" → S60 (`f236` → `f237`) | The landing focuses the **first** publication, which is GST 111 notes (Live). PHY 101 isn't on screen. `s3focus=.s3-pub` matches the first row, not the one the push names. | major | Focus and scroll to the PHY 101 row, using its ID in `s3focus`. Make sure it's the row with the Live chip. |
| 3 | Pair landings and the E-link journey (`f225`, `f230`, `f231`, `f233`, `f237`) | These iframes have no `fit` (`{ fit: false }` or a bare URL), so content sits under the floating nav: <ul><li>S32 "Size 2.1 MB · 18 pages" behind the nav</li><li>S30 Tag chips and meta lines under the nav and Scan</li><li>S16 "Save to my Library" peeking out under the nav</li><li>S60's second publication title sitting on the nav</li></ul>This is the same issue as the Slice 1 S30 journey frame. | major | Give the PAIRS landing iframes and these journey frames `fit=640-780`, like the other journey frames. If a frame has to stay full height, scroll it to a row boundary. |
| 4 | Admin journey step 1, S60 Me (`f0`) | `scroll=end` leaves the "GST 111 notes" row with its title sliced in half by the app bar. Only "2.3 MB · 19 pages / Live" reads. | major | Scroll to the "Interests" heading so the frame starts on a whole row, or use `s3focus` on the Admin group. |
| 5 | A00 worst case (`f25`–`f28`), S60 Review row (`f0`) | "A takedown is overdue by 2 hours" is in plain grey secondary text, the same as "due in 31 h". The handoff's own rule #4 says error plus an icon once overdue (A02 gets this right). S60's row only says "4 waiting", so the 48 h legal clock (FR-MOD-05) never shows outside A02. | major | On A00, use a status line with an icon and words: warning at 6 h or less, error when overdue. On S60's Review row, show the most urgent item ("A takedown is due in 5 h") instead of the queue count when a takedown is at 6 h or less. |
| 6 | A02 Resources, every state (`f73`–`f92`, `f113`–`f120`) | The reports-grouped-by-resource card is never visible. That is the CSC 201 group, with its counted reasons and "Hidden on its own after 3 reports from different members" (FR-MOD-03). `trim()` hides it below the takedown at both widths. The Remove sheet (`f85`) and Removed (`f89`) act on a resource the board never shows. | major | Add a state (e.g. `v=reports`) that puts the CSC 201 group in view with its reasons and the auto-hide line. Or list the auto-hidden group first in the default frame. |
| 7 | A03 Suspended (`f149`–`f152`) and One member (`f133`–`f136`) | Suspended shows neither of its changes: the "Publishing suspended" chip has scrolled off the top, and "Restore publishing" is trimmed above the snackbar. It looks the same as the ledger plus a snackbar. The "Suspend publishing" danger row is never visible in any frame either. | major | Split it into two frames: the header with the "Publishing suspended" chip, and the page end with the Restore publishing row (snackbar dismissed, or the frame tall enough). Show the "Suspend publishing" row in One member. |
| 8 | A02 Takedown hidden (`f81`), Sending paused (`f97`), A03 Publishing suspended, A04 Merged (`f189`) | **Audit: who is missing.** Status left behind by an admin action names no admin: <ul><li>"Hidden Thu 9:30, 17 h after the request" gives when, not who.</li><li>"Sending paused" and "Publishing suspended" give neither who nor when.</li></ul>Only the A03 ledger names the admin ("Thu 5 Nov 9:30 · @ifeoma"). With two admins, the second can't tell who paused someone, or why, before restoring. | major | Add the actor and time to each line: "Hidden by @ifeoma · Thu 9:30, 17 h after the request", "Sending paused by @ifeoma · Thu 9:41", "Publishing suspended by @ifeoma · Thu 9:30". |
| 9 | A02 Takedown hidden → Restore (`f81`) | Restore on a takedown-hidden resource is one tap, with no reason and no confirm. It puts back in Explore something a rights holder asked us to take down. It isn't on the PM's one-tap list (Approve, Hide, Dismiss), and it's the riskiest action on the screen. | major | Make Restore a dialog: "Restore ECO 201 textbook chapters 1–6?", with the reason kept in the audit (e.g. "Not a valid request"). Use Cancel first, as the other dialogs do, then Undo afterwards. |
| 10 | A04 Not listed, worst case (`f213`–`f216`) and default | There is no way to get rid of junk or offensive typed names. Every row offers only Add or Merge, and for "x" Add is the tonal primary. Junk either sits in the queue forever or gets added to the catalogue. | major | Add "Ignore" (one tap with Undo) to each row. When there's no close match and the name is under 3 characters, make neither Add nor Merge the tonal action. |
| 11 | A02 takedown Dismiss (`f73`) | A dismissed takedown records no reason. Nothing shows that the rights holder will hear back, even though `takedown_requests` stores their email and a status. The one-tap Dismiss itself stays. | minor | After Dismiss, keep a line on the item ("Dismissed by @ifeoma: not a valid request") and offer "Add a reason" in the snackbar. Say in the spec that the requester is emailed. |
| 12 | A00 (`f5`) and the A02 tabs (`f73`, `f89`) | The counts disagree: <ul><li>A00 says "Reports and takedowns 4", but the A02 tabs say Resources 5 + People 2.</li><li>The Resources badge counts reports (1 takedown + 3 + 1), not the 3 resources listed.</li><li>Removing one resource drops the badge from 5 to 2.</li></ul> | minor | Count items (resources, handles) on both screens, and make A00's number the sum of the two tabs. |
| 13 | A03 This month, 360 (`f125`, `f126`) | The state is described as "One row flagged", but the flagged row (@bayo, #6) is trimmed at 360. No flag shows. | minor | Make the frame taller, or sort flagged rows first as rule #16 does elsewhere ("flagged things come first"). |
| 14 | A02 "Read the full request" (248–300 × 20), "Open this copy" (240–292 × 20), A01 textbook source link (208 × 18 at 412) | These are under 48 dp. They are the only way to read the full legal request or the reported file. | minor | Give `.s4-link` a 48 dp `::after` hit area, as the segmented control has, or make them text buttons. |
| 15 | A02 Remove sheet (`f85`) | The copy drifts: <ul><li>"This makes 3, which **pauses** publishing." A03 and FR-MOD-06 say **suspend** ("Suspend @bayo?", "Publishing suspended").</li><li>"@musa loses **its** point" is unclear about whose point.</li></ul> | minor | "This makes 3, which suspends publishing." and "@musa loses this resource's point and trusted status." |
| 16 | Orchid budget: A01 (`f31`), A02, A04 Not listed (`f175`) | Every admin card carries two or three Orchid elements: <ul><li>the tonal primary</li><li>one or two Orchid text actions</li><li>an Orchid link</li></ul>A04 at 412 shows 8 Orchid actions on one screen and A01 shows 9. That works against "Orchid only in a few places". | minor | Keep the tonal pill per card and make the secondary text actions (Reject, Edit, Remove, Dismiss, the second of Add/Merge) ink. Trade-off: it moves away from S17's Accept/Decline pattern, so make it a system call and apply it to both. |
| 17 | Pairs: data continuity (`f237`, `f243`) | The same @ifeoma shows 35 helped, 7 points and #142 on S60, but "Helped 70 students · 14 pts · #7 this month" on the T4 landing. Points this month can't be more than the all-time total. | minor | Align the demo numbers across the pair landings. |
| 18 | A04 worst case (`f213`) | The Arabic typed name's curly quotes come out mirrored (”…“) in the RTL run. | minor | Put the quotes outside the `dir="auto"` isolate, or use a `<q>` with locale-aware quotes. |
| 19 | A00 (`f5`–`f8`) | Points audit is the only row with no count on the right. The other three show one. | minor | Show "1" for the flagged row. When nothing is flagged, show no number, as All clear does. |
| 20 | A04 Subjects (`f177`–`f180`) | The "Maths" row's ⋮ is centred on the whole block, Merge pill included, so it floats between the title and the pill. | minor | Top-align the ⋮ with the title line, as the other rows read. |
| 21 | A01 Reject: don't publish (`f41`–`f44`) | "Looks like a duplicate of MTH 101 notes, weeks 1–6" names the original, but the admin can't open it to check before rejecting. | minor | Link the named original (opens S32), same as the source link on textbooks. |

## Admin safety verdict

**Confirm or Undo: almost there.**
- Approve, Hide and Dismiss are one tap with Undo, as decided.
- Reject and Remove are sheets that show exactly what the publisher will read.
- Pause sending, Reverse and Suspend are dialogs with Cancel first and a danger button.
- Every one of these gets Undo afterwards. Offline disables every action and says why.
- The only gaps are Restore on a takedown (#9) and junk names in A04, which can't be cleared (#10).

**Who, what and when: half there.**
- The A03 ledger is the model: every row has the event, the time and "System" or "@ifeoma", and a reversal adds a −1 row with its reason.
- The status chips that other admins will see later carry no actor (#8). A00's "Every action here is logged with your handle" promises more than the screens show.

## Push copy check

- AC-NOT-02 holds: only the tier 3 "helped" push has an emoji. Live, fix, top 10, icon, send, request and removed have none.
- The send, request, live, fix and top 10 titles and bodies follow the §4.13 deck templates, with only the demo names and courses changed.
- Not verified: the "helped" body ("5 people opened them. That's a point.") and the ICON body ("You've sent 5 files…"). They come from the celebration spec, and I didn't trace them to a deck line.
- Truncation of the long fix title and of the 40-character handle follows the PM decision and isn't raised.

## What held up

- **No stray marks or broken overlays.** Sheets, dialogs and snackbars sit cleanly at both widths in light and dark, and nothing renders above the app bar in any A-screen frame. Only the journey and pair frames that skip `fit` break.
- **The takedown card is clear.** It shows:
  - the timer chip (neutral, then warning, then overdue, with an icon)
  - the requester's role and channel ("Publisher · From the web form, Wed 9:40")
  - the quote
  - "Read the full request"
- **Remove spells out the cost before it happens.** That includes the third-upheld-report suspension (FR-MOD-06). This is the right standard for destructive admin actions.
- **People reports protect the reporter.** Reporters are never named, only the reported copy opens (FR-SND-07), and the pause dialog says "They won't know who reported them."
- **A03 without a chart is the right call.** "Members 71 % · installs 29 %" plus a warning line for the farm signature reads faster than a graph. The append-only ledger with a −1 row is honest.
- **The system UI is labelled honestly** ("System UI, approximate" or "not drawn"). The launcher shortcut's grapheme-safe cut keeps Yoruba tone marks intact.
- **Mikky's rules are followed:**
  - pure white and neutral greys
  - Phosphor glyphs throughout
  - no gamey treatments in the admin screens
  - status always shown as an icon plus words
  - visible focus rings everywhere
  - lint clean

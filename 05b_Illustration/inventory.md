# 05b.1 Illustration inventory · Sticker book

**Status:** v2, **approved by Mikky 2026-11-04 ("all recommended")**, then the push rows were cut (91 rows). Rewritten for the flat Sticker book style. Each row's Status column tracks production.
**Sources:** screen IDs and states come from `02_PRD/Feature_Specifications.md` (S01–S63, W01–W03) and the Flow lab `02_PRD/flows/index.html` (its screen table and state lists). FR numbers come from `02_PRD/Product_Requirements.md`. Copy is quoted from `03_Brand_Identity/brand/foundations/voice-and-tone.md` §4 and never invented here. Example data (MTH 101, @tolu, 5) stays example data.
**Style:** `style.md` is the spec. The quality bar is r1-e1 ("your notes helped 5 students").

## Rules every row follows
- **One moment, one witty detail.** The detail pays off on a second look and never needs text.
- **The Tag is the hero** whenever a person is in the moment. No faces, hands or people.
- **No art on task screens.** The scanner, editor, viewer and forms stay clean (see "Not illustrated").
- **Light + dark** for every piece (`<id>.svg` + `<id>-dark.svg`). A reduced-motion still for every Lottie.
- **Every piece reads at 48 px** and stays ≤ 30 KB as SVG (Lottie ≤ 80 KB).

## How to read the table
- **Moment:** micro, small, big or huge (the four celebration tiers in voice-and-tone §2), or utility (empty, error, offline, permission, info).
- **Size:** style.md tiers. **Hero** 280–312 dp, 3–7 stickers + Tag. **Spot** 160–240 dp, 2–3 stickers. **Micro** 24–48 dp, one sticker, no backing. **Card** is an exact-pixel share or store image built from hero art (style.md → Card tier). **Icon** is a 108 dp adaptive layer with art inside the 66 dp safe zone, built to micro rules.
- **Family:** pieces that share one scene or construction, so production reuses the same parts (see "Families").
- **Lottie:** yes means a loop or one-shot, plus a still for reduced motion.
- **P1** ships at launch. **P2** can follow.
- **ID** is the file name stem: `svg/<id>.svg`, `svg/<id>-dark.svg`.

## Families (shared construction)
| Family | What it is | Built from (`routes/src/build.py` unless noted) |
|---|---|---|
| NOTES | The student's Sky notes page (heading, highlighted line, coffee ring) and the phone that scans it | `r1_notes()`, `phone()`, `highlighter()`, `pencil()` |
| TAG | The person's Tag sticker, −8°, logo-B peel | `tag_body(flat=True)`, `sticker(peel=…)` |
| SHEET | The sticker sheet: kiss-cut slots, swatch spots, Tags waiting to be peeled | `r1_a4()` parts, `THEME['empty']`, `THEME['cut']` |
| FAN | Small tabbed note pages, one tab colour per student who opened your notes | `r1_page()` |
| SHELF | A row of chunky books, sometimes with a gap. **Kept for 2 pieces only** (s31 no results, s30 Fresher shelf) | `books_flat()` style, new `book()` in `src/set.py` |
| PLANE | A paper plane folded from a ruled notes page | new `plane()` in `src/set.py` |
| CUP | A paper-cup telephone (built, then retired: the offline idea became airplane mode) | `cup()` in `src/set.py`, unused |
| PASS | A note folded small and passed in class, sealed with a Tag sticker | new in batch 2 |
| LENS | The phone from the back: camera bump, lens, a privacy sticker over it | new `phone_back()` in `src/set.py` |
| BELL | A desk bell | new in batch 2 |
| FLAG | A sticky index flag stuck on a page edge | `r1_page()` tab |
| FOLDER | A manila folder | new in batch 2 |
| SUBJECT | One object per study subject for the S02 tiles (laptop, stethoscope, scales…), micro rules, no backing; the generic fallback is a closed book in the subject's field hue | `src/subjects.py` (imports `set.py`'s `mic`) |

## A · First run, sign-in and Tag
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | s02-studying | S02 Q1 subjects | "What are you studying?" | utility | Spot 160 | Three books, spines in three field colours. **Detail:** each book has a sticky flag, one per chip you can pick (max 3) | SHELF | no | P2 | built · batch 5 |
| 2 | s03-looking-for | S03 Q2 material types | "What are you looking for?" | utility | Spot 160 | A ring binder with four index dividers, one per material type. **Detail:** one divider is already pulled out: the one you'll pick | FOLDER | no | P2 | built · polish round |
| 3 | s04-university | S04 Q3 university | "Which university?" | utility | Spot 160 | A student ID card on a lanyard clip. **Detail:** the photo square holds a 🌻 sticker, never a face (your Tag, not your name) | TAG | no | P2 | built · batch 5 |
| 4 | s05-reason-publish | S05 sign-in, publish reason | "Sign in to publish. Your notes go live under your Tag." | utility | Micro 48 | One paper plane sticker | PLANE | no | P2 | built · batch 5 |
| 5 | s05-reason-backup | S05 sign-in, back-up reason | "Sign in to back up. Your documents stay private." | utility | Micro 48 | One folder sticker with a page tucked in | FOLDER | no | P2 | built · batch 5 |
| 6 | s05-reason-report | S05 sign-in, report reason | "Sign in to report. It helps keep Plix fair." | utility | Micro 48 | One sticky flag | FLAG | no | P2 | built · batch 5 |
| 7 | s05-reason-send | S05 sign-in, send reason | "Sign in to send. People see your Tag, not your name." | utility | Micro 48 | One passed note, sealed | PASS | no | P2 | built · batch 5 |
| 8 | s06-tag-peel | **S06 Create your Tag** (and Tag done) | "Create your Tag" | big | Hero 280 | The Tag peeling off its sheet. **Detail:** Butter's swatch spot is empty because it's on your Tag (r1-a4). The live preview recolours the Tag | SHEET + TAG | **yes** (peel, then stick) | **P1** | built · batch 2 |
| 9 | s06-tag-edit | S06 edit mode (from Me) | "Create your Tag" (edit) | utility | Spot 200 | The new Tag stuck right over the old one. **Detail:** the old 🌻 still peeks out underneath: same handle, new look | TAG | no | P2 | built · polish round |
| 10 | not-permission | Notification ask, right after S06 (AC-NOT-01) | "Get told when someone sends you a file or your notes help people" | utility | Spot 200 | A desk bell with exactly two things tucked under it: a passed note and a tabbed page. **Detail:** only two, because "Nothing else. No reminders." | BELL | no | **P1** | built · batch 2 |
| 11 | not-permission-again | Notification ask, second chance (first open of S16) | as #10 | utility | Spot 160 | A shop-door bell above a mail slot, a note halfway through. **Detail:** the bell only rings when something comes through the slot | BELL + PASS | no | P2 | built · polish round |
| 12 | s30-finish-picks | S30 finish-questions card | "Finish your picks to see better matches." | utility | Micro 48 | One book with one sticky flag half-stuck | SHELF | no | P2 | built · batch 5 |
| 13 | s10-backup-offer | S10 after sign-in, guest notes kept (FR-ONB-08) | "Sign in to back up. Your documents stay private." (assumed reuse) | utility | Spot 160 | A folder holding your notes page. **Detail:** a second, identical page peeks out behind it: the backed-up copy, coffee ring and all | FOLDER + NOTES | no | P2 | built · batch 5 |

## B · Library
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 14 | s10-empty-library | **S10 Library empty** | "Scan your first class. Each subject stays one document." | utility | Spot 240 | The page, the phone mid-scan, a highlighter. **Detail:** the coffee ring on the page shows up in the scan (r1-b1) | NOTES | no | **P1** | built · batch 1 |
| 15 | s11-empty-folder | S11 Folder empty | "Move documents here." | utility | Spot 160 | An open folder, a page tilting in. **Detail:** the folder's tab is the same Butter as the page's highlighted line | FOLDER | no | P2 | built · batch 5 |
| 16 | s14-empty-saved | S14 Saved empty | "Save resources from Explore." | utility | Spot 160 | One book with a ribbon bookmark. **Detail:** the bookmark is a Tag-colour sticky flag, so it's yours | SHELF + FLAG | no | **P1** | built · batch 3 |
| 17 | s14-removed-row | S14 Saved row after a takedown | "No longer available" | utility | Micro 32 | The sticky flag is still stuck, holding only a torn scrap of the page | FLAG | no | P2 | built · polish round |
| 18 | s15-empty-downloads | S15 Downloads empty | "Downloads you make show up here, ready offline." | utility | Spot 160 | A page sliding down into the phone. **Detail:** the coffee ring got there first: it is already on the screen | NOTES | no | **P1** | built · batch 3 |
| 19 | s16-empty-shared | S16 Shared with me empty | "Files your friends send you land here." | utility | Spot 160 | A passed note landing on an open notebook. **Detail:** its seal is a blank Tag sticker, so the sender is still to come | PASS | no | **P1** | built · batch 2 |
| 20 | s16-requests-row | S16 Requests row | "Requests (2)" | utility | Micro 32 | A mailbox, flag up, a note in the slot | PASS | no | P2 | built · batch 5 |
| 21 | s17-request | **S17 Requests, incoming** | "@tolu wants to send you a file" · "They won't know if you decline." | utility | Spot 160 | A passed note still folded, sealed with the sender's Tag. **Detail:** the seal is unbroken: nothing opens until you accept | PASS + TAG | no | **P1** | built · batch 2 |
| 22 | s12-first-document | S12 first document made (first scan saved) | "Added 4 pages to MTH 101 notes" | small | Spot 200 | A new notebook with the first scanned page stuck in. **Detail:** the spine already has room for the whole term (lots of blank page edges) | NOTES | no | **P1** | built · batch 3 |

## C · Capture (scan and import)
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 23 | s20-camera-ask | **S20 camera permission ask** | (system dialog; Plix pre-ask line not in deck yet) | utility | Spot 200 | The phone from the back, a privacy sticker over the lens, peeling. A notes page waits beside it. **Detail:** the lens sticker is the one peel in the piece: giving the camera access is literally peeling it off | LENS + NOTES | no | **P1** | built · batch 1 |
| 24 | s20-camera-denied | S20 camera denied (assumed state; not in Flow lab) | (needs a deck line) | utility | Spot 160 | The lens cap is on, its cord tied round the folder's tab. **Detail:** the camera's shut, so the folder's open: import is the way in | FOLDER + LENS | no | **P1** | built · polish round |
| 25 | s20-no-scanner | S20 Play services missing | "Scanning isn't available on this phone. Import a PDF instead." | utility | Spot 160 | A folder sliding a page into the phone. **Detail:** the phone's shutter is a flat Orchid 50 dot, not lit | NOTES + FOLDER | no | **P1** | built · batch 3 |
| 26 | s21-storage-full | S21 storage full | "Your phone is full. Free up space and try again. Nothing was lost." | utility | Spot 160 | The phone with pages sticking out of its top like an overstuffed folder. **Detail:** your notes page (coffee ring) sits safe on top | NOTES | no | **P1** | built · batch 3 |
| 27 | s22-too-big | S22 file over 50 MB | "That file is over 50 MB. Try a smaller one." | utility | Micro 48 | A book too thick for the mail slot, jammed halfway | SHELF | no | P2 | built · batch 6 |
| 28 | s22-password | S22 password-protected PDF | "This PDF is password-protected. Remove the password and try again." | utility | Micro 48 | One page held shut by a binder clip (no locks) | NOTES | no | P2 | built · batch 6 |
| 29 | s22-corrupt | S22 corrupt or unsupported | "We can't open that file. Try another." | utility | Micro 48 | The page has been folded into a paper boat: it isn't a page any more | NOTES | no | P2 | built · polish round |

## D · Explore
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 30 | s30-fresher-shelf | S30 Fresher shelf header | (shelf title; not in deck) | utility | Spot 240 wide × 120 tall | A full row of books. **Detail:** one small, new book leans on the others, and they hold it up | SHELF | no | P2 | built · batch 6 |
| 31 | s30-offline-banner | S30 offline banner | "Offline: your documents and downloads still work." | utility | Micro 24 | One phone with a paper plane parked on it (airplane mode) | PLANE | no | P2 | built · batch 6 |
| 32 | s30-offline | **S30/S31 search offline** | "Connect to the internet to search Explore." | utility | Spot 200 | A paper-cup phone with its string snipped, the far cup tipped over. **Detail:** your cup didn't stop working, it became a pencil cup (your stuff still works offline) | CUP | no | **P1** | built · batch 1 |
| 33 | s31-no-results | **S31 No results** | "Nobody has shared this yet. Be the first." | utility | Spot 200 | A row of books with one gap; the magnifier finds the gap. **Detail:** the page sliding into the gap is your notes page with the coffee ring (from S10) | SHELF + NOTES | no | **P1** | built · batch 1 |
| 34 | s32-unavailable | S32 hidden or removed (also W01) | "This resource is no longer available." | utility | Spot 160 | An empty punched sleeve. **Detail:** the page is gone, but its coffee ring stayed on the plastic | NOTES | no | **P1** | built · polish round |
| 35 | s32-download-failed | S32 download failed | "Download stopped at {40%}. Retry?" | utility | Micro 48 | The highlight stops at 40 %, the highlighter resting where it stopped: partial progress is kept | NOTES | no | P2 | built · polish round |
| 36 | s34-report-sent | S34 report sent | "Thanks. We'll take a look." | utility | Spot 160 | A page with a sticky flag on its edge, set on a tray. **Detail:** the flag is placed calmly, not a red alarm | FLAG | no | P2 | built · batch 6 |

## E · Publish (S40, S41) and Me › My publications
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 37 | s40-duplicate | S40 duplicate | "Someone already shared this. View it." | utility | Spot 160 | Two identical pages, one stuck on the other. **Detail:** the same coffee ring on both | NOTES | no | P2 | built · batch 6 |
| 38 | s40-limit | S40 daily publishing limit | "You've reached today's publishing limit. Try again tomorrow." | utility | Micro 48 | An hourglass, the sand all run through: it turns over tomorrow | — | no | P2 | built · batch 6 |
| 39 | s41-live | **S41 Published: live** | "It's live. Share it." | small | Spot 200 | Your notes page signed with your Tag (the hero). **Detail:** five empty tab slots along the page's top edge wait for the five student colours of E1 | TAG + NOTES + FAN | **yes** (Tag sticks on) | **P1** | built · batch 1 |
| 40 | s41-in-review | S41 In review | "In review. Usually within 24 h." | utility | Spot 160 | The page with a highlighter checking it. **Detail:** the highlighter has reached halfway down the page | NOTES | no | **P1** | built · batch 3 |
| 41 | s41-queued | **S41 queued or upload failed** | "Queued. Publishes when you're back online." / "Couldn't publish. We'll try again when your connection improves." | utility | Spot 200 | A paper plane folded from your notes, parked on a ruler runway, nose turned back for another go. **Detail:** the plane's wing still carries the Butter highlighted line from your page | PLANE + NOTES | no | **P1** | built · batch 1 |
| 42 | s41-needs-fix | S41/S60 Needs a fix | "Needs a fix: add the course code, then publish again." | utility | Spot 160 | The page with one sticky flag pointing at its empty heading. **Detail:** the flag points at the exact missing line | NOTES + FLAG | no | **P1** | built · batch 3 |
| 43 | s41-removed | S41/S60 removed or not approved | "Removed. It didn't meet our rules. See why." | utility | Spot 160 | The page slid back into a folder, private again. Calm, no red | FOLDER + NOTES | no | P2 | built · batch 6 |
| 44 | s60-empty-publications | S60 My publications empty | "Nothing published yet. Share what helped you." | utility | Spot 160 | Your Tag on an empty page, with one blank tab slot. **Detail:** the slot is Butter-outlined, waiting for your first point | TAG + FAN | no | P2 | built · batch 6 |

## F · Send (S42, S43)
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 45 | s42-no-match | S42 no handle found | "No one with that handle" | utility | Micro 48 | One passed note with a blank seal | PASS | no | P2 | built · batch 6 |
| 46 | s42-limit | S42 daily send limit | "You've reached today's sending limit. Try again tomorrow." | utility | Micro 48 | A jar of folded notes, lid screwed on until tomorrow | PASS | no | P2 | built · polish round |
| 47 | s42-offline | S42 offline | "Sending needs a connection." | utility | Micro 48 | The paper plane is held down by a binder clip on its tail: grounded until you're back online | PLANE | no | P2 | built · polish round |

## G · Leaderboard (S50, S51) and points
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 48 | s50-guest | **S50 guest** | "Share your notes to join the thank-you wall." | utility | Spot 200 | A sheet of other people's Tags in their colours. **Detail:** one kiss-cut slot is empty and handle-sized: yours | SHEET + TAG | no | **P1** | built · batch 2 |
| 49 | s50-empty-month | S50 nothing this month yet | "Be first this month." | utility | Spot 160 | A fresh sticker sheet with one Tag at the top-left slot. **Detail:** the slot it came from shows it's the first peeled | SHEET | no | P2 | built · batch 6 |
| 50 | s51-points | S51 How points work | "You earn a point when 5 people open something you shared." | utility | Spot 200 | One page, five tabs, and a single point sticker, left to right. **Detail:** the tabs are the same five colours as E1 | FAN | no | P2 | built · batch 7 |
| 51 | prf-contributor-mark | Contributor mark on profiles (FR-LDB-07) | (label, not in deck) | small | Micro 24 | A point sticker with an outlined numeral 1 and an index-tab notch | FAN | no | **P1** | built · polish round |
| 52 | prf-milestone-10 | Milestone badge 10 (FR-PRF-04, PRD P1, post-MVP) | (not in deck) | small | Micro 48 | A neat squared stack, one tab | FAN | no | P2 | built · final fixes |
| 53 | prf-milestone-50 | Milestone badge 50 | (not in deck) | small | Micro 48 | The stack is thick enough to need a binder clip | FAN | no | P2 | built · final fixes |
| 54 | prf-milestone-100 | Milestone badge 100 | (not in deck) | big | Micro 48 | It has become a ring binder, three tabs out of its edge | FAN | no | P2 | built · final fixes |
| 55 | prf-milestone-500 | Milestone badge 500 | (not in deck) | big | Micro 48 | A whole shelf section; the middle volume has your Tag on its spine | FAN | no | P2 | built · final fixes |

## H · Celebrations (the four tiers) and share cards
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 56 | t1-pages-added | **Tier 1: S12 snackbar** | "Added 4 pages to MTH 101 notes" | micro | Micro 32 | One page stack, top page Butter-edged (the new pages are highlighted) | NOTES | **yes** (page lands, 1.5 s) | **P1** | built · batch 2 |
| 57 | t3-helped | **Tier 3: helped 5 students, in-app** (FR-LDB-07) | "Your MTH 101 notes just helped 5 students 🎉" · "5 people opened them. That's a point." | big | Hero 280 | Five tabbed pages fan out of your Tag. **Detail:** each tab is the colour of a student it helped (r1-e1) | FAN + TAG | **yes** | **P1** | built · batch 2 |
| 58 | t3-card-story | Tier 3 share card 9:16 | Card 1 / Card 5 | big | Card 1080×1920 | #57 at card scale, Tag hero, headline slot above | FAN + TAG | no | **P1** | built · batch 4 |
| 59 | t3-card-feed | Tier 3 share card 4:5 | Card 1 / Card 5 | big | Card 1080×1350 | as #58, tighter | FAN + TAG | no | **P1** | built · batch 4 |
| 60 | t4-top10 | **Tier 4: top 10 this month, in-app** | "You're in this month's top 10. Thank you, @ade." | huge | Hero 312 | @tolu standing on a podium built from your stacked notes, a "10" rank sticker (outlined numerals) on a flat burst, sticker-paper confetti. **Detail:** the podium's nine index tabs plus your Butter Tag make the full ten-colour palette | FAN + TAG | **yes** | **P1** | built · batch 2 |
| 61 | t4-card-story | Tier 4 share card 9:16 | Card 2 | huge | Card 1080×1920 | #60 at card scale | FAN + TAG | no | **P1** | built · batch 4 |
| 62 | t4-card-feed | Tier 4 share card 4:5 | Card 2 | huge | Card 1080×1350 | as #61, tighter | FAN + TAG | no | **P1** | built · batch 4 |
| 63 | ldb-spotlight-banner | Spotlight at the top of Explore (FR-LDB-08, PRD P1, post-MVP) | Card 2 | big | Spot 240 wide × 120 tall | Three Tags side by side on a strip of sheet | TAG + SHEET | no | P2 | built · batch 7 |
| 64 | ldb-spotlight-card | Spotlight thank-you card | Card 2 | huge | Card 1080×1350 | One Tag, a thank-you fan behind it | FAN + TAG | no | P2 | built · batch 7 |
| 65 | prf-rank-card | Rank card (FR-PRF-05, PRD P1, post-MVP) | "You · #142 · 7 pts" (ex.) | big | Card 1080×1350 | The Tag with seven point stickers along its sheet | TAG + FAN | no | P2 | built · batch 7 |
| 66 | res-card-fresher | Resource or fresher card (Card 4) | "Somebody already shared it. Free, no account." | utility | Card 1080×1350 | A book row with the one you need tilted out | SHELF | no | P2 | built · batch 7 |
| 98 | t4-rank-hero | Rank card hero (04.01 V3 Ticket) | "#3 on campus" (Card 6) | huge | Hero 312 | #60's podium of stacked notes and confetti with **no handle and no number**: a flat burst marks where the app lays the person's live Tag chip (at 150,134, 70 tall, −8°), so any rank and any handle work. **Detail:** the podium's nine index tabs leave one colour free: the live Tag brings the tenth. Made for 04.01 V3 | FAN + TAG | no | **P1** | built · batch 9 (2026-11-04) |

## I · Me, settings, earned icons and account
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 67 | s60-guest-card | S60 Me, guest sign-in card | "You never need an account to explore or download." | utility | Micro 48 | A sticker sheet with an empty Tag-shaped kiss-cut, a pencil already resting on its handle line: your name goes here | TAG | no | P2 | built · final fixes |
| 68 | s61-empty | S61 public profile, nothing live | "Nothing published yet." | utility | Spot 160 | An open ring binder, the Tag stuck on its cover as the label. **Detail:** the rings are open and empty, ready | TAG + FOLDER | no | P2 | built · polish round |
| 69 | s62-icon-earned-1 | **S62 earned app icon 1** ("helped 100 students", threshold ex.) (FR-PRF-06) | "Earn this icon by helping 100 students." | big | Icon 108 (66 safe) | Logo-B sticker with five coloured tabs behind it. Never shows the squirrel or a lock | TAG + FAN | no | **P1** | in exploration (app-icon agent); batch 2 draft kept in `svg/` |
| 70 | s62-icon-earned-2 | **S62 earned app icon 2** (threshold TBD) | as #69 | huge | Icon 108 (66 safe) | Logo-B sticker sitting on a thick tabbed stack | TAG + FAN | no | **P1** | in exploration (app-icon agent); batch 2 draft kept in `svg/` |
| 71 | s62-icon-slot | S62 not-yet-earned slot | "62 of 100 students" (ex.) | utility | Micro 48 | A small sticker sheet: your current icon in one spot, the next spot a kiss-cut with its tab cuts already in place | SHEET | no | **P1** | built · batch 2 |
| 72 | s63-deleted | S63 account deleted (also W03) | "Your account is deleted." | utility | Spot 160 | The Tag's kiss-cut is empty and an eraser sits beside it. **Detail:** the only trace left is a few eraser crumbs | SHEET | no | P2 | built · polish round |

## J · Push notification art · cut (Mikky, 2026-11-04)
Rows #73–78 were cut. Android shows a monochrome small icon, which the logo kit already covers (`shared/brand/logo/notification/`). Numbering keeps the gap so IDs stay stable.

## K · Toast and snackbar art (micro)
Tier 1 (#56) is above. These sit at the start of a snackbar or the celebration toast component (Phase 05).

| # | ID | Toast | Copy (voice deck) | Moment | Size | Sticker | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 79 | toast-ready-offline | After a download | "Saved. It's ready offline." | micro | Micro 32 | One phone with a page in it | NOTES | no | **P1** | built · batch 2 |
| 80 | toast-queued | Publish queued offline | "Queued. Publishes when you're back online." | utility | Micro 32 | One parked paper plane | PLANE | no | **P1** | built · batch 2 |
| 81 | toast-sent | S43 sent | "Sent to @tolu and 2 others · Unsend" | micro | Micro 32 | One passed note in flight | PASS | no | **P1** | built · batch 2 |
| 82 | toast-saved | S32 Save | (button "Save"; toast line not in deck) | micro | Micro 32 | One ribbon bookmark | SHELF | no | P2 | built · batch 8 |
| 83 | toast-saved-library | S16 Save to my Library | (toast line not in deck) | micro | Micro 32 | One page sliding into a folder | FOLDER | no | P2 | built · batch 8 |

## L · Web (W01–W03)
| # | ID | Screen · state | Copy (voice deck) | Moment | Size | Sticker scene + witty detail | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 84 | w01-og | **W01 share preview, Open Graph image** (FR-SHR-02) | "Shared by @tolu on Plix" (Card 3) | utility | Card 1200×630, ≤ 100 KB | Template: page stack left, uploader's Tag sticker on it, title slot right (live text, not in the art) | NOTES + TAG | no | **P1** | built · batch 4 |
| 85 | w01-hero | W01 preview page, mobile | WhatsApp text (§4.15) | utility | Spot 240 | The resource as a page sticker, the uploader's Tag stuck on the corner. **Detail:** the size reads in the page's own ruled lines (short doc, few lines) | NOTES + TAG | no | **P1** | built · batch 3 |
| 86 | w01-unavailable | W01 hidden or removed (assumed in the Flow lab) | "This resource is no longer available." | utility | Spot 160 | A chain of paper clips, the last one bent open. **Detail:** the link literally broke | — | no | **P1** | built · polish round |
| 87 | w-404 | W01–W03 unknown link (404) | (needs a deck line) | utility | Spot 160 | A page torn out of a spiral notebook. **Detail:** the torn holes along its edge match the spiral it came from, which is still beside it | NOTES | no | **P1** | built · batch 3 |
| 88 | w02-received | W02 takedown form sent | (needs a deck line) | utility | Micro 48 | A rubber stamp mid-press, its Orchid mark already on the page | — | no | P2 | built · batch 8 |

## M · Play Store
Screenshot headlines are live text in the frame template (asset 06.01), taken from the deck. **The `*-frame` files are art layers around a transparent screen cut-out; a row is done only when Phase 06 screens are placed in it.** Store text never uses emoji (voice §3).

| # | ID | Item | Headline (from deck) | Moment | Size | Scene around the real screen | Family | Lottie | P | Status |
|---|---|---|---|---|---|---|---|---|---|---|
| 89 | store-01-hero-frame | Screenshot 1 | "One notebook. Everyone's notes." | — | Card 1080×1920 | Library screen; the notes page and phone stickers break the frame edge | NOTES | no | **P1** | frame only · **needs Phase 06 screens** (not counted as done) |
| 90 | store-02-scan-frame | Screenshot 2 | "Add pages, not files." | — | Card 1080×1920 | S12 with new pages; a page stack sticker grows beside it | NOTES | no | **P1** | frame only · **needs Phase 06 screens** (not counted as done) |
| 91 | store-03-explore-frame | Screenshot 3 | "Free to explore. Free to download. No account." | — | Card 1080×1920 | S30 Fresher shelf; a stack of books at the frame's corner, the magnifier opposite | SHELF | no | **P1** | frame only · **needs Phase 06 screens** (not counted as done) |
| 92 | store-04-tag-frame | Screenshot 4 | "People see your Tag, not your name." | — | Card 1080×1920 | S06; the Tag peeling off the sheet, bigger than the phone | SHEET + TAG | no | **P1** | frame only · **needs Phase 06 screens** (not counted as done) |
| 93 | store-05-helped-frame | Screenshot 5 | "Plix celebrates you, by name." | — | Card 1080×1920 | The tier 3 moment; the five-page fan bursting past the frame | FAN + TAG | no | **P1** | frame only · **needs Phase 06 screens** (not counted as done) |
| 94 | store-06-share-frame | Screenshot 6 | "Share what helped you." | — | Card 1080×1920 | S40/S41; a paper plane leaves the frame | PLANE | no | P2 | frame only · **needs Phase 06 screens** (not counted as done) |
| 95 | store-07-top-frame | Screenshot 7 | "Thank you, @ade. Top contributors this month." | — | Card 1080×1920 | S50; a sheet of Tags behind the phone | SHEET + TAG | no | P2 | frame only · **needs Phase 06 screens** (not counted as done) |
| 96 | store-08-send-frame | Screenshot 8 | "Send to a handle" | — | Card 1080×1920 | S42; a passed note sealed with a Tag | PASS | no | P2 | frame only · **needs Phase 06 screens** (not counted as done) |
| 97 | store-feature | Feature graphic (09.02) | "Scan. Stack. Share." (tagline, if any text) | — | Card 1024×500 | The three verbs as three stickers: phone, page stack, Tag | NOTES + TAG | no | **P1** | built · batch 4 |

## N · Subject stickers (S02 tiles, n002-s02 B+)
Added 2026-11-08 for Mikky's pick, S02 version B "Roomy grid", as **B+ · Grid with art** (`06_Mobile_App/Prototypes/versions/n002-s02/`). One micro sticker per subject the screen can show: the 10 popular tiles plus everything reachable through "Not here? Search all subjects" (the page's `ALL` list, which also covers the S02 screen's own popular, worst-case and "eco" lists). Shown at 40 dp on a white tile, so readability beats wit: none of them carries a witty detail on purpose, except Statistics (one slice pulled out). Files: `svg/subjects/<slug>.svg` + `-dark.svg`. Contact sheet: `subjects-contact.html`; check sheets `subjects-light.jpg`, `subjects-dark.jpg`, `subjects-48.jpg`.
**Generic book (no clear object):** Philosophy (Apricot, humanities) and Sociology (Aqua, social sciences). Their honest objects are people or faces (a thinker, masks, a crowd), which the set bans.

| # | ID | Subject | Where on S02 | Size | Sticker | Tilt | Family | P | Status |
|---|---|---|---|---|---|---|---|---|---|
| 99 | subjects/computer-science | Computer Science | Popular tile | Micro 40 | A laptop, </> on its screen | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 100 | subjects/medicine-and-surgery | Medicine and Surgery | Popular tile | Micro 40 | A stethoscope | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 101 | subjects/law | Law | Popular tile | Micro 40 | Scales of justice | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 102 | subjects/economics | Economics | Popular tile | Micro 40 | A rising chart with a coin | 8° | SUBJECT | P2 | built · 2026-11-08 |
| 103 | subjects/accounting | Accounting | Popular tile | Micro 40 | A calculator | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 104 | subjects/nursing | Nursing | Popular tile | Micro 40 | A sticking plaster | -30° | SUBJECT | P2 | built · 2026-11-08 |
| 105 | subjects/pharmacy | Pharmacy | Popular tile | Micro 40 | A capsule | -32° | SUBJECT | P2 | built · 2026-11-08 |
| 106 | subjects/biochemistry | Biochemistry | Popular tile | Micro 40 | A conical flask with a molecule (a six-ring) in the liquid | 8° | SUBJECT | P2 | built · 2026-11-08 |
| 107 | subjects/mass-communication | Mass Communication | Popular tile | Micro 40 | A studio mic | 12° | SUBJECT | P2 | built · 2026-11-08 |
| 108 | subjects/mechanical-engineering | Mechanical Engineering | Popular tile | Micro 40 | A gear | 12° | SUBJECT | P2 | built · 2026-11-08 |
| 109 | subjects/agricultural-economics | Agricultural Economics | Search all subjects | Micro 40 | A seedling growing out of a stack of coins | 7° | SUBJECT | P2 | built · 2026-11-08 |
| 110 | subjects/agricultural-economics-and-extension-services | Agricultural Economics and Extension Services | Search all subjects | Micro 40 | A watering can (tending what grows) | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 111 | subjects/agricultural-and-bioresources-engineering | Agricultural and Bioresources Engineering | Search all subjects | Micro 40 | A tractor | -7° | SUBJECT | P2 | built · 2026-11-08 |
| 112 | subjects/anatomy | Anatomy | Search all subjects | Micro 40 | A bone | -30° | SUBJECT | P2 | built · 2026-11-08 |
| 113 | subjects/architecture | Architecture | Search all subjects | Micro 40 | A set square with a pencil-drawn scale | 8° | SUBJECT | P2 | built · 2026-11-08 |
| 114 | subjects/banking-and-finance | Banking and Finance | Search all subjects | Micro 40 | A bank card | -10° | SUBJECT | P2 | built · 2026-11-08 |
| 115 | subjects/botany | Botany | Search all subjects | Micro 40 | A potted plant | -7° | SUBJECT | P2 | built · 2026-11-08 |
| 116 | subjects/business-administration | Business Administration | Search all subjects | Micro 40 | A briefcase | 8° | SUBJECT | P2 | built · 2026-11-08 |
| 117 | subjects/chemical-engineering | Chemical Engineering | Search all subjects | Micro 40 | A pipe with a valve wheel | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 118 | subjects/chemistry | Chemistry | Search all subjects | Micro 40 | A beaker, mid-reaction | 8° | SUBJECT | P2 | built · 2026-11-08 |
| 119 | subjects/civil-engineering | Civil Engineering | Search all subjects | Micro 40 | A hard hat | -10° | SUBJECT | P2 | built · 2026-11-08 |
| 120 | subjects/computer-engineering | Computer Engineering | Search all subjects | Micro 40 | A microchip | 10° | SUBJECT | P2 | built · 2026-11-08 |
| 121 | subjects/dentistry | Dentistry | Search all subjects | Micro 40 | A tooth | 8° | SUBJECT | P2 | built · 2026-11-08 |
| 122 | subjects/ecology | Ecology | Search all subjects | Micro 40 | A tree on its patch of ground | -7° | SUBJECT | P2 | built · 2026-11-08 |
| 123 | subjects/economics-education | Economics Education | Search all subjects | Micro 40 | A chalkboard with a rising chart | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 124 | subjects/electrical-engineering | Electrical Engineering | Search all subjects | Micro 40 | A plug and its cord | -12° | SUBJECT | P2 | built · 2026-11-08 |
| 125 | subjects/electrical-and-electronics-engineering | Electrical and Electronics Engineering | Search all subjects | Micro 40 | A light bulb | 10° | SUBJECT | P2 | built · 2026-11-08 |
| 126 | subjects/english | English | Search all subjects | Micro 40 | A quill in an inkpot | -7° | SUBJECT | P2 | built · 2026-11-08 |
| 127 | subjects/estate-management | Estate Management | Search all subjects | Micro 40 | A house | 7° | SUBJECT | P2 | built · 2026-11-08 |
| 128 | subjects/geography | Geography | Search all subjects | Micro 40 | A globe on its stand | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 129 | subjects/geology | Geology | Search all subjects | Micro 40 | A crystal cluster on a rock | 7° | SUBJECT | P2 | built · 2026-11-08 |
| 130 | subjects/history-and-international-studies | History and International Studies | Search all subjects | Micro 40 | A scroll with a wax seal | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 131 | subjects/home-economics | Home Economics | Search all subjects | Micro 40 | A saucepan with its lid on | 8° | SUBJECT | P2 | built · 2026-11-08 |
| 132 | subjects/industrial-chemistry | Industrial Chemistry | Search all subjects | Micro 40 | A factory with a striped chimney | -7° | SUBJECT | P2 | built · 2026-11-08 |
| 133 | subjects/mathematics | Mathematics | Search all subjects | Micro 40 | A protractor | -10° | SUBJECT | P2 | built · 2026-11-08 |
| 134 | subjects/medical-laboratory-science | Medical Laboratory Science | Search all subjects | Micro 40 | A sample tube | 18° | SUBJECT | P2 | built · 2026-11-08 |
| 135 | subjects/microbiology | Microbiology | Search all subjects | Micro 40 | A microscope | 7° | SUBJECT | P2 | built · 2026-11-08 |
| 136 | subjects/philosophy | Philosophy | Search all subjects | Micro 40 | Generic book in the field hue (no clear object that isn't a face) | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 137 | subjects/physics | Physics | Search all subjects | Micro 40 | A horseshoe magnet | 14° | SUBJECT | P2 | built · 2026-11-08 |
| 138 | subjects/physiology | Physiology | Search all subjects | Micro 40 | A pair of lungs | -7° | SUBJECT | P2 | built · 2026-11-08 |
| 139 | subjects/political-science | Political Science | Search all subjects | Micro 40 | A ballot going into a ballot box | 7° | SUBJECT | P2 | built · 2026-11-08 |
| 140 | subjects/psychology | Psychology | Search all subjects | Micro 40 | A brain | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 141 | subjects/public-administration | Public Administration | Search all subjects | Micro 40 | A civic building with columns | 7° | SUBJECT | P2 | built · 2026-11-08 |
| 142 | subjects/science-laboratory-technology | Science Laboratory Technology | Search all subjects | Micro 40 | A rack of test tubes | -8° | SUBJECT | P2 | built · 2026-11-08 |
| 143 | subjects/sociology | Sociology | Search all subjects | Micro 40 | Generic book in the field hue (no clear object that isn't a face) | 8° | SUBJECT | P2 | built · 2026-11-08 |
| 144 | subjects/statistics | Statistics | Search all subjects | Micro 40 | A pie chart, one slice pulled out | -10° | SUBJECT | P2 | built · 2026-11-08 |
| 145 | subjects/theatre-arts | Theatre Arts | Search all subjects | Micro 40 | A stage with its curtains drawn back | 7° | SUBJECT | P2 | built · 2026-11-08 |
| 146 | subjects/zoology | Zoology | Search all subjects | Micro 40 | A paw print | -12° | SUBJECT | P2 | built · 2026-11-08 |

## Not illustrated (on purpose)
- **Task screens:** S01 splash (logo B only), S12/S13 document and page editing, S20 scanner (system UI), S21 save sheet, S33 viewer, S40/S42 forms, S62 settings rows, A01–A04 admin. Art there gets in the way.
- **States where art would overstate it:** S05 sign-in failed, S06 handle taken (alternatives are the help), S17 decline (silent by design), S42 "isn't accepting files" (calm, no reason), S43 cannot unsend, inline field errors, sync icons (Phase 05 icon set).
- **Not ours:** the default and colourway app icons, the monochrome themed icon and the status-bar notification icon (Phase 03 logo work), tablet screenshots (P3).

## Summary (after the push cut: 91 rows; 92 with #98 t4-rank-hero; the 48 subject micros in §N, #99–#146, are counted separately)
| Moment | Rows |
|---|---|
| micro | 5 |
| small | 5 |
| big | 9 |
| huge | 6 |
| utility | 58 |
| store (no moment) | 9 |
| **Total** | **92** |

| Size | P1 | P2 | Total |
|---|---|---|---|
| Hero | 4 | 0 | 4 |
| Spot | 22 | 17 | 39 |
| Micro | 6 | 24 | 30 |
| Icon | 2 | 0 | 2 |
| Card | 11 | 6 | 17 |
| **Total** | **45** | **47** | **92** |

**Lottie (5, the contract's 4 tiers + the Tag peel):** #8 s06-tag-peel, #56 t1-pages-added, #39 s41-live, #57 t3-helped, #60 t4-top10.
**Families:** NOTES, TAG, FAN, SHELF, SHEET, PASS, PLANE, FOLDER, FLAG, LENS and BELL. The CUP family was retired when offline became airplane mode, and the hourglass, mailbox, slot and stamp micros (after Mikky's Fizz reference, `standard/11`) stand alone.

## Production order
Approved by Mikky ("all recommended", 2026-11-04). The PM moved the celebration tiers and Tag moments into batch 2.

| Batch | Pieces | Status |
|---|---|---|
| 1 · system proof | #14, #33, #32, #41, #23, #39 (6) | built |
| 2 · celebrations, Tag moments, micro, icons | #8, #57, #60, #48, #21, #19, #10, #56, #51, #79, #80, #81, #71, #69, #70 (15) | built |
| 3 · P1 spots | #16, #18, #22, #24, #25, #26, #34, #40, #42, #85, #86, #87 (12) | built |
| 4 · P1 cards and store | #58, #59, #61, #62, #84, #89–#93, #97 (11) | built |
| 5 · P2 first run and Library | #1–#7, #9, #11–#13, #15, #17, #20 (14) | built |
| 6 · P2 errors, publish, send | #27–#31, #35–#38, #43–#47, #49 (15) | built |
| 7 · P2 points, cards, Me | #50, #52–#55, #63–#68, #72 (12) | built |
| 8 · P2 toasts, web, store | #82, #83, #88, #94–#96 (6) | built |

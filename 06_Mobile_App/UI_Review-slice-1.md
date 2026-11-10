# UI review: Phase 06 Slice 1 (onboarding and the core loop)

**Inspector:** independent (did not build it) · **Date:** 2026-11-06 · **Board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/index-slice-1.html

**How it was checked**
- All 353 iframes (the 14-step journey plus 340 state frames) were rendered at board size and checked by eye. Crops were zoomed where something looked off.
- Automated checks: console errors, sideways scroll, text cut at the frame edge, sub-48 dp targets and Orchid usage per element.
- Lint: clean on all 15 slice-1 files.
- Checked against Feature_Specifications v0.6, Product_Requirements, Acceptance_Criteria, `App_Architecture.md`, the Slice 0 board and Mikky's rules.
- Frame IDs (`f0`–`f352`) follow the board's iframe order. `f0`–`f12` are the journey.

**Not re-raised (PM decisions):** S06's back arrow and guest-on-cancel, Peek replacing T2 on the first publish, and the S01 dark ground.

**Totals:** 0 blocker · 8 major · 17 minor.

## Issues

| # | Frame / screen | Issue | Severity | Fix |
|---|---|---|---|---|
| 1 | Journey step 5, S30 Explore (f4) | **Broken frame.** The shelf meta "2.1 MB · 18 pages" sits under the nav capsule, and the Tag chips (@tolu, @kemi) are cut at the bottom edge under the gesture bar. The iframe is a fixed 780 with no `fit=`, unlike the "After Back" frame. | major | Load it as the After Back frame is: `?state=guest&fit=640-780&fid=…`. Then the board resizes it so nothing sits under the nav. |
| 2 | Journey step 5 (f4); S05 report backdrop at 412 (f107, f108); S21 First document backdrop at 412 (f195, f196) | **The flow contradicts itself.** Explore shows "Finish your picks to see better matches." right after the fresher answered all 3 questions (steps 2–4). PRD and architecture say the card is only for people who skipped or arrived by link. | major | Add an S30 `picks=done` state without the card and use it in the journey and every first-time backdrop. Keep the card for the skipped and link cases. |
| 3 | Journey steps 9 and 14 (f8, f13); S05 publish/send/busy/failed (f97–f120); S41 all (f309–f340); T2 (f341–f352) | **Continuity break.** The fresher's first document is "MTH 101 notes · 4 pages · 0.7 MB" (steps 7–8, and S40 at step 13). The S12 behind the S05 publish sheet and behind S41 and Peek is the 46-page, 12-class, 8.2 MB document. A first-time viewer reads it as a different file. | major | Pass a `doc=first` S12 backdrop (the T1 `first` doc) to S05 publish, S41 peek and the journey. Use 46 pages only for later-publish states. |
| 4 | T2 Queued (f349–f352) | **A celebration for something that didn't happen.** The Orchid toast fires for a queued publish. Architecture sends T2 only on Live or In review. It also says "Queued", while every other surface uses "Waiting to publish" (FR-PUB-08 v0.6 wording). And it repeats the sheet below it ("It goes live on its own when you're back online."). | major | Drop T2 for queued: S41 Waiting to publish stands alone. If a line is wanted, use a neutral snackbar with "Waiting to publish" wording. |
| 5 | S40 Already published (f281–f284), Daily limit (f289–f292), Publishing paused (f297–f300) | **Blocked states still look publishable.** The form and the rights tick stay live, and Publish is off only because the box is unticked. That implies ticking would publish. AC-PUB-07 (identical file blocked) and AC-PUB-09 (21st refused) say it can't. | major | In these three states, disable the tick and Publish and say why next to the button. Duplicate: make "View it" the filled action. Limit and paused: the footer becomes "Done". |
| 6 | T1 worst case, 360 (f257, f258) | **The frame doesn't show T1.** The S12 title wraps to 11 lines, so no tinted page is on screen. The snackbar runs to 5 lines, against the DS rule of 60 characters or fewer. | major | Snackbar: clamp the document title to 1 line in the message ("Added 4 pages to Introduction to Organic…"), or say "Added 4 pages to this document" when the title is over 24 characters. S12 title (Slice 0 core): clamp at 3 lines. Log it as a merge request. |
| 7 | S21 Over 300 pages (f213–f216) | **The state contradicts itself.** The radio still says "Add to a document" with MTH 101 (298 pages) selected, while the button says "Save as new". | major | Switch the radio to New document with a suggested title ("MTH 101 notes, part 2"). Keep the warning line on the MTH 101 chip, and show it as unavailable. |
| 8 | Chips everywhere: S02 subjects (f17–f44), S06 handle suggestions (f129–f132), S21 target chips (f181–f220), S40 type chips (f261–f308) | **48 dp targets missing.** `.px-chip` is 32 dp tall with no expanded hit area. The segmented control has an `::after` that fills to 48; chips don't. (Owner: DS `components.css`, not this slice.) | major | DS: add a `.px-chip::after` hit area to 48 dp (the same pattern as `.px-seg__opt::after`) and keep 8 dp row gaps. Log it in `TOKEN-REQUESTS.md`. |
| 9 | Journey (f0–f13) | **System steps not marked.** Scan has a system placeholder, but the Google account picker (SYS-google, between S05 and S06) and the Android 13 permission dialog (after Allow) don't. | minor | Add two grey "System UI, not drawn" steps, as for Scan. |
| 10 | Journey step 14 (f13) | **The strip ends on the overlay.** The viewer never sees where the fresher lands after Not now or Use it. | minor | Add step 15: the S41 card ("It's live. Share it." plus Share), with Done going back to S12. |
| 11 | Journey steps 9–13 | **Four interruptions before the form.** From Publish to the form there are 4: S05, the Google picker, S06 plus the Tag moment, then SYS-perm. This follows App_Architecture, but the notification ask lands before the student has anything to be told about. | minor | Architecture call for the PM, not a slice fix. Consider asking on S41 In review or Live, where "We'll tell you when it's live" is the reason. |
| 12 | S04 Offline (f85–f88) | **Wrong field state.** The disabled search shows the Orchid focus border (both `is-focus` and `is-disabled` applied), and the typed "lag" is dropped. | minor | Don't apply `is-focus` when the field is disabled. Keep the typed query, greyed. |
| 13 | S04 Results (f65–f68) | **Junk entries for A04.** "Not listed · Keep 'lag' as you typed it" is offered for a 3-letter fragment while real matches show. Picking it would send "lag" to the A04 queue. | minor | Show Not listed only when nothing matches, or for 4 or more characters. Or label it "Not in this list?" and ask for the full name. |
| 14 | S04 Edit from Me (f89–f92) | **Odd order in edit mode.** The current pick sits below "You can change this any time in Me.", which is redundant inside Me. | minor | In edit mode, drop the helper and show the current university above the search. |
| 15 | S04 Picked and worst case (f69–f72, f93–f96) | **Row wider than the gutter.** The selected row's tinted card is wider than the search field and crosses the 16 dp gutter. | minor | Inset the selected card to the screen inset, as the S03 option rows do. |
| 16 | S06 Taken (f129–f132) | **Copy and chips disagree.** The helper names 2 handles ("Try @tolu_b or @tolu2") while 3 chips show. | minor | "@tolu is taken. Pick one of these, or try another." |
| 17 | SYS-perm Second chance (f157–f160) | **Wrong backdrop.** The backdrop is Library › Documents; architecture says the second chance is the first open of Shared with me (S16). | minor | Use S16 (or the Library Shared tab, selected) as the backdrop. |
| 18 | T1 Added to a document, 412 (f247, f248) | **A page is missing.** "Added 4 pages", but only 3 tinted pages show, with an empty band where page 50 was folded away. | minor | Frame it so all 4 new pages show (scroll so the second row is whole), or use the 3-column grid and a shorter header. |
| 19 | T2 Live (f341–f344) | **Share twice.** Share is in the toast and again as the sheet's filled button. | minor | Keep one: the sheet's Share. The toast carries the line only. |
| 20 | T2 In review (f345–f348) | **Says it twice.** The toast's "In review. Usually within 24 h." repeats the sheet ("Sent for review · We'll tell you when it's live."). | minor | Either drop the toast for In review, or move "Usually within 24 h." into the sheet and drop the toast. |
| 21 | S40 Default, Ready, Looks similar, Publishing at 360 (f261–f268, f285, f301) | **Form looks finished.** The fold leaves a 60–70 dp blank band above the footer. The form reads as ending at Subject, though Course code and University follow. | minor | Let the next field run under the sticky footer (a normal scroll cue), or add a fade at the bottom. |
| 22 | S40 Publishing paused (f297–f300) | **No duration.** The board note promises "why and for how long", but the copy gives no duration. | minor | Add the end date: "Publishing is paused until Tue 12 Nov." (example). |
| 23 | S40 Publishing (f301–f304) | **Spinner without a label; form still editable.** The button shows only a spinner, and the fields stay editable while publishing. | minor | "Publishing…" plus a spinner, as in S05 busy. Disable the fields and the tick. |
| 24 | S41 Removed "See why" (f333–f336); S41/T2 inline "How points work" (f313–f348) | **Small targets.** The inline links are 58 × 18 and 97 × 16. | minor | Pad to a 48 dp hit area, or make them text buttons on their own line. |
| 25 | S41 Live and worst case at 360 (f313, f314, f337, f338); S41 Peek at 360 (f309, f310) | **Dead space and a stray button.** On Live there's about 100 dp of empty band between the points line and Share. On Peek at 360, only a lone "Done" peeks below the moment, reading as a stray button. | minor | Size the sheet to its content. On Peek, scrim the whole sheet, or keep the S41 card's Share in view. |

## Journey verdict

- **The core story is right.** Splash → 3 skippable questions → Explore as a guest → Scan → first document → T1 → Publish → S05 → S06 → Tag moment → SYS-perm → S40 → S41 + Peek.
- **S05 lands at the right moment:** on Publish, after the first document exists, and never at launch. AC-ONB-01 holds: a guest can explore and scan without seeing sign-in.
- **Three things break the "one coherent flow" read:**
  - the broken S30 frame (#1)
  - the "Finish your picks" card after the picks were finished (#2)
  - the 4-page document turning into a 46-page one behind S05 and S41 (#3)

  Fix those three and the strip tells one fresher's story.

## What held up

- **Board:** 0 console errors, 0 failed requests, no sideways scroll. Lint clean on 15 files.
- **Copy matches the PRD and AC verbatim**, including:
  - S06 "Your Tag is how people see you: a handle, an emoji and a colour. Never your real name."
  - S05 "You never need an account to explore or download."
  - SYS-perm "Get told when someone sends you a file or your notes help people" and "Nothing else. No reminders."
  - the S20 no-scanner line, the S21 storage-full line and all three S22 refusals (AC-DOC-04)
  - S40 "Publishing shares a snapshot. Later changes stay private." and "Someone already shared this."
  - S41 "You earn a point when 5 people open it."
- **Orchid stays on budget.** It's used on:
  - the primary and filled actions, text buttons and links
  - selected chips, rows, segments and checks
  - onboarding progress, the new-page tint and the T2 toast

  App surfaces stay white and grey. The S41 status chips use status colours with an icon and words.
- **Phosphor icons only.** The Google G is Google's official mark, untouched (brand-required).
- **Nothing gamey:** the Tag moment is the one loud beat in onboarding, as intended.
- **Long data holds.** Handles wrap and never truncate, and the Tag preview grows. Long titles clamp in cards and chips. The worst-case university list wraps cleanly.
- **States are complete** against architecture for S02–S06, S20, S21, S22, S40 and S41: including first run, fallback scanner, camera ask and denied, no scanner, storage full, over 300, password and corrupt, missing field, near-duplicate, offline queue and suspended.

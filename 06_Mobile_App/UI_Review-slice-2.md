# Phase 06 · Slice 2 · independent UI review

**Inspector:** independent (didn't build it) · **Date:** 2026-11-06 · **Board:** http://localhost:10012/f/06_Mobile_App/UI_Screens/index-slice-2.html · **Hand-off read:** `UI_Screens/HANDOFF-slice-2.md`

## How this was checked

- **Every frame was captured and looked at.** All 504 frames were loaded at their own size (360 and 412, light and dark), and each one waited for its own `fitFrame` / `S2` height before it was screenshotted. The shots were laid out four to a sheet, one sheet per state (126 sheets), and every sheet was looked at by eye. Anything doubtful was re-opened at full resolution.
- **Automated checks:**
  - 0 page errors, 0 sideways scroll and 0 fit clashes (the builder's claim holds).
  - A DOM pass checked for text off the frame edge, text cut at the bottom, text under the capsule or Scan, truncation, and targets under 48 dp. Chips and Tags were credited with their DS `::after` 48 dp hit area.
  - A contrast pass over every visible text node.
  - `lint.mjs` was clean on all 21 slice files.
  - The 22 extra glyphs in `_shared/slice-2/phosphor/` are byte-identical to stock `@phosphor-icons/core@2.1.1` (checked against unpkg).
- **Not re-raised (PM decisions):**
  - Deleting a folder sends its documents back to Library.
  - Review frames show no keyboard.
  - Links into other slices show the review-only note.

## Findings

**Totals:** 1 blocker · 10 major · 18 minor.

"360" or "412" names the frame width; L and D are light and dark. Frame numbers are board order (sheet = state).

| # | Frame or screen | Issue | Severity | Fix |
|---|---|---|---|---|
| 1 | **S42 · Worst case: 10 people** · 360 L/D | The Note field is cut by the pinned Send area. Its last line ("wa, ó ṣeun púpọ̀.") is clipped, the bottom border is gone and the 127 / 140 counter is hidden. Verified at full resolution. | **blocker** | Let the sheet body scroll so the field and counter end whole above the pinned Send, or fit the frame where they're complete. |
| 2 | S42 · Worst case: 10 people · 412 L/D | The Note field scrolls inside itself, so its first line is half cut at the top border. | major | Let the field grow to 4 lines (140 characters fits), with no inner scroll and no clipped line. |
| 3 | S15 · Populated, Phone almost full, Offline · 360 L/D | `fitFrame` scrolled the list, so the storage meter has gone under the collapsed app bar. "Phone storage · 24.1 GB of 32 GB used", the "Almost full" warning and the offline banner aren't visible. Those are what define the three states. At 412 they're fine. | major | Mark the meter and banner block `data-s2-top`, as on S31 and S32, so the frame trims the end of the list and not the top. |
| 4 | S17 · Offline · 360 L/D | The frame is scrolled 56 dp, so the offline banner is out of view. Only the disabled buttons show it's offline. | major | Mark the banner `data-s2-top`. |
| 5 | S32 · Textbook · all 4 | The licence and source-link rows never appear. 360 stops at University and 412 stops at Year, so the state shows nothing that makes it a textbook. | major | For textbooks, put Licence and Source above Level and Year, or add a "Textbook · end of page" state. |
| 6 | S32 · Worst-case data · 360 L/D | The hero title is clamped with an ellipsis ("…pẹ̀lú…"), so the full title can't be read anywhere on the detail screen. | major | Remove the clamp from the S32 hero title and let it wrap in full. The DS 2-line clamp is for rows and cards only. |
| 7 | S32-share · Offline · all 4 | The reason line "Sending needs a connection." inherits the disabled item's opacity: 1.76:1 light and about 1.98:1 dark (measured). The reason is the part people have to read. | major | Dim only the label and icon. Render `.s2-menu__sub` in `ink-muted` at full opacity (≥ 4.5:1), outside the dimmed layer (`s2.css:80`). This feeds merge request 6 (P.menu disabled item with a reason line). |
| 8 | S16 · First open · 360 L/D | Under the prompt card and the Requests row there's about 150 dp of blank white down to the nav, with no shared item. The state reads as an empty list. | major | Pick a fit height or offset that lands one whole item above the bar, or let the next item's paper (not its text) sit under the bar. |
| 9 | S12-move · Moved · all 4 | The snackbar says "Moved 4 pages to CHM 102 notes", but MTH 101 still shows 46 pages and the Tue 9:00 session (pages 43–46) is still in the grid. | major | After the move, show 42 pages and remove that session. |
| 10 | S12-more · Made private · all 4 | GST 111 is now private, but the hero still shows only a full-width "Edit pages", the way a Live document does. Publish doesn't come back, so it doesn't match a private document (MTH 101: Publish + Edit pages). | major | Show Publish and Edit pages after Make private. |
| 11 | S33 · all states with the counter | The page counter is the tap-to-jump control, but its target is the visual chip only: 41–57 × 28 dp, with no 48 dp hit extension. | major | Add `px-hit` (DS `::after` 48 dp target) to `.counter` in `S33-viewer/a-pile.html:73`, or give it `min-height: var(--plix-touch-target)`. |
| 12 | S16 · Populated, No requests, Saved, Offline · 360 L/D | Same cause as #8, milder: one item, then a large blank gap before the nav, so the list looks like it ends. | minor | Same fix as #8. |
| 13 | S10-folder Worst case; S12-more Worst case · all 4 | The stacked accents on the first line (Ọ̀, Ẹ̀) touch or cross the field's top border. | minor | More top padding (`space-3`) or a taller line-height in multi-line fields. |
| 14 | S15 · Deleted · 360 L/D | The "SMA 101 past questions" title is half hidden behind the snackbar's top edge, so it reads as cut text. | minor | Fit so the snackbar lands in the gap between rows. |
| 15 | S11, S14, S15 Empty and Loading; S31 No results and Loading; S32 Loading · all | The Library nav badge "2" (and on Library, the "Shared 3" count) disappears because `navCtx` / `noCount` in `s2.js` zero it whenever `state` is empty or loading, even when only this folder or tab is empty or the screen is in Explore. | minor | Clear the count only when Shared with me itself is empty or loading; keep the nav badge otherwise. |
| 16 | S11-dialogs Rename; S12-more Rename, Subject · all | Save is on while the value is unchanged. | minor | Keep Save off until the value changes, as Create works on S10-folder. |
| 17 | Every dialog (S10-folder, S11-dialogs, S12-more, S12-move) | The cancel button says "Not now". The deck uses "Not now" only for the S05 and permission dismissals; under "Delete Past questions?" it reads like "later". | minor | Use "Cancel" in edit and delete dialogs. |
| 18 | S13 · Dragging · all 4 | The lifted page's "6" label floats below it, over the Orchid drop-slot bar and page 2's tile, and looks like a stray mark. | minor | Hide the number on the lifted page or keep it inside the tile. |
| 19 | S13 · Worst-case data · all 4 | It looks the same as Grid: pages 1–6, no 3-digit numbers and nothing that shows 300 pages, so it doesn't test anything. | minor | Open it scrolled to pages 295–300 (3-digit labels, the last session). |
| 20 | S11-dialogs · Deleted · all 4 | "Folder deleted. Its 4 documents are in Library." but none of the four is visible in the grid. | minor | Show at least one returned document in the first row. |
| 21 | S31 Results, Filtered, End; S32 Textbook; S42 Public resource · 360 | Ranges break at the en dash and leave an orphan: "2015–/2023", "weeks 1–/6", "chapters 1–/4". | minor | Keep ranges together with a word joiner (U+2060) around "–", or a nowrap span. |
| 22 | S31 · Results · all | The rows have no subject. The PRD S31 row is "type, title, course code, subject, university, pages, size, uploader"; the meta line shows "MTH 101 · UNILAG". | minor | Add the subject ("MTH 101 · Mathematics · UNILAG") or log the omission as a decision. |
| 23 | S31 · Offline · all | The filter chips stay enabled while search is off. | minor | Disable the chips offline, like the search field. |
| 24 | S32 · Downloaded · all | The deck snackbar "Saved. It's ready offline." says "Saved" while the Save bookmark next to it stays unpressed, which clashes with Save meaning "saved to Library". | minor | Voice-deck owner: e.g. "Downloaded. It's ready offline." (a copy change, not the builder's). |
| 25 | S33 · Reading, Go to page, Offline, Worst | The page art's own footer reads "Page 1 of 4" while the counter reads 1 / 18 (and 1 / 300). | minor | Match the paper footer to the document's page count, or drop the footer. |
| 26 | S33 · Opening · light | The skeleton sits on white; Reading uses the quiet grey viewer ground. | minor | Use the viewer ground behind the skeleton. |
| 27 | S33 · Reading, Zoomed, From Shared with me and the rest · 360 | The app bar title truncates with an ellipsis ("MTH 101 past questions 2015–…"), with no way to read it in full in the viewer. | minor | Two-line app bar title in the viewer, or the full title in the ⋯ menu header. Keep the full title in the TalkBack label. |
| 28 | S43 · Can't unsend | The deck says "@tolu already opened this, so it can't be unsent." PRD S43 / FR-SND-08 says "already saved it". The board note says "until they save it". | minor | PM picks one rule (opened or saved) and aligns the PRD, the deck and the note. |
| 29 | Field dialogs and S42 (S10-folder, S11-dialogs, S12-more, S33 Go to page, S34 note, S42) | The fields are static `<span>`s with no `<input>` or label association. That's fine for review frames, but TalkBack reading order and labels can't be checked yet. | minor | In the prototype step, use real inputs with `<label>` and set initial focus on the field (DS dialog rule). |


## What held up

- **No readable text under the nav or Scan, and nothing above the app bar or status bar,** in any of the 504 frames (DOM check plus eye). The app bar shows its 1 dp line when scrolled. Scrims dim the nav and Scan. Scan hides while a snackbar shows.
- **Same app as Slice 0.**
  - S14–S16 render S10's own app bar, large title and four tabs (Documents · Shared 3 · Saved · Downloads, with the underline and filled count on the selected tab).
  - S11 and S14 use S10's pile grid exactly. S12-add, S12-more, S12-move and S43 sit over the real S12, with its session dividers.
  - Explore is lit on S31–S34; Scan is hidden on S17, S31 and S32; there's no nav on S13 or S33 (App_Architecture §2.2).
- **Mikky's rules hold.**
  - Pure white or neutral dark grounds. Orchid only on Scan and the primary action, the active tab, selected states, badges, links, text buttons and New dots: 4 direct `--plix-primary` uses in the slice, all links, pressed or caret states.
  - Nothing gamey in the chrome (the only sticker is the S17 art slot).
  - Phosphor only, verified byte for byte.
  - Offline is neutral, never red. Errors and "Almost full" pair colour with an icon and words.
- **PRD content present.**
  - S12-more menu: Rename, Move to folder, Subject, Export, Share file, Make private (published only), Delete.
  - S17: sender, first-page preview, title, size, Accept tonal + Decline text, "They won't know if you decline."
  - S31 filters: Type, Subject, University, Level, Year.
  - S32: downloads, date, Download with its size, Save, Share ▾, ⋯ Report.
  - S33: page jump and share.
  - S42: handle, avatar and university in the results; the 10-person cap; the 140-character counter; Private copy / Public resource.
  - S43: "Sent to @tolu and 2 others · Unsend".
- **Worst case.** Handles wrap and are never truncated; row and card titles clamp at 2 lines as the DS allows. Non-Latin titles (Yoruba, Arabic, Chinese) render, and S34 and S42 hold at 1.3× text.
- **Copy.** The deck strings are verbatim where the deck has them. New strings are listed in the hand-off for the voice deck. No banned words (lint clean).


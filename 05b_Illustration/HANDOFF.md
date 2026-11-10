# 05b HANDOFF · Illustrator · 2026-11-04

## Delivered
| Item | Path |
|---|---|
| 05b.1 Inventory v2: 97 rows for the Sticker book style, with a family column, summary and production order | `05b_Illustration/inventory.md` |
| Skill rewritten for stickers (same name, new description) | `.claude/skills/plix-illustration-standard/SKILL.md` |
| Batch 1 generator (imports `routes/src/build.py`, adds the SHELF, PLANE, CUP and LENS parts) | `05b_Illustration/src/set.py` |
| Batch 1: 6 pieces × light and dark (12 SVGs, 3–12 KB each) | `05b_Illustration/svg/` |
| Contact sheets | `05b_Illustration/batch1.jpg`, `batch1-dark.jpg`, `batch1-48.jpg` |

Rebuild with `python3 05b_Illustration/src/set.py` from `Plix/` (plain python3). The build prints the size of each file and flags banned markup. Every file came back clean: no `<text>`, gradients, filters or opacity, and no faces or hands.

## Inventory in numbers
- **97 rows**, each tied to a screen ID, a state or an FR: 44 P1 and 53 P2.
- **By moment:** utility 61, big 10, small 6, huge 6, micro 5, store 9.
- **By size:** hero 3, spot 39, micro 36, icon 2, card 17.
- **Lottie:** 5 (the Tag peel plus the four celebration tiers).
- **Production order:** batch 1 (done) → batch 2, the 15 P1 spots → batch 3, P1 heroes, icons, micro and Lottie → batch 4, P1 cards and store → batches 5–8, the P2 pieces.
- Task screens and states where art would overstate the moment are listed as "Not illustrated", with a reason.

## Batch 1 scores
Gate (from the skill): construction · palette (Tag brightest) · tilt and ≤ 1 peel · one moment and one witty detail · reads at 48 px · dark mode · ≤ 30 KB, clean. Then a score against r1-e1 out of 10.

| # | Piece | Moment / witty detail | Gate | vs r1-e1 | What's still short |
|---|---|---|---|---|---|
| 14 | s10-empty-library | Scan your first class / the coffee ring in the scan | 7/7 | 9 | The approved r1-b1, reused as it was |
| 39 | s41-live | It's live / five empty tab slots wait for the five readers of E1 | 7/7 | 8.5 | The strongest new piece. The Tag peel crowds the right edge a little |
| 33 | s31-no-results | Be the first / the page dropping into the gap is S10's coffee-ringed page | 7/7 | 7.5 | Busy on the left. The leaning Iris book looks like it's falling |
| 23 | s20-camera-ask | Camera ask / the privacy sticker peeling off the lens | 7/7 | 7.5 | At 48 px it reads as "phone and page" more than "camera". The lens could be bigger |
| 32 | s30-offline | Connection cut / the cup phone became a pencil cup | 7/7 | 7 | The snipped string is thin at small sizes. The tipped far cup is a little vague |
| 41 | s41-queued | Queued, will retry / the wing still carries your Butter highlighted line | 7/7 | 7 | The plane's shadow wing dominates. The loop trail floats and disappears at 48 px |

**Rounds:**
1. The first build.
2. Fixed the s31 gap (it was hidden), turned the plane so its light wing is up, joined the trail to the plane, made the privacy sticker cover the lens, and thickened the string.
3. Compliance: the page tilt went from −6° to −7°, the far cup from 76° to 38°, ruler ticks to 2.4, and the small-sticker cut and shadow to 4 and (3, 4). The phone case changed from Iris to Coral, because Iris is violet beside Orchid, which style.md bans.

## Open questions for Mikky
1. **Approve the inventory?** 97 rows, P1 = 44. Should anything be cut or added before batch 2?
2. **A "Card" tier for style.md.** Share and store images (17 rows) aren't covered by hero, spot or micro. Should I add them, as hero art at exact pixels?
3. **Missing copy, so the voice deck needs these lines:**
   - the camera pre-ask, and the camera denied state (#24, an assumed state that isn't in the Flow lab)
   - the web 404 (#87) and the W02 takedown confirmation (#88)
   - the "Saved" and "Saved to my Library" toasts
   - the Fresher shelf title
4. **The offline idea changed** from "string tied as a bookmark" to "the cup became a pencil cup". The bookmark version read as still connected. Are you OK with the swap?
5. **Earned icons:** two of them, with thresholds still TBD ("100 students" is an example). Can you confirm both?
6. **Push large icons (#73–78)** are P2, and their Android size isn't verified yet. Keep them or cut them?
7. **The peel in Flutter:** it uses `<clipPath>`, which is still unverified in `flutter_svg` (as style.md says). Check it in the first build spike.

## Not done yet (by design or scope)
- PNG 1×/2×/3× exports and the Lottie files: batch 3 onward.
- The hub board: `hub/hub.config.json` is PM-owned, so it isn't edited here. **The PM should add** `inventory.md`, `HANDOFF.md` and the three batch1 sheets.
- The Decision_Log, Roadmap and TRACKER are left for the PM.

## Next agent must know
- Stop here until Mikky approves the inventory. After that, build batch 2: the P1 spots listed in `inventory.md` → Production order. Batch 2 introduces the PASS, BELL and FOLDER parts in `src/set.py`.
- Put new parts in `src/set.py` as functions that return `(silhouette, content)`, read theme colours from `T` (`build.THEME`) at call time, and don't copy anything from `build.py`.
- The coffee-ringed Sky page is the set's recurring character. Reuse it for callbacks.

---

# HANDOFF · Batches 2–4 (2026-11-04, Illustrator)
Mikky approved the inventory ("all recommended"). Push rows #73–78 are cut (Android uses the logo kit's mono icon), which leaves **91 rows**. A **Card tier** is now in `style.md` and the skill: canvases, safe zones, text slots, and the Tag ≥ 45 % of the width. `inventory.md` has a Status column per row.

## Batch 1 fixes (PM)
- **s30-offline:** redone. The phone is in airplane mode, literally, with a paper plane parked on it, and your notes are still open on the screen. It reads at 48 px.
- **s31-no-results:** the magnifier is inside the frame.
- **New check:** `bounds.mjs` (scratchpad tool, described below) found that s20 and s30 also crossed the frame, so both were fixed.
- **Every piece is now inside its backing**, except t3-helped (the approved r1-e1, 1 px of antialiasing).

## Batch 2 · 15 pieces · `batch2*.jpg`
| Piece | Score /10 | Note |
|---|---|---|
| s06-tag-peel, t3-helped | 9 | Approved r1-a4 and r1-e1, reused |
| t4-top10 | 8 | **Redone (PM):** @tolu on a podium of stacked notes, a "10" rank sticker (outlined numerals), sticker-paper confetti. Nine tabs + Butter Tag = the full palette. It no longer reads like t3, even at 48 px |
| s17-request | 8.5 | The note is sealed with @tolu's Tag, and the seal has no peel: nothing opens until you accept |
| not-permission | 8 | A desk bell with exactly two things under it |
| s50-guest | 7.5 | Three Tags (@ade, @mei, @sam, all example handles) and one empty, handle-sized kiss-cut |
| s16-empty-shared | 7 | A note thrown onto a notebook, with a blank seal |
| s62-icon-earned-1/2 | 8 | **Redone (PM):** the kit foreground paths are byte-identical at native scale (27 dp radius). Tabs and a stack sit only around the mark; an Orchid plate behind it keeps the "p" Orchid |
| s62-icon-slot | 7.5 | **Redone (PM):** a sticker sheet with your current icon and the next spot as a kiss-cut with its tab cuts showing |
| t1-pages-added, contributor mark, 3 toasts | 7 | Micro: one sticker each, all read at 48 px |

## Batch 3 · 12 P1 spots · `batch3*.jpg`
s14 saved (Butter flag bookmark) 7.5 · s15 downloads (the coffee ring got there first) 7 · s12 first document (a block of blank pages for the term) 8 · s20 camera denied 7 · s20 no scanner 7 · s21 storage full 7 · s32/w01 unavailable (the ribbon bookmark left in the gap) 7.5 · s41 in review (highlighted halfway) 8 · s41 needs a fix (a flag at the empty heading) 7.5 · w01 hero (one answer bubble filled) 7.5 · 404 (torn holes match the spiral) 8.5.

## Batch 4 · 11 P1 cards and store · `batch4*.jpg`
- **Tier 3 and 4 cards** (9:16 and 4:5): the hero scene scaled evenly onto a full-bleed ground, with the text band left empty for the template.
- **OG card** (1200×630): art on the left, text slot on the right.
- **5 store frames:** the screen is a transparent cut-out, and stickers stay in the margins or on the bezel. The device window was tightened to 600×1250 (style.md updated).
- **Feature graphic:** phone, page stack and Tag (Scan. Stack. Share.).
- **Score:** 7.5 overall. Cards are only as good as their hero, and the store layers are deliberately light.

## Tools
- `python3 05b_Illustration/src/set.py [ids…]` builds everything, or only the IDs named.
- The bounds check and the sheet script live in the session scratchpad. Re-create them from this note if needed:
  - **bounds:** render with resvg; nothing may paint in the 8-unit margin.
  - **sheets:** light, dark and 48 for a batch.

---

# HANDOFF · Batches 5–8 and PM fixes (2026-11-04, Illustrator)
**All 91 inventory rows now exist as light + dark SVG** (182 files, each ≤ 30 KB, with no `<text>`, gradients, filters or opacity). Two rows, s62-icon-earned-1/2, are **"in exploration"**: a separate app-icon agent owns them (PM), and the batch 2 drafts stay in `svg/` for reference. Every row's Status is set in `inventory.md`.

## PM fixes applied
- **t4-top10:** redone as a podium of stacked notes with a "10" rank sticker on a flat burst. It's distinct from t3, including at 48 px.
- **s62-icon-slot:** a sticker sheet with the current icon and the next spot waiting.
- **Earned icons:** the kit's paths are byte-identical at native scale, with decoration only around them. Then paused.
- **Mikky's Fizz reference (`standard/11`):** applied as thinking, not style. Four weak micros became one object doing the moment:
  - an **hourglass**, its sand run through, for both daily limits
  - a **mailbox** with its flag up for the Requests row
  - a **book jammed in the mail slot** for files over 50 MB
  - a **stamp mid-press** for W02 received

  The flat **burst** accent is used once, on t4 (a huge moment).
- **Store frames:** stickers are scaled up and stay in the margins or on the bezel; the screen is never covered.

## Batches 5–8 (P2) · sheets `batch5–8*.jpg`
| Batch | Pieces | Score | Weakest, and why |
|---|---|---|---|
| 5 · first run, Library | 14 | 7.5 | s14-removed-row (a grey flag is literal); s05 reason micros are plain on purpose |
| 6 · errors, publish, send | 15 | 7.5 | s22-corrupt (the crumple reads as abstract); s30-fresher-shelf's leaning book is small |
| 7 · points, cards, Me | 12 | 7.5 | s51-points' doodle arrows are faint; milestone stacks look alike apart from the tab count |
| 8 · toasts, web, store | 6 | 7.5 | The store layers are deliberately sparse: the real screenshot is the content |
The strongest P2 pieces: s04-university (the 🌻 in the photo slot), s06-tag-edit (the old kiss-cut, same handle, new colour), s50-empty-month, s40-duplicate (the same coffee ring twice) and the hourglass.

## Open questions for Mikky
1. **Example handles:** @ade, @mei and @sam appear on the S50 and Spotlight pieces and in store-07. Are they OK as example data? Store screenshots may need fictional handles, as the brand audit asks.
2. **The rank sticker's "10"** uses outlined Plix Sans numerals. Should style.md allow numerals as a second text exception (handles + rank)?
3. **s20-camera-denied (#24)** is still an assumed state, and the voice deck has no lines for it, the 404, the W02 confirmation, two toasts or the shelf title.
4. **The peel in Flutter** (`clipPath`) is still unverified.

## Not done (next)
- **5 Lottie files** (Tag peel + the four tiers) and **PNG 1×/2×/3× exports**: 05b.3. Not started.
- **05b.4:** the in-context hub board.
- **Hub config:** PM-owned. Please add `inventory.md`, `HANDOFF.md` and `batch1–8*.jpg`.
- **Known:** t3-helped (the approved r1-e1) spills its frame by 1 px of antialiasing. It's left as approved.

---

# HANDOFF · Polish round (2026-11-04, Illustrator)
PM review of all 91: the story rule was failing where states had been copy-pasted. Sheets: `all-light.jpg`, `all-dark.jpg` (cell 140, 13 columns, inventory order) and `all-48.jpg`. Note that `batch1–8*.jpg` predate this round.

## Changed pieces (14)
| Piece | Was | Now (one moment + one witty detail) |
|---|---|---|
| s20-camera-denied | the ask with the sticker pressed flat | the lens cap is on, its cord tied to the folder's tab: the camera's shut, the folder's open |
| not-permission-again | the desk bell again | a shop-door bell over a mail slot, a note halfway through: it rings only when something comes in |
| s42-limit | the same hourglass as s40 | a jar of folded notes, lid on until tomorrow (s40 keeps the hourglass) |
| s42-offline | phone + plane (as the banner) | the plane held down by a binder clip on its tail |
| s32-download-failed | phone + page | the highlight stops at 40 %, the highlighter resting where it stopped |
| s32-unavailable | bookshelf with a gap | an empty punched sleeve: the page is gone, its coffee ring stayed |
| w01-unavailable | a copy of s32 | a chain of paper clips, the last one bent open: the link broke |
| s03-looking-for | paper, page and book cover | a ring binder with four dividers, one already pulled out |
| s63-deleted | a blank kiss-cut | the kiss-cut plus an eraser and a few crumbs |
| s06-tag-edit | a new Tag beside a blank kiss-cut | the new Tag stuck over the old one, the old 🌻 peeking out |
| s61-empty | a Tag on a blank sheet | an open ring binder, the Tag as its label, the rings empty |
| s22-corrupt | a crumpled blank sheet | the page folded into a paper boat: it isn't a page any more |
| prf-contributor-mark | a blank tabbed page | a point sticker with an outlined numeral 1 |
| s14-removed-row | a grey flag | the flag still stuck to a torn scrap of the page |

- **Bookshelf:** now used only by s31-no-results and s30-fresher-shelf.
- **Store screenshots:** renamed `store-0N-*-frame`. Their rows say "frame only · needs Phase 06 screens" and aren't counted as done.
- **Numerals:** allowed as a second text exception in `style.md` (numerals only, outlined Plix Sans ExtraBold).

## Count
91 rows: **81 done**, 8 store frames waiting on Phase 06, 2 earned icons in exploration.

## Still weak (next polish, if wanted)
s60-guest-card (a blank pill) and the four milestone stacks, which differ only by tab count. Neither was on the PM's list.

## Final fixes (PM, after the polish round)
- **s60-guest-card:** a sticker sheet with an empty Tag-shaped kiss-cut and a pencil resting on its handle line: your name goes here. Done with shapes only.
- **Milestone ladder:** each step changes in kind, not just in tab count. 10 is a neat stack, 50 is held by a binder clip, 100 has become a ring binder, and 500 is a shelf section with your Tag on the middle spine. All four read apart at 48 px.
- The `all-light.jpg`, `all-dark.jpg` and `all-48.jpg` sheets are re-rendered. The count is unchanged: 81 done, 8 store frames, 2 icons in exploration. **Stopped here as asked.**

### 2026-11-04 · #98 t4-rank-hero (made for 04.01 V3)
- **New piece:** `svg/t4-rank-hero.svg` and `-dark.svg`. Function `t4_rank_hero` in `src/set.py`, BATCH9. Build only this piece with `python3 05b_Illustration/src/set.py t4-rank-hero`.
- **Scene:** the t4-top10 scene with no handle and no number seal. A flat burst marks where the app lays the live Tag chip (at 150,134, 70 tall, −8°).
- **No existing piece changed:** md5 of every other SVG is identical before and after.
- **Inventory:** row #98 added in §H; the summary is now 92 rows. The gallery is rebuilt.
- **Note:** the brief named `routes/src/build.py`, but the t4 scenes live in `src/set.py` (build.py holds the primitives), so the variant went there.

---

# HANDOFF · -slot variants: no baked handle (2026-11-06, Illustrator)
**Why:** some art had "@tolu" baked in, but the screens show the signed-in person (e.g. @ifeoma). Request: `06_Mobile_App/UI_Screens/HANDOFF-slice-3.md` → Art requests.

**What:** 13 new pieces × light + dark = **26 SVGs**, all named `<original>-slot(-dark).svg`. **No original file changed** (md5 of all 184 old SVGs identical before and after). Each piece is the original scene with its Tag sticker swapped for an empty **Tag slot**: a Tag-shaped kiss-cut (radius 0.32 h, Orchid 50 / dark Orchid 800, 1.8 cut hairline), the set's existing "your Tag goes here" mark (s50-guest, s63). T4 keeps #98's flat burst. No `<text>`, gradients, filters or opacity; 1.3–6.8 KB each.

**Build:** `python3 05b_Illustration/src/set.py` (BATCH10 in `src/set.py`: `drop_tag`, `slotted`, `slotted_card`). It also writes **`svg/slots.json`**, the machine-readable spec for Flutter and the screens (a partial build merges into it).

## How to place the live Tag
- Lay the DS Tag sticker (`.px-tag-sticker`, chip 28 dp × scale) **centred on the slot centre, at −8°, at the slot's Tag height**. Chip scale = Tag height ÷ 28.
- **Units:** app art is in dp at the master width (312). Scale everything by `rendered width ÷ 312` (T3 shows at 280 dp → ×0.897). Cards are in px.
- The drawn kiss-cut is **1.8 × the Tag height** wide, narrower than the shortest real chip (a 3-letter handle is ~1.86 h), so the live chip always covers it. If the chip is wider than **max chip width**, step its scale down (the T4 long-handle rule).
- **Cards:** short handles land under style.md's "Tag ≥ 45 % of card width" (e.g. @jo ≈ 37 %). The share template may raise the chip scale up to the max chip width.

| File (`svg/`) | Replaces | Frame | Slot centre (% of frame) | Tag height (chip scale) | Tilt | Max chip width | Mark (w × h) |
|---|---|---|---|---|---|---|---|
| `t3-helped-slot` | t3-helped | 312×280 | 156, 170 (50%, 60.71%) | 76 (×2.714) | −8° | 280 | kiss-cut 136.8×76 |
| `t3-card-story-slot` | t3-card-story | 1080×1920 | 540, 1215.4 (50%, 63.3%) | 216.3 (×7.725) | −8° | 888 | kiss-cut 389.4×216.3 |
| `t3-card-feed-slot` | t3-card-feed | 1080×1350 | 540, 939 (50%, 69.56%) | 228 (×8.143) | −8° | 936 | kiss-cut 410.4×228 |
| `t4-card-story-slot` | t4-card-story | 1080×1920 | 522.9, 1084.5 (48.42%, 56.48%) | 199.2 (×7.115) | −8° | 853.8 | burst (t4-rank-hero scene) |
| `t4-card-feed-slot` | t4-card-feed | 1080×1350 | 522.8, 803.2 (48.41%, 59.5%) | 200.2 (×7.15) | −8° | 901.7 | burst (t4-rank-hero scene) |
| `s60-empty-publications-slot` | s60-empty-publications | 312×220 | 198, 160 (63.46%, 72.73%) | 50 (×1.786) | −8° | 196 | kiss-cut 90×50 |
| `s41-live-slot` | s41-live | 312×220 | 196, 160 (62.82%, 72.73%) | 54 (×1.929) | −8° | 200 | kiss-cut 97.2×54 |
| `prf-rank-card-slot` | prf-rank-card | 1080×1350 | 540, 765 (50%, 56.67%) | 228 (×8.143) | −8° | 936 | kiss-cut 410.4×228 |
| `ldb-spotlight-card-slot` | ldb-spotlight-card | 1080×1350 | 540, 939 (50%, 69.56%) | 222 (×7.929) | −8° | 936 | kiss-cut 399.6×222 |
| `s17-request-slot` | s17-request (sender) | 312×220 | 150, 107.4 (48.08%, 48.8%) | 48 (×1.714) | −8° | 268 | kiss-cut 86.4×48 |
| `s61-empty-slot` | s61-empty (profile owner) | 312×220 | 104, 112 (33.33%, 50.91%) | 34 (×1.214) | −8° | 176 | kiss-cut 61.2×34 |
| `w01-hero-slot` | w01-hero (uploader) | 312×220 | 196, 158 (62.82%, 71.82%) | 50 (×1.786) | −8° | 200 | kiss-cut 90×50 |
| `w01-og-slot` | w01-og (uploader) | 1200×630 | 392.8, 402.4 (32.74%, 63.87%) | 91 (×3.251) | −8° | 422.4 | kiss-cut 163.8×91 |

- **T4 on screen** already uses #98 `t4-rank-hero` (slot at 150, 134, 70 tall, −8°), so there's no `t4-top10-slot`. The T4 cards now use the same scene, so the card matches the screen the person shares from.
- **s41-live at 40 dp** (T2 toast): don't overlay a chip there, since it would be about 7 dp tall. The bare slot reads fine.
- The `-slot` aria titles carry no handle either ("Someone wants to send you a file", "Shared on Plix", "Thank you. Top contributors this month.").

## Checks · sheets `batch10.jpg`, `batch10-dark.jpg`, `batch10-48.jpg`, `batch10-live-chip.jpg`
- **Live-chip proof** (`batch10-live-chip.jpg`): every slot overlaid with a long (@ifeoma, Coral) and a short (@jo, Aqua, dark) Tag at the spec. The kiss-cut is fully covered in all 26 and the chip sits where the old Tag sat.
- **Real size:** viewed at 160 dp (compact empty state), 280–320 dp (T3, S41) and on full cards, in light and dark. Dark uses the Orchid 800 slot on the Orchid 900 ground, and the cut edge stays white.
- **Gate:** construction ✓ · palette ✓ (the live chip is the Tag colour; nothing in the art competes) · tilt and ≤ 1 peel ✓ (the slot pieces have none; the Tag's peel went with it) · story ✓ · 48 px ✓ (it reads as "object + empty spot") · dark ✓ · ≤ 30 KB and clean ✓.
- **vs r1-e1:** with the live chip, each scores the same as its original (t3 9, s41 8.5, s17 8.5, s60 7.5, cards 7.5). **Bare, they score about 6**, because the hero is missing by design. Ship them only with the chip on top.

## Other baked handles found (not slotted, for the PM)
| Piece | Handle | Why it's left |
|---|---|---|
| `s06-tag-peel` (r1-a4, approved), `s06-tag-edit` | @tolu (yours) | The peel and the "new Tag over old" are the action, and an empty slot can't be peeled. **If S06 shows a live preview next to the art, the art contradicts it.** Fix options: cut the art when a preview is on screen, or render the scene live in Flutter with the real Tag |
| `s50-guest`, `s50-empty-month`, `ldb-spotlight-banner` | @ade, @mei, @sam | A crowd of other people, used as example data (open question #1 from batches 5–8) |
| `store-04/05/07/08`, `store-feature` | @tolu, @ade… | Marketing frames. Fictional handles are fine there, per the brand audit |
| `s63-deleted` | none | Already an empty kiss-cut |
| `t4-top10` | @tolu | Superseded on screen by `t4-rank-hero`. Kept for links |

**Not edited:** `06_Mobile_App/` (the screens still point at the old names, so switching to `-slot` is the screens agent's job), `inventory.md`, the gallery, the hub and TRACKER.

---

# HANDOFF · Subject stickers for S02 B+ (2026-11-08, Illustrator)
**Ask (Mikky via PM):** he picked S02 version B "Roomy grid" and wants an illustration on every subject tile so the tiles are quicker to read.

## Delivered
| Item | Path |
|---|---|
| Generator, SUBJECT family (imports `set.py`'s `mic`, copies nothing) | `05b_Illustration/src/subjects.py` · `python3 05b_Illustration/src/subjects.py [slugs…]` |
| 48 subjects × light + dark = 96 SVGs, 0.9–1.9 KB each, no `<text>`, gradients, filters or opacity | `05b_Illustration/svg/subjects/<slug>(-dark).svg` |
| Contact sheet, light and dark, every sticker at 96 dp and 40 dp | `05b_Illustration/subjects-contact.html` |
| Check sheets (skill tools) | `subjects-light.jpg`, `subjects-dark.jpg`, `subjects-48.jpg` |
| Inventory §N, rows #99–#146, and the SUBJECT family row | `inventory.md` |
| **B+ · Grid with art** in the version switcher (A, B and C unchanged) | `06_Mobile_App/Prototypes/versions/n002-s02/index.html?v=BP` |

## Coverage
48 = the page's `ALL` list: the 10 popular tiles plus everything "Not here? Search all subjects" can return. It also covers every name in the S02 screen's own data (popular, worst case, the "eco" results). The slug is the name in lower case with runs of other characters turned into `-`, so a Flutter lookup is the same one-liner.
**Generic book (2):** Philosophy (Apricot) and Sociology (Aqua). Their honest objects are faces or crowds (a thinker, masks, people), which the set bans. Theatre Arts uses curtains rather than masks for the same reason.

## Style (micro tier, held across all 48)
One object, cut edge 4, flat shadow (3, 4) in Orchid 300 (dark `#2A0C28`), no backing, light from the top left, one shade shape on the right side. Tag colours only, with paper in cream or Neutral 50, ink Neutral 900 and metal Neutral 300/400. Iris, Sky and Night are kept small or used as glass (the ballot box was moved from Sky to Apricot, and the generic book from Iris to Apricot). Tilts are ±7–32°, never 0. `</>` on the laptop is drawn as strokes. **Wit:** readability beats it at 40 dp, so the only detail is Statistics' slice pulled out of the pie.
**Gate:** construction ✓ · palette ✓ · tilt ✓, no peel ✓ · one object ✓ · reads at 40 and 48 px ✓ (`subjects-48.jpg`) · dark ✓ · ≤ 30 KB and clean ✓ · inside the 64 frame (resvg bounds check; anatomy, civil engineering, English and watering can were pulled in after round 1). **Against r1-e1:** 7.5 as a set. A micro can't carry a story, but the stickers are consistent and readable. Weakest: Microbiology (the microscope is busy at 40 dp), Chemical Engineering (the valve on a pipe reads more "plumbing" than "chemical") and Psychology (the brain is a soft blob).

## B+ layout decision
- **Art top-left at 40 dp, label below.** I compared it with art on the left and the label on the right at 360 dp. In that layout the label column is about 80 dp wide, so "Accounting", "Biochemistry" and "Mechanical Engineering" break mid-word. Stacked, every label keeps the full tile width, and the worst-case names wrap to 2–3 lines.
- The 48 dp image is pulled 4 dp up and to the left, so the object's edge lines up with the label (the file has air around it for the cut edge and shadow). Tiles: 12 dp padding, 8 dp between art and label, 8 dp gap, 16 dp screen inset; each row is as tall as its tallest label. Tiles are white with a `line-strong` hairline. **Selected** = white + a 2 dp `selected-border` outline (the card/row width) + a 20 dp Phosphor `checkCircleFill` in the top-right corner. No purple fill.
- **Search field** ("Not here?…" and the search bar): white with a 1 dp `line-strong` hairline, and the DS Orchid outline on focus (PM note: clean whites, no grey fills).
- **B's 136 dp hero art is dropped in B+:** ten stickers plus a hero would be art on art, and it gives back the height the taller tiles need. B is untouched.
- The bench's version control is now chips (4 options; the DS segmented control is for 2–3).

## Checks
Every state (none, 2, 3 + disabled, search, no results, worst case) in light and dark at 360, 402 and 412. 72 screenshots (top and scrolled to the end), checked by eye: art crisp, not clipped, aligned with the labels. Keyboard focus ring visible. A 4th tap on a full grid is blocked. 0 console errors and no sideways scroll at 1440×900 and 390×844 (page and contact sheet). Lint clean on both HTML files.

## Open for Mikky
1. **The Orchid budget:** each sticker's flat shadow is Orchid 300 (the set's language), so a full grid shows ten small Orchid shadows on white. If that reads as too much pink on S02, a neutral shadow variant for in-app micros would need a style.md change (his call, not made here).
2. Should Philosophy and Sociology stay generic, or should we find a non-face object for each?

## Not done
- Nothing in `06_Mobile_App/UI_Screens/`, `_shared`, the DS or the other `versions/` folders was touched. If B+ is picked, the S02 screen and Flutter need the art wired in by their owners.
- Hub config, TRACKER and Decision_Log are left for the PM.

# n023 · S03 "What are you looking for?" stickers (2026-11-09)

Four new resource-type stickers, light and dark, in `svg/looking-for/` (generator `src/looking_for.py`, same `sticker()` construction as `svg/subjects/`: cut edge 4, flat shadow (3, 4), no backing, shading on the right, Tag colours, no text).

| File | Moment | Witty detail |
|---|---|---|
| `past-questions` | three years of exam papers in a bulldog clip | the same line is highlighted on every paper |
| `lecture-notes` | the Sky notebook page with the coffee ring | the last line sags off the rule to where the pencil stopped |
| `textbooks` | a fat set text on a thinner book | its only tab is still on page one |
| `study-materials` | a folder stuffed past shut | one rubber band holding it together |

**Gate:** construction yes · palette yes · tilts in range, no peel · one moment, one detail · reads at 48 yes (`past-questions` is the busiest) · dark yes (object colours unchanged, shadow #2A0C28) · 2 to 5 KB, no `<text>`, gradients, filters or opacity · inside the frame (resvg bounds check). Against r1-e1: about 7.5 to 8, by eye.

An arch on the past-questions clip read as a padlock, so it's a flat bulldog clip. Live on S03 as a bento under n023; n028 is reviewing the tile size. `inventory.md` isn't updated: the older `s03-looking-for` spot (ring binder) is unused now but left in place.

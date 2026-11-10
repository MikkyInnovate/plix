# PM updates

The PM checks every agent's output against `Agent_Deliverables.md` ("done when") and the quality bar. It does not build. It sends fixes back to the worker and calls Mikky only for a review, a decision or a blocker. Newest entries go at the bottom.

## Quality bar for every deliverable
1. **Complete:** every file in the agent's rows exists, plus its `HANDOFF.md`.
2. **True:** no invented links, numbers or quotes. Anything unchecked is marked "unverified" and anything guessed is marked "assumed".
3. **On brief:** respects the locked facts (Plix, Tag, Scan. Stack. Share., no streaks, celebrate people, no AI look, no Nigerian clichés, global, MVP whole, Clastro later).
4. **Sharp:** decisions and lessons, not filler. Plain English, short sentences, tables where they help.
5. **Visible:** renders cleanly in the hub at http://localhost:10012.

### 19:03 · Kick-off
- Running: UX Flow agent (Phase 02 Flow lab + audit).
- Starting: Brand platform (P1c) and Name protection (P1d), in parallel.
- Next: review each one as it lands, then call Mikky to approve the brand platform before inspiration starts.
- Risks: three agents at once is heavy on Pro, so no more agents start until these land.

### 19:08 · P1d Name protection: reviewed, passes
- **Complete:** 05-name-protection.md has all 5 sections plus an unverified summary, and HANDOFF.md has a P1d section. ✅
- **True:** spot-checked the domain claims via RDAP. plix.study and getplix.app show no record, and plix.app is registered, which matches the report. Things it couldn't reach (official trademark registers, X, TikTok, prices) are marked unverified. ✅
- **Gaps (accepted, not sent back):** the official trademark databases block automated search, so a lawyer search is the real fix, not more agent time. Only 12 of the 30 budgeted web calls were used.
- **Needs Mikky:** what to buy or claim. This is batched with the brand-platform review so he's called once.

### 19:09 · P1c Brand platform: reviewed, passes
- **Complete:** all 12 sections are there (purpose to open questions), and the 25/50/100-word boilerplates are counted. HANDOFF has a P1c section. ✅
- **On brief:** no streaks or guilt, AI and Nigerian clichés banned, the Tag is the hero, the mascot isn't designed, and "Free" is visible. 8 hard visual rules for directions. ✅
- **Sharp:** the one-liner "One notebook. Everyone's notes." Four personality traits: Useful, Sharp, Generous, Proud of you. ✅
- **Flag:** "Clastro is blue-led" comes only from the Clastro skill's description and is marked as such. It gets checked at the colour pick (P4a).
- **Needs Mikky:** approve the platform and answer 8 open questions (5 of them change PRD wording). Also the name-protection buy list. Calling him now.

## Ready for review
- Brand platform: http://localhost:10012/#brand-research (04-brand-platform.md)
- Name protection: same page (05-name-protection.md)

### 19:13 · Phase 02 Flow lab: reviewed, passes (one fix sent back)
- **Complete:** index.html (Flow map, Walkthrough, Coverage), UX_Flow_Audit.md (5 High, 17 Medium, 12 Low) and HANDOFF.md. 20 flows reach 39/39 screens and 62/62 MVP FRs. The agent's test clicked all 443 hotspots with 0 failures. ✅
- **PM check:** loads inside the hub with 0 console errors and no sideways scroll at 1440 or 390. ✅
- **Sent back:** FR-PRF-06 (alternate app icons) was added to the PRD after the agent started, so it's missing from the Lab. The agent is adding it now.
- **Hub fix (PM):** the hub server only read its config at startup, so the new sections (Deliverables, PM updates, Flow lab, brand research) weren't showing. Restarted it.
- **Needs Mikky:** walk the 20 flows and tick Validated, and decide the 5 High audit findings and the 19 "assumed" behaviours.

### 19:14 · Flow lab fix: verified
- FR-PRF-06 (app icon picker plus the "earned" icon branch) is now in F19. Coverage is 39/39 screens and 63/63 MVP FRs. The re-test passed all 454 hotspots. ✅
- New audit item M18: an earned icon is never taken back, so it's based on running totals ("helped 100 students"), not "top 10 this month". Goes to Mikky with the other findings.
- All agents are idle. Waiting on Mikky for: brand platform approval and 8 questions, the 5 High audit fixes, and the name-protection buy list.

### 19:25 · Approvals applied, P2 started, nav preview
- Mikky approved the brand platform, all 8 answers and the High audit fixes. PRD is now **v0.4** (FR-DOC-02, FR-ONB-06, FR-PUB-08, FR-PRF-06, §11 FCM, §13a product language; AC-DOC-02b, AC-NOT-01, AC-PUB-10). Logged in the Decision Log.
- **Running:** P2 Inspiration agent (about 80–100 credited references in 9 groups).
- **Built (PM session):** `02_PRD/flows/navigation.html`, an interactive bottom-nav preview (guest/member, badges, offline, option A vs B, light/dark, Scan → save sheet → toast). 0 errors, no sideways scroll at 390.
- **Open for Mikky:** pick nav option A or B, the Medium/Low audit items, the 19 "assumed" behaviours, and the name-protection buys.

### 19:36 · P2 Inspiration: reviewed, sent back (fixes requested)
- **Delivered:** 173 images across 9 groups, plus _index.md and HANDOFF. The og:image share-card set (24 real cards) and Wrapped, Strava, Things and Linear are strong. ✅
- **Fail (credits and sharpness):** 77 files are Dribbble or gallery search-result grids, credited only as "designers in each shot". That breaks the credit rule and the thumbnails are too small to judge. **Sent back:** replace them with individual shots carrying exact designer and URL credits.
- **Fail (on brief):** a "streak" celebration reference, and streaks are banned. **Sent back:** delete it and label the AI-glow og images as "format reference only: banned look".
- Group 01 identity is thin (14), so it's being topped up. Mikky isn't called until the fixed board passes.

### 19:43 · Parallel push (Mikky: "deploy agents to work together to buy time")
- **Domain:** useplix.app is the working domain (no RDAP record, so likely free; Mikky buys it). plix.app stays the one to pursue later.
- **Started:** the Tech Feasibility agent (07 pre-work: PDF append engine and licence, scanner, icon switching, links, push, size budget) and the UI Research agent (Phase 04 steps 1–2: 150–200 real-app screens in 11 categories). Neither depends on brand picks.
- **P2 inspiration:** the agent handed back with its fixes only staged. Sent back to finish them all now (credited single shots, grids and streak deleted, group 01 at 18+).
- **Load:** 3 agents running, the Pro ceiling. Nothing more starts until one lands.

### 19:46 · P2 Inspiration v2: partly passes, last pass sent
- ✅ All grid screenshots and the streak references are gone. 32 single credited images added (Dribbble shots with designer and URL, OGimage.gallery, Brand New, Pentagram). Group 01 is now 24. Banned-look og images are labelled.
- ❌ Group 08 campus-print is **empty** (Dribbble's verification wall). 04 (10) and 06 (9) are thin. **Sent back:** fill 08 from fontsinuse, Pentagram, Brand New and credited Unsplash photos; bring 04 and 06 to 12 or more; stop the background harvest script.

### 19:48 · 07 pre-work Tech feasibility: reviewed, passes
- **Complete:** 10 sections, a 17-item risk register, a stack table, 10 open questions and sources. HANDOFF written. ✅
- **True:** PM checked the key claim on pub.dev: pdfrx_engine (MIT, v0.9.0) does document combining (`doc.pages = [...]`), `createFromJpegData` and `encodePdf`. ✅ Unverified items are listed (FCM, sqflite, Supabase Storage RLS, pdfrx size).
- **Big news:** the #1 risk drops. A free MIT PDF engine can append pages, with PdfBox-Android (Apache-2.0) as the fallback. Syncfusion is a last resort.
- **Needs Mikky:** reword AC-DOC-03a, keep source JPEGs, fallback scanner camera permission, emoji font, test device and package id, Syncfusion registration.

### 19:52 · P2 Inspiration v2 final: passes
- **152 individual references.** 01=24, 02=13, 03=10, 04=17, 05=9, 06=15, 07=21, 08=15, 09=28. No grid screenshots or streak refs left (PM grep). Every file is credited to a designer, studio, site or photographer (Commons licence noted). The harvest script is stopped. ✅
- **PM contact sheet:** real single pieces (Brand New identities, badge systems, avatar systems, real campus posters, lanyard and ID photos, og cards). Banned looks are labelled format-only. ✅
- **Thin:** 05 stack-paper (9). Acceptable, because the directions step draws the Stack device itself.
- **Needs Mikky:** flag what he loves and hates before directions start. Calling him.

## Ready for review
- Inspiration board: http://localhost:10012/#brand-inspiration
- Tech feasibility (6 questions): http://localhost:10012/#tech

### 19:53 · Phase 04 UI references: partly passes, top-up sent
- **Delivered:** 178 images across all 11 categories, from Play listings of about 40 apps, with index and HANDOFF. ✅
- **Gap:** most are store marketing frames, not raw in-app screens (the workflow wants actual product experiences). Auth, feedback states, real leaderboard and celebration screens, onboarding chip pickers and save sheets are thin.
- **Sent back:** a 40–60 image top-up from raw sources (F-Droid, GitHub READMEs of open-source apps, developer.android.com system UI, m3.material.io), plus a raw/marketing column in the index.

### 20:02 · Phase 04 UI references top-up: accepted with known gaps
- 230 images: 178 marketing frames, 35 raw in-app (F-Droid, developer.android.com), 17 M3 spec diagrams. The index has a Type column. ✅
- **PM fix:** deleted one "best streaks" reference (streaks banned) and labelled the habit chart format-only.
- **Known gaps (accepted for now):** real leaderboard and celebration screens, raw empty, error and offline states, profile, onboarding chip pickers. Automated sources are exhausted. Best fix: Mikky screenshots these states from real apps on his own phone (WhatsApp, Telegram, Spotify, Strava, Drive), or fill them at Phase 04 step 3.
- All agents are idle. Waiting on Mikky: inspiration love/hate flags and the 6 tech questions.

### 20:08 · P3 started (Mikky: "I love them, we need more and faster, what's next")
- Inspiration accepted as a whole (no hates flagged).
- **Running (3, the Pro ceiling):**
  1. **P3 Directions** (strongest model): 3 directions applied to 6 real assets each (icon on a home-screen row, celebration card, OG card, Tag/Plix ID, app screen with nav B, flyer), plus 6–10 extra references per direction ("we need more"), a brand-system document with PDF exports, and a recommendation.
  2. **Voice and tone guide** (13.09): rules, tone by moment, a 70+ line copy deck.
  3. **Flow lab v0.4 update:** nav B, app shortcuts, the H1–H5 fixes, wording.
- Next for Mikky: pick a direction. Then P3b logo concepts and the P4 colour/type picks.

### 20:11 · Voice and tone (13.09): passes, one fix sent
- 390 lines: a 139-line copy deck keyed to screen IDs, a tone dial with 4 celebration tiers, 17 do/don't pairs, banned words with replacements. Example numbers are marked. ✅
- **Conflict sent back:** it moved the notification ask to "after the first publish or request", which contradicts approved H2 (right after Tag creation). Fixing now.
- **Proposals for Mikky:** "Waiting to upload" becomes "Waiting to publish"; no exclamation marks in the product; leaderboard leads with "helped N students"; at most 1 push per hour.
- 20:11 Voice and tone fix verified: the permission ask follows H2 (right after S06). 9 open questions remain for Mikky. ✅

### 20:17 · Flow lab v0.4: passes
- 21 flows (new F21: long-press shortcuts), 39/39 screens, 63/63 MVP FRs. Agent test: 490/490 hotspots, 0 errors, no sideways scroll at 390, 768 or 1280. ✅
- PM check: loads in the hub with 0 errors at 1440 and 390. Validated ticks are kept. ✅
- Nav B, H1–H5 and wording are applied. Audit items are marked resolved. 2 new "assumed" items (shortcut hidden until there's a document; removal push copy).

### 22:40 · Session wrap-up
- **Decisions today:** mascot = squirrel; brand colour = squirrel orange/rust lead (final, distinct from Clastro and Strava); working domain useplix.app.
- ❌ **P3 Directions agent stalled** (no progress for 10 minutes) and produced nothing. Re-run it next session with the orange brief, split into smaller jobs. See `HANDOFF.md`.
- No agents are running. The hub is still up on :10012.

### 23:04 · P3 Directions re-run in parallel (3 agents)
- Shared brief: `03_Brand_Identity/brand/directions/BRIEF-P3.md` (same 7 assets, sizes, file names and sample data for each).
- d1 rust + navy (stack device) · d2 orange + paper (scan device) · d3 russet + crisp neutrals (share/sticker device). Each agent exports PNGs as it goes, so a stall can't lose everything.
- PM next: check each one, then assemble the brand-system document (project-hub template) with PDFs and call Mikky to pick.

### 23:24 · d2 "Marked" (orange + paper): passes
- All 7 PNGs at exact sizes, plus direction.md, 8 credited refs, sources and tokens. PM contact sheet: strong and product-grade. Scan-corner device, highlighter on people's numbers and "Free", Roboto Serif + Onest (both OFL, diacritics pass). ✅
- Lead #FF8A1F (distinct from Strava and Marigold, ΔE 15+), text-safe Chestnut #A34700 (6.07:1). ✅
- Risks noted by the agent: cream + serif + orange is close to a common template look; the dark icon edge on a dark wallpaper; brackets get busy at 24 px. Raise with Mikky.

### 23:27 · d3 "Peel & pass" (russet + crisp neutrals): passes
- All 7 PNGs at exact sizes, plus direction.md, 8 credited refs and sources. PM contact sheet: bold and ownable. The Tag is a die-cut sticker. Empty dashed cut-outs count the students helped (only real numbers). Unbounded + Onest (OFL, diacritics and ₦ pass). ✅
- Lead Russet #A6521E (white 5.46:1), text-safe #86401A (7.60:1). Strava distance comes from shade and usage (hue only 5° apart). Watch that.
- Risks: Unbounded is wide, so tabs need to scroll at 1.3× font scale; the QR codes are stand-ins.

### 02:21 · d1 "Fore-edge" passes · P3 document assembled
- d1: all 7 PNGs, plus direction.md and 7 refs. Rust #C0432B (white 5.15:1), navy ink, Noto Sans Display condensed + Inter (OFL, glyphs checked with fontTools). The stack-edge device carries real counts. ✅
- **PM assembled** `brand/directions/index.html` (project-hub template, chrome locked, only tokens changed): cover → 3 sheets per direction (board, shared moments, in the wild) → recommendation. 11 sheets, 0 errors, no sideways scroll at 390. PDFs: all (11 pages) plus one per direction (3 pages each).
- **PM recommendation:** d1 Fore-edge as the system, plus d3's die-cut Tag stickers for share moments and d2's highlight on people's numbers.
- **Needs Mikky:** pick. Calling him.

### 02:33 · Colour first
- Mikky was struggling to pick a whole direction, so the decision is split: **colour first**, then the graphic style.
- Built `brand/colour-pick/index.html` (hub → Brand → Colour pick). It shows Rust, Squirrel and Russet on an identical icon, Library screen, buttons and celebration card, in light and dark, with the real squirrel's fur and the "must not look like" swatches. 0 errors, no sideways scroll at 390 and 1440.
- **Needs Mikky:** pick 1, 2 or 3.

### 02:37 · Colour explorer
- Mikky asked for more colours. Built `brand/colour-pick/explore.html` (hub → Brand → Colour explorer). It has 24 colours in 4 groups: deep and earthy, rich and warm, bright and loud, and wildcards (including blue). Clicking a colour recolours the same app mock live, in light and dark. The page auto-builds a text-safe button shade and a dark-mode accent, and checks contrast plus OKLab distance (flagged when ΔE is under 9) to Strava and Clastro Marigold and Blue.
- Stars plus "This or that" duels settle the pick two at a time. 0 errors, no sideways scroll at 390.

### 02:40 · Black & white option
- Mikky floated going black and white. Added it to the explorer as its own group, "your Tag is the colour": the celebration cards take the person's Tag colour, and dark mode flips to white. No errors.
- PM view: a strong idea that fits the brand platform (people are the brightest thing; a scan is ink on paper). Risks: the icon could look generic, it's colder for students, and it needs a strong logo and mascot to carry recognition.

### 02:49 · P4a colour: Orchid built
- Mikky picked **Orchid #B04FA8** with a natural orange squirrel. Logged in the Decision_Log, PICKS, BRIEF, brand-platform rule 5, animal-ideas, README and TRACKER.
- Built the system in code: an OKLCH ramp (11 steps), plum-tinted neutrals (14), status colours, squirrel fur (4), 10 Tag colours (colour-blind closest pair ΔE ≥ 4.2), 10 contrast pairs (all AA, lowest 4.64), Material 3 light and dark, approximate CMYK. Wallpaper dynamic colour is off.
- Board: 9 sheets, 0 errors, no sideways scroll at 390. PDF exported. Fixed the ramp and M3 table overflow after the first look.
- **Needs Mikky:** approve the palette. Next: re-pick the graphic direction in orchid, then the logo (P3b).

### 02:55 · P4b type: font picker
- Mikky (palette okay) asked to pick fonts now. Glyph-checked about 90 Google Fonts with fontTools, by subsetting ẹọṣńụịƙɗ and their capitals plus checking tabular numbers.
  - Full passes: Unbounded, Onest, Inter, Noto Sans Display, Roboto Serif, Noto Sans, Montserrat, Anton, Fira Sans, Merriweather, Noto Serif/Display.
  - Popular fails: Bricolage, Outfit, Sora, Figtree, DM Sans, Geist and Manrope (missing ṣ or the dotted vowels).
- Built `brand/font-pick/index.html`: 14 pairs in 3 groups on the same orchid specimen (wordmark, hero, celebration card, Library, leaderboard with tabular numbers, real Yoruba, Igbo and Hausa names), with stars and This or that. 0 errors, no sideways scroll at 390.
- Next after the pick: `foundations/typography.md` (scale, Flutter TextTheme, licences), then logo P3b.

### 02:56 · P3b logo started
- One background agent (Brand Designer, logo-designer + project-hub) is building 4 routes in orchid: A stack p, B Tag sticker, C scan corner, D squirrel-tail p (fur orange as the single accent).
  - Letterforms are drawn as paths, so the routes don't depend on the font pick.
  - Each route gets app icons (light, dark, mono), the notification icon, the favicon and a shelf test with generic stand-ins.
  - Output goes to `03_Brand_Identity/Logo/concepts/`. The hub section is added (shows "waiting" until files land).
- In parallel, Mikky picks fonts in the font picker. The final wordmark gets tuned to the picked type.

### 02:58 · Type: Onest flaw found
- Mikky is looking at Onest (one family). A visual check at 120–200 px found that **Onest's capital Ƙ (U+0198) is drawn identical to K**, with no hook ("Ƙasim" reads "Kasim"). Inter, Noto Sans, Fira, Unbounded, Noto Sans Display, Montserrat and Roboto Serif all draw the hook.
- The cmap check had passed it because the glyph exists but its design is wrong. Lesson: glyph checks must be visual too.
- Proposed fix: a "Plix Sans" build of Onest with ƙ/Ƙ removed (renamed per the OFL if needed), falling back to Noto Sans for those two letters. Note added in the picker.
- **Correction (03:03):** a zoomed check shows Onest's Ƙ *does* have a hook, but only a tiny flick (visible in bold at 150 px+). At regular and UI sizes it reads as K. The fix stays the same. Comparison page: `font-pick/hausa-check.html`.

### 03:34 · Plix Sans built · logo agent resumed
- The two-font fallback (separate Noto Ƙ face) rendered inconsistently in headless Chromium. Replaced it with **one real font file, Plix Sans**: static Onest instances (400/500/600/700/800) with U+0198/U+0199 swapped for Noto Sans glyphs, built with fontTools.
  - Renamed to Plix Sans. Onest's OFL declares no Reserved Font Name; renamed anyway.
  - Credits in name ID 10. Both OFL texts are included.
  - Output: `brand/foundations/type/fonts/` (TTF for Flutter, WOFF2 for web).
  - Verified: the hooked Ƙ renders on hausa-check.html.
- The logo agent hit the 5-hour usage limit mid-run. Resumed after the reset; it's continuing from its saved state.

### 03:44 · P3b logo concepts delivered · ready for review
- Agent delivered 4 routes (A Stack p, B Tag sticker, C Scan corner, D Squirrel-tail p): 36 path-only SVGs, 84 PNGs, a 14-sheet document, per-route PDF and ZIP plus the full set, concepts.md and Logo/HANDOFF.md (5 open questions).
- PM check: all 14 sheets render, 0 errors, 0 failed requests. Contact sheet matches the template. Small-size verdicts are honest: A becomes a plain P below 32, C reads as a scanner and blurs at 16, D breaks at 24.
- Agent and PM agree on **B, Tag sticker**: the logo is the product's own object (the frame for every Tag), it's the only tilted silhouette on the shelf, and it holds at 24 and 16 px.
- Skill bug reported: project-hub svg-to-png.mjs gives broken PNGs (file:// images blocked). The agent used a patched copy in concepts/src/. Fix in the skill later.
- **Needs Mikky:** pick a route (and the font: A Plix Sans / B Inter).

### 04:02 · Logo picked: B Tag sticker
- Mikky: "I love this." Logged in the Decision_Log and PICKS. Mikky asked where the squirrel fits; proposed the "logo = the sticker, squirrel = the one who hands them out" system. Next: P3c mascot routes. Font pick still pending.

### 04:06 · P3c squirrel started · P4b type built
- Mikky: "go ahead". The squirrel agent (P3c) is running: 3 character routes (sticker-built, expressive line, chunky icon-grade), each with hero, expressions, celebration card, empty state, earned icon and silhouette test. Hub section added.
- PM built the P4b type system inline with Plix Sans as the working pick: typography.md, type.tokens.json (15 M3 roles), a 7-sheet board (glyphs, scale, screens, 1.3×, poster, Flutter/web), a fonts ZIP (TTF + WOFF2 + both OFL texts) and a PDF. 0 errors, no sideways scroll at 390.
- **Needs Mikky:** confirm Plix Sans (or Inter).

### 04:07 · Workflow: Phase 05b added
- Mikky asked for a custom-illustration phase. Added **05b** to the Roadmap, Agent_Deliverables (5 steps: inventory → style → production SVG/Lottie → in-context review → hand-off), Plix_Workflow (appended with Mikky's words, the original text untouched), the Decision_Log and the `05b_Illustration/` folder.
- Timing: starts after the squirrel route pick, alongside 05, and must land before 06 screens are final.

### 04:19 · P3c squirrel routes delivered · ready for review
- 3 routes (01 Sticker-cut, 02 Ink line, 03 Chunky): 36 path-only SVGs, PNGs with pixel tests, an 11-sheet document, per-route PDF and ZIP plus the full set, routes.md and HANDOFF.md (4 open questions). PM check: 11 sheets, 0 errors.
- PM view: all three are clean and on-brand (orange only on the squirrel, the Tag is the hero). They're first-round routes, so the character still needs polish (personality, proportions) after the pick. 02 leans fox at a glance, as the agent also flagged.
- Agent and PM recommend **03 Chunky**: the only one that reads at 24 px and in solid black, which the earned icons need. It borrows 01's die-cut border and peel in sticker mode.
- **Needs Mikky:** pick a route. The earned icon (full squirrel vs squirrel holding the logo sticker) and the name come later.

### 04:21 · Mascot: 02 Ink line picked → polish round
- Mikky sent 02 twice. Locked as Option A (02 plus the fox fix plus a chunky small-size version). Logged in the Decision_Log and PICKS.
- Drift caught: the route-02 sheet copy says "hand @tolu **her** Tag". The house rule is they/them for people whose pronouns aren't known, so this is being fixed.
- Resumed the same mascot agent (keeps its context) for the polish round.

### 04:30 · Squirrel polish delivered · Mikky inspo saved
- Polish round (02 Ink line) delivered: `mascot/character/`, 6 sheets, 0 errors.
  - Fox fix with a before/after silhouette test.
  - Turnaround (front, 3/4, side, back).
  - 5 revised expressions: cheering arm bent with an open paw, "sorry" softened, sleepy curl kept.
  - Chunky small-size version (108 dp, 48, 24 and mono).
  - In use.
  - "Their Tag" copy fixed in routes/ too, with PDFs re-exported.
- Mikky shared inspiration: Pinterest pin 434667801535374083 → Dribbble shot 4405136 "Squirrel". Saved to `mascot/inspiration/` (GIF + still) with `_index.md`. **Creator not verified** (Dribbble blocked automated access, and the pinner isn't necessarily the artist).
- Note for Mikky: the inspo is flat, no-outline and chunky (closer to route 03 and our small-size version) with big eyes. Our pick, 02, is ink-line. Need to confirm which qualities he wants.

### 2026-11-04 · 05b: illustration standard set
- Mikky set the bar with 3 Pinterest pins: a flat geometric squirrel, Duolingo's Duo owl, and a Duolingo-style dog. Saved them to `05b_Illustration/standard/` with honest credits; creators are **not verified**, and 02 and 03 are Duolingo IP. `_index.md` turns them into a 7-point measurable bar plus a "never take" list (green, owl, the Duo eye shape, guilt).
- Tools installed in `Plix/tools/`:
  - `sheet.mjs`: browser-free SVG contact sheets. It rendered 61 SVGs in about 1 s; the agent's browser render had timed out.
  - resvg-js, svgo, lottie-web.
  - Python `lottie` 0.7.2.
- Project skill `.claude/skills/plix-illustration-standard` holds the bar, colours, bans, tools and gate.
- Mascot full-set agent **paused**. It produced 41 new SVGs (12 expressions, 10 poses, 8 × Tag, 6 anim keys, usage) but no sheets, md or exports yet.
- Gap check of the full set against the bar fails on 4 of 7 points:
  - the head is about 30% of the height;
  - the eyes are small dots, so the expressions all look alike;
  - there's a black outline;
  - the 10 poses share one torso.
  
  It passes on shapes, single read and finish. The flat small-size version is the closest thing we have to the bar.
- **Decision needed from Mikky:** keep ink line or rebuild flat. Recommendation: rebuild flat from the small-size version, keeping 02's face, tail and personality.

### 2026-11-04 · Squirrel style: option A (rebuild flat)
- Mikky said "go" to the recommendation: rebuild the squirrel flat, with no outline, a big head and big eyes that act, keeping 02's face, tail and personality.
- Resumed the mascot agent with a first-proof scope: hero plus 3 expressions plus a 48 px version, scored against the 7-point bar, and saved to `05b_Illustration/standard/05-flat-proof.jpg`. **Stop for Mikky's review before the full set is redone.**

### 2026-11-04 · Flat proof landed (PM check)
- 5 pieces in `character/svg/flat-*.svg` and a comparison at `05b_Illustration/standard/05-flat-proof.jpg`. The agent scored itself 7/7.
- **PM score: 5/7.** It passes on head size, the eyes, no outline, the 48/24 silhouettes and single read: a big step up, with real appeal and nothing Duolingo-like.
- Two points still fall short:
  - **(5) Gesture:** all 5 face front and are near-symmetrical, so happy and sorry barely lean.
  - **(7) Finish:**
    - The arms are stiff capsules ("sausages").
    - The tail is a thin tube, when it should be the biggest, plushest mass.
    - The light rim runs round every edge and reads like a second outline.
    - The tongue isn't a palette colour.
- Proof shown to Mikky with a round-2 fix list. Waiting on his OK before round 2 and the full set.

### 2026-11-04 · Round 2 (cute and fun), PM check
- Mikky's brief: "something cute and fun to look at."
- Round 2 is better: three-quarter poses, a bigger head, blush, a wink, a jump, a big tail, and the light rim is gone.
- Still short of the bar:
  - The muzzle and pouches overlap the eyes and read as a moustache.
  - The brows look cross.
  - The tail is a chain of bubbles.
  - The hero's arms are tangled.
- Round 3 sent: simplify the face (one clean head shape, ink-oval eyes with highlights, tiny nose and mouth, no brows), make the tail one smooth path, and uncross the arms.
- Risk: code-drawn SVG may hit a ceiling against Duolingo-grade hand illustration. If round 3 doesn't clear it, offer Mikky a hand-drawn finishing pass (his own in Figma, or a commissioned illustrator).

### 2026-11-04 · Mascot shelved, switching to an illustration system
- Mikky after round 2: drop the mascot and illustrate the whole product instead. Stopped the agent mid-round 3 (`flat.py` may be half-edited; the squirrel files are archived, not deleted).
- PM view: a strong call. It removes the Duolingo comparison, avoids the ceiling on code-drawn characters, and fits "celebrate people": the user's Tag becomes the character.
- Watch-out: generic "corporate people" illustration (big-limbed purple people), which reads as AI or stock.
- Next: 3 routes on 3 test screens (Library empty, "helped 5 students", Create your Tag), then Mikky picks.
- Routes agent started: 3 routes × 3 screens, in `05b_Illustration/routes/`, with a hub section added.

### 2026-11-04 · Illustration routes landed (PM check)
- 9 SVGs, a brand document, a ZIP and a contact sheet in `05b_Illustration/routes/`. The agent's pick is route 1, Sticker book.
- PM view:
  - Clean, on-brand, and the Tag is the hero throughout.
  - Strongest pieces: r3-e1 (Tolu holding her Tag up, the most "cute and fun") and r1-b1.
  - Weak pieces: r1-a4 (empty dashed box), r3-a4 (clumsy grip), r3-b1 (purple hair, drifting toward corporate Memphis).
  - The 🌻 reads as a brown blob when small.
  - Route 1 alone is tidy but low on fun.
- PM recommendation: "sticker people", a merge of 1 and 3. Objects as stickers for everyday screens; people drawn as die-cut stickers for the celebration peaks. One language, with emotion where it counts.
- Still open: the 48/24 px checks, dark mode, and rewriting the illustration-standard skill for the winning route.

### 2026-11-04 · New object rendering bar (pin 441352832256333449)
- Mikky sent a screenshot of r1-e1 next to a new pin: dimensional object icons with grain-stipple shading and hard cast shadows (pinner "alienzv", creator not verified). Saved as `standard/07-pin-…jpg` and added to `_index.md` as the object rendering bar.
- PM reading: route 1 (objects/stickers) is the direction, rendered at that pin's level. Next to it, ours look flat and like icons.
- Routes agent resumed for r1v2 (b1, e1, a4) with dimension, grain, cast shadows, a real sunflower, no social badges, and A4 as a peel-off sticker sheet.
- Tech flag: `flutter_svg` doesn't render SVG filters, so grained art ships as WebP at 2× and 3×. Lottie loops stay flat.

### 2026-11-04 · r1v2 landed (PM check)
- 3 pieces in `routes/svg/r1v2-*`, a new sheet in `routes/index.html`, and the ZIP updated. The agent's own score is about 60–70% of pin 07. **The PM agrees: about 6/10.**
- Better than v1: real dimension, grain in the shadows, hard cast shadows, a real sunflower, and one story per piece (the coffee ring, 5 student-coloured pages, the missing Butter swatch).
- Still short of the pin:
  - The perspective is inconsistent (oblique skews, not one isometric grid).
  - The cast shadows are huge near-black blocks; the pin's are tinted and smaller.
  - The core shadows are black or plum, where the pin shifts hue (dark red on orange).
  - The peels are weak.
  - The Tag reads as a cushion more than a sticker.
- PM view: code-drawn SVG is hitting its ceiling a second time (the squirrel went the same way). The honest path to beat the pin: code provides the construction and compositions, then a hand finishing pass (Mikky in Figma or Illustrator, or a commissioned illustrator). Put to Mikky.

### 2026-11-04 · Style picked: flat Sticker book (v1)
- Mikky chose flat v1 over 3D v2. Next: polish the 3 v1 pieces plus a style spec (`05b_Illustration/style.md`), then the P1 set.
- **Paused by Mikky** mid-round 3. The resume notes are in `05b_Illustration/routes/HANDOFF.md`.

### 2026-11-04 · Round 3 finished (main session)
- Done: r1-e1 (5 Tag-tab pages fanning from @tolu), r1-a4 (peel-off sheet, Butter swatch missing), flat two-ring sunflower, v1 copies kept, **r1-b1 tightened** (the coffee ring on the page also shows in the phone's scan; highlighter now fully visible), `r1-final.jpg` / `-48` / `-dark` re-rendered, ZIP refreshed (15 SVGs).
- **`05b_Illustration/style.md` written** (05b.2 draft): construction numbers, palette, story rule, tiers, do/don't.
- Open, for Mikky: approve round 3 + style.md; the sunflower shows twice in A4 (Tag + spare sticker); real dark mode isn't designed yet (rule proposed in style.md).
- Next after approval: rewrite `inventory.md` for stickers, rewrite the `plix-illustration-standard` skill (still squirrel), then the P1 production set.

### 2026-11-04 12:3x · PM takeover: 4 agents launched (Mikky: "PM take over, update every 15 min")
- Illustrator (05b): inventory → about 100 rows, skill rewrite, batch 1 (6 pieces, light + dark).
- Icons (P4c): icons.md, custom + nav-filled SVGs, icon sheet.
- Logo identity (P4): final logo files, adaptive/themed/notification icons, colourways JSON, logo.html.
- UI research (Phase 04): categorise 231 refs, analysis, per-screen picks, interaction guidelines.
- Queued: P4d design system (launches when icons + logo land). PM ticks every 15 min.

### 2026-11-04 · Phase 04 evaluation delivered (PM verified)
- 230 refs copied into 11 categories + `_non-ui` (44). Reference_Analysis, Selected_References (39 screens: 17 covered, 16 partial, 6 gaps), UI_Interaction_Guidelines and HANDOFF are all present. Counts match the files on disk.
- Gaps: S50 Leaderboard (brand-defining), S63, W01–W03. Riskiest partials: S21 save sheet, S06 handle check, S02 multi-select.
- A gap-fill agent was launched (cap: 30 new real-app references).

### 2026-11-04 · Illustrator + logo delivered (PM verified)
- **05b:** inventory is 97 rows (44 P1 / 53 P2) with a family column and batches 2–8. Skill rewritten (no squirrel). Batch 1 has 6 pieces with light and dark (dark files really differ), 3–12 KB. PM view: s10, s41-live and s31 are strong. s30-offline is weak (the cord reads as string) and s31's magnifier leaves the frame, so both were sent back. Batch 2 (~15 P1) started.
- **P4 logo:** the kit is in `shared/brand/logo/` (symbol, wordmark, lockups, adaptive, themed, notification, favicon, 512). 14 colourways at ≥ 3.88:1, plus `logo.html`. PM looked at the 512 icon and the lockup: clean.
- Hub: added "Logo: final", updated the Illustration and UI references sections.
- Waiting on Mikky: inventory, logo colourways + 3 logo questions, 5 illustration questions.

### 2026-11-04 · PM tick
- Icons (P4c): 100 files, sheet rendered at 1280/375, 6 custom + 10 nav (filled/outline). Spot-check: one stroke family, and the logo B peel carries into Tag/Me/Scan. Coherent, no steer needed. Waiting for the hand-back.
- Illustrator: batch 2 just started (12 SVGs on disk, no new ones yet).
- Gap-fill: 0 new references yet (231 on disk), just started.
- P4d waits for icons to hand back (logo is done).

### 2026-11-04 · Icons delivered, P4d launched
- P4c verified: Hugeicons 4.4.0 MIT (verified on pub.dev, LICENSE and repo), 1.75 stroke, 77 names checked, 6 custom + 5 nav pairs, sheet at 1280/375 with no errors. Added to the hub.
- Questions for Mikky: Hugeicons Pro (recommend no), M3 indicator pill (recommend no), whether Me shows your own Tag.
- **P4d design system launched** (tokens in 3 tiers, Flutter + CSS exports, celebration spec, DS sheet, CHANGELOG, plix-design-system + plix-brand-asset-builder skills).

### 2026-11-04 · Stacked lockup delivered (PM verified)
- 5 stacked SVGs + PNGs, sheet 06 in logo.html, colourways v1.1.0 marked approved. PM preview: the sticker is centred over the custom wordmark and reads clean.
- PM call: keep the icon mark at 27 dp radius (46.9 dp ink box). That's 1 dp under the 48 dp logo minimum the kit set itself, invisible on a phone, and Mikky asked for smaller.
- Logo identity (P4) is now complete.

### 2026-11-04 · PM tick
- Illustrator: 66 SVGs (33 pieces, light + dark). Batch 2 has 15 pieces plus sheets, and W01/404 pieces from batch 3 have started. Strong: s06-tag-peel, s17-request, not-permission, the earned icons. Steered: t4-top10 is too close to t3-helped, s62-icon-slot is an empty box, and the earned icons must use the untouched logo symbol at the new 27 dp fit.
- Design system: tokens.json is on disk (1 file), early.
- Gap-fill: 0 new references after about 23 min. If there's still nothing at the next tick (30 min), it gets checked as stuck.
- Logo P4 and icons P4c are done and approved.

### 2026-11-04 · Mikky's 4 pins
- Saved and credited as `05b_Illustration/standard/08–11`.
- Pin 10 ("Lil guy" cute app icons): "cook this, three versions". **New App Icon agent** launched for the alternate (earned) app icons in 3 versions (flat sticker buddies / soft gloss / bold Tag colours). The main icon is untouched. Gradients are allowed for app icons only, as an exception.
- Pin 11 (Fizz student-card icons): "just inspo" for the illustrator, so the witty-object thinking was sent over. The style is unchanged. s62-icon-earned is paused for the app-icon agent.

### 2026-11-04 · Illustration set: 91 drawn (PM verified, polish round sent)
- 91 light + 91 dark on disk. 0 over 30 KB, 0 `<text>`, 0 gradients. Sheets for batches 1–8.
- PM review of the full sheet: the family is consistent, but about 20 pieces are near-duplicates (camera ask/denied, notification ask ×2, hourglass ×2, offline ×3, bookshelf ×5), 6 read nearly empty, and the 8 store pieces are empty phone frames (they need Phase 06 screens and aren't counted as done). Sent back for one polish round.
- PM recommendation to Mikky: allow outlined numerals as a text exception, and the handles @ade/@mei/@sam are fine (a global mix).

### 2026-11-04 · Gap-fill delivered (PM verified)
- 256 references (+26), all real shipped products captured logged out (Duolingo leagues, Chess.com, Lichess, Kaggle, Monkeytype, Codewars; Figma/Goodreads/Spotify/Internet Archive web pages; Discord username check; Notion/Evernote clippers). Contact sheet: `04_UI_Research/gapfill-sheet.jpg`.
- Coverage 23/15/1 (S01 is the only gap). Still unsourced: a leaderboard that ranks *thanks* rather than performance, and a pinned "You" row. These are original-design opportunities for Phase 06.
- Phase 04 is waiting on Mikky's approval.

### 2026-11-04 · PM tick
- Design system (P4d): 57 files, the `plix-design-system` skill exists, and the S50 Leaderboard test screen is rendered at 375/1280. Spot-check: "Thank you, @handle" ranking, a podium of Tag chips, a pinned "You" row, and the Me tab showing your Tag (as Mikky asked). Light and dark both clean. On track.
- App icons: 124 files, compare.jpg made (3 versions × 6 + main). Spot-check: all three read as one family with the main icon; v1 flat matches the illustration style; v3 is the boldest. Agent still in its review rounds.
- Illustrator: polish round in progress (no changed SVGs yet).

### 2026-11-04 · App icons: cut applied (PM verified)
- 3 cut icons moved to `app-icons/_cut/`. A "Kept set" sheet (15 + main, light and dark) is in index.html. The agent proposes 6 for v1, all earned. That conflicts with the PRD (1–2 earned) and with PM rec "4 free + 2 earned", so it's pick #1 for Mikky.

### 2026-11-04 · Design system + illustration polish delivered (PM verified)
- P4d: tokens.json v0.1.0 (3 tiers, light/dark, haptics, celebration), 74/74 contrast pairs ≥ 4.64, build.mjs → CSS + Flutter (not compiled: no Flutter SDK here), index.html sheet, celebration.md, CHANGELOG, lint, and the plix-design-system + plix-brand-asset-builder skills (tests in `_tests/` lint clean). The lint flags on index.html are document chrome or code samples, not product UI. Added to the hub.
- PM defaults for the small P4d questions: dark status containers as proposed; tier-2 toast art = 05b `s41-live`; the earned-icon copy line is drafted by PM per voice-and-tone; thresholds wait on the app-icon pick.
- 05b polish: 14 redrawn, 81/91 done (8 store frames wait for Phase 06, 2 earned icons in exploration). Still weak: s60-guest-card and the milestone stacks, sent back.
- Hub: "On this page" shortened (one line per doc, or ≤ 10 top-level sections), per Mikky "too long".

### 2026-11-04 · 05b illustration set complete for now (PM verified)
- s60-guest-card and the 4 milestones are fixed. The milestones change kind (stack → clip → binder → shelf) and read at 48 px. 83/91 are done, the 8 store frames are waiting for Phase 06, and the earned icons are covered by the app-icon set.
- Held until Mikky approves the design system: 05b.3 exports (PNG 1–3×, Lottie for the 4 tiers + Tag peel) and 05b.4 in-context review, which both use its tokens and motion.

### 2026-11-04 · Illustration gallery page + DS v0.1.1
- New `05b_Illustration/gallery.html` (built by `src/gallery.py` from inventory.md): 91 cards in 12 app areas, each with ID, screen, copy, tier, scene + witty detail, and a light/dark switch. Tested at 1280/375 with 0 errors, 0 broken images, no sideways scroll. The hub's Illustration section now opens it. Re-run the script after art changes.
- DS v0.1.1: the Ship Six thresholds, no gloss, earned-icon copy "You earned the {icon} icon 🎉" + "Use it / Not now", contrast 74/74. Waiting on Mikky's approval.

### 2026-11-04 · All agents delivered, PM ticks paused
- App icons final: 11 kept (flat v1 + bold Tag v3), gloss in `_cut/`, Ship Six marked picked.
- Done today: logo P4, icons P4c, design system P4d (pending approval), Phase 04 references, 05b set (83/91 + gallery), alternate icons.
- **Blocked on one thing: Mikky approves the design system.** Then: 05b.3 exports + Lottie, 05b.4 in-context review, Phase 05 components + App_Architecture.

### 2026-11-04 · Hub sidebar dropdowns + DS docs site started
- Hub: groups are now collapsible (current group open, others remembered), old explorations moved to "Archive", "ready" labels dropped.
- Mikky rejected the brand-sheet format for the design system, so the DS docs-site agent was launched (`shared/design-system/docs/`).

### 2026-11-04 · PM tick
- DS docs site: 6 files (scaffolding). App architecture: 0 files yet (reading inputs). Brand assets: no meta.json yet (both agents ~10 min in, reading the audit and skill). Nothing to steer yet.
- Steer 1: the gallery reads `asset.json` (the skill's format) as well as `meta.json`.
- Steer 2 (licensing): 15-02 rendered with Apple Color Emoji, which isn't licensed for brand use. Both asset agents told to use Noto Color Emoji (OFL) and note the licence. 15-02 quality otherwise strong (40 emoji × 10 Tag colours, sizes 22–64).

### 2026-11-04 · Button redesign started
- Mikky's reference: a liquid pill (pin 858709853990355810), saved in `shared/design-system/buttons/refs/`. PM flagged that it conflicts with the no-glow/no-gradient rule and the "no gloss" call. A button-lab agent is building 4 versions (A liquid, B tamed liquid, C flat rim, D sticker press) at `buttons/index.html`, in the hub as "Buttons (pick)".

## 2026-11-04 tick: DS docs site in the hub
- Done: the design system docs site (30 pages) is now Hub → Design system, with no files listed under it.
- Running: brand assets 33 asset.json (up from 23); button lab sampling the reference colours.
- You: approve the architecture and the design system; the button pick comes when the lab lands.

## 2026-11-04 tick: button lab landed
- Done: button lab, 4 versions (A Liquid, B Tamed, C Flat rim, D Sticker press), 0 errors at 1280/375, labels ≥ 4.5:1. Opened for Mikky.
- PM recommends D + C rim on Scan only.

## 2026-11-04 tick: P5 digital handed back
- 16 digital assets A/B built, gallery live (0 errors). Steered: 01.10 drifted (new colourways), now Ship Six. PM picks A/B on each so Mikky stays at 3 picks.
- Running: digital finalising PM picks; print+merch; button A1-A3.

## 2026-11-04 14:15 tick
- Assets: 33 asset.json + 7 meta.json, 513 files touched in 15 min (active). PM picks not applied yet (0/30); 01.10 fix pending.
- Steered print agent: 16.02 headline margin, empty card half, duplicate @tolu.
- Buttons: A1-A3 not on the page yet (agent resumed ~5 min ago).
- DS docs + architecture: done, waiting on Mikky.
- 14:2x: button lab A1/A2/A3 landed (0 errors, labels ≥ 4.64:1). Opened for Mikky. PM recommends A2.
- Mikky picked A2. Button lab building 3 shadow versions (S1 Grounded, S2 Tight glow, S3 Lift).
- Print+merch handed back: 15 assets A/B (15.x, 16.x, 05.01/02/08, 10.01-05 + 10 mockups). Steered: 10-01 mockup empty laptop slab; PM picks + finals. Emoji fallback bug forwarded to digital agent. Defaults: QR draft until domain, 12 presets approved, 15.01 uses 05b helped art.
- Button shadows S1/S2/S3 landed (0 errors). Opened for Mikky. PM recommends S1 (+ half vignette).
- Mikky picked S3 Lift. Button final; agent applying to DS v0.1.2 (tokens, CSS, Flutter, docs).
- Digital agent done: 01.10 = Ship Six, PM picks on all digital assets, finals exported, Noto emoji fixed, checks green. Verified: 0 "Waiting for pick" left; 282 files in final/. Waiting on print agent (finals + PDFs + gallery rebuild) and DS v0.1.2 buttons.

## 2026-11-04 14:30 tick
- Print agent active: 969 files touched in 15 min, 282 finals, 38 PDFs. Spot-check 10.02 tee print preview: clean, on brand, no steer.
- DS v0.1.2 buttons: agent started ~3 min ago (lab files only so far).
- DS docs + architecture: done, waiting on Mikky.
- Print agent done: 15 assets PM-picked + finals + print PDFs, laptop mockup fixed, checks green. P5 brand assets complete (0 waiting). Gallery opened for Mikky (flip only).
- Launched P6 brand guide (docs-site format, sibling of DS docs). Phase 03 gate after it.

## 2026-11-04 14:44 tick
- DS v0.1.2: tokens.json updated (radius.button = full, rim 1.5, filled elevation "lift"). On track; exports/docs not rebuilt yet.
- P6 brand guide: ~10 min in, no files yet (reading sources).
- P5 done. Waiting on Mikky: architecture approval.

## 2026-11-04 16:03 tick
- DS v0.1.2: active (build.mjs, exports, fonts rebuilt 16:02). CHANGELOG/docs not updated yet.
- P6 brand guide: agent active but 0 files in brand/guide after ~90 min. Steered: write into brand/guide now, shell + Overview/Logo/Colour first.
- 16:03 tick (2 min after last): no change. DS exports rebuilt; guide still 0 files, steer message pending delivery.

## 2026-11-04 16:33 tick
- DS v0.1.2: components.css + docs page sources (components, foundations) being edited. Docs not rebuilt yet.
- P6 guide: steer landed; build-guide.mjs (210 lines) now in brand/guide. No pages rendered yet.
- Button agent done: DS v0.1.2 shipped (tokens, CSS, Flutter PlixLift, docs, changelog), lint clean, 0 errors. PM: filled = Orchid 600; updated skill + colour.md + DS HANDOFF for pill/lift. Flutter not compiled (no SDK, Phase 07). Opened DS docs Button page for Mikky.

## 2026-11-04 16:43 tick
- P6 guide: shell live at brand/guide/index.html (14 pages in nav, Overview rendered, 0 console errors). Sibling of DS docs, on brand. No steer.
- Waiting on Mikky: DS v0.1.2 + architecture approval.
- P6 brand guide delivered: 14 pages, docs-site shell, 56 Playwright runs clean, 71-page PDF + logo ZIP. Added to hub (brand-guide), hub restarted + verified, opened for Mikky. PM: Plix Sans stays, voice-and-tone approved. Nothing running now; 3 approvals with Mikky.
- Mikky: not a fan of 04.01 rank card (A/B). Agent cooking Round 2: V1 Trophy poster, V2 Leaderboard slice, V3 Sticker book scene.
- Mikky sent 4 poster refs. Second agent cooking 05.01 semester poster Round 2: P1 Hands + folded notes, P2 Taped notice, P3 Ghost giant (A3 print + 4:5). Rank card 04.01 Round 2 running in parallel.
- Mikky not satisfied with 05.02 flyer/handbill; sent 2 billboard refs (people photography + label stickers). Third agent cooking Round 2: F1 Student + speech stickers, F2 Hand + phone, F3 Colour-block panels. Licence-safe stock only, credits logged, own campus shoot before mass print.
- Mikky sent 3 refs for 05.08 tear-off flyer. Fourth agent cooking Round 2: T1 Signpost strips, T2 Letter characters (series of 3), T3 Loud shards. 4 rounds running: 04.01, 05.01, 05.02, 05.08.
- 04.01 rank card Round 2 landed (V1 Lanyard badge, V2 Pocket, V3 Ticket), checks green. Spot-checked V1 + V2: strong, frame used, one handle. Opened for Mikky. Recommend V1.
- Mikky sent ID-card refs + flagged 09.01 OG / 09.02 feature graphic. Fifth agent cooking Round 2 for 16.01-16.04, 09.01, 09.02 (Plix ID never shows real name/photo).
- Mikky sent 3 billboard refs. Sixth agent cooking Round 2 for 17.04 vinyl banner + 17.01 social banner kit: B1 Highlight words + Sticker book ends, B2 Tags as letters, B3 Type + scattered stickers.
- Mikky kept all 3 rank cards. Agent finalising + fixing V3 (new handle-free 05b variant t4-rank-hero).
- Mikky sent X profile + header refs ("that should be all, the rest we keep"). Seventh agent: 17.01 kit Round 2 (X1 Sticker storm, X2 Crowd + giant mark, X3 Split photo + blob stickers) + new X profile pic. Banner agent narrowed to 17.04.
- 05.01 poster Round 2 landed (P1 Hands, P2 Taped notice, P3 Ghost giant), checks green. Spot-check: P2 strong; P1 hands read awkward (pointing, not gripping). Opened for Mikky; recommend P2.
- 04.01 rank card done: V1/V2/V3 kept, 24 finals within budget, V3 uses new handle-free 05b t4-rank-hero (#98). "#3 on campus" in voice-and-tone.
- Mikky shipped 05.01 P2 + P3. Agent finalising A3/A2 PDFs + feed + story.
- 17.04 vinyl Round 2 landed (B1 Highlight, B2 Tags as letters "Nobody starts from nothing.", B3 Scattered stickers). Checks green; B2 spot-checked, strong. Opened; recommend B2.
- Mikky: 17.04 B1 layout, wants better content. Banner agent rendering 6 copy options (C1-C6) on B1 + bigger info row.
- 05.08 tear-off Round 2 landed (T1 Signpost strips, T2 Letter characters series, T3 Loud shards w/ Unsplash photo by Oladimeji Ajegbile). Checks green; T1 spot-checked, strong. Opened; recommend T1.
- 05.02 flyer Round 2 landed (F1 Student + speech stickers, F2 Hand + phone, F3 Colour-block). Unsplash: Aina Vine, Emmanuel Ikwuegbu, Akinyemi Gbadamosi. F1 spot-checked, strong. Opened; recommend F1.
- Mikky picked 05.08 T1, reduce H1. Agent finalising (also fixing y/d descender collision).
- 05.01 poster done: P2 + P3 finals (A3/A2 PDFs, 4:5 + 9:16), verified on disk.
- Mikky picked 05.02 F1 (fix logo-H1 spacing). Photography approved for print/social. Agent finalising.
- Mikky: love all 3 flyers. Agent finalising F1/F2/F3.
- 05.08 tear-off done: T1 final (H1 72%, caps 18.4 mm, leading fixed). Note: 17.04 B1 image missing mid re-render (vinyl agent running content options); verify on its hand-back.
- 05.02 flyer done: F1/F2/F3 kept + finalised, logo-H1 gap ~8 mm all sides.
- 17.04 B1 content options C1-C6 landed (0 broken images now). C2 spot-checked: strong; logo sits tight to the highlight box (fix on final). Opened for Mikky; recommend C2.
- ID cards + 09.01/09.02 Round 2 landed (6 assets x 3 versions). Unsplash: Muhammad-Taha Ibrahim (16.01), Prince Akachi (16.03). Spot-check: 16.01 I1 + 16.02 I2 strong; 16.01 back preview shows raw {{valid_until}} placeholder (fix on final). Opened; recs 16.01 I1, 16.02 I2, 16.03 I1, 16.04 I1, 09.01 V1, 09.02 V2.
- 17.01 X headers Round 2 (X1 Sticker storm, X2 Crowd + mark, X3 Split photo) + new 02.01 profile picture (P1-P3) landed, checks green. Unsplash: Muhammad-Taha Ibrahim (X2), Blessing Olarewaju (X3). Spot-checked X1 + X3 mock: strong. Opened. All Round 2 agents done; 3 picks open: 17.04 wording, 16.x/09.x set, X header + avatar.
- Mikky kept 16.01 I1 + I2. Agent finalising + fixing {{valid_until}} placeholder across 16.x.
- Mikky picked 17.04 C1. Agent finalising.
- Mikky picked X1 + P3. Agent finalising kit (moving stickers out of avatar zone).
- Mikky picked 16.03 I1.
- 16.01 (I1+I2) + 16.03 (I1) finalised; {{valid_until}} fixed. Waiting: 16.02, 16.04, 09.01, 09.02.
- Mikky picked 09.01 V3. Agent fixing square-crop + finalising.
- Mikky picked 16.04 lanyard + 09.02 feature graphic. Only 16.02 Plix ID left.
- 17.04 vinyl done: C1 final PDF (logo gap opened).
- X kit done: X1 header (X/LinkedIn/YouTube) + P3 avatar finalised, avatar zone clear.
- 09.01 V3 (square-safe), 09.02 V3, 16.04 I1 finalised. Only 16.02 Plix ID waiting.
- Checked Plix_Workflow.md: next is Phase 03 approval gate (brand guide). Resumed brand guide agent to refresh Applications with Round 2 picks + add Photography page + new copy, so the guide is gate-ready. Then: PRD v0.6 roll-up before Phase 06.
- Brand guide refreshed for Phase 03 gate: Applications (Round 2 picks), Photography page, new copy; 80-page PDF; Playwright 15 pages clean. Opened for Mikky approval.

## 2026-11-05 tick: Phase 03 closed
- Mikky approved everything. Phase 03 closed; architecture + DS foundations approved; 16.02 = I2 default.
- Workflow check: Phase 05 Step 2 component library is the gap (26 open component requests in TOKEN-REQUESTS). Launched DS agent (v0.2.0) + PRD v0.6 roll-up agent. Phase 06 screens start after.
- 16.02 Plix ID done (I2, 8 finals, no real name/photo). All brand assets closed: 0 waiting.

- **2026-11-05:** Emil Kowalski skills (17, already installed) routed to Phase 05–08 briefs in Skills_Map.md; craft pass sent to the component library agent. Mikky sent banner inspo → 17.05 roll-up Round 2 cooking (R1 crowd collage, R2 wave split, R3 series frame) + new 17.06 pole banner pair.
- **2026-11-05:** Mikky: stop after the banner. No new agents launch after the 17.05/17.06 cook. Phase 06 slice plan logged and waiting for his go.
- **2026-11-05:** DS v0.2.0 component library landed and PM-verified (lint, 102/102 contrast, Playwright 375/1280). 3 small calls logged. Waiting for Mikky's look next session.
- **2026-11-05:** 17.05 roll-up Round 2 (R1 crowd collage, R2 wave split, R3 Scan/Stack/Share series) + 17.09 campus pole banner pair delivered; PM viewed all renders; opened for Mikky. Then paused per Mikky.
- **2026-11-05:** 17.09 pole pair Round 2 (V1 bleed portrait, V2 one wave, V3 no photo) delivered; all 4 of Mikky's notes fixed, photos re-cut at 101–125 dpi; PM viewed all; opened for Mikky (PM recommends V1).
- **2026-11-05:** 17.09 V3 finalised (text ×0.82, finals + print PDFs in final/). PM viewed; opened for Mikky. Waiting on the 17.05 roll-up pick, then pause.
- **2026-11-05:** 17.05 R1 finalised (Mikky). Banners done. **Paused at Mikky's request.** Next session: component library look → Phase 06 Slice 0.
- **2026-11-05:** Mikky: deploy. Phase 06 Slice 0 builder running (S10, S12, S30, 3 directions). PM monitoring every 10 min; inspector next; call Mikky at review.
- **19:51 tick:** Slice 0 builder set up the folders; shared note-page thumbnail generator (pages.js) and icons written. No screens yet (about 10 min in).
- **20:02 tick:** directions A pile + B term built for S10, S12 and S30 (15 files, 0 console errors). PM spot-check of S10: believable note thumbnails, structurally different. Sent 1 fix (B hero meta line + the +N tile order). Direction C pending.
- **20:11 tick:** direction C Index built (S10 dense course-code list, S12 pages grouped by class session) + review index.html (21 files, 0 errors). All 3 directions are structurally distinct. Note for the inspector: the Scan button covers the right-hand page count on C S10. Waiting for the builder's hand-back.
- **20:21 tick:** HANDOFF.md written (22 files); builder is in its final checks. No drift.
- **20:25:** Slice 0 builder done: 3 directions (A The pile, B Class by class, C The index) × S10/S12/S30. PM verified: lint clean (14), review page 0 errors, 9 frames, no sideways scroll at 390/1440. Hub 'App screens' section live. Inspector agent launched (critique + break-ui + motion + fix in place → 06_Mobile_App/UI_Review.md).
- **20:41 tick:** inspector is fixing in place (all 9 screens + shared CSS/JS touched). UI_Review.md not written yet.

### 20:48 · Phase 06 Slice 0: Ready for review
- Review page: http://localhost:10012/f/06_Mobile_App/UI_Screens/index.html (hub → App screens). Inspector report: 06_Mobile_App/UI_Review.md
- **A "The pile":** each document is a pile of its real pages that thickens every class (score 22/30)
- **B "Class by class":** newest class first, one tap to Add pages after class, people-first Explore (24/30; inspector pick)
- **C "The index":** course-code list, page-count column, 4-column page grid (19/30; reads like a file manager)
- Inspector fixed 19 issues (RTL titles, 48 dp chip targets, TalkBack labels, iOS back-label, page tilt). PM verified: lint clean, 0 errors, no sideways scroll at 390/1440, thumbnails render
- PM recommends **B + A's pile on the S12 header**. Cron stopped; Mikky called.
- **22:13:** Mikky picked A The pile. New rule: no broken mockups (workflow + memory). Builder finishing A in all states (fixing the clipped chip row and tabs). Nav bar cook launched: N1 Scan in the bar / N2 floating island / N3 sticker tabs, in _nav-round/. PM ticks every 15 min.
- **22:22 tick:** builder fixed the A S10 tabs ('Shared 3') and the chip gutter, and moved the nav into swappable _shared/nav.css+js. Flagged: Scan covers a card title at 640 height. Nav cook: no files yet (~8 min in).
- **22:35:** nav cook handed back (V1 labelled / V2 expandable / V3 sticker lens; agent recommends V3). PM eyeballed the board: no clipping, 0 errors. Sent 2 fixes: render translucent V1 fairly with blur (not as a broken straw man); make the V3 sticker readable at 1×. Builder still finishing A.
- **22:37 tick:** builder rebuilt index.html as the A design board + index-directions.html (A/B/C kept), still iterating S10/S12. Nav cook applying the 2 PM fixes. No drift.
- **22:39:** nav board final (glass V1 rendered fairly, V3 sticker readable at 1×). PM eyeballed it: 0 errors, no clipping. Opened for Mikky. Builder (A states) still running.
- **22:42:** A finalise done: 96 static frames (S10/S12/S30 × populated, empty, guest, loading, offline, error, worst case, end of list × light/dark × 360/412) on the A-only board. PM eyeballed it after a full lazy-load: clean, lint clean (23), 0 errors. **Held back from Mikky** until the nav Round 2 pick is dropped in (the board still shows the rejected nav).
- **22:49:** nav Round 2 (R1 solid capsule / R2 glass capsule / R3 docked bar, Phosphor MIT icons) delivered. PM eyeballed it: clean, 0 errors. Opened for Mikky.
- **22:54:** Mikky: white app, purple used sparingly. DS agent → v0.2.1 (pure white/neutral app surfaces + Orchid budget rule). Nav Round 3 told: pure white capsule, grey lens. A builder will do a purple audit after the tokens land.
- **22:58:** nav Round 3 (T1 exact iOS-style / T2 lens only / T3 glass) delivered; PM eyeballed it: matches Mikky's ref, clean. Opened for Mikky. DS v0.2.1 (white app) still running.
- **23:01:** DS v0.2.1 landed: grey ramp, background #FFFFFF, ink #1A1A1A, dark #111111; contrast 102/102, lint clean 52. Brand templates being pinned to a frozen tokens-brand.css (v0.2.0) so marketing is unchanged. Builder doing the purple audit on the 96 A frames. Nav agent swapping to approved Hugeicons.
- **23:05:** brand outputs frozen on tokens-brand.css (397 files repointed; 17.05 R1 pixel-identical, guide identical). PM grep: 0 brand HTML files left on tokens.css. Nav agent applying ref 4 (filled black, Orchid-tinted active). Builder purple audit running.
- **23:05:** brand outputs frozen on tokens-brand.css (397 files; 17.05 R1 pixel-identical, guide identical). PM grep: only the archived P3 direction explorations (brand/directions/d1) still link tokens.css, which is acceptable since they're archive, not outputs. Nav agent applying ref 4; builder purple audit running.
- **23:06:** nav Round 3 rebuilt to ref 4 (T1 filled black + Orchid-tinted active + Orchid Scan circle; T2 + grey lens; T3 Orchid circle). Approved Hugeicons nav set. PM eyeballed the nav strips at 2×: matches the ref. Opened for Mikky.
- **23:08 tick:** builder purple audit in progress (S12/S30 + shared CSS edited); nav agent working on the T3 spacing + motion variants.
- **23:08:** builder purple audit done: grey paper and piles, 05b art without the Orchid sheet (files untouched), tonal and filled secondary buttons now outlined. Orchid left = Scan/Add pages, active nav, tab underline, badges, links, the new-pages celebration tint. All 96 frames re-checked. Waiting on the nav motion pick before dropping in T3.
- **23:20:** T3 spacing fixed (4 equal 62×56 slots, 4 dp lens inset) + live M1/M2/M3 tab-switch demo; 'Ranks' offered for the tight 'Leaderboard' label. PM eyeballed it: clean. Opened for Mikky.
- **23:42:** T3 icon-only delivered (264×56 capsule, 4 slots of 64×48, 36 dp disc, long-press tooltip). PM eyeballed it: clean. Opened for Mikky.
- **23:51:** neat icon pass (stock Hugeicons Book02/DiscoverCircle/Chart01/Scan/User, 1.5 stroke, 22 dp; I1 disc / I2 tint / I3 2.0 stroke) with 3× zooms. PM eyeballed at 3×: clean and consistent. Flag: Chart01 reads more 'stats' than 'leaderboard'. Opened for Mikky.
- **00:06:** Mikky wants different Hugeicons glyphs. Nav agent is building a per-tab glyph picker (4–5 verified candidates per tab; banned trophy/star/crown shown but tagged), plus a recommended bar and a most-familiar bar.
- **00:18:** glyph picker delivered (4–5 verified Hugeicons per tab, banned ones tagged; Recommended + Most familiar bars). PM eyeballed it: clean, 0 errors. Opened for Mikky.
- **00:43:** Mikky asked for free icon libraries similar to Hugeicons. Research agent launched: verify licences, free styles, Flutter packages from primary sources (Solar, MingCute, Tabler, Phosphor, Iconoir, Lucide, Fluent, Material Symbols, Heroicons, Iconsax, Untitled UI…), then build a comparison board in _icon-libraries/ with each library's nav bar + 12-icon sample.
- **01:09:** icon library board delivered: 14 libraries verified from primary sources (licence, free filled styles, Flutter package), each in the real nav bar + 12-icon sample. Top 3: Phosphor, MingCute, Iconoir; Solar's licence unverified; Iconsax/Untitled UI are single-user licences. PM checked the board: 0 errors. Opened for Mikky.
- **01:18:** Phosphor nav delivered: Regular at rest, Orchid Fill on a lens when active (G1 clear glass / G2 Orchid glass / G3 grey). PM eyeballed at 3×: matches the pins. Opened for Mikky.

### 2026-11-06 · Parallel wave launched (Mikky: "give all agents tasks, run simultaneously")
- Done: nav locked (E1 + G1 + M1, Phosphor) and live on all 96 Slice 0 frames; app icons migrated to Phosphor; status-bar bleed fixed. The PM eyeballed every frame on the board. Slice 0 board opened for Mikky's sign-off.
- Running in parallel (shared brief: refs/parallel-wave-2026-11-06.md):
  - Slice 1: onboarding + core loop (S01–S06, SYS-perm, S20–S22, T1, S40, S41, T2) + journey strip
  - Slice 2: Library and Explore depth (S10-folder, S11–S17, S31–S34, S42, S43)
  - Slice 3: Leaderboard, Me and web (S50, S51, T3, T4, S60–S63, ICON, W01–W03)
  - DS v0.2.2: nav and Phosphor ported to the DS CSS and Flutter
  - Phase 07 groundwork: Technical_Setup, Supabase schema/RLS, function stubs, Flutter skeleton (Flutter isn't installed, so no SDK installs without Mikky)
- Next: the PM checks each slice by eye as it lands, then an inspector pass, then Mikky. Admin A01–A04 in a later wave.
- Risk: several slices touching `_shared`, mitigated by a new-files-only rule plus merge requests the PM merges.

### 2026-11-06 · Phase 06 screens complete
- Done: Slices 0–4 (1,568 frames). Every slice went builder → independent inspector → fixes → `_shared` merge with a pixel diff → PM check by eye. Clickable prototype (`06_Mobile_App/Prototypes/index.html`) with 4 end-to-end flows, also reachable from a phone on the LAN. DS v0.2.3. Phase 07 groundwork ready (schema, 215 RLS assertions, Flutter skeleton, Feature_Checklist).
- Waiting on Mikky: (1) component library approval, (2) screen and prototype sign-off, (3) dev tool installs.
- Tracked: Plix Sans Yoruba tone marks (font fix); the W02 legal text is a draft; the official Google button asset is needed for the build.

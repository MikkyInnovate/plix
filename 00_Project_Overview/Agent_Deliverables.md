# Plix: Agent Deliverables (the contract)

**Every agent reads this file before it starts.** It lists, for each phase, which agent runs it, what it must read first, the exact files it must deliver, and when it counts as done. **An agent isn't finished until every file in its rows exists and meets its "done when" check.** Nothing gets skipped silently. If something can't be delivered, the agent says so in its handoff note.

Sources: `Plix_Workflow.md` (Mikky's process), `Project_Roadmap.md` (status), `Decision_Log.md` (decisions). Last updated 2026-11-03.

---

## Rules for every agent (no exceptions)

**1. Read the context pack first, every time.** No agent works from memory or from a summary of a summary.

| Always read | Why |
|---|---|
| `README.md` | Brief, status, file map |
| `00_Project_Overview/Product_Vision.md` | What Plix is. Overrides older strategy text |
| `00_Project_Overview/Decision_Log.md` | Every decision so far. Never re-open a logged decision without flagging it |
| `00_Project_Overview/Agent_Deliverables.md` | This file: your rows and the "done when" |
| `02_PRD/Product_Requirements.md` | Approved scope (v0.6, 2026-11-05; MVP frozen, ships whole) |
| Your phase's inputs | Listed in your rows below |

**2. Locked facts no agent changes.**
- Name: **Plix**. Public identity: **Tag** (handle + emoji avatar + colour).
- Android first, Flutter, Supabase.
- No account needed to explore or download. Sign-in (Google, Apple, or email and password; Mikky, 2026-11-09) only to publish, back up, report or send.
- Free value at zero cost: useful when needed, not daily. **No streaks or guilt notifications.**
- The leaderboard **celebrates people**.
- No AI features or AI look. No Nigerian clichés. Global.
- MVP ships **whole** (no two-drop split).
- Clastro comes later: v1 is standalone.

**3. Write where it belongs.** Use only the exact paths in your rows. Don't edit other phases' files. Propose changes in your own output instead.

**4. Never invent.** No fabricated links, metrics, quotes or references. Mark anything unverified as "unverified" and anything assumed as "assumed".

**5. Leave a handoff note.** End every deliverable set with `HANDOFF.md` in your phase folder, appended rather than overwritten. It covers:
- what you delivered (paths)
- what's unfinished and why
- open questions for Mikky
- what the next agent must know

**6. Log and track.**
- Add a row to `Decision_Log.md` for any decision Mikky makes.
- Update the status in `Project_Roadmap.md` (Waiting → Running → Done).
- Ask Mikky to update `../TRACKER.md` when the stage changes.

**7. Show it in the hub.** Every output must be viewable at http://localhost:10012. Add new files to `hub/hub.config.json` if they aren't listed.

**8. Gates are Mikky's.** No agent marks a phase Done. Only Mikky approves a gate.

---

## Phase 01: Idea and product strategy · ✅ Done

| Agent | Must deliver | Done when |
|---|---|---|
| Product Strategist | ✅ `01_Product_Strategy/Product_Strategy.md` | Covers overview, problem, audience and personas, market, competitors, value proposition, pillars, features, MVP, roadmap, business, open questions |
| | ✅ `Idea_Exploration.md`, `Market_Research.md`, `Competitor_Analysis.md` | Every number sourced |
| | ✅ `Idea_Review.md` (scored 1–5, re-validated v2: 3.4/5) | Kill signals defined |

**Gate:** product direction agreed. Approved 2026-11-03.

---

## Phase 02: PRD and specification · ✅ Done (validation running)

| Agent | Must read | Must deliver | Done when |
|---|---|---|---|
| PRD Writer | Phase 01 outputs, vision | ✅ `02_PRD/Product_Requirements.md` (the workflow's "01_Product_Requirements_Document.md") | All 19 PRD sections, FR IDs, MVP vs later, conflicts flagged |
| | | ✅ `User_Flows.md`, `Feature_Specifications.md`, `Acceptance_Criteria.md` | Every screen has states. Every MVP FR has a testable criterion |
| **UX Flow agent** (running now) | All four PRD files, vision | ⏳ `02_PRD/flows/index.html`: interactive flow map, clickable phone walkthrough, coverage panel, "Validated" tick per flow | Every flow plays end to end. Every MVP screen and FR reachable. No JS errors |
| | | ⏳ `02_PRD/flows/UX_Flow_Audit.md` | Each gap has a severity, a location (flow, screen, FR) and a concrete fix. Flows added beyond F1–F9 are listed |
| | | ⏳ `02_PRD/flows/HANDOFF.md` | Rule 5 |

**Gate:** Mikky walks every flow in the Flow lab and ticks "Validated". Audit fixes he accepts go into PRD v0.4.

---

## Phase 03: Brand research and identity · 🔄 Running

Workflow: `brand-system-studio` steps P1–P8. Inputs for every brand agent: `03_Brand_Identity/BRIEF.md` (complete) plus the context pack.

| Step | Agent | Must deliver (all in `03_Brand_Identity/`) | Done when |
|---|---|---|---|
| Intake | Brand lead | ✅ `BRIEF.md` | All ASK lines answered (domain still open) |
| **P1 Research** (running now) | Brand Research Agent | ✅ `brand/research/00-skills.md`, `01-asset-audit.md`, `02-brand-teardown.md` (delivered 2026-11-03, awaiting Mikky's review) | Every asset has an ID, specs, audience and P1/P2/P3. The BRIEF's P1 list is covered. 6–10 brands torn down as lessons. Sources cited |
| P1b Logo research | Brand Research Agent | ✅ `brand/research/03-logo-research.md` (delivered) | Covers wordmark, symbol, lettermark, abstract and app-icon routes. Includes category logos, name checks (domain and Play Store, marked verified or unverified), and type and colour psychology with accessibility |
| **P1c Brand platform** (added in the expert review) | Brand Strategist | `brand/research/04-brand-platform.md`: purpose, positioning statement, audience, personality (3–5 traits with "is / is not"), brand promise, values, messaging pillars, boilerplate (25 / 50 / 100 words), and a **product glossary** (Tag, Stack, Shelf, Library, Explore, Requests: one meaning each) | Every later visual choice can be traced back to it. **Mikky approves** before directions |
| **P1d Name protection** (added) | Brand Research Agent + Mikky | `brand/research/05-name-protection.md`: trademark search for "Plix" (Nigeria, US, UK, EU, India; classes 9, 41, 42), domain shortlist with prices, social handle availability (X, IG, TikTok, WhatsApp Channel, YouTube) | Marked verified or unverified. **Mikky decides** what to buy or reserve. No purchase without asking |
| P2 Inspiration | Inspiration agent | `brand/inspiration/` (named `NN-group__name.png`) + `_index.md` | Covers brand identities, app icons, celebration moments and Tag/avatar systems. Every image credited |
| P3 Directions | Brand Designer | `brand/directions/directions.md` + a rendered board per direction | 2–3 directions, each applied to 3–4 real P1 assets and shown next to its references. **Mikky picks one** (optional: a 5-student preference test first, results in `brand/directions/student-test.md`), recorded in `brand/PICKS.md` |
| P3c Mascot (✅ picked 02 Ink line, polish round approved 2026-11-04 · 🔄 full character set running) | Brand Designer (`concept-brainstorm` + `cracked-illustrator`) | `brand/mascot/routes.md` + 3 route sheets → after Mikky's pick: `brand/mascot/` turnaround, 12+ expressions, 10+ poses, mascot × Tag rules, animation set, usage rules (audit 14.01–14.09) | Original, no owl/bird/green, never guilt copy. **Mikky picks a route** (recorded in `PICKS.md`) |
| P3b Logo concepts | Brand Designer (`logo-designer`) | `Logo/concepts/*.svg` + a brand document page `Logo/concepts/index.html` | 3+ concepts in the picked direction, tested at app-icon, notification-icon and favicon size, plus a **home-screen shelf test** (the icon next to WhatsApp, Duolingo, Studocu and CamScanner on a real Android launcher, in light, dark and themed mode). **Mikky picks one** · **Status 2026-11-04:** ✅ 4 routes delivered (`Logo/concepts/`). Recommendation: B Tag sticker. ⏳ Mikky picks |
| P4a Colour pick | Brand Designer + `color-expert` agent | `brand/foundations/colour.md` + a colour board in the hub: **3 palette options** inside the picked direction (lead colour, support colours, neutrals, the 8–12 **Tag colours**, success/warning/error, light + dark), each shown on the icon, a share card and 2 app screens, with a contrast table. Includes the **Material 3 ColorScheme mapping** (primary, onPrimary, surface containers and others), the decision to **switch off wallpaper dynamic colour** so the brand stays the brand, and CMYK values for print | Every text pair is 4.5:1 or better and the Tag colours are colour-blind-safe. Checked next to Clastro's blue. **Mikky picks one** · **Status 2026-11-04:** Orchid picked via the colour explorer. Single system built (no 3 options: Mikky struggled with choice, so the PM picked the details). Delivered: `colour.md`, `colour.tokens.json`, a 9-sheet board and a PDF. ⏳ Mikky approves |
| P4b Type pick | Brand Designer (`font-pairer`) | `brand/foundations/typography.md` + specimens: **2–3 font pairings** (display + UI, mono optional) with the full scale, shown in app screens and on a poster. Licences verified (OFL or Google Fonts preferred). **Glyph coverage checked:** Latin Extended, including Yoruba, Igbo and Hausa diacritics (ẹ ọ ṣ ń ụ ị ƙ ɗ), because Tags and names use them. **Tabular numbers** for ranks and points. A web fallback for W01–W03 | Readable at 12 sp on a budget Android phone, works at 1.3× font scale, ships in Flutter. **Mikky picks one** |
| P4c Icon system | Design System Agent | `brand/foundations/icons.md` + an icon sheet: **Hugeicons** (Flutter package `hugeicons`, MIT, 6,000+ free stroke-rounded icons, verified on pub.dev 2026-11-03) as the base. Custom-drawn brand icons in the same stroke (scan, stack/add pages, Tag, rank, send, celebrate). **Filled "selected" states** for the 5 nav icons (drawn ourselves, or Hugeicons Pro if Mikky buys it) | 24 dp grid, one stroke weight, every PRD screen's icons listed. **Mikky approves** |
| P4d Design system (the gate) | Design System Agent (`design-pipeline`, `ds-prototype-builder`, `frontend-design`) | `shared/design-system/tokens.json` (colour, type scale, spacing, radii, elevation, motion, light + dark) + a **design-system sheet** in the hub (tokens, buttons, inputs, chips, cards, sheets, nav bar, Tag chip, rank row, celebration toast, in every state) + **three-tier token naming** (primitive → semantic → component) + exports to **Flutter** (generated Dart ThemeData and ThemeExtension) **and CSS variables** for the Next.js web pages + **haptics tokens** + a **celebration tier spec** (micro: page added → small: published → big: helped 5 students → huge: top 10, each with motion, haptic and copy) + a `CHANGELOG.md` with versioning + two skills: **`plix-design-system`** (so every later agent uses only these tokens and components) and **`plix-brand-asset-builder`** (exact-size asset builds) | Tokens contain only what Mikky picked. Contrast passes. Both skills build one test screen or asset correctly. **Mikky approves.** Phase 05 extends this into the full component library |
| P4 Identity | Brand Designer | `shared/brand/logo/` (final SVGs and colourways) + `brand/guide/logo-colourways.json` | Logo, monochrome adaptive-icon layer, clear space, minimum size, do and don't |
| P5 Assets | Asset builder | `brand/assets/` files + `brand/assets/pipeline.md` | **All P1 assets** in audit v2 §F (37 while the mascot is on hold) (system, mascot, emoji and stickers, ID cards and lanyard, email, flyers and posters, banners, store and app) are built at their exact sizes and checked against the audit specs. P2 and P3 follow |
| P6 Brand guide | Brand Designer (`project-hub` document) | `brand/guide/index.html` + ZIP and PDF downloads | Covers colour, type, logo, Tag and avatar system, celebration style, illustration, iconography, motion principles and applications |
| P8 Hand-off | Brand lead | `brand/FIGMA-HANDOFF.md` | Source files listed. Ready for Phases 04 and 05 |
| All steps | | `03_Brand_Identity/HANDOFF.md` | Rule 5 |

**Gate:** Mikky approves the brand identity before any UI production.

---

## Phase 04: Mobile UI research and references · 🔄 Steps 1–2 started early (2026-11-03)

Collecting and categorising references doesn't depend on the brand, so it runs in parallel. Evaluation and picks per screen (`Reference_Analysis.md`, `Selected_References.md`) still wait for the brand gate.

| Agent | Must read | Must deliver (in `04_UI_Research/`) | Done when |
|---|---|---|---|
| UI Research Agent | PRD, Flow lab, brand pick | `References/` (about 200 real-app screenshots, named `NN-category__app-screen.png`) | About 200 from real shipped apps (Mobbin, Page Flows, Play Store and others), each credited. Not Dribbble concepts |
| Reference Categorisation Agent | `References/` | `Categorized_References/<category>/`, using the 11 workflow categories: onboarding, auth, home, navigation, search, library, content, upload/scan, profile, community, feedback | Every image in exactly one category |
| UI Research Agent (evaluator) | Categorised refs, PRD, flows, brand | `Reference_Analysis.md` | Each category scored on layout, navigation, density, type, spacing, interaction, accessibility and fit for Plix |
| | | `Selected_References.md` | 1–3 picked references **per screen ID** (S01–S63, A01–A04, W01–W03), each with the reason |
| | | `UI_Interaction_Guidelines.md` | Patterns to adopt and avoid, plus gestures, motion and states |
| | | `HANDOFF.md` | Rule 5 |

**Gate:** Mikky approves the selected references and the direction.

---

## Phase 05: Design system and app architecture · ⏳ Waiting

| Agent | Must read | Must deliver (in `05_Design_System/`) | Done when |
|---|---|---|---|
| Design System Agent | Brand guide, tokens, Phase 04 picks | `Design_Tokens.md` (from `shared/design-system/tokens.json`) | Colour, type scale, spacing, grid, radii, elevation, icons and motion, in light and dark. Contrast checked |
| | | `Components.md` + a component sheet (HTML) | Covers buttons, inputs, nav bar, bottom sheets, cards, lists, tabs, modals, search, scan and upload, document preview, empty, loading and feedback, the Tag chip, the rank row and the celebration toast. **Every variant and state** |
| Product Designer | PRD, Flow lab | `App_Architecture.md` | Screen inventory, navigation map, screen relationships, feature groups, shared components, data and integration dependencies |
| | | `HANDOFF.md` | Rule 5 |

**Gate:** foundations consistent before any screen is designed.

---

## Phase 05b: Custom illustration for the app · 🔄 Running: 05b.1 inventory (added 2026-11-04 by Mikky)
**Why:** the brand is locked (Orchid, logo B Tag sticker, Plix Sans, squirrel mascot). The app needs its own illustrations so empty, first-run, celebration and error moments feel like Plix, not stock art.
**Starts:** after Mikky picks the squirrel route (P3c). It runs alongside Phase 05 (design system) and must be delivered before Phase 06 screens are final.
**Reads first:** this contract, `brand/foundations/colour.md`, `typography.md`, `Logo/concepts/concepts.md` (route B), the picked squirrel route in `brand/mascot/`, brand platform §9 (celebration) and §11 (visual rules), and the Flow lab `02_PRD/flows/index.html` (39 screens, 21 flows).

| Step | Who | Must deliver | Done when |
|---|---|---|---|
| 05b.1 Inventory | Illustrator + PM | `05b_Illustration/inventory.md`: every PRD screen and state that needs art, mapped by screen ID. At minimum: onboarding and Tag creation (S06), empty Library, empty Explore results, empty Shared/Saved/Downloads, first scan, page added (micro), published (small), helped 5 students (big), top 10 (huge), Requests, offline, upload failed and retry, permission asks (camera, notifications), report sent, account deleted, 404 on web (W01–W03), earned alternate icons, and Play Store screenshots | Every row has a screen ID, a moment tier (micro/small/big/huge or utility), the size in dp, and whether the squirrel appears. **Mikky approves the list** |
| 05b.2 Style guide | Illustrator | `05b_Illustration/style.md` + a hub sheet: line weight, corner radius (shared with logo B), palette use (orchid, neutrals, Tag colours; **orange only on the squirrel**), how people's Tags appear in scenes, spot vs hero vs full-bleed, light and dark versions, the do and don't | Built from the picked squirrel route and the sticker geometry. No gradients, glows or sparkles. No stock or AI-generated art. **Mikky picks** from 2 style samples |
| 05b.3 Production set | Illustrator | `05b_Illustration/svg/` (outlined paths, `<text>`-free), PNG at 1×/2×/3×, and **Flutter-ready** files (SVG for `flutter_svg`, plus **Lottie JSON** for the 4 celebration tiers and the Tag-creation peel), named by screen ID (e.g. `s06-tag-peel.json`) | Each piece works in light and dark, reads at its real dp size, and stays under its size budget (SVG ≤ 30 KB, Lottie ≤ 80 KB). Motion respects reduced motion (a static fallback for each) |
| 05b.4 In-context review | Illustrator + PM | A hub board showing every illustration placed in its real screen mock (from Phase 05 tokens) at phone size | The person (their Tag) is always the hero in celebration art. The squirrel never nags. Copy matches `voice-and-tone.md`. **Mikky approves** |
| 05b.5 Hand-off | Illustrator | `05b_Illustration/HANDOFF.md` + an update to the `plix-brand-asset-builder` skill so later agents reuse the set | Phase 06 and Phase 07 agents can find every file by screen ID |

## Phase 06: Mobile UI production · ⏳ Waiting

| Agent | Must read | Must deliver (in `06_Mobile_App/`) | Done when |
|---|---|---|---|
| UI Design Agent | PRD rows for each screen, selected references, design system, brand. **Skills:** `plix-design-system`, `emil-design-eng`, `frontend-design`, `break-ui`, plus the motion and review set in `Skills_Map.md` § App phases | `UI_Screens/<screen-id>-<name>/` (each screen with **all its states**: empty, loading, error, success, offline, guest and member) | Every screen in the inventory exists, built only from design-system components. **No broken frame ever reaches Mikky:** every frame is eyeballed for clipping, cut text and overflow before review (Plix_Workflow Phase 06 review rule) |
| | | `Prototypes/index.html`: clickable flows F1–F9 plus the Flow lab extras | Every core journey works end to end on 360 and 412 dp widths |
| | | `UI_Review.md` | A `senior-ux-designer` critique with fixes applied |
| | | `HANDOFF.md` | Rule 5 |

**Gate:** all core journeys work in the prototype. Mikky approves.

---

## Phase 07: Development, review and QA · ⏳ Waiting (feasibility pre-work running)

| Pre-work (workflow principle 4) | Tech Feasibility Agent | `07_Development/Technical_Feasibility.md` + `07_Development/HANDOFF.md` | Every risky dependency has a recommendation, licence, risk and a week-1 spike plan. Sources cited |


| Agent | Must read | Must deliver | Done when |
|---|---|---|---|
| Development Agent | Everything above. **Skills:** `plix-design-system`, `emil-design-eng`, `animation-performance` (Skills_Map § App phases) | `07_Development/` (Flutter app, Supabase schema and RLS, Edge Functions, Next.js web pages W01–W03) + `Technical_Setup.md` | Built feature by feature, each one passing its acceptance criteria |
| | | `07_Development/Feature_Checklist.md` | Every MVP FR ID is ticked only after the reviewer verifies it |
| Independent Reviewer (never the developer) | Approved designs, PRD. **Skills:** `review-animations`, `break-ui`, `improve-animations` | `08_QA/Review_Log.md` | Every feature reviewed for visual, functional and product quality. Issues sent back, then verified fixed |
| QA Agent | Acceptance criteria | `08_QA/Bug_Tracker.md`, `08_QA/QA_Report.md`, `08_QA/Verified_Journeys.md` | Covers functional, visual regression, devices, performance, accessibility and security testing. No critical bugs or broken core flows |
| | | `HANDOFF.md` in each folder | Rule 5 |

**Gate:** no critical bugs, broken core flows or major design inconsistencies.

---

## Phase 08: Figma hand-off, final review and launch · ⏳ Waiting

| Agent | Must deliver | Done when |
|---|---|---|
| Design Lead | Figma file (cover, brand, foundations, components, screens, prototypes, states, dev specs) + link in `09_Launch/Figma.md` | Matches the shipped build, not an old design |
| QA Agent | `09_Launch/Final_Audit.md` | Covers PRD, visuals, function, performance, accessibility, security and UX. Signed off |
| Launch Agent | `09_Launch/Marketing_Assets/` (store screenshots, listing copy, landing page, launch posts, launch film) + `Launch_Checklist.md` | Analytics events live, feedback and bug-report path live, semester-start launch date set |
| | `09_Launch/Post_Launch_Roadmap.md` | Kill and rethink signals from `Idea_Review.md` tracked |

**Gate:** Mikky approves launch. Nothing is posted publicly without asking.

---

## Agents running right now

| Agent | Phase | Delivers | Status |
|---|---|---|---|
| UX Flow agent | 02 validation | `02_PRD/flows/` (Flow lab + audit) | ✅ Delivered, PM passed. Adding FR-PRF-06, then waiting on Mikky to validate |
| Brand Research Agent | 03 · P1 | `03_Brand_Identity/brand/research/` | ✅ Delivered: 72 assets, 9 brands, logo research. Name risk flagged |
| Brand Strategist | 03 · P1c | `brand/research/04-brand-platform.md` | ✅ Approved by Mikky |
| Name protection agent | 03 · P1d | `brand/research/05-name-protection.md` | ✅ Delivered, PM passed. Waiting on Mikky's buy decision |
| Inspiration agent | 03 · P2 | `brand/inspiration/` | ✅ Delivered v2 (152 credited refs), PM passed. Waiting on Mikky's love/hate flags |
| Tech Feasibility Agent | 07 pre-work | `07_Development/Technical_Feasibility.md` | ✅ Delivered, PM passed. 6 questions for Mikky |
| UI Research Agent | 04 · steps 1–2 | `04_UI_Research/References/` | ✅ 230 refs (35 raw), PM accepted with gaps |
| P3 Directions agent | 03 · P3 | `brand/directions/` | ✅ 3 directions delivered. Colour re-picked: Orchid. P3b logo agent running (4 routes) |
| **PM (main session)** | All | `00_Project_Overview/PM_Updates.md`: reviews every output against this file | Active |

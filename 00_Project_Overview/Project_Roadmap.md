# Plix — Project Roadmap

Status and tooling for each phase in `Plix_Workflow.md`. Update the status column whenever a phase moves.

Statuses: Waiting → Running → Done (Done means approved at the gate). The hub reads these words for its progress strip.

| # | Phase | Lead | Main output | Tools | Status |
|---|---|---|---|---|---|
| 01 | Idea exploration & product thinking | Product Strategist + Mikky | `01_Product_Strategy/Product_Strategy.md` (+ Idea_Exploration, Market_Research, Competitor_Analysis) | `cracked-idea-validator`, WebSearch (verify every claim) | Done: approved 2026-11-03 (open items carried into the PRD) |
| 02 | PRD & specification | PRD Writer | `02_PRD/Product_Requirements.md` (+ User_Flows, Feature_Specifications, Acceptance_Criteria) | `cracked-prd-writer` agent, `project-doc-writer` | Done: approved 2026-11-03, MVP frozen |
| 03 | Brand research & identity | Brand Research + Brand Designer | `03_Brand_Identity/` (brand-system-studio P1–P6) | `brand-system-studio`, `logo-designer`, `font-pairer`, `color-expert` (see `Skills_Map.md`) | Running: colour Orchid, logo B Tag sticker and type Plix Sans picked; squirrel mascot shelved 2026-11-04 (illustration system instead, see 05b); P5 brand assets done 2026-11-04 (48 assets, PM picks, finals + print PDFs); P6 brand guide delivered (14-page docs site + 71-page PDF + logo ZIP) → **Phase 03 approved 2026-11-05**; P4 logo kit approved; P4c icons approved; P4d design system docs site delivered; button final (pill + A2 rim + S3 Lift), DS v0.1.2 in progress; waiting on Mikky |
| 04 | Mobile UI research & references | UI Research + Categorisation | `04_UI_Research/Reference_Analysis.md`, `Selected_References.md` | `web-inspiration-capture`, `inspiration-curator`, Playwright | Delivered 2026-11-04: 256 refs (26 gap-fill), 11 categories, analysis, per-screen picks (23 covered / 15 partial / 1 gap), interaction guidelines. Done: approved 2026-11-04 |
| 05 | Design system & app architecture | Product Designer + DS Agent | `05_Design_System/Design_Tokens.md`, `Components.md` | tokens from the Phase 03 gate, `frontend-design` | Running: foundations (DS v0.1.2) and app architecture approved 2026-11-05; Step 2 component library DS v0.2.0 delivered and PM-verified 2026-11-05, waiting on Mikky's look (gate) |
| 05b | **Custom illustration for the app** (added 2026-11-04, Mikky) | Illustrator + Brand Designer | `05b_Illustration/` (inventory, style guide, SVG set, Flutter/Lottie-ready exports) | `cracked-illustrator`, `concept-brainstorm`, `project-hub`, the squirrel from P3c | Done for now: 83 illustrations approved 2026-11-04 + 11 alt icons (Ship Six). Lottie/PNG exports + in-context review in Phase 06; store screenshots in Phase 08 |
| 06 | Mobile UI production | UI Design + Mikky | `06_Mobile_App/UI_Screens/`, `Prototypes/` | `frontend-design`, `senior-ux-designer`, `figma`, Emil set (Skills_Map) | All screens done (Slices 0–4, 1,568 frames) + clickable prototype, 2026-11-06. Gate: Mikky signs off the core journeys |
| 07 | Development, review & QA | Dev + Independent Reviewer + Mikky | `07_Development/`, `08_QA/` | `code-review`, `verification-before-completion`, Playwright | Waiting |
| 08 | Figma hand-off, final review & launch | Design + Dev + QA | Figma file, `09_Launch/` | `figma`, `hyperframes`, `cracked-marketer`, `story-writer` | Waiting |

## Usage budget
Read `pro-plan-agents` before spawning parallel agents or running heavy captures. One agent per role, and only when the phase needs it.

## Open items
- Share-link domain (BRIEF.md). Check that plix domains and the Play Store name are free.

## 90-day goal

A live Android app with real student users, at case-study quality (moved from PRD v0.6 §15 #6, 2026-11-05).

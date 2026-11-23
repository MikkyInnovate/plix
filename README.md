# Plix

**Created:** 2026-11-02
**Status (2026-11-05):** PRD **v0.6**. Phase 03 brand **closed** (guide + 48 assets approved). Phase 05 foundations (DS v0.1.2) and app architecture approved; 05b illustration done. **Now:** Phase 05 Step 2, the component library (DS v0.2.0). **Next:** Phase 06 screens, starting with the core journey.

## Brief
A free, global, student-powered Android app (Flutter) for scanning notes into PDFs you keep adding pages to, managing documents, publishing to a community library, and discovering resources without an account. There's a global leaderboard for contributors, sending files to other users by handle, and no AI. Later it connects to Clastro ("study more with Clastro"). The full text is in `00_Project_Overview/Product_Vision.md`.

## Process
The source of truth is `00_Project_Overview/Plix_Workflow.md` (8 phases, each ending at an approval gate). Phase status is in `Project_Roadmap.md`, decisions are in `Decision_Log.md`, and the skill for each phase is in `Skills_Map.md`.

**Docs hub:** run `node hub/server.mjs`, then open http://localhost:10012. Every doc, including the PRD, is there with search and live refresh. Sections are set in `hub/hub.config.json`.

## Phase 03: brand system
Phase 03 uses the **brand-system-studio** skill (installed at `~/.claude/skills/brand-system-studio/`, source `~/Downloads/brand-system-studio`). Its files live in `03_Brand_Identity/`. Every step ends at a gate where Mikky picks.

| Phase | Output | Mikky decides |
|---|---|---|
| 0 Intake | `BRIEF.md` (from the PRD) | missing answers |
| P1 Research | `brand/research/01-asset-audit.md`, `02-brand-teardown.md` | scope + P1 list |
| P2 Inspiration | `brand/inspiration/<slug>/` with `_sources.md` | quick look |
| P3 Directions | `brand/directions/directions.md`: 3 directions rendered on P1 assets, with references shown | one direction or a merge |
| Gate | `shared/design-system/tokens.json` | palette + fonts |
| P4 Identity | `brand/guide/`: logo rules in units of c, colourways | official colourways |
| P5 Assets | `brand/assets/<slug>/<id>/`: 2 structurally different variations each | A or B |
| P6 Guide | `brand/guide/index.html` + ZIPs | approve |
| P7 Launch | exec deck + 15–20 s launch film, 5 sound options | cut + sound |
| P8 Hand-off | QA + `brand/FIGMA-HANDOFF.md` | done |

**Scope guard (usage budget):** run P1 → P3 → token gate → P4 → **P1 assets only**, then stop and review. Skip the full 300-reference capture unless it's needed.

## Rules we hold to (from the skill)
- The logo is never redrawn, stretched, recoloured outside the approved colourways, rotated or filtered. It can only be scaled evenly, moved or mask-revealed.
- Tokens only. A missing token goes into `shared/TOKEN-REQUESTS.md`. Status colours are never decoration.
- The company is the hero; products appear as content.
- Numbers only from `shared/content/facts.json` (`{{placeholders}}`). Drafts with unconfirmed numbers say DRAFT.
- Credit every reference. Never fabricate sources, metrics or licences.
- The approved folder holds clean, exact-size files only. Mockups go in `_mockups/`.
- Ask before deploying, posting or sending.

## Taste rules (from real client corrections)
- No AI-looking people. Show people *using the product*. No placeholder boxes. No old-site imagery reused.
- One hero idea plus 2–3 supporting elements. Mix backgrounds, with at least one variation on white. Spend boldness in one place.
- Assets are art plus logo. No URLs or status badges. One decisive line of copy.
- Patterns scale with the canvas (dot spacing = width ÷ 240), barely visible, never behind body text.
- Execs don't read: one line per screen, short separate images, no unrequested PDFs.

## Per-asset self-review
One focal point · logo untouched with clear space · safe zones on every size · contrast ≥ 4.5:1 (3:1 for large text) from token pairings · ≤ 1 accent · restraint · real, licensed imagery · one line of copy · pattern scaled to the canvas.
File-size limits: share image ≤ 300 KB · email HTML ≤ 102 KB · YouTube thumbnail ≤ 2 MB.

## File map
```
00_Project_Overview/        Product_Vision.md (product source of truth), Plix_Workflow.md (process), Agent_Deliverables.md (what each agent must deliver), Project_Roadmap.md, Decision_Log.md, Skills_Map.md
01_Product_Strategy/        Phase 01: idea, market, competitors, strategy
02_PRD/                     Phase 02: requirements, flows, feature specs, acceptance criteria
03_Brand_Identity/          Phase 03: BRIEF.md, brand/ (research, inspiration, directions, guide, assets, PICKS.md), shared/ (tokens, logo, facts.json), Logo/
04_UI_Research/             Phase 04: References/, Categorized_References/
05_Design_System/           Phase 05: tokens, components, guidelines
06_Mobile_App/              Phase 06: UI_Screens/, Prototypes/
07_Development/ 08_QA/      Phase 07
09_Launch/                  Phase 08: Marketing_Assets/, launch checklist
hub/                        Local docs hub (port 10012)
HANDOFF.md                  Where we stopped and what's next
```

## Decisions
- 2026-11-02: run Plix through the brand-system-studio workflow. The brand scope gets confirmed once the PRD lands.
- 2026-11-02: adopt Mikky's 8-phase workflow and the `00_`–`09_` folder structure. The full log is in `00_Project_Overview/Decision_Log.md`.

## Credits
- Workflow: the `brand-system-studio` Claude skill (downloaded 2026-11-02).

## Update 2026-11-10
PRD is v0.7 (see the top of `02_PRD/Product_Requirements.md`). New in the prototype: S01b intro, one-course S02, working Import, password on Make private, Pages and Cover up on Publish, footer stamp, compressed imports, locked PDFs. Phase 07 is still blocked on Mikky's screen sign-off and the dev tool installs (Flutter isn't on this Mac).

PRD v0.8 (same day) adds Pass it on (`FR-PAS`, P1), specified only (S72 isn't designed). Ask for notes was built and then removed the same day (archived in `06_Mobile_App/Prototypes/versions/removed-ask-for-notes/`).

Screens signed off 2026-11-10. Handover to the Flutter developer: private GitHub repo, read `START_HERE.md` first. The prototype is at https://plix-prototype.pages.dev on Cloudflare Pages, behind a password held by Mikky.

## Update 2026-11-23
Phase 07 is underway with the developer. Upload is now real (branch `feat/file-upload`): ML Kit/VisionKit scanning, import with the 50 MB / damaged / 300-page / password checks, PDFs that persist on the phone, and publishing through R2 (`upload_url` → `publish_resource`). Decision: saving never publishes. Live-database drift and the steps to deploy are in `07_Development/HANDOFF-upload.md`.

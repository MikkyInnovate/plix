# Parallel wave, 2026-11-06: shared brief for every agent

Mikky asked for all agents to run at the same time. Read this file fully before you start. Your own task is in the message the PM sent you.

## Read first (project root: `/Users/admin/Desktop/Personal Projects/Plix`)
1. `CLAUDE.md`, then `README.md`.
2. `00_Project_Overview/Agent_Deliverables.md`: your phase's row, plus the locked facts.
3. `00_Project_Overview/Plix_Workflow.md`: your phase, including the Phase 06 review rule.
4. PRD, for your screens: `02_PRD/Product_Requirements.md`, `Feature_Specifications.md`, `Acceptance_Criteria.md`, `User_Flows.md`, `flows/`.
5. `05_Design_System/App_Architecture.md` (screen IDs, nav map, sheets) and `05_Design_System/Components.md`.
6. **Inspo:** `04_UI_Research/Selected_References.md` (1–3 refs per screen ID, with the reason) and `UI_Interaction_Guidelines.md`. Design from these.
7. Art: `05b_Illustration/inventory.md` and `HANDOFF.md`. Use the existing art by screen ID. The squirrel is shelved.
8. Skills (see `00_Project_Overview/Skills_Map.md` § App phases): `plix-design-system` (always), `emil-design-eng`, `frontend-design`, `break-ui`, and `plix-illustration-standard` if you place art.

## The visual standard is approved. Match it.
- The Slice 0 board, direction A "The pile": `06_Mobile_App/UI_Screens/index.html`, the screens `S10-library/a-pile.html`, `S12-document/a-pile.html` and `S30-explore/a-pile.html`, and `_shared/`.
- Reuse `_shared/`:
  - `app.css`, and `app.js` (frame fitting with `fitFrame`)
  - `pile.css` and `pile.js`
  - `data.js`
  - the final nav in `nav.js` and `nav.css`: E1 clean white capsule, G1 lens, M1 slide
  - Phosphor icons in `icons.js`
- **Mikky's rules:**
  - The app is pure white with neutral greys.
  - Orchid appears only on: Scan and the primary action, the active nav tab, selected states, badges, links and celebrations.
  - Calm, iOS-standard chrome. Nothing gamey: no stickers, slabs or tilt in the chrome.
  - Phosphor icons only: Regular at rest, Fill when active or selected.
- **Every screen shows every state:** populated, empty, loading, error, offline, guest and member where they differ, and worst-case data. Show each in light and dark, at 360 and 412 dp. Frames are static designs; interaction comes later, at the prototype step.

## Working in parallel (other agents are editing at the same time)
- **Do not edit existing files** in `06_Mobile_App/UI_Screens/_shared/`, in another slice's folders, or in `UI_Screens/index.html`.
- Put new shared code for your slice in `_shared/slice-<N>/` (new files only).
- If you need a change to core `_shared/` or a Phosphor glyph that's missing, add it in your slice file (the SVGs are in `_shared/vendor/phosphor/`, or in `@phosphor-icons/core`). Then list the change under **Merge requests** in your HANDOFF.
- Leave the PM's files alone: `hub/`, `../TRACKER.md`, `Decision_Log.md`, `PM_Updates.md`, `Open_Picks.md`.

## Before you hand back (no broken mockups)
- Screenshot every frame and check each one by eye. Look for:
  - clipping or cut text
  - overflow
  - content under the nav or the Scan button
  - anything showing above the app bar or status bar, or stray marks
  - a misaligned badge

  Fix everything you find. Automated checks don't replace this look.
- Run Playwright at 390 and 1440: 0 errors and no sideways scroll.
- Run the lint: `node 03_Brand_Identity/shared/design-system/lint.mjs <path>`.
- Put temporary Playwright scripts in `/Users/admin/Desktop/Personal Projects/Clastro Studio/tools/` and delete them afterwards.
- Never fabricate anything. Demo data must be obviously made up.
- No deploying, posting, signing up or buying anything.
- Hand back in **5 lines or fewer**:
  - the frame count and the screens covered
  - at most 2 questions that truly need Mikky
  - your merge requests
  - anything unresolved

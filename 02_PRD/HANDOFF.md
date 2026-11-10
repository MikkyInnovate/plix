# Phase 02 PRD: HANDOFF

## 2026-11-05 · PRD owner · PRD v0.6 roll-up

**Status:** delivered. Waiting on the PM's check. Phase 06 can design from it now. Every item marked "PM default (reversible)" can be flipped by Mikky.

### What was delivered
| Path | What changed |
|---|---|
| `02_PRD/Product_Requirements.md` | v0.6 · 2026-11-05. A "Changes in v0.6" table at the top (FR, change, source). **28 FRs changed** (IDs kept) and **4 added** (new family §5.9 `FR-NOT-01` to `FR-NOT-04`). NFR rows for permissions, distribution, privacy, limits and motion. §7 nav rules. §9 screen list now matches App_Architecture (32 + 4 + 3 = 39, plus 13 surfaces). §10 data additions. §11 integrations. New §13b (brand and design rules that bind Phase 06). §14 C13–C15. §15 cut from 17 items to 5 open questions, each with a recommended default, plus a "Resolved in v0.6" list |
| `02_PRD/Feature_Specifications.md` | v0.6. Nav rules, new states (S06, S12, S16, S20, S21, S22, S40, S41, S43, S50, S60, S62, S63, A02, W01), a new table of the 13 surfaces (T1–T4, ICON, SYS-perm…), totals corrected to 32 |
| `02_PRD/User_Flows.md` | v0.6. F2, F4, F5, F8 and F9 updated. New sections for the v0.6 parts of F13 (Make private) and F19 (earned icons) |
| `02_PRD/Acceptance_Criteria.md` | v0.6. Every new or changed FR has a criterion: 11 changed, 28 new (listed at the top of the file). New "Profile, Tag and earned icons" and "Notifications" sections |
| `02_PRD/HANDOFF.md` | This file (new) |

v0.5 copies of the four files are in the session scratchpad, not in the project.

### PM defaults I set (reversible, please log them in Decision_Log)
- **§15 #13 data model:** `devices`, `notification_settings`, `earned_totals`, `institution_requests`, `moments`. `reports.target` (resource / sender). `resources.status` gains `private`. `profiles.send_paused`. Engineering confirms the shape in Phase 07.
- **§15 #15 guest states:** S16 shows an empty state with no sign-in wall. S17 can't be reached. S62 shows only the device rows. Guests see the six icons as earn tiles, and pages they scan count towards Chill once they sign in.
- **§15 #16 sender reports:** an A02 "People" section, grouped by handle, with the reported send attached (only that copy can be opened). The actions are Dismiss, or Uphold, which pauses that member's sending.
- **Small ones needed for testable FRs:**
  - Tier 4 fires at most once a calendar month, at the first refresh where the This month rank is 10 or better.
  - All notification switches are on by default.
  - The list of moderation reasons lives in S51 (no new screen).

### Applied from decisions already logged
- §15 #10, #11, #12, #14 and #17 (Decision_Log 2026-11-04).
- Tech B1–B6 and B8–B10.
- Voice C1–C9 (the voice-and-tone §7 recommendations).
- "Show my Tag on Me".
- No gloss.
- The final button style.
- Photography only on print and social (2026-11-05).
- Architecture, design system and brand guide approved (2026-11-05).
- The working domain useplix.app.

### Contradictions found (not fixed: they're outside my files)
1. **"#3 on campus" rank card (04.01, approved by Mikky 2026-11-04)** needs a campus rank, but the MVP leaderboard is global only (FR-LDB-01), and the rank card is P1 (FR-PRF-05). Now §15 #5.
2. **voice-and-tone §4.7, the S40 checkbox** "I made this, or I have the right to share it." drops FR-PUB-05's "isn't something that's sold" clause, which is the core copyright rule. Now §15 #3.
3. **voice-and-tone §4.8, the S34 reasons** (5 of them) leave out "personal information" and "unreadable", which are in FR-MOD-02. FR-MOD-02 is kept. The voice deck needs both reasons added.
4. **voice-and-tone §4.9, the S43 line** "already opened this, so it can't be unsent" contradicts FR-SND-08 (unsend works until the recipient **saves** it). The FR is kept. The string should say "saved".
5. **CAMERA "for the fallback only"** is true for the runtime ask, but cunning_document_scanner declares CAMERA in the manifest for every install, so the Play listing and Data safety show Camera (Technical_Feasibility §B). Noted in §6.
6. The **"points stay on Make private"** PM default goes against audit M4's recommendation (ledger −1). The PM default is applied and logged as C13.

### Unfinished, and why
- Copy is still needed in voice-and-tone for: the S16 guest empty state, the S20 camera ask and denied states, the S21 over-300-pages state, and the A02 People actions. I didn't write brand copy into brand files.
- The audit's other Medium and Low findings (M1–M3, M5–M17, L4, L6, L8, L9, L11, L12) aren't rolled in. They have no decision yet (Decision_Log 2026-11-03).
- `05_Design_System/_src/architecture-data.mjs` still cites "PRD v0.5" and lists T4 as "celebration.md (no FR yet)". The architecture owner should point it at FR-LDB-07 and regenerate.

### For the next agent (Phase 06)
- Design from v0.6. Use App_Architecture for components and entry points, and voice-and-tone §4 for strings.
- Read §13b first: flat only, Sticker book art, no photos of people, the Tag instead of a name or photo, and the button treatment only on the primary button and Scan.
- S40 is a full-height sheet or a pushed screen.
- T1–T4 and ICON follow `celebration.md`, one moment at a time.

### For the PM
- Log the PM defaults above in `Decision_Log.md`.
- The context pack in `Agent_Deliverables.md` still says "PRD v0.3". It should say v0.6.
- The README status line still says PRD v0.4.
- Carry the 90-day goal (old §15 #6) into `Project_Roadmap.md`.
- Update the Plix row in `../TRACKER.md` if you count this as a stage change.

### Open questions for Mikky (PRD §15, max 5)
1. The launch catalogue: the taxonomy, the Fresher shelf courses and who seeds them.
2. The reward programme.
3. The publish confirmation wording (needs a legal read).
4. Whether "students helped" stays when moderation removes a point.
5. "#3 on campus" against the global-only leaderboard.

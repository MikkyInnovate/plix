# Handoff: Phase 05

## 2026-11-04 · Product Designer · Step 3 App architecture

### Delivered
| Path | What it is |
|---|---|
| `05_Design_System/App_Architecture.md` | Screen inventory (all 39 PRD IDs + 13 surfaces inside them + 7 ways in + 3 Android hand-offs = 63 nodes), navigation model (tabs and stacks, rules, deep links, guest vs member), feature groups, screen-to-screen relationships (114 links), shared component needs, data and integration dependencies per screen, function catalogue, gaps |
| `05_Design_System/navigation-map.html` | Interactive map. The 4 tab stacks + the Scan button, shared flows, ways in. Click a screen: purpose, where it comes from and goes (with lines), states, components (requested ones flagged), the real 05b art (light/dark), data, FRs, gaps. Paths: Everything · Guest · Member (Me shows the Tag) · Admin · Deep links. Search, `#S32` deep links, light/dark. Tokens and components only |
| `05_Design_System/_src/architecture-data.mjs` + `build-architecture.mjs` | One data source for both files. `node 05_Design_System/_src/build-architecture.mjs` rewrites the generated MD tables and the map's data, and fails on a dangling link, a missing PRD screen, an unknown component or a missing art file |
| `03_Brand_Identity/shared/TOKEN-REQUESTS.md` | 22 component requests appended (CR-01, CR-02, CR-04 to CR-23). CR-03 is the segmented control already open |
| `02_PRD/Product_Requirements.md` §15 | Open items 9–17 added (the PRD conflicts below). No other PRD text changed |

### Verified
- `lint.mjs` on `navigation-map.html`: **clean**. Build: 63 nodes, 114 edges, 0 dangling, all 39 PRD IDs present, every illustration ID exists in light and dark.
- **Playwright** (Chromium, file URL) at **1280 and 375**: **0 console, page or request errors**; **no horizontal scroll** (also after every click and in dark mode). All 63 nodes clicked: each one selects, opens its panel and sets the hash; every art image loads (light and dark). Lines draw at 1280 and are hidden at 375 (the panel becomes a bottom sheet). Path chips, Escape (focus returns to the node), panel links, nav-bar tabs, search + Enter, `#W01` deep link and hash changes all work. Keyboard focus ring visible. The test script was deleted after the run.

### Decided here (small, reversible; listed in App_Architecture §2.2)
- **Which stack:** a screen opens in the current tab's stack, except S12 (always Library) and links/pushes (the owning tab).
- **Nav bar** hidden on task and full-screen surfaces: S01–S06, S13, S20, S33, S63, T4.
- **Scan button** on S11, S14, S15, S16; hidden on S17, S31, S32.

### Gaps found (details and fixes in App_Architecture §8)
**PRD conflicts (added to PRD §15 as items 9–17):**
1. Feature_Specifications says 33 app screens; it lists 32.
2. "No camera permission" (FR-DOC-01, AC-DOC-01) vs the PM default that accepts CAMERA for the fallback scanner. S20 lacks those states.
3. Import cap: 50 MB (S22) vs 100 MB (PM default).
4. Tier 4 "top 10" and the earned-icon moment have art and copy but no FR.
5. Data model misses FCM tokens, notification switches, earned-icon totals, the "Not listed" queue, and "seen" state for moments and the Me dot.
6. "Back to private" has no screen location; audit M4 is still open.
7. Guest states for S16, S17, S62 are unspecified.
8. Sender reports have no home in A02.
9. Small confirmations: leaderboard row → profile, "Waiting to publish", the S60 guest card's reason, where people land after deleting.

**Not PRD (for other owners):**
- **S40 vs the design system:** up to 9 fields, but the sheet rule is ≤ 4. Phase 06 should use a full-height sheet.
- **05b inventory:** rows `s62-icon-earned-1/2` predate Ship Six; S62 should use `05b_Illustration/app-icons/`.
- **Technical_Feasibility:** the "paste a link" fallback isn't in the PRD and isn't adopted.

### Not done, and why
- **Hub:** not edited (PM-owned). The PM should add `05_Design_System/App_Architecture.md`, `navigation-map.html` and this file to `hub/hub.config.json`.
- Decision_Log, Roadmap, TRACKER: not touched (PM-owned). The 3 small decisions above need logging if Mikky keeps them.
- `Design_Tokens.md` and `Components.md` belong to the Design System Agent (same phase), not to this step.

### Open questions for Mikky
1. Keep the 3 small navigation decisions (stack ownership, nav bar hidden on task screens, Scan on Library sub-lists)? Recommended: yes.
2. PRD §15 items 10–12 and 14 need your call (camera, import cap, tier 4 + icon moment, "back to private").

### What Phase 06 needs
- **Start from the map:** each node's panel is the screen brief (states, components, art, data). The Flow Lab stays the state-by-state walkthrough.
- **Components first:** CR-01, CR-04, CR-07, CR-08, CR-09, CR-12 block almost every screen. CR-15 (page grid) blocks S12, S13, S21, the core notebook loop.
- **High-risk screens first** (Flow Lab and Phase 04 agree): S21 target picker, S12 "just added" + T1, the S05 → S06 → notification ask → resume chain, S17, the empty states, S50.
- **Name surfaces by these IDs** (`S12-more`, `T1`, `SYS-perm`…) so screens, art and code line up.
- **Keep the data source current:** if a screen, state or link changes, edit `_src/architecture-data.mjs` and rerun the build.

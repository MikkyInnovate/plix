# Handoff: Phase 02 · UX Flow agent

## 2026-11-03 · UX Flow agent · Flow Lab v1

### Delivered
| Path | What it is |
|---|---|
| `02_PRD/flows/index.html` | **Plix Flow Lab**, one self-contained page (plain HTML/CSS/JS, Geist from Google Fonts only). Three modes. **Flow map**: 20 flows as node diagrams (screens, decision diamonds, system steps, error states, endings), where clicking a node shows its screen ID, FR text, spec states, acceptance criteria, exits and any assumption. **Walkthrough**: a 360×780 greyscale phone wireframe with tappable hotspots that follow every branch, plus Back, Restart, a step counter, "You are at S21 · FR-…" and the path breadcrumb. **Coverage**: every screen and MVP FR with the flows that reach it, with unreached rows in red. There's a "Validated" tick per flow, saved in localStorage. The URL hash deep-links (`#/map/F4`, `#/walk/F2/s12b`, `#/cov`). |
| `02_PRD/flows/UX_Flow_Audit.md` | 5 High, 17 Medium and 12 Low findings, each with a location and a fix. Also covers PRD conflicts, taps-to-value, the 11 added flows and the 19 assumptions. |
| `02_PRD/flows/HANDOFF.md` | This note. |

**Verified (Playwright, http://localhost:10012/f/02_PRD/flows/index.html):** the graph check found 0 problems: every node is reachable from its flow's start, every node can reach an end, and there are no dangling edges. All **443 hotspot transitions** were clicked, each landing on the expected node. Every flow was played start → end by real clicks, and Back was checked. Coverage: **39/39 screens** and **62/62 MVP FRs** (FR-CLA-04 is architecture only, marked n/a). 0 console or page errors. No horizontal scroll at 390, 768 or 1280. It works inside an iframe, and keyboard Enter on a hotspot and Backspace for back both work.

### Unfinished, and why
- **The hub link isn't added.** The task said not to edit the hub. Rule 7 asks for new files in `hub/hub.config.json`, so someone allowed to edit the hub should add `02_PRD/flows/index.html`, `UX_Flow_Audit.md` and `HANDOFF.md`.
- **Roadmap and Decision Log aren't updated.** Out of scope for this agent (only `02_PRD/flows/` was writable).
- **Validated ticks are per browser.** They live in localStorage, so ticks made in one browser don't show in another.
- **The map layout is automatic.** On wide flows (F4, F9, F10) the loop-back lines bunch up on the right. It's readable, but not hand-tuned.

### Open questions for Mikky
1. **Offline publish: queue it or disable it?** (Audit H3. The recommendation is to queue.)
2. **Should approval and rejection send a notification?** That means relaxing principle 2 to cover "things that concern the user". (H4)
3. **When should the notification permission be asked?** Recommendation: right after the Tag is created. (H2)
4. **Should "join the leaderboard" be dropped as a sign-in reason?** (H5)
5. **What does "Make private" do to points, Saved items and sent references?** (M4)
6. **Raise the page cap for textbooks?** (M12)
7. Confirm or reject the 19 assumptions listed at the end of the audit.

### What the next agent (UI research / design) must know
- **The Flow Lab is the screen-by-state inventory.** Every state that needs a design is a node. Use Coverage mode as the checklist, and the "State" line in each node's details as the frame list.
- **The wireframes are deliberately greyscale and low-fi.** They fix structure, copy and hierarchy, not layout. Don't copy their layout as a design direction.
- **Design the high-risk moments first:** the S21 save sheet's target picker (H1), the S12 "just added" moment and its toast, the sign-in sheet's reason line plus resume (F11), S17 Requests, the empty states (F16), and the S50 celebration tone (no "you fell behind" anywhere).
- **Copy used in the wireframes follows the PRD.** Lines not taken from the PRD are marked assumed. The public identity is called **Tag** everywhere.
- If audit fixes are accepted into PRD v0.4, update the flow data in `index.html` (the `FLOWS` array, one object per node) and rerun the tests. Test scripts were kept outside the repo.

## 2026-11-03 · UX Flow agent · Flow Lab v1.1 (FR-PRF-06)

### Delivered
- **F19 now includes Settings › App icon:** the icon grid, picking an icon, the launcher note dialog, the switch (a system step citing AC-PRF-06) and the "App icon changed" state. A decision checks whether the celebration icon has been earned. If not, a sheet explains how to earn it, and the flow returns to the grid. The copy says "earned" throughout and never "unlock".
- FR-PRF-06 and AC-PRF-06 are added to the Lab's reference data, and the S62 spec row is updated.
- **Re-tested:** 454/454 hotspot transitions pass. Coverage is 39/39 screens and 63/63 MVP FRs. 0 errors.
- New audit item **M18**: a "top 10 this month" icon must never be taken back. Use cumulative milestones only.

### Open question for Mikky
- Once a celebration icon is earned, is it kept forever? (Recommended: yes. See M18.)

## 2026-11-03 · UX Flow agent · Flow Lab v1.2 (PRD v0.4)

### Delivered
- **Version label is now PRD v0.4.** Only `index.html`, `UX_Flow_Audit.md` and this file changed. `navigation.html` was not touched. The "Validated" localStorage key (`plix-flowlab-validated-v1`) is unchanged, so existing ticks survive.
- **Nav option B everywhere.** The phone has 4 tabs (Library · Explore · Leaderboard · Me). An extended floating "⊕ Scan" shows on Library and Explore, and "⊕ Add pages" shows inside a document (S12). Both are hidden on Leaderboard and Me, and while a toast is showing. The edge hot name `tab-scan` now means the floating button.
- **New flow F21 · Home-screen shortcuts.** Long-press the Plix icon → "Scan" or "Add pages to MTH 101 notes" → scanner → save sheet (target fixed for the second one) → toast. F15 (landing rule) now lists "From a home-screen shortcut".
- **H1:** S21 shows the target notebook large plus 3 recent-document chips (tapping a chip switches the target, F2 `s21c`). The S12 toast reads "Added 4 pages to MTH 101 notes · Undo · Move…". Move… opens a picker and moves only the new pages (F2 `mvp` → `s12mv`).
- **H2:** the notification permission is asked right after S06 in F4 and F11, with a denied branch (Library badge and Me dot still work). F10 no longer asks on opening Shared with me. It asks "did @tolu allow notifications?".
- **H3:** F12 now has Publish offline → "Queued. Publishes when you're back online" → "Waiting to upload" in Me → sync on reconnect. Send stays disabled offline, with the reason. F4's queued path also ends in Me.
- **H4:** F13 sends "Your MTH 101 notes are live" and "Your GST 111 essay needs a fix" pushes, and the Me tab shows a dot. F14 shows the dot too (push copy for removal is assumed).
- **H5:** "join the leaderboard" is removed as a sign-in reason (FR text, AC-ONB-06, S60 guest card, F11 trigger). The S50 guest card is "You join by publishing" + [Go to Library] (F16).
- **Wording:** "Top contributors" heading on S50, [Scan] [Import] instead of [Upload] (S31 no results, F3, empty Library), earned icons ("Helped 100 / 500 students", never taken back), "Add pages" in the UI. "Stack" appears only in the Play Store listing title.
- **Reference data:** FR-ONB-06, FR-DOC-02, FR-PUB-08, FR-SND-06, FR-PRF-06 texts updated. New AC-DOC-02b, AC-NOT-01, AC-PUB-10, AC-PRF-06 updated. The audit marks H1–H5 and M18 "Resolved in PRD v0.4".

### Verified (Playwright, http://localhost:10012/f/02_PRD/flows/index.html)
Graph check: 0 problems. **490/490** hotspot transitions clicked, each landing on the expected node, 0 dead hotspots. Every flow played start → end, and Back checked. Coverage **39/39 screens** and **63/63 MVP FRs**, 21 flows. 0 console or page errors.

### Still open
- The hub link is still not added (see v1). Roadmap and Decision Log are not updated from here.
- Assumed (marked in the Lab): the dynamic shortcut "Add pages to <last document>" is hidden until a document exists; removal push copy; the 19 earlier assumptions stand.
- The "Medium" and "Low" audit findings are still open for Mikky.

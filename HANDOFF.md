# Plix: session handoff (updated 2026-11-04)

## Where we are now
- **Brand locked:** Orchid #B04FA8, logo B (Tag sticker), Plix Sans (working pick).
- **Squirrel mascot shelved.** The files are archived in `03_Brand_Identity/brand/mascot/`.
- **Illustration style is flat Sticker book v1.** Round 3 is finished. The spec is `05b_Illustration/style.md` and the art is `05b_Illustration/routes/r1-final.jpg`.
- **Waiting on Mikky:** approve round 3 and `style.md`, plus the older open items below.
- **Next:**
  1. Rewrite `05b_Illustration/inventory.md` for stickers (05b.1).
  2. Rewrite the `plix-illustration-standard` skill (it still describes the squirrel).
  3. Test dark mode.
  4. Produce the P1 illustration set.
  5. Then P4c icons (Hugeicons) and P4d design system.
- The Nov 3 notes below are history. The "Waiting on Mikky" list still applies.

---

# Plix: session handoff (2026-11-03)

Read this first next session, then `00_Project_Overview/Agent_Deliverables.md`.
**Docs hub:** `node hub/server.mjs` → http://localhost:10012

## Done and approved
- **PRD v0.4.** MVP ships whole. Nav **option B**: 4 tabs plus a floating "⊕ Scan", plus long-press shortcuts. Alternate app icons are earned, never unlocked. The UX audit H1–H5 and M18 fixes are in.
- **Flow lab v0.4** (`02_PRD/flows/`): 21 flows, all 39 screens, 63/63 MVP FRs, tested. Navigation preview in `02_PRD/flows/navigation.html`.
- **Brand intake:**
  - Name **Plix**, store title **"Plix: Scan, Stack, Share Notes"**, tagline **"Scan. Stack. Share."**
  - Identity: the **Tag**.
  - Love: Duolingo (no streaks). Avoid: AI look and Nigerian clichés. Must feel: useful, cracked, product-grade.
- **Brand platform approved** (`brand/research/04-brand-platform.md`): "One notebook. Everyone's notes." Personality: Useful, Sharp, Generous, Proud of you. 8 visual rules.
- **Research:**
  - Asset audit v2.1: 42 P1 assets with the mascot on hold.
  - Teardown, logo research, name protection.
  - Voice and tone guide: a 139-line copy deck.
  - Tech feasibility: PDF engine = pdfrx_engine (MIT), fallback PdfBox-Android.
- **Inspiration:** 152 credited references. Mikky: "I love them, we need more".
- **Phase 04 early:** 230 UI references (35 raw, the rest marketing frames or spec diagrams).
- **Mascot: squirrel.** Its character is designed after the logo pick.
- **Brand colour: squirrel orange/rust lead (final).** Navy or ink may support.
  - Must be distinct from Clastro (Blue #3065EE, Marigold #F5B014).
  - Must not be a Strava #FC4C02 look-alike.
  - Needs a darker text-safe shade.
- **Domain:** working domain **useplix.app** (likely free, not bought). Dream domain plix.app (taken, expires 2027-08).

## Next step: P3 Directions (re-running now as 3 parallel agents d1, d2, d3; then the PM assembles the document)
- Same brief as before (see the P3 row in Agent_Deliverables).
- **All 3 directions orange/rust-led:**
  - (a) rust + deep navy
  - (b) bright squirrel orange + warm paper
  - (c) deep russet + crisp neutrals
- Show Clastro and Strava swatches for contrast. No squirrel drawing yet.
- Output to `03_Brand_Identity/brand/directions/` (index.html brand document + directions.md + PDFs).
- Each direction applied to 6 assets: icon on a home-screen row, "helped 5 students" card, OG card, Tag/Plix ID, Library screen with nav B, flyer.
- Plus 6–10 extra references per direction.
- **Tip:** split the work to avoid stalls. One agent per direction, or build the document first, then the assets.

## Waiting on Mikky
1. **6 tech questions** (Technical_Feasibility.md): reword AC-DOC-03a, keep source JPEGs until backup, fallback camera permission, phone emoji at launch, test phone and package id (suggested `app.useplix`), Syncfusion only as a last resort. "All yes" works.
2. **9 voice-and-tone questions** (e.g. "Waiting to publish", no exclamation marks, at most 1 push per hour).
3. **Name protection:** claim @plixapp, buy useplix.app, book a trademark search.
4. **Flow audit:** Medium/Low items and the 21 "assumed" behaviours. Walk the Flow lab and tick Validated.
5. **Optional:** phone screenshots of real empty, error, offline and leaderboard states, saved to `04_UI_Research/References/`.

## After directions
Logo concepts (P3b) → squirrel character (P3c) → colour (P4a) → type (P4b) → icons, Hugeicons (P4c) → design system plus the `plix-design-system` and `plix-brand-asset-builder` skills (P4d) → P1 assets → brand guide.

## 2026-11-10: handover to the Flutter developer
Done: page-level duplicate check and stamp link in PRD v0.8, `START_HERE.md`, private GitHub repo. Left out of the repo through `.gitignore`: strategy docs, UI references, tools, and brand files the app doesn't use.
Prototype link: https://plix-prototype.pages.dev on Cloudflare Pages (Mikky's choice), behind a Basic Auth function. The password is a Cloudflare secret, not in the repo. The deployed copy is a snapshot: redeploy after prototype changes.

# Plix: start here

Plix is a free Android app for students: scan notes into PDFs you keep adding pages to, publish them to a community library, and find what others shared without an account. It is built with Flutter and Supabase, and has no AI.

**Where things stand (2026-11-10):** the design is signed off and there is a clickable HTML prototype of the whole app. The real app is not built. Nothing in this repo has been compiled or run in Flutter yet.

## 1. See the app

**Online:** https://plix-prototype.pages.dev (username `plix`, ask Mikky for the password). The first load can take a minute.

**On your machine:** you need Node. From the repo root:

```bash
node hub/server.mjs
```

Then open http://localhost:10012/f/06_Mobile_App/Prototypes/index.html. `hub/hub.config.json` sets the port.

The **Prototype** button (bottom right) switches account, network and theme, and has **Reset to first run**. On a phone-width screen, tap the top-left corner of the status band to open it. The hub at http://localhost:10012 also lets you search every doc.

## 2. Read in this order

1. `02_PRD/Product_Requirements.md`: what to build. IDs like `FR-DOC-03` are used across every doc. **MVP** ships in v1, **P1** is the next release.
2. `02_PRD/Feature_Specifications.md`, `02_PRD/User_Flows.md`, `02_PRD/Acceptance_Criteria.md`: screens, flows, and the test for each feature.
3. `07_Development/Technical_Setup.md`: stack, repo layout, tools to install, and the 16-step build order (§7).
4. `07_Development/Technical_Feasibility.md`: risks and the week-1 spikes.
5. `07_Development/Feature_Checklist.md`: track the build here.
6. `03_Brand_Identity/shared/design-system/flutter/README.md`: the design system in Flutter.
7. `00_Project_Overview/Decision_Log.md`: why things are the way they are. Newest at the bottom.

## 3. What you use, and how

| Folder | What it is | How to use it |
|---|---|---|
| `03_Brand_Identity/shared/design-system/flutter/` | Theme, tokens and components as a Dart package | Build on it. Uncompiled, so expect fixes |
| `07_Development/app/` | Flutter skeleton | Starting point. Uncompiled |
| `07_Development/supabase/` | Migrations, RLS and functions | Build on it. Never run against a real project |
| `06_Mobile_App/UI_Screens/` | One HTML page per screen, with every state | Reference only. Rebuild each in Flutter and match it |
| `06_Mobile_App/Prototypes/` | Navigation, motion and flows | Reference for how things behave. `versions/` holds old options and a removed feature: ignore it |
| `05b_Illustration/` | All illustrations and earned app icons | Use the files as they are |
| `03_Brand_Identity/brand/foundations/` | Voice and tone copy deck, icon map | Use copy strings verbatim |

Screen states are URL parameters, such as `S40-publish/index.html?v=duplicate`. Each page's top comment lists them.

## 4. Where to start

1. Install the tools in `Technical_Setup.md` §5. It needs Flutter 3.47+.
2. Compile the design system package and fix what breaks.
3. Run the week-1 spikes. **S1 (adding pages to a PDF and saving safely) comes first, because everything depends on it.**
4. Follow the build order: first run, then scan, save and Library.

## 5. Rules

- Tokens only. No raw colours, sizes or fonts. Missing a value? Ask, don't invent one.
- Components before custom ones. Copy comes from the copy deck.
- App UI is white and neutral, with Orchid only where the design system allows it.
- No AI, ads on study material, streaks, guilt notifications, or "upload" and "unlock" in the UI.
- Never commit keys. `07_Development/.env.example` lists what's needed.

## 6. Known gaps

**In the prototype, faked only:** scanning, sign-in, publishing, Pages, Cover up, Make file smaller and locked PDFs. No real file is changed.

**In the PRD (v0.8), not in the prototype:**
- Good-news alerts and follow a course (MVP)
- Page-level duplicate check, `FR-PUB-07` (MVP)
- Weekly email, `FR-MAIL` (P1)
- Pass it on, `FR-PAS` (P1, needs a test on two low-end phones first)
- Campus cup, `FR-LDB-09` (P1)

**The backend and skeleton were written on 2026-11-06, before PRD v0.7 and v0.8.** They still need: private passwords, partial publish, Cover up, the footer stamp, compressed imports, locked PDFs and `resource_page_fingerprints`.

**Unproven technical points:**
- On-device PDF compression on a 2 GB phone (`FR-DOC-21`). Check this one early, because it may need to move to the server.
- Cover up must truly remove what's underneath (`AC-PUB-22`).
- The page-level duplicate threshold needs testing on real scans.

**Open rule questions:** `Technical_Setup.md` §9, each with a working default.

**Still needed from Mikky:** Play Console and app ID (working package id `app.useplix`), Firebase, Supabase, Google OAuth client, the `useplix.app` domain, legal review of the takedown declaration, the moderation rule for password links, and the launch course list with about 100 seed files.

Questions go to Mikky.

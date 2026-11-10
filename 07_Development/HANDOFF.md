# Phase 07 pre-work: Handoff (2026-11-03)

## Delivered
- `07_Development/Technical_Feasibility.md`: 10 sections, risk register (17 risks), recommended stack, 10 open questions, source list.
- This file.

## Headline
- **PDF append:** pdfrx_engine (MIT, PDFium) primary; PdfBox-Android (Apache-2.0) via platform channel fallback; Syncfusion Community only as last resort (needs registration; limits: under $1M revenue, 5 or fewer developers, 10 or fewer employees, under $3M outside capital). iText and MuPDF are AGPL: rejected.
- **Not yet proven:** that pdfrx keeps the text layer on append, and "byte-identical" (AC-DOC-03a) is probably unachievable on a rewrite. Week-1 spike S1 decides.
- **Install size:** estimate 17–24 MB download (assumed, not measured). ML Kit scanner module is downloaded by Play services, not in the APK (about 300 KB SDK cost per Google).

## Week-1 spike order (about 7 days total)
S1 PDF append + atomic save (2d, gate for everything) · S3 viewer perf (0.5d) · S2 scanner incl. no-Play device (1d) · S6 App Links + Install Referrer (1d, needs Play Console) · S4 alternate icons + shortcuts (1d) · S5 shortcuts (0.5d) · S7 push (0.5d) · S8 Supabase RLS/ledger (1d) · S9 size + cold start on a real low-end phone (1d).

## Open items / not done
- Nothing was built or run; Flutter not installed. All sizes without a source are marked assumed.
- Unverified: firebase_messaging, sqflite, PostHog/Sentry/Crashlytics versions, Supabase Storage RLS specifics, Impeller on low-end Android, pdfrx PDFium binary size, Samsung themed-icon behaviour, behaviour of ML Kit scanner without Play services, quick_actions static-vs-dynamic implementation.
- Play policy / data-safety review not researched.
- Questions for Mikky are listed at the end of Technical_Feasibility.md (most urgent: reword AC-DOC-03a, JPEG-source vs PDF-only for scanned docs, fallback-scanner permission, test devices, package id).

## What the dev agent must know
1. Put the PDF engine behind a `PdfEngine` interface so PdfBox-Android can replace pdfrx without touching UI.
2. Append must be: write tmp in same dir, fsync, atomic rename, `append_ops` row for crash recovery (AC-REL-01). Keep `.bak` until undo toast expires.
3. pdfrx: keep source documents open until `assemble()`/`encodePdf()` completes; requires Flutter 3.47 / Dart 3.13 or later (seen on pub.dev; check your installed Flutter).
4. Every launcher `activity-alias` needs the `android.app.shortcuts` meta-data and its own adaptive icon sharing one monochrome drawable. Republish dynamic shortcuts after an icon switch.
5. Target SDK 33+ so POST_NOTIFICATIONS timing is ours; ask after Tag creation.
6. assetlinks.json: static file under `public/.well-known/`, `application/json`, no redirects, Play App Signing fingerprint. Android 15+ re-verifies on up to a 7-day cycle.
7. Read Install Referrer once on first run; `play_install_referrer` (not the discontinued `android_play_install_referrer`).
8. Ledger tables have no client insert policy; writes only from Edge Functions. Free Supabase tier pauses after a week idle: use Pro at launch.
9. Do not bundle the full Noto Color Emoji (about 10 MB CBDT, about 4.8–4.9 MB COLRv1); subset or use system emoji.
10. Per workspace rules: ask before deploying or creating accounts; add a Decision_Log row after Mikky answers the questions; Mikky approves the gate.

---

# Phase 07 Step 1 groundwork: Handoff (2026-11-06, Development Agent)

Started early, in parallel with Phase 06 slices 1–3 (`00_Project_Overview/refs/parallel-wave-2026-11-06.md`). Nothing was installed, compiled, run or deployed. No accounts were created.

## Delivered
- `Technical_Setup.md`: stack and why, repo layout, environments, secrets, the **install command list awaiting Mikky's approval** (§5), CI plan, a 16-step feature build order mapped to FRs, ACs and design slices (§7), and 12 open questions (§9)
- `supabase/migrations/` 0100–0800: 28 tables, 2 materialised views and 2 views. Every table has RLS on (checked by script). Five Storage buckets with policies, column-level grants, client RPCs and server-only `svc_*` rules, plus pg_cron jobs. Rules cite FR and AC IDs; assumptions are marked `ASSUMED` and conflicts `OPEN Qn`
- `supabase/seed.sql` (obviously fake demo data, local only) and `supabase/README.md` (local-first split and fair-play rule map)
- `supabase/functions/`: 10 stubs plus `_shared/`. Each has typed interfaces and validation, then returns 501. They pass `tsc --strict` with a Deno shim
- `app/`: hand-written Flutter skeleton. pubspec uses the DS by path, `phosphor_flutter` and `go_router`. The router shell has the 4 tabs, the floating Scan button, nav-hidden routes (S01–S06, S13, S20, S33, S63, T4), sheet routes and the landing rule. Placeholder pages only. `PdfEngine` and `ScannerService` are interfaces only
- `.gitignore`, `.env.example`, `app/env/dev.example.json` (no real keys anywhere)

## Not done, and why
- No SQL has executed (no Postgres or CLI), so expect fixes on the first `supabase db reset`. No `deno check` and no `flutter analyze` (no SDKs)
- `Feature_Checklist.md` isn't started; it belongs with step 2. Next.js `web/` isn't created yet (feature 8)
- No pgTAP tests yet (listed in `supabase/README.md`)
- Edge Functions are stubs by design

## Open questions for Mikky (the full list is `Technical_Setup.md` §9; the PM can default the rest)
1. **Q3:** a trusted member's auto-live resource earns its point only after 7 days with no upheld report (FR-LDB-02), but AC-LDB-02 says "+1 within 15 minutes". Which wins?
2. **Q10:** is a copyright takedown "hidden" (FR-MOD-05, the point stays) or "removed" (FR-LDB-03, the point goes)?
Plus approval of the install commands in `Technical_Setup.md` §5.

## Merge requests (for the PM)
- `hub/hub.config.json`: add `07_Development/Technical_Setup.md`, `supabase/README.md` and `app/README.md` (Rule 7). I didn't touch the hub (PM file)
- DS Flutter package: `hugeicons` is still a dependency, while the app uses Phosphor. The DS v0.2.2 agent should drop `hugeicons` once the Phosphor port lands, and export the E1/G1 nav widget so `app/lib/router/shell.dart` can swap out its Material `NavigationBar`
- ~~When a git repo is created: decide where the repo root goes~~ Resolved 2026-11-06: the Plix folder is the root (see the update below)

## What the next dev agent must know
1. Run order: approve tools → `supabase start && supabase db reset` → fix SQL → `deno check` → `flutter create` in `app/` (keeps `lib/`), then `flutter analyze` on the DS package first and the app second → spikes S1–S9 from `Technical_Feasibility.md`
2. Rules live in SQL `svc_*` functions (service role only). Edge Functions do auth, validation and Storage, then call one `svc_*`, so each rule is one transaction
3. `points_ledger` is append-only (trigger) and `earned_totals` is increment-only (trigger). Never "fix" a total with an update
4. Resource PDFs are in a private bucket. Downloads go through `record_open`, which returns a signed URL, so hiding a resource cuts downloads at once
5. `sends` has no sender read policy on purpose (AC-SND-04c, silent decline). Unsend uses the `batch_id` returned by `send_file`
6. Build no feature UI until its Phase 06 slice is approved. Build order is `Technical_Setup.md` §7

---

# Update 2026-11-06 (pass 2): Development Agent, Phase 07 Step 1

## Decisions applied (PM, Decision_Log 2026-11-06, reversible)
- **Q3 points timing: no conflict.**
  - AC-LDB-02's "+1 within 15 min" counts from the *last* condition met: the 5th distinct opener, or the 7-day mark for auto-live resources.
  - Cited in `svc_try_award` and `svc_award_sweep` (0600) and in the cron comment.
- **Q10 takedown lifecycle:** open → **hidden** (point paused) → **upheld** (removed, −1 ledger row) or **dismissed** (restored with its point); plus **rejected** (not valid).
  - SQL: new `takedown_status` values. `resources.point_paused`; both leaderboard MVs leave paused points out. `takedown_requests.prior_status`/`hidden_at`.
  - `svc_moderate` actions: `takedown_hide`, `takedown_uphold`, `takedown_dismiss` and `takedown_reject`; `restore` refuses while a takedown is pending.
  - Stubs: `moderate` ACTIONS list; the `takedown_intake` comment.
  - Technical_Setup §9 Q3 and Q10 are marked Decided.
- **Repo root = the Plix folder** (PM). `app/` keeps the DS at `../../03_Brand_Identity/shared/design-system/flutter`. Technical_Setup §2 is updated, and the merge request is withdrawn.
- **`web/` on hold** until the Slice 3 W01–W03 designs land.

## Added
- `supabase/tests/001–010_*.sql`: pgTAP, 215 assertions, **NOT RUN**.
  - Each table is covered for guest, member, other member and admin. Storage is in 009, marked UNVERIFIED.
  - 010 runs the server rules: points, the 7-day sweep, Make private, auto-hide, the full takedown lifecycle and send privacy.
- `Feature_Checklist.md`: all 67 MVP FRs (checked against PRD §5), across features 0–15, each with its ACs, screens, slice and server tests. Rows are ticked only by the reviewer.
  - It also lists six server functions that still have no tests: `svc_publish`, `svc_unsend`, the farm check, `uphold_report`, `svc_delete_account` and the search filters.

## Still open
- Q1, Q2, Q4–Q9, Q11 and Q12 (Technical_Setup §9). The code uses the marked defaults.
- Install commands (Technical_Setup §5) await Mikky's approval. Nothing has executed yet.

## Merge request (PM)
- `hub/hub.config.json`: add `07_Development/Feature_Checklist.md`.

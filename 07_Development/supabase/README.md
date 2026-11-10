# Plix · Supabase

The first schema, RLS, Storage policies, server functions and Edge Function stubs. **NOT RUN.** It was written by hand on 2026-11-06 with no Postgres, Docker or Supabase CLI available. The first job after the tools in `../Technical_Setup.md` §5 are approved is:

```bash
cd 07_Development
supabase init            # adds config.toml; keep migrations/, functions/ and seed.sql
supabase start
supabase db reset        # migrations 0100 → 0800, then seed.sql
supabase db lint
deno check supabase/functions/*/index.ts
```
Expect to fix small SQL errors on that first run. Nothing here has ever executed.

## Migrations

| File | What |
|---|---|
| `0100_core` | extensions (citext, pg_trgm), enums, catalogue (`subjects`, `institutions`), **`profiles` = the Tag**, `admin_roles` + `is_admin()`, `institution_requests` ("Not listed"), `installs` |
| `0200_library` | members' backup copy of `folders`, `documents`, `pages`; `saves`; `consents` (FR-CLA-04) |
| `0300_community` | `devices`, `notification_settings`, `push_outbox`; `resources` + `resource_versions` + `share_links`; `resource_opens`, `helped_pairs`; **`points_ledger`** (append-only); **`earned_totals`** (increment-only) + icon thresholds; `moments`; `public_profiles`; leaderboard materialised views |
| `0400_send_and_moderation` | `sends`, `contacts`, `privacy_settings`; `reports`, `takedown_requests` (48 h `due_at`), `moderation_actions` |
| `0500_storage` | buckets `backups`, `staging`, `resources` (private, signed URLs), `thumbs` (public), `sends`, plus their policies |
| `0600_functions` | client RPCs (`check_handle`, `search_resources`, `my_totals`, `make_private`, `respond_request`, `mark_send_saved/opened`, `share_page`, `record_share_install`) and server-only `svc_*` rules |
| `0700_grants` | revoke defaults, then least-privilege grants (column-level on `profiles`, `resources`, `moments`) |
| `0800_cron` | leaderboard refresh every 15 min (+ tier 4 check), award sweep for the 7-day rule |

## Local-first: what lives where

| Data | Device (drift + files) | Server |
|---|---|---|
| Documents, pages, folders | **Source of truth**, guests and members | Members only: backup copy, owner-only (FR-DOC-06) |
| Page JPEGs, PDFs | App-private storage; scan JPEGs kept until backup (FR-DOC-03) | `backups/{uid}/…` |
| `append_ops`, upload queue ("Waiting to publish") | Device only (AC-REL-01, AC-PUB-10) | — |
| Onboarding answers | Device (FR-ONB-05) | `installs.onboarding_answers` exists but unused (OPEN Q2) |
| Guest Saved, Downloads | Device | — (members' Saved syncs to `saves`) |
| Chosen app icon, Text mode default | Device setting (PRD §10) | — |
| Resources, ledger, totals, sends, reports | Cached for offline reading | **Source of truth** |

## Fair-play rules and where they're enforced

| Rule | Source | Enforced by |
|---|---|---|
| Points can't be written by a client | AC-LDB-sec | no grant or policy on `points_ledger` writes; only `svc_*` (service role) |
| Ledger is append-only, reversals are −1 rows | FR-LDB-03 | `points_ledger_no_update` trigger, `reason_matches_delta` check |
| 1 point at 5 distinct openers, live, more than 2 pages, reviewed or 7 days auto-live with no upheld report | FR-LDB-02, FR-PUB-09 | `svc_try_award`, `svc_award_sweep` |
| One point per resource, ever; republish earns none | AC-PUB-01b | `idempotency_key = qualified:<id>` |
| Same opener counts once; per member or install | AC-LDB-02, FR-LDB-04 | `resource_opens` PK + de-dup in `svc_record_open` |
| Farm installs excluded | FR-LDB-04 | `svc_install_is_farm_suspect` / `svc_flag_farm_install` (thresholds ASSUMED, OPEN Q4) |
| Make private keeps the point and the totals | FR-LDB-03, AC-LDB-03b | `make_private` writes no ledger row |
| Moderation removal, upheld report or takedown removes the point | FR-LDB-03, FR-MOD-06 | `svc_reverse_point` from `svc_moderate` |
| Valid takedown hides within 48 h and **pauses** the point; upheld → removed + −1; dismissed → restored with its point | FR-MOD-05, FR-LDB-03, Decision_Log 2026-11-06 (takedown) | `svc_moderate` takedown_hide / uphold / dismiss; `resources.point_paused` filters the leaderboard views |
| Point within 15 min of the **last** condition met (5th opener, or the 7-day mark for auto-live) | AC-LDB-02, Decision_Log 2026-11-06 (points timing) | `svc_record_open` → `svc_try_award`; `svc_award_sweep` every 15 min |
| Totals never go down; icons never taken back | FR-PRF-06, AC-PRF-06b | `earned_totals_guard` trigger |
| Icon thresholds 1 / 5 / 5 / 10 / 100 / 100 | AC-PRF-06b | `icons_for_totals()` |
| 3 distinct reports auto-hide | FR-MOD-03, AC-MOD-03 | `svc_file_report` + unique (resource, reporter) |
| 3 upheld reports suspend publishing | FR-MOD-06 | `svc_recompute_trust` |
| 20 publications / day; 30 sends / day; ≤ 10 recipients; note ≤ 140 | FR-PUB-09, FR-SND-01/08 | `svc_publish`, `svc_create_sends`, `sends.note` check |
| Private sends never earn points | FR-SND-09, AC-SND-09 | sends never touch the ledger |
| Decline is silent | AC-SND-04c | no sender read policy on `sends` |
| Tier 4 at most once a month | FR-LDB-07, AC-LDB-07b | unique `moments(profile_id, period) where kind = top10` |
| Admin only | AC-SEC-02 | `admin_roles` + `is_admin()`; `svc_moderate` re-checks |

## Edge Functions (stubs)

`functions/<name>/index.ts`: interface and validation only. Each one returns `501 not_implemented` after validating, with the step-2 steps written as TODOs. Shared code lives in `functions/_shared/` (`http.ts`, `auth.ts`, `validate.ts`, `limits.ts`; every limit cites its FR).

| Function | Caller | Auth | Core rule |
|---|---|---|---|
| `publish_resource` | S40 | member | `svc_publish` |
| `report_resource` | S34, S17 ⋯ | member | `svc_file_report` (auto-hide at 3) |
| `send_file` | S42 | member | `svc_create_sends` |
| `unsend` | S43 | member | `svc_unsend` + Storage delete |
| `record_open` | S32, S33 | guest or member | `svc_record_open` → `svc_try_award`, then a signed URL |
| `award_points` | ops only | service key | `svc_try_award` |
| `takedown_intake` | W02 | public | `svc_takedown_intake` (48 h `due_at`) |
| `moderate` | A01–A04 | admin | `svc_moderate` |
| `delete_account` | S63, W03 | member | `svc_delete_account` + Storage purge + auth delete |
| `notify` | schedule | service key | drains `push_outbox`, 1 push / hour (FR-NOT-04) |

Checked: `tsc --strict --noUnusedLocals` passes against a local Deno/supabase-js type shim (the shim was in the session scratchpad and isn't kept). **Not checked:** `deno check`, `deno lint`, or any run.

## Seed

`seed.sql` is **demo data only**: fake institutions (they say "(fake)"), the approved sample handles @tolu, @ade, @mei, @sam and @demo_admin, no auth users (so nobody can sign in as them), one resource in each status, one earned point, a send request, a report and a takedown. It's for the local stack only. Never run it on a hosted project.

## Tests (`tests/`, pgTAP, written but NOT RUN)

Run them with `supabase test db` once the CLI is installed. Each file sets up its own fixtures, runs as guest (`anon`), member, other member and admin, then rolls back. Coverage: every table, the two views, the storage buckets, and the core rules (5th opener, append-only ledger, totals never drop, auto-hide at 3, the takedown lifecycle).

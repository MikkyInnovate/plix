# Plix · Feature Checklist (Phase 07)

Every MVP FR in `02_PRD/Product_Requirements.md` §5 appears here once: 67 rows, with no P1 or Later items. Features follow the build order in `Technical_Setup.md` §7.

**How to tick.** A row's ☐ becomes ☑ only after the **independent reviewer** has verified it (Agent_Deliverables Phase 07; Plix_Workflow Phase 07 Step 2; never self-approved). Write it as `☑ reviewer · YYYY-MM-DD`. Before the reviewer checks a row, all of its ACs must pass on a real device, and any server tests named in the row must pass with `supabase test db`.

**Columns**
- **ACs** are the IDs in `02_PRD/Acceptance_Criteria.md`. The ACs don't name their FRs, so each AC is matched to the FR with the same number. Where no AC has that number, the row says **none**, and the reviewer checks the FR text itself.
- **Server tests** are the pgTAP files in `supabase/tests/`. They are written but have **NOT been run** (Supabase isn't installed yet). A dash means the row is client-only.

Status on 2026-11-06: nothing is built. Only the groundwork exists (schema, RLS, function stubs, app shell, tests).

---

## 0 · Week-1 spikes + foundation
Screens: app shell, router, theme · Design: Slice 0 nav (approved) · Backend: `supabase db reset`, the full RLS suite

| Item | What must be true | Check | Done |
|---|---|---|---|
| Spikes S1–S9 | Each spike meets its pass criterion in TF | Technical_Setup §6/§7 | ☐ |
| Database | `supabase db reset` applies 0100–0800 and `seed.sql` cleanly | local Supabase | ☐ |
| RLS suite | `supabase test db` passes 001–010 | `supabase/tests/` | ☐ |
| Shell | 4 tabs, the floating Scan button, and the nav hidden on S01–S06, S13, S20, S33, S63 and T4 | `app/lib/router/` | ☐ |

## 1 · First run, no sign-up
Screens: S01–S04, landing rule · Design: Slice 1 · Backend: `institution_requests`

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-ONB-01 | No sign-up; first launch goes to 3 skippable questions | AC-ONB-01 | 001, 004 | ☐ |
| FR-ONB-02 | Q1: pick 1–3 subjects from a searchable list | AC-ONB-02/03/04 | 001 | ☐ |
| FR-ONB-03 | Q2: what you're looking for (multi-select) | AC-ONB-02/03/04 | – | ☐ |
| FR-ONB-04 | Q3: university, optional; "Not listed" goes to the A04 queue | AC-ONB-02/03/04, AC-ONB-04b | 001 | ☐ |
| FR-ONB-05 | Answers stored on the device, editable in Me, personalise Explore | AC-ONB-02/03/04 (saved on device) | – | ☐ |

## 2 · Notebook loop: scan, save, add pages
Screens: S20, S21, S12, T1, S12-move, S13 · Design: Slice 0 (S12) + Slice 1 · Backend: local only

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-DOC-01 | Multi-page ML Kit scan; no camera permission where ML Kit runs | AC-DOC-01, AC-DOC-01b | – | ☐ |
| FR-DOC-02 | Save sheet: add to an existing document (latest preselected) or new | AC-DOC-02, AC-DOC-02b | – | ☐ |
| FR-DOC-03 | Add pages to any saved PDF, at the end, existing pages untouched | AC-DOC-03a, AC-DOC-03b, AC-REL-01 | – | ☐ |
| FR-DOC-05 | Compression ~1600 px, ≤ 250 KB/page; Text mode ≤ 120 KB | AC-DOC-05 | – | ☐ |
| FR-DOC-07 | Reorder, rotate, delete with undo; T1 Undo restores exactly | AC-DOC-07 | – | ☐ |

## 3 · Import + library organisation
Screens: S22, S10, S10-folder, S11, S11-dialogs, S12-more · Design: Slice 0 (S10) + Slice 2 · Backend: local only

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-DOC-04 | Import from Files and the share sheet; 50 MB, password, corrupt and 300-page refusals | AC-DOC-04 | 003 (300 pages) | ☐ |
| FR-DOC-08 | Rename, one level of folders, subject tag, sort, title search | none | 003 (folders) | ☐ |
| FR-DOC-09 | Export or share as a PDF via the Android share sheet | none | – | ☐ |

## 4 · Explore and download as a guest
Screens: S30, S31, S32, S33, S14, S15 · Design: Slice 0 (S30) + Slice 2 · Backend: `search_resources`, `record_open`

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-EXP-01 | Explore home: search, Fresher shelf, For you, Popular | AC-EXP-01 | 004 | ☐ |
| FR-EXP-02 | Search with normalised course codes; university ranks, never filters | AC-EXP-02 | 004 | ☐ |
| FR-EXP-03 | Filters: type, subject, university, level, year | none | – (add a `search_resources` filter test) | ☐ |
| FR-EXP-04 | Detail: 3-page preview, metadata, file size | AC-EXP-04 | – | ☐ |
| FR-EXP-05 | Download without an account; opens offline | AC-EXP-05 | 004, 010 | ☐ |
| FR-EXP-06 | Saved: device for guests, synced for members; "No longer available" | AC-EXP-06 | 003, 004 | ☐ |
| FR-EXP-07 | Tap an uploader to see their public profile | none | 002 (`public_profiles`) | ☐ |

## 5 · Sign-in + Tag + notification ask
Screens: S05, S06, SYS-perm · Design: Slice 1 · Backend: `profiles`, `check_handle`, `devices`

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-ONB-06 | Google sign-in only, offered at publish, back up, report or send | AC-ONB-06 | – | ☐ |
| FR-ONB-07 | Unique handle + curated emoji + colour = the Tag | AC-ONB-07 | 002 | ☐ |
| FR-ONB-08 | Guest notes kept and offered for backup on sign-in | AC-ONB-08 | 003 | ☐ |
| FR-PRF-03 | No real name, email or photo shown publicly | AC-PRF-03 | 002 | ☐ |
| FR-NOT-01 | Permission asked right after the Tag, never at cold start | AC-NOT-01 | 008 | ☐ |

## 6 · Member backup
Screens: sync states on S10/S12 · Design: Slice 0 rows · Backend: `documents`, `pages`, `backups` bucket

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-DOC-06 | Local-first, fully offline; background backup, Wi-Fi-only option | AC-DOC-06, AC-SEC-01 | 003, 009 | ☐ |

## 7 · Publish + Make private
Screens: S40, S41, T2, S60 publications · Design: Slice 1 + Slice 3 (S60) · Backend: `publish_resource`, `make_private`

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-PUB-01 | Publish from any document; Make private in one tap, keeps points | AC-PUB-01, AC-PUB-01b, AC-PUB-10 | 004, 010 | ☐ |
| FR-PUB-02 | Five resource types | none | 004 (enum) | ☐ |
| FR-PUB-03 | Required fields; past questions need a course code + university | AC-PUB-03 | 004 | ☐ |
| FR-PUB-04 | Textbooks need a licence | AC-PUB-04 | 004 | ☐ |
| FR-PUB-05 | One confirmation tick, no other step | AC-PUB-05 | – | ☐ |
| FR-PUB-06 | The public version is a snapshot | AC-PUB-06 | 004 (`resource_versions`) | ☐ |
| FR-PUB-07 | Exact SHA-256 duplicate block, linking to the existing resource | AC-PUB-07 | 004 | ☐ |
| FR-PUB-08 | Publisher sees status with a reason | AC-PUB-08 | 004 | ☐ |
| FR-PUB-09 | 20 publications a day; 2 pages or fewer never earn | AC-PUB-09 | 010 (pages; the daily cap is not tested yet) | ☐ |
| FR-MOD-01 | First 3 reviewed, then trusted members go live at once | AC-MOD-01 | – (add an `svc_publish` test) | ☐ |

## 8 · Share links + web
Screens: S32-share, W01, E-link, E-referrer · Design: Slice 2 + Slice 3 (W01) · Backend: `share_page`, Next.js (**on hold until the W01–W03 designs land**), `assetlinks.json`

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-SHR-01 | Share `useplix.app/r/<slug>`, WhatsApp first | AC-SHR-01/02 | – | ☐ |
| FR-SHR-02 | W01 preview page; "no longer available" and 404 states | AC-SHR-01/02, AC-SHR-02b | 004 | ☐ |
| FR-SHR-03 | App Links + Play Install Referrer open the resource | AC-SHR-03 | – | ☐ |
| FR-SHR-04 | Private docs shared as a file or sent to a handle | none | – | ☐ |

## 9 · Send to a handle
Screens: S42, S43, S16, S17 · Design: Slice 2 · Backend: `send_file`, `unsend`, `respond_request`

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-SND-01 | Send from S12 or S32; handle search; 1–10 recipients | AC-SND-01 | – | ☐ |
| FR-SND-02 | Private document → read-only snapshot copy | AC-SND-02 | 006, 009 | ☐ |
| FR-SND-03 | Public resource → a reference that can become unavailable | none | 004 (via make_private) | ☐ |
| FR-SND-04 | Shared with me; first-time senders go to Requests | AC-SND-04, AC-SND-04b, AC-SND-04c | 006, 010 | ☐ |
| FR-SND-05 | Save to my Library turns it into their own document | none | – | ☐ |
| FR-SND-06 | Push for a send and for a request | none (AC-NOT-02 covers delivery) | 008 | ☐ |
| FR-SND-07 | Who can send me files; block; report a sender | AC-SND-07, AC-SND-07b | 006, 009, 010 | ☐ |
| FR-SND-08 | 30 sends a day; Unsend until saved | AC-SND-08 | – (add an `svc_unsend` test) | ☐ |
| FR-SND-09 | Sends never earn points | AC-SND-09, AC-SND-sec | 006, 010 | ☐ |

## 10 · Points, leaderboard, tiers 3–4
Screens: S50, S51, T3, T4, S61 · Design: Slice 3 · Backend: ledger, cron, `moments`

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-LDB-01 | One global board, This month and All time | AC-LDB-01, AC-LDB-01b | 005 | ☐ |
| FR-LDB-02 | The point rule; +1 within 15 min of the last condition being met (Decision_Log 2026-11-06, points timing) | AC-LDB-02, AC-LDB-02b | 010 | ☐ |
| FR-LDB-03 | Append-only ledger; reversals as −1 rows; takedown upheld = −1 (Decision_Log 2026-11-06, takedown) | AC-LDB-03, AC-LDB-03b, AC-LDB-sec | 005, 010 | ☐ |
| FR-LDB-04 | Distinct openers per member or install; farm installs excluded | AC-LDB-02 | 010 (self, repeat; the farm check is not tested yet, OPEN Q4) | ☐ |
| FR-LDB-05 | My pinned rank row | AC-LDB-05 | 005 (`my_totals`) | ☐ |
| FR-LDB-07 | Celebration tone; T3 and T4 moments never stack | AC-LDB-07, AC-LDB-07b, AC-LDB-07c | 010 (T3 moment) | ☐ |

## 11 · Me, settings, earned icons, shortcuts
Screens: S60, S62, S62-icon, ICON, E-scan, E-addpages · Design: Slice 3 · Backend: `earned_totals`, `my_totals`, Kotlin alias channel

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-PRF-01 | Public profile: Tag, rank, points, helped N | AC-PRF-01 | 002, 005, 010 | ☐ |
| FR-PRF-02 | Me: edit Tag, publications with status, settings | AC-PRF-02, AC-PRF-02b | 002 | ☐ |
| FR-PRF-06 | Ship Six earned icons; totals never go down | AC-PRF-06, AC-PRF-06b, AC-PRF-06c, AC-PRF-06d | 003, 005, 010 | ☐ |

## 12 · Notifications
Screens: E-push, S62 switches · Design: Slice 3 · Backend: `notify`, FCM

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-NOT-02 | Only the six push types, members only | AC-NOT-02 | 008 | ☐ |
| FR-NOT-03 | One switch per type; in-app signals stay | AC-NOT-03 | 008 | ☐ |
| FR-NOT-04 | At most one push an hour, the rest batched | AC-NOT-04 | – (`notify` stub) | ☐ |

## 13 · Report + moderation + takedown
Screens: S34, A01–A04, W02 · Design: Slice 2 (S34) + admin wave (not scheduled) · Backend: `report_resource`, `moderate`, `takedown_intake`

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-MOD-02 | Report a resource with a reason | none (AC-MOD-03 covers the result) | 007, 010 | ☐ |
| FR-MOD-03 | 3 distinct reports auto-hide | AC-MOD-03 | 010 | ☐ |
| FR-MOD-04 | Admin screens: queue, reports, takedowns, ledger audit, catalogue | AC-MOD-04, AC-SEC-02 | 001, 002, 005, 007 | ☐ |
| FR-MOD-05 | Web takedown; hidden within 48 h, point paused; upheld → removed + −1; dismissed → restored (Decision_Log 2026-11-06, takedown) | AC-MOD-05 | 007, 010 | ☐ |
| FR-MOD-06 | Upheld report removes trust and the point; 3 suspend | AC-MOD-06 | – (add an `uphold_report` test) | ☐ |

## 14 · Delete account
Screens: S63, W03 · Design: Slice 3 · Backend: `delete_account`

| FR | Requirement (short) | ACs | Server tests | Done |
|---|---|---|---|---|
| FR-ONB-09 | Delete in-app and on the web; keep under "Deleted user" or remove; land on Explore | AC-ONB-09, AC-ONB-09b | – (add an `svc_delete_account` test) | ☐ |

## 15 · Hardening
Screens: all · Design: – · Backend: –

| Item | Requirement | ACs | Done |
|---|---|---|---|
| Cold start | Under 3 s on the reference device | AC-NFR-01 | ☐ |
| Install size | Under 30 MB | AC-NFR-02 | ☐ |
| Accessibility | TalkBack labels, 48 dp targets, 4.5:1 contrast | AC-NFR-03 | ☐ |
| Font scale | Nothing clips at 1.3× | AC-NFR-04 | ☐ |
| Auto Backup | Documents are excluded | AC-NFR-05 | ☐ |

---

### Server tests still to write (gaps found while mapping)
These functions exist in `0600_functions.sql` but have no pgTAP coverage yet. Add them before features 7, 9, 10, 13 and 14 go to review:

| Function or rule | Requirement |
|---|---|
| `svc_publish` | Review vs auto-live, the 20-a-day cap, `needs_fix` |
| `svc_unsend` | — |
| `svc_install_is_farm_suspect` | OPEN Q4 thresholds |
| `svc_moderate('uphold_report')` | Trust and suspension |
| `svc_delete_account` | Both choices |
| `search_resources` | Filters |

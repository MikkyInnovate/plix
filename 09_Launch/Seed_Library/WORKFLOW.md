# Seed library workflow

Fill Plix with real past questions and notes before launch, so the first student who searches finds something. Five universities first, one at a time, researched by Haiku agents.

**Status:** S1 + S2 running for all five universities (five Haiku agents in parallel, Mikky's call).

## The five universities

| # | University | Why |
|---|---|---|
| 1 | **OAU** (Obafemi Awolowo University, Ile-Ife) | Seed campus (Decision_Log 2026-11-03). Goes first so we can check quality before scaling |
| 2 | **UNILAG** (University of Lagos) | Very large, in Lagos, lots of material shared online |
| 3 | **UI** (University of Ibadan) | Oldest university, strong past-question culture |
| 4 | **UNN** (University of Nigeria, Nsukka) | Largest in the South-East |
| 5 | **ABU** (Ahmadu Bello University, Zaria) | Largest in the North |

## The pipeline

S1 and S2 run for all five universities at once, one Haiku agent each. S3 to S6 then run per university, OAU first.

| Step | Who | What they do | Delivers | Gate |
|---|---|---|---|---|
| **S1 Courses** | Haiku agent | Finds the university's course list from public sources: course code, course name, level, department, with a source link for every row. Never invents a code: if it can't find a source, the row is left out | `{uni}/courses.csv` | PM spot-checks 20 rows against their sources |
| **S2 Find materials** | Haiku agent | Searches for past questions and student notes for that university's 100- and 200-level courses first. Logs every find with its link and whether it's free, paid or watermarked. **Finds and lists only. Downloads nothing** | `{uni}/sources.csv` | PM checks the free/paid labels |
| **S3 Download** | PM (script) | Downloads only the rows marked **safe** (rules below). Records each file's SHA-256 hash and drops duplicates | `{uni}/files/*.pdf` | none |
| **S4 Clean** | PM (script + check) | Fixes titles, fills school, course code, level, year, type and subject, checks each PDF opens and is readable, removes blurry or wrong ones | `{uni}/manifest.csv` | **Mikky** looks at a sample of 10 on localhost |
| **S5 Hand over** | PM → friend | Sends the PDFs and `manifest.csv` | Handover note | none |
| **S6 Load** | Friend (dev) | Uploads PDFs to R2 and adds one `resources` row per file, published by the "Plix Library" account, status live | Live in the app | Friend confirms the row count matches |

OAU goes through S3 to S6 first. If its sample passes, the other four follow.

## Download rules (S3)

A file is **safe to download** only if all of these are true:
- It's **free to open** with no sign-up or payment.
- It has **no other site's watermark** and no terms that forbid sharing.
- It's a **past question or student-made note**. No lecturer handouts and no textbooks (Idea_Exploration §3, the legal risk).

Everything else stays in `sources.csv` as **"ask a course rep"**. That becomes the list of courses to collect by hand from students.

Every downloaded file keeps its `source_url`, so a takedown request can be traced and answered.

## File formats

**`courses.csv`** (S1)

| course_code | course_name | level | department | source_url |
|---|---|---|---|---|
| CSC 201 | Introduction to Programming | 200 | Computer Science | https://… |

**`sources.csv`** (S2)

| course_code | type | year | url | access (free / paid / watermarked / sign-up) | notes |
|---|---|---|---|---|---|

**`manifest.csv`** (S4, what the friend loads)

| file | title | institution | course_code | level | year | type | subject | source_url | sha256 | page_count | size_bytes |
|---|---|---|---|---|---|---|---|---|---|---|---|

The columns match the `resources` table, so loading the rows needs no mapping:
- `level` uses the fixed list: 100, 200, 300, 400, 500, 600, 700, PG, Other.
- `type` is one of `past_questions`, `lecture_notes` or `study_materials`.

## Agent rules (both Haiku agents)

- Use real search and open the real page. Every row needs a `source_url` the PM can open.
- **Never fabricate** a course code, title, year or link. A missing row beats a made-up one.
- Stay on one university per run.
- Stop at about 300 courses for S1 and about 200 sources for S2, then report what's left.
- Write only to that university's folder under `09_Launch/Seed_Library/`.

## Storage cost (Cloudflare R2)

Downloads are free on R2. Storage costs about $0.015 per GB a month after the first free 10 GB. As a guide, 10,000 PDFs at 3 MB is about 30 GB, so roughly $0.30 a month. These are published prices as known on 2026-11-14; check Cloudflare's pricing page before signing up.

## Changes needed in the app (for the friend)

1. Files move to R2. The app reads them through short-lived links made on the server. The R2 key never goes into the app.
2. Seed files go into `resources` like any upload, from an official "Plix Library" account. The app doesn't read a separate bucket directly.
3. `resources.level` changes from free text to the fixed list above.

## Folder

```
09_Launch/Seed_Library/
  WORKFLOW.md      this file
  oau/  unilag/  ui/  unn/  abu/
    courses.csv  sources.csv  manifest.csv  files/
```

## Log
- 2026-11-14: Workflow written. Five universities picked (OAU, UNILAG, UI, UNN, ABU). Haiku for S1 and S2.
- 2026-11-14: Mikky: run all five at once. Five Haiku agents started on S1 + S2. No R2 access needed until S6.
- 2026-11-14: S1 round 1 (first five-agent run): 756 courses, almost no free materials online. Materials must come from people (course reps, uploaders).
- 2026-11-14: Structure round: 50 Haiku agents (5 unis x 10 subject groups). 13,858 course rows, 466 departments, 226 with courses. See structure/SUMMARY.md.
- 2026-11-14: Round 2 started: 20 more universities, step 1 (one Haiku agent each maps faculties, departments, programmes, handbook links) in structure2/. Step 2 (CCMAS courses) and step 3 (handbook top-ups) follow.
- 2026-11-14: Round 2 step 1 done: 1,517 depts / 267 faculties / 18 unis; UNIBEN, UNIZIK blocked; FUTA, Covenant low confidence.
- 2026-11-14: Mikky: UNIABUJA shows as "Yakubu Gowon University (formerly University of Abuja)" so students can find it under either name. The FEC renamed it on 2024-12-16; National Assembly approval is still unconfirmed. FUT Minna shows in the app as "Coming soon" (its site looks hacked) until it's checked.
- 2026-11-14: Round 2 step 2 started: all 17 NUC CCMAS books downloaded to ccmas/pdf/. 18 Haiku agents (one per reachable university) are filling structure2/<slug>/courses.csv. Shared cache: ccmas/out/.
- 2026-11-14: Step 2 done: 67,222 course rows, 1,055/1,502 depts at 18 unis. Next: verified central CCMAS pass.
- 2026-11-14: Verified pass done. tools/ccmas_master.py extracts 195 CCMAS programmes (78 verified, 52 partial, 6 parsed); tools/build_final.py builds final/ (23 unis, 1,968 depts, 80,445 courses; 54,031 own-source or verified/partial, 26,414 unchecked).
- 2026-11-14: NUC official list saved to nuc_universities.csv (328: 77 federal, 69 state, 182 private). Batch 3 started: 20 Haiku agents mapping departments in structure3/ (oldest remaining unis). Courses will attach by script from ccmas/master.
- 2026-11-14: Batch 3 done: 15 of 20 mapped (5 blocked). Courses auto-attached. Final now: 38 unis, 2,833 depts, 107,011 courses.
- 2026-11-14: Batch 4 started: 20 Haiku agents in structure4/ (13 federal 2007-2013 + 7 big state universities).
- 2026-11-14: Batch 4 done: 20/20 mapped (NSUK, Otuoke, Gashua partial). Courses attached. Final: 58 unis, 3,847 depts, 135,901 courses. Match guards extended.
- 2026-11-14: Remaining list built from NUC: remaining_universities.json (259: 40 federal, 44 state, 175 private). Plan: batches of 20, public first. Batch 5 started (20 state + NOUN + Makurdi) in structure5/.
- 2026-11-14: Batch 5 done: 17/20 mapped. Match guards tightened, rounds 3-5 re-attached. Final: 75 unis, 4,475 depts, 152,778 courses.
- 2026-11-14: Batch 6 started (20 newer public universities, slugs b600-b619, see structure6/list.txt).
- 2026-11-14: Batches 6-8 done (newer publics b600-b619, b700-b719, b800-b810). Blocked/no site logged in each LOG.md.
- 2026-11-15: Private round done: structure9/ p000-p085 (86). Empty/blocked: Ajayi Crowther, Caritas, Redeemer's, Landmark, Elizade, Southwestern, Capital City Kano (no DNS), Mewar (maintenance), City Univ Abuja (suspended); James Hope is PG-only. p048 Kings re-mapping after a write crash.
- 2026-11-15: Programme-only rows promoted to department rows (programme name as department). Block added: biostatistics->statistics. All rounds re-attached. Final: 189 unis, 7,438 depts (4,818 with courses), 240,772 course rows. Backup of pre-promote department files in _backup_depts/.
- 2026-11-15: Kings fixed. Final: 189 unis, 7,443 depts (4,822 with courses), 240,910 course rows.
- 2026-11-15: Added semester (stated from handbooks or inferred from code parity). Rounds 10 (browser pass), 11 (89 newer privates), 12 (JABU, NDA, Ezza) done. Final: 237 unis, 8,533 depts, 275,070 courses. Viewer: final/view/index.html

# Seed data in R2: what's there and what to build

Bucket: `plix-library` (Cloudflare R2, Mikky's account, private, no public URL). All files are on R2. Supabase is the database only.

## 1. Course catalogue (ready to load)
- Location: `plix-library/catalogue/2026-11-15/`, containing `load.sql`, `institutions.csv`, `faculties.csv`, `departments.csv`, `programmes.csv`, `catalogue_courses.csv` and `README.md`.
- Covers 237 universities, 8,591 departments and 274,921 course rows.
- Schema: `supabase/migrations/20261115000100_catalogue_structure.sql`. Test: `supabase/tests/011_catalogue_structure_test.sql`.
- Steps and caveats: `supabase/HANDOFF-catalogue-db.md`. It has been tested on PGlite only, so run it against a Supabase branch first.
- Before launch, remove the demo institutions in `seed.sql`.

## 2. Library files (staging, NOT public yet)
Everything is under `plix-library/staging/`. Every file has `permission: pending`, and nothing may be shown to students until its source says yes.

| Source | Files | Key prefix | Manifest |
|---|---|---|---|
| EDEMSA OAU past questions | 116 | `staging/oau/<course>/past-questions/` (+ `unsorted/`) | `09_Launch/Seed_Library/oau_sources/edemsa_manifest.csv` |
| OAU Food Science past questions | 5 | `staging/oau/fst-*/past-questions/` | `oau_sources/fst_manifest.csv` |
| SlideConnect bot (OAU 100 level) | 170 | `staging/oau/<course>/{lecture-slides,lecture-videos,past-questions}/` | `oau_sources/slideconnect_manifest.csv` |
| UNILAG NAPHER-SD Drive (Human Kinetics & Health Ed) | 1,342 (2.5 GB): 399 past questions, 875 lecture notes, 68 study materials; 691 unsorted photos/files | `staging/unilag/<course>/{past-questions,lecture-notes,study-materials}/` | `09_Launch/Seed_Library/unilag_sources/napher_manifest.csv` |
| UI (Ibadan) student Drives: EEE 500L (674), Human Kinetics (126), Philosophy NAPS e-library (116) | 916 (5.3 GB): 161 past questions, 420 lecture notes, 308 readings, 17 textbooks, 10 admin; 265 have no course code (`unsorted/`) | `staging/ui/<course>/{past-questions,lecture-notes,readings,textbooks,admin}/` | `09_Launch/Seed_Library/ui_sources/ui_manifest.csv` (skips: `ui_failed.csv`) |
| OAU student class Drives (10): Medicine, Chem Eng, Accounting/Bus Admin, Microbiology, Intl Relations, Ind Chem P2+P4, Maths, Human Nutrition, Law P1 | 9,418 (46.5 GB): 7,360 lecture notes, 1,742 past questions, 246 textbooks, 70 study materials | `staging/oau/<course>/{lecture-notes,past-questions,textbooks,study-materials}/` (no code: `unsorted-<dept>/`) | `09_Launch/Seed_Library/oau_sources/drives_manifest.csv` (sources: `DRIVES.md`) |
| OAU class Drives, batch 2: Electrical Eng (P1, P3–P5), Biochemistry, Agric Eng, Botany P1, Engineering Physics | 3,483 (25.2 GB). OAU class Drives total is now 12,906 / 71.7 GB | same as above | `oau_sources/drives_manifest.csv` |
| OAU Botany Parts 2–4 (Botany P1 already in batch 2) | 239 new (Botany total 470 / 2.9 GB). OAU class Drives total is now 13,145 / 73.5 GB | same as above | `oau_sources/drives_manifest.csv` |
| OAU Nursing Science class Drive (Parts 2–4) | 1,550 (6.85 GB): 1,125 lecture notes, 334 past questions, 62 textbooks, 29 study materials. OAU class Drives total is now 14,695 / 80.3 GB | same as above (no code: `unsorted-nursing/`) | `oau_sources/drives_manifest.csv` |
| OAU Part 1 Drives (WhatsApp "Part 1 study materials" post): Microbiology, Zoology, Linguistics, Nursing/Med Rehab, Architecture, College of Health Sciences, Dramatic Arts | 814 (5.9 GB), all 100 Level: 758 lecture notes, 25 past questions, 16 textbooks, 15 study materials; 137 unsorted. OAU staging total is now 16,454 / 90.7 GB | same as above | `oau_sources/drives_manifest.csv` |
| UNILAG Transport & Logistics Mgmt, Year 1 Drive | 99 | `staging/unilag/<course>/...` | `unilag_sources/drives_manifest.csv` |
| UI Mechanical Engineering class Drive | 2,336 (9.35 GB): 1,383 lecture notes, 835 past questions, 79 textbooks, 39 study materials | `staging/ui/<course>/...` (no code: `unsorted-mechanical/`) | `09_Launch/Seed_Library/ui_sources/drives_manifest.csv` (sources: `ui_sources/DRIVES.md`) |

**UI note:** rows typed `textbooks` or `readings` are published books or articles. They need the publisher's OK and must never go public on the student's say-so alone.

Every manifest has these columns: `r2_key, sha256, bytes, university, faculty, department, course_codes, course_title, level, semester, session, type, source_name, source_url, permission, notes`.

## 3. What the app needs (developer)
1. **Switch migration 0500 and `record_open` from Supabase Storage to R2.** Serve files through short-lived server-signed R2 links, and never expose the bucket.
2. **Add a `resources` import:** one row per manifest line, joined to `catalogue_courses` on `code_norm` plus institution, carrying `permission`. Only `permission = 'granted'` rows are visible. Courses with no granted files show "Coming soon".
3. **On publish, copy the object** from `staging/...` to `resources/by-hash/<sha256>.<ext>` (see `09_Launch/Seed_Library/STORAGE_AND_SECTIONS.md`) and flip `permission` to granted.
4. The app has three sections: past questions, lecture notes, study materials. `lecture_slides` / `lecture_videos` map to lecture notes. Lecturer slides need the source's written OK before going public.
5. Credit line on each file: "Shared by <source_name>", with a link to `source_url`.
6. Same-day takedown: removing a manifest row or setting `permission = 'revoked'` must hide the file.

Keys: an R2 token scoped to `plix-library` (Object Read & Write) goes in the server `.env` only. Ask Mikky for it via the password manager, never WhatsApp.

## 4. To import next (David, 2026-12-06)
The live project already has 13,097 seed rows (counted 2026-12-01). The loader that made them isn't in the repo. Please use it again, or commit it, for the rows that aren't in `resources` yet.

- **New since the last load:** 814 OAU Part 1 files pulled on 2026-12-06. In `09_Launch/Seed_Library/oau_sources/drives_manifest.csv` they're the rows whose `source_name` ends in `Part 1 Drive` (Microbiology, Zoology, Linguistics, Nursing and Medical Rehabilitation, Architecture, College of Health Sciences, Dramatic Arts). All are 100 level and already in R2 at their `r2_key`.
- **To find every missing row:** any manifest `r2_key` (all `*_sources/*manifest.csv`) that doesn't match a `resources.pdf_path`. Several earlier pulls may not be loaded yet either (OAU Nursing, Political Science, the 100 Level science and STE Drives, the UNILAG Finance Drives).
- **Same rules as before:** one seed publisher; `pdf_path` = the R2 key; status live and `permission` granted for everything except `textbooks`, which stay pending. Please use the manifest `sha256` (the real file hash) rather than a hash of the path.
- **Not PDFs:** pptx, docx, jpg and mp4 open on iOS only until the Office→PDF plan runs (`09_Launch/Seed_Library/OFFICE_TO_PDF_PLAN.md`).
- **Please commit the loader** (e.g. `07_Development/supabase/scripts/load_seed.*`) so the next pull can be loaded without waiting on anyone.

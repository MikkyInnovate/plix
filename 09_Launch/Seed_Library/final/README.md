# Plix catalogue: load files for the dev

Built 2026-11-14 by `tools/build_final.py`. It is safe to re-run, and the files rebuild from the research folders.

## Files
- **`departments.csv`**: 8,533 rows (237 universities). Columns: `university, faculty, department, programmes, has_courses`.
- **`courses.csv`**: 275,070 rows. Columns: `university, faculty, department, programme, level, semester, semester_source, course_code, course_title, units, status, quality, source_url`.
- **`QUALITY.md`**: counts per university and quality tier.

## What the columns mean
- **`level`**: 100–700, or PG.
- **`status`**: C (compulsory), R (required), E (elective), or blank.
- **`semester`**: `1` (first/Harmattan) or `2` (second/Rain). `semester_source` is `stated` when the university's handbook or site says so (about 23,000 rows), or `from code` when it comes from the Nigerian convention: odd last digit = first semester, even = second. Where both exist they agree 87% of the time; the stated value wins.
- **`course_code`**: normalised to `ABC 123`. Medicine (MBBS) rows may have no code, because NUC's tables list titles only.
- **`quality`**: one of handbook, webpage, ccmas-verified, ccmas-partial, ccmas-parsed or ccmas-unchecked. Show only the first five by default, and treat `ccmas-unchecked` as provisional until a student confirms it.
- **Semester** is not included. NUC's national tables don't split by semester.

## Suggested tables (the current schema only has `institutions` plus a free-text `course_code` on `resources`)
- `faculties (id, institution_id, name)`
- `departments (id, faculty_id, name)`
- `catalogue_courses (id, department_id, programme, level, code, code_norm, title, units, status, quality, source_url)`

Join `resources.course_code_norm` to `catalogue_courses.code_norm` within the same institution. Then a student who picks OAU → Faculty of Science → Microbiology → 200 level sees the right course list.

## Known gaps
- **No data:** UNIBEN and UNIZIK (their sites block automated access).
- **Low confidence:** FUTA's and Covenant's department lists come from third-party sources.
- **Name:** Yakubu Gowon University is shown as "Yakubu Gowon University (formerly University of Abuja)". The FEC renamed it on 2024-12-16, and National Assembly approval is unconfirmed.
- **FUT Minna:** show as "Coming soon" in the app for now. Its homepage has injected spam links.
- **Duplicated rows:** MBBS, BDS, B.Pharm and DVM rows repeat under each sub-department of those faculties.

## How to load (Postgres / Supabase)
1. Apply `07_Development/supabase/migrations/20261115000100_catalogue_structure.sql` (adds `institutions.slug`, `faculties`, `departments`, `programmes`, `catalogue_courses`, RLS, grants).
2. Build the import files (stdlib Python, re-runnable, deterministic UUIDs): `python3 09_Launch/Seed_Library/tools/build_import.py`. Output goes to `final/import/`.
3. Load: `cd 09_Launch/Seed_Library/final/import && psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f load.sql` (use the local Supabase DB). It upserts by id, so it can be repeated. Demo rows from `seed.sql` are untouched.

Counts after the build: 237 institutions, 1,672 faculties, 8,591 departments, 10,619 programmes, 274,921 courses (149 of the 275,070 source rows have no department name and are set aside in `import/rejected_courses.csv`). 58 departments appear only in `courses.csv`, so they are added too. `status` values other than C/R/E (10 rows) and units over 30 or non-numeric (70 rows) load as empty.

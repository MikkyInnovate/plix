# Handoff: course catalogue in the database (2026-11-15)

## Added
- `migrations/20261115000100_catalogue_structure.sql`: `institutions.slug`; tables `faculties`, `departments`, `programmes`, `catalogue_courses` (generated `code_norm` via `normalise_course_code`); picker indexes (department+level+semester, institution, programme, code_norm alone and per institution); RLS public read / admin write; grants (revoke, then select for anon/authenticated, writes for authenticated gated by RLS, all for service_role).
- `tests/011_catalogue_structure_test.sql`: pgTAP (tables, RLS on, generated code_norm, anon/member/admin read and write).
- `../../09_Launch/Seed_Library/tools/build_import.py`: writes `final/import/*.csv` + `load.sql` (`\copy` into temp staging tables, then upsert by id).

## Run
```bash
python3 09_Launch/Seed_Library/tools/build_import.py
cd 09_Launch/Seed_Library/final/import && psql "$LOCAL_DB_URL" -v ON_ERROR_STOP=1 -f load.sql
```
Local only. Never point it at a remote DB without review.

## Counts
237 institutions, 1,672 faculties, 8,591 departments, 10,619 programmes, 274,921 courses.

## Tested
No Docker, psql or Supabase CLI here. I ran migration + the load logic (same SQL, `\copy` swapped for COPY) in PGlite (WASM Postgres, in a scratch folder, nothing installed in the project) with stubbed roles/`is_admin`/`institutions`: migration applies, load runs twice with the same counts (idempotent), `code_norm` populates. Python also checked all FKs resolve, no duplicate keys, UUIDs unique, enum/length checks pass. NOT tested: the RLS/grants and pgTAP file, and the full 0100-0800 chain on real Supabase.

## Data decisions (nothing invented)
- Blank faculty (65 dept rows + some course rows): `departments.faculty_id` is null.
- Blank programme: `catalogue_courses.programme_id` null. Junk programme names ("|") dropped.
- Course codes blank (76, MBBS) -> `code_display` null; titles blank (174) -> null.
- status other than C/R/E (10) and units >30 or non-numeric (70) -> null.
- Programmes come from `courses.csv` plus `departments.csv` split on ";".

## Open questions
1. 149 course rows have no department name (`import/rejected_courses.csv`). Fix at source or park under a placeholder department?
2. `institutions.verified` is loaded as false for all 237. Set true after Mikky's review, or should the picker ignore it?
3. Duplicated MBBS/BDS/B.Pharm/DVM rows under sub-departments (README known gap) are loaded as-is.
4. `final/README.md` header counts (8,487 / 273,612) were stale versus the CSVs (8,533 / 275,070); not edited.
5. Seeded `seed.sql` demo institutions still exist alongside; remove before launch.

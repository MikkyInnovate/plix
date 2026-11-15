#!/usr/bin/env python3
"""Reshape final/departments.csv + final/courses.csv into Postgres load files.

Writes final/import/{institutions,faculties,departments,programmes,catalogue_courses}.csv
and final/import/load.sql (psql \\copy into staging tables, then upsert by id).
Only reshapes what is in the CSVs. UUIDs are uuid5 of the natural keys, so
re-running gives the same ids and load.sql is safe to repeat.
Stdlib only:  python3 tools/build_import.py
"""
import csv, re, sys, unicodedata, uuid
from collections import Counter
from pathlib import Path

FINAL = Path(__file__).resolve().parent.parent / "final"
OUT = FINAL / "import"
NS = uuid.UUID("6f1d2c5e-7a41-4b0e-9c57-9d1b5a2e0001")  # fixed Plix catalogue namespace


def uid(*parts):
    return str(uuid.uuid5(NS, "\x1f".join(parts)))


def slugify(s):
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def clean(s):
    return re.sub(r"\s+", " ", (s or "").strip())


def main():
    depts = list(csv.DictReader(open(FINAL / "departments.csv", newline="", encoding="utf-8")))
    courses = list(csv.DictReader(open(FINAL / "courses.csv", newline="", encoding="utf-8")))
    OUT.mkdir(exist_ok=True)
    stats = Counter()

    # institutions (union of both files)
    unis = sorted({clean(r["university"]) for r in depts} | {clean(r["university"]) for r in courses})
    inst_id, slug_used, inst_rows = {}, set(), []
    for u in unis:
        sl = base = slugify(u)
        n = 2
        while sl in slug_used:
            sl = f"{base}-{n}"; n += 1
        slug_used.add(sl)
        inst_id[u] = uid("institution", u)
        inst_rows.append([inst_id[u], u, sl, "NG"])

    # faculties / departments / programmes
    fac, dep, prog = {}, {}, {}

    def get_fac(u, f):
        if not f:
            return ""
        k = (u, f)
        if k not in fac:
            fac[k] = uid("faculty", u, f)
        return fac[k]

    def get_dep(u, f, d, has=False):
        k = (u, f, d)
        if k not in dep:
            dep[k] = [uid("department", u, f, d), get_fac(u, f), has]
        dep[k][2] = dep[k][2] or has
        return dep[k][0]

    def get_prog(did, p):
        if len(p) < 2:  # blank or junk ("|") programme names in the source
            return ""
        k = (did, p)
        if k not in prog:
            prog[k] = uid("programme", did, p)
        return prog[k]

    for r in depts:
        u, f, d = clean(r["university"]), clean(r["faculty"]), clean(r["department"])
        did = get_dep(u, f, d, r["has_courses"].strip().lower() == "yes")
        for p in r["programmes"].split(";"):
            get_prog(did, clean(p))
    n_dep_listed = len(dep)

    course_rows, seen, rejected = [], set(), []
    for r in courses:
        u, f, d = clean(r["university"]), clean(r["faculty"]), clean(r["department"])
        if len(d) < 2:  # no department name in the source: cannot place it, so it is set aside, not guessed
            rejected.append(r); continue
        did = get_dep(u, f, d, True)  # it has courses, even if departments.csv missed it
        pid = get_prog(did, clean(r["programme"]))
        level, sem = r["level"].strip(), r["semester"].strip()
        code, title = clean(r["course_code"]), clean(r["course_title"])
        units = r["units"].strip()
        status = r["status"].strip()
        if status not in ("C", "R", "E"):
            if status:
                stats["status_dropped_unknown"] += 1
            status = ""
        if units and not (units.isdigit() and int(units) <= 30):
            stats["units_dropped"] += 1; units = ""
        key = (did, pid, level, sem, code, title)
        cid = uid("course", *key)
        if cid in seen:  # no duplicates in the current data; guard for future runs
            stats["dup_course_skipped"] += 1
            continue
        seen.add(cid)
        course_rows.append([cid, inst_id[u], did, pid, level, sem, r["semester_source"].strip(),
                            code, title, units, status, r["quality"].strip(), r["source_url"].strip()])
    stats["courses_rejected_no_department"] = len(rejected)
    if rejected:
        with open(OUT / "rejected_courses.csv", "w", newline="", encoding="utf-8") as fh:
            w = csv.DictWriter(fh, fieldnames=list(rejected[0]), lineterminator="\n")
            w.writeheader(); w.writerows(rejected)
    stats["departments_missing_from_departments_csv"] = len(dep) - n_dep_listed

    def write(name, header, rows):
        with open(OUT / name, "w", newline="", encoding="utf-8") as fh:
            w = csv.writer(fh, lineterminator="\n")
            w.writerow(header)
            w.writerows(rows)
        print(f"{name}: {len(rows):,}")

    write("institutions.csv", ["id", "name", "slug", "country"], inst_rows)
    write("faculties.csv", ["id", "institution_id", "name"],
          [[i, inst_id[u], f] for (u, f), i in sorted(fac.items())])
    write("departments.csv", ["id", "institution_id", "faculty_id", "name", "has_courses"],
          [[v[0], inst_id[u], v[1], d, "true" if v[2] else "false"] for (u, f, d), v in sorted(dep.items())])
    dep_by_id = {v[0]: k for k, v in dep.items()}
    write("programmes.csv", ["id", "department_id", "name"],
          [[i, did, p] for (did, p), i in sorted(prog.items(), key=lambda kv: (dep_by_id[kv[0][0]], kv[0][1]))])
    write("catalogue_courses.csv",
          ["id", "institution_id", "department_id", "programme_id", "level", "semester", "semester_source",
           "code_display", "title", "units", "status", "quality", "source_url"], course_rows)
    for k, v in stats.items():
        print(f"note {k}: {v}")

    (OUT / "load.sql").write_text(LOAD_SQL, encoding="utf-8")
    print("load.sql written")


# Empty CSV fields become NULL (CSV mode default). Upserts by id, so it is repeatable.
# Existing demo institutions (seed.sql) are not touched: only ids from institutions.csv are written.
LOAD_SQL = r"""-- Plix catalogue load. Generated by tools/build_import.py. Run from this folder:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f load.sql
-- Needs migration 20261115000100_catalogue_structure.sql applied first.
-- Repeatable: rows are upserted by id. Never point this at production without review.
\set ON_ERROR_STOP on
begin;

create temp table s_inst (id uuid, name text, slug text, country text) on commit drop;
create temp table s_fac  (id uuid, institution_id uuid, name text) on commit drop;
create temp table s_dep  (id uuid, institution_id uuid, faculty_id uuid, name text, has_courses boolean) on commit drop;
create temp table s_prog (id uuid, department_id uuid, name text) on commit drop;
create temp table s_course (id uuid, institution_id uuid, department_id uuid, programme_id uuid, level text,
  semester smallint, semester_source text, code_display text, title text, units smallint, status text,
  quality text, source_url text) on commit drop;

\copy s_inst   from 'institutions.csv'        with (format csv, header true)
\copy s_fac    from 'faculties.csv'           with (format csv, header true)
\copy s_dep    from 'departments.csv'         with (format csv, header true)
\copy s_prog   from 'programmes.csv'          with (format csv, header true)
\copy s_course from 'catalogue_courses.csv'   with (format csv, header true)

insert into public.institutions (id, name, slug, country, verified)
  select id, name, slug, country, false from s_inst
  on conflict (id) do update set name = excluded.name, slug = excluded.slug, country = excluded.country;
insert into public.faculties (id, institution_id, name)
  select id, institution_id, name from s_fac
  on conflict (id) do update set name = excluded.name;
insert into public.departments (id, institution_id, faculty_id, name, has_courses)
  select id, institution_id, faculty_id, name, has_courses from s_dep
  on conflict (id) do update set name = excluded.name, has_courses = excluded.has_courses;
insert into public.programmes (id, department_id, name)
  select id, department_id, name from s_prog
  on conflict (id) do update set name = excluded.name;
insert into public.catalogue_courses (id, institution_id, department_id, programme_id, level, semester,
    semester_source, code_display, title, units, status, quality, source_url)
  select id, institution_id, department_id, programme_id, level, semester, semester_source, code_display,
         title, units, status, quality, source_url from s_course
  on conflict (id) do update set title = excluded.title, units = excluded.units, status = excluded.status,
    quality = excluded.quality, source_url = excluded.source_url, semester = excluded.semester,
    level = excluded.level, code_display = excluded.code_display;

commit;
select (select count(*) from public.institutions) as institutions, (select count(*) from public.faculties) as faculties,
       (select count(*) from public.departments) as departments, (select count(*) from public.programmes) as programmes,
       (select count(*) from public.catalogue_courses) as catalogue_courses;
"""

if __name__ == "__main__":
    sys.exit(main())

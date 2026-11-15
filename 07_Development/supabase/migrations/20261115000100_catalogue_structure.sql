-- =============================================================================
-- Plix · migration 20261115000100 · course catalogue structure.
-- University → faculty → department → programme → level → semester → course.
-- Source: 09_Launch/Seed_Library/final (237 universities, 8,533 departments,
-- 275,070 course rows; see final/README.md). Powers the course picker and lets
-- resources.course_code_norm join to a catalogue course inside one institution
-- (PRD §10 catalogue; FR-ONB-02; AC-EXP-02 code matching via normalise_course_code).
-- Public read, admin write, same pattern as subjects / institutions (A04, FR-MOD-04).
-- Loaded by 09_Launch/Seed_Library/tools/build_import.py + final/import/load.sql.
-- NOT RUN (see 0100 header).
-- =============================================================================

-- A stable, URL-safe handle for each institution (used by the importer and deep links).
alter table public.institutions add column slug text;
alter table public.institutions add constraint institutions_slug_format
  check (slug is null or slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$');
create unique index institutions_slug_key on public.institutions (slug) where slug is not null;

-- ---------- faculties (some sources list a department with no faculty: faculty_id stays null there) ----------
create table public.faculties (
  id              uuid primary key default gen_random_uuid(),
  institution_id  uuid not null references public.institutions(id) on delete cascade,
  name            text not null check (char_length(name) between 2 and 200),
  created_at      timestamptz not null default now(),
  unique (institution_id, name)
);
comment on table public.faculties is 'Catalogue. Faculty or college inside an institution. Public read, admin write.';
create index faculties_institution_idx on public.faculties (institution_id);

-- ---------- departments ----------
create table public.departments (
  id              uuid primary key default gen_random_uuid(),
  institution_id  uuid not null references public.institutions(id) on delete cascade,  -- denormalised so the picker never joins through faculties
  faculty_id      uuid references public.faculties(id) on delete cascade,
  name            text not null check (char_length(name) between 2 and 200),
  has_courses     boolean not null default false,   -- false = department is listed but we hold no course list yet ("Coming soon")
  created_at      timestamptz not null default now(),
  unique nulls not distinct (institution_id, faculty_id, name)
);
comment on table public.departments is 'Catalogue. Public read, admin write. has_courses=false means no course list yet.';
create index departments_institution_idx on public.departments (institution_id);
create index departments_faculty_idx on public.departments (faculty_id);

-- ---------- programmes (a degree inside a department, e.g. "B.Sc. Geology") ----------
create table public.programmes (
  id              uuid primary key default gen_random_uuid(),
  department_id   uuid not null references public.departments(id) on delete cascade,
  name            text not null check (char_length(name) between 2 and 200),
  created_at      timestamptz not null default now(),
  unique (department_id, name)
);
comment on table public.programmes is 'Catalogue. Public read, admin write.';

-- ---------- catalogue_courses ----------
create table public.catalogue_courses (
  id               uuid primary key default gen_random_uuid(),
  institution_id   uuid not null references public.institutions(id) on delete cascade,
  department_id    uuid not null references public.departments(id) on delete cascade,
  programme_id     uuid references public.programmes(id) on delete cascade,   -- null when the source gives no programme
  level            text check (level is null or level in ('100','200','300','400','500','600','700','PG')),
  semester         smallint check (semester is null or semester in (1, 2)),   -- 1 = first / Harmattan, 2 = second / Rain
  semester_source  text check (semester_source is null or semester_source in ('stated','from code')),
  code_display     text check (code_display is null or char_length(code_display) between 1 and 64),  -- "ABC 123"; null for MBBS titles-only rows
  code_norm        text generated always as (public.normalise_course_code(code_display)) stored,     -- "ABC123", matches resources.course_code_norm
  title            text check (title is null or char_length(title) <= 1000),  -- a few source rows have a code and no title
  units            smallint check (units is null or units between 0 and 30),
  status           text check (status is null or status in ('C','R','E')),     -- compulsory / required / elective
  quality          text not null check (quality in
                     ('handbook','webpage','ccmas-verified','ccmas-partial','ccmas-parsed','ccmas-unchecked')),
  source_url       text check (source_url is null or char_length(source_url) <= 2048),
  created_at       timestamptz not null default now()
);
comment on table public.catalogue_courses is 'Catalogue. Public read, admin write. Show quality handbook, webpage, ccmas-verified, ccmas-partial, ccmas-parsed by default; ccmas-unchecked is provisional.';
-- Picker: institution → department → level → semester.
create index catalogue_courses_dept_level_sem_idx on public.catalogue_courses (department_id, level, semester);
create index catalogue_courses_institution_idx on public.catalogue_courses (institution_id);
create index catalogue_courses_programme_idx on public.catalogue_courses (programme_id) where programme_id is not null;
-- Match a typed or scanned code ("mth101") inside one institution.
create index catalogue_courses_code_norm_idx on public.catalogue_courses (institution_id, code_norm) where code_norm is not null;
create index catalogue_courses_code_norm_only_idx on public.catalogue_courses (code_norm) where code_norm is not null;

-- ---------- RLS: public read, admin write (like institutions) ----------
alter table public.faculties enable row level security;
alter table public.departments enable row level security;
alter table public.programmes enable row level security;
alter table public.catalogue_courses enable row level security;

create policy faculties_read_all on public.faculties for select to anon, authenticated using (true);
create policy faculties_admin_write on public.faculties for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));
create policy departments_read_all on public.departments for select to anon, authenticated using (true);
create policy departments_admin_write on public.departments for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));
create policy programmes_read_all on public.programmes for select to anon, authenticated using (true);
create policy programmes_admin_write on public.programmes for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));
create policy catalogue_courses_read_all on public.catalogue_courses for select to anon, authenticated using (true);
create policy catalogue_courses_admin_write on public.catalogue_courses for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

-- ---------- Grants (pattern of 0700: revoke defaults, re-grant least privilege) ----------
revoke all on public.faculties, public.departments, public.programmes, public.catalogue_courses from anon, authenticated;
grant all on public.faculties, public.departments, public.programmes, public.catalogue_courses to service_role;
grant select on public.faculties, public.departments, public.programmes, public.catalogue_courses to anon, authenticated;  -- S04 picker, no account needed
grant insert, update, delete on public.faculties, public.departments, public.programmes, public.catalogue_courses to authenticated; -- RLS restricts these to is_admin()
-- institutions.slug rides on the existing table grants from 0700.

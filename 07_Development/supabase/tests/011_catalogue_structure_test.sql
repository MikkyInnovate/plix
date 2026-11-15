-- Catalogue structure: faculties, departments, programmes, catalogue_courses
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-15 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, admin M (fake test IDs).
begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

-- ---------- fixtures (as postgres) ----------
insert into public.profiles (id, handle, emoji, avatar_colour) values
  ('11111111-1111-4111-8111-111111111111', 't_member_a', '📚', 'iris'),
  ('99999999-9999-4999-8999-999999999999', 't_admin',    '🛠️', 'night');
insert into public.admin_roles (profile_id) values ('99999999-9999-4999-8999-999999999999');
insert into public.institutions (id, name, slug) values ('cccccccc-0000-4000-8000-000000000001', 'Test University (fake)', 'test-university-fake');
insert into public.faculties (id, institution_id, name) values ('cccccccc-0000-4000-8000-000000000002', 'cccccccc-0000-4000-8000-000000000001', 'Faculty of Testing');
insert into public.departments (id, institution_id, faculty_id, name, has_courses) values
  ('cccccccc-0000-4000-8000-000000000003', 'cccccccc-0000-4000-8000-000000000001', 'cccccccc-0000-4000-8000-000000000002', 'Test Science', true);
insert into public.programmes (id, department_id, name) values ('cccccccc-0000-4000-8000-000000000004', 'cccccccc-0000-4000-8000-000000000003', 'B.Sc. Test Science');
insert into public.catalogue_courses (id, institution_id, department_id, programme_id, level, semester, code_display, title, units, status, quality) values
  ('cccccccc-0000-4000-8000-000000000005', 'cccccccc-0000-4000-8000-000000000001', 'cccccccc-0000-4000-8000-000000000003', 'cccccccc-0000-4000-8000-000000000004', '100', 1, 'MTH 101', 'Test Mathematics', 2, 'C', 'handbook');

-- ---------- structure ----------
select has_table('public', 'faculties', 'faculties exists');
select has_table('public', 'departments', 'departments exists');
select has_table('public', 'programmes', 'programmes exists');
select has_table('public', 'catalogue_courses', 'catalogue_courses exists');
select is((select rowsecurity from pg_tables where schemaname = 'public' and tablename = 'faculties'), true, 'RLS on faculties');
select is((select rowsecurity from pg_tables where schemaname = 'public' and tablename = 'departments'), true, 'RLS on departments');
select is((select rowsecurity from pg_tables where schemaname = 'public' and tablename = 'programmes'), true, 'RLS on programmes');
select is((select rowsecurity from pg_tables where schemaname = 'public' and tablename = 'catalogue_courses'), true, 'RLS on catalogue_courses');
select is((select code_norm from public.catalogue_courses where id = 'cccccccc-0000-4000-8000-000000000005'), 'MTH101', 'code_norm is normalised from the display code (AC-EXP-02)');
select throws_ok($$insert into public.catalogue_courses(institution_id, department_id, title, quality) values ('cccccccc-0000-4000-8000-000000000001','cccccccc-0000-4000-8000-000000000003','x','made-up')$$, '23514', null, 'quality must be a known tier');

-- ---------- guest ----------
reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select isnt_empty($$select 1 from public.faculties$$, 'guest reads faculties');
select isnt_empty($$select 1 from public.departments$$, 'guest reads departments');
select isnt_empty($$select 1 from public.programmes$$, 'guest reads programmes');
select isnt_empty($$select 1 from public.catalogue_courses where code_norm = 'MTH101'$$, 'guest finds a course by normalised code');
select throws_ok($$insert into public.faculties(institution_id, name) values ('cccccccc-0000-4000-8000-000000000001', 'x guest')$$, '42501', null, 'guest cannot add a faculty');
select throws_ok($$insert into public.departments(institution_id, name) values ('cccccccc-0000-4000-8000-000000000001', 'x guest')$$, '42501', null, 'guest cannot add a department');
select throws_ok($$insert into public.programmes(department_id, name) values ('cccccccc-0000-4000-8000-000000000003', 'x guest')$$, '42501', null, 'guest cannot add a programme');
select throws_ok($$insert into public.catalogue_courses(institution_id, department_id, title, quality) values ('cccccccc-0000-4000-8000-000000000001','cccccccc-0000-4000-8000-000000000003','x','handbook')$$, '42501', null, 'guest cannot add a course');
select throws_ok($$delete from public.catalogue_courses$$, '42501', null, 'guest cannot delete courses');

-- ---------- member ----------
reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select isnt_empty($$select 1 from public.catalogue_courses$$, 'member reads the catalogue');
select throws_ok($$insert into public.faculties(institution_id, name) values ('cccccccc-0000-4000-8000-000000000001', 'x member')$$, '42501', null, 'member cannot add a faculty (admin only)');
select throws_ok($$insert into public.catalogue_courses(institution_id, department_id, title, quality) values ('cccccccc-0000-4000-8000-000000000001','cccccccc-0000-4000-8000-000000000003','x','handbook')$$, '42501', null, 'member cannot add a course');

-- ---------- admin ----------
reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select lives_ok($$insert into public.faculties(institution_id, name) values ('cccccccc-0000-4000-8000-000000000001', 'Admin Faculty')$$, 'admin adds a faculty');
select lives_ok($$insert into public.catalogue_courses(institution_id, department_id, title, quality, code_display) values ('cccccccc-0000-4000-8000-000000000001','cccccccc-0000-4000-8000-000000000003','Admin course','handbook','phy 101')$$, 'admin adds a course');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

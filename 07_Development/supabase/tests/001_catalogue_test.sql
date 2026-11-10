-- Catalogue: subjects, institutions, institution_requests
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: FR-ONB-01/02/04, FR-MOD-04 (A04), AC-ONB-04b
begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

-- ---------- fixtures (as postgres) ----------
insert into public.profiles (id, handle, emoji, avatar_colour) values
  ('11111111-1111-4111-8111-111111111111', 't_member_a', '📚', 'iris'),
  ('22222222-2222-4222-8222-222222222222', 't_member_b', '🌻', 'butter'),
  ('33333333-3333-4333-8333-333333333333', 't_member_c', '🐢', 'aqua'),
  ('44444444-4444-4444-8444-444444444444', 't_member_d', '🎧', 'teal'),
  ('99999999-9999-4999-8999-999999999999', 't_admin',    '🛠️', 'night');
insert into public.admin_roles (profile_id) values ('99999999-9999-4999-8999-999999999999');
insert into public.subjects (id, name) values ('aaaaaaaa-0000-4000-8000-000000000001', 'Test subject');
insert into public.resources (id, publisher_id, type, title, subject_id, course_code_display, status, went_live_via, sha256, pdf_path, page_count, size_bytes) values
  ('bbbbbbbb-0000-4000-8000-000000000001', '11111111-1111-4111-8111-111111111111', 'lecture_notes', 'Test live notes',    'aaaaaaaa-0000-4000-8000-000000000001', 'MTH 101', 'live',      'review', encode(sha256('t-live'::bytea), 'hex'),    'by-hash/t-live.pdf',    10, 1000),
  ('bbbbbbbb-0000-4000-8000-000000000002', '11111111-1111-4111-8111-111111111111', 'lecture_notes', 'Test review notes',  'aaaaaaaa-0000-4000-8000-000000000001', null,      'in_review', null,     encode(sha256('t-review'::bytea), 'hex'),  'by-hash/t-review.pdf',  10, 1000),
  ('bbbbbbbb-0000-4000-8000-000000000003', '11111111-1111-4111-8111-111111111111', 'lecture_notes', 'Test private notes', 'aaaaaaaa-0000-4000-8000-000000000001', null,      'private',   null,     encode(sha256('t-private'::bytea), 'hex'), 'by-hash/t-private.pdf', 10, 1000);

reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select isnt_empty($$select 1 from public.subjects$$, 'guest reads subjects (FR-ONB-01: no account needed)');
select throws_ok($$insert into public.subjects(name) values ('x guest')$$, '42501', null, 'guest cannot add a subject');
select lives_ok($$insert into public.institution_requests(typed_name) values ('Fake Poly (guest)')$$, 'guest can add a "Not listed" university (FR-ONB-04)');
select throws_ok($$insert into public.institution_requests(typed_name, status) values ('x', 'added')$$, '42501', null, 'guest cannot set the request status');
select throws_ok($$select 1 from public.institution_requests$$, '42501', null, 'guest cannot read the Not listed queue');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select isnt_empty($$select 1 from public.subjects$$, 'member reads the catalogue');
select throws_ok($$insert into public.subjects(name) values ('x member')$$, '42501', null, 'member cannot add a subject (admin only, A04)');
select throws_ok($$insert into public.institutions(name) values ('x member uni')$$, '42501', null, 'member cannot add an institution');
select is((select count(*)::int from public.institution_requests), 0, 'member cannot see the Not listed queue');

reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select lives_ok($$insert into public.subjects(name) values ('Admin subject')$$, 'admin adds a subject (FR-MOD-04)');
select lives_ok($$insert into public.institutions(name, verified) values ('Admin Test University (fake)', true)$$, 'admin adds an institution');
select isnt_empty($$select 1 from public.institution_requests where typed_name = 'Fake Poly (guest)'$$, 'admin sees the Not listed queue (AC-ONB-04b)');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

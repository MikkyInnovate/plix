-- Library backup copy: folders, documents, pages, saves, consents
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: FR-DOC-06/08, FR-EXP-06, FR-CLA-04, PRD §6 Security, AC-SEC-01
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

insert into public.folders (id, owner_id, name) values ('cccccccc-0000-4000-8000-0000000000f1', '11111111-1111-4111-8111-111111111111', 'A folder');
insert into public.documents (id, owner_id, folder_id, title, source, page_count) values ('cccccccc-0000-4000-8000-000000000001', '11111111-1111-4111-8111-111111111111', 'cccccccc-0000-4000-8000-0000000000f1', 'A private notes', 'scan', 1);
insert into public.pages (id, document_id, owner_id, position, source) values ('cccccccc-0000-4000-8000-0000000000a1', 'cccccccc-0000-4000-8000-000000000001', '11111111-1111-4111-8111-111111111111', 1, 'scan');
insert into public.saves (owner_id, resource_id) values ('11111111-1111-4111-8111-111111111111', 'bbbbbbbb-0000-4000-8000-000000000001');
select is((select pages_total from public.earned_totals where profile_id = '11111111-1111-4111-8111-111111111111'), 1, 'a backed-up scanned page counts towards Chill (FR-PRF-06, OPEN Q6)');

reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select throws_ok($$select 1 from public.documents$$, '42501', null, 'guest cannot read documents');
select throws_ok($$select 1 from public.pages$$, '42501', null, 'guest cannot read pages');
select throws_ok($$select 1 from public.saves$$, '42501', null, 'guest saves stay on the device (FR-EXP-06)');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.documents where id = 'cccccccc-0000-4000-8000-000000000001'), 1, 'owner reads own document');
select is((select count(*)::int from public.pages where document_id = 'cccccccc-0000-4000-8000-000000000001'), 1, 'owner reads own pages');
select is((select count(*)::int from public.folders where id = 'cccccccc-0000-4000-8000-0000000000f1'), 1, 'owner reads own folder');
select is((select count(*)::int from public.saves where owner_id = '11111111-1111-4111-8111-111111111111'), 1, 'owner reads own saves');
select throws_ok($$insert into public.documents (id, owner_id, title, source, page_count) values ('cccccccc-0000-4000-8000-000000000009', '11111111-1111-4111-8111-111111111111', 'too big', 'scan', 301)$$,
                 '23514', null, 'a document cannot exceed 300 pages (PRD §6 Limits)');
select throws_ok($$insert into public.consents (profile_id, purpose) values ('11111111-1111-4111-8111-111111111111', 'clastro_sync')$$, '42501', null, 'consents are not client-written (FR-CLA-04)');

reset role; set local request.jwt.claims to '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.documents where id = 'cccccccc-0000-4000-8000-000000000001'), 0, 'other member cannot read A document (AC-SEC-01)');
select is((select count(*)::int from public.pages where document_id = 'cccccccc-0000-4000-8000-000000000001'), 0, 'other member cannot read A pages (AC-SEC-01)');
select is((select count(*)::int from public.folders where id = 'cccccccc-0000-4000-8000-0000000000f1'), 0, 'other member cannot read A folder');
select is((select count(*)::int from public.saves where owner_id = '11111111-1111-4111-8111-111111111111'), 0, 'other member cannot read A saves');
select throws_ok($$insert into public.documents (id, owner_id, title, source) values ('cccccccc-0000-4000-8000-000000000002', '11111111-1111-4111-8111-111111111111', 'planted', 'scan')$$,
                 '42501', null, 'other member cannot write into A library');
select throws_ok($$insert into public.pages (id, document_id, owner_id, position, source) values ('cccccccc-0000-4000-8000-0000000000a2', 'cccccccc-0000-4000-8000-000000000001', '22222222-2222-4222-8222-222222222222', 2, 'scan')$$,
                 '42501', null, 'other member cannot attach a page to A document');
select lives_ok($$update public.documents set title = 'hacked' where id = 'cccccccc-0000-4000-8000-000000000001'$$, 'update of A document is a silent no-op');
select lives_ok($$delete from public.documents where id = 'cccccccc-0000-4000-8000-000000000001'$$, 'delete of A document is a silent no-op');

reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.documents where id = 'cccccccc-0000-4000-8000-000000000001'), 0, 'admins cannot read private documents either (PRD §6)');

reset role; set local request.jwt.claims to '';
select is((select title from public.documents where id = 'cccccccc-0000-4000-8000-000000000001'), 'A private notes', 'A document untouched by B');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

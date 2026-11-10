-- Resources, resource_versions, share_links, search, share_page, make_private
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: FR-EXP-02/05, FR-PUB-01/03/04/07, FR-SHR-02, AC-EXP-02, AC-PUB-01/03/04/07, AC-SHR-02b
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

insert into public.resource_versions (resource_id, sha256, pdf_path, page_count, size_bytes)
  select id, sha256, pdf_path, page_count, size_bytes from public.resources where id in ('bbbbbbbb-0000-4000-8000-000000000001', 'bbbbbbbb-0000-4000-8000-000000000002');
insert into public.share_links (slug, resource_id) values ('test-live-abc123', 'bbbbbbbb-0000-4000-8000-000000000001');
select throws_ok($$insert into public.resources (publisher_id, type, title, subject_id, status, sha256, pdf_path, page_count, size_bytes)
                   values ('11111111-1111-4111-8111-111111111111', 'past_questions', 'no code', 'aaaaaaaa-0000-4000-8000-000000000001', 'in_review', encode(sha256('t-pq'::bytea), 'hex'), 'x.pdf', 3, 10)$$,
                 '23514', null, 'past questions need a course code and a university (AC-PUB-03)');
select throws_ok($$insert into public.resources (publisher_id, type, title, subject_id, status, sha256, pdf_path, page_count, size_bytes)
                   values ('11111111-1111-4111-8111-111111111111', 'textbook', 'no licence', 'aaaaaaaa-0000-4000-8000-000000000001', 'in_review', encode(sha256('t-tb'::bytea), 'hex'), 'x.pdf', 3, 10)$$,
                 '23514', null, 'textbooks need a licence (AC-PUB-04)');
select throws_ok($$insert into public.resources (publisher_id, type, title, subject_id, status, sha256, pdf_path, page_count, size_bytes)
                   values ('22222222-2222-4222-8222-222222222222', 'other', 'same file', 'aaaaaaaa-0000-4000-8000-000000000001', 'in_review', encode(sha256('t-live'::bytea), 'hex'), 'x.pdf', 3, 10)$$,
                 '23505', null, 'an identical file hash cannot exist twice (AC-PUB-07)');

reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select is((select count(*)::int from public.resources where id = 'bbbbbbbb-0000-4000-8000-000000000001'), 1, 'guest reads a live resource (AC-ONB-01)');
select is((select count(*)::int from public.resources where id in ('bbbbbbbb-0000-4000-8000-000000000002', 'bbbbbbbb-0000-4000-8000-000000000003')), 0, 'guest cannot see in-review or private');
select throws_ok($$select sha256 from public.resources$$, '42501', null, 'internal columns are not exposed');
select throws_ok($$select 1 from public.share_links$$, '42501', null, 'share_links only through share_page');
select is(public.share_page('test-live-abc123')->>'state', 'live', 'W01 shows a live resource');
select is(public.share_page('does-not-exist')->>'state', 'not_found', 'W01 unknown slug gives a 404 (AC-SHR-02b)');
select results_eq($$select id from public.search_resources('mth-101')$$, $$values ('bbbbbbbb-0000-4000-8000-000000000001'::uuid)$$, 'mth-101 matches MTH 101 (AC-EXP-02)');
select results_eq($$select id from public.search_resources('mth101')$$, $$values ('bbbbbbbb-0000-4000-8000-000000000001'::uuid)$$, 'mth101 matches MTH 101 (AC-EXP-02)');
select throws_ok($$select public.make_private('bbbbbbbb-0000-4000-8000-000000000001')$$, '42501', null, 'guest cannot make anything private');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.resources where id in ('bbbbbbbb-0000-4000-8000-000000000002', 'bbbbbbbb-0000-4000-8000-000000000003')), 2, 'publisher sees own resources in every status (S60)');
select is((select count(*)::int from public.resource_versions where resource_id = 'bbbbbbbb-0000-4000-8000-000000000002'), 1, 'publisher sees own snapshots');
select throws_ok($$insert into public.resources (publisher_id, type, title, subject_id, status, sha256, pdf_path, page_count, size_bytes)
                   values ('11111111-1111-4111-8111-111111111111', 'other', 'direct', 'aaaaaaaa-0000-4000-8000-000000000001', 'live', encode(sha256('t-direct'::bytea), 'hex'), 'x.pdf', 3, 10)$$,
                 '42501', null, 'no direct client publishing (only publish_resource)');
select throws_ok($$update public.resources set status = 'live' where id = 'bbbbbbbb-0000-4000-8000-000000000002'$$, '42501', null, 'publisher cannot approve own resource');

reset role; set local request.jwt.claims to '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.resources where id = 'bbbbbbbb-0000-4000-8000-000000000002'), 0, 'other member cannot see A in-review resource');
select is((select count(*)::int from public.resource_versions where resource_id = 'bbbbbbbb-0000-4000-8000-000000000002'), 0, 'other member cannot see A snapshots');
select is((public.make_private('bbbbbbbb-0000-4000-8000-000000000001')->>'ok')::boolean, false, 'other member cannot make A resource private');

reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.resources where id = 'bbbbbbbb-0000-4000-8000-000000000002'), 1, 'admin sees the review queue (A01)');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select is((public.make_private('bbbbbbbb-0000-4000-8000-000000000001')->>'ok')::boolean, true, 'Make private is one call for the publisher (AC-PUB-01)');

reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select is((select count(*)::int from public.resources where id = 'bbbbbbbb-0000-4000-8000-000000000001'), 0, 'a private resource leaves Explore at once (AC-PUB-01)');
select is(public.share_page('test-live-abc123')->>'state', 'unavailable', 'W01 says no longer available (AC-SHR-02b)');

reset role; set local request.jwt.claims to '';
select is((select count(*)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000001'), 0, 'Make private writes no ledger row (AC-PUB-01)');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

-- Points ledger, resource_opens, helped_pairs, earned_totals, moments, leaderboard
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: FR-LDB-01..04, FR-PRF-06, AC-LDB-sec, AC-PRF-06b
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

insert into public.points_ledger (profile_id, resource_id, delta, reason, idempotency_key, created_by)
  values ('11111111-1111-4111-8111-111111111111', 'bbbbbbbb-0000-4000-8000-000000000001', 1, 'qualified', 'qualified:bbbbbbbb-0000-4000-8000-000000000001', 'system');
insert into public.resource_opens (resource_id, opener_key, profile_id, counted)
  values ('bbbbbbbb-0000-4000-8000-000000000001', 'm:22222222-2222-4222-8222-222222222222', '22222222-2222-4222-8222-222222222222', true);
insert into public.moments (profile_id, kind, ref_id) values ('11111111-1111-4111-8111-111111111111', 'helped', 'bbbbbbbb-0000-4000-8000-000000000001');
select lives_ok($$select public.svc_refresh_leaderboard()$$, 'leaderboard refreshes');

-- Append-only ledger and increment-only totals, even for the server (FR-LDB-03, FR-PRF-06).
select throws_ok($$update public.points_ledger set note = 'edit' where resource_id = 'bbbbbbbb-0000-4000-8000-000000000001'$$, 'P0001', null, 'ledger rows cannot be edited');
select throws_ok($$delete from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000001'$$, 'P0001', null, 'ledger rows cannot be deleted');
select throws_ok($$update public.earned_totals set published_total = 0 where profile_id = '11111111-1111-4111-8111-111111111111'$$, 'P0001', null, 'totals never go down (AC-PRF-06b)');

reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select throws_ok($$select 1 from public.points_ledger$$, '42501', null, 'guest cannot read the ledger');
select throws_ok($$select 1 from public.resource_opens$$, '42501', null, 'guest cannot read opens');
select lives_ok($$select * from public.leaderboard$$, 'guest reads the leaderboard (FR-LDB-01)');
select throws_ok($$select public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000001', null, '77777777-7777-4777-8777-777777777777')$$, '42501', null, 'guest cannot call svc_record_open directly');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.points_ledger where profile_id = '11111111-1111-4111-8111-111111111111'), 1, 'member reads own ledger rows');
select throws_ok($$insert into public.points_ledger (profile_id, resource_id, delta, reason, idempotency_key, created_by)
                   values ('11111111-1111-4111-8111-111111111111', 'bbbbbbbb-0000-4000-8000-000000000002', 1, 'qualified', 'fake', 'system')$$, '42501', null, 'points cannot be written from the client (AC-LDB-sec)');
select is((select count(*)::int from public.earned_totals where profile_id = '11111111-1111-4111-8111-111111111111'), 1, 'member reads own totals');
select throws_ok($$update public.earned_totals set helped_total = 999 where profile_id = '11111111-1111-4111-8111-111111111111'$$, '42501', null, 'totals cannot be written from the client (AC-PRF-06b)');
select throws_ok($$insert into public.earned_totals (profile_id, helped_total) values ('11111111-1111-4111-8111-111111111111', 999)$$, '42501', null, 'totals cannot be inserted from the client');
select is((select count(*)::int from public.resource_opens), 0, 'member cannot read opens (admin only)');
select throws_ok($$select 1 from public.helped_pairs$$, '42501', null, 'helped_pairs is server-only');
select is((select count(*)::int from public.moments where profile_id = '11111111-1111-4111-8111-111111111111' and kind = 'helped'), 1, 'member reads own moments');
select lives_ok($$update public.moments set seen_at = now() where profile_id = '11111111-1111-4111-8111-111111111111'$$, 'member marks a moment seen (the Me dot)');
select throws_ok($$update public.moments set kind = 'top10' where profile_id = '11111111-1111-4111-8111-111111111111'$$, '42501', null, 'member cannot rewrite a moment');
select throws_ok($$select public.svc_try_award('bbbbbbbb-0000-4000-8000-000000000001')$$, '42501', null, 'member cannot call svc_try_award');
select is((public.my_totals()->>'points')::int, 1, 'my_totals shows the point (S60)');

reset role; set local request.jwt.claims to '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.points_ledger where profile_id = '11111111-1111-4111-8111-111111111111'), 0, 'other member cannot read A ledger');
select is((select count(*)::int from public.earned_totals where profile_id = '11111111-1111-4111-8111-111111111111'), 0, 'other member cannot read A totals');
select is((select count(*)::int from public.moments where profile_id = '11111111-1111-4111-8111-111111111111'), 0, 'other member cannot read A moments');
select is((select points from public.public_profiles where id = '11111111-1111-4111-8111-111111111111'), 1, 'A points are public on the profile (FR-PRF-01)');

reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.points_ledger where profile_id = '11111111-1111-4111-8111-111111111111'), 1, 'admin audits the ledger (A03)');
select is((select count(*)::int from public.resource_opens where resource_id = 'bbbbbbbb-0000-4000-8000-000000000001'), 1, 'admin reads the opener mix (A03)');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

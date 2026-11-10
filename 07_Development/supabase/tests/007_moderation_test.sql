-- Reports, takedown_requests, moderation_actions, admin-only functions
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: FR-MOD-02..06, FR-SND-07, AC-MOD-04/05, AC-SEC-02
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

insert into public.reports (target, resource_id, reporter_id, reason) values ('resource', 'bbbbbbbb-0000-4000-8000-000000000001', '22222222-2222-4222-8222-222222222222', 'unreadable');
insert into public.takedown_requests (resource_ref, resource_id, requester_name, email, requester_role, statement, declaration)
  values ('https://useplix.app/r/test', 'bbbbbbbb-0000-4000-8000-000000000001', 'Test Holder', 'holder@example.com', 'Publisher (fake)', 'Fake statement for tests.', true);
insert into public.moderation_actions (admin_id, action, resource_id) values ('99999999-9999-4999-8999-999999999999', 'hide', 'bbbbbbbb-0000-4000-8000-000000000001');
select ok((select due_at = created_at + interval '48 hours' from public.takedown_requests limit 1), 'takedown timer is 48 h (AC-MOD-05)');
select throws_ok($$select public.svc_moderate('11111111-1111-4111-8111-111111111111', 'hide', jsonb_build_object('resource_id', 'bbbbbbbb-0000-4000-8000-000000000001'))$$, 'P0001', 'not_admin', 'svc_moderate refuses non-admins (AC-SEC-02)');

reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select throws_ok($$select 1 from public.reports$$, '42501', null, 'guest cannot read reports');
select throws_ok($$select 1 from public.takedown_requests$$, '42501', null, 'guest cannot read takedowns');
select throws_ok($$insert into public.takedown_requests (resource_ref, requester_name, email, requester_role, statement, declaration)
                   values ('x', 'x', 'x@example.com', 'x', 'long enough statement', true)$$, '42501', null, 'takedowns only through takedown_intake');
select throws_ok($$select public.svc_moderate('99999999-9999-4999-8999-999999999999', 'hide', '{}'::jsonb)$$, '42501', null, 'guest cannot call svc_moderate');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.reports where resource_id = 'bbbbbbbb-0000-4000-8000-000000000001'), 0, 'publisher cannot see who reported them');
select throws_ok($$insert into public.reports (target, resource_id, reporter_id, reason) values ('resource', 'bbbbbbbb-0000-4000-8000-000000000001', '11111111-1111-4111-8111-111111111111', 'other')$$, '42501', null, 'reports only through report_resource');
select is((select count(*)::int from public.takedown_requests), 0, 'member cannot read takedowns (the requester email is admin-only)');
select is((select count(*)::int from public.moderation_actions), 0, 'member cannot read the admin audit trail');
select throws_ok($$select public.svc_moderate('11111111-1111-4111-8111-111111111111', 'approve', jsonb_build_object('resource_id', 'bbbbbbbb-0000-4000-8000-000000000002'))$$, '42501', null, 'member cannot call svc_moderate (AC-SEC-02)');

reset role; set local request.jwt.claims to '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.reports where reporter_id = '22222222-2222-4222-8222-222222222222'), 1, 'reporter reads own report');

reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.reports where resource_id = 'bbbbbbbb-0000-4000-8000-000000000001'), 1, 'admin reads reports (A02)');
select is((select count(*)::int from public.takedown_requests), 1, 'admin reads takedowns (A02)');
select is((select count(*)::int from public.moderation_actions), 1, 'admin reads the audit trail');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

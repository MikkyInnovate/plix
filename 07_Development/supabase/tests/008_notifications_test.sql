-- Devices, notification_settings, push_outbox
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: FR-NOT-01..04, AC-NOT-03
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

insert into public.push_outbox (profile_id, kind) values ('11111111-1111-4111-8111-111111111111', 'helped');

reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select throws_ok($$select 1 from public.devices$$, '42501', null, 'guests have no push token (ARCH §2.3)');
select throws_ok($$select 1 from public.push_outbox$$, '42501', null, 'guest cannot read the outbox');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select lives_ok($$insert into public.devices (profile_id, fcm_token) values ('11111111-1111-4111-8111-111111111111', 'test-token-a')$$, 'member stores own FCM token');
select lives_ok($$insert into public.notification_settings (profile_id, top10) values ('11111111-1111-4111-8111-111111111111', false)$$, 'member sets push switches (FR-NOT-03)');
select throws_ok($$insert into public.devices (profile_id, fcm_token) values ('22222222-2222-4222-8222-222222222222', 'planted')$$, '42501', null, 'member cannot register a token for someone else');
select throws_ok($$select 1 from public.push_outbox$$, '42501', null, 'the outbox is server-only');

reset role; set local request.jwt.claims to '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.devices where profile_id = '11111111-1111-4111-8111-111111111111'), 0, 'other member cannot read A tokens');
select is((select count(*)::int from public.notification_settings where profile_id = '11111111-1111-4111-8111-111111111111'), 0, 'other member cannot read A switches');

reset role; set local request.jwt.claims to '';
select lives_ok($$select public.svc_enqueue_push('11111111-1111-4111-8111-111111111111', 'top10', '{}'::jsonb)$$, 'enqueue honours switches');
select is((select count(*)::int from public.push_outbox where profile_id = '11111111-1111-4111-8111-111111111111' and kind = 'top10'), 0, 'a switched-off type is not queued (AC-NOT-03)');
select lives_ok($$select public.svc_enqueue_push('22222222-2222-4222-8222-222222222222', 'helped', '{}'::jsonb)$$, 'enqueue without settings');
select is((select count(*)::int from public.push_outbox where profile_id = '22222222-2222-4222-8222-222222222222'), 0, 'no permission granted yet means no push (FR-NOT-01)');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

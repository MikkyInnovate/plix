-- Server rules: points, timing, totals, auto-hide, takedown lifecycle, send privacy
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: FR-LDB-02/03, FR-PUB-09, FR-PRF-06, FR-MOD-03/05, FR-SND-04/07, AC-LDB-02, AC-LDB-03b, AC-MOD-03, AC-SND-04, AC-SND-07, Decision_Log 2026-11-06 (points timing; takedown)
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

-- As postgres: these call the svc_* functions exactly as the Edge Functions do.
insert into public.resources (id, publisher_id, type, title, subject_id, status, went_live_via, sha256, pdf_path, page_count, size_bytes) values
  ('bbbbbbbb-0000-4000-8000-000000000005', '11111111-1111-4111-8111-111111111111', 'lecture_notes', 'Rule reviewed',  'aaaaaaaa-0000-4000-8000-000000000001', 'live', 'review', encode(sha256('t-r5'::bytea), 'hex'), 'r5.pdf', 10, 1000),
  ('bbbbbbbb-0000-4000-8000-000000000006', '11111111-1111-4111-8111-111111111111', 'lecture_notes', 'Rule two pages', 'aaaaaaaa-0000-4000-8000-000000000001', 'live', 'review', encode(sha256('t-r6'::bytea), 'hex'), 'r6.pdf', 2,  1000),
  ('bbbbbbbb-0000-4000-8000-000000000007', '11111111-1111-4111-8111-111111111111', 'lecture_notes', 'Rule auto live', 'aaaaaaaa-0000-4000-8000-000000000001', 'live', 'auto',   encode(sha256('t-r7'::bytea), 'hex'), 'r7.pdf', 10, 1000),
  ('bbbbbbbb-0000-4000-8000-000000000008', '22222222-2222-4222-8222-222222222222', 'lecture_notes', 'Rule reports',   'aaaaaaaa-0000-4000-8000-000000000001', 'live', 'review', encode(sha256('t-r8'::bytea), 'hex'), 'r8.pdf', 10, 1000);

-- FR-LDB-02 / AC-LDB-02: 4 distinct openers = no point; the 5th = +1.
do $$ begin
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000005', null, '77777777-0000-4000-8000-000000000001');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000005', null, '77777777-0000-4000-8000-000000000002');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000005', null, '77777777-0000-4000-8000-000000000003');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000005', null, '77777777-0000-4000-8000-000000000004');
end $$;
select is((select count(*)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000005'), 0, '4 distinct openers: no point (AC-LDB-02)');
select is(public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000005', '11111111-1111-4111-8111-111111111111', null)->>'reason', 'self', 'the publisher opening it never counts');
select is(public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000005', null, '77777777-0000-4000-8000-000000000001')->>'reason', 'repeat', 'the same opener counts once (AC-LDB-02)');
select is((public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000005', '22222222-2222-4222-8222-222222222222', null)->>'awarded')::boolean, true, 'the 5th distinct opener earns the point');
select is((select sum(delta)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000005'), 1, 'exactly one +1');
select is((select helped_total from public.earned_totals where profile_id = '11111111-1111-4111-8111-111111111111'), 5, 'helped = 5 distinct people (AC-PRF-01)');
select ok('blep' = any((select icons_earned from public.earned_totals where profile_id = '11111111-1111-4111-8111-111111111111')), 'Blep earned at 5 helped (AC-PRF-06b)');
select ok('peek' = any((select icons_earned from public.earned_totals where profile_id = '11111111-1111-4111-8111-111111111111')), 'Peek earned at 1 published (AC-PRF-06b)');
select isnt_empty($$select 1 from public.moments where profile_id = '11111111-1111-4111-8111-111111111111' and kind = 'helped' and ref_id = 'bbbbbbbb-0000-4000-8000-000000000005'$$, 'tier 3 moment recorded (FR-LDB-07)');

-- FR-PUB-09: 2 pages or fewer never earn.
do $$ begin
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000006', null, '77777777-0000-4000-8000-000000000011');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000006', null, '77777777-0000-4000-8000-000000000012');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000006', null, '77777777-0000-4000-8000-000000000013');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000006', null, '77777777-0000-4000-8000-000000000014');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000006', null, '77777777-0000-4000-8000-000000000015');
end $$;
select is((select count(*)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000006'), 0, '2-page resource earns nothing (FR-PUB-09)');

-- FR-LDB-02 + Decision_Log 2026-11-06 (points timing): auto-live waits for the 7-day mark,
-- then the 15-minute sweep awards it.
do $$ begin
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000007', null, '77777777-0000-4000-8000-000000000021');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000007', null, '77777777-0000-4000-8000-000000000022');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000007', null, '77777777-0000-4000-8000-000000000023');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000007', null, '77777777-0000-4000-8000-000000000024');
  perform public.svc_record_open('bbbbbbbb-0000-4000-8000-000000000007', null, '77777777-0000-4000-8000-000000000025');
end $$;
select is((select count(*)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000007'), 0, 'auto-live with 5 openers inside 7 days: no point yet');
update public.resources set first_live_at = now() - interval '8 days' where id = 'bbbbbbbb-0000-4000-8000-000000000007';
select ok(public.svc_award_sweep() >= 1, 'sweep runs');
select is((select sum(delta)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000007'), 1, 'point awarded once the 7-day mark is the last condition met');

-- AC-LDB-03b: Make private keeps the point and the totals.
set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}';
select is((public.make_private('bbbbbbbb-0000-4000-8000-000000000005')->>'ok')::boolean, true, 'publisher makes R5 private');
set local request.jwt.claims to '';
select is((select sum(delta)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000005'), 1, 'point stays after Make private (AC-LDB-03b)');
select is((select published_total from public.earned_totals where profile_id = '11111111-1111-4111-8111-111111111111'), 4, 'published total unchanged by Make private (RL, R5, R6, R7 each went live once)');

-- FR-MOD-03 / AC-MOD-03: the 3rd distinct report hides it.
do $$ begin perform public.svc_file_report('11111111-1111-4111-8111-111111111111', jsonb_build_object('target', 'resource', 'resource_id', 'bbbbbbbb-0000-4000-8000-000000000008', 'reason', 'unreadable')); end $$;
do $$ begin perform public.svc_file_report('33333333-3333-4333-8333-333333333333', jsonb_build_object('target', 'resource', 'resource_id', 'bbbbbbbb-0000-4000-8000-000000000008', 'reason', 'unreadable')); end $$;
select is((select status::text from public.resources where id = 'bbbbbbbb-0000-4000-8000-000000000008'), 'live', 'two reports: still live');
select is((public.svc_file_report('11111111-1111-4111-8111-111111111111', jsonb_build_object('target', 'resource', 'resource_id', 'bbbbbbbb-0000-4000-8000-000000000008', 'reason', 'other'))->>'already_reported')::boolean, true, 'one report per member');
do $$ begin perform public.svc_file_report('44444444-4444-4444-8444-444444444444', jsonb_build_object('target', 'resource', 'resource_id', 'bbbbbbbb-0000-4000-8000-000000000008', 'reason', 'unreadable')); end $$;
select is((select status::text from public.resources where id = 'bbbbbbbb-0000-4000-8000-000000000008'), 'hidden', 'third distinct report hides it (AC-MOD-03)');
select is((select count(*)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000008'), 0, 'auto-hide writes no ledger row');

-- Takedown lifecycle, Decision_Log 2026-11-06 (takedown): hide pauses, dismiss restores, uphold reverses.
insert into public.takedown_requests (id, resource_ref, resource_id, requester_name, email, requester_role, statement, declaration) values
  ('ffffffff-0000-4000-8000-000000000001', 'https://useplix.app/r/x', 'bbbbbbbb-0000-4000-8000-000000000007', 'Test Holder', 'holder@example.com', 'Publisher (fake)', 'Fake statement one.', true),
  ('ffffffff-0000-4000-8000-000000000002', 'https://useplix.app/r/x', 'bbbbbbbb-0000-4000-8000-000000000007', 'Test Holder', 'holder@example.com', 'Publisher (fake)', 'Fake statement two.', true);
do $$ begin perform public.svc_refresh_leaderboard(); end $$;
select is((select coalesce((select points from public.leaderboard_all_time where profile_id = '11111111-1111-4111-8111-111111111111'), 0)), 2, 'before: A has 2 points (R5, R7)');
do $$ begin perform public.svc_moderate('99999999-9999-4999-8999-999999999999', 'takedown_hide', jsonb_build_object('takedown_id', 'ffffffff-0000-4000-8000-000000000001')); end $$;
select is((select status::text from public.resources where id = 'bbbbbbbb-0000-4000-8000-000000000007'), 'hidden', 'valid takedown hides the resource (FR-MOD-05)');
select is((select sum(delta)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000007'), 1, 'hiding writes no ledger row');
do $$ begin perform public.svc_refresh_leaderboard(); end $$;
select is((select coalesce((select points from public.leaderboard_all_time where profile_id = '11111111-1111-4111-8111-111111111111'), 0)), 1, 'the paused point is off the leaderboard');
do $$ begin perform public.svc_moderate('99999999-9999-4999-8999-999999999999', 'takedown_dismiss', jsonb_build_object('takedown_id', 'ffffffff-0000-4000-8000-000000000001')); end $$;
select is((select status::text from public.resources where id = 'bbbbbbbb-0000-4000-8000-000000000007'), 'live', 'dismissed: restored');
do $$ begin perform public.svc_refresh_leaderboard(); end $$;
select is((select coalesce((select points from public.leaderboard_all_time where profile_id = '11111111-1111-4111-8111-111111111111'), 0)), 2, 'dismissed: restored with its point');
do $$ begin perform public.svc_moderate('99999999-9999-4999-8999-999999999999', 'takedown_hide', jsonb_build_object('takedown_id', 'ffffffff-0000-4000-8000-000000000002')); end $$;
do $$ begin perform public.svc_moderate('99999999-9999-4999-8999-999999999999', 'takedown_uphold', jsonb_build_object('takedown_id', 'ffffffff-0000-4000-8000-000000000002')); end $$;
select is((select status::text from public.resources where id = 'bbbbbbbb-0000-4000-8000-000000000007'), 'removed', 'upheld: removed');
select is((select sum(delta)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000007'), 0, 'upheld: the point is reversed in the ledger (FR-LDB-03)');
select isnt_empty($$select 1 from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000007' and reason = 'takedown' and delta = -1$$, 'the reversal row says takedown');
select is((select published_total from public.earned_totals where profile_id = '11111111-1111-4111-8111-111111111111'), 4, 'removal never lowers the published total (FR-PRF-06)');

-- Send privacy (FR-SND-04/07, AC-SND-04, AC-SND-07).
insert into public.contacts (owner_id, other_id, state) values ('11111111-1111-4111-8111-111111111111', '33333333-3333-4333-8333-333333333333', 'blocked');
insert into public.privacy_settings (profile_id, who_can_send) values ('44444444-4444-4444-8444-444444444444', 'none');
do $$ begin perform public.svc_create_sends('33333333-3333-4333-8333-333333333333', jsonb_build_object('kind', 'resource_ref', 'resource_id', 'bbbbbbbb-0000-4000-8000-000000000001', 'recipient_ids', jsonb_build_array('11111111-1111-4111-8111-111111111111'))); end $$;
select is((select count(*)::int from public.sends where sender_id = '33333333-3333-4333-8333-333333333333' and recipient_id = '11111111-1111-4111-8111-111111111111'), 0, 'a blocked sender never reaches them (AC-SND-07)');
select is(public.svc_create_sends('11111111-1111-4111-8111-111111111111', jsonb_build_object('kind', 'resource_ref', 'resource_id', 'bbbbbbbb-0000-4000-8000-000000000001', 'recipient_ids', jsonb_build_array('44444444-4444-4444-8444-444444444444')))->'refused'->0->>'reason', 'not_accepting', '"No one" means the sender sees not accepting (AC-SND-07)');
select is(public.svc_create_sends('22222222-2222-4222-8222-222222222222', jsonb_build_object('kind', 'resource_ref', 'resource_id', 'bbbbbbbb-0000-4000-8000-000000000001', 'recipient_ids', jsonb_build_array('11111111-1111-4111-8111-111111111111')))->'created'->0->>'status', 'request', 'a first-time sender lands in Requests (AC-SND-04)');
set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}';
do $$ begin perform public.respond_request((select id from public.sends where sender_id = '22222222-2222-4222-8222-222222222222' and recipient_id = '11111111-1111-4111-8111-111111111111' limit 1), 'accept'); end $$;
set local request.jwt.claims to '';
select is(public.svc_create_sends('22222222-2222-4222-8222-222222222222', jsonb_build_object('kind', 'resource_ref', 'resource_id', 'bbbbbbbb-0000-4000-8000-000000000001', 'recipient_ids', jsonb_build_array('11111111-1111-4111-8111-111111111111')))->'created'->0->>'status', 'delivered', 'after Accept the next send arrives directly (AC-SND-04)');
select is((select sent_total from public.earned_totals where profile_id = '22222222-2222-4222-8222-222222222222'), 2, 'each send action counts once (OPEN Q5)');
select is((select count(*)::int from public.points_ledger where resource_id = 'bbbbbbbb-0000-4000-8000-000000000001'), 0, 'sends never write the ledger (FR-SND-09)');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

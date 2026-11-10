-- Sends, contacts, privacy_settings
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: FR-SND-01..09, AC-SND-04, AC-SND-04c, AC-SND-07b, AC-SND-sec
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

insert into public.sends (id, batch_id, sender_id, recipient_id, kind, title, page_count, size_bytes, resource_id, status) values
  ('dddddddd-0000-4000-8000-000000000001', 'dddddddd-0000-4000-8000-0000000000b1', '22222222-2222-4222-8222-222222222222', '11111111-1111-4111-8111-111111111111', 'resource_ref', 'Test live notes', 10, 1000, 'bbbbbbbb-0000-4000-8000-000000000001', 'request'),
  ('dddddddd-0000-4000-8000-000000000002', 'dddddddd-0000-4000-8000-0000000000b1', '22222222-2222-4222-8222-222222222222', '11111111-1111-4111-8111-111111111111', 'resource_ref', 'Test live notes', 10, 1000, 'bbbbbbbb-0000-4000-8000-000000000001', 'declined');
insert into public.sends (id, batch_id, sender_id, recipient_id, kind, title, page_count, size_bytes, snapshot_path, status) values
  ('dddddddd-0000-4000-8000-000000000003', 'dddddddd-0000-4000-8000-0000000000b1', '11111111-1111-4111-8111-111111111111', '22222222-2222-4222-8222-222222222222', 'doc_copy', 'A copy', 2, 500, '22222222-2222-4222-8222-222222222222/dddddddd-0000-4000-8000-000000000003.pdf', 'delivered');

reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select throws_ok($$select 1 from public.sends$$, '42501', null, 'guest cannot read sends (only members receive, FR-SND-08)');
select throws_ok($$select 1 from public.contacts$$, '42501', null, 'guest cannot read contacts');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.sends where id = 'dddddddd-0000-4000-8000-000000000001'), 1, 'recipient sees a request (S17)');
select is((select count(*)::int from public.sends where id = 'dddddddd-0000-4000-8000-000000000002'), 0, 'recipient no longer sees a declined send');
select is((select count(*)::int from public.sends where id = 'dddddddd-0000-4000-8000-000000000003'), 0, 'a sender cannot read their own send rows (AC-SND-04c)');
select throws_ok($$insert into public.sends (batch_id, sender_id, recipient_id, kind, title, page_count, size_bytes, resource_id, status)
                   values ('dddddddd-0000-4000-8000-0000000000b1', '11111111-1111-4111-8111-111111111111', '22222222-2222-4222-8222-222222222222', 'resource_ref', 'x', 1, 1, 'bbbbbbbb-0000-4000-8000-000000000001', 'delivered')$$, '42501', null, 'no direct client sends (only send_file)');
select lives_ok($$insert into public.contacts (owner_id, other_id, state) values ('11111111-1111-4111-8111-111111111111', '33333333-3333-4333-8333-333333333333', 'blocked')$$, 'member blocks a handle (S62)');
select throws_ok($$insert into public.contacts (owner_id, other_id, state) values ('22222222-2222-4222-8222-222222222222', '11111111-1111-4111-8111-111111111111', 'accepted')$$, '42501', null, 'member cannot write another member contacts');
select lives_ok($$insert into public.privacy_settings (profile_id, who_can_send) values ('11111111-1111-4111-8111-111111111111', 'accepted')$$, 'member sets who can send (FR-SND-07)');
select throws_ok($$insert into public.privacy_settings (profile_id, who_can_send) values ('22222222-2222-4222-8222-222222222222', 'none')$$, '42501', null, 'member cannot set another member privacy');

reset role; set local request.jwt.claims to '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.sends where id in ('dddddddd-0000-4000-8000-000000000001', 'dddddddd-0000-4000-8000-000000000002')), 0, 'sender sees no status, so a decline stays silent (AC-SND-04c)');
select is((select count(*)::int from public.sends where id = 'dddddddd-0000-4000-8000-000000000003'), 1, 'recipient B sees the copy A sent');
select is((public.respond_request('dddddddd-0000-4000-8000-000000000001', 'accept')->>'ok')::boolean, false, 'only the recipient can answer a request');
select is((select count(*)::int from public.contacts where owner_id = '11111111-1111-4111-8111-111111111111'), 0, 'other member cannot read A contacts');
select is((select count(*)::int from public.privacy_settings where profile_id = '11111111-1111-4111-8111-111111111111'), 0, 'other member cannot read A privacy');

reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.sends where id = 'dddddddd-0000-4000-8000-000000000001'), 0, 'admin cannot open a send nobody reported (AC-SND-07b)');

reset role; set local request.jwt.claims to '';
insert into public.reports (target, reported_profile_id, send_id, reporter_id, reason) values ('sender', '22222222-2222-4222-8222-222222222222', 'dddddddd-0000-4000-8000-000000000001', '11111111-1111-4111-8111-111111111111', 'spam_or_duplicate');

reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.sends where id = 'dddddddd-0000-4000-8000-000000000001'), 1, 'admin opens the reported send (AC-SND-07b)');
select is((select count(*)::int from public.sends where id = 'dddddddd-0000-4000-8000-000000000003'), 0, 'and no other send of either person (AC-SND-07b)');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select is((public.respond_request('dddddddd-0000-4000-8000-000000000001', 'decline')->>'ok')::boolean, true, 'recipient declines (FR-SND-04)');
select is((select count(*)::int from public.sends where id = 'dddddddd-0000-4000-8000-000000000001'), 0, 'the declined request leaves Requests');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

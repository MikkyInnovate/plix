-- Profiles (the Tag), public_profiles, admin_roles, installs
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: FR-ONB-07, FR-PRF-01/03, AC-ONB-07, AC-PRF-03, AC-SEC-02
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

-- AC-PRF-03: no real name, email or photo stored or exposed.
select hasnt_column('public', 'profiles', 'email', 'profiles has no email');
select hasnt_column('public', 'profiles', 'full_name', 'profiles has no real name');
select hasnt_column('public', 'profiles', 'avatar_url', 'profiles has no photo');
select hasnt_column('public', 'public_profiles', 'trust', 'public_profiles hides trust');
select hasnt_column('public', 'public_profiles', 'send_paused', 'public_profiles hides send_paused');
select throws_ok($$insert into public.profiles (id, handle, emoji, avatar_colour) values ('55555555-5555-4555-8555-555555555555', 'T_MEMBER_A', '📚', 'sky')$$,
                 '23505', null, 'handles are unique ignoring case (AC-ONB-07)');

reset role; set local request.jwt.claims to '{"role":"anon"}'; set local role anon;
select throws_ok($$select 1 from public.profiles$$, '42501', null, 'guest cannot read the profiles table');
select isnt_empty($$select 1 from public.public_profiles where handle = 't_member_a'$$, 'guest reads public Tags');
select throws_ok($$select public.check_handle('abc')$$, '42501', null, 'guest cannot call check_handle');
select throws_ok($$select 1 from public.installs$$, '42501', null, 'guest cannot read installs');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from public.profiles where id = '11111111-1111-4111-8111-111111111111'), 1, 'member reads own profile');
select is((select count(*)::int from public.profiles where id = '22222222-2222-4222-8222-222222222222'), 0, 'member cannot read another profile row');
select lives_ok($$update public.profiles set emoji = '🌍' where id = '11111111-1111-4111-8111-111111111111'$$, 'member edits own Tag');
select throws_ok($$update public.profiles set trust = 'trusted' where id = '11111111-1111-4111-8111-111111111111'$$, '42501', null, 'member cannot raise own trust');
select throws_ok($$update public.profiles set send_paused = false where id = '11111111-1111-4111-8111-111111111111'$$, '42501', null, 'member cannot lift own send pause');
select lives_ok($$update public.profiles set emoji = '💀' where id = '22222222-2222-4222-8222-222222222222'$$, 'updating another profile is a silent no-op');
select throws_ok($$insert into public.profiles (id, handle, emoji, avatar_colour) values ('66666666-6666-4666-8666-666666666666', 'not_mine', '🙂', 'sky')$$,
                 '42501', null, 'member cannot create a profile for another user');
select is((public.check_handle('t_member_b')->>'available')::boolean, false, 'taken handle is flagged (AC-ONB-07)');
select is(jsonb_array_length(public.check_handle('t_member_b')->'suggestions'), 3, 'three alternatives suggested (AC-ONB-07)');
select is(public.is_admin(), false, 'member is not admin');
select is((select count(*)::int from public.admin_roles), 0, 'member cannot list admins');
select throws_ok($$insert into public.admin_roles(profile_id) values ('11111111-1111-4111-8111-111111111111')$$, '42501', null, 'member cannot make themself admin (AC-SEC-02)');
select is((select count(*)::int from public.installs), 0, 'member cannot read installs');

reset role; set local request.jwt.claims to '';
select is((select emoji from public.profiles where id = '22222222-2222-4222-8222-222222222222'), '🌻', 'B profile unchanged by A');

reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select is(public.is_admin(), true, 'admin is admin');
select is((select count(*)::int from public.profiles where id = '22222222-2222-4222-8222-222222222222'), 1, 'admin reads any profile (A01–A03)');
select lives_ok($$select 1 from public.installs$$, 'admin reads installs (A03 opener mix)');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

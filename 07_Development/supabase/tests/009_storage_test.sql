-- Storage buckets: backups, staging, sends, resources, thumbs
-- pgTAP. Run with `supabase test db`. NOT RUN: written 2026-11-06 without a
-- Supabase CLI. Fixtures are made here and rolled back at the end.
-- Roles: guest = anon, member A, other member B, admin M (all fake test IDs).
-- Covers: PRD §6 Security, AC-SEC-01, AC-SND-sec, AC-SND-07b, AC-MOD-05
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

-- UNVERIFIED: direct inserts into storage.objects depend on the storage schema
-- version (columns, triggers). If setup fails, move these to a Deno test that
-- uses the Storage API.
insert into public.sends (id, batch_id, sender_id, recipient_id, kind, title, page_count, size_bytes, snapshot_path, status)
  values ('eeeeeeee-0000-4000-8000-000000000001', 'eeeeeeee-0000-4000-8000-000000000001', '11111111-1111-4111-8111-111111111111', '22222222-2222-4222-8222-222222222222', 'doc_copy', 'A copy', 2, 500, '22222222-2222-4222-8222-222222222222/eeeeeeee-0000-4000-8000-000000000001.pdf', 'delivered');
insert into storage.objects (bucket_id, name) values
  ('backups', '11111111-1111-4111-8111-111111111111/doc-1/doc.pdf'),
  ('sends',   '22222222-2222-4222-8222-222222222222/eeeeeeee-0000-4000-8000-000000000001.pdf'),
  ('resources', 'by-hash/test.pdf');

reset role; set local request.jwt.claims to '{"sub":"11111111-1111-4111-8111-111111111111","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from storage.objects where bucket_id = 'backups' and name like '11111111-1111-4111-8111-111111111111/%'), 1, 'owner reads own backup');
select lives_ok($$insert into storage.objects (bucket_id, name) values ('backups', '11111111-1111-4111-8111-111111111111/doc-2/doc.pdf')$$, 'owner writes into own backup folder');
select throws_ok($$insert into storage.objects (bucket_id, name) values ('backups', '22222222-2222-4222-8222-222222222222/planted.pdf')$$, '42501', null, 'cannot write into another member backup folder');
select lives_ok($$insert into storage.objects (bucket_id, name) values ('staging', '11111111-1111-4111-8111-111111111111/snap.pdf')$$, 'owner stages a snapshot');
select throws_ok($$insert into storage.objects (bucket_id, name) values ('staging', '22222222-2222-4222-8222-222222222222/snap.pdf')$$, '42501', null, 'cannot stage into another folder');
select throws_ok($$insert into storage.objects (bucket_id, name) values ('resources', 'by-hash/fake.pdf')$$, '42501', null, 'clients cannot write published files');
select throws_ok($$insert into storage.objects (bucket_id, name) values ('thumbs', 'fake.webp')$$, '42501', null, 'clients cannot write thumbnails');
select is((select count(*)::int from storage.objects where bucket_id = 'sends'), 0, 'the sender cannot read the copy they sent');
select is((select count(*)::int from storage.objects where bucket_id = 'resources'), 0, 'published PDFs only via signed URL (AC-MOD-05)');

reset role; set local request.jwt.claims to '{"sub":"22222222-2222-4222-8222-222222222222","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from storage.objects where bucket_id = 'backups' and name like '11111111-1111-4111-8111-111111111111/%'), 0, 'other member cannot read A backups, even with the path (AC-SEC-01)');
select is((select count(*)::int from storage.objects where bucket_id = 'sends' and name = '22222222-2222-4222-8222-222222222222/eeeeeeee-0000-4000-8000-000000000001.pdf'), 1, 'recipient reads the copy (S16)');

reset role; set local request.jwt.claims to '{"sub":"99999999-9999-4999-8999-999999999999","role":"authenticated"}'; set local role authenticated;
select is((select count(*)::int from storage.objects where bucket_id = 'backups'), 0, 'admins cannot read private backups');
select is((select count(*)::int from storage.objects where bucket_id = 'sends'), 0, 'admin cannot open an unreported copy (AC-SND-07b)');

reset role; set local request.jwt.claims to '';
select * from finish();
rollback;

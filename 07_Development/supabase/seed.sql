-- =============================================================================
-- Plix · seed.sql · DEMO DATA ONLY. Everything here is made up.
-- Loaded by `supabase db reset` on the LOCAL stack only. Never run on a
-- hosted project. Institutions are fake and say so in their names. Handles
-- @tolu, @ade, @mei, @sam are the approved sample handles (Decision_Log
-- 2026-11-04). The demo profiles have no auth users, so nobody can sign in
-- as them; they exist to fill Explore, the leaderboard and A01–A04 locally.
-- Course codes (MTH 101 …) are the PRD's example data (PRD §13a).
-- NOT RUN.
-- =============================================================================

-- Catalogue ------------------------------------------------------------------
insert into public.subjects (id, name, parent_id) values
  ('10000000-0000-4000-8000-000000000001', 'Science', null),
  ('10000000-0000-4000-8000-000000000002', 'Mathematics', '10000000-0000-4000-8000-000000000001'),
  ('10000000-0000-4000-8000-000000000003', 'Physics', '10000000-0000-4000-8000-000000000001'),
  ('10000000-0000-4000-8000-000000000004', 'Chemistry', '10000000-0000-4000-8000-000000000001'),
  ('10000000-0000-4000-8000-000000000005', 'Biology', '10000000-0000-4000-8000-000000000001'),
  ('10000000-0000-4000-8000-000000000006', 'Computing', null),
  ('10000000-0000-4000-8000-000000000007', 'Computer Science', '10000000-0000-4000-8000-000000000006'),
  ('10000000-0000-4000-8000-000000000008', 'General Studies', null);

insert into public.institutions (id, name, short_name, country, verified) values
  ('20000000-0000-4000-8000-000000000001', 'Demo University (fake)', 'DEMO-U', 'NG', true),
  ('20000000-0000-4000-8000-000000000002', 'Sample Institute of Technology (fake)', 'SIT-FAKE', 'GH', true),
  ('20000000-0000-4000-8000-000000000003', 'Example College (fake)', 'EXC-FAKE', 'KE', true);

insert into public.institution_requests (typed_name, install_id) values
  ('Placeholder Polytechnic (fake)', '40000000-0000-4000-8000-0000000000aa');   -- A04 "Not listed" queue

-- People (Tags) -----------------------------------------------------------------
insert into public.profiles (id, handle, emoji, avatar_colour, university_id, trust, approved_count) values
  ('30000000-0000-4000-8000-000000000001', 'tolu', '📚', 'iris',   '20000000-0000-4000-8000-000000000001', 'trusted', 3),
  ('30000000-0000-4000-8000-000000000002', 'ade',  '🌻', 'butter', '20000000-0000-4000-8000-000000000002', 'trusted', 4),
  ('30000000-0000-4000-8000-000000000003', 'mei',  '🐢', 'aqua',   null,                                   'new',     0),
  ('30000000-0000-4000-8000-000000000004', 'sam',  '🎧', 'teal',   '20000000-0000-4000-8000-000000000003', 'new',     1),
  ('30000000-0000-4000-8000-000000000009', 'demo_admin', '🛠️', 'night', null,                             'new',     0);

insert into public.admin_roles (profile_id) values ('30000000-0000-4000-8000-000000000009');

insert into public.privacy_settings (profile_id, who_can_send) values
  ('30000000-0000-4000-8000-000000000001', 'anyone'),
  ('30000000-0000-4000-8000-000000000003', 'accepted');
insert into public.notification_settings (profile_id) values
  ('30000000-0000-4000-8000-000000000001'), ('30000000-0000-4000-8000-000000000002');

-- Resources, one per status ------------------------------------------------------
insert into public.resources
  (id, publisher_id, type, title, subject_id, course_code_display, institution_id, level, year,
   licence, source_url, status, status_reason, went_live_via, sha256, pdf_path, thumb_path,
   page_count, size_bytes, reviewed_at)
values
  ('50000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', 'past_questions',
   'MTH 101 past questions 2023 (demo)', '10000000-0000-4000-8000-000000000002', 'MTH 101',
   '20000000-0000-4000-8000-000000000001', '100', 2023, null, null, 'live', null, 'review',
   encode(sha256('plix-demo-1'::bytea), 'hex'), 'by-hash/demo-1.pdf', null, 18, 2202009, now() - interval '20 days'),
  ('50000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', 'lecture_notes',
   'PHY 101 week 3 notes (demo)', '10000000-0000-4000-8000-000000000003', 'PHY-101',
   null, '100', null, null, null, 'live', null, 'auto',
   encode(sha256('plix-demo-2'::bytea), 'hex'), 'by-hash/demo-2.pdf', null, 12, 1468006, null),
  ('50000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000003', 'study_materials',
   'CHM 101 formula sheet (demo)', '10000000-0000-4000-8000-000000000004', 'chm101',
   null, null, null, null, null, 'in_review', null, null,
   encode(sha256('plix-demo-3'::bytea), 'hex'), 'by-hash/demo-3.pdf', null, 2, 240000, null),
  ('50000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000004', 'textbook',
   'Open Algebra primer (demo, CC BY)', '10000000-0000-4000-8000-000000000002', null,
   null, null, null, 'open_licence', 'https://example.org/demo-open-algebra', 'in_review', null, null,
   encode(sha256('plix-demo-4'::bytea), 'hex'), 'by-hash/demo-4.pdf', null, 120, 9800000, null),
  ('50000000-0000-4000-8000-000000000005', '30000000-0000-4000-8000-000000000001', 'lecture_notes',
   'GST 101 intro notes (demo)', '10000000-0000-4000-8000-000000000008', 'GST 101',
   null, '100', null, null, null, 'private', null, 'review',
   encode(sha256('plix-demo-5'::bytea), 'hex'), 'by-hash/demo-5.pdf', null, 9, 1100000, now() - interval '30 days'),
  ('50000000-0000-4000-8000-000000000006', '30000000-0000-4000-8000-000000000002', 'other',
   'BIO 101 diagrams (demo)', '10000000-0000-4000-8000-000000000005', 'BIO 101',
   null, null, null, null, null, 'needs_fix', 'Pages 4 and 5 are hard to read. Rescan them and publish again.', null,
   encode(sha256('plix-demo-6'::bytea), 'hex'), 'by-hash/demo-6.pdf', null, 6, 700000, now() - interval '1 day');

insert into public.resource_versions (resource_id, sha256, pdf_path, page_count, size_bytes)
select id, sha256, pdf_path, page_count, size_bytes from public.resources;

insert into public.share_links (slug, resource_id) values
  ('mth-101-past-questions-2023-demo-a1b2c3', '50000000-0000-4000-8000-000000000001'),
  ('phy-101-week-3-notes-demo-d4e5f6',        '50000000-0000-4000-8000-000000000002'),
  ('gst-101-intro-notes-demo-0a0b0c',         '50000000-0000-4000-8000-000000000005');

-- Opens: MTH 101 has 5 distinct counted openers, so it earned its point (FR-LDB-02).
insert into public.installs (install_id, first_seen) values
  ('40000000-0000-4000-8000-000000000001', now() - interval '40 days'),
  ('40000000-0000-4000-8000-000000000002', now() - interval '35 days'),
  ('40000000-0000-4000-8000-000000000003', now() - interval '30 days');
insert into public.resource_opens (resource_id, opener_key, profile_id, install_id, counted) values
  ('50000000-0000-4000-8000-000000000001', 'm:30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000002', null, true),
  ('50000000-0000-4000-8000-000000000001', 'm:30000000-0000-4000-8000-000000000003', '30000000-0000-4000-8000-000000000003', null, true),
  ('50000000-0000-4000-8000-000000000001', 'i:40000000-0000-4000-8000-000000000001', null, '40000000-0000-4000-8000-000000000001', true),
  ('50000000-0000-4000-8000-000000000001', 'i:40000000-0000-4000-8000-000000000002', null, '40000000-0000-4000-8000-000000000002', true),
  ('50000000-0000-4000-8000-000000000001', 'i:40000000-0000-4000-8000-000000000003', null, '40000000-0000-4000-8000-000000000003', true),
  ('50000000-0000-4000-8000-000000000002', 'm:30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000001', null, true);
update public.resources set distinct_openers = 5, download_count = 7, qualified_at = now() - interval '10 days'
 where id = '50000000-0000-4000-8000-000000000001';
update public.resources set distinct_openers = 1, download_count = 1
 where id = '50000000-0000-4000-8000-000000000002';

insert into public.helped_pairs (publisher_id, opener_key)
select r.publisher_id, o.opener_key from public.resource_opens o join public.resources r on r.id = o.resource_id
 where o.counted on conflict do nothing;
-- Totals follow the pairs (the guard trigger only allows increases).
update public.earned_totals t set helped_total = t.helped_total + x.n
  from (select publisher_id, count(*)::int n from public.helped_pairs group by publisher_id) x
 where x.publisher_id = t.profile_id;

insert into public.points_ledger (profile_id, resource_id, delta, reason, idempotency_key, created_by) values
  ('30000000-0000-4000-8000-000000000001', '50000000-0000-4000-8000-000000000001', 1, 'qualified',
   'qualified:50000000-0000-4000-8000-000000000001', 'system');

-- A pending send request and a delivered reference (FR-SND-03/04).
insert into public.sends (id, batch_id, sender_id, recipient_id, kind, title, page_count, size_bytes, resource_id, note, status) values
  ('60000000-0000-4000-8000-000000000001', '61000000-0000-4000-8000-000000000001',
   '30000000-0000-4000-8000-000000000004', '30000000-0000-4000-8000-000000000001', 'resource_ref',
   'MTH 101 past questions 2023 (demo)', 18, 2202009, '50000000-0000-4000-8000-000000000001', 'Demo note: for Friday', 'request');
insert into public.sends (id, batch_id, sender_id, recipient_id, kind, title, page_count, size_bytes, snapshot_path, note, status) values
  ('60000000-0000-4000-8000-000000000002', '61000000-0000-4000-8000-000000000002',
   '30000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000001', 'doc_copy',
   'My CSC 101 notes (demo)', 4, 480000,
   '30000000-0000-4000-8000-000000000001/60000000-0000-4000-8000-000000000002.pdf', null, 'delivered');
insert into public.contacts (owner_id, other_id, state) values
  ('30000000-0000-4000-8000-000000000001', '30000000-0000-4000-8000-000000000002', 'accepted');

-- Moderation queue content for A02.
insert into public.reports (target, resource_id, reporter_id, reason, note) values
  ('resource', '50000000-0000-4000-8000-000000000002', '30000000-0000-4000-8000-000000000003', 'unreadable', 'Demo report');
insert into public.takedown_requests (resource_ref, resource_id, requester_name, email, requester_role, statement, declaration) values
  ('https://useplix.app/r/phy-101-week-3-notes-demo-d4e5f6', '50000000-0000-4000-8000-000000000002',
   'Demo Rights Holder', 'rights@example.com', 'Publisher (demo)', 'Demo statement: this is a fake request for local testing.', true);

select public.svc_refresh_leaderboard();

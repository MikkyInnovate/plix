-- =============================================================================
-- Plix · migration 0500 · Storage buckets and storage.objects policies.
-- PRD §6 Security: "Row Level Security on every table and bucket. Private
-- files are readable only by their owner." AC-SEC-01: member B can't read
-- member A's private pages, even with the storage path.
-- NOT RUN. TF §8 flagged Storage RLS as unverified: test in spike S8.
-- =============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  -- Members' private backups: backups/{uid}/{doc_id}/doc.pdf, pages/{page_id}.jpg, thumbs/{page_id}.webp.
  -- 80 MB ASSUMED: a 300-page document at ≤ 250 KB a page (FR-DOC-05) is ~75 MB.
  ('backups',   'backups',   false, 83886080, array['application/pdf', 'image/jpeg', 'image/webp']),
  -- Client uploads a publish or send snapshot here first: staging/{uid}/{uuid}.pdf (+ .webp thumbnail).
  ('staging',   'staging',   false, 52428800, array['application/pdf', 'image/webp', 'image/jpeg']),
  -- Published snapshots, by hash: resources/by-hash/{sha256}.pdf. Private bucket:
  -- downloads use short-lived signed URLs from record_open, so a hidden or
  -- removed resource stops downloading at once (AC-MOD-05 "new downloads").
  ('resources', 'resources', false, 52428800, array['application/pdf']),
  -- Public thumbnails for Explore rows and the W01 preview (FR-SHR-02). ≤ 50 KB (PRD §6 Data).
  ('thumbs',    'thumbs',    true,  51200,    array['image/webp', 'image/jpeg']),
  -- Snapshot copies sent to a handle: sends/{recipient_uid}/{send_id}.pdf (FR-SND-02).
  ('sends',     'sends',     false, 52428800, array['application/pdf'])
on conflict (id) do nothing;

-- backups: owner-only, by the first folder of the path.
create policy backups_select_own on storage.objects for select to authenticated
  using (bucket_id = 'backups' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy backups_insert_own on storage.objects for insert to authenticated
  with check (bucket_id = 'backups' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy backups_update_own on storage.objects for update to authenticated
  using (bucket_id = 'backups' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'backups' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy backups_delete_own on storage.objects for delete to authenticated
  using (bucket_id = 'backups' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- staging: owner writes and reads their own uploads; Edge Functions move them on.
create policy staging_insert_own on storage.objects for insert to authenticated
  with check (bucket_id = 'staging' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy staging_select_own on storage.objects for select to authenticated
  using (bucket_id = 'staging' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy staging_delete_own on storage.objects for delete to authenticated
  using (bucket_id = 'staging' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- sends: only the recipient reads the copy, while it's a request (S17 first-page
-- preview) or delivered/saved (S16). AC-SND-sec. Writes: Edge Functions only.
create policy sends_select_recipient on storage.objects for select to authenticated
  using (bucket_id = 'sends' and exists (
    select 1 from public.sends s
     where s.snapshot_path = name
       and s.recipient_id = (select auth.uid())
       and s.status in ('request', 'delivered', 'saved')));
-- AC-SND-07b: an admin opens the reported copy and nothing else.
create policy sends_select_admin_reported on storage.objects for select to authenticated
  using (bucket_id = 'sends' and (select public.is_admin()) and exists (
    select 1 from public.sends s join public.reports r on r.send_id = s.id and r.target = 'sender'
     where s.snapshot_path = name));

-- resources and thumbs: no client policies at all. Writes are service-role
-- only; thumbs is a public bucket (read by URL), resources is read by signed URL.

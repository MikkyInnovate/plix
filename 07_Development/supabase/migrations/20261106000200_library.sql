-- =============================================================================
-- Plix · migration 0200 · the personal Library: folders, documents, pages,
-- saves, consents. NOT RUN (see 0100 header).
--
-- LOCAL-FIRST. The source of truth for a person's notebook is the phone:
-- drift (SQLite) tables `documents`, `pages`, `folders`, `append_ops`,
-- `upload_queue`, plus PDFs and page JPEGs in app-private storage
-- (PRD §10 "On the device"; FR-DOC-06; TF §10).
--   * Guests: everything stays on the device. Nothing in these tables.
--   * Members: these tables are the BACKUP / SYNC copy (PRD §10 "documents
--     (private, synced copy)"; FR-DOC-06 background backup, Wi-Fi-only option).
-- IDs are generated on the device (UUID v4) and kept on the server, so the
-- local row, the server row and any later Clastro sync share one stable ID
-- (FR-CLA-04 "stable IDs for documents, pages and resources").
-- Owner-only, everywhere: private pages are never readable by anyone else,
-- admins included (PRD §6 Security; AC-SEC-01).
-- What stays device-only, never synced: append_ops (AC-REL-01 recovery log),
-- the upload queue ("Waiting to publish", AC-PUB-10), the chosen app icon
-- (PRD §10 "a device setting"), Text-mode default, the onboarding answers
-- (FR-ONB-05, OPEN Q2), guest Saved and Downloads (FR-EXP-05/06).
-- =============================================================================

create table public.folders (
  id          uuid primary key,                                  -- device-generated
  owner_id    uuid not null references public.profiles(id) on delete cascade,
  name        text not null check (char_length(name) between 1 and 80),  -- 80 ASSUMED
  -- One level only (FR-DOC-08): no parent_id, by design.
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  deleted_at  timestamptz                                        -- sync tombstone. ASSUMED sync model
);
create index folders_owner on public.folders(owner_id);
create trigger folders_updated_at before update on public.folders
  for each row execute function public.tg_set_updated_at();

create table public.documents (
  id            uuid primary key,                                -- device-generated
  owner_id      uuid not null references public.profiles(id) on delete cascade,
  folder_id     uuid references public.folders(id) on delete set null,
  subject_id    uuid references public.subjects(id) on delete set null,   -- FR-DOC-08 optional subject tag
  title         text not null check (char_length(title) between 1 and 140), -- 140 ASSUMED
  source        public.doc_source not null,                      -- PRD §10
  page_count    integer not null default 0 check (page_count between 0 and 300), -- PRD §6 Limits: 300 pages
  size_bytes    bigint not null default 0 check (size_bytes >= 0),
  pdf_path      text,                                            -- backups/{owner}/{doc}/doc.pdf
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  deleted_at    timestamptz
);
create index documents_owner on public.documents(owner_id);
create trigger documents_updated_at before update on public.documents
  for each row execute function public.tg_set_updated_at();

create table public.pages (
  id            uuid primary key,                                -- device-generated
  document_id   uuid not null references public.documents(id) on delete cascade,
  owner_id      uuid not null references public.profiles(id) on delete cascade, -- denormalised so RLS needs no join (TF §8 "index columns used in policies")
  position      integer not null check (position between 1 and 300),
  storage_path  text,                                            -- source JPEG kept until backup (FR-DOC-03 v0.6)
  size_bytes    bigint not null default 0 check (size_bytes >= 0),
  source        public.doc_source not null,                      -- ASSUMED column: counts towards Chill (pages from the scanner, FR-PRF-06)
  added_in_op   uuid,                                            -- the append operation (TF §10, Undo AC-DOC-07)
  created_at    timestamptz not null default now(),
  constraint pages_position_unique unique (document_id, position) deferrable initially deferred -- S13 reorder swaps positions
);
create index pages_owner on public.pages(owner_id);

alter table public.folders   enable row level security;
alter table public.documents enable row level security;
alter table public.pages     enable row level security;

-- Owner-only CRUD. One policy per operation (TF §8).
create policy folders_select_own on public.folders for select to authenticated using (owner_id = (select auth.uid()));
create policy folders_insert_own on public.folders for insert to authenticated with check (owner_id = (select auth.uid()));
create policy folders_update_own on public.folders for update to authenticated using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy folders_delete_own on public.folders for delete to authenticated using (owner_id = (select auth.uid()));

create policy documents_select_own on public.documents for select to authenticated using (owner_id = (select auth.uid()));
create policy documents_insert_own on public.documents for insert to authenticated with check (owner_id = (select auth.uid()));
create policy documents_update_own on public.documents for update to authenticated using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy documents_delete_own on public.documents for delete to authenticated using (owner_id = (select auth.uid()));

-- A page can only be attached to a document the caller owns.
create policy pages_select_own on public.pages for select to authenticated using (owner_id = (select auth.uid()));
create policy pages_insert_own on public.pages for insert to authenticated
  with check (owner_id = (select auth.uid())
              and exists (select 1 from public.documents d where d.id = document_id and d.owner_id = (select auth.uid())));
create policy pages_update_own on public.pages for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy pages_delete_own on public.pages for delete to authenticated using (owner_id = (select auth.uid()));

-- Saved, for members (FR-EXP-06 "members save across devices"). Guests save on
-- the device only, so PRD §10 `owner_key` becomes a member id here (ASSUMED).
-- resource_id FK is added in 0300 once resources exists.
create table public.saves (
  owner_id     uuid not null references public.profiles(id) on delete cascade,
  resource_id  uuid not null,
  created_at   timestamptz not null default now(),
  primary key (owner_id, resource_id)
);
alter table public.saves enable row level security;
create policy saves_select_own on public.saves for select to authenticated using (owner_id = (select auth.uid()));
create policy saves_insert_own on public.saves for insert to authenticated with check (owner_id = (select auth.uid()));
create policy saves_delete_own on public.saves for delete to authenticated using (owner_id = (select auth.uid()));

-- Consent model, prepared now for the Later Clastro sync (FR-CLA-04 "a consent
-- model in the data"; FR-CLA-02 "nothing private moves without explicit
-- consent"). Unused by the MVP client. Server-written when the feature lands.
create table public.consents (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  purpose     text not null check (purpose in ('clastro_sync')),
  scope       jsonb not null default '{}'::jsonb,   -- FR-CLA-02: all documents / chosen folders / Saved
  granted_at  timestamptz not null default now(),
  revoked_at  timestamptz                           -- FR-CLA-01 "revoked at any time"
);
alter table public.consents enable row level security;
create policy consents_select_own on public.consents for select to authenticated using (profile_id = (select auth.uid()));

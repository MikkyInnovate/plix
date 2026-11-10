-- =============================================================================
-- Plix · migration 0400 · send to a handle (sends, contacts, privacy) and
-- trust & moderation (reports, takedowns, the admin audit trail).
-- NOT RUN (see 0100 header).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Sends (FR-SND-01..09, PRD §10). One row per recipient. `batch_id` groups the
-- rows created by one tap on [Send] in S42.
-- Only send_file / unsend / the RPCs below write here.
-- -----------------------------------------------------------------------------
create table public.sends (
  id              uuid primary key default gen_random_uuid(),
  batch_id        uuid not null,
  sender_id       uuid not null references public.profiles(id) on delete cascade,
  recipient_id    uuid not null references public.profiles(id) on delete cascade, -- FR-SND-08 "only members can receive"
  kind            public.send_kind not null,
  title           text not null check (char_length(title) between 1 and 140),     -- S17 preview: title
  page_count      integer not null check (page_count between 1 and 300),          -- S17 preview: pages
  size_bytes      bigint not null check (size_bytes between 1 and 52428800),      -- FR-SND-08 "same file-size limits as uploads"
  snapshot_path   text,                                                            -- doc_copy only: sends/{recipient}/{id}.pdf
  resource_id     uuid references public.resources(id) on delete set null,        -- resource_ref only (FR-SND-03)
  note            text check (char_length(note) <= 140),                          -- FR-SND-01 "140 characters max"
  status          public.send_status not null,
  created_at      timestamptz not null default now(),
  opened_at       timestamptz,
  responded_at    timestamptz,
  saved_at        timestamptz,
  constraint not_to_self check (sender_id <> recipient_id),
  -- FR-SND-02: a private document travels as a snapshot copy, never a link.
  -- FR-SND-03: a public resource travels as a reference, never a copy.
  constraint kind_shape check (
    (kind = 'doc_copy' and snapshot_path is not null and resource_id is null) or
    (kind = 'resource_ref' and snapshot_path is null))
);
create index sends_recipient on public.sends(recipient_id, created_at desc);
create index sends_sender_day on public.sends(sender_id, created_at);
create index sends_batch on public.sends(batch_id);

alter table public.sends enable row level security;
-- AC-SND-sec: nobody reads a send addressed to someone else.
-- The recipient sees requests and delivered/saved items (S16, S17). Declined
-- and unsent rows disappear for them.
create policy sends_read_recipient on public.sends for select to authenticated
  using (recipient_id = (select auth.uid()) and status in ('request', 'delivered', 'saved'));
-- No sender policy on purpose. AC-SND-04c: when a request is declined the
-- sender gets "no push, no status and no message". A sender-visible row would
-- leak `status = declined`. The MVP has no "Sent" list (S43 is a toast);
-- send_file returns the IDs that Unsend needs.
-- Admin access to a reported send is attached after `reports` exists (end of file).

-- Contacts: accepted senders and blocks (FR-SND-04/07, PRD §10).
create table public.contacts (
  owner_id    uuid not null references public.profiles(id) on delete cascade,
  other_id    uuid not null references public.profiles(id) on delete cascade,
  state       public.contact_state not null,
  created_at  timestamptz not null default now(),
  primary key (owner_id, other_id),
  check (owner_id <> other_id)
);
alter table public.contacts enable row level security;
-- The owner manages their own list (S62 blocked handles; unblock = delete).
-- Writing `accepted` directly only changes the owner's own inbox, so it's safe.
create policy contacts_select_own on public.contacts for select to authenticated using (owner_id = (select auth.uid()));
create policy contacts_insert_own on public.contacts for insert to authenticated with check (owner_id = (select auth.uid()));
create policy contacts_update_own on public.contacts for update to authenticated using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy contacts_delete_own on public.contacts for delete to authenticated using (owner_id = (select auth.uid()));

create table public.privacy_settings (                               -- PRD §10, FR-SND-07
  profile_id    uuid primary key references public.profiles(id) on delete cascade,
  who_can_send  public.who_can_send not null default 'anyone',        -- "Anyone (… the default)"
  updated_at    timestamptz not null default now()
);
create trigger privacy_settings_updated_at before update on public.privacy_settings
  for each row execute function public.tg_set_updated_at();
alter table public.privacy_settings enable row level security;
create policy privacy_select_own on public.privacy_settings for select to authenticated using (profile_id = (select auth.uid()));
create policy privacy_insert_own on public.privacy_settings for insert to authenticated with check (profile_id = (select auth.uid()));
create policy privacy_update_own on public.privacy_settings for update to authenticated using (profile_id = (select auth.uid())) with check (profile_id = (select auth.uid()));

-- -----------------------------------------------------------------------------
-- Reports (FR-MOD-02/03, FR-SND-07, PRD §10 v0.6). Written by report_resource
-- only, so the "3 distinct members auto-hide" rule runs atomically.
-- -----------------------------------------------------------------------------
create table public.reports (
  id                   uuid primary key default gen_random_uuid(),
  target               public.report_target not null,
  resource_id          uuid references public.resources(id) on delete cascade,
  reported_profile_id  uuid references public.profiles(id) on delete cascade,
  send_id              uuid references public.sends(id) on delete set null,
  reporter_id          uuid not null references public.profiles(id) on delete cascade, -- members only (FR-ONB-06)
  reason               public.report_reason not null,      -- sender reports reuse the list: ASSUMED (OPEN Q9)
  note                 text check (char_length(note) <= 500), -- 500 ASSUMED
  status               public.report_status not null default 'open',
  created_at           timestamptz not null default now(),
  resolved_at          timestamptz,
  resolved_by          uuid references public.profiles(id),
  constraint report_shape check (
    (target = 'resource' and resource_id is not null) or
    (target = 'sender' and reported_profile_id is not null))
  -- send_id is required at insert (svc_file_report, AC-SND-07b "with that send
  -- attached") but may become null later if the send row is deleted.
);
-- FR-MOD-03 "3 reports from distinct members": one report per member per resource.
create unique index reports_one_per_member on public.reports(resource_id, reporter_id) where target = 'resource';
create index reports_open_resource on public.reports(resource_id) where status = 'open';
create index reports_open_people on public.reports(reported_profile_id) where target = 'sender' and status = 'open';
alter table public.reports enable row level security;
create policy reports_read_own on public.reports for select to authenticated using (reporter_id = (select auth.uid()));
create policy reports_read_admin on public.reports for select to authenticated using ((select public.is_admin()));

-- Takedown requests from rights holders via W02 (FR-MOD-05, PRD §10).
-- "Hidden within 48 hours of a valid request"; A02 shows the timer (AC-MOD-05).
-- Lifecycle per Decision_Log 2026-11-06 (takedown): see enum takedown_status in 0100.
create table public.takedown_requests (
  id              uuid primary key default gen_random_uuid(),
  resource_ref    text not null check (char_length(resource_ref) <= 500),  -- the link as typed (W02 "link")
  resource_id     uuid references public.resources(id) on delete set null, -- resolved from /r/<slug> when possible
  requester_name  text not null check (char_length(requester_name) between 1 and 160), -- W02 "Name"
  email           text not null check (email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),          -- W02 "Email". Admin-only, never public
  requester_role  text not null check (char_length(requester_role) <= 120),            -- W02 "role"
  statement       text not null check (char_length(statement) between 10 and 5000),
  declaration     boolean not null check (declaration),                                -- W02 "declaration" must be ticked
  status          public.takedown_status not null default 'open',
  prior_status    public.resource_status,    -- the resource's status before it was hidden, restored on dismiss
  hidden_at       timestamptz,               -- when the valid request was acted on (should be ≤ due_at)
  created_at      timestamptz not null default now(),
  -- The 48 h timer. A plain column with a default (timestamptz + interval is
  -- STABLE, so it can't be a generated column). Never updated after insert.
  due_at          timestamptz not null default (now() + interval '48 hours'),
  resolved_at     timestamptz,
  resolved_by     uuid references public.profiles(id)
);
create index takedowns_open_due on public.takedown_requests(due_at) where status = 'open';
create index takedowns_resource on public.takedown_requests(resource_id) where status = 'hidden';
alter table public.takedown_requests enable row level security;
create policy takedowns_admin on public.takedown_requests for select to authenticated using ((select public.is_admin()));

-- Every admin action, for the audit trail (PRD §6 Copyright; FR-LDB-03
-- "admins can audit and reverse"). ASSUMED table.
create table public.moderation_actions (
  id           bigint generated always as identity primary key,
  admin_id     uuid not null references public.profiles(id),
  action       text not null,
  resource_id  uuid references public.resources(id) on delete set null,
  profile_id   uuid references public.profiles(id) on delete set null,
  report_id    uuid references public.reports(id) on delete set null,
  takedown_id  uuid references public.takedown_requests(id) on delete set null,
  reason       text,
  created_at   timestamptz not null default now()
);
alter table public.moderation_actions enable row level security;
create policy modactions_admin on public.moderation_actions for select to authenticated using ((select public.is_admin()));

-- AC-SND-07b: the admin can open only the copy that was reported, and no
-- other private file of either person.
create policy sends_read_admin_reported on public.sends for select to authenticated
  using ((select public.is_admin())
         and exists (select 1 from public.reports rp where rp.send_id = sends.id and rp.target = 'sender'));

-- =============================================================================
-- Plix · migration 0300 · notifications plumbing + the community library:
-- resources (publications) and their statuses, snapshots, share links,
-- opens, the points ledger, earned totals (app icons), moments,
-- public profiles and the leaderboard. NOT RUN (see 0100 header).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Notifications (FR-NOT-01..04). Members only: guests have no push token
-- (ARCH §2.3 Push "None (guests have no push token)").
-- -----------------------------------------------------------------------------
create table public.devices (                                     -- PRD §10 v0.6
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  install_id  uuid,
  fcm_token   text not null unique,
  platform    text not null default 'android' check (platform in ('android')), -- PRD §6: Android only
  updated_at  timestamptz not null default now()
);
create index devices_profile on public.devices(profile_id);
alter table public.devices enable row level security;
-- TF §7: store the token on a row owned by auth.uid(); delete on sign-out.
create policy devices_select_own on public.devices for select to authenticated using (profile_id = (select auth.uid()));
create policy devices_insert_own on public.devices for insert to authenticated with check (profile_id = (select auth.uid()));
create policy devices_update_own on public.devices for update to authenticated using (profile_id = (select auth.uid())) with check (profile_id = (select auth.uid()));
create policy devices_delete_own on public.devices for delete to authenticated using (profile_id = (select auth.uid()));

create table public.notification_settings (                       -- PRD §10 v0.6, FR-NOT-03: one switch per FR-NOT-02 type
  profile_id     uuid primary key references public.profiles(id) on delete cascade,
  send_received  boolean not null default true,   -- "@tolu sent you a file" (FR-SND-06)
  send_request   boolean not null default true,   -- "@tolu wants to send you a file"
  status_change  boolean not null default true,   -- live / needs a fix / removed (FR-PUB-08)
  helped         boolean not null default true,   -- tier 3 (FR-LDB-07)
  top10          boolean not null default true,   -- tier 4 (FR-LDB-07)
  icon_earned    boolean not null default true,   -- FR-PRF-06
  -- FR-NOT-03: "All are on once permission is granted (PM default, reversible)".
  updated_at     timestamptz not null default now()
);
create trigger notification_settings_updated_at before update on public.notification_settings
  for each row execute function public.tg_set_updated_at();
alter table public.notification_settings enable row level security;
create policy notif_select_own on public.notification_settings for select to authenticated using (profile_id = (select auth.uid()));
create policy notif_insert_own on public.notification_settings for insert to authenticated with check (profile_id = (select auth.uid()));
create policy notif_update_own on public.notification_settings for update to authenticated using (profile_id = (select auth.uid())) with check (profile_id = (select auth.uid()));

-- Outbox for pushes. ASSUMED table (not in PRD §10): needed for FR-NOT-04
-- "at most one push per hour per person, the rest batched". The `notify` Edge
-- Function drains it. Server-only: no client policies.
create table public.push_outbox (
  id          bigint generated always as identity primary key,
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  kind        public.push_kind not null,
  data        jsonb not null default '{}'::jsonb,   -- copy is rendered by `notify` from voice-and-tone §4.13
  created_at  timestamptz not null default now(),
  sent_at     timestamptz,
  batch_id    uuid
);
create index push_outbox_pending on public.push_outbox(profile_id, created_at) where sent_at is null;
alter table public.push_outbox enable row level security;

-- Queue a push, honouring the per-type switch. The in-app badge, dot or
-- moment is written separately and never depends on this (FR-NOT-03).
create or replace function public.svc_enqueue_push(p_profile uuid, p_kind public.push_kind, p_data jsonb)
returns void language plpgsql security definer set search_path = '' as $$
declare v_on boolean;
begin
  select case p_kind
           when 'send_received' then s.send_received
           when 'send_request'  then s.send_request
           when 'status_change' then s.status_change
           when 'helped'        then s.helped
           when 'top10'         then s.top10
           when 'icon_earned'   then s.icon_earned
         end
    into v_on
    from public.notification_settings s where s.profile_id = p_profile;
  -- No settings row = permission never granted (FR-NOT-01 asks after S06), so nothing to send.
  if coalesce(v_on, false) then
    insert into public.push_outbox(profile_id, kind, data) values (p_profile, p_kind, coalesce(p_data, '{}'::jsonb));
  end if;
end $$;

-- -----------------------------------------------------------------------------
-- Resources: a published snapshot (FR-PUB-06), PRD §10.
-- No client writes at all: publish_resource, moderate and the RPCs below
-- are the only writers (PRD §6 Security "server-side checks on roles").
-- -----------------------------------------------------------------------------
create table public.resources (
  id                   uuid primary key default gen_random_uuid(),   -- stable ID (FR-CLA-04); kept on republish (AC-PUB-01b)
  publisher_id         uuid not null references public.profiles(id), -- tombstone profile if the account is deleted (FR-ONB-09)
  source_document_id   uuid,          -- the private document it came from. No FK: guests' docs and un-backed-up docs aren't on the server
  type                 public.resource_type not null,
  title                text not null check (char_length(title) between 1 and 140),  -- FR-PUB-03 required. 140 ASSUMED
  subject_id           uuid not null references public.subjects(id),                -- FR-PUB-03 required
  course_code_display  text check (char_length(course_code_display) <= 24),         -- shown as typed (FS key specs)
  course_code_norm     text generated always as (public.normalise_course_code(course_code_display)) stored, -- AC-EXP-02
  institution_id       uuid references public.institutions(id),
  level                text check (char_length(level) <= 24),       -- FR-PUB-03 optional. Free text ASSUMED (e.g. "100")
  year                 smallint check (year between 1950 and 2100), -- FR-PUB-03 optional
  licence              public.licence_kind,                         -- FR-PUB-04
  source_url           text check (source_url is null or source_url ~ '^https?://'),
  status               public.resource_status not null,
  status_reason        text,                                        -- FR-PUB-08 "See why" (specific reason)
  went_live_via        text check (went_live_via in ('review', 'auto')), -- FR-LDB-02 "passed review (or was auto-live…)"
  sha256               text not null unique check (sha256 ~ '^[0-9a-f]{64}$'), -- FR-PUB-07 exact-hash duplicate block
  pdf_path             text not null,                               -- resources bucket (private; signed URLs)
  thumb_path           text,                                        -- thumbs bucket (public). ≤ 50 KB (PRD §6 Data)
  page_count           integer not null check (page_count between 1 and 300), -- PRD §6 Limits
  size_bytes           bigint not null check (size_bytes between 1 and 52428800), -- 50 MB (PRD §6 Limits). MiB vs MB: ASSUMED MiB
  download_count       integer not null default 0,                  -- FR-EXP-04 "downloads"
  distinct_openers     integer not null default 0,                  -- FR-LDB-02, counted opens only
  qualified_at         timestamptz,                                 -- when it earned its point
  -- A valid takedown pauses the point while the resource is hidden; dismissing
  -- restores it, upholding reverses it (Decision_Log 2026-11-06, takedown).
  -- Paused points are left out of the leaderboard; no ledger row is written.
  point_paused         boolean not null default false,
  first_live_at        timestamptz,                                 -- "gone live at least once" (FR-PRF-06 published total)
  published_at         timestamptz not null default now(),
  reviewed_at          timestamptz,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  search               tsvector generated always as (
                         to_tsvector('simple', coalesce(title, '') || ' ' || coalesce(course_code_display, '') || ' ' || coalesce(public.normalise_course_code(course_code_display), ''))
                       ) stored,
  -- FR-PUB-03 / AC-PUB-03: past questions need a course code and a university.
  constraint pq_needs_code_and_uni check (type <> 'past_questions' or (course_code_display is not null and institution_id is not null)),
  -- FR-PUB-04 / AC-PUB-04: textbooks need a licence; open licences need a source link.
  constraint textbook_needs_licence check (type <> 'textbook' or licence is not null),
  constraint open_licence_needs_source check (licence is distinct from 'open_licence' or source_url is not null),
  -- FR-PUB-08: Removed always carries a reason; so does Needs a fix.
  constraint removed_has_reason check (status not in ('removed', 'needs_fix') or status_reason is not null)
);
create index resources_live_recent on public.resources(published_at desc) where status = 'live';
create index resources_code on public.resources(course_code_norm) where status = 'live';
create index resources_subject on public.resources(subject_id) where status = 'live';
create index resources_publisher on public.resources(publisher_id);
create index resources_search on public.resources using gin (search);
create index resources_title_trgm on public.resources using gin (title extensions.gin_trgm_ops);
create trigger resources_updated_at before update on public.resources
  for each row execute function public.tg_set_updated_at();

alter table public.resources enable row level security;
-- Everyone (no account) reads live resources (FR-EXP-05, AC-ONB-01). Hidden,
-- removed and private are absent from Explore and search (AC-PUB-01, AC-MOD-05).
create policy resources_read_live on public.resources for select to anon, authenticated using (status = 'live');
-- The publisher sees their own in every status (S60 My publications, FR-PUB-08).
create policy resources_read_own on public.resources for select to authenticated using (publisher_id = (select auth.uid()));
create policy resources_read_admin on public.resources for select to authenticated using ((select public.is_admin()));

alter table public.saves add constraint saves_resource_fk
  foreign key (resource_id) references public.resources(id) on delete cascade;

-- Snapshot history: §6 Copyright "an audit trail for every publication";
-- FR-PUB-06 "Update published version creates a new snapshot". ASSUMED table.
create table public.resource_versions (
  id           uuid primary key default gen_random_uuid(),
  resource_id  uuid not null references public.resources(id) on delete cascade,
  sha256       text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  pdf_path     text not null,
  page_count   integer not null,
  size_bytes   bigint not null,
  created_at   timestamptz not null default now()
);
create index resource_versions_resource on public.resource_versions(resource_id);
create index resource_versions_sha on public.resource_versions(sha256);
alter table public.resource_versions enable row level security;
create policy versions_read_own on public.resource_versions for select to authenticated
  using (exists (select 1 from public.resources r where r.id = resource_id and r.publisher_id = (select auth.uid())));
create policy versions_read_admin on public.resource_versions for select to authenticated using ((select public.is_admin()));

-- Share links (FR-SHR-01, PRD §10). One slug per resource, kept on republish
-- (AC-PUB-01b). Not directly readable: W01 calls public.share_page(slug).
create table public.share_links (
  slug         text primary key check (slug ~ '^[a-z0-9][a-z0-9\-]{2,63}$'),
  resource_id  uuid not null unique references public.resources(id) on delete cascade,
  visits       integer not null default 0,
  installs     integer not null default 0,
  created_at   timestamptz not null default now()
);
alter table public.share_links enable row level security;
create policy share_links_read_own on public.share_links for select to authenticated
  using (exists (select 1 from public.resources r where r.id = resource_id and r.publisher_id = (select auth.uid())));

-- -----------------------------------------------------------------------------
-- Opens and distinct openers (FR-LDB-02, FR-LDB-04, PRD §10 resource_opens).
-- Written only by record_open (service role). Admin read for A03.
-- -----------------------------------------------------------------------------
create table public.resource_opens (
  resource_id      uuid not null references public.resources(id) on delete cascade,
  opener_key       text not null check (opener_key ~ '^(m|i):[0-9a-f\-]{36}$'), -- "m:<member id>" or "i:<install id>" (FR-LDB-04)
  profile_id       uuid,
  install_id       uuid,
  first_opened_at  timestamptz not null default now(),
  counted          boolean not null,                -- false = excluded (self-open, farm check)
  excluded_reason  text,
  primary key (resource_id, opener_key)             -- AC-LDB-02: the same opener counts once
);
create index resource_opens_install on public.resource_opens(install_id) where install_id is not null;
alter table public.resource_opens enable row level security;
create policy opens_admin_read on public.resource_opens for select to authenticated using ((select public.is_admin()));

-- Lifetime distinct openers per publisher, across all their resources.
-- AC-PRF-01: "Helped N students" = lifetime distinct openers. Kept apart from
-- resource_opens so deleting or making a resource private never lowers it
-- (FR-PRF-06 "never goes down"). ASSUMED table.
create table public.helped_pairs (
  publisher_id      uuid not null references public.profiles(id) on delete cascade,
  opener_key        text not null,
  first_counted_at  timestamptz not null default now(),
  primary key (publisher_id, opener_key)
);
alter table public.helped_pairs enable row level security;   -- server-only

-- -----------------------------------------------------------------------------
-- Points ledger (FR-LDB-02/03, PRD §10). Append-only. No client may write it
-- (AC-LDB-sec, TF §8): no insert/update/delete policy and no grant.
-- -----------------------------------------------------------------------------
create table public.points_ledger (
  id               bigint generated always as identity primary key,
  profile_id       uuid not null references public.profiles(id),
  resource_id      uuid not null references public.resources(id),
  delta            smallint not null check (delta in (1, -1)),           -- PRD §10 (+1 / −1)
  reason           public.ledger_reason not null,
  idempotency_key  text not null unique,                                 -- TF §8: stops double awards (R10)
  created_at       timestamptz not null default now(),
  created_by       text not null check (created_by in ('system', 'admin')), -- PRD §10
  admin_id         uuid references public.profiles(id),
  note             text,
  constraint reason_matches_delta check (
    (delta = 1 and reason in ('qualified', 'admin_restore')) or
    (delta = -1 and reason in ('moderation_removed', 'report_upheld', 'takedown', 'admin_reversal')))
);
create index ledger_profile on public.points_ledger(profile_id, created_at);
create index ledger_resource on public.points_ledger(resource_id);

create or replace function public.tg_ledger_append_only()
returns trigger language plpgsql set search_path = '' as $$
begin
  raise exception 'points_ledger is append-only: write a reversing row instead (FR-LDB-03)';
end $$;
create trigger points_ledger_no_update before update or delete on public.points_ledger
  for each row execute function public.tg_ledger_append_only();

alter table public.points_ledger enable row level security;
create policy ledger_read_own on public.points_ledger for select to authenticated using (profile_id = (select auth.uid()));
create policy ledger_read_admin on public.points_ledger for select to authenticated using ((select public.is_admin()));

-- -----------------------------------------------------------------------------
-- Earned totals and app icons (FR-PRF-06, AC-PRF-06b, PRD §10 v0.6).
-- Server-written, increments only. A trigger refuses any decrease.
-- -----------------------------------------------------------------------------
create table public.earned_totals (
  profile_id       uuid primary key references public.profiles(id) on delete cascade,
  published_total  integer not null default 0 check (published_total >= 0), -- resources that went live at least once
  helped_total     integer not null default 0 check (helped_total >= 0),    -- lifetime distinct openers after the farm check
  sent_total       integer not null default 0 check (sent_total >= 0),      -- send actions (OPEN Q5: per action or per recipient)
  pages_total      integer not null default 0 check (pages_total >= 0),     -- pages saved from the scanner
  icons_earned     public.earned_icon[] not null default '{}',
  updated_at       timestamptz not null default now()
);
alter table public.earned_totals enable row level security;
create policy totals_read_own on public.earned_totals for select to authenticated using (profile_id = (select auth.uid()));

-- Thresholds, exactly AC-PRF-06b.
create or replace function public.icons_for_totals(p_published int, p_helped int, p_sent int, p_pages int)
returns public.earned_icon[] language sql immutable set search_path = '' as $$
  select array_remove(array[
    case when p_published >= 1   then 'peek'::public.earned_icon end,     -- Peek Tag: 1 published
    case when p_helped    >= 5   then 'blep'::public.earned_icon end,     -- Blep Tag: helped 5 students
    case when p_sent      >= 5   then 'wink'::public.earned_icon end,     -- Wink Flat: 5 sent
    case when p_published >= 10  then 'dog_ear'::public.earned_icon end,  -- Dog-ear Tag: 10 published
    case when p_pages     >= 100 then 'chill'::public.earned_icon end,    -- Chill Tag: 100 pages
    case when p_helped    >= 100 then 'aww'::public.earned_icon end       -- Aww Tag: helped 100 students
  ], null)
$$;
grant execute on function public.icons_for_totals(int, int, int, int) to authenticated, service_role;

create or replace function public.tg_earned_totals_guard()
returns trigger language plpgsql set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    -- FR-PRF-06 / AC-PRF-06b: making private, deleting, unsending, a removed
    -- point or a new month never lowers a total; an icon is never taken back (audit M18).
    if new.published_total < old.published_total or new.helped_total < old.helped_total
       or new.sent_total < old.sent_total or new.pages_total < old.pages_total then
      raise exception 'earned_totals never go down (FR-PRF-06)';
    end if;
    new.icons_earned := (select array_agg(distinct i order by i) from unnest(
      old.icons_earned || public.icons_for_totals(new.published_total, new.helped_total, new.sent_total, new.pages_total)) i);
  else
    new.icons_earned := public.icons_for_totals(new.published_total, new.helped_total, new.sent_total, new.pages_total);
  end if;
  new.icons_earned := coalesce(new.icons_earned, '{}');
  new.updated_at := now();
  return new;
end $$;
create trigger earned_totals_guard before insert or update on public.earned_totals
  for each row execute function public.tg_earned_totals_guard();

-- Moments: seen state for T3, T4, ICON and the Me dot (PRD §10 v0.6).
create table public.moments (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  kind        public.moment_kind not null,
  ref_id      uuid,                         -- resource for status / helped
  icon        public.earned_icon,           -- for kind = icon. ASSUMED column
  period      date,                         -- first day of the month, for top10
  data        jsonb not null default '{}'::jsonb,
  created_at  timestamptz not null default now(),
  seen_at     timestamptz
);
create unique index moments_top10_once on public.moments(profile_id, period) where kind = 'top10';      -- FR-LDB-07 "at most once per member per calendar month"
create unique index moments_icon_once  on public.moments(profile_id, icon)   where kind = 'icon';       -- AC-PRF-06c "shows the ICON moment once"
create unique index moments_helped_once on public.moments(profile_id, ref_id) where kind = 'helped';    -- one T3 per resource
create index moments_unseen on public.moments(profile_id) where seen_at is null;
alter table public.moments enable row level security;
create policy moments_read_own on public.moments for select to authenticated using (profile_id = (select auth.uid()));
-- The owner may only stamp seen_at (column grant in 0700).
create policy moments_update_own on public.moments for update to authenticated
  using (profile_id = (select auth.uid())) with check (profile_id = (select auth.uid()));

-- After totals change: record each newly earned icon once, and push it.
create or replace function public.tg_earned_totals_moments()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_icon public.earned_icon;
begin
  for v_icon in
    select i from unnest(new.icons_earned) i
    where tg_op = 'INSERT' or not (i = any(old.icons_earned))
  loop
    insert into public.moments(profile_id, kind, icon) values (new.profile_id, 'icon', v_icon)
      on conflict do nothing;
    perform public.svc_enqueue_push(new.profile_id, 'icon_earned', jsonb_build_object('icon', v_icon));
  end loop;
  return null;
end $$;
create trigger earned_totals_moments after insert or update on public.earned_totals
  for each row execute function public.tg_earned_totals_moments();

-- Increment-only bump, used by every server path.
create or replace function public.svc_bump_totals(
  p_profile uuid, p_published int default 0, p_helped int default 0, p_sent int default 0, p_pages int default 0)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if least(p_published, p_helped, p_sent, p_pages) < 0 then
    raise exception 'totals only go up (FR-PRF-06)';
  end if;
  insert into public.earned_totals as t(profile_id, published_total, helped_total, sent_total, pages_total)
  values (p_profile, p_published, p_helped, p_sent, p_pages)
  on conflict (profile_id) do update set
    published_total = t.published_total + excluded.published_total,
    helped_total    = t.helped_total    + excluded.helped_total,
    sent_total      = t.sent_total      + excluded.sent_total,
    pages_total     = t.pages_total     + excluded.pages_total;
end $$;

-- Chill counts pages saved from the scanner (FR-PRF-06). Guests' scanned pages
-- count once they sign in and their notes back up (AC-PRF-06d, FR-ONB-08).
-- ASSUMED: the backed-up `pages` row is the server's evidence; OPEN Q6.
create or replace function public.tg_pages_count_scans()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.source = 'scan' then
    perform public.svc_bump_totals(new.owner_id, p_pages => 1);
  end if;
  return null;
end $$;
create trigger pages_count_scans after insert on public.pages
  for each row execute function public.tg_pages_count_scans();

-- -----------------------------------------------------------------------------
-- Status side effects on resources.
-- -----------------------------------------------------------------------------
create or replace function public.tg_resources_before_status()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.status = 'live' and new.first_live_at is null then
    new.first_live_at := now();
  end if;
  return new;
end $$;
create trigger resources_before_status before insert or update of status on public.resources
  for each row execute function public.tg_resources_before_status();

create or replace function public.tg_resources_after_status()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  -- Published total: the first time a resource goes live (FR-PRF-06 "resources that have gone live at least once").
  if new.first_live_at is not null and (tg_op = 'INSERT' or old.first_live_at is null) then
    perform public.svc_bump_totals(new.publisher_id, p_published => 1);
  end if;

  -- FR-PUB-08: a push and the Me dot for each status change that concerns the
  -- publisher: live, needs a fix, removed (FR-NOT-02). Not on insert (the
  -- publisher is looking at S41) and not for the publisher's own Make private
  -- or restore. ASSUMED: those two are the publisher's own actions, so no push.
  if tg_op = 'UPDATE' and new.status is distinct from old.status
     and new.status in ('live', 'needs_fix', 'removed')
     and old.status <> 'private' then
    insert into public.moments(profile_id, kind, ref_id, data)
      values (new.publisher_id, 'status', new.id, jsonb_build_object('status', new.status, 'title', new.title));
    perform public.svc_enqueue_push(new.publisher_id, 'status_change',
      jsonb_build_object('resource_id', new.id, 'status', new.status, 'title', new.title));
  end if;
  return null;
end $$;
create trigger resources_after_status after insert or update of status on public.resources
  for each row execute function public.tg_resources_after_status();

-- -----------------------------------------------------------------------------
-- Leaderboard (FR-LDB-01/05, PRD §10 "a materialised view over points_ledger,
-- by month and all-time, refreshed every 15 minutes").
-- Points paused by a takedown on hold are left out (Decision_Log 2026-11-06, takedown).
-- ASSUMED: rank() (ties share a rank), calendar month in UTC, deleted
-- profiles excluded, only people with 1+ points listed. "This month" nets
-- every ledger row created this month, so a −1 this month for a point earned
-- last month lowers this month: OPEN Q8.
-- -----------------------------------------------------------------------------
create materialized view public.leaderboard_all_time as
  select l.profile_id, sum(l.delta)::int as points,
         rank() over (order by sum(l.delta) desc)::int as rank
  from public.points_ledger l
  join public.profiles p on p.id = l.profile_id and p.deleted_at is null
  join public.resources r on r.id = l.resource_id and not r.point_paused
  group by l.profile_id
  having sum(l.delta) > 0;
create unique index leaderboard_all_time_pk on public.leaderboard_all_time(profile_id);

create materialized view public.leaderboard_month as
  select l.profile_id, sum(l.delta)::int as points,
         rank() over (order by sum(l.delta) desc)::int as rank,
         date_trunc('month', now() at time zone 'utc')::date as period
  from public.points_ledger l
  join public.profiles p on p.id = l.profile_id and p.deleted_at is null
  join public.resources r on r.id = l.resource_id and not r.point_paused
  where l.created_at >= (date_trunc('month', now() at time zone 'utc') at time zone 'utc')
  group by l.profile_id
  having sum(l.delta) > 0;
create unique index leaderboard_month_pk on public.leaderboard_month(profile_id);

-- Public projection of a profile: display fields only (FR-PRF-01, AC-PRF-03).
-- Deliberately NOT security_invoker: the base table is owner-only, and this
-- view is the column filter that exposes exactly the public Tag fields.
-- (TF §8 suggested security_invoker; that would need a public RLS policy on
-- profiles, which would expose trust and counts. Engineering choice, review it.)
create view public.public_profiles as
  select p.id,
         case when p.deleted_at is null then p.handle::text end        as handle,       -- null = "Deleted user"
         case when p.deleted_at is null then p.emoji end               as emoji,
         case when p.deleted_at is null then p.avatar_colour end       as avatar_colour,
         case when p.deleted_at is null then p.university_id end       as university_id,
         (p.deleted_at is not null)                                    as is_deleted,
         coalesce(a.points, 0)                                         as points,        -- FR-PRF-01
         a.rank                                                        as rank,          -- FR-PRF-01 global rank
         coalesce(m.points, 0)                                         as points_month,
         m.rank                                                        as rank_month,
         coalesce(t.helped_total, 0)                                   as students_helped, -- AC-PRF-01 (same number as Me)
         coalesce(a.points, 0) >= 1                                    as is_contributor,  -- FR-LDB-07 contributor mark
         (select coalesce(sum(r.download_count), 0) from public.resources r
            where r.publisher_id = p.id and r.status = 'live')::int    as total_downloads  -- FR-PRF-01
  from public.profiles p
  left join public.leaderboard_all_time a on a.profile_id = p.id
  left join public.leaderboard_month m on m.profile_id = p.id
  left join public.earned_totals t on t.profile_id = p.id;

-- One view for S50: period = 'month' | 'all_time'.
create view public.leaderboard as
  select 'month'::text as period, m.rank, m.points, pp.id as profile_id, pp.handle, pp.emoji, pp.avatar_colour, pp.university_id
    from public.leaderboard_month m join public.public_profiles pp on pp.id = m.profile_id
  union all
  select 'all_time', a.rank, a.points, pp.id, pp.handle, pp.emoji, pp.avatar_colour, pp.university_id
    from public.leaderboard_all_time a join public.public_profiles pp on pp.id = a.profile_id;

-- Refresh, then the tier 4 check (FR-LDB-07 T4 trigger, PM default:
-- "at most once per member per calendar month, at the first leaderboard
-- refresh where their This month rank is 10 or better. Nothing is ever sent
-- when someone leaves the top 10." AC-LDB-07b).
create or replace function public.svc_refresh_leaderboard()
returns void language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  refresh materialized view concurrently public.leaderboard_all_time;
  refresh materialized view concurrently public.leaderboard_month;
  for r in
    insert into public.moments(profile_id, kind, period, data)
    select m.profile_id, 'top10', m.period, jsonb_build_object('rank', m.rank, 'points', m.points)
      from public.leaderboard_month m
     where m.rank <= 10
    on conflict do nothing
    returning profile_id
  loop
    perform public.svc_enqueue_push(r.profile_id, 'top10', '{}'::jsonb);
  end loop;
end $$;

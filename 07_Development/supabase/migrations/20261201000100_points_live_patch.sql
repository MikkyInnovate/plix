-- =============================================================================
-- Plix · 2026-12-01 · points live patch (opens → students helped → points → Leaderboard)
--
-- WHY: the live project (vektibfoiwpbsqbjifjm) never had migrations 0300/0600/0800
-- applied. Live has the columns the app reads (profiles.points, profiles.helped_count,
-- resources.distinct_openers / qualified_at / point_paused / first_live_at /
-- went_live_via) but nothing that writes them: no opens table, no ledger, no
-- svc_record_open. So nobody can earn a point and S50 / S60 / S61 always show 0.
--
-- WHAT IT ADDS (shapes and names match the repo's 0100/0300/0600 so later
-- patches can build on them; adapted to the live schema, checked 2026-12-01
-- with read-only queries):
--   1. Tables: installs, resource_opens, helped_pairs, points_ledger.
--      RLS on all four. Clients may only READ their own ledger rows. No client
--      insert/update/delete policy or grant anywhere; writes only through the
--      SECURITY DEFINER svc_* functions below, which only service_role can call.
--   2. points_ledger is append-only (update/delete raise).
--   3. Guard on profiles: today any signed-in member can UPDATE their own row
--      with every column (live grant + "Users can update their own profile"
--      policy), i.e. could set their own points. The guard keeps points,
--      helped_count, trust, approved_count, upheld_count and send_paused as
--      they were whenever the writer is a client role (anon / authenticated),
--      and refuses any decrease of helped_count (lifetime, FR-PRF-06).
--   4. svc_record_open (called by the record_open Edge Function): one row per
--      resource + opener; the publisher's own opens never count; guests count
--      per install ID, members per account (FR-LDB-04) with the repo's farm
--      check; a new distinct opener adds +1 to the publisher's helped_count
--      (lifetime distinct people across all their resources, AC-PRF-01).
--   5. svc_try_award (FR-LDB-02 / AC-LDB-02, Decision_Log 2026-11-06 points
--      timing): +1 ledger row when the resource is live, has 3+ pages
--      (FR-PUB-09), has 5+ distinct counted openers, and either went live via
--      review or was auto-live 7+ days ago with no upheld report. Once per
--      resource ever (idempotency key).
--   6. profiles.points = the publisher's ledger sum, excluding resources whose
--      point is paused (takedown on hold). Kept in sync by triggers, so S50
--      (profiles where points > 0) updates at once, no 15-min refresh needed.
--   7. first_live_at is stamped when a resource goes live (it was never set on
--      live), and back-filled for member-published live rows.
--   8. (After COMMIT, separate step) pg_cron job every 15 min for the auto-live
--      7-day mark (svc_award_sweep).
--
-- NOT ADDED YET (later patches; nothing here blocks them): reports, takedowns,
-- moderation, sends, earned_totals / app icons, moments + pushes (T3, T4),
-- leaderboard_month / "This month", admin_roles / is_admin, svc_reverse_point.
-- svc_try_award already checks public.reports for an upheld report if that
-- table exists, so adding reports later needs no change here.
--
-- APPLY: `supabase db query --remote=<ref> -f <this file>` (live has no
-- supabase_migrations history, so never `supabase db push`). Idempotent: safe
-- to run twice.
-- =============================================================================

begin;

-- -----------------------------------------------------------------------------
-- 1. Tables (repo 0100 installs, 0300 resource_opens / helped_pairs / points_ledger)
-- -----------------------------------------------------------------------------
create table if not exists public.installs (
  install_id          uuid primary key,
  first_seen          timestamptz not null default now(),
  last_seen           timestamptz not null default now(),
  profile_id          uuid references public.profiles(id) on delete set null, -- linked on sign-in, for opener de-duplication
  onboarding_answers  jsonb,
  farm_suspect        boolean not null default false,   -- FR-LDB-04
  farm_checked_at     timestamptz
);

create table if not exists public.resource_opens (
  resource_id      uuid not null references public.resources(id) on delete cascade,
  opener_key       text not null check (opener_key ~ '^(m|i):[0-9a-f\-]{36}$'), -- "m:<member id>" or "i:<install id>"
  profile_id       uuid,
  install_id       uuid,
  first_opened_at  timestamptz not null default now(),
  counted          boolean not null,                -- false = excluded (farm check)
  excluded_reason  text,
  primary key (resource_id, opener_key)             -- AC-LDB-02: the same opener counts once
);
create index if not exists resource_opens_install on public.resource_opens(install_id) where install_id is not null;
create index if not exists resource_opens_profile on public.resource_opens(profile_id) where profile_id is not null;

-- Lifetime distinct openers per publisher (AC-PRF-01 "Helped N students").
-- Kept apart from resource_opens so making a resource private or removing it
-- never lowers the number (FR-PRF-06).
create table if not exists public.helped_pairs (
  publisher_id      uuid not null references public.profiles(id) on delete cascade,
  opener_key        text not null,
  first_counted_at  timestamptz not null default now(),
  primary key (publisher_id, opener_key)
);

create table if not exists public.points_ledger (
  id               bigint generated always as identity primary key,
  profile_id       uuid not null references public.profiles(id),
  resource_id      uuid not null references public.resources(id),
  delta            smallint not null check (delta in (1, -1)),
  reason           public.ledger_reason not null,      -- enum already exists on live
  idempotency_key  text not null unique,               -- stops double awards
  created_at       timestamptz not null default now(),
  created_by       text not null check (created_by in ('system', 'admin')),
  admin_id         uuid references public.profiles(id),
  note             text,
  constraint reason_matches_delta check (
    (delta = 1 and reason in ('qualified', 'admin_restore')) or
    (delta = -1 and reason in ('moderation_removed', 'report_upheld', 'takedown', 'admin_reversal')))
);
create index if not exists ledger_profile  on public.points_ledger(profile_id, created_at);
create index if not exists ledger_resource on public.points_ledger(resource_id);

create index if not exists resources_publisher on public.resources(publisher_id);

-- RLS on every new table. Only one client policy: a member reads their own ledger.
alter table public.installs       enable row level security;
alter table public.resource_opens enable row level security;
alter table public.helped_pairs   enable row level security;
alter table public.points_ledger  enable row level security;

drop policy if exists ledger_read_own on public.points_ledger;
create policy ledger_read_own on public.points_ledger
  for select to authenticated using (profile_id = (select auth.uid()));

-- Grants: nothing for clients except reading the ledger (RLS: own rows only).
revoke all on public.installs, public.resource_opens, public.helped_pairs, public.points_ledger
  from public, anon, authenticated;
revoke all on sequence public.points_ledger_id_seq from public, anon, authenticated;
grant select on public.points_ledger to authenticated;
grant all on public.installs, public.resource_opens, public.helped_pairs, public.points_ledger to service_role;
grant usage, select on sequence public.points_ledger_id_seq to service_role;

-- -----------------------------------------------------------------------------
-- 2. Ledger is append-only (FR-LDB-03): reversals are new −1 rows.
-- -----------------------------------------------------------------------------
create or replace function public.tg_ledger_append_only()
returns trigger language plpgsql set search_path = '' as $$
begin
  raise exception 'points_ledger is append-only: write a reversing row instead (FR-LDB-03)';
end $$;
drop trigger if exists points_ledger_no_update on public.points_ledger;
create trigger points_ledger_no_update before update or delete on public.points_ledger
  for each row execute function public.tg_ledger_append_only();

-- -----------------------------------------------------------------------------
-- 3. Profile guard: clients can't write their own score or trust.
-- Silent keep (not an error) so the app's Tag upsert keeps working unchanged.
-- Server paths run as postgres (SECURITY DEFINER) or service_role and pass.
-- -----------------------------------------------------------------------------
create or replace function public.tg_profiles_protect_server_columns()
returns trigger language plpgsql set search_path = '' as $$
begin
  if current_user in ('anon', 'authenticated') then
    if tg_op = 'INSERT' then
      new.points := 0;
      new.helped_count := 0;
      new.trust := 'new';
      new.approved_count := 0;
      new.upheld_count := 0;
      new.send_paused := false;
    else
      new.points := old.points;
      new.helped_count := old.helped_count;
      new.trust := old.trust;
      new.approved_count := old.approved_count;
      new.upheld_count := old.upheld_count;
      new.send_paused := old.send_paused;
    end if;
  end if;
  -- Students helped is lifetime and never goes down (FR-PRF-06, AC-PRF-06b).
  if tg_op = 'UPDATE' and new.helped_count < old.helped_count then
    raise exception 'helped_count never goes down (FR-PRF-06)';
  end if;
  return new;
end $$;
drop trigger if exists profiles_protect_server_columns on public.profiles;
create trigger profiles_protect_server_columns before insert or update on public.profiles
  for each row execute function public.tg_profiles_protect_server_columns();

-- -----------------------------------------------------------------------------
-- 4. first_live_at (never set on live; svc_publish doesn't set it).
-- -----------------------------------------------------------------------------
create or replace function public.tg_resources_before_status()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.status = 'live' and new.first_live_at is null then
    new.first_live_at := now();
  end if;
  return new;
end $$;
drop trigger if exists resources_before_status on public.resources;
create trigger resources_before_status before insert or update of status on public.resources
  for each row execute function public.tg_resources_before_status();

-- Back-fill: member-published live rows only (the 13,096 seeded rows have no
-- publisher and never earn points, so they're left untouched).
update public.resources set first_live_at = published_at
 where status = 'live' and first_live_at is null and publisher_id is not null;

-- -----------------------------------------------------------------------------
-- 5. profiles.points = ledger sum, excluding paused points (takedown on hold).
-- -----------------------------------------------------------------------------
create or replace function public.svc_sync_points(p_profile uuid)
returns integer language plpgsql security definer set search_path = '' as $$
declare v integer;
begin
  if p_profile is null then return 0; end if;
  select greatest(coalesce(sum(l.delta), 0), 0)::int into v
    from public.points_ledger l
    join public.resources r on r.id = l.resource_id
   where l.profile_id = p_profile and not r.point_paused;
  update public.profiles set points = v where id = p_profile and points is distinct from v;
  return v;
end $$;

create or replace function public.tg_points_ledger_sync()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform public.svc_sync_points(new.profile_id);
  return null;
end $$;
drop trigger if exists points_ledger_sync on public.points_ledger;
create trigger points_ledger_sync after insert on public.points_ledger
  for each row execute function public.tg_points_ledger_sync();

create or replace function public.tg_resources_point_paused_sync()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.point_paused is distinct from old.point_paused and new.publisher_id is not null then
    perform public.svc_sync_points(new.publisher_id);
  end if;
  return null;
end $$;
drop trigger if exists resources_point_paused_sync on public.resources;
create trigger resources_point_paused_sync after update of point_paused on public.resources
  for each row execute function public.tg_resources_point_paused_sync();

-- -----------------------------------------------------------------------------
-- 6. Farm check (repo 0600, unchanged). ASSUMED thresholds (OPEN Q4): an
-- install under 7 days old that has opened 3+ resources, all from one publisher.
-- -----------------------------------------------------------------------------
create or replace function public.svc_install_is_farm_suspect(p_install uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce((
    select i.first_seen > now() - interval '7 days'
           and count(*) >= 3
           and count(distinct r.publisher_id) = 1
      from public.installs i
      join public.resource_opens o on o.install_id = i.install_id
      join public.resources r on r.id = o.resource_id
     where i.install_id = p_install
     group by i.first_seen), false)
$$;

-- Un-count an install's earlier opens once it's judged a farm. Points already
-- awarded stay until an admin reverses them; helped_count never goes down.
create or replace function public.svc_flag_farm_install(p_install uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  update public.installs set farm_suspect = true, farm_checked_at = now() where install_id = p_install;
  for r in
    update public.resource_opens o set counted = false, excluded_reason = 'farm_check'
     where o.install_id = p_install and o.counted
    returning o.resource_id
  loop
    update public.resources set distinct_openers = greatest(distinct_openers - 1, 0) where id = r.resource_id;
  end loop;
end $$;

-- -----------------------------------------------------------------------------
-- 7. Award (FR-LDB-02, AC-LDB-02, Decision_Log 2026-11-06 points timing).
-- -----------------------------------------------------------------------------
create or replace function public.svc_try_award(p_resource uuid)
returns boolean language plpgsql security definer set search_path = '' as $$
declare r public.resources%rowtype; v_openers int; v_upheld boolean := false;
begin
  select * into r from public.resources where id = p_resource for update;
  if not found or r.publisher_id is null or r.status <> 'live' or r.page_count <= 2 then
    return false;                                   -- seeded rows have no publisher; FR-PUB-09 ≤ 2 pages
  end if;
  if exists (select 1 from public.points_ledger l where l.resource_id = r.id and l.reason = 'qualified') then
    return false;                                   -- one point per resource, ever (AC-PUB-01b)
  end if;
  select count(*) into v_openers from public.resource_opens o where o.resource_id = r.id and o.counted;
  if v_openers < 5 then return false; end if;
  if r.went_live_via = 'auto' then
    -- Auto-live: also needs 7 days live with no upheld report. The point lands
    -- when the LAST condition is met (5th opener here, or the 7-day mark via svc_award_sweep).
    if coalesce(r.first_live_at, r.published_at) > now() - interval '7 days' then return false; end if;
    if to_regclass('public.reports') is not null then  -- reports isn't on live yet
      execute 'select exists (select 1 from public.reports rp where rp.resource_id = $1 and rp.status = ''upheld'')'
        into v_upheld using r.id;
      if v_upheld then return false; end if;
    end if;
  end if;

  insert into public.points_ledger(profile_id, resource_id, delta, reason, idempotency_key, created_by)
  values (r.publisher_id, r.id, 1, 'qualified', 'qualified:' || r.id, 'system')
  on conflict (idempotency_key) do nothing;
  if not found then return false; end if;

  update public.resources set qualified_at = now() where id = r.id;
  -- Later patch: tier 3 moment + push (FR-LDB-07) go here.
  return true;
end $$;

create or replace function public.svc_award_sweep()
returns integer language plpgsql security definer set search_path = '' as $$
declare v_id uuid; n int := 0;
begin
  for v_id in
    select r.id from public.resources r
     where r.status = 'live' and r.went_live_via = 'auto' and r.qualified_at is null
       and r.publisher_id is not null and r.distinct_openers >= 5
       and coalesce(r.first_live_at, r.published_at) <= now() - interval '7 days'
  loop
    if public.svc_try_award(v_id) then n := n + 1; end if;
  end loop;
  return n;
end $$;

-- -----------------------------------------------------------------------------
-- 8. Record an open (called only by the record_open Edge Function, service role).
-- Adapted from repo 0600:
--   * also refuses permission <> 'granted' (live RLS gate);
--   * does NOT bump download_count: live get_resource_url already does that on
--     every download, so bumping here too would double count;
--   * a guest open from an install linked to the publisher is a self-open too;
--   * seeded rows (no publisher) record the open but help nobody.
-- -----------------------------------------------------------------------------
create or replace function public.svc_record_open(p_resource uuid, p_profile uuid, p_install uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  r public.resources%rowtype;
  v_key text;
  v_new_pair int;
begin
  if p_profile is null and p_install is null then raise exception 'opener_required'; end if;
  select * into r from public.resources where id = p_resource for update;
  if not found or r.status <> 'live' or r.permission <> 'granted' then
    return jsonb_build_object('ok', false, 'error', 'unavailable');
  end if;

  if p_install is not null then
    insert into public.installs(install_id) values (p_install)
      on conflict (install_id) do update set last_seen = now();
    if p_profile is not null then
      update public.installs set profile_id = p_profile where install_id = p_install and profile_id is null;
    end if;
  end if;

  -- The publisher's own opens never count (signed in, or a guest on their own phone).
  if r.publisher_id is not null and (
       p_profile = r.publisher_id
       or (p_profile is null and exists (select 1 from public.installs i
                                          where i.install_id = p_install and i.profile_id = r.publisher_id))) then
    return jsonb_build_object('ok', true, 'counted', false, 'reason', 'self');
  end if;

  -- FR-LDB-04: per signed-in member, else per install. A guest who signs in on
  -- the same phone counts once.
  v_key := case when p_profile is not null then 'm:' || p_profile else 'i:' || p_install end;
  if exists (select 1 from public.resource_opens o
              where o.resource_id = r.id
                and (o.opener_key = v_key
                     or (p_install is not null and o.install_id = p_install)
                     or (p_profile is not null and o.profile_id = p_profile))) then
    return jsonb_build_object('ok', true, 'counted', false, 'reason', 'repeat');
  end if;

  insert into public.resource_opens(resource_id, opener_key, profile_id, install_id, counted)
  values (r.id, v_key, p_profile, p_install, false);

  if p_profile is null and (
       exists (select 1 from public.installs i where i.install_id = p_install and i.farm_suspect)
       or public.svc_install_is_farm_suspect(p_install)) then
    perform public.svc_flag_farm_install(p_install);
    update public.resource_opens set excluded_reason = 'farm_check'
     where resource_id = r.id and opener_key = v_key;
    return jsonb_build_object('ok', true, 'counted', false, 'reason', 'farm_check');
  end if;

  update public.resource_opens set counted = true where resource_id = r.id and opener_key = v_key;
  update public.resources set distinct_openers = distinct_openers + 1 where id = r.id;

  if r.publisher_id is null then
    return jsonb_build_object('ok', true, 'counted', true, 'awarded', false);
  end if;

  -- Students helped (AC-PRF-01): distinct people across all the publisher's resources, lifetime.
  insert into public.helped_pairs(publisher_id, opener_key) values (r.publisher_id, v_key)
    on conflict do nothing;
  get diagnostics v_new_pair = row_count;
  if v_new_pair > 0 then
    update public.profiles set helped_count = helped_count + 1 where id = r.publisher_id;
  end if;

  return jsonb_build_object('ok', true, 'counted', true, 'awarded', public.svc_try_award(r.id));
end $$;

-- -----------------------------------------------------------------------------
-- 9. Function grants: server only. (Live default grants are inconsistent, so
-- be explicit.) Trigger functions need no EXECUTE grant to fire.
-- -----------------------------------------------------------------------------
revoke all on function public.tg_ledger_append_only()                from public, anon, authenticated;
revoke all on function public.tg_profiles_protect_server_columns()   from public, anon, authenticated;
revoke all on function public.tg_resources_before_status()           from public, anon, authenticated;
revoke all on function public.tg_points_ledger_sync()                from public, anon, authenticated;
revoke all on function public.tg_resources_point_paused_sync()       from public, anon, authenticated;
revoke all on function public.svc_sync_points(uuid)                  from public, anon, authenticated;
revoke all on function public.svc_install_is_farm_suspect(uuid)      from public, anon, authenticated;
revoke all on function public.svc_flag_farm_install(uuid)            from public, anon, authenticated;
revoke all on function public.svc_try_award(uuid)                    from public, anon, authenticated;
revoke all on function public.svc_award_sweep()                      from public, anon, authenticated;
revoke all on function public.svc_record_open(uuid, uuid, uuid)      from public, anon, authenticated;

grant execute on function public.svc_sync_points(uuid)               to service_role;
grant execute on function public.svc_install_is_farm_suspect(uuid)   to service_role;
grant execute on function public.svc_flag_farm_install(uuid)         to service_role;
grant execute on function public.svc_try_award(uuid)                 to service_role;
grant execute on function public.svc_award_sweep()                   to service_role;
grant execute on function public.svc_record_open(uuid, uuid, uuid)   to service_role;

-- -----------------------------------------------------------------------------
-- DECISION NEEDED (left commented out on purpose): member-published resources
-- are saved with permission = 'pending' (the live column default; svc_publish
-- doesn't set it). Live RLS (resources_read_live) and record_open only serve
-- permission = 'granted', so today NOBODY but the server can see or open a
-- member's upload, and it can never reach 5 openers. Until Mikky decides, the
-- points pipeline is in place but can't fire for member uploads.
-- If the launch rule (Decision_Log 2026-11-27: non-textbooks go live at once)
-- should also make them visible, the fix is two parts: (a) add
-- permission = 'granted' to svc_publish's INSERT for member uploads (a separate
-- svc_publish patch; don't change the column default, the seed loads rely on
-- 'pending'), and (b) this one-off for rows already published:
--
-- update public.resources set permission = 'granted'
--  where publisher_id is not null and permission = 'pending' and status = 'live';
-- -----------------------------------------------------------------------------

commit;

-- -----------------------------------------------------------------------------
-- 10. Scheduled sweep (separate step: if pg_cron can't be enabled from SQL on
-- this plan, everything above is still applied; enable pg_cron in Dashboard ›
-- Database › Extensions and rerun this part). cron.schedule with a job name
-- replaces an existing job of that name, so this is idempotent.
-- Without it, an auto-live resource that reaches 5 openers inside its first
-- 7 days only gets its point at the next counted open after day 7.
-- -----------------------------------------------------------------------------
create extension if not exists pg_cron with schema pg_catalog;
select cron.schedule('plix-award-sweep', '7,22,37,52 * * * *', $$select public.svc_award_sweep()$$);

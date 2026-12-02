-- =============================================================================
-- Plix · 2026-12-02 · Live Push Notifications patch (iOS APNs + Android via FCM)
--
-- Idempotent: safe to run on live (vektibfoiwpbsqbjifjm) via:
--   supabase db query --remote=vektibfoiwpbsqbjifjm -f supabase/migrations/20261202000100_push_notifications_live_patch.sql
-- or in the Supabase Dashboard SQL Editor.
-- =============================================================================

begin;

-- 1. Push kind enum (FR-NOT-02)
do $$ begin
  if to_regtype('public.push_kind') is null then
    create type public.push_kind as enum (
      'send_received',
      'send_request',
      'status_change',
      'helped',
      'top10',
      'icon_earned'
    );
  end if;
end $$;

-- 2. Member device tokens (iOS + Android)
create table if not exists public.devices (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  install_id  uuid,
  fcm_token   text not null unique,
  platform    text not null default 'ios',
  updated_at  timestamptz not null default now()
);

-- Widen legacy android-only constraint from 0300_community.sql so iOS tokens work
alter table public.devices drop constraint if exists devices_platform_check;
alter table public.devices
  add constraint devices_platform_check check (platform in ('android', 'ios'));

create index if not exists devices_profile on public.devices(profile_id);
alter table public.devices enable row level security;

grant select, insert, update, delete on public.devices to authenticated;

drop policy if exists devices_select_own on public.devices;
create policy devices_select_own on public.devices
  for select to authenticated
  using ((select auth.uid()) = profile_id);

drop policy if exists devices_insert_own on public.devices;
create policy devices_insert_own on public.devices
  for insert to authenticated
  with check ((select auth.uid()) = profile_id);

drop policy if exists devices_update_own on public.devices;
create policy devices_update_own on public.devices
  for update to authenticated
  using ((select auth.uid()) = profile_id)
  with check ((select auth.uid()) = profile_id);

drop policy if exists devices_delete_own on public.devices;
create policy devices_delete_own on public.devices
  for delete to authenticated
  using ((select auth.uid()) = profile_id);

-- 3. Per-member notification switches (FR-NOT-03)
create table if not exists public.notification_settings (
  profile_id     uuid primary key references public.profiles(id) on delete cascade,
  send_received  boolean not null default true,
  send_request   boolean not null default true,
  status_change  boolean not null default true,
  helped         boolean not null default true,
  top10          boolean not null default true,
  icon_earned    boolean not null default true,
  updated_at     timestamptz not null default now()
);

alter table public.notification_settings enable row level security;
grant select, insert, update on public.notification_settings to authenticated;

drop policy if exists notif_select_own on public.notification_settings;
create policy notif_select_own on public.notification_settings
  for select to authenticated
  using ((select auth.uid()) = profile_id);

drop policy if exists notif_insert_own on public.notification_settings;
create policy notif_insert_own on public.notification_settings
  for insert to authenticated
  with check ((select auth.uid()) = profile_id);

drop policy if exists notif_update_own on public.notification_settings;
create policy notif_update_own on public.notification_settings
  for update to authenticated
  using ((select auth.uid()) = profile_id)
  with check ((select auth.uid()) = profile_id);

-- 4. Server-only push outbox (FR-NOT-04: max 1 push/hour/person, drained by `notify`)
create table if not exists public.push_outbox (
  id          bigint generated always as identity primary key,
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  kind        public.push_kind not null,
  data        jsonb not null default '{}'::jsonb,
  created_at  timestamptz not null default now(),
  sent_at     timestamptz,
  batch_id    uuid
);

create index if not exists push_outbox_pending
  on public.push_outbox(profile_id, created_at)
  where sent_at is null;

create index if not exists push_outbox_last_sent
  on public.push_outbox(profile_id, sent_at desc)
  where sent_at is not null;

alter table public.push_outbox enable row level security;
revoke all on public.push_outbox from anon, authenticated;

-- 5. Server-only enqueue helper (honours member switches; no row = permission not granted)
create or replace function public.svc_enqueue_push(
  p_profile uuid,
  p_kind public.push_kind,
  p_data jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_on boolean;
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
    from public.notification_settings s
   where s.profile_id = p_profile;

  if coalesce(v_on, false) then
    insert into public.push_outbox (profile_id, kind, data)
    values (p_profile, p_kind, coalesce(p_data, '{}'::jsonb));
  end if;
end;
$$;

revoke all on function public.svc_enqueue_push(uuid, public.push_kind, jsonb) from public, anon, authenticated;
grant execute on function public.svc_enqueue_push(uuid, public.push_kind, jsonb) to service_role;

-- 6. Event triggers to enqueue pushes automatically on live actions

-- 6a. File sent / send request (public.sends)
create or replace function public.tg_enqueue_send_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_handle text;
  v_kind public.push_kind;
begin
  if new.status::text = 'delivered' then
    v_kind := 'send_received';
  elsif new.status::text = 'pending' then
    v_kind := 'send_request';
  else
    return new;
  end if;

  select ltrim(coalesce(p.handle, 'someone'), '@')
    into v_handle
    from public.profiles p
   where p.id = new.sender_id;

  perform public.svc_enqueue_push(
    new.recipient_id,
    v_kind,
    jsonb_build_object(
      'handle', coalesce(v_handle, 'someone'),
      'send_id', new.id::text
    )
  );
  return new;
end;
$$;

revoke all on function public.tg_enqueue_send_push() from public, anon, authenticated;

do $$ begin
  if to_regclass('public.sends') is not null then
    drop trigger if exists trg_sends_enqueue_push on public.sends;
    create trigger trg_sends_enqueue_push
      after insert on public.sends
      for each row execute function public.tg_enqueue_send_push();
  end if;
end $$;

-- 6b. Resource status change (public.resources)
create or replace function public.tg_enqueue_resource_status_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.publisher_id is null or new.status is not distinct from old.status then
    return new;
  end if;

  if new.status::text in ('live', 'needs_fix', 'removed') then
    perform public.svc_enqueue_push(
      new.publisher_id,
      'status_change',
      jsonb_build_object(
        'title', coalesce(new.title, 'your notes'),
        'status', new.status::text,
        'resource_id', new.id::text
      )
    );
  end if;
  return new;
end;
$$;

revoke all on function public.tg_enqueue_resource_status_push() from public, anon, authenticated;

do $$ begin
  if to_regclass('public.resources') is not null then
    drop trigger if exists trg_resources_enqueue_status_push on public.resources;
    create trigger trg_resources_enqueue_status_push
      after update of status on public.resources
      for each row execute function public.tg_enqueue_resource_status_push();
  end if;
end $$;

commit;

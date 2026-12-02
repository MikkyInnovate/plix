-- =============================================================================
-- Plix · 2026-12-01 · sends live patch ("Send to a handle" actually sends)
--
-- WHY: the live project (vektibfoiwpbsqbjifjm) never had migration 0400's send
-- tables. The enums exist (send_kind, send_status, contact_state, who_can_send,
-- report_target; checked 2026-12-01) and profiles.send_paused exists, but there
-- is no sends table, no contacts, no privacy setting and nothing that writes
-- them, so S42 "Send" could only say "Sending isn't connected yet".
--
-- WHAT IT ADDS (shapes and names follow repo 0400/0600 so later patches, e.g.
-- reports.send_id and A02 People, build on them; adapted to live, checked with
-- read-only queries on 2026-12-01):
--   1. send_batches  one row per tap on [Send] in S42 (the daily limit counts
--                    these, unsend works on these). Server-only, no client read.
--   2. sends         one row per recipient (the delivery). The RECIPIENT reads
--                    their own requests and delivered/saved items (S16, S17).
--                    No sender read policy on purpose (AC-SND-04c: a declined
--                    request must never be visible to the sender).
--   3. contacts      accepted senders and blocks, owned by the recipient.
--                    The owner reads their own list (S62 Blocked handles).
--   4. privacy_settings  "Who can send me files" (FR-SND-07). Its own table,
--                    owner-only, NOT a profiles column: profiles is readable by
--                    anon and authenticated (policy "Public profiles are
--                    readable by everyone"), so a column there would publish
--                    everyone's setting. Missing row = 'anyone' (the default).
--   5. svc_send / svc_send_abort / svc_unsend / svc_respond_request: SECURITY
--      DEFINER, execute granted to service_role ONLY. Called by the Edge
--      Functions send_file, unsend and respond_request, which pass the caller's
--      id from auth.getUser(). Clients can't insert/update/delete any table here
--      except their own privacy_settings row.
--   6. get_send_url(send id): SECURITY DEFINER, authenticated. Returns a
--      10-minute signed R2 link for a send addressed to the caller (delivered or
--      saved only; a request never opens before Accept). Uses the existing
--      public.sign_r2_url, like get_resource_url does.
--
-- RULES ENFORCED IN SQL (FR-SND-01..09, AC-SND-*):
--   - sender needs a Tag (handle); send_paused or trust='suspended' → refused
--   - 1..10 handles; note ≤ 140; title ≤ 140; pages 1..300; size ≤ 50 MiB
--   - 30 sends per rolling 24 h per sender; one tap = one send (Technical_Setup
--     Q5 default). Unsent batches still count (stops send/unsend spam).
--   - handles match case-insensitively, with or without a stored "@" (live
--     stores both shapes)
--   - recipient blocked the sender → no row, but the sender is told "sent"
--     (a block is never revealed, AC-SND-07)
--   - recipient setting 'none', or 'accepted' and sender not accepted →
--     refused "isn't accepting files"
--   - accepted sender → delivered straight to Shared with me; first-time →
--     Requests (AC-SND-04)
--   - decline is silent: nothing is returned to the sender, ever (AC-SND-04c)
--   - unsend works until the recipient saves (FR-SND-08); declined rows are
--     reported to the sender as unsent, so unsend never leaks a decline
--   - sends never touch points_ledger (FR-SND-09)
--
-- NOT ADDED (later): push notifications (no push_outbox on live yet, so the
-- recipient sees new items next time Library loads), sender reports + A02
-- People (needs reports), earned_totals "sent" count, the 7-day decline
-- cool-down (UX audit M9, still open).
--
-- APPLY: `supabase db query --remote=<ref> -f <this file>` (live has no
-- supabase_migrations history, so never `supabase db push`). Idempotent: safe
-- to run twice. Rollback SQL is at the end of this file (commented out).
-- =============================================================================

begin;

-- -----------------------------------------------------------------------------
-- 0. Enums (already on live; guarded so the file also runs on a fresh project)
-- -----------------------------------------------------------------------------
do $$ begin
  if to_regtype('public.send_kind') is null then
    create type public.send_kind as enum ('doc_copy', 'resource_ref');
  end if;
  if to_regtype('public.send_status') is null then
    create type public.send_status as enum ('request', 'delivered', 'saved', 'declined', 'unsent');
  end if;
  if to_regtype('public.contact_state') is null then
    create type public.contact_state as enum ('accepted', 'blocked');
  end if;
  if to_regtype('public.who_can_send') is null then
    create type public.who_can_send as enum ('anyone', 'accepted', 'none');
  end if;
end $$;

-- -----------------------------------------------------------------------------
-- 1. Tables
-- -----------------------------------------------------------------------------
create table if not exists public.send_batches (
  id          uuid primary key default gen_random_uuid(),
  sender_id   uuid not null references public.profiles(id) on delete cascade,
  kind        public.send_kind not null,
  title       text not null check (char_length(title) between 1 and 140),
  page_count  integer not null check (page_count between 1 and 300),
  size_bytes  bigint not null check (size_bytes between 1 and 52428800),
  resource_id uuid references public.resources(id) on delete set null,
  note        text check (char_length(note) <= 140),
  asked       smallint not null check (asked between 1 and 10),   -- handles picked in S42
  created_at  timestamptz not null default now()
);
create index if not exists send_batches_sender_day on public.send_batches(sender_id, created_at);

create table if not exists public.sends (
  id              uuid primary key default gen_random_uuid(),
  batch_id        uuid not null references public.send_batches(id) on delete cascade,
  sender_id       uuid not null references public.profiles(id) on delete cascade,
  recipient_id    uuid not null references public.profiles(id) on delete cascade, -- FR-SND-08 "only members can receive"
  kind            public.send_kind not null,
  title           text not null check (char_length(title) between 1 and 140),
  page_count      integer not null check (page_count between 1 and 300),
  size_bytes      bigint not null check (size_bytes between 1 and 52428800),
  snapshot_path   text,      -- doc_copy only: full R2 key sends/<recipient>/<send id>.pdf
  resource_id     uuid references public.resources(id) on delete set null, -- resource_ref only (FR-SND-03)
  note            text check (char_length(note) <= 140),
  status          public.send_status not null,
  created_at      timestamptz not null default now(),
  opened_at       timestamptz,
  responded_at    timestamptz,
  saved_at        timestamptz,
  constraint sends_not_to_self check (sender_id <> recipient_id),
  constraint sends_kind_shape check (
    (kind = 'doc_copy' and snapshot_path is not null and resource_id is null) or
    (kind = 'resource_ref' and snapshot_path is null))
);
create index if not exists sends_recipient  on public.sends(recipient_id, created_at desc);
create index if not exists sends_batch      on public.sends(batch_id);
create index if not exists sends_pair       on public.sends(recipient_id, sender_id) where status = 'request';

create table if not exists public.contacts (
  owner_id    uuid not null references public.profiles(id) on delete cascade,  -- the recipient
  other_id    uuid not null references public.profiles(id) on delete cascade,  -- the sender
  state       public.contact_state not null,
  created_at  timestamptz not null default now(),
  primary key (owner_id, other_id),
  check (owner_id <> other_id)
);

create table if not exists public.privacy_settings (
  profile_id    uuid primary key references public.profiles(id) on delete cascade,
  who_can_send  public.who_can_send not null default 'anyone',   -- FR-SND-07 "Anyone (the default)"
  updated_at    timestamptz not null default now()
);

-- -----------------------------------------------------------------------------
-- 2. RLS on every table + grants. Writes only through svc_* (service_role),
--    except a member's own privacy_settings row.
-- -----------------------------------------------------------------------------
alter table public.send_batches     enable row level security;
alter table public.sends            enable row level security;
alter table public.contacts         enable row level security;
alter table public.privacy_settings enable row level security;

-- AC-SND-sec: a member reads only sends addressed to them, and only the states
-- they should see. Declined and unsent rows disappear for them.
drop policy if exists sends_read_recipient on public.sends;
create policy sends_read_recipient on public.sends for select to authenticated
  using (recipient_id = (select auth.uid()) and status in ('request', 'delivered', 'saved'));

drop policy if exists contacts_select_own on public.contacts;
create policy contacts_select_own on public.contacts for select to authenticated
  using (owner_id = (select auth.uid()));

drop policy if exists privacy_select_own on public.privacy_settings;
drop policy if exists privacy_insert_own on public.privacy_settings;
drop policy if exists privacy_update_own on public.privacy_settings;
create policy privacy_select_own on public.privacy_settings for select to authenticated
  using (profile_id = (select auth.uid()));
create policy privacy_insert_own on public.privacy_settings for insert to authenticated
  with check (profile_id = (select auth.uid()));
create policy privacy_update_own on public.privacy_settings for update to authenticated
  using (profile_id = (select auth.uid())) with check (profile_id = (select auth.uid()));

revoke all on public.send_batches, public.sends, public.contacts, public.privacy_settings
  from public, anon, authenticated;
-- Recipient columns only: no batch_id (unsend handle), no snapshot_path (R2 key).
grant select (id, sender_id, recipient_id, kind, title, page_count, size_bytes, resource_id,
              note, status, created_at, opened_at, saved_at)
  on public.sends to authenticated;
grant select on public.contacts to authenticated;
grant select, insert (profile_id, who_can_send), update (profile_id, who_can_send, updated_at)
  on public.privacy_settings to authenticated;
grant all on public.send_batches, public.sends, public.contacts, public.privacy_settings to service_role;

create or replace function public.tg_privacy_settings_touch()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;
drop trigger if exists privacy_settings_touch on public.privacy_settings;
create trigger privacy_settings_touch before update on public.privacy_settings
  for each row execute function public.tg_privacy_settings_touch();

-- -----------------------------------------------------------------------------
-- 3. svc_send (send_file core). p_payload:
--   { kind, handles: text[] (no "@" needed), note?,
--     doc_copy:     title, page_count, size_bytes (measured on R2 by send_file)
--     resource_ref: resource_id }
-- Returns { ok, batch_id, sent: [handle], refused: [{handle, reason}],
--           copies: [{send_id, key}] }. `copies` is for send_file only (which
-- R2 keys to write); send_file never forwards it. `sent` holds no per-person
-- status, so a block or a pending request is never revealed to the sender.
-- -----------------------------------------------------------------------------
create or replace function public.svc_send(p_sender uuid, p_payload jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  me          public.profiles%rowtype;
  v_kind      public.send_kind;
  v_resource  uuid;
  v_title     text;
  v_pages     int;
  v_size      bigint;
  v_note      text := nullif(btrim(coalesce(p_payload->>'note', '')), '');
  v_handles   text[];
  v_h         text;
  v_batch     uuid := gen_random_uuid();
  v_rcpt      uuid;
  v_rcpt_h    text;
  v_contact   public.contact_state;
  v_who       public.who_can_send;
  v_status    public.send_status;
  v_id        uuid;
  v_key       text;
  v_sent      jsonb := '[]'::jsonb;
  v_refused   jsonb := '[]'::jsonb;
  v_copies    jsonb := '[]'::jsonb;
  v_reached   int := 0;   -- recipients told "sent" (including silent blocks)
begin
  begin
    v_kind := (p_payload->>'kind')::public.send_kind;
  exception when others then
    return jsonb_build_object('ok', false, 'error', 'bad_request');
  end;

  -- The row lock serialises one sender's sends, so the daily limit can't be raced.
  select * into me from public.profiles where id = p_sender and deleted_at is null for update;
  if not found or me.handle is null or btrim(me.handle) = '' then
    return jsonb_build_object('ok', false, 'error', 'tag_required');           -- FR-SND-01
  end if;
  if me.send_paused or me.trust = 'suspended' then
    return jsonb_build_object('ok', false, 'error', 'sending_paused');         -- FR-SND-07 Uphold
  end if;

  -- Handles: bare, lower-case, de-duplicated, order kept.
  select coalesce(array_agg(h order by ord), '{}') into v_handles from (
    select distinct on (lower(ltrim(btrim(x), '@'))) lower(ltrim(btrim(x), '@')) as h, ord
      from jsonb_array_elements_text(coalesce(p_payload->'handles', '[]'::jsonb)) with ordinality as t(x, ord)
     where ltrim(btrim(x), '@') <> ''
     order by lower(ltrim(btrim(x), '@')), ord) d;
  if cardinality(v_handles) not between 1 and 10 then
    return jsonb_build_object('ok', false, 'error', 'recipients_1_to_10');     -- FR-SND-01
  end if;
  if v_note is not null and char_length(v_note) > 140 then
    return jsonb_build_object('ok', false, 'error', 'bad_request');
  end if;

  -- FR-SND-08 / AC-SND-08: the 31st send in 24 h is refused.
  if (select count(*) from public.send_batches
       where sender_id = p_sender and created_at > now() - interval '24 hours') >= 30 then
    return jsonb_build_object('ok', false, 'error', 'daily_limit');
  end if;

  if v_kind = 'resource_ref' then
    v_resource := nullif(p_payload->>'resource_id', '')::uuid;
    select r.title, greatest(r.page_count, 1), greatest(r.size_bytes, 1)
      into v_title, v_pages, v_size
      from public.resources r
     where r.id = v_resource and r.status = 'live' and r.permission = 'granted';
    if not found then return jsonb_build_object('ok', false, 'error', 'resource_unavailable'); end if;
    v_title := left(v_title, 140);
    v_pages := least(v_pages, 300);
    v_size  := least(v_size, 52428800);
  else
    v_title := btrim(coalesce(p_payload->>'title', ''));
    v_pages := (p_payload->>'page_count')::int;
    v_size  := (p_payload->>'size_bytes')::bigint;
    if char_length(v_title) not between 1 and 140 or v_pages is null or v_pages not between 1 and 300
       or v_size is null or v_size not between 1 and 52428800 then
      return jsonb_build_object('ok', false, 'error', 'bad_request');
    end if;
  end if;

  insert into public.send_batches(id, sender_id, kind, title, page_count, size_bytes, resource_id, note, asked)
  values (v_batch, p_sender, v_kind, v_title, v_pages, v_size, v_resource, v_note, cardinality(v_handles));

  foreach v_h in array v_handles loop
    -- Case-insensitive, "@" optional. If two stored handles collide, the exact
    -- spelling wins, then the oldest account.
    select p.id, ltrim(p.handle, '@') into v_rcpt, v_rcpt_h
      from public.profiles p
     where p.deleted_at is null and p.handle is not null
       and lower(ltrim(p.handle, '@')) = v_h
     order by (ltrim(p.handle, '@') = v_h) desc, p.created_at
     limit 1;
    if v_rcpt is null or v_rcpt = p_sender then
      v_refused := v_refused || jsonb_build_object('handle', v_h, 'reason', 'no_such_handle');
      v_rcpt := null;
      continue;
    end if;

    select c.state into v_contact from public.contacts c where c.owner_id = v_rcpt and c.other_id = p_sender;
    select s.who_can_send into v_who from public.privacy_settings s where s.profile_id = v_rcpt;
    v_who := coalesce(v_who, 'anyone');

    if v_contact = 'blocked' then
      -- AC-SND-07: never reaches them, and the sender isn't told.
      v_sent := v_sent || to_jsonb(v_rcpt_h);
      v_reached := v_reached + 1;
    elsif v_who = 'none' or (v_who = 'accepted' and v_contact is distinct from 'accepted') then
      v_refused := v_refused || jsonb_build_object('handle', v_rcpt_h, 'reason', 'not_accepting');
    else
      v_status := case when v_contact = 'accepted' then 'delivered' else 'request' end;  -- AC-SND-04
      v_id := gen_random_uuid();
      v_key := case when v_kind = 'doc_copy' then 'sends/' || v_rcpt || '/' || v_id || '.pdf' end;
      insert into public.sends(id, batch_id, sender_id, recipient_id, kind, title, page_count, size_bytes,
                               snapshot_path, resource_id, note, status)
      values (v_id, v_batch, p_sender, v_rcpt, v_kind, v_title, v_pages, v_size,
              v_key, case when v_kind = 'resource_ref' then v_resource end, v_note, v_status);
      if v_key is not null then
        v_copies := v_copies || jsonb_build_object('send_id', v_id, 'key', v_key);
      end if;
      v_sent := v_sent || to_jsonb(v_rcpt_h);
      v_reached := v_reached + 1;
    end if;
    v_rcpt := null; v_contact := null; v_who := null;
  end loop;

  if v_reached = 0 then
    -- Nobody could take it: the tap doesn't count against the daily limit.
    delete from public.send_batches where id = v_batch;
    return jsonb_build_object('ok', false, 'error', 'nobody_reached', 'refused', v_refused);
  end if;

  -- FR-SND-09: sends never touch points_ledger.
  return jsonb_build_object('ok', true, 'batch_id', v_batch, 'sent', v_sent,
                            'refused', v_refused, 'copies', v_copies);
end $$;

-- send_file calls this when an R2 copy fails: the batch never happened.
create or replace function public.svc_send_abort(p_sender uuid, p_batch uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  delete from public.send_batches where id = p_batch and sender_id = p_sender;  -- sends cascade
  return jsonb_build_object('ok', found);
end $$;

-- -----------------------------------------------------------------------------
-- 4. svc_unsend (FR-SND-08, AC-SND-08, S43 "Unsend"). Unsends every row of the
-- batch the recipient hasn't saved. Returns the R2 keys unsend must delete and
-- the handles that already saved it ("@tolu already saved this, so it can't be
-- unsent"). Declined rows count as unsent in the answer (no decline leak).
-- -----------------------------------------------------------------------------
create or replace function public.svc_unsend(p_sender uuid, p_batch uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_keys jsonb; v_saved jsonb;
begin
  if not exists (select 1 from public.send_batches where id = p_batch and sender_id = p_sender) then
    return jsonb_build_object('ok', false, 'error', 'not_found');
  end if;
  select coalesce(jsonb_agg(ltrim(p.handle, '@') order by p.handle), '[]'::jsonb) into v_saved
    from public.sends s join public.profiles p on p.id = s.recipient_id
   where s.batch_id = p_batch and s.status = 'saved';
  with u as (
    update public.sends set status = 'unsent', responded_at = coalesce(responded_at, now())
     where batch_id = p_batch and sender_id = p_sender and status in ('request', 'delivered')
    returning snapshot_path)
  select coalesce(jsonb_agg(snapshot_path) filter (where snapshot_path is not null), '[]'::jsonb) into v_keys from u;
  -- Declined copies were already deleted by respond_request; their keys aren't needed here.
  return jsonb_build_object('ok', true, 'delete_keys', v_keys, 'saved_by', v_saved);
end $$;

-- -----------------------------------------------------------------------------
-- 5. svc_respond_request (S17 Accept / Decline / Block, S16 Save, S62 Unblock).
--   accept  : that request → delivered; sender becomes accepted (AC-SND-04)
--   decline : every pending request from that sender → declined (silent, AC-SND-04c)
--   block   : decline + contact = blocked (AC-SND-07). Items that already
--             arrived from them stay; only future sends stop.
--   save    : delivered → saved (ends the Unsend window, FR-SND-05/08)
--   unblock : p_other's block removed (S62 Blocked handles)
-- Returns { ok, delete_keys } so respond_request can remove declined copies from R2.
-- -----------------------------------------------------------------------------
create or replace function public.svc_respond_request(p_recipient uuid, p_action text,
                                                      p_send uuid default null, p_other uuid default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare s public.sends%rowtype; v_keys jsonb := '[]'::jsonb;
begin
  if p_action = 'unblock' then
    delete from public.contacts where owner_id = p_recipient and other_id = p_other and state = 'blocked';
    return jsonb_build_object('ok', true, 'delete_keys', v_keys);
  end if;

  if p_action = 'save' then
    update public.sends set status = 'saved', saved_at = coalesce(saved_at, now()), opened_at = coalesce(opened_at, now())
     where id = p_send and recipient_id = p_recipient and status in ('delivered', 'saved');
    if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
    return jsonb_build_object('ok', true, 'delete_keys', v_keys);
  end if;

  if p_action not in ('accept', 'decline', 'block') then
    return jsonb_build_object('ok', false, 'error', 'bad_action');
  end if;
  select * into s from public.sends where id = p_send and recipient_id = p_recipient and status = 'request' for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;

  if p_action = 'accept' then
    -- Accepting one accepts the person: their other pending requests arrive too.
    update public.sends set status = 'delivered', responded_at = now()
     where recipient_id = p_recipient and sender_id = s.sender_id and status = 'request';
    insert into public.contacts(owner_id, other_id, state) values (p_recipient, s.sender_id, 'accepted')
      on conflict (owner_id, other_id) do update set state = 'accepted';
  else
    with d as (
      update public.sends set status = 'declined', responded_at = now()
       where recipient_id = p_recipient and sender_id = s.sender_id and status = 'request'
      returning snapshot_path)
    select coalesce(jsonb_agg(snapshot_path) filter (where snapshot_path is not null), '[]'::jsonb) into v_keys from d;
    if p_action = 'block' then
      insert into public.contacts(owner_id, other_id, state) values (p_recipient, s.sender_id, 'blocked')
        on conflict (owner_id, other_id) do update set state = 'blocked';
    end if;
  end if;
  return jsonb_build_object('ok', true, 'delete_keys', v_keys);
end $$;

-- -----------------------------------------------------------------------------
-- 6. get_send_url: a short-lived signed link, for the recipient only, once the
-- item is delivered (never for a request, never for anyone else).
-- -----------------------------------------------------------------------------
create or replace function public.get_send_url(p_send uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare s public.sends%rowtype; v_key text;
begin
  select * into s from public.sends
   where id = p_send and recipient_id = (select auth.uid()) and status in ('delivered', 'saved');
  if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;

  if s.kind = 'doc_copy' then
    v_key := s.snapshot_path;
  else
    -- FR-SND-03: a reference follows the resource; private or removed → "No longer available".
    select r.pdf_path into v_key from public.resources r
     where r.id = s.resource_id and r.status = 'live' and r.permission = 'granted';
    if v_key is null or btrim(v_key) = '' then
      return jsonb_build_object('ok', false, 'error', 'unavailable');
    end if;
  end if;

  update public.sends set opened_at = coalesce(opened_at, now()) where id = s.id;
  return jsonb_build_object('ok', true, 'url', public.sign_r2_url(v_key, 600), 'kind', s.kind,
                            'resource_id', s.resource_id, 'title', s.title,
                            'page_count', s.page_count, 'size_bytes', s.size_bytes);
end $$;

-- -----------------------------------------------------------------------------
-- 7. Function grants: svc_* only service_role; get_send_url members only.
-- -----------------------------------------------------------------------------
revoke all on function public.svc_send(uuid, jsonb)                        from public, anon, authenticated;
revoke all on function public.svc_send_abort(uuid, uuid)                   from public, anon, authenticated;
revoke all on function public.svc_unsend(uuid, uuid)                       from public, anon, authenticated;
revoke all on function public.svc_respond_request(uuid, text, uuid, uuid)  from public, anon, authenticated;
revoke all on function public.get_send_url(uuid)                           from public, anon;
revoke all on function public.tg_privacy_settings_touch()                  from public, anon, authenticated;
grant execute on function public.svc_send(uuid, jsonb)                       to service_role;
grant execute on function public.svc_send_abort(uuid, uuid)                  to service_role;
grant execute on function public.svc_unsend(uuid, uuid)                      to service_role;
grant execute on function public.svc_respond_request(uuid, text, uuid, uuid) to service_role;
grant execute on function public.get_send_url(uuid)                          to authenticated;

commit;

-- After COMMIT, have PostgREST pick up the new tables and RPCs:
-- notify pgrst, 'reload schema';

-- =============================================================================
-- ROLLBACK (run only if you want sends gone; deletes every send, block and setting):
-- begin;
--   drop function if exists public.get_send_url(uuid);
--   drop function if exists public.svc_respond_request(uuid, text, uuid, uuid);
--   drop function if exists public.svc_unsend(uuid, uuid);
--   drop function if exists public.svc_send_abort(uuid, uuid);
--   drop function if exists public.svc_send(uuid, jsonb);
--   drop table if exists public.sends;
--   drop table if exists public.send_batches;
--   drop table if exists public.contacts;
--   drop table if exists public.privacy_settings;
--   drop function if exists public.tg_privacy_settings_touch();
-- commit;
-- (The enums were already on live before this patch; leave them.)
-- R2 objects under sends/ are not removed by SQL; delete that prefix in the
-- Cloudflare dashboard if you roll back.
-- =============================================================================

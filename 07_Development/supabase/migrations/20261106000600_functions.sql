-- =============================================================================
-- Plix · migration 0600 · database functions.
--   Part A: client RPCs (names from ARCH §7 "Functions (names proposed)").
--   Part B: server-only `svc_*` functions. EXECUTE is granted to service_role
--           only (migration 0700). Edge Functions are the only callers, so the
--           rules run in one transaction (fair play, limits, thresholds).
-- All SECURITY DEFINER functions pin search_path = '' (TF §8).
-- NOT RUN (see 0100 header).
-- =============================================================================

-- =========================== Part A: client RPCs ============================

-- S06: handle uniqueness ignoring case + 3 suggestions (AC-ONB-07, ARCH check_handle()).
create or replace function public.check_handle(p_handle text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  v_base text := left(regexp_replace(coalesce(p_handle, ''), '[^A-Za-z0-9_]', '', 'g'), 20);
  v_valid boolean := coalesce(p_handle, '') ~ '^[A-Za-z0-9_]{3,24}$';
  v_taken boolean;
  v_suggestions text[] := '{}';
  v_candidate text;
  i int := 0;
begin
  select exists (select 1 from public.profiles p where p.handle = p_handle::extensions.citext) into v_taken;
  if v_valid and not v_taken then
    return jsonb_build_object('valid', true, 'available', true, 'suggestions', '[]'::jsonb);
  end if;
  if char_length(v_base) < 3 then v_base := v_base || 'plix'; end if;
  while coalesce(array_length(v_suggestions, 1), 0) < 3 and i < 40 loop
    i := i + 1;
    v_candidate := case
      when i = 1 then v_base || '_'
      when i = 2 then v_base || '_' || (10 + floor(random() * 90))::int
      else v_base || (100 + floor(random() * 900))::int
    end;
    if v_candidate ~ '^[A-Za-z0-9_]{3,24}$'
       and not exists (select 1 from public.profiles p where p.handle = v_candidate::extensions.citext)
       and not (v_candidate = any(v_suggestions)) then
      v_suggestions := v_suggestions || v_candidate;
    end if;
  end loop;
  return jsonb_build_object('valid', v_valid, 'available', false, 'suggestions', to_jsonb(v_suggestions));
end $$;

-- S31: search (FR-EXP-02/03, AC-EXP-02). Course codes match normalised.
-- The person's university ranks results higher but never filters them.
-- SECURITY INVOKER: resources RLS already limits rows to live ones.
create or replace function public.search_resources(
  p_query text,
  p_type public.resource_type default null,
  p_subject uuid default null,
  p_institution uuid default null,       -- the filter chip (FR-EXP-03): this one DOES filter
  p_level text default null,
  p_year smallint default null,
  p_my_institution uuid default null,    -- the person's own university: ranks only (FR-EXP-02)
  p_limit int default 30,
  p_offset int default 0)
returns table (
  id uuid, type public.resource_type, title text, course_code_display text, subject_id uuid,
  institution_id uuid, page_count int, size_bytes bigint, thumb_path text,
  publisher_id uuid, publisher_handle text, publisher_emoji text, publisher_colour text,
  download_count int, published_at timestamptz)
language sql stable security invoker set search_path = '' as $$
  with q as (
    select nullif(trim(coalesce(p_query, '')), '') as raw,
           public.normalise_course_code(p_query) as code,
           case when nullif(trim(coalesce(p_query, '')), '') is null then null
                else websearch_to_tsquery('simple', p_query) end as tsq
  )
  select r.id, r.type, r.title, r.course_code_display, r.subject_id, r.institution_id,
         r.page_count, r.size_bytes, r.thumb_path,
         r.publisher_id, pp.handle, pp.emoji, pp.avatar_colour,
         r.download_count, r.published_at
    from public.resources r
    cross join q
    left join public.public_profiles pp on pp.id = r.publisher_id
    left join public.subjects s on s.id = r.subject_id
    left join public.institutions i on i.id = r.institution_id
   where r.status = 'live'
     and (p_type is null or r.type = p_type)
     and (p_subject is null or r.subject_id = p_subject)
     and (p_institution is null or r.institution_id = p_institution)
     and (p_level is null or r.level = p_level)
     and (p_year is null or r.year = p_year)
     and (q.raw is null
          or r.course_code_norm = q.code                                  -- "mth101" = "MTH 101"
          or r.search @@ q.tsq                                            -- title, course code
          or s.name ilike '%' || q.raw || '%'                             -- subject
          or i.name ilike '%' || q.raw || '%' or i.short_name ilike q.raw -- university
          or pp.handle ilike ltrim(q.raw, '@') || '%')                    -- uploader handle
   order by coalesce(p_my_institution is not null and r.institution_id = p_my_institution, false) desc,
            coalesce(r.course_code_norm = q.code, false) desc,
            ts_rank(r.search, coalesce(q.tsq, ''::tsquery)) desc,
            r.published_at desc
   limit least(greatest(p_limit, 1), 50) offset greatest(p_offset, 0)
$$;

-- S60, S62, ICON: my running totals and ranks (ARCH my_totals()).
create or replace function public.my_totals()
returns jsonb language sql stable security invoker set search_path = '' as $$
  select jsonb_build_object(
    'published_total', coalesce(t.published_total, 0),
    'helped_total',    coalesce(t.helped_total, 0),
    'sent_total',      coalesce(t.sent_total, 0),
    'pages_total',     coalesce(t.pages_total, 0),
    'icons_earned',    coalesce(to_jsonb(t.icons_earned), '[]'::jsonb),
    'points',          coalesce(a.points, 0),
    'rank',            a.rank,
    'points_month',    coalesce(m.points, 0),
    'rank_month',      m.rank)
  from (select (select auth.uid()) as uid) me
  left join public.earned_totals t on t.profile_id = me.uid
  left join public.leaderboard_all_time a on a.profile_id = me.uid
  left join public.leaderboard_month m on m.profile_id = me.uid
  where me.uid is not null
$$;

-- S12 ⋯ / S60 row: Make private (FR-PUB-01, AC-PUB-01, AC-LDB-03b).
-- No points_ledger row; earned_totals untouched. Saved rows and sent
-- references then show "No longer available" because RLS stops returning the row.
-- ASSUMED: only live, in-review and needs-a-fix resources can be made private.
-- Hidden and removed ones stay with moderation.
create or replace function public.make_private(p_resource uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_uid uuid := (select auth.uid()); v_status public.resource_status;
begin
  if v_uid is null then raise exception 'sign_in_required'; end if;
  update public.resources r set status = 'private', status_reason = null
   where r.id = p_resource and r.publisher_id = v_uid and r.status in ('live', 'in_review', 'needs_fix')
  returning r.status into v_status;
  if v_status is null then
    return jsonb_build_object('ok', false, 'error', 'not_allowed');
  end if;
  return jsonb_build_object('ok', true, 'status', v_status);
end $$;

-- S17: Accept / Decline / Block (FR-SND-04/07, AC-SND-04, AC-SND-04c).
-- Decline is silent: nothing is sent back to the sender.
create or replace function public.respond_request(p_send uuid, p_action text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_uid uuid := (select auth.uid()); s public.sends%rowtype;
begin
  if p_action not in ('accept', 'decline', 'block') then raise exception 'bad_action'; end if;
  select * into s from public.sends where id = p_send and recipient_id = v_uid and status = 'request' for update;
  if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;

  if p_action = 'accept' then
    update public.sends set status = 'delivered', responded_at = now() where id = s.id;
    insert into public.contacts(owner_id, other_id, state) values (v_uid, s.sender_id, 'accepted')
      on conflict (owner_id, other_id) do update set state = 'accepted';
  else
    -- Decline and Block both decline every pending request from that sender.
    update public.sends set status = 'declined', responded_at = now()
     where recipient_id = v_uid and sender_id = s.sender_id and status = 'request';
    if p_action = 'block' then
      insert into public.contacts(owner_id, other_id, state) values (v_uid, s.sender_id, 'blocked')
        on conflict (owner_id, other_id) do update set state = 'blocked';
    end if;
  end if;
  return jsonb_build_object('ok', true);
end $$;

-- S16 [Save to my Library] (FR-SND-05). The copy becomes a local document on
-- the phone; the server only records it, which ends the Unsend window (FR-SND-08).
create or replace function public.mark_send_saved(p_send uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  update public.sends set status = 'saved', saved_at = now(), opened_at = coalesce(opened_at, now())
   where id = p_send and recipient_id = (select auth.uid()) and status in ('delivered', 'saved');
  return jsonb_build_object('ok', found);
end $$;

create or replace function public.mark_send_opened(p_send uuid)
returns void language sql security definer set search_path = '' as $$
  update public.sends set opened_at = coalesce(opened_at, now())
   where id = p_send and recipient_id = (select auth.uid()) and status in ('delivered', 'saved');
$$;

-- W01 share page data (FR-SHR-02, AC-SHR-02b). Callable by anon from Next.js.
-- 'live' → the preview; 'unavailable' → "This resource is no longer
-- available."; 'not_found' → 404. Never returns a real name or email (AC-PRF-03).
create or replace function public.share_page(p_slug text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v jsonb;
begin
  select case when r.status = 'live' then jsonb_build_object(
           'state', 'live', 'resource_id', r.id, 'title', r.title, 'type', r.type,
           'course_code', r.course_code_display, 'page_count', r.page_count,
           'size_bytes', r.size_bytes, 'thumb_path', r.thumb_path,
           'handle', pp.handle, 'emoji', pp.emoji, 'avatar_colour', pp.avatar_colour)
         else jsonb_build_object('state', 'unavailable') end
    into v
    from public.share_links l
    join public.resources r on r.id = l.resource_id
    left join public.public_profiles pp on pp.id = r.publisher_id
   where l.slug = p_slug;
  if v is null then return jsonb_build_object('state', 'not_found'); end if;
  update public.share_links set visits = visits + 1 where slug = p_slug;   -- PRD §10 share_links.visits
  return v;
end $$;

-- First launch after a shared link (FR-SHR-03, PRD §10 share_links.installs).
-- ASSUMED: the app calls this once, after reading the Play Install Referrer.
create or replace function public.record_share_install(p_slug text)
returns void language sql security definer set search_path = '' as $$
  update public.share_links set installs = installs + 1 where slug = p_slug;
$$;

-- ========================= Part B: server-only svc_* ========================

-- FR-LDB-04 farm check. "Installs that look like a farm (new installs that
-- only open one uploader's work) are excluded." ASSUMED thresholds: an install
-- under 7 days old that has opened 3+ resources, all from one publisher.
-- A single open never makes an install suspect (a fresher opening one past
-- question is the hero user). OPEN Q4.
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

-- Un-count an install's earlier opens once it is judged a farm. Points
-- already awarded stay until an admin reverses them in A03; the lifetime
-- helped total never goes down (FR-PRF-06), so this is why OPEN Q4 matters.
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

-- FR-LDB-02 award rule: live, not a duplicate (blocked at publish), passed
-- review OR auto-live with no upheld report for 7 days, more than 2 pages
-- (FR-PUB-09), 5+ distinct counted openers. One point per resource, ever
-- (AC-PUB-01b "no new point" on republish). Idempotent via idempotency_key.
create or replace function public.svc_try_award(p_resource uuid)
returns boolean language plpgsql security definer set search_path = '' as $$
declare r public.resources%rowtype; v_openers int;
begin
  select * into r from public.resources where id = p_resource for update;
  if not found or r.status <> 'live' or r.page_count <= 2 then return false; end if;
  if exists (select 1 from public.points_ledger l where l.resource_id = r.id and l.reason = 'qualified') then
    return false;   -- already earned once (a removed point isn't re-earned by more opens. ASSUMED)
  end if;
  select count(*) into v_openers from public.resource_opens o where o.resource_id = r.id and o.counted;
  if v_openers < 5 then return false; end if;
  if r.went_live_via = 'auto' and (
       r.first_live_at > now() - interval '7 days'
       or exists (select 1 from public.reports rp where rp.resource_id = r.id and rp.status = 'upheld')) then
    -- Decision_Log 2026-11-06 (points timing): AC-LDB-02's "+1 within 15 min"
    -- counts from when the LAST condition is met, so an auto-live resource
    -- gets its point within 15 min of the 7-day mark (svc_award_sweep, every 15 min).
    return false;
  end if;

  insert into public.points_ledger(profile_id, resource_id, delta, reason, idempotency_key, created_by)
  values (r.publisher_id, r.id, 1, 'qualified', 'qualified:' || r.id, 'system')
  on conflict (idempotency_key) do nothing;
  if not found then return false; end if;

  update public.resources set qualified_at = now() where id = r.id;
  -- Tier 3 (FR-LDB-07): moment + push. The Blep fold-in is a display rule in the app (FR-PRF-06).
  insert into public.moments(profile_id, kind, ref_id, data)
    values (r.publisher_id, 'helped', r.id, jsonb_build_object('title', r.title, 'openers', v_openers))
    on conflict do nothing;
  perform public.svc_enqueue_push(r.publisher_id, 'helped', jsonb_build_object('resource_id', r.id, 'title', r.title));
  return true;
end $$;

-- Cron sweep for auto-live resources crossing the 7-day line (FR-LDB-02).
-- Runs every 15 minutes (0800), which meets AC-LDB-02 counted from the last
-- condition met (Decision_Log 2026-11-06, points timing).
create or replace function public.svc_award_sweep()
returns int language plpgsql security definer set search_path = '' as $$
declare v_id uuid; n int := 0;
begin
  for v_id in
    select r.id from public.resources r
     where r.status = 'live' and r.went_live_via = 'auto' and r.qualified_at is null
       and r.distinct_openers >= 5 and r.first_live_at <= now() - interval '7 days'
  loop
    if public.svc_try_award(v_id) then n := n + 1; end if;
  end loop;
  return n;
end $$;

-- record_open (ARCH): one row per resource and opener, then the award check.
-- Called by the record_open Edge Function, which then signs the download URL.
create or replace function public.svc_record_open(p_resource uuid, p_profile uuid, p_install uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  r public.resources%rowtype;
  v_key text;
  v_counted boolean := true;
  v_reason text;
  v_new_pair int;
begin
  if p_profile is null and p_install is null then raise exception 'opener_required'; end if;
  select * into r from public.resources where id = p_resource for update;
  if not found or r.status <> 'live' then
    return jsonb_build_object('ok', false, 'error', 'unavailable');   -- AC-MOD-05, AC-LDB-02b
  end if;
  update public.resources set download_count = download_count + 1 where id = r.id;

  if p_install is not null then
    insert into public.installs(install_id) values (p_install)
      on conflict (install_id) do update set last_seen = now();
    if p_profile is not null then
      update public.installs set profile_id = p_profile where install_id = p_install and profile_id is null;
    end if;
  end if;

  if p_profile is not null and p_profile = r.publisher_id then
    return jsonb_build_object('ok', true, 'counted', false, 'reason', 'self');  -- ASSUMED: own opens never count
  end if;

  -- FR-LDB-04: per signed-in member, else per install. ASSUMED: someone who
  -- opened as a guest and again after signing in on the same phone counts once.
  v_key := case when p_profile is not null then 'm:' || p_profile else 'i:' || p_install end;
  if exists (select 1 from public.resource_opens o
              where o.resource_id = r.id
                and (o.opener_key = v_key
                     or (p_install is not null and o.install_id = p_install)
                     or (p_profile is not null and o.profile_id = p_profile))) then
    return jsonb_build_object('ok', true, 'counted', false, 'reason', 'repeat');   -- AC-LDB-02 "counts once"
  end if;

  -- Inserted as not counted; it only counts once the farm check passes.
  insert into public.resource_opens(resource_id, opener_key, profile_id, install_id, counted)
  values (r.id, v_key, p_profile, p_install, false);

  if p_profile is null and (
       exists (select 1 from public.installs i where i.install_id = p_install and i.farm_suspect)
       or public.svc_install_is_farm_suspect(p_install)) then
    perform public.svc_flag_farm_install(p_install);    -- un-counts this install's earlier opens too
    update public.resource_opens set excluded_reason = 'farm_check'
     where resource_id = r.id and opener_key = v_key;
    return jsonb_build_object('ok', true, 'counted', false, 'reason', 'farm_check');
  end if;

  update public.resource_opens set counted = true where resource_id = r.id and opener_key = v_key;
  update public.resources set distinct_openers = distinct_openers + 1 where id = r.id;

  -- Lifetime "helped" (AC-PRF-01): distinct people across all of the publisher's resources.
  insert into public.helped_pairs(publisher_id, opener_key) values (r.publisher_id, v_key)
    on conflict do nothing;
  get diagnostics v_new_pair = row_count;
  if v_new_pair > 0 then
    perform public.svc_bump_totals(r.publisher_id, p_helped => 1);
  end if;

  return jsonb_build_object('ok', true, 'counted', true, 'awarded', public.svc_try_award(r.id));
end $$;

-- Reverse a point (FR-LDB-03, FR-MOD-06, AC-LDB-03). Writes a −1 row only if
-- the resource currently holds its point.
create or replace function public.svc_reverse_point(
  p_resource uuid, p_reason public.ledger_reason, p_admin uuid default null, p_note text default null)
returns boolean language plpgsql security definer set search_path = '' as $$
declare v_net int; v_publisher uuid; v_n int;
begin
  if p_reason not in ('moderation_removed', 'report_upheld', 'takedown', 'admin_reversal') then
    raise exception 'not a reversal reason';
  end if;
  select coalesce(sum(delta), 0), count(*) into v_net, v_n from public.points_ledger where resource_id = p_resource;
  if v_net < 1 then return false; end if;
  select publisher_id into v_publisher from public.resources where id = p_resource;
  insert into public.points_ledger(profile_id, resource_id, delta, reason, idempotency_key, created_by, admin_id, note)
  values (v_publisher, p_resource, -1, p_reason, p_reason || ':' || p_resource || ':' || v_n,
          case when p_admin is null then 'system' else 'admin' end, p_admin, p_note);
  return true;
end $$;

-- Trust (PRD §3; FR-MOD-01; FR-MOD-06). ASSUMED: a suspension sticks until an
-- admin lifts it, and trust is never regained after an upheld report (§3
-- "no upheld reports"). OPEN Q11.
create or replace function public.svc_recompute_trust(p_profile uuid)
returns public.trust_level language plpgsql security definer set search_path = '' as $$
declare v public.trust_level;
begin
  update public.profiles p set trust = case
      when p.upheld_count >= 3 or p.trust = 'suspended' then 'suspended'::public.trust_level
      when p.upheld_count = 0 and p.approved_count >= 3 then 'trusted'::public.trust_level
      else 'new'::public.trust_level end
   where p.id = p_profile
  returning p.trust into v;
  return v;
end $$;

-- publish_resource core (FR-PUB-01..09, FR-MOD-01). The Edge Function has
-- already authenticated the caller, validated the payload and copied the
-- staged PDF to resources/by-hash/{sha256}.pdf.
create or replace function public.svc_publish(
  p_publisher uuid,
  p_payload jsonb)   -- keys: resource_id?, type, title, subject_id, course_code?, institution_id?, level?, year?,
                     -- licence?, source_url?, sha256, pdf_path, thumb_path?, page_count, size_bytes,
                     -- source_document_id?, ack_near_duplicate?
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles%rowtype;
  d public.resources%rowtype;
  v_type public.resource_type := (p_payload->>'type')::public.resource_type;
  v_sha text := p_payload->>'sha256';
  v_update uuid := nullif(p_payload->>'resource_id', '')::uuid;
  v_status public.resource_status;
  v_via text;
  v_id uuid;
  v_slug text;
  v_near uuid;
begin
  select * into me from public.profiles where id = p_publisher and deleted_at is null for update;
  if not found then return jsonb_build_object('outcome', 'no_profile'); end if;
  if me.trust = 'suspended' then return jsonb_build_object('outcome', 'suspended'); end if;   -- FS S40, FR-MOD-06

  -- FR-PUB-09 / AC-PUB-09: 20 a day. ASSUMED rolling 24 h, restores and updates included.
  if (select count(*) from public.resource_versions v join public.resources r on r.id = v.resource_id
       where r.publisher_id = p_publisher and v.created_at > now() - interval '24 hours') >= 20 then
    return jsonb_build_object('outcome', 'rate_limited');
  end if;

  -- FR-PUB-07 / AC-PUB-07: exact hash. The publisher's own private copy is restored (AC-PUB-01b).
  select r.* into d from public.resources r
   where r.sha256 = v_sha
      or r.id = (select v.resource_id from public.resource_versions v where v.sha256 = v_sha limit 1)
   limit 1;
  if found then
    if d.publisher_id = p_publisher and d.status = 'private' then
      v_update := d.id;   -- restore path: same ID, same slug, no new point
    elsif d.publisher_id = p_publisher and (v_update is null or v_update <> d.id) then
      return jsonb_build_object('outcome', 'already_published', 'existing_resource_id', d.id);
    elsif d.publisher_id <> p_publisher then
      return jsonb_build_object('outcome', 'duplicate',
        'existing_resource_id', case when d.status = 'live' then d.id end);   -- "Someone already shared this. View it."
    end if;
  end if;

  -- FR-PUB-07 near-duplicate warning: same course and type, similar title. ASSUMED similarity ≥ 0.6.
  if v_update is null and not coalesce((p_payload->>'ack_near_duplicate')::boolean, false)
     and public.normalise_course_code(p_payload->>'course_code') is not null then
    select r.id into v_near from public.resources r
     where r.status = 'live' and r.type = v_type
       and r.course_code_norm = public.normalise_course_code(p_payload->>'course_code')
       and extensions.similarity(lower(r.title), lower(p_payload->>'title')) >= 0.6
     limit 1;
    if v_near is not null then
      return jsonb_build_object('outcome', 'near_duplicate', 'existing_resource_id', v_near);
    end if;
  end if;

  -- Routing (FR-MOD-01, FR-PUB-04, AC-MOD-01, AC-PUB-04): textbooks always
  -- reviewed; trusted members go live; everyone else is reviewed.
  if v_type = 'textbook' or me.trust <> 'trusted' then
    v_status := 'in_review'; v_via := null;
  else
    v_status := 'live'; v_via := 'auto';
  end if;

  if v_update is not null then
    -- Restore after Make private, or "Update published version" (FR-PUB-06).
    -- ASSUMED: hidden and removed resources can't be updated or restored by the publisher.
    update public.resources r set
      type = v_type,
      title = p_payload->>'title',
      subject_id = (p_payload->>'subject_id')::uuid,
      course_code_display = nullif(p_payload->>'course_code', ''),
      institution_id = nullif(p_payload->>'institution_id', '')::uuid,
      level = nullif(p_payload->>'level', ''),
      year = nullif(p_payload->>'year', '')::smallint,
      licence = nullif(p_payload->>'licence', '')::public.licence_kind,
      source_url = nullif(p_payload->>'source_url', ''),
      sha256 = v_sha,
      pdf_path = p_payload->>'pdf_path',
      thumb_path = coalesce(nullif(p_payload->>'thumb_path', ''), r.thumb_path),
      page_count = (p_payload->>'page_count')::int,
      size_bytes = (p_payload->>'size_bytes')::bigint,
      status = v_status, status_reason = null,
      went_live_via = coalesce(v_via, r.went_live_via),
      published_at = now()
     where r.id = v_update and r.publisher_id = p_publisher
       and r.status not in ('hidden', 'removed')
    returning r.id into v_id;
    if v_id is null then return jsonb_build_object('outcome', 'not_allowed'); end if;
  else
    insert into public.resources(
      publisher_id, source_document_id, type, title, subject_id, course_code_display, institution_id,
      level, year, licence, source_url, status, went_live_via, sha256, pdf_path, thumb_path,
      page_count, size_bytes)
    values (
      p_publisher, nullif(p_payload->>'source_document_id', '')::uuid, v_type, p_payload->>'title',
      (p_payload->>'subject_id')::uuid, nullif(p_payload->>'course_code', ''),
      nullif(p_payload->>'institution_id', '')::uuid, nullif(p_payload->>'level', ''),
      nullif(p_payload->>'year', '')::smallint, nullif(p_payload->>'licence', '')::public.licence_kind,
      nullif(p_payload->>'source_url', ''), v_status, v_via, v_sha, p_payload->>'pdf_path',
      nullif(p_payload->>'thumb_path', ''), (p_payload->>'page_count')::int, (p_payload->>'size_bytes')::bigint)
    returning id into v_id;

    -- Slug for useplix.app/r/<slug> (FR-SHR-01). ASSUMED format: title words + 6 hex.
    v_slug := trim(both '-' from left(regexp_replace(lower(p_payload->>'title'), '[^a-z0-9]+', '-', 'g'), 40));
    if char_length(v_slug) < 3 then v_slug := 'plix'; end if;
    v_slug := v_slug || '-' || substr(md5(v_id::text || clock_timestamp()::text), 1, 6);
    insert into public.share_links(slug, resource_id) values (v_slug, v_id);
  end if;

  insert into public.resource_versions(resource_id, sha256, pdf_path, page_count, size_bytes)
  values (v_id, v_sha, p_payload->>'pdf_path', (p_payload->>'page_count')::int, (p_payload->>'size_bytes')::bigint);

  select slug into v_slug from public.share_links where resource_id = v_id;
  return jsonb_build_object('outcome', v_status, 'resource_id', v_id, 'slug', v_slug,
                            'restored', coalesce(d.id = v_id, false));
end $$;

-- report_resource core (FR-MOD-02/03, FR-SND-07, AC-MOD-03, AC-SND-07b).
create or replace function public.svc_file_report(p_reporter uuid, p_payload jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_target public.report_target := (p_payload->>'target')::public.report_target;
  v_reason public.report_reason := (p_payload->>'reason')::public.report_reason;
  v_note text := nullif(p_payload->>'note', '');
  r public.resources%rowtype;
  s public.sends%rowtype;
  v_count int;
  v_hidden boolean := false;
begin
  if v_target = 'resource' then
    select * into r from public.resources where id = (p_payload->>'resource_id')::uuid for update;
    if not found or r.status not in ('live', 'hidden') then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
    if r.publisher_id = p_reporter then return jsonb_build_object('ok', false, 'error', 'own_resource'); end if; -- ASSUMED
    insert into public.reports(target, resource_id, reporter_id, reason, note)
    values ('resource', r.id, p_reporter, v_reason, v_note)
    on conflict do nothing;
    if not found then return jsonb_build_object('ok', true, 'already_reported', true); end if;

    -- FR-MOD-03: 3 reports from distinct members auto-hide until reviewed.
    -- ASSUMED: only open reports count (dismissed ones don't come back).
    select count(distinct reporter_id) into v_count from public.reports
     where resource_id = r.id and target = 'resource' and status = 'open';
    if v_count >= 3 and r.status = 'live' then
      update public.resources set status = 'hidden', status_reason = 'Hidden after reports. Waiting for review.' where id = r.id;
      v_hidden := true;
    end if;
    return jsonb_build_object('ok', true, 'hidden', v_hidden);

  elsif v_target = 'sender' then
    -- From S17 ⋯: the reporter must be the recipient of that send.
    select * into s from public.sends where id = (p_payload->>'send_id')::uuid and recipient_id = p_reporter;
    if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
    insert into public.reports(target, reported_profile_id, send_id, reporter_id, reason, note)
    values ('sender', s.sender_id, s.id, p_reporter, v_reason, v_note);
    return jsonb_build_object('ok', true);
  end if;
  raise exception 'bad_target';
end $$;

-- send_file core (FR-SND-01..09, AC-SND-04/07/08). Recipients arrive as
-- profile IDs (the Edge Function resolved the handles).
create or replace function public.svc_create_sends(p_sender uuid, p_payload jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles%rowtype;
  v_kind public.send_kind := (p_payload->>'kind')::public.send_kind;
  v_resource uuid := nullif(p_payload->>'resource_id', '')::uuid;
  v_batch uuid := gen_random_uuid();
  v_recipient uuid;
  v_who public.who_can_send;
  v_contact public.contact_state;
  v_status public.send_status;
  v_id uuid;
  v_title text := p_payload->>'title';
  v_pages int := (p_payload->>'page_count')::int;
  v_size bigint := (p_payload->>'size_bytes')::bigint;
  created jsonb := '[]'::jsonb;
  refused jsonb := '[]'::jsonb;
begin
  select * into me from public.profiles where id = p_sender and deleted_at is null;
  if not found or me.handle is null then return jsonb_build_object('ok', false, 'error', 'tag_required'); end if; -- FR-SND-01
  if me.send_paused then return jsonb_build_object('ok', false, 'error', 'sending_paused'); end if;               -- FR-SND-07 Uphold
  if coalesce(jsonb_array_length(p_payload->'recipient_ids'), 0) not between 1 and 10 then                                      -- FR-SND-01
    return jsonb_build_object('ok', false, 'error', 'recipients_1_to_10');
  end if;
  -- FR-SND-08 / AC-SND-08: 30 sends a day. ASSUMED: one S42 [Send] = one send, rolling 24 h. OPEN Q5.
  if (select count(distinct batch_id) from public.sends where sender_id = p_sender and created_at > now() - interval '24 hours') >= 30 then
    return jsonb_build_object('ok', false, 'error', 'daily_limit');
  end if;
  if v_kind = 'resource_ref' then
    select r.title, r.page_count, r.size_bytes into v_title, v_pages, v_size
      from public.resources r where r.id = v_resource and r.status = 'live';
    if not found then return jsonb_build_object('ok', false, 'error', 'resource_unavailable'); end if;
  end if;

  for v_recipient in select (jsonb_array_elements_text(p_payload->'recipient_ids'))::uuid loop
    if v_recipient = p_sender or not exists (select 1 from public.profiles where id = v_recipient and deleted_at is null) then
      refused := refused || jsonb_build_object('recipient_id', v_recipient, 'reason', 'no_such_handle'); continue;
    end if;
    select state into v_contact from public.contacts where owner_id = v_recipient and other_id = p_sender;
    select who_can_send into v_who from public.privacy_settings where profile_id = v_recipient;
    v_who := coalesce(v_who, 'anyone');

    if v_contact = 'blocked' then
      -- AC-SND-07: never reaches them. ASSUMED: the sender sees it as sent, so a block isn't revealed.
      created := created || jsonb_build_object('recipient_id', v_recipient, 'status', 'delivered', 'send_id', null);
      continue;
    end if;
    if v_who = 'none' or (v_who = 'accepted' and v_contact is distinct from 'accepted') then
      refused := refused || jsonb_build_object('recipient_id', v_recipient, 'reason', 'not_accepting'); -- "@x isn't accepting files"
      continue;
    end if;
    v_status := case when v_contact = 'accepted' then 'delivered' else 'request' end;            -- FR-SND-04, AC-SND-04

    v_id := gen_random_uuid();
    insert into public.sends(id, batch_id, sender_id, recipient_id, kind, title, page_count, size_bytes,
                             snapshot_path, resource_id, note, status)
    values (v_id, v_batch, p_sender, v_recipient, v_kind, v_title, v_pages, v_size,
            case when v_kind = 'doc_copy' then v_recipient || '/' || v_id || '.pdf' end,
            case when v_kind = 'resource_ref' then v_resource end,
            nullif(p_payload->>'note', ''), v_status);
    perform public.svc_enqueue_push(v_recipient,
      case when v_status = 'delivered' then 'send_received'::public.push_kind else 'send_request'::public.push_kind end,
      jsonb_build_object('send_id', v_id, 'sender_handle', me.handle::text));
    created := created || jsonb_build_object('recipient_id', v_recipient, 'status', v_status, 'send_id', v_id,
      'snapshot_path', case when v_kind = 'doc_copy' then v_recipient || '/' || v_id || '.pdf' end);
  end loop;

  -- FR-PRF-06: "sent = send actions to accepted or requested handles".
  if exists (select 1 from public.sends where batch_id = v_batch) then
    perform public.svc_bump_totals(p_sender, p_sent => 1);
  end if;
  -- FR-SND-09: sends never touch points_ledger.
  return jsonb_build_object('ok', true, 'batch_id', v_batch, 'created', created, 'refused', refused);
end $$;

-- unsend core (FR-SND-08, AC-SND-08, FS S43 "Can't unsend"). Returns the
-- snapshot paths the Edge Function must delete from the sends bucket.
create or replace function public.svc_unsend(p_sender uuid, p_batch uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_paths jsonb; v_saved int;
begin
  select count(*) into v_saved from public.sends where batch_id = p_batch and sender_id = p_sender and status = 'saved';
  with u as (
    update public.sends set status = 'unsent'
     where batch_id = p_batch and sender_id = p_sender and status in ('request', 'delivered') and saved_at is null
    returning snapshot_path)
  select coalesce(jsonb_agg(snapshot_path) filter (where snapshot_path is not null), '[]'::jsonb) into v_paths from u;
  -- The sent total stays (FR-PRF-06 "unsent … still count").
  return jsonb_build_object('ok', true, 'snapshot_paths', v_paths, 'cant_unsend', v_saved);
end $$;

-- takedown intake from W02 (FR-MOD-05, AC-MOD-05).
create or replace function public.svc_takedown_intake(p_payload jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_slug text; v_resource uuid; v_id uuid; v_due timestamptz;
begin
  v_slug := substring(p_payload->>'link' from '/r/([a-z0-9\-]+)');
  if v_slug is not null then
    select resource_id into v_resource from public.share_links where slug = v_slug;
  end if;
  insert into public.takedown_requests(resource_ref, resource_id, requester_name, email, requester_role, statement, declaration)
  values (p_payload->>'link', v_resource, p_payload->>'name', p_payload->>'email', p_payload->>'role',
          p_payload->>'statement', (p_payload->>'declaration')::boolean)
  returning id, due_at into v_id, v_due;
  return jsonb_build_object('ok', true, 'takedown_id', v_id, 'due_at', v_due, 'resource_found', v_resource is not null);
end $$;

-- moderate core: every A01–A04 action (FR-MOD-01..06, FR-SND-07, FR-LDB-03).
create or replace function public.svc_moderate(p_admin uuid, p_action text, p_args jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_resource uuid := nullif(p_args->>'resource_id', '')::uuid;
  v_reason text := nullif(p_args->>'reason', '');
  r public.resources%rowtype;
  rp public.reports%rowtype;
  td public.takedown_requests%rowtype;
  v_id uuid;
begin
  if not exists (select 1 from public.admin_roles where profile_id = p_admin) then
    raise exception 'not_admin';   -- AC-SEC-02
  end if;
  if p_action in ('approve', 'needs_fix', 'reject', 'edit_metadata', 'hide', 'restore', 'remove', 'reverse_point')
     and v_resource is null then
    raise exception 'resource_id_required';
  end if;
  if v_resource is not null then
    select * into r from public.resources where id = v_resource for update;
    if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  end if;

  case p_action
  -- A01 review queue
  when 'approve' then
    if r.status not in ('in_review', 'needs_fix') then return jsonb_build_object('ok', false, 'error', 'wrong_status'); end if;
    update public.resources set status = 'live', went_live_via = 'review', reviewed_at = now() where id = r.id;
    if r.reviewed_at is null then   -- count each resource's first approval once (ASSUMED)
      update public.profiles set approved_count = approved_count + 1 where id = r.publisher_id;
      perform public.svc_recompute_trust(r.publisher_id);
    end if;
  when 'needs_fix' then              -- OPEN Q1: A01 has "Reject + reason"; S60 has "Needs a fix"
    if v_reason is null then raise exception 'reason_required'; end if;
    update public.resources set status = 'needs_fix', status_reason = v_reason where id = r.id;
  when 'reject' then
    if v_reason is null then raise exception 'reason_required'; end if;
    update public.resources set status = 'removed', status_reason = v_reason, reviewed_at = now() where id = r.id;
  when 'edit_metadata' then          -- A01 [Edit metadata]
    update public.resources set
      title = coalesce(nullif(p_args->>'title', ''), title),
      subject_id = coalesce(nullif(p_args->>'subject_id', '')::uuid, subject_id),
      course_code_display = coalesce(nullif(p_args->>'course_code', ''), course_code_display),
      institution_id = coalesce(nullif(p_args->>'institution_id', '')::uuid, institution_id),
      level = coalesce(nullif(p_args->>'level', ''), level),
      year = coalesce(nullif(p_args->>'year', '')::smallint, year)
     where id = r.id;

  -- A02 reports and takedowns
  when 'hide' then
    update public.resources set status = 'hidden', status_reason = coalesce(v_reason, 'Hidden for review') where id = r.id;
  when 'restore' then
    if r.status <> 'hidden' then return jsonb_build_object('ok', false, 'error', 'wrong_status'); end if;
    if r.point_paused then return jsonb_build_object('ok', false, 'error', 'takedown_pending'); end if; -- use takedown_dismiss
    update public.resources set status = 'live', status_reason = null where id = r.id;
  when 'remove' then
    if v_reason is null then raise exception 'reason_required'; end if;
    update public.resources set status = 'removed', status_reason = v_reason where id = r.id;
    perform public.svc_reverse_point(r.id, 'moderation_removed', p_admin, v_reason);       -- FR-LDB-03
  when 'uphold_report' then
    select * into rp from public.reports where id = (p_args->>'report_id')::uuid and status = 'open' for update;
    if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
    if rp.target = 'resource' then
      -- FR-MOD-06 / AC-MOD-06: reverse the point, lose trusted status, 3 upheld suspend.
      -- ASSUMED: upholding also removes the resource and closes its other open reports.
      update public.reports set status = 'upheld', resolved_at = now(), resolved_by = p_admin
       where resource_id = rp.resource_id and target = 'resource' and status = 'open';
      update public.resources set status = 'removed', status_reason = coalesce(v_reason, rp.reason::text)
       where id = rp.resource_id;
      perform public.svc_reverse_point(rp.resource_id, 'report_upheld', p_admin, v_reason);
      update public.profiles set upheld_count = upheld_count + 1
       where id = (select publisher_id from public.resources where id = rp.resource_id)
      returning id into v_id;
      perform public.svc_recompute_trust(v_id);
    else
      -- FR-SND-07: Uphold pauses that member's sending until an admin restores it.
      update public.reports set status = 'upheld', resolved_at = now(), resolved_by = p_admin where id = rp.id;
      update public.profiles set send_paused = true where id = rp.reported_profile_id;
    end if;
  when 'dismiss_report' then
    update public.reports set status = 'dismissed', resolved_at = now(), resolved_by = p_admin
     where id = (p_args->>'report_id')::uuid and status = 'open';
  when 'restore_sending' then
    update public.profiles set send_paused = false where id = (p_args->>'profile_id')::uuid;
  -- Takedowns (FR-MOD-05, AC-MOD-05; Decision_Log 2026-11-06 "Takedown (dev Q-b)", PM, reversible).
  when 'takedown_hide' then
    -- A valid request: hide within 48 h of due_at and pause the point (no ledger row).
    select * into td from public.takedown_requests where id = (p_args->>'takedown_id')::uuid and status = 'open' for update;
    if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
    v_resource := coalesce(td.resource_id, v_resource);
    if v_resource is null then raise exception 'resource_id_required'; end if;
    select * into r from public.resources where id = v_resource for update;
    if not found or r.status = 'removed' then return jsonb_build_object('ok', false, 'error', 'wrong_status'); end if;
    update public.takedown_requests set status = 'hidden', resource_id = v_resource, prior_status = r.status,
           hidden_at = now() where id = td.id;
    update public.resources set status = 'hidden', status_reason = 'Hidden after a copyright request',
           point_paused = true where id = v_resource;
  when 'takedown_uphold' then
    -- Upheld: removed, and the point reversed in the ledger (FR-LDB-03).
    select * into td from public.takedown_requests where id = (p_args->>'takedown_id')::uuid and status = 'hidden' for update;
    if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
    v_resource := td.resource_id;
    update public.takedown_requests set status = 'upheld', resolved_at = now(), resolved_by = p_admin where id = td.id;
    update public.resources set status = 'removed', status_reason = 'Removed after a copyright request',
           point_paused = false where id = v_resource;
    perform public.svc_reverse_point(v_resource, 'takedown', p_admin, v_reason);
  when 'takedown_dismiss' then
    -- Dismissed: restored with its point (the pause lifts; nothing was written to the ledger).
    select * into td from public.takedown_requests where id = (p_args->>'takedown_id')::uuid and status = 'hidden' for update;
    if not found then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
    v_resource := td.resource_id;
    update public.takedown_requests set status = 'dismissed', resolved_at = now(), resolved_by = p_admin where id = td.id;
    update public.resources set status = coalesce(td.prior_status, 'live'), status_reason = null, point_paused = false
     where id = v_resource and status = 'hidden';
  when 'takedown_reject' then
    -- Not a valid request: nothing was hidden.
    update public.takedown_requests set status = 'rejected', resolved_at = now(), resolved_by = p_admin
     where id = (p_args->>'takedown_id')::uuid and status = 'open';

  -- A03 points audit
  when 'reverse_point' then
    perform public.svc_reverse_point(r.id, 'admin_reversal', p_admin, v_reason);
  when 'suspend' then
    update public.profiles set trust = 'suspended' where id = (p_args->>'profile_id')::uuid;
  when 'flag_farm_install' then
    perform public.svc_flag_farm_install((p_args->>'install_id')::uuid);

  -- A04 catalogue
  when 'add_subject' then
    insert into public.subjects(name, parent_id) values (p_args->>'name', nullif(p_args->>'parent_id', '')::uuid)
    returning id into v_id;
  when 'add_institution' then
    insert into public.institutions(name, short_name, country, verified)
    values (p_args->>'name', nullif(p_args->>'short_name', ''), nullif(p_args->>'country', ''), true)
    returning id into v_id;
    update public.institution_requests set status = 'added', resolved_to = v_id
     where id = nullif(p_args->>'request_id', '')::uuid;
  when 'merge_request' then
    update public.institution_requests set status = 'merged', resolved_to = (p_args->>'institution_id')::uuid
     where id = (p_args->>'request_id')::uuid;
  else
    raise exception 'unknown_action %', p_action;
  end case;

  insert into public.moderation_actions(admin_id, action, resource_id, profile_id, report_id, takedown_id, reason)
  values (p_admin, p_action, v_resource, nullif(p_args->>'profile_id', '')::uuid,
          nullif(p_args->>'report_id', '')::uuid, nullif(p_args->>'takedown_id', '')::uuid, v_reason);
  return jsonb_build_object('ok', true, 'id', v_id);
end $$;

-- delete_account core (FR-ONB-09, AC-ONB-09, AC-ONB-09b). Returns the
-- storage work for the Edge Function, which then deletes the auth user.
create or replace function public.svc_delete_account(p_profile uuid, p_keep_public boolean)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_resource_paths jsonb; v_thumb_paths jsonb; v_send_paths jsonb;
begin
  if not p_keep_public then
    -- "remove public resources": they return "No longer available" (AC-ONB-09).
    -- ASSUMED: no −1 ledger rows; the deleted profile simply leaves the leaderboard.
    select coalesce(jsonb_agg(pdf_path), '[]'::jsonb), coalesce(jsonb_agg(thumb_path) filter (where thumb_path is not null), '[]'::jsonb)
      into v_resource_paths, v_thumb_paths
      from public.resources where publisher_id = p_profile;
    update public.resources set status = 'removed', status_reason = 'Account deleted'
     where publisher_id = p_profile and status <> 'removed';
  end if;
  -- Copies sent TO this person go. Copies they sent stay with their recipients
  -- (ASSUMED, mirrors FR-PUB-01 "snapshot copies already sent stay").
  select coalesce(jsonb_agg(snapshot_path) filter (where snapshot_path is not null), '[]'::jsonb)
    into v_send_paths from public.sends where recipient_id = p_profile;
  delete from public.sends where recipient_id = p_profile;

  delete from public.documents where owner_id = p_profile;     -- pages cascade
  delete from public.folders where owner_id = p_profile;
  delete from public.saves where owner_id = p_profile;
  delete from public.devices where profile_id = p_profile;
  delete from public.contacts where owner_id = p_profile or other_id = p_profile;
  delete from public.privacy_settings where profile_id = p_profile;
  delete from public.notification_settings where profile_id = p_profile;
  delete from public.push_outbox where profile_id = p_profile;
  delete from public.moments where profile_id = p_profile;
  delete from public.consents where profile_id = p_profile;
  delete from public.admin_roles where profile_id = p_profile;
  update public.installs set profile_id = null where profile_id = p_profile;
  -- Tombstone: the Tag is gone, the row stays so kept resources read "Deleted user".
  update public.profiles set handle = null, emoji = null, avatar_colour = null, university_id = null,
         subjects = '{}', deleted_at = now()
   where id = p_profile;

  return jsonb_build_object('ok', true,
    'backups_prefix', p_profile::text || '/',
    'resource_paths', coalesce(v_resource_paths, '[]'::jsonb),
    'thumb_paths', coalesce(v_thumb_paths, '[]'::jsonb),
    'send_paths', v_send_paths);
end $$;

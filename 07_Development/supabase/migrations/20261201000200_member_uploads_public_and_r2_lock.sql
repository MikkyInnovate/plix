-- 2026-12-01, with Mikky's OK:
-- 1. Member uploads go public when published (launch rule 2026-11-27: non-textbooks live at once). svc_publish now sets
--    permission = 'granted' for non-textbooks ('pending' for textbooks, which wait for review); live member rows back-filled.
-- 2. sign_r2_url embeds the R2 secret and anon/authenticated could call it. Revoked; get_resource_url is SECURITY DEFINER
--    (owner postgres) so downloads keep working. Roll the R2 token afterwards.
begin;
CREATE OR REPLACE FUNCTION public.svc_publish(p_publisher uuid, p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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

  -- Routing. LAUNCH RULE (Decision_Log 2026-11-27): there's no review queue yet,
  -- so everything except textbooks goes live at once; reports and takedown are
  -- the safety net. Textbooks are always reviewed (FR-PUB-04, AC-PUB-04).
  -- Spec rule to restore once a review screen exists (FR-MOD-01):
  --   if v_type = 'textbook' or me.trust <> 'trusted' then
  if v_type = 'textbook' then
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
      permission = case when v_type = 'textbook' then r.permission else 'granted' end,
      went_live_via = coalesce(v_via, r.went_live_via),
      published_at = now()
     where r.id = v_update and r.publisher_id = p_publisher
       and r.status not in ('hidden', 'removed')
    returning r.id into v_id;
    if v_id is null then return jsonb_build_object('outcome', 'not_allowed'); end if;
  else
    insert into public.resources(
      publisher_id, source_document_id, type, title, subject_id, course_code_display, institution_id, permission,
      level, year, licence, source_url, status, went_live_via, sha256, pdf_path, thumb_path,
      page_count, size_bytes)
    values (
      p_publisher, nullif(p_payload->>'source_document_id', '')::uuid, v_type, p_payload->>'title',
      (p_payload->>'subject_id')::uuid, nullif(p_payload->>'course_code', ''),
      nullif(p_payload->>'institution_id', '')::uuid,
      case when v_type = 'textbook' then 'pending' else 'granted' end,
      nullif(p_payload->>'level', ''),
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
end $function$;

revoke execute on function public.svc_publish(uuid, jsonb) from public, anon, authenticated;
grant execute on function public.svc_publish(uuid, jsonb) to service_role;

update public.resources set permission = 'granted'
 where publisher_id is not null and status = 'live' and type <> 'textbook' and permission <> 'granted';

do $$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname = 'public' and p.proname = 'sign_r2_url'
  loop
    execute format('revoke execute on function %s from public, anon, authenticated', f);
  end loop;
end $$;
commit;

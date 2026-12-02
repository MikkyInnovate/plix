CREATE OR REPLACE FUNCTION public.svc_award_sweep()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
end $function$
;

CREATE OR REPLACE FUNCTION public.svc_try_award(p_resource uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
end $function$
;

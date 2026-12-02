-- =============================================================================
-- Plix · 2026-12-01 · Top ranks by the school a note was PUBLISHED FOR
--
-- WHY: S50 read `profiles` (points > 0) filtered by profiles.university, so a
-- point counted for whatever school sat on your profile today, and This month /
-- All time showed the same list. Mikky, 2026-12-01: "points belong to the school
-- you published for".
--
-- WHAT IT ADDS: one read-only function the app calls instead of the profiles
-- query (points_ledger stays unreadable to clients; this is the only window):
--
--   public.leaderboard(p_institution uuid default null,   -- null = every school
--                      p_since       timestamptz default null, -- null = all time
--                      p_limit       int default 50)        -- clamped 1..100
--   returns (profile_id, handle, emoji, avatar_colour, points int, helped int)
--
--   points = sum(points_ledger.delta) over ledger rows whose resource's
--            institution_id = p_institution and created_at >= p_since,
--            skipping resources whose point is paused (same rule as
--            svc_sync_points, so the all-schools / all-time total equals
--            profiles.points). Only people with points > 0. Deleted profiles
--            (deleted_at set) are left out.
--   helped = distinct counted openers (resource_opens.counted, keyed per member
--            or per install exactly as svc_record_open counts them) of that
--            person's resources at that school, all time. The publisher's own
--            opens are never recorded as counted, so they're already excluded.
--            NOTE: this can be lower than profiles.helped_count (the lifetime,
--            never-decreasing number on the profile) if a farm install is later
--            un-counted or a resource is deleted (opens cascade).
--   Order: points desc, helped desc, handle.
--
-- SECURITY: SECURITY DEFINER (owner postgres) so it can read the ledger and
-- opens; it returns only public Tag fields and aggregates, never ledger rows,
-- resource ids or opener keys. search_path = '' and every name is qualified.
--
-- APPLY: `supabase db query --remote=<ref> -f <this file>` (live has no
-- migration history; never `db push`). Idempotent. Rollback at the bottom.
-- =============================================================================

begin;

create or replace function public.leaderboard(
  p_institution uuid        default null,
  p_since       timestamptz default null,
  p_limit       int         default 50
)
returns table (
  profile_id    uuid,
  handle        text,
  emoji         text,
  avatar_colour text,
  points        int,
  helped        int
)
language sql
stable
security definer
set search_path = ''
as $$
  with pts as (
    select l.profile_id, sum(l.delta)::int as points
      from public.points_ledger l
      join public.resources r on r.id = l.resource_id
     where not r.point_paused
       and (p_institution is null or r.institution_id = p_institution)
       and (p_since is null or l.created_at >= p_since)
     group by l.profile_id
    having sum(l.delta) > 0
  ),
  hlp as (
    select r.publisher_id as profile_id, count(distinct o.opener_key)::int as helped
      from public.resource_opens o
      join public.resources r on r.id = o.resource_id
     where o.counted
       and r.publisher_id in (select pts.profile_id from pts)
       and (p_institution is null or r.institution_id = p_institution)
     group by r.publisher_id
  )
  select pr.id, pr.handle::text, pr.emoji::text, pr.avatar_colour::text,
         pts.points, coalesce(hlp.helped, 0)
    from pts
    join public.profiles pr on pr.id = pts.profile_id
    left join hlp on hlp.profile_id = pts.profile_id
   where pr.deleted_at is null
   order by pts.points desc, coalesce(hlp.helped, 0) desc, pr.handle
   limit least(greatest(coalesce(p_limit, 50), 1), 100)
$$;

revoke all on function public.leaderboard(uuid, timestamptz, int) from public;
grant execute on function public.leaderboard(uuid, timestamptz, int) to anon, authenticated, service_role;

comment on function public.leaderboard(uuid, timestamptz, int) is
  'S50 Top: points per person for notes published for a school (null = all) since a time (null = all time). Mikky 2026-12-01.';

commit;

-- -----------------------------------------------------------------------------
-- ROLLBACK (run on its own if needed; the app's old profiles query is gone, so
-- roll the app back too or Top shows its error state):
--
-- begin;
-- drop function if exists public.leaderboard(uuid, timestamptz, int);
-- commit;
-- -----------------------------------------------------------------------------

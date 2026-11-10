-- =============================================================================
-- Plix · migration 0800 · scheduled jobs (pg_cron).
-- UNVERIFIED: the exact way Supabase wants pg_cron enabled (schema, grants)
-- wasn't checked this session. If this file fails on `supabase db reset`,
-- enable pg_cron in the dashboard (Database › Extensions) and keep only the
-- cron.schedule calls. NOT RUN.
-- =============================================================================

create extension if not exists pg_cron with schema pg_catalog;

-- PRD §10: leaderboard refreshed every 15 minutes. Also fires tier 4 (FR-LDB-07, AC-LDB-07b).
select cron.schedule('plix-refresh-leaderboard', '*/15 * * * *', $$select public.svc_refresh_leaderboard()$$);

-- FR-LDB-02: auto-live resources qualify only after 7 days with no upheld report.
select cron.schedule('plix-award-sweep', '7,22,37,52 * * * *', $$select public.svc_award_sweep()$$);

-- Push dispatch (FR-NOT-04, one push per hour per person) runs in the `notify`
-- Edge Function. Schedule it once the project exists, e.g. every minute with
-- pg_net + a Vault secret, or a Supabase scheduled function. Not done here:
-- it needs the project URL and a service key, which never go in a migration.

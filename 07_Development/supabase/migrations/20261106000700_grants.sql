-- =============================================================================
-- Plix · migration 0700 · grants. Least privilege on top of RLS.
-- TF §8: "policies do not undo default grants, so revoke default anon /
-- authenticated grants and re-grant only what is needed." RLS still filters
-- every row below; these grants decide which tables and columns a role may
-- touch at all. NOT RUN (see 0100 header).
-- =============================================================================

revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke execute on all functions in schema public from public, anon, authenticated;

-- service_role (Edge Functions only, never shipped in the app: PRD §6 Security,
-- TF §8 "keep it in Edge Functions only") gets everything.
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on all functions in schema public to service_role;

-- ---------- Public, no account (FR-ONB-01, FR-EXP-05, AC-ONB-01) ----------
grant select on public.subjects, public.institutions to anon, authenticated;
-- Live resources, without the internal columns (source document id, hash, storage path).
grant select (id, publisher_id, type, title, subject_id, course_code_display, course_code_norm,
              institution_id, level, year, licence, source_url, status, status_reason,
              page_count, size_bytes, thumb_path, download_count, distinct_openers,
              qualified_at, first_live_at, published_at, search)
  on public.resources to anon, authenticated;
grant select on public.public_profiles, public.leaderboard,
                public.leaderboard_all_time, public.leaderboard_month to anon, authenticated;
grant insert (typed_name, install_id, profile_id) on public.institution_requests to anon, authenticated; -- S04 "Not listed"

grant execute on function public.search_resources(text, public.resource_type, uuid, uuid, text, smallint, uuid, int, int) to anon, authenticated;
grant execute on function public.share_page(text) to anon, authenticated;            -- W01
grant execute on function public.record_share_install(text) to anon, authenticated;  -- first launch after a link
grant execute on function public.normalise_course_code(text) to anon, authenticated;

-- ---------- Members ----------
grant select on public.profiles to authenticated;                                     -- RLS: own row, admins
grant insert (id, handle, emoji, avatar_colour, university_id, subjects) on public.profiles to authenticated; -- S06
grant update (handle, emoji, avatar_colour, university_id, subjects) on public.profiles to authenticated;      -- never trust, counts or send_paused

grant select, insert, update, delete on public.folders, public.documents, public.pages to authenticated; -- backup sync (owner-only RLS)
grant select, insert, delete on public.saves to authenticated;
grant select on public.consents to authenticated;
grant select, insert, update, delete on public.devices, public.contacts to authenticated;
grant select, insert, update on public.notification_settings, public.privacy_settings to authenticated;

grant select on public.resource_versions, public.share_links, public.points_ledger,
                public.earned_totals, public.moments, public.sends, public.reports to authenticated;
grant update (seen_at) on public.moments to authenticated;                            -- the Me dot / moment seen state

grant execute on function public.check_handle(text) to authenticated;
grant execute on function public.my_totals() to authenticated;
grant execute on function public.make_private(uuid) to authenticated;
grant execute on function public.respond_request(uuid, text) to authenticated;
grant execute on function public.mark_send_saved(uuid) to authenticated;
grant execute on function public.mark_send_opened(uuid) to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.icons_for_totals(int, int, int, int) to authenticated;

-- ---------- Admins (RLS restricts these to is_admin()) ----------
grant select on public.admin_roles, public.installs, public.resource_opens,
                public.takedown_requests, public.moderation_actions to authenticated;
grant select, update on public.institution_requests to authenticated;
grant insert, update on public.subjects, public.institutions to authenticated;

-- Never granted to any client role: points_ledger writes, earned_totals writes,
-- resources writes, sends writes, reports writes, helped_pairs, push_outbox,
-- and every svc_* function (AC-LDB-sec, AC-PRF-06b, AC-SND-sec, AC-SEC-02).

-- delete_account core for the LIVE schema (FR-ONB-09, AC-ONB-09, AC-ONB-09b).
-- The 0600 version touches tables the live project doesn't have (documents,
-- folders, saves, moments, consents, admin_roles) and was never applied there.
--
-- Live facts this relies on (checked 2026-12-02):
--  * profiles.id → auth.users ON DELETE CASCADE, resources.publisher_id and
--    points_ledger.profile_id are NO ACTION. So the Edge Function SOFT-deletes
--    the auth user (email scrambled, sign-in blocked, row kept) and this
--    function tombstones the profile so kept resources read "Deleted user".
--  * Setting resources to 'removed' fires the status push trigger, so the
--    push queue is cleared after that step.
create or replace function public.svc_delete_account(p_profile uuid, p_keep_public boolean)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_resource_paths jsonb := '[]'::jsonb; v_thumb_paths jsonb := '[]'::jsonb; v_send_paths jsonb;
begin
  if not p_keep_public then
    -- "Remove them": they return "No longer available" (AC-ONB-09).
    select coalesce(jsonb_agg(pdf_path) filter (where pdf_path is not null), '[]'::jsonb),
           coalesce(jsonb_agg(thumb_path) filter (where thumb_path is not null), '[]'::jsonb)
      into v_resource_paths, v_thumb_paths
      from public.resources where publisher_id = p_profile;
    update public.resources set status = 'removed', status_reason = 'Account deleted'
     where publisher_id = p_profile and status <> 'removed';
  end if;

  -- Copies sent TO this person go (one private object each). Copies they sent stay with their recipients.
  select coalesce(jsonb_agg(snapshot_path) filter (where snapshot_path is not null), '[]'::jsonb)
    into v_send_paths from public.sends where recipient_id = p_profile;
  delete from public.sends where recipient_id = p_profile;

  delete from public.devices where profile_id = p_profile;
  delete from public.contacts where owner_id = p_profile or other_id = p_profile;
  delete from public.privacy_settings where profile_id = p_profile;
  delete from public.notification_settings where profile_id = p_profile;
  delete from public.push_outbox where profile_id = p_profile;
  update public.installs set profile_id = null where profile_id = p_profile;

  -- Tombstone: the Tag is gone, the row stays so kept resources read "Deleted user".
  update public.profiles set handle = null, emoji = null, avatar_colour = null, university = null,
         university_id = null, level = null, subjects = '{}', deleted_at = now(), updated_at = now()
   where id = p_profile;

  return jsonb_build_object('ok', true,
    'resource_paths', v_resource_paths,
    'thumb_paths', v_thumb_paths,
    'send_paths', v_send_paths);
end $$;

revoke all on function public.svc_delete_account(uuid, boolean) from public, anon, authenticated;
grant execute on function public.svc_delete_account(uuid, boolean) to service_role;

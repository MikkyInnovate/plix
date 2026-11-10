// delete_account · S63 (in the app) and W03 (web, a Play requirement).
// FR-ONB-09: members choose to remove their public resources or keep them
// under "Deleted user". AC-ONB-09: private files purged within 24 h, removed
// resources return "No longer available". AC-ONB-09b: the app then shows
// Explore as a guest. STUB: interface + validation only.
import { fail, notImplemented, preflight, readJson } from "../_shared/http.ts";
import { getUser } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";

export interface DeleteAccountRequest {
  public_resources: "remove" | "keep"; // FS S63 / W03
  confirm: "DELETE"; // FS S63 "type DELETE"
}
export interface DeleteAccountResponse {
  ok: boolean; // the app shows "Your account is deleted." then Explore as a guest
}

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;
  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401);

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<DeleteAccountRequest>(body, {
    public_resources: v.oneOf(["remove", "keep"] as const),
    confirm: v.literal("DELETE"),
  });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);

  // TODO(step 2, feature F-account):
  // 1. const { data } = await service.rpc("svc_delete_account", { p_profile: user.id, p_keep_public: public_resources === "keep" })
  // 2. Storage purge: list + remove backups/{uid}/**, sends paths, and (if removed) resources + thumbs paths.
  //    Anything that fails goes to a retry job so the 24 h promise holds (AC-ONB-09). Retry table not built yet.
  // 3. service.auth.admin.deleteUser(user.id)
  // The profile row stays as a tombstone (no Tag) so kept resources read "Deleted user".
  return notImplemented("delete_account", checked.value);
});

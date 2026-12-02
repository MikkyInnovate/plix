// delete_account · S63 (in the app) and W03 (web, a Play requirement; Apple 5.1.1(v)).
// FR-ONB-09: members choose to remove their public resources or keep them
// under "Deleted user". AC-ONB-09: private files purged within 24 h, removed
// resources return "No longer available". AC-ONB-09b: the app then shows
// Explore as a guest.
//
// Order: database first (svc_delete_account tombstones the profile and returns
// the R2 keys), then R2, then the auth user. The auth user is SOFT-deleted: on the
// live schema profiles.id cascades from auth.users and resources/points_ledger
// block that cascade, and "keep as Deleted user" needs the profile row to stay.
// A soft delete scrambles the email, blocks sign-in and frees it to sign up again. R2 failures are logged, never block
// the deletion: the person asked to be gone. TODO: retry table for failed purges.
import { fail, json, preflight, readJson } from "../_shared/http.ts";
import { getUser, serviceClient } from "../_shared/auth.ts";
import { r2Configured, r2Delete, r2ListKeys, R2_PREFIX } from "../_shared/r2.ts";
import { v, validate } from "../_shared/validate.ts";

export interface DeleteAccountRequest {
  public_resources: "remove" | "keep"; // FS S63 / W03
  confirm: "DELETE"; // FS S63 "type DELETE"
}
export interface DeleteAccountResponse {
  ok: boolean; // the app shows "Your account is deleted." then Explore as a guest
}

const strings = (x: unknown): string[] => (Array.isArray(x) ? x.filter((k): k is string => typeof k === "string" && k.length > 0) : []);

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

  const service = serviceClient();
  const { data, error } = await service.rpc("svc_delete_account", {
    p_profile: user.id,
    p_keep_public: checked.value.public_resources === "keep",
  });
  if (error || !data?.ok) {
    console.error("delete_account: svc_delete_account", error?.message);
    return fail("internal", 500);
  }

  if (r2Configured()) {
    // Published files are stored by hash, so another live resource can point at the same object. Only delete orphans.
    const published = [...strings(data.resource_paths), ...strings(data.thumb_paths)];
    let orphans: string[] = [];
    if (published.length) {
      const [{ data: pdfs }, { data: thumbs }] = await Promise.all([
        service.from("resources").select("pdf_path").in("pdf_path", published).neq("status", "removed"),
        service.from("resources").select("thumb_path").in("thumb_path", published).neq("status", "removed"),
      ]);
      const inUse = new Set<string>([
        ...(pdfs ?? []).map((r: { pdf_path: string }) => r.pdf_path),
        ...(thumbs ?? []).map((r: { thumb_path: string }) => r.thumb_path),
      ]);
      orphans = published.filter((k) => !inUse.has(k));
    }
    let folders: string[] = [];
    try {
      const prefix = `${user.id}/`;
      const lists = await Promise.all(
        [R2_PREFIX.backups, R2_PREFIX.staging, R2_PREFIX.sends].map((p) => r2ListKeys(p + prefix)),
      );
      folders = lists.flat();
    } catch (err) {
      console.error("delete_account: list", err);
    }
    const keys = [...new Set([...orphans, ...strings(data.send_paths), ...folders])];
    for (let i = 0; i < keys.length; i += 20) await Promise.all(keys.slice(i, i + 20).map(r2Delete));
  } else {
    console.error("delete_account: R2 not configured, files not purged for", user.id);
  }

  const { error: authError } = await service.auth.admin.deleteUser(user.id, true);
  if (authError) {
    console.error("delete_account: auth deleteUser", authError.message);
    return fail("internal", 500);
  }
  return json({ ok: true } satisfies DeleteAccountResponse);
});

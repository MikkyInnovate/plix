// respond_request · S17 Accept / Decline / Block, S16 Save to my Library,
// S62 Blocked handles › Unblock. FR-SND-04/05/07/08, AC-SND-04, AC-SND-04c, AC-SND-07.
// Writes go through public.svc_respond_request (service_role only, migration
// 20261201000300_sends_live_patch.sql) with the caller's id from getUser, so a
// member can only answer sends addressed to them.
// Decline is silent: nothing is sent back to the sender, ever (AC-SND-04c).
// Declined and blocked private copies are deleted from R2 here.
import { fail, json, preflight, readJson } from "../_shared/http.ts";
import { getUser, serviceClient } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";
import { r2Delete } from "../_shared/r2.ts";

export interface RespondRequest {
  action: "accept" | "decline" | "block" | "save" | "unblock";
  send_id?: string; // accept, decline, block, save
  profile_id?: string; // unblock: the blocked member's id (from contacts)
}
export interface RespondResponse {
  ok: boolean;
  error?: "not_found";
}

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;
  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401, { reason: "send" });

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<RespondRequest>(body, {
    action: v.oneOf(["accept", "decline", "block", "save", "unblock"] as const),
    send_id: v.optional(v.uuid()),
    profile_id: v.optional(v.uuid()),
  });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);
  const p = checked.value;
  if (p.action === "unblock" ? !p.profile_id : !p.send_id) return fail("bad_request", 400, ["send_id or profile_id missing"]);

  const { data, error } = await serviceClient().rpc("svc_respond_request", {
    p_recipient: user.id,
    p_action: p.action,
    p_send: p.send_id ?? null,
    p_other: p.profile_id ?? null,
  });
  if (error || !data) {
    console.error("svc_respond_request:", error?.message);
    return fail("internal", 500);
  }
  const r = data as { ok: boolean; error?: string; delete_keys?: string[] };
  if (!r.ok) return json({ ok: false, error: "not_found" } satisfies RespondResponse, 404);

  await Promise.all((r.delete_keys ?? []).filter((k) => k.startsWith("sends/")).map((k) => r2Delete(k)));
  return json({ ok: true } satisfies RespondResponse);
});

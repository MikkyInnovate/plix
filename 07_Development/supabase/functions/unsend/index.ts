// unsend · S43 snackbar [Unsend]. FR-SND-08 "a sender can unsend until the
// recipient saves the item", AC-SND-08, FS S43 "Can't unsend" state.
// An Edge Function (not a client RPC) because unsending a private copy must
// also delete its object from R2. The work runs in public.svc_unsend
// (migration 20261201000300_sends_live_patch.sql), callable by service_role only.
import { fail, json, preflight, readJson } from "../_shared/http.ts";
import { getUser, serviceClient } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";
import { r2Delete } from "../_shared/r2.ts";

export interface UnsendRequest {
  batch_id: string; // from send_file's answer
}
export interface UnsendResponse {
  ok: boolean;
  saved_by: string[]; // handles that already saved it: "@tolu already saved this, so it can't be unsent."
  error?: "not_found";
}

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;
  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401, { reason: "send" });

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<UnsendRequest>(body, { batch_id: v.uuid() });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);

  const { data, error } = await serviceClient().rpc("svc_unsend", { p_sender: user.id, p_batch: checked.value.batch_id });
  if (error || !data) {
    console.error("svc_unsend:", error?.message);
    return fail("internal", 500);
  }
  const r = data as { ok: boolean; error?: "not_found"; delete_keys?: string[]; saved_by?: string[] };
  if (!r.ok) return json({ ok: false, saved_by: [], error: r.error } satisfies UnsendResponse, 404);

  // Only keys under sends/ are ever deleted here.
  await Promise.all((r.delete_keys ?? []).filter((k) => k.startsWith("sends/")).map((k) => r2Delete(k)));
  // The daily limit keeps counting the batch (stops send/unsend spam).
  return json({ ok: true, saved_by: r.saved_by ?? [] } satisfies UnsendResponse);
});

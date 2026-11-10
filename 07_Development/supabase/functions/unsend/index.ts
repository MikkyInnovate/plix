// unsend · S43 toast [Unsend]. FR-SND-08 "a sender can unsend until the
// recipient saves the item", AC-SND-08, FS S43 "Can't unsend" state.
// ARCH proposed this as an RPC. It's an Edge Function because unsending a
// private copy must also delete the snapshot file from Storage, which SQL
// can't do cleanly. STUB: interface + validation only.
import { fail, notImplemented, preflight, readJson } from "../_shared/http.ts";
import { getUser } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";

export interface UnsendRequest {
  batch_id: string; // from SendResponse
}
export interface UnsendResponse {
  ok: boolean;
  cant_unsend: number; // recipients who already saved it (S43 "Can't unsend")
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

  // TODO(step 2, feature F9):
  // const { data } = await service.rpc("svc_unsend", { p_sender: user.id, p_batch: checked.value.batch_id });
  // await service.storage.from("sends").remove(data.snapshot_paths);
  // The sent total is not lowered (FR-PRF-06 "unsent … still count").
  return notImplemented("unsend", checked.value);
});

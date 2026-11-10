// award_points · server-to-server only. The single writer of points_ledger
// +1 rows (ARCH §7; TF §8; AC-LDB-sec). In this schema the rule itself is
// public.svc_try_award, which record_open already calls inside its
// transaction, and a pg_cron sweep (svc_award_sweep) catches auto-live
// resources crossing the 7-day line (FR-LDB-02). This function exists for
// ops and replays: re-check one resource on demand.
// STUB: interface + validation only.
import { fail, notImplemented, preflight, readJson } from "../_shared/http.ts";
import { isServiceCall } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";

export interface AwardRequest {
  resource_id: string;
}
export interface AwardResponse {
  ok: boolean;
  awarded: boolean; // false when already earned, under 5 openers, ≤ 2 pages or still inside 7 days
}

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;
  if (!isServiceCall(req)) return fail("forbidden", 403); // never callable from the app

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<AwardRequest>(body, { resource_id: v.uuid() });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);

  // TODO(step 2): const { data } = await service.rpc("svc_try_award", { p_resource: checked.value.resource_id });
  // analytics: point_awarded
  return notImplemented("award_points", checked.value);
});

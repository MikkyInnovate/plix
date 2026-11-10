// report_resource · S34 (resource) and S17 ⋯ Report (sender).
// FR-MOD-02 reasons, FR-MOD-03 auto-hide at 3 distinct members (AC-MOD-03),
// FR-SND-07 sender reports to A02 › People (AC-SND-07b).
// STUB: interface + validation only. The threshold runs atomically in public.svc_file_report.
import { fail, notImplemented, preflight, readJson } from "../_shared/http.ts";
import { getUser } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";
import { REPORT_REASONS } from "../_shared/limits.ts";

export interface ReportRequest {
  target: "resource" | "sender";
  resource_id?: string; // target = resource
  send_id?: string; // target = sender: the reported send is attached (AC-SND-07b)
  reason: (typeof REPORT_REASONS)[number]; // sender reasons reuse this list: ASSUMED (OPEN Q9)
  note?: string;
}
export interface ReportResponse {
  ok: boolean;
  hidden?: boolean; // true when this was the 3rd distinct report (FR-MOD-03)
  already_reported?: boolean;
  error?: "not_found" | "own_resource";
}

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401, { reason: "report" }); // FS S34 "Guests → sign-in sheet"

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<ReportRequest>(body, {
    target: v.oneOf(["resource", "sender"] as const),
    resource_id: v.optional(v.uuid()),
    send_id: v.optional(v.uuid()),
    reason: v.oneOf(REPORT_REASONS),
    note: v.optional(v.string(1, 500)),
  });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);
  const p = checked.value;
  if (p.target === "resource" && !p.resource_id) return fail("bad_request", 400, ["resource_id required"]);
  if (p.target === "sender" && !p.send_id) return fail("bad_request", 400, ["send_id required"]);

  // TODO(step 2, feature F8 "Report"):
  // const { data } = await serviceClient().rpc("svc_file_report", { p_reporter: user.id, p_payload: p });
  // return json(data);  → S34 shows "Thanks. We'll take a look."
  // analytics: report_submitted
  return notImplemented("report_resource", p);
});

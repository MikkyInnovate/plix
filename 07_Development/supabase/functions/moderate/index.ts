// moderate · A01–A04, admins only (FR-MOD-01..06, FR-SND-07, FR-LDB-03, AC-SEC-02).
// Checked twice: here (is_admin via the caller's JWT) and inside svc_moderate.
// STUB: interface + validation only.
import { fail, notImplemented, preflight, readJson } from "../_shared/http.ts";
import { getUser, isAdmin } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";

export const ACTIONS = [
  // A01 review queue
  "approve", "needs_fix", "reject", "edit_metadata",
  // A02 reports, takedowns, People
  "hide", "restore", "remove", "uphold_report", "dismiss_report", "restore_sending",
  // Takedowns: Decision_Log 2026-11-06 "Takedown (dev Q-b)"
  "takedown_hide", "takedown_uphold", "takedown_dismiss", "takedown_reject",
  // A03 points audit
  "reverse_point", "suspend", "flag_farm_install",
  // A04 catalogue
  "add_subject", "add_institution", "merge_request",
] as const;

export interface ModerateRequest {
  action: (typeof ACTIONS)[number];
  args: {
    resource_id?: string;
    report_id?: string;
    takedown_id?: string;
    profile_id?: string;
    install_id?: string;
    request_id?: string;
    institution_id?: string;
    reason?: string; // required for needs_fix, reject, remove: "See why" shows it (FR-PUB-08)
    [k: string]: unknown;
  };
}

const NEEDS_REASON = new Set(["needs_fix", "reject", "remove"]);

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401);
  if (!(await isAdmin(req))) return fail("forbidden", 403); // AC-SEC-02

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<ModerateRequest>(body, {
    action: v.oneOf(ACTIONS),
    args: (x, k) => (x && typeof x === "object" && !Array.isArray(x) ? null : `${k}: must be an object`),
  });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);
  const { action, args } = checked.value;
  if (NEEDS_REASON.has(action) && (typeof args.reason !== "string" || args.reason.trim().length < 3)) {
    return fail("bad_request", 400, ["reason required"]);
  }

  // TODO(step 2, feature F-admin):
  // const { data } = await service.rpc("svc_moderate", { p_admin: user.id, p_action: action, p_args: args });
  // Storage: removed resources keep their files for the audit trail (ASSUMED). An upheld takedown may
  // also need the file deleted from the resources bucket: not decided, kept for now.
  // takedown_hide / takedown_uphold / takedown_dismiss need args.takedown_id (FR-MOD-05).
  return notImplemented("moderate", { action });
});

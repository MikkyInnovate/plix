// takedown_intake · W02 takedown form (Next.js posts here). Public, no account.
// FR-MOD-05 "the resource is hidden within 48 hours of a valid request",
// AC-MOD-05 "a takedown shows in A02 with a 48 h timer".
// The timer is takedown_requests.due_at = created_at + 48 h.
// Lifecycle (Decision_Log 2026-11-06 "Takedown (dev Q-b)", PM, reversible):
// a VALID request hides the resource within 48 h and pauses its point
// (`moderate` → takedown_hide). Upheld → removed + point reversed in the ledger
// (takedown_uphold). Dismissed → restored with its point (takedown_dismiss).
// Not valid → takedown_reject. Judging "valid" needs a person, so hiding is an
// admin action; A02 sorts open requests by due_at.
// STUB: interface + validation only.
import { fail, notImplemented, preflight, readJson } from "../_shared/http.ts";
import { v, validate } from "../_shared/validate.ts";

export interface TakedownRequest {
  name: string; // W02 fields (FS W02): name, email, role, link, statement, declaration
  email: string;
  role: string;
  link: string; // ideally https://useplix.app/r/<slug>
  statement: string;
  declaration: true;
}
export interface TakedownResponse {
  ok: boolean;
  takedown_id: string;
  due_at: string; // ISO time, created + 48 h
  resource_found: boolean;
}

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<TakedownRequest>(body, {
    name: v.string(1, 160),
    email: v.email(),
    role: v.string(1, 120),
    link: v.httpsUrl(),
    statement: v.string(10, 5000),
    declaration: v.isTrue(),
  });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);

  // TODO(step 2, feature W02):
  // 1. bot protection (captcha or rate limit per IP: not chosen yet)
  // 2. const { data } = await service.rpc("svc_takedown_intake", { p_payload: checked.value })
  // 3. alert the admins (email or A02 badge: not specified in the PRD)
  // The requester's email is admin-only and never shown publicly (AC-PRF-03 spirit; PRD §6 Privacy).
  return notImplemented("takedown_intake", { link: checked.value.link });
});

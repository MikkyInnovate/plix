// record_open · S32 [Download] and S33 Viewer. Guests and members.
// FR-EXP-05 download without an account (AC-ONB-01, AC-EXP-05),
// FR-LDB-02 the point on the 5th distinct opener (AC-LDB-02),
// FR-LDB-04 distinct per member or install + farm check,
// AC-MOD-05 hidden resources stop downloading.
// Returns a short-lived signed URL for the private `resources` bucket.
// STUB: interface + validation only. Rules in public.svc_record_open / svc_try_award.
import { fail, notImplemented, preflight, readJson } from "../_shared/http.ts";
import { getUser } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";

export interface OpenRequest {
  resource_id: string;
  install_id: string; // anonymous install ID (PRD §6 Privacy), sent by guests and members
}
export interface OpenResponse {
  ok: boolean;
  url?: string; // signed, LIMITS.signedUrlSeconds
  size_bytes?: number; // shown before download (FR-EXP-04)
  counted?: boolean;
  error?: "unavailable"; // "This resource is no longer available."
}

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const user = await getUser(req); // null = guest, which is fine here
  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<OpenRequest>(body, { resource_id: v.uuid(), install_id: v.uuid() });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);

  // TODO(step 2, feature F3 "Find and download" + F5 "Earning a point"):
  // 1. rate-limit per IP and per install (R10 in Technical_Feasibility; numbers TBD)
  // 2. const { data } = await service.rpc("svc_record_open", { p_resource, p_profile: user?.id ?? null, p_install })
  // 3. data.ok === false → 410 { error: "unavailable" }
  // 4. read pdf_path with the service client; createSignedUrl(pdf_path, LIMITS.signedUrlSeconds)
  // 5. analytics: resource_downloaded {guest: !user}
  // Known gap: install IDs are minted by the client, so 5 fake installs can still farm a point.
  // Candidate fix: Play Integrity verdict on first launch (not researched; OPEN Q4).
  return notImplemented("record_open", { ...checked.value, member: Boolean(user) });
});

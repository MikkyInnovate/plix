// publish_resource · S40 → S41 (and the offline "Waiting to publish" queue, AC-PUB-10).
// FR-PUB-01..09, FR-MOD-01, AC-PUB-03/04/05/07/09, AC-PUB-01b.
// STUB: interface + validation only. Rules live in public.svc_publish (migration 0600).
import { fail, notImplemented, preflight, readJson } from "../_shared/http.ts";
import { getUser } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";
import { LICENCES, LIMITS, RESOURCE_TYPES } from "../_shared/limits.ts";

/** Request body. The client has already uploaded the snapshot to staging/{uid}/… */
export interface PublishRequest {
  resource_id?: string; // set = "Update published version" (FR-PUB-06)
  source_document_id?: string;
  type: (typeof RESOURCE_TYPES)[number];
  title: string;
  subject_id: string;
  course_code?: string; // required for past questions (FR-PUB-03)
  institution_id?: string; // required for past questions (FR-PUB-03)
  level?: string;
  year?: number;
  licence?: (typeof LICENCES)[number]; // required for textbooks (FR-PUB-04)
  source_url?: string; // required for open licences (FR-PUB-04)
  staged_pdf_path: string; // staging/{uid}/{uuid}.pdf, the snapshot (FR-PUB-06)
  staged_thumb_path?: string; // staging/{uid}/{uuid}.webp, ≤ 50 KB, rendered on the phone (ASSUMED)
  page_count: number;
  confirm_rights: true; // FR-PUB-05 / AC-PUB-05: Publish stays disabled until ticked
  ack_near_duplicate?: boolean; // FR-PUB-07: the person saw the near-duplicate warning
}

/** `outcome` maps to S40/S41 states (FS S40, S41). */
export interface PublishResponse {
  ok: boolean;
  outcome:
    | "live" // "It's live. Share it." (T2)
    | "in_review" // "In review. Usually within 24 h." (T2)
    | "duplicate" // "Someone already shared this. View it."
    | "near_duplicate" // warning, re-send with ack_near_duplicate
    | "already_published"
    | "rate_limited" // 21st in a day (AC-PUB-09)
    | "suspended" // FR-MOD-06
    | "not_allowed"
    | "no_profile";
  resource_id?: string;
  slug?: string; // useplix.app/r/<slug> (FR-SHR-01)
  existing_resource_id?: string | null;
  restored?: boolean; // same ID and link after Make private (AC-PUB-01b)
}

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401, { reason: "publish" }); // FR-ONB-06

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);

  const checked = validate<PublishRequest>(body, {
    resource_id: v.optional(v.uuid()),
    source_document_id: v.optional(v.uuid()),
    type: v.oneOf(RESOURCE_TYPES),
    title: v.string(1, LIMITS.titleMax),
    subject_id: v.uuid(),
    course_code: v.optional(v.string(2, LIMITS.courseCodeMax)),
    institution_id: v.optional(v.uuid()),
    level: v.optional(v.string(1, 24)),
    year: v.optional(v.int(1950, 2100)),
    licence: v.optional(v.oneOf(LICENCES)),
    source_url: v.optional(v.httpsUrl()),
    staged_pdf_path: v.ownPath(user.id, [".pdf"]),
    staged_thumb_path: v.optional(v.ownPath(user.id, [".webp", ".jpg"])),
    page_count: v.int(1, LIMITS.maxPages),
    confirm_rights: v.isTrue(),
    ack_near_duplicate: v.optional(v.bool()),
  });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);
  const p = checked.value;

  // Cross-field rules (also enforced by table constraints).
  const errors: string[] = [];
  if (p.type === "past_questions" && (!p.course_code || !p.institution_id)) {
    errors.push("past questions need a course code and a university (FR-PUB-03, AC-PUB-03)");
  }
  if (p.type === "textbook" && !p.licence) errors.push("textbooks need a licence (FR-PUB-04, AC-PUB-04)");
  if (p.licence === "open_licence" && !p.source_url) errors.push("open licences need a source link (FR-PUB-04)");
  if (errors.length) return fail("bad_request", 400, errors);

  // TODO(Phase 07 step 2, feature F4 "Publish"):
  // 1. service.storage.from("staging").download(p.staged_pdf_path); refuse if > LIMITS.maxFileBytes
  //    or the bytes don't start with "%PDF-" (FR-DOC-04 "damaged file").
  // 2. sha256 = hex(await crypto.subtle.digest("SHA-256", bytes))   (FR-PUB-07 exact hash)
  // 3. copy to resources/by-hash/{sha256}.pdf; thumb (≤ LIMITS.maxThumbBytes) to thumbs/{sha256}.webp
  // 4. service.rpc("svc_publish", { p_publisher: user.id, p_payload: { ...p, sha256, pdf_path, thumb_path, size_bytes } })
  // 5. outcome duplicate / near_duplicate / rate_limited / suspended → remove the copies made in step 3
  //    (unless another resource already references them); always remove the staged files.
  // 6. analytics: publish_submitted {type} (Acceptance_Criteria § Analytics)
  // Page count is taken from the phone. TODO: re-count server-side (pdf-lib) so FR-PUB-09's
  // "2 pages or fewer earn no points" can't be gamed.
  return notImplemented("publish_resource", p);
});

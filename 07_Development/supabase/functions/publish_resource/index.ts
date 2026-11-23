// publish_resource · S40 → S41 (and the offline "Waiting to publish" queue, AC-PUB-10).
// FR-PUB-01..09, FR-MOD-01, AC-PUB-03/04/05/07/09, AC-PUB-01b.
// Step 2 of 2: the phone has already uploaded the snapshot to R2 through upload_url.
// Rules live in public.svc_publish (migration 0600); this function owns the files.
import { fail, json, preflight, readJson } from "../_shared/http.ts";
import { getUser, serviceClient } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";
import { LICENCES, LIMITS, RESOURCE_TYPES } from "../_shared/limits.ts";
import { r2Configured, r2Copy, r2Delete, r2GetBytes, r2Head, R2_PREFIX } from "../_shared/r2.ts";

/** Request body. The client has already uploaded the snapshot to staging/{uid}/… */
export interface PublishRequest {
  resource_id?: string; // set = "Update published version" (FR-PUB-06)
  source_document_id?: string;
  type: (typeof RESOURCE_TYPES)[number];
  title: string;
  // FR-PUB-03 named a subject. The live catalogue is course-based (catalogue_courses),
  // so the subject is optional and the course code carries the classification
  // (migration 20261123000100).
  subject_id?: string;
  course_code?: string; // required for past questions (FR-PUB-03)
  institution_id?: string; // required for past questions (FR-PUB-03)
  level?: string;
  year?: number;
  licence?: (typeof LICENCES)[number]; // required for textbooks (FR-PUB-04)
  source_url?: string; // required for open licences (FR-PUB-04)
  staged_pdf_path: string; // <uid>/<uuid>.pdf under staging/, from upload_url
  staged_thumb_path?: string; // <uid>/<uuid>.jpg under staging/, ≤ 50 KB, rendered on the phone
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
    | "no_profile"
    | "damaged" // not a PDF, or empty (FR-DOC-04)
    | "too_large" // over LIMITS.maxFileBytes
    | "upload_missing"; // the staged file isn't there (expired or never uploaded)
  resource_id?: string;
  slug?: string; // useplix.app/r/<slug> (FR-SHR-01)
  existing_resource_id?: string | null;
  restored?: boolean; // same ID and link after Make private (AC-PUB-01b)
}

const hex = (buf: ArrayBuffer) => [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, "0")).join("");

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401, { reason: "publish" }); // FR-ONB-06
  if (!r2Configured()) return fail("internal", 500, "R2 secrets are not set on this project");

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);

  const checked = validate<PublishRequest>(body, {
    resource_id: v.optional(v.uuid()),
    source_document_id: v.optional(v.uuid()),
    type: v.oneOf(RESOURCE_TYPES),
    title: v.string(1, LIMITS.titleMax),
    subject_id: v.optional(v.uuid()),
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

  const stagedPdf = R2_PREFIX.staging + p.staged_pdf_path;
  const stagedThumb = p.staged_thumb_path ? R2_PREFIX.staging + p.staged_thumb_path : null;
  const cleanupStaged = async () => {
    await r2Delete(stagedPdf);
    if (stagedThumb) await r2Delete(stagedThumb);
  };
  const outcome = async (res: PublishResponse, status = 200) => {
    await cleanupStaged();
    return json(res, status);
  };

  // 1. The staged file: present, within the size cap, and really a PDF (FR-DOC-04).
  const head = await r2Head(stagedPdf);
  if (!head) return json({ ok: false, outcome: "upload_missing" } satisfies PublishResponse, 409);
  if (head.size === 0 || head.size > LIMITS.maxFileBytes) {
    return outcome({ ok: false, outcome: head.size === 0 ? "damaged" : "too_large" }, 413);
  }
  const bytes = await r2GetBytes(stagedPdf);
  const magic = new TextDecoder().decode(bytes.subarray(0, 5));
  if (magic !== "%PDF-") return outcome({ ok: false, outcome: "damaged" }, 422);

  // 2. Exact hash (FR-PUB-07).
  const sha256 = hex(await crypto.subtle.digest("SHA-256", new Uint8Array(bytes)));
  const pdfKey = `${R2_PREFIX.resources}${sha256}.pdf`;

  // 3. Content-addressed copy. Skip if the same bytes are already stored.
  const pdfExisted = (await r2Head(pdfKey)) !== null;
  if (!pdfExisted) await r2Copy(stagedPdf, pdfKey, "application/pdf");

  let thumbKey: string | null = null;
  if (stagedThumb) {
    const th = await r2Head(stagedThumb);
    if (th && th.size > 0 && th.size <= LIMITS.maxThumbBytes) {
      thumbKey = `${R2_PREFIX.thumbs}${sha256}.jpg`;
      await r2Copy(stagedThumb, thumbKey, "image/jpeg");
    }
  }

  // 4. The rules (duplicate, near-duplicate, rate limit, review vs auto-live).
  const service = serviceClient();
  const { data, error } = await service.rpc("svc_publish", {
    p_publisher: user.id,
    p_payload: {
      ...p,
      sha256,
      pdf_path: pdfKey,
      thumb_path: thumbKey,
      size_bytes: bytes.byteLength,
    },
  });
  if (error || !data) {
    console.error("svc_publish error:", error);
    if (!pdfExisted) await r2Delete(pdfKey);
    if (thumbKey) await r2Delete(thumbKey);
    return outcome({ ok: false, outcome: "not_allowed" }, 500);
  }

  const result = data as Omit<PublishResponse, "ok">;
  const published = result.outcome === "live" || result.outcome === "in_review";

  // 5. Refused: remove the copies made in step 3 unless another resource uses them.
  if (!published && !pdfExisted) {
    const { count } = await service.from("resources").select("id", { count: "exact", head: true })
      .eq("pdf_path", pdfKey);
    if (!count) {
      await r2Delete(pdfKey);
      if (thumbKey) await r2Delete(thumbKey);
    }
  }

  // 6. analytics: publish_submitted {type} (Acceptance_Criteria § Analytics). TODO: events table.
  // Page count comes from the phone. TODO: re-count server-side so FR-PUB-09's
  // "2 pages or fewer earn no points" can't be gamed.
  return outcome({ ok: published, ...result });
});

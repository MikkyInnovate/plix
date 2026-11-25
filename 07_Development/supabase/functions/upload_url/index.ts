// upload_url · S40 Publish, step 1 of 2 (step 2 is publish_resource).
// The phone asks for a short-lived signed PUT URL and uploads the PDF snapshot
// (and optionally its thumbnail) straight to R2 at staging/<uid>/<uuid>.<ext>.
// Members only (FR-ONB-06). Decision 2026-11-15: all files on R2, signed links only.
import { fail, json, preflight, readJson } from "../_shared/http.ts";
import { getUser } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";
import { LIMITS } from "../_shared/limits.ts";
import { createR2SignedUploadUrl, R2_PREFIX, r2Configured } from "../_shared/r2.ts";

export interface UploadUrlRequest {
  size_bytes: number; // checked again after upload in publish_resource
  with_thumb?: boolean;
}

export interface UploadUrlResponse {
  ok: true;
  pdf: { path: string; url: string; content_type: "application/pdf" };
  thumb?: { path: string; url: string; content_type: "image/jpeg" };
  expires_in: number;
}

const EXPIRES = 600; // 10 minutes: a 50 MB upload on slow 3G needs the headroom

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401, { reason: "publish" });
  if (!r2Configured()) return fail("internal", 500, "R2 secrets are not set on this project");

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<UploadUrlRequest>(body, {
    size_bytes: v.int(1, LIMITS.maxFileBytes),
    with_thumb: v.optional(v.bool()),
  });
  if (!checked.ok) return fail("bad_request", 400, checked.errors); // over 50 MB lands here

  // Paths are relative to the staging prefix: "<uid>/<uuid>.pdf". That's the
  // shape publish_resource's ownPath() check expects.
  const id = crypto.randomUUID();
  const pdfPath = `${user.id}/${id}.pdf`;
  const res: UploadUrlResponse = {
    ok: true,
    pdf: {
      path: pdfPath,
      url: await createR2SignedUploadUrl(R2_PREFIX.staging + pdfPath, "application/pdf", EXPIRES),
      content_type: "application/pdf",
    },
    expires_in: EXPIRES,
  };
  if (checked.value.with_thumb) {
    const thumbPath = `${user.id}/${id}.jpg`;
    res.thumb = {
      path: thumbPath,
      url: await createR2SignedUploadUrl(R2_PREFIX.staging + thumbPath, "image/jpeg", EXPIRES),
      content_type: "image/jpeg",
    };
  }
  return json(res);
});

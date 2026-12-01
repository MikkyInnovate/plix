// record_open · S32 [Download] and S33 Viewer. Guests and members.
// FR-EXP-05 download without an account (AC-ONB-01, AC-EXP-05),
// FR-LDB-02 the point on the 5th distinct opener (AC-LDB-02),
// FR-LDB-04 distinct per member or install + farm check,
// AC-MOD-05 hidden resources stop downloading.
// Decision 2026-11-15: Returns a short-lived signed URL for Cloudflare R2 (plix-library bucket).
// Staging files are permission: pending; only permission = 'granted' can be downloaded.
import { fail, json, preflight, readJson } from "../_shared/http.ts";
import { getUser, serviceClient } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";
import { LIMITS } from "../_shared/limits.ts";
import { createR2SignedDownloadUrl } from "../_shared/r2.ts";

export interface OpenRequest {
  resource_id: string;
  install_id: string; // anonymous install ID (PRD §6 Privacy), sent by guests and members
  // 2026-12-01 points live patch: false = only record the open, no download link.
  // The app still downloads through the live get_resource_url RPC and calls this
  // once per resource just to count the opener. Defaults to true (sign a link).
  sign?: boolean;
}

export interface OpenResponse {
  ok: boolean;
  url?: string; // signed R2 S3 URL, LIMITS.signedUrlSeconds
  size_bytes?: number; // shown before download (FR-EXP-04)
  counted?: boolean;
  reason?: string; // why an open didn't count: self | repeat | farm_check (debugging only, never shown)
  error?: "unavailable"; // "This resource is no longer available."
}

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const user = await getUser(req); // null = guest, which is fine here
  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);

  const checked = validate<OpenRequest>(body, {
    resource_id: v.uuid(),
    install_id: v.uuid(),
    sign: v.optional(v.bool()),
  });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);

  const { resource_id, install_id } = checked.value;
  const sign = checked.value.sign !== false;
  const service = serviceClient();

  // 1. Verify resource exists, is live, and has permission granted.
  // "Nothing in staging/ goes public yet. Every file is 'permission pending'.
  // Only show rows with permission = granted; other courses show 'Coming soon'."
  const { data: resource, error: resError } = await service
    .from("resources")
    .select("id, status, permission, pdf_path, size_bytes")
    .eq("id", resource_id)
    .single();

  if (resError || !resource) {
    return json({ ok: false, error: "unavailable" } satisfies OpenResponse, 410);
  }

  // Gated check: status must be live and permission must be granted
  if (resource.status !== "live" || resource.permission !== "granted") {
    return json({ ok: false, error: "unavailable" } satisfies OpenResponse, 410);
  }

  // 2. Record the open and trigger point award calculation on 5th distinct opener
  let counted = false;
  let reason: string | undefined;
  try {
    const { data: rpcData, error: rpcError } = await service.rpc("svc_record_open", {
      p_resource: resource_id,
      p_profile: user?.id ?? null,
      p_install: install_id,
    });
    if (rpcError) console.error("svc_record_open rpc error:", rpcError.message);
    if (!rpcError && rpcData) {
      const r = rpcData as Record<string, unknown>;
      counted = Boolean(r.counted);
      if (typeof r.reason === "string") reason = r.reason;
    }
  } catch (err) {
    console.error("svc_record_open error:", err);
  }

  if (!sign) {
    return json({ ok: true, counted, reason } satisfies OpenResponse);
  }

  // 3. Generate Cloudflare R2 short-lived signed download link (default 300s = 5m)
  try {
    const signedUrl = await createR2SignedDownloadUrl(
      resource.pdf_path,
      LIMITS.signedUrlSeconds,
    );

    return json({
      ok: true,
      url: signedUrl,
      size_bytes: resource.size_bytes,
      counted,
    } satisfies OpenResponse);
  } catch (err) {
    console.error("createR2SignedDownloadUrl error:", err);
    return fail("internal", 500, "Unable to generate download link");
  }
});

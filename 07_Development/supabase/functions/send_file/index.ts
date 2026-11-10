// send_file · S42 → S43. FR-SND-01..09, AC-SND-02/04/07/08/09.
// STUB: interface + validation only. Privacy, blocks, limits and Requests
// routing run in public.svc_create_sends (migration 0600).
import { fail, notImplemented, preflight, readJson } from "../_shared/http.ts";
import { getUser } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";
import { LIMITS } from "../_shared/limits.ts";

export interface SendRequest {
  kind: "doc_copy" | "resource_ref"; // FR-SND-02 private doc → snapshot copy; FR-SND-03 public → reference
  recipients: string[]; // handles without "@", 1–10 (FR-SND-01)
  note?: string; // ≤ 140 (FR-SND-01)
  // doc_copy:
  title?: string;
  staged_pdf_path?: string; // staging/{uid}/{uuid}.pdf, a snapshot of the private document
  page_count?: number;
  // resource_ref:
  resource_id?: string;
}
export interface SendResponse {
  ok: boolean;
  batch_id?: string; // what Unsend needs (S43 toast)
  created?: { recipient_id: string; status: "request" | "delivered"; send_id: string | null }[];
  refused?: { recipient_id: string; reason: "no_such_handle" | "not_accepting" }[]; // "@x isn't accepting files"
  error?: "tag_required" | "sending_paused" | "recipients_1_to_10" | "daily_limit" | "resource_unavailable";
}

const HANDLE = /^[A-Za-z0-9_]{3,24}$/; // same rule as profiles.handle (ASSUMED charset, OPEN Q7)

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401, { reason: "send" }); // FR-SND-01 "guests are asked to sign in"

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<SendRequest>(body, {
    kind: v.oneOf(["doc_copy", "resource_ref"] as const),
    recipients: v.array((x, k) => (typeof x === "string" && HANDLE.test(x.replace(/^@/, "")) ? null : `${k}: not a handle`), 1, LIMITS.sendRecipientsMax),
    note: v.optional(v.string(1, LIMITS.sendNoteMax)),
    title: v.optional(v.string(1, LIMITS.titleMax)),
    staged_pdf_path: v.optional(v.ownPath(user.id, [".pdf"])),
    page_count: v.optional(v.int(1, LIMITS.maxPages)),
    resource_id: v.optional(v.uuid()),
  });
  if (!checked.ok) return fail("bad_request", 400, checked.errors);
  const p = checked.value;
  if (p.kind === "doc_copy" && (!p.staged_pdf_path || !p.title || !p.page_count)) {
    return fail("bad_request", 400, ["doc_copy needs title, staged_pdf_path and page_count"]);
  }
  if (p.kind === "resource_ref" && !p.resource_id) return fail("bad_request", 400, ["resource_ref needs resource_id"]);

  // TODO(step 2, feature F9 "Send to a handle"):
  // 1. resolve handles → profile ids via public_profiles (case-insensitive); unknown → "No one with that handle"
  // 2. doc_copy: download staged file, check size ≤ LIMITS.maxFileBytes (FR-SND-08 "same file-size limits")
  // 3. service.rpc("svc_create_sends", { p_sender: user.id, p_payload: { kind, recipient_ids, title, page_count, size_bytes, resource_id, note } })
  // 4. doc_copy: copy the staged PDF to sends/{snapshot_path} for each created row; then delete the staged file
  // 5. analytics: send_created {kind, recipients}
  // Pushes ("@tolu sent you a file" / "wants to send you a file", FR-SND-06) are queued by the SQL and sent by `notify`.
  return notImplemented("send_file", p);
});

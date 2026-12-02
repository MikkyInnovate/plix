// send_file · S42 → S43. FR-SND-01..09, AC-SND-02/04/07/08/09.
// Privacy, blocks, the daily limit and Requests routing run in public.svc_send
// (migration 20261201000300_sends_live_patch.sql). This function authenticates,
// validates, checks the staged PDF on R2, calls svc_send with the service key,
// then copies the snapshot to one private object per recipient.
//
// Two kinds (FR-SND-02/03):
//   doc_copy      a private Library document. The phone first gets a signed PUT
//                 from upload_url and uploads to staging/<uid>/<uuid>.pdf, then
//                 sends that path here. Each recipient gets their own copy at
//                 sends/<recipient>/<send id>.pdf. The staged file is deleted.
//   resource_ref  a public resource already on R2: no copy, the send points at it.
//
// The answer never says which recipients got a Request, were blocked or were
// delivered straight away (AC-SND-04c, AC-SND-07): only "sent" or "isn't
// accepting files" / "no one with that handle".
import { fail, json, preflight, readJson } from "../_shared/http.ts";
import { getUser, serviceClient } from "../_shared/auth.ts";
import { v, validate } from "../_shared/validate.ts";
import { LIMITS } from "../_shared/limits.ts";
import { r2Configured, r2Copy, r2Delete, r2GetHead, r2Head, R2_PREFIX } from "../_shared/r2.ts";

export interface SendRequest {
  kind: "doc_copy" | "resource_ref";
  recipients: string[]; // handles, "@" optional, 1–10 (FR-SND-01)
  note?: string; // ≤ 140 (FR-SND-01)
  // doc_copy:
  title?: string;
  staged_pdf_path?: string; // <uid>/<uuid>.pdf under staging/, from upload_url
  page_count?: number;
  // resource_ref:
  resource_id?: string;
}

export type SendError =
  | "tag_required" // the sender has no Tag yet
  | "sending_paused" // FR-SND-07 Uphold, or a suspended account
  | "recipients_1_to_10"
  | "daily_limit" // AC-SND-08: "You've reached today's sending limit. Try again tomorrow."
  | "resource_unavailable" // made private or removed
  | "nobody_reached" // every handle was refused: see `refused`
  | "upload_missing" // the staged file isn't on R2 (upload failed or expired)
  | "too_large"
  | "damaged" // not a PDF
  | "copy_failed"; // R2 copy failed: nothing was sent, try again

type Refused = { handle: string; reason: "no_such_handle" | "not_accepting" };

export interface SendResponse {
  ok: boolean;
  batch_id?: string; // what Unsend needs (S43 snackbar)
  sent?: string[]; // handles without "@", told "Sent to …"
  refused?: Refused[];
  error?: SendError;
}

const HANDLE = /^@?[A-Za-z0-9_.]{1,30}$/;

type SvcSend = {
  ok: boolean;
  error?: SendError | "bad_request";
  batch_id?: string;
  sent?: string[];
  refused?: Refused[];
  copies?: { send_id: string; key: string }[];
};

Deno.serve(async (req) => {
  const early = preflight(req);
  if (early) return early;

  const user = await getUser(req);
  if (!user) return fail("sign_in_required", 401, { reason: "send" }); // FR-SND-01 "guests are asked to sign in"

  const body = await readJson(req);
  if (!body) return fail("bad_request", 400);
  const checked = validate<SendRequest>(body, {
    kind: v.oneOf(["doc_copy", "resource_ref"] as const),
    recipients: v.array(
      (x, k) => (typeof x === "string" && HANDLE.test(x.trim()) ? null : `${k}: not a handle`),
      1,
      LIMITS.sendRecipientsMax,
    ),
    note: v.optional(v.string(0, LIMITS.sendNoteMax)),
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

  const staged = p.kind === "doc_copy" ? R2_PREFIX.staging + p.staged_pdf_path : null;
  const refuse = async (error: SendError, status: number, refused?: Refused[]) => {
    if (staged) await r2Delete(staged);
    const res: SendResponse = { ok: false, error };
    if (refused) res.refused = refused;
    return json(res, status);
  };

  // doc_copy: the snapshot must be on R2, within the upload limit, and a PDF (FR-SND-08).
  let sizeBytes = 0;
  if (staged) {
    if (!r2Configured()) return fail("internal", 500, "R2 secrets are not set on this project");
    const head = await r2Head(staged);
    if (!head) return json({ ok: false, error: "upload_missing" } satisfies SendResponse, 409);
    if (head.size < 1 || head.size > LIMITS.maxFileBytes) return await refuse("too_large", 413);
    const magic = new TextDecoder().decode((await r2GetHead(staged, 5)).subarray(0, 5));
    if (magic !== "%PDF-") return await refuse("damaged", 422);
    sizeBytes = head.size;
  }

  const service = serviceClient();
  const { data, error } = await service.rpc("svc_send", {
    p_sender: user.id,
    p_payload: {
      kind: p.kind,
      handles: p.recipients.map((h) => h.trim().replace(/^@/, "")),
      note: p.note?.trim() || null,
      title: p.title?.trim() ?? null,
      page_count: p.page_count ?? null,
      size_bytes: staged ? sizeBytes : null,
      resource_id: p.resource_id ?? null,
    },
  });
  if (error || !data) {
    console.error("svc_send:", error?.message);
    if (staged) await r2Delete(staged);
    return fail("internal", 500);
  }
  const r = data as SvcSend;
  if (!r.ok) {
    if (!r.error || r.error === "bad_request") {
      if (staged) await r2Delete(staged);
      return fail("bad_request", 400);
    }
    return await refuse(r.error, r.error === "daily_limit" ? 429 : 409, r.refused);
  }

  // One private copy per recipient (FR-SND-02: a snapshot; later edits never reach it).
  // Blocked recipients have no row and so no copy.
  if (staged && r.copies && r.copies.length > 0) {
    const results = await Promise.allSettled(r.copies.map((c) => r2Copy(staged, c.key, "application/pdf")));
    if (results.some((x) => x.status === "rejected")) {
      for (const x of results) if (x.status === "rejected") console.error("send copy:", String(x.reason).slice(0, 300));
      await service.rpc("svc_send_abort", { p_sender: user.id, p_batch: r.batch_id });
      await Promise.all(r.copies.map((c) => r2Delete(c.key)));
      return await refuse("copy_failed", 502);
    }
  }
  if (staged) await r2Delete(staged);

  // `copies` (R2 keys, send ids) stays on the server.
  return json({ ok: true, batch_id: r.batch_id, sent: r.sent ?? [], refused: r.refused ?? [] } satisfies SendResponse);
});

// Shared HTTP helpers for Plix Edge Functions (Deno, Supabase Edge Runtime).
// NOT RUN: no Deno or Supabase CLI on the machine that wrote this (2026-11-06).

export type ErrorCode =
  | "bad_request"
  | "sign_in_required" // FR-ONB-06: guests are asked to sign in to publish, back up, report or send
  | "forbidden" // AC-SEC-02
  | "not_found"
  | "method_not_allowed"
  | "not_implemented" // stub: validation done, the step-2 pipeline isn't built yet
  | "internal";

const CORS = {
  "Access-Control-Allow-Origin": "*", // TODO(step 2): restrict to https://useplix.app for the W02/W03 routes
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
  });
}

// Raw error codes never reach the person (FS Global states "Error: raw error
// codes never show"). The app maps `error` to voice-and-tone §4 copy.
export function fail(error: ErrorCode, status: number, details?: unknown): Response {
  return json({ ok: false, error, details }, status);
}

/** Handles CORS preflight and method checks. Returns a Response to send, or null to continue. */
export function preflight(req: Request, method: "POST" = "POST"): Response | null {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== method) return fail("method_not_allowed", 405);
  return null;
}

export async function readJson(req: Request): Promise<Record<string, unknown> | null> {
  try {
    const body = await req.json();
    return body && typeof body === "object" && !Array.isArray(body) ? body as Record<string, unknown> : null;
  } catch {
    return null;
  }
}

/** Stub exit: the request was authenticated and validated; the work isn't built yet. */
export function notImplemented(fn: string, validated: unknown): Response {
  return fail("not_implemented", 501, { fn, validated });
}

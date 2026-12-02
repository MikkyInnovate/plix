// notify · server-to-server Edge Function.
// Drains `public.push_outbox` and sends live push notifications via FCM HTTP v1
// (which delivers to both iOS via APNs and Android via FCM).
//
// Secrets required on Supabase:
//   FCM_SERVICE_ACCOUNT_JSON  (contents of Firebase service account JSON)
//
// Deploy:
//   supabase functions deploy notify --no-verify-jwt
//
// Auth: Bearer <SUPABASE_SERVICE_ROLE_KEY>

import { createClient } from "npm:@supabase/supabase-js@2";

type PushKind =
  | "send_received"
  | "send_request"
  | "status_change"
  | "helped"
  | "top10"
  | "icon_earned";

interface OutboxRow {
  id: number;
  profile_id: string;
  kind: PushKind;
  data: Record<string, unknown>;
  created_at: string;
}

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
  });
}

function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === "string" ? new TextEncoder().encode(input) : input;
  let binary = "";
  for (let i = 0; i < bytes.length; i++) binary += String.fromCharCode(bytes[i]);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function pemToDer(pem: string): Uint8Array {
  const clean = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const bin = atob(clean);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

async function getGoogleAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = base64UrlEncode(
    JSON.stringify({
      iss: sa.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: "https://oauth2.googleapis.com/token",
      iat: now,
      exp: now + 3600,
    }),
  );
  const signingInput = `${header}.${claim}`;
  const key = await crypto.subtle.importKey(
    "pkcs8",
    pemToDer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    new TextEncoder().encode(signingInput),
  );
  const jwt = `${signingInput}.${base64UrlEncode(new Uint8Array(sig))}`;

  const resp = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });
  if (!resp.ok) {
    throw new Error(`OAuth token exchange failed (${resp.status}): ${await resp.text()}`);
  }
  const payload = await resp.json() as { access_token?: string };
  if (!payload.access_token) throw new Error("Missing access_token in OAuth response");
  return payload.access_token;
}

function renderMessage(rows: OutboxRow[]): { title: string; body: string; kind: PushKind } {
  const first = rows[0];
  if (rows.length > 1) {
    return {
      title: "Plix",
      body: `You have ${rows.length} new updates in Plix.`,
      kind: first.kind,
    };
  }
  const d = first.data ?? {};
  const handle = String(d.handle ?? "someone").replace(/^@/, "");
  const docTitle = String(d.title ?? "your notes");
  const icon = String(d.icon ?? "new");
  const status = String(d.status ?? "live");

  switch (first.kind) {
    case "send_received":
      return {
        title: `@${handle} sent you a file`,
        body: "Open Shared with me in Plix to view it.",
        kind: "send_received",
      };
    case "send_request":
      return {
        title: `@${handle} wants to send you a file`,
        body: "Review the request in Shared with me.",
        kind: "send_request",
      };
    case "status_change":
      if (status === "needs_fix") {
        return {
          title: `One fix needed on ${docTitle}`,
          body: "Open Me in Plix to see what to update.",
          kind: "status_change",
        };
      }
      if (status === "removed") {
        return {
          title: `${docTitle} was removed`,
          body: "Open Me in Plix for details.",
          kind: "status_change",
        };
      }
      return {
        title: `${docTitle} is live`,
        body: "Classmates can now find and study your notes.",
        kind: "status_change",
      };
    case "helped":
      return {
        title: `${docTitle} helped students 🎉`,
        body: "You earned points on your campus leaderboard.",
        kind: "helped",
      };
    case "top10":
      return {
        title: "You're in this month's top 10",
        body: "Check your rank on the campus leaderboard.",
        kind: "top10",
      };
    case "icon_earned":
      return {
        title: `You earned the ${icon} icon`,
        body: "Switch your Plix app icon in Settings.",
        kind: "icon_earned",
      };
  }
}

async function sendFcm(
  projectId: string,
  accessToken: string,
  token: string,
  title: string,
  body: string,
  kind: PushKind,
): Promise<"sent" | "unregistered" | "failed"> {
  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        message: {
          token,
          notification: { title, body },
          data: { kind },
          apns: {
            payload: {
              aps: { sound: "default" },
            },
          },
          android: {
            priority: "high",
            notification: { channel_id: "plix_events" },
          },
        },
      }),
    },
  );
  if (res.ok) return "sent";
  const text = await res.text();
  if (res.status === 404 || text.includes("UNREGISTERED")) return "unregistered";
  console.error("FCM send failed:", res.status, text);
  return "failed";
}

function allowedServerKeys(): string[] {
  const keys = new Set<string>();
  const legacy = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (legacy) keys.add(legacy);
  const custom = Deno.env.get("PLIX_NOTIFY_SECRET") ?? "";
  if (custom) keys.add(custom);
  const rawSecretMap = Deno.env.get("SUPABASE_SECRET_KEYS") ?? "";
  if (rawSecretMap) {
    try {
      const parsed = JSON.parse(rawSecretMap) as Record<string, unknown>;
      for (const v of Object.values(parsed)) {
        if (typeof v === "string" && v.length > 0) keys.add(v);
      }
    } catch {
      // ignore malformed env
    }
  }
  return Array.from(keys);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ ok: false, error: "method_not_allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const validKeys = allowedServerKeys();
  const authHeader = req.headers.get("Authorization") ?? "";
  const bearer = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";
  const apiKey = (req.headers.get("apikey") ?? "").trim();
  const callerKey = bearer || apiKey;

  if (validKeys.length === 0 || !callerKey || !validKeys.includes(callerKey)) {
    return json({ ok: false, error: "forbidden" }, 403);
  }

  const dbKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || validKeys[0];
  const rawSa = Deno.env.get("FCM_SERVICE_ACCOUNT_JSON") ?? "";
  if (!rawSa) {
    return json({ ok: false, error: "missing_fcm_service_account_json" }, 500);
  }

  let sa: ServiceAccount;
  try {
    sa = JSON.parse(rawSa) as ServiceAccount;
  } catch {
    return json({ ok: false, error: "invalid_fcm_service_account_json" }, 500);
  }

  const db = createClient(supabaseUrl, dbKey, { auth: { persistSession: false } });
  const accessToken = await getGoogleAccessToken(sa);

  // Optional direct test mode: { "test_profile_id": "<uuid>", "title": "...", "body": "..." }
  let bodyJson: Record<string, unknown> = {};
  try {
    bodyJson = await req.json() as Record<string, unknown>;
  } catch {
    // empty body is normal for scheduled drain calls
  }

  if (typeof bodyJson.test_profile_id === "string" && bodyJson.test_profile_id.length > 0) {
    const { data: devs } = await db
      .from("devices")
      .select("fcm_token")
      .eq("profile_id", bodyJson.test_profile_id);
    const tokens = (devs ?? []).map((d: { fcm_token: string }) => d.fcm_token);
    let sent = 0;
    for (const tok of tokens) {
      const outcome = await sendFcm(
        sa.project_id,
        accessToken,
        tok,
        String(bodyJson.title ?? "Plix"),
        String(bodyJson.body ?? "Live push notifications are working."),
        "status_change",
      );
      if (outcome === "sent") sent++;
      if (outcome === "unregistered") {
        await db.from("devices").delete().eq("fcm_token", tok);
      }
    }
    return json({ ok: true, mode: "test", devices: tokens.length, sent });
  }

  // Standard drain: fetch pending outbox rows
  const { data: pending, error: fetchErr } = await db
    .from("push_outbox")
    .select("id, profile_id, kind, data, created_at")
    .is("sent_at", null)
    .order("created_at", { ascending: true })
    .limit(500);

  if (fetchErr) {
    return json({ ok: false, error: fetchErr.message }, 500);
  }

  const rows = (pending ?? []) as OutboxRow[];
  if (rows.length === 0) return json({ ok: true, processed: 0, sent: 0 });

  // Group by profile_id
  const byProfile = new Map<string, OutboxRow[]>();
  for (const r of rows) {
    const list = byProfile.get(r.profile_id) ?? [];
    list.push(r);
    byProfile.set(r.profile_id, list);
  }

  const oneHourAgo = new Date(Date.now() - 60 * 60 * 1000).toISOString();
  let totalSent = 0;
  let totalMarked = 0;
  let rateLimited = 0;

  for (const [profileId, profileRows] of byProfile.entries()) {
    // FR-NOT-04: at most 1 push per hour per person
    const { data: recent } = await db
      .from("push_outbox")
      .select("id")
      .eq("profile_id", profileId)
      .gte("sent_at", oneHourAgo)
      .limit(1);

    if (recent && recent.length > 0) {
      rateLimited++;
      continue;
    }

    const { data: devs } = await db
      .from("devices")
      .select("fcm_token")
      .eq("profile_id", profileId);

    const tokens = (devs ?? []).map((d: { fcm_token: string }) => d.fcm_token);
    const { title, body, kind } = renderMessage(profileRows);
    const batchId = crypto.randomUUID();

    let deliveredAny = false;
    for (const tok of tokens) {
      const outcome = await sendFcm(sa.project_id, accessToken, tok, title, body, kind);
      if (outcome === "sent") {
        deliveredAny = true;
        totalSent++;
      } else if (outcome === "unregistered") {
        await db.from("devices").delete().eq("fcm_token", tok);
      }
    }

    // Mark sent when delivered OR when user has no registered devices (prevents infinite queue buildup)
    if (deliveredAny || tokens.length === 0) {
      const ids = profileRows.map((r) => r.id);
      await db
        .from("push_outbox")
        .update({ sent_at: new Date().toISOString(), batch_id: batchId })
        .in("id", ids);
      totalMarked += ids.length;
    }
  }

  return json({ ok: true, profiles: byProfile.size, sent: totalSent, marked: totalMarked, rateLimited });
});

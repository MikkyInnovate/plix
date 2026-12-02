// Cloudflare R2 over plain fetch (aws4fetch, the client Cloudflare documents for R2).
// Decision 2026-11-15: All Plix file storage lives in Cloudflare R2 (plix-library bucket).
// Never public; short-lived signed URLs only. The R2 keys live only in Edge Function
// secrets (`supabase secrets set R2_ACCESS_KEY_ID=… R2_SECRET_ACCESS_KEY=…`).
//
// 2026-11-30: replaced @aws-sdk/client-s3. On Supabase's Deno runtime its Node http handler crashed every request
// with "event loop error: TypeError: unexpected end of file" (HEAD and GET), so publish_resource returned 503.
// The SDK version lives in git history.

import { AwsClient } from "npm:aws4fetch@1.0.20";

const R2_ACCOUNT_ID = Deno.env.get("R2_ACCOUNT_ID") ?? "18049d9a6dd57c20063bfe45c3dde0f5";
const R2_ACCESS_KEY_ID = Deno.env.get("R2_ACCESS_KEY_ID") ?? "";
const R2_SECRET_ACCESS_KEY = Deno.env.get("R2_SECRET_ACCESS_KEY") ?? "";
export const R2_BUCKET = Deno.env.get("R2_BUCKET") ?? "plix-library";

/** Key prefixes inside the one bucket (migration 0500, CLOUDFLARE_SETUP.md). */
export const R2_PREFIX = {
  staging: "staging/", // member uploads land at staging/<uid>/<uuid>.pdf before publish
  resources: "resources/by-hash/",
  thumbs: "thumbs/",
  backups: "backups/",
  sends: "sends/",
} as const;

const aws = new AwsClient({
  accessKeyId: R2_ACCESS_KEY_ID,
  secretAccessKey: R2_SECRET_ACCESS_KEY,
  service: "s3",
  region: "auto",
});

const ENDPOINT = `https://${R2_ACCOUNT_ID}.r2.cloudflarestorage.com/${R2_BUCKET}`;
const encodeKey = (key: string) => key.split("/").map(encodeURIComponent).join("/");
const objectUrl = (key: string) => `${ENDPOINT}/${encodeKey(key)}`;

/** True when the R2 secrets are set, so callers can fail with a clear error. */
export function r2Configured(): boolean {
  return R2_ACCESS_KEY_ID.length > 0 && R2_SECRET_ACCESS_KEY.length > 0;
}

async function presign(key: string, method: string, expiresInSeconds: number, headers?: Record<string, string>) {
  const url = new URL(objectUrl(key));
  url.searchParams.set("X-Amz-Expires", String(expiresInSeconds));
  const signed = await aws.sign(url.toString(), { method, headers, aws: { signQuery: true } });
  return signed.url;
}

/** Short-lived signed download URL (default 5 minutes). */
export async function createR2SignedDownloadUrl(key: string, expiresInSeconds = 300): Promise<string> {
  return await presign(key, "GET", expiresInSeconds);
}

/**
 * Signed PUT URL the phone uploads straight to (the file never passes through
 * the Edge Function). Content-Type is signed, so the upload must send the same one.
 */
export async function createR2SignedUploadUrl(key: string, contentType: string, expiresInSeconds = 600): Promise<string> {
  return await presign(key, "PUT", expiresInSeconds, { "content-type": contentType });
}

/** Size of an object, or null if it doesn't exist. */
export async function r2Head(key: string): Promise<{ size: number } | null> {
  const res = await aws.fetch(objectUrl(key), { method: "HEAD" });
  if (res.status === 404) return null;
  if (!res.ok) throw new Error(`r2: HEAD ${key} failed with ${res.status}`);
  return { size: Number(res.headers.get("content-length") ?? 0) };
}

export async function r2GetBytes(key: string): Promise<Uint8Array> {
  const res = await aws.fetch(objectUrl(key), { method: "GET" });
  if (!res.ok) throw new Error(`r2: GET ${key} failed with ${res.status}`);
  return new Uint8Array(await res.arrayBuffer());
}

/** The first bytes of an object (HTTP Range), e.g. to check a PDF's "%PDF-" header without downloading 50 MB. */
export async function r2GetHead(key: string, bytes = 1024): Promise<Uint8Array> {
  const res = await aws.fetch(objectUrl(key), { method: "GET", headers: { range: `bytes=0-${bytes - 1}` } });
  if (!res.ok) throw new Error(`r2: GET ${key} (range) failed with ${res.status}`);
  return new Uint8Array(await res.arrayBuffer());
}

export async function r2Copy(fromKey: string, toKey: string, contentType?: string): Promise<void> {
  const headers: Record<string, string> = { "x-amz-copy-source": `/${R2_BUCKET}/${encodeKey(fromKey)}` };
  if (contentType) {
    headers["content-type"] = contentType;
    headers["x-amz-metadata-directive"] = "REPLACE";
  }
  const res = await aws.fetch(objectUrl(toKey), { method: "PUT", headers });
  const body = await res.text();
  // S3 can answer 200 with an <Error> body for a copy.
  if (!res.ok || body.includes("<Error>")) throw new Error(`r2: copy ${fromKey} -> ${toKey} failed with ${res.status} ${body.slice(0, 200)}`);
}

export async function r2Delete(key: string): Promise<void> {
  try {
    const res = await aws.fetch(objectUrl(key), { method: "DELETE" });
    await res.body?.cancel();
    if (!res.ok && res.status !== 404) console.error(`r2Delete ${key}: ${res.status}`);
  } catch (err) {
    console.error(`r2Delete ${key}:`, err);
  }
}

/** Every key under a prefix (ListObjectsV2, paged). Used by delete_account to clear a member's folders. */
export async function r2ListKeys(prefix: string): Promise<string[]> {
  const keys: string[] = [];
  let token: string | null = null;
  do {
    const url = new URL(ENDPOINT);
    url.searchParams.set("list-type", "2");
    url.searchParams.set("prefix", prefix);
    if (token) url.searchParams.set("continuation-token", token);
    const res = await aws.fetch(url.toString(), { method: "GET" });
    const body = await res.text();
    if (!res.ok) throw new Error(`r2: list ${prefix} failed with ${res.status}`);
    for (const m of body.matchAll(/<Key>([^<]*)<\/Key>/g)) keys.push(decodeXml(m[1]));
    const next = /<IsTruncated>true<\/IsTruncated>/.test(body) ? body.match(/<NextContinuationToken>([^<]*)<\/NextContinuationToken>/) : null;
    token = next ? decodeXml(next[1]) : null;
  } while (token);
  return keys;
}

const decodeXml = (s: string) =>
  s.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, "&");

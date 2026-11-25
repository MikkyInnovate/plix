// Cloudflare R2 S3-compatible client and URL presigner.
// Decision 2026-11-15: All Plix file storage lives in Cloudflare R2 (plix-library bucket).
// Never public; short-lived signed URLs only. The R2 keys live only in Edge Function
// secrets (`supabase secrets set R2_ACCESS_KEY_ID=… R2_SECRET_ACCESS_KEY=…`).

import {
  CopyObjectCommand,
  DeleteObjectCommand,
  GetObjectCommand,
  HeadObjectCommand,
  PutObjectCommand,
  S3Client,
} from "npm:@aws-sdk/client-s3@^3.600.0";
import { getSignedUrl } from "npm:@aws-sdk/s3-request-presigner@^3.600.0";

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

// R2 S3 Client configured for Western Europe (WEUR) endpoint
const s3Client = new S3Client({
  region: "auto",
  endpoint: `https://${R2_ACCOUNT_ID}.r2.cloudflarestorage.com`,
  credentials: {
    accessKeyId: R2_ACCESS_KEY_ID,
    secretAccessKey: R2_SECRET_ACCESS_KEY,
  },
});

/** True when the R2 secrets are set, so callers can fail with a clear error. */
export function r2Configured(): boolean {
  return R2_ACCESS_KEY_ID.length > 0 && R2_SECRET_ACCESS_KEY.length > 0;
}

/**
 * Generate a short-lived signed download URL for an object in Cloudflare R2.
 * @param key The S3 object key (e.g. "resources/by-hash/<sha256>.pdf" or "staging/<path>")
 * @param expiresInSeconds Lifetime of the signed URL in seconds (default 300 = 5 minutes)
 */
export async function createR2SignedDownloadUrl(
  key: string,
  expiresInSeconds = 300,
): Promise<string> {
  const command = new GetObjectCommand({ Bucket: R2_BUCKET, Key: key });
  return await getSignedUrl(s3Client, command, { expiresIn: expiresInSeconds });
}

/**
 * Signed PUT URL the phone uploads straight to (the file never passes through
 * the Edge Function). Content-Type is signed, so the upload must send the same one.
 */
export async function createR2SignedUploadUrl(
  key: string,
  contentType: string,
  expiresInSeconds = 600,
): Promise<string> {
  const command = new PutObjectCommand({ Bucket: R2_BUCKET, Key: key, ContentType: contentType });
  return await getSignedUrl(s3Client, command, {
    expiresIn: expiresInSeconds,
    signableHeaders: new Set(["content-type"]),
  });
}

/** Size of an object, or null if it doesn't exist. */
export async function r2Head(key: string): Promise<{ size: number } | null> {
  try {
    const res = await s3Client.send(new HeadObjectCommand({ Bucket: R2_BUCKET, Key: key }));
    return { size: Number(res.ContentLength ?? 0) };
  } catch (err) {
    const status = (err as { $metadata?: { httpStatusCode?: number } }).$metadata?.httpStatusCode;
    if (status === 404 || (err as { name?: string }).name === "NotFound") return null;
    throw err;
  }
}

/** The whole object as bytes. Only for files already checked against LIMITS.maxFileBytes. */
export async function r2GetBytes(key: string): Promise<Uint8Array> {
  const res = await s3Client.send(new GetObjectCommand({ Bucket: R2_BUCKET, Key: key }));
  if (!res.Body) throw new Error(`r2: empty body for ${key}`);
  return await res.Body.transformToByteArray();
}

/** Server-side copy inside the bucket (no download). */
export async function r2Copy(fromKey: string, toKey: string, contentType?: string): Promise<void> {
  await s3Client.send(
    new CopyObjectCommand({
      Bucket: R2_BUCKET,
      Key: toKey,
      CopySource: `${R2_BUCKET}/${fromKey.split("/").map(encodeURIComponent).join("/")}`,
      ...(contentType ? { ContentType: contentType, MetadataDirective: "REPLACE" } : {}),
    }),
  );
}

/** Best-effort delete; a failure is logged, never thrown (cleanup paths). */
export async function r2Delete(key: string): Promise<void> {
  try {
    await s3Client.send(new DeleteObjectCommand({ Bucket: R2_BUCKET, Key: key }));
  } catch (err) {
    console.error(`r2Delete ${key}:`, err);
  }
}

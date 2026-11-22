// Cloudflare R2 S3-compatible client and URL presigner.
// Decision 2026-11-15: All Plix file storage lives in Cloudflare R2 (plix-library bucket).
// Never public; short-lived signed URLs only.

import { S3Client, GetObjectCommand } from "npm:@aws-sdk/client-s3@^3.600.0";
import { getSignedUrl } from "npm:@aws-sdk/s3-request-presigner@^3.600.0";

const R2_ACCOUNT_ID = Deno.env.get("R2_ACCOUNT_ID") ?? "18049d9a6dd57c20063bfe45c3dde0f5";
const R2_ACCESS_KEY_ID = Deno.env.get("R2_ACCESS_KEY_ID") ?? "";
const R2_SECRET_ACCESS_KEY = Deno.env.get("R2_SECRET_ACCESS_KEY") ?? "";
const R2_BUCKET = Deno.env.get("R2_BUCKET") ?? "plix-library";

// R2 S3 Client configured for Western Europe (WEUR) endpoint
const s3Client = new S3Client({
  region: "auto",
  endpoint: `https://${R2_ACCOUNT_ID}.r2.cloudflarestorage.com`,
  credentials: {
    accessKeyId: R2_ACCESS_KEY_ID,
    secretAccessKey: R2_SECRET_ACCESS_KEY,
  },
});

/**
 * Generate a short-lived signed download URL for an object in Cloudflare R2.
 * @param key The S3 object key (e.g. "resources/by-hash/<sha256>.pdf" or "staging/<path>")
 * @param expiresInSeconds Lifetime of the signed URL in seconds (default 300 = 5 minutes)
 */
export async function createR2SignedDownloadUrl(
  key: string,
  expiresInSeconds = 300,
): Promise<string> {
  const command = new GetObjectCommand({
    Bucket: R2_BUCKET,
    Key: key,
  });

  return await getSignedUrl(s3Client, command, {
    expiresIn: expiresInSeconds,
  });
}


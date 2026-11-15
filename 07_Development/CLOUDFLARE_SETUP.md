# Cloudflare R2 setup (Plix file storage)

Owner: Mikky. All Plix files live here (decision 2026-11-15, see Decision_Log). Plan: `09_Launch/Seed_Library/STORAGE_AND_SECTIONS.md`.

| Item | Value |
|---|---|
| Account ID | 18049d9a6dd57c20063bfe45c3dde0f5 |
| Bucket | `plix-library` |
| Location | WEUR (Western Europe; Cloudflare has no Africa location; fixed at creation) |
| Storage class | Standard |
| Created | 2026-11-15 (wrangler 4.162, `r2 bucket create plix-library --location weur`) |
| Public access | Off. r2.dev URL disabled, no custom domain. Files open only through server-signed short-lived links. |
| S3 endpoint | `https://18049d9a6dd57c20063bfe45c3dde0f5.r2.cloudflarestorage.com` |

## Not done yet
- [x] API token `plix-library-app` created 2026-11-15 (Mikky; keys in his password manager): R2 → Manage API tokens → Create → **Object Read & Write**, **Apply to specific buckets only: plix-library**. Secret is shown once: save to the password manager. Never in git, chat, WhatsApp or the app.
- [x] Token re-created 2026-11-15 as an Account API token `plix-library-app` (Object Read & Write, plix-library only, Forever); the old all-buckets token and the read-only "R2 Account Token" were removed from use. Keys are in Mikky's Apple Passwords. Sent to the developer through a one-time link on 2026-11-15, along with the PR handover message.
- [ ] CORS: only needed for browser uploads/downloads (web share page, admin). Set once the web domains are known.
- [ ] Update migration 0500 + `record_open` to sign R2 URLs (developer).

## Key layout (inside the one bucket)
`resources/by-hash/<sha256>.pdf`, `thumbs/…`, `staging/…`, `backups/…`, `sends/…` (prefixes replace the five Supabase buckets in migration 0500).

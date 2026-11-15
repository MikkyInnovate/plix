# Plix library: storage and course sections

Status: plan for Mikky. Nothing here has been run. Cloudflare facts are checked against the docs linked in section 4 (2026-11-15).

## 1. What every course page shows

A course is a row in `catalogue_courses` (university, faculty, department, programme, level, semester, course code, from `final/courses.csv`). Every course page has the same four sections:

| Section | What goes in | Public library? |
|---|---|---|
| **Past questions** | Exam and test papers, grouped by year (newest first), then semester | Yes |
| **Lecture notes** | Notes a student wrote or typed up themselves | Yes |
| **Study materials** | Student-made summaries, cheat sheets, worked solutions | Yes |
| **Handouts and textbooks** | Lecturer handouts, slides, textbook PDFs | **No. Private to the uploader only** |

The fourth section never appears to other students. It is the uploader's own shelf for that course (Idea_Exploration: lecturer handouts and textbooks stay private to avoid departmental bans and takedown fights). The upload screen should say so in one line, and the reviewer rejects any handout that is submitted as public.

## 2. How files are stored

**Recommendation: keep the existing content-hash design. A course's "folder" is a database link, not a storage path.**

- Public snapshots live at `resources/by-hash/<sha256>.pdf` (this is what migration `20261106000500_storage.sql` already says). The `resources` row holds the hash, the type, the year, and `course_code_norm`. The course page is a query: "all approved resources where institution = OAU and code_norm = CSC 201."
- Why hashes win:
  - **Dedupe is free.** Two students upload the same paper, we store one file.
  - **Moving a course is one SQL update.** A wrong code, a renamed course, or a merged department never touches R2.
  - **Nothing in the key leaks.** Private files do not reveal the course, the uploader or the lecturer.
  - **Cached copies never go stale.** A given hash is always the same bytes.
- The human-readable alternative (`<uni-slug>/<course-code>/<type>/<year>-<hash>.pdf`) is nicer when you browse the bucket by hand, but: a renamed or re-filed course means copying and deleting objects; the same PDF filed under two courses is stored twice; and the key can say things we want private. You only browse R2 by hand when debugging, and a SQL view can show you the readable path. Not worth it.
- Other prefixes (already in the migrations): `thumbs/<resource_id>.webp` (public), `backups/<uid>/...`, `staging/<uid>/<uuid>.pdf` (upload landing zone, deleted after review), `sends/...`.
- **Decision (2026-11-15): all file storage is Cloudflare R2.** No Supabase Storage. Every bucket in migration 0500 (`resources`, `thumbs`, `staging`, `backups`, `sends`) moves to R2, and all access goes through short-lived links signed on the server. The key names above stay the same. Before anyone writes upload code: `record_open` signs R2 URLs instead of Supabase ones, the staging upload and the review "publish" step write to R2, and the private buckets (`backups`, `staging`, `sends`) get their privacy from server-side signing instead of Supabase storage policies. Migration 0500 needs that update.

## 3. Naming, types, limits, thumbnails

- **File types:** PDF only for the library (matches `allowed_mime_types`). Photos of pages are scanned into a PDF in the app before upload. Thumbnails: WebP or JPEG.
- **Size:** 50 MB per public file (matches the existing 52,428,800 limit); thumbnails 50 KB or less (PRD §6). Reject anything larger in the app and again on the server.
- **Display names (database field, not the key):** `CSC 201 Past Questions 2022/2023 First Semester`. Notes: `CSC 201 Notes, Week 1-6`. Course code always normalised to `ABC 123`. The uploader picks course, type and year; the app composes the title.
- **Keys:** lowercase hash plus extension only. Compute the SHA-256 on the server after upload and compare it to the client's claim; never trust a client-supplied key.
- **Thumbnails:** page 1 as WebP, around 400 px wide, 50 KB or less, generated at upload, stored in the public `thumbs` bucket.

## 4. R2 setup, step by step (Mikky does this himself)

1. Create a Cloudflare account (billing card required to enable R2). Open **R2 Object Storage** and enable it.
2. **Create bucket** `plix-library`. Leave **public access off** (buckets are private by default). Location: choose Automatic or a hint such as Western Europe. Cloudflare's hints cover North America, Europe, Asia-Pacific and Oceania only; there is no Africa option, and a jurisdiction (EU or US) can't be changed later. For Nigerian students a hint of Western Europe is the sensible pick. Create a second bucket `plix-thumbs` for thumbnails if you want them public via a custom domain.
3. **Create an API token:** R2 > Manage API tokens > Create. Permission **Object Read & Write**, scoped to **Apply to specific buckets only** and choose `plix-library` (and `plix-thumbs`). Do not use an Admin token. (Object permissions work with the S3-compatible API only.) Copy the **Access Key ID** and **Secret Access Key** now; the secret is shown once.
4. **Keep the secrets safe:** paste them into a private `.env` (git-ignored) and into a password manager (1Password or Bitwarden). Share with a teammate through the password manager only, never WhatsApp, email or screenshots. The keys live only in server-side settings (Supabase Edge Function secrets or Vercel env), **never in the app or the website code**.
5. **The app never touches R2 directly.** A server function checks who is asking and what they may see, then creates a **presigned URL** (valid for minutes; Cloudflare's maximum is 7 days) for a read or a staged upload. Presigned URLs work only on the S3 endpoint (`<account-id>.r2.cloudflarestorage.com`), not on a custom domain, and they act like passwords: anyone holding one can use it until it expires. Use 5 to 15 minutes for downloads and uploads. Supported methods: GET, HEAD, PUT, DELETE (no POST form uploads).
6. **CORS:** only needed if the browser (the web app or W01 page) fetches or uploads straight to a presigned URL. Then add a rule on the bucket: allowed origin = the Plix site only, methods `GET` (and `PUT` for uploads), allowed headers `Content-Type`. Skip it if everything goes through your server.
7. **Agents and AI never upload to R2.** Seed uploads go through the normal app upload and review queue by real people. Agents have no R2 keys. Only humans and the server function hold them.
8. **After setup, write down in `00_Project_Overview/Decision_Log.md`** (no secrets): bucket names, Cloudflare account ID, location hint or jurisdiction, token name and creation date, who holds the keys, the rotation date (suggest every 6 months).

Docs: [R2 API tokens](https://developers.cloudflare.com/r2/api/tokens/), [Presigned URLs](https://developers.cloudflare.com/r2/api/s3/presigned-urls/), [CORS](https://developers.cloudflare.com/r2/buckets/cors/), [Data location](https://developers.cloudflare.com/r2/reference/data-location/).

## 5. Filling the seed library at OAU

1. Recruit 1 course rep or uploader per department at OAU (start with 3 to 5 departments, 200 and 300 level, where the catalogue quality is `handbook` or `webpage`).
2. They upload through the normal app flow. The app asks for the course from the catalogue (OAU > faculty > department > level > course code), so every upload is tied to a `catalogue_courses` row by `code_norm`. No free-typed codes.
3. Uploads land in `staging/`, then the **review queue**: a reviewer checks it is legible, is a past question or student note (not a lecturer handout), and is under the right course. Approve moves it to `by-hash/<sha256>.pdf` and creates the public resource; reject deletes the staged file.
4. Track coverage per course (how many courses have at least one past question) and aim first at the courses every student takes (GST, MTH 101, PHY 101, CHM 101) before depth.
5. Courses with `ccmas-unchecked` quality stay provisional until an uploader confirms the code.

## 6. Open questions for Mikky

1. ~~R2 or Supabase?~~ Decided: Cloudflare R2 for everything (Mikky, 2026-11-15).
2. **Which OAU departments first, and who are the first 3 course reps?**
3. **Who reviews uploads in week 1** (you, or a trusted rep), and what is the target time to approve?

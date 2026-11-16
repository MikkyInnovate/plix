Hey bro, Plix seed data is ready for you 🙌

GitHub (branch seed-catalogue-r2): https://github.com/MikkyInnovate/plix/pull/2
Start with: 07_Development/LIBRARY_STAGING.md

What's in Cloudflare R2 (bucket: plix-library):
- catalogue/2026-11-15/: the course catalogue (237 unis, 274,921 courses), load.sql + CSVs. Schema migration and test are in the PR.
- staging/: 2,549 study files (OAU + UNILAG + UI), each logged in a manifest CSV with course, level, type and source.

Important:
1. Nothing in staging/ goes public yet. Every file is "permission pending". Only show rows with permission = granted; other courses show "Coming soon".
2. Switch migration 0500 + record_open from Supabase Storage to R2, with short-lived signed links. Never make the bucket public.
3. Load the catalogue into a Supabase test branch first. It's only been tested on PGlite.

R2 keys: I'm sending them in a separate one-time link. Put them in server secrets only, never in the Flutter app or GitHub.

# Upload: scan, import, save, publish to R2 · Handoff (2026-11-23)

Branch `feat/file-upload`. Feature Checklist rows 2, 3 and 7 (FR-DOC-01..05, FR-DOC-04, FR-PUB-01..07), plus the local-first Library (FR-DOC-06, local part only).

## What changed for the person using the app
- **Scan (S20)** opens the real system scanner: Google ML Kit on Android (no camera permission), Apple VisionKit on iPhone. Phones without ML Kit get the package's fallback scanner, which asks for the camera only when it opens (AC-DOC-01b). Camera off and "no scanner" show the prototype's states with Import.
- **Import (S22)** opens the file picker, then checks the file: over 50 MB, damaged and over 300 pages are refused with the voice-and-tone copy; a password-protected PDF asks once and keeps a copy without the password (AC-DOC-04b). Photos import like a scan.
- **Save (S21)** writes a real PDF on the phone. "Add to …" (the most recent document is preselected, AC-DOC-02) appends pages at the end and keeps an imported PDF's text layer (AC-DOC-03b). Then it opens the document with "Added N pages to … · Undo". **Save no longer publishes** (Decision_Log 2026-11-23).
- **Library survives a restart.** Documents and folders were only in memory before.
- **Publish (S40)** uploads the snapshot to R2 and calls `publish_resource`. It shows real outcomes: live, in review, duplicate, near-duplicate (asks), 20-a-day cap, suspended, offline, failed. Textbooks get the licence picker that FR-PUB-04 needs.

## Pipeline
```
S20 / S22 → CaptureDraft (plix_inbox/) → S21 Save → plix_docs/<docId>/doc.pdf (+ pages/*.jpg)
S40 → snapshot → upload_url (signed PUT) → R2 staging/<uid>/<uuid>.pdf → publish_resource
    → sha256 → resources/by-hash/<sha>.pdf (+ thumbs/<sha>.jpg) → svc_publish → staging cleaned up
```

## Files
| Area | File |
|---|---|
| Scanner | `app/lib/core/services/scanner_service.dart` (`SystemScannerService`, cunning_document_scanner) |
| PDF engine | `app/lib/core/services/pdf_engine.dart` (interface), `pdf_engine_impl.dart` (`PdfiumEngine`, pdfrx) |
| Compression | `app/lib/core/services/image_compressor.dart` (1600 px; ≤ 250 KB standard, ≤ 120 KB Text mode) |
| Capture flow | `capture_service.dart`, `capture_draft.dart`, `document_files.dart` |
| Library on disk | `library_store.dart`, wired in `core/session.dart` |
| Publish client | `publish_service.dart` |
| Screens | `features/capture/s20_scanner_screen.dart`, `s21_save_sheet.dart`, `s22_import_screen.dart`, `widgets/capture_state_view.dart`, `features/publish/s40_publish_sheet.dart` |
| Server | `supabase/functions/upload_url/` (new), `publish_resource/` (now implemented), `_shared/r2.ts` (PUT, head, copy, delete) |
| Migration | `supabase/migrations/20261123000100_publish_from_app.sql` (`resources.subject_id` nullable, matching live) |
| Tests | `app/test/capture_engine_test.dart` (9 tests on the real PDFium engine) |

## Also fixed
- `pubspec.yaml` pointed at `packages/plix_design_system`, which isn't in the repo, so a fresh clone couldn't build. It now points at `03_Brand_Identity/shared/design-system/flutter`. **Developer:** if your local `packages/` copy had changes, diff it against that folder before deleting it.
- The Android main manifest had no INTERNET permission (only debug builds had it), so a release build would be offline. Added, plus CAMERA (fallback scanner only, `required=false`).
- iOS: `NSCameraUsageDescription` added (VisionKit asks for the camera).
- Removed `SupabaseService.publishResource`, which wrote a row directly and reported success even when the write failed.

## Toolchain
- **Flutter 3.38.x** (checked on 3.38.10: `flutter analyze` reports no issues; `flutter test` gives 27 passed, 6 skipped). `phosphor_flutter` 2.1.0 (its last release, May 2024) doesn't compile on Flutter 3.50 (`IconData` is final there), so the app can't move past 3.4x until the icons are replaced. That holds pdfrx on 2.2.x and `image` below 4.11 (`pdf` caps `archive`).
- `test/capture_engine_test.dart` drives the real PDFium engine. **On Flutter 3.50 with pdfrx 2.13 all 9 pass.** On 3.38 with pdfrx 2.2.24, PDFium's worker isolate deadlocks inside `flutter_tester` (before any Plix code runs), so those 6 tests skip themselves after 45 s. The app loads PDFium through pdfrx's plugin on device, so this is a test-host limit, but **append on 3.38 + pdfrx 2.2.24 is unverified until it runs on a phone**.
- `test/save_sheet_test.dart` was rewritten for the new behaviour (Save is private, opens S12 with T1, append keeps the id, nothing is saved without a capture).

## To make publishing work live (not done: needs the Supabase owner)
1. `supabase link --project-ref vektibfoiwpbsqbjifjm`
2. `supabase secrets set R2_ACCESS_KEY_ID=… R2_SECRET_ACCESS_KEY=…` (from Apple Passwords; never in git or chat)
3. `supabase db push` for `20261123000100_publish_from_app.sql`, **after** checking that the live database has `svc_publish`, `resource_versions` and `share_links` from migration 0600. The live project has drifted from the repo (below).
4. `supabase functions deploy upload_url publish_resource`

## Live database drift (found 2026-11-23, read-only checks with the app's public key)
- **No Edge Functions are deployed** (`record_open` and `publish_resource` both return 404).
- Downloads use an RPC `get_resource_url` that **isn't in the repo** and signs R2 URLs inside Postgres, so the **R2 secret is stored in the database**. Its links last 1 hour (the spec says 5 minutes) and opens aren't counted. It should move to `record_open` and the key should be rotated.
- Live `resources.subject_id` is null on seeded rows (the repo had `not null`).
- Seeded staging files are `status = live, permission = granted`, so they're public, although the 2026-11-15 decision says staging stays "permission pending". Some aren't PDFs (`.asv`, `.slx`, `.docx`, `.pptx`, `.mp4`).

## Not done (next)
- Tested on the host only: the engine, compression and refusals are proven by tests. **Not run on a phone yet** (no Xcode or Android SDK on this Mac). Device check: scan 4 pages → new doc; Add pages; import a PDF with text and check the text is still selectable after adding a scan; import a locked PDF; publish while signed in.
- Password-protected import isn't covered by a test (no tool here to make an encrypted fixture).
- "Share to Plix" (Android share sheet into S22, E-sharein) is not wired.
- T1 "Move…" (AC-DOC-02b) and the "Waiting to publish" offline queue (AC-PUB-10) are not built. Offline publish says so and loses nothing.
- Undo after adding scanned pages restores the PDF exactly, but leaves the new page JPEGs in `pages/` (harmless; cleared when the document is deleted).
- **Release size:** pdfrx ships a ~4 MB PDFium WASM module (`pdfrx/assets/`) that only the web build uses. It counts against the 30 MB install target, so strip it from release builds (pdfrx's `remove_wasm_modules` script) before the first store build.
- The Library's `deleteFolder` doesn't actually move documents to the root (`copyWith(folder: null)` keeps the old value). This bug was already there before this change.

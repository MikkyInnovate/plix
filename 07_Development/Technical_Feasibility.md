# Plix: Technical Feasibility (Phase 07 pre-work)

**Date:** 2026-11-03 · **Author:** feasibility agent · **Inputs:** PRD v0.4, Acceptance_Criteria.md · **Scope:** research only, nothing built, Flutter not installed here.

**Evidence rules.** "Seen" = I opened the page this session. pub.dev pages showed relative dates ("5 days ago"), not calendar dates, so I record version + "relative age as seen on 2026-11-03". Anything I could not open is marked **unverified**. Sizes without a source are marked **assumed**.

---

## 0. Headline verdicts

| Question | Verdict |
|---|---|
| Can we append scanned pages to an imported PDF and keep its text layer? | **Very likely yes with `pdfrx_engine` (MIT, PDFium)**, which exposes page import/combine and JPEG-to-PDF. Not proven: text-layer survival and "byte-identical" (AC-DOC-03a) must be proven by the week-1 spike. |
| Syncfusion Community License OK for a free app? | **Probably yes** (limits below) but it needs registration and an eligibility ticket, and Syncfusion's own staff said (May 2024 forum reply, seen via search snippet) that Flutter PDF merge was unsupported. It is the **wrong primary choice**. |
| iText / MuPDF? | AGPL. **Rejected** for a closed-source app unless we buy a commercial licence. |
| Install under 30 MB? | **Likely** (estimate 17–24 MB download, **assumed**; measure in spike 9). |

---

## 1. PDF append engine (the #1 risk)

### Requirements restated
- AC-DOC-03a: scanned doc, 12 pages + 4 = 16, pages 1–12 "byte-identical to before".
- AC-DOC-03b: imported 30-page PDF + 2 scanned pages = valid 32-page PDF, original text still selectable.
- AC-REL-01: killed mid-append, document has all new pages or none.
- FR-DOC-05: about 1600 px long edge, JPEG, 250 KB or less per page (120 KB B&W "Text mode").

### Options compared

| Option | Edit existing PDF? | Add image pages? | Licence | Maturity (seen) | Size / integration | Verdict |
|---|---|---|---|---|---|---|
| **pdfrx_engine / pdfrx** (PDFium) | **Yes**: `doc.pages = [...]` can mix pages from several open docs; `encodePdf()`; `PdfDocument.createFromJpegData(bytes, width:, height:)`; `incremental` flag exists on `encodePdf` | Yes (JPEG to one-page PDF, then import page) | **MIT** (pdfrx). PDFium is BSD-3-Clause (a Google Groups thread says its LICENSE file also contains Apache-2.0; read the LICENSE before shipping). | pdfrx 2.11.0 ("5 days ago"), pdfrx_engine 0.9.0 per README snippet. Requires Flutter 3.47 / Dart 3.13 or later. | Android bundles PDFium through Dart native assets; no size figure published (unverified). Same dependency gives the viewer, so no extra cost. | **Recommended primary** |
| **syncfusion_flutter_pdf** | Yes ("open, modify and save existing PDF files") | Yes (draw image on a new page; I have not verified exact API) | **Commercial / Community licence**, pub.dev lists licence "unknown" | 35.1.43 ("13 hours ago") | Pure Dart; large API | **Fallback only**, see licence box. Merge/import: no confirmed Flutter API. A Syncfusion support reply (May 2024, via search snippet) says Flutter merge was unsupported; the workaround draws source pages as templates and **drops annotations and form fields**. Re-check current docs. |
| **PdfBox-Android** (TomRoush) via platform channel | Yes (full PDFBox 2.0.x API: `PDDocument.load`, `addPage`, incremental save) | Yes (`PDImageXObject`) | **Apache-2.0** | README says based on PDFBox 2.0.27, 381 commits, 114 open issues, no release dates visible. Maintenance activity **unverified** (looks slow). | JVM library, adds a few MB of dex (**assumed**); need Kotlin platform channel, run off the main thread; memory-hungry on big PDFs (**assumed**) | **Fallback #1** if pdfrx fails the spike (Android-only is fine for us) |
| **Dart `pdf` package** | **No for our case.** Seen: 3.13.1 ("45 days ago"), Apache-2.0, a creation library. Its page mentions a parser in a *separate* package that can "load an existing document and add pages", but I could not confirm which package, so treat as unverified. | Yes | Apache-2.0 | active | Pure Dart | Use at most to *create* pages; not for editing. Not needed if pdfrx works. |
| **iText** | Yes | Yes | **AGPLv3 or paid commercial** (iText site confirms dual licence) | mature | JVM | **Reject**: AGPL would force source release of the whole app; commercial price is custom. |
| **MuPDF** | Yes | Yes | **AGPL or Artifex commercial** (MuPDF docs) | mature | C + JNI, hard to wrap | **Reject** for same reason. |
| **qpdf** | Yes (best incremental / structure-preserving tool) | Needs separate image-to-PDF step | **Apache-2.0** (qpdf docs v12.x) | mature, C++ | No official Flutter/Android build; NDK work | Not worth it unless we need a bulletproof incremental writer. Flag as research idea only. |
| **PDFium directly via FFI** | Yes (`FPDF_ImportPages`) | Yes | BSD-3 | what pdfrx already wraps | custom FFI | No: pdfrx_engine already is this. |

### Syncfusion Community License: exact terms (https://www.syncfusion.com/products/communitylicense, seen)
- Eligible if: **less than $1 million USD annual gross revenue**, **5 or fewer developers**, **10 or fewer total employees**, and **never received more than $3,000,000 USD outside capital**. Government-funded organisations are not eligible.
- **Registration is required**: create a Syncfusion account and submit the Community License request form; a ticket validates eligibility. The page does not mention a licence key (pub.dev says Flutter needs "a Syncfusion commercial license or a free Community license"; whether a key string must be registered in code for Flutter is unverified).
- Commercial apps: allowed. Open source: contact them first. Valid "until you or your company are ineligible", then you must pay.
- Consulting restriction: if you build apps for clients, the client may not distribute or white-label the binary.
- **Does a free app qualify?** Plix is a solo/small project well under all four limits, so yes in principle. Risks: (a) a future funding round above $3M or growth past the limits forces a paid licence, (b) a dependency on a vendor's goodwill and a ticket, (c) the licence page is a summary; I did not read the full EULA, so legal review is on Mikky.
- Clastro later: if Plix code is reused for a client product, the consulting clause applies.

### Recommendation
1. **Primary: `pdfrx_engine` (MIT) for append + `pdfrx` for viewing.** One dependency, one native engine, no vendor licence, atomic temp-file write under our control.
2. **Fallback #1: PdfBox-Android behind a platform channel** (Apache-2.0). Different code path, true incremental save available, no vendor gate.
3. **Fallback #2: Syncfusion Community** only if both fail, accepting the registration and the "templates drop annotations" caveat.

### Design decisions that de-risk this
- **Keep a lossless source.** For *scanned* docs, store the page JPEGs as the source of truth and regenerate the PDF; "pages 1–12 byte-identical" then holds trivially (JPEGs untouched). For *imported* PDFs, append by import.
- **Redefine "byte-identical" (flag to Mikky).** A PDFium rewrite re-serialises the file, so whole-file bytes change. Testable wording: "the page content streams and extracted text of pages 1–N are unchanged". `encodePdf(incremental: true)` exists in the API; the spike should test whether it appends to the original bytes (which would give true byte-identity of the original prefix).
- **Atomic save (AC-REL-01):** write `doc.pdf.tmp` in the same directory, `flush(true)` (fsync), then `rename()` over `doc.pdf` (atomic on same filesystem). Keep `doc.pdf.bak` until the DB row commits. DB transaction records `pending_append` (op id, tmp path) first; on launch, a recovery pass finishes or discards. Kill-test with `adb shell am kill` / `kill -9` at each step.
- **Compression** is ours, not the PDF library's: decode scan, resize to 1600 px long edge, JPEG quality loop (start 70, step down) until 250 KB or less; B&W path at 120 KB or less. Do it in an isolate before handing JPEG bytes to `createFromJpegData` (embedding JPEG bytes should not recompress; verify in spike).
- **Memory:** import pages one source at a time; dispose source documents only after `assemble()`/`encodePdf()` completes (pdfrx docs say sources must stay open until then). Test a 100 MB / 300-page PDF on a 3 GB phone.
- pdfrx notes (seen): opening an existing PDF keeps security settings, metadata, form fields and annotations; `PdfDocument.createNew` starts without them. So importing into a *new* doc may lose outlines/bookmarks and forms. **Open question:** do we care? Alternative is `doc1.pages = [...doc1.pages, ...scanPages]` on the opened original (the docs show this form), which should retain document-level properties.

### Week-1 spike S1 (2 days)
Build a throwaway Flutter app (no UI beyond a button and a log):
1. Inputs: (a) a 30-page text PDF exported from Word/Docs, (b) a 12-page scanned PDF, (c) a 100 MB PDF, (d) a password-less PDF with annotations and a form.
2. Take 2 phone photos, compress to 1600 px JPEG at or under 250 KB, create one-page PDFs with `createFromJpegData`.
3. Append via `orig.pages = [...orig.pages, ...scan.pages]`, `encodePdf()`, write tmp, fsync, rename.
4. **Pass if all hold:** (i) output opens in pdfrx, Chrome, Acrobat/Preview with 32 pages; (ii) `pdftotext` (or pdfrx `loadText`) of pages 1–30 is identical to the original; text selectable in viewer; (iii) page content hashes of pages 1–30 equal the original (compare with `qpdf --qdf` or `mutool` on a Mac); (iv) file growth is at or under 2 x 250 KB + 20 KB overhead; (v) kill -9 mid-write 20 times leaves either old or new file, never a partial one; (vi) peak RSS under 400 MB on the 100 MB file on a real low-end device (assumed 3 GB RAM); (vii) the 4 test files keep annotations/forms/bookmarks (record which survive).
5. **Fail action:** repeat (1–4) with PdfBox-Android through a MethodChannel; pick the winner. Budget another 2 days.

---

## 2. Scanner

| Option | Status (seen) | Platforms | Permissions | Without Play services | Notes |
|---|---|---|---|---|---|
| **google_mlkit_document_scanner** | 0.6.1 (about 2 months old). Publisher not recorded. | Android only in practice (README: iOS not supported yet) | **None** (README: no camera permission needed; uses Play services camera permission). minSdk 21, compile/target 35 in README | Not documented on Google's page. Google says models, logic and UI are **downloaded dynamically by Google Play services**; user may wait on first use. `MlKitException` code `UNSUPPORTED` on devices under 1.7 GB RAM. Behaviour on devices without Play services is **unverified**; assume failure callback. | Dependency adds roughly 300 KB (Google page). Options: formats JPEG/PDF, `pageLimit`, gallery import, `ScannerMode`. Request JPEG only, because PDF generation costs time and we build our own PDF. |
| **cunning_document_scanner** | 3.0.4 (13 days old), MIT | Android (min API 24) + iOS 13 | Android **needs `CAMERA` in manifest** | Has a **built-in fallback scanner** (manual crop) if Play services is missing | Active, maintained by community in memory of the creator; 73.2k downloads. |

**Recommendation:** ML Kit scanner as primary (matches FR-DOC-01 and "no camera permission"). Wrap behind a `ScannerService` interface. On `UNSUPPORTED` / Play-services failure, fall back to cunning_document_scanner (adds the CAMERA permission only on that path? No: the permission is declared in the manifest for the whole app, so Play Console's data-safety and the install prompt change; accept, or build the fallback as manual camera + image_picker crop instead. **Open question for Mikky.**)
Also provide **"Import from gallery/Files"** as the universal fallback, which FR-DOC-04 already requires.

**Spike S2 (1 day):** Android 14 emulator with Google APIs + one **AOSP image without Play services** + one 2 GB RAM device. Scan 5 pages, receive JPEG paths. **Pass:** works on Play devices without camera permission in manifest; on the no-Play and low-RAM devices the app shows the fallback within 1 s without crashing; first-run module download shows a usable state offline.

---

## 3. PDF viewer

| Option | Licence | Maturity | Pros | Cons |
|---|---|---|---|---|
| **pdfrx** | MIT | 2.11.0 (5 days old) | PDFium rendering; same engine as append; widgets `PdfViewer`, `PdfPageView`; page-thumbnails; text search | PDFium bundled per ABI (size not published); Flutter 3.47 / Dart 3.13 or later; needs C toolchain. No benchmark numbers on the page. |
| syncfusion_flutter_pdfviewer | Community (same terms) | not checked | polished | Licence gate, bigger |
| pdf_render / native_pdf_view | various | **unverified** | older | not researched |
| Android `PdfRenderer` via platform view | AOSP | n/a | tiny, no bundle | no text selection; paging only; large PDFs slow (assumed) |

**Recommendation:** pdfrx. **Spike S3 (0.5 day, same app as S1):** open the 100 MB file, scroll fast through 300 pages, select text, search. **Pass:** first page visible in under 1.5 s, no jank under 16 ms frames on a mid device, memory stable (pages released), selection works. Measure on the low-end device.

---

## 4. Alternate app icons on Android (FR-PRF-06)

**Mechanism (Android docs, seen for shortcuts; alias behaviour from package READMEs):** declare one `<activity-alias>` per icon, each with `android:targetActivity=".MainActivity"`, its own `android:icon`/`roundIcon`, and a `MAIN`/`LAUNCHER` intent filter; exactly one `enabled="true"`. Switching = `PackageManager.setComponentEnabledSetting(...)` with `DONT_KILL_APP`, enable the new alias, disable the old.

| Package | Version / date (seen) | Android | Licence | Notes |
|---|---|---|---|---|
| **flutter_dynamic_icon_plus** | 1.6.0 (18 days old); verified publisher solusibejo.com | Android + iOS 13 | MIT | Needs plugin `<service android:stopWithTask="false">`; LAUNCHER filter moved to alias `.DEFAULT`; icon changes **when the user closes the app** (blacklist params force immediate change, may close app); Android 8 can take seconds; splash-screen metadata issues on newer Android (remove `SplashScreenDrawable` meta-data). Upgrade note: older versions could disable `MainActivity`. |
| dynamic_icon_flutter (hawkbee1) | **unverified version** | Android | unverified | README warns of crash first time on some Android versions. |
| dynamic_icon (LqDeveloper) | **unverified** | iOS + Android | unverified | alias based |
| flutter_app_icons (codebird) | 0.1.1 | claims runtime Android icon | unverified | README tells you to change MainActivity LAUNCHER to LEANBACK_LAUNCHER, so Flutter won't run from Android Studio. **Avoid.** |

**Recommendation:** write our **own ~60-line Kotlin MethodChannel** (`PackageManager.setComponentEnabledSetting`). The logic is trivial, avoids a service/blacklist we do not control, and it is easy to maintain. Use flutter_dynamic_icon_plus as reference/fallback. **Do not depend on a package for the manifest** since alias XML is manual anyway.

**Known issues to design around**
- Some launchers (esp. OEM) **remove the home-screen shortcut or move the icon** when the enabled alias changes; this is the warning already in FR-PRF-06. Disabling the alias that the user pinned makes the pin vanish. Mitigation: only toggle on explicit user action, warn first, apply on app background (`DONT_KILL_APP` can still make some launchers refresh slowly).
- Play Store listing icon is separate; alias icons only affect the installed app.
- **Monochrome themed icon (Android 13+):** each alias's adaptive icon XML (`<adaptive-icon>`) can include `<monochrome>`. Share one monochrome drawable across all aliases (as the PRD says). Colourways differ only in `background`/`foreground`. Testing needed on Pixel + Samsung One UI themed icons (**unverified behaviour on Samsung**).
- **App shortcuts interplay (Android docs, seen):** static shortcuts must be declared on the activity with `MAIN`+`LAUNCHER`; "if using an activity-alias, define the metadata in the activity-alias rather than the activity it targets." So **every launcher alias needs the `android.app.shortcuts` meta-data** or shortcuts disappear after switching icons. Dynamic shortcuts are published against the app's launcher activity; after a switch, **republish them** (call `setShortcutItems` on next start). Test.
- Earned icons (proposed): stored server-side totals, local flag only; disabling an alias is never forced by us.
- Analytics: log `icon_changed` before the switch (switching may kill the process if blacklist flows are used).

**Spike S4 (1 day):** Pixel emulator + one Samsung/Xiaomi physical device (if available). Create 3 aliases + monochrome layer + shortcuts.xml on every alias. **Pass:** switching works within 5 s, app keeps running (no crash), long-press shortcuts still show on the new icon, themed icon renders in monochrome on Android 13+, pinned shortcut behaviour documented per launcher.

---

## 5. App shortcuts ("Scan", "Add pages to <last doc>")

- **quick_actions 1.1.1** (flutter.dev verified publisher, 55 days old). Android SDK 24+ per page; a no-op below SDK 25 (Android 7.1). API: `initialize(callback(type))`, `setShortcutItems([ShortcutItem(type, localizedTitle, localizedSubtitle, icon)])`. `icon` is a native drawable name; may need keep rules so release builds do not strip drawables referenced only from Dart. The page does not separate static vs dynamic. In practice the plugin publishes dynamic shortcuts (**unverified; check source in spike**).
- Android limits (docs, seen): launchers show about **4 shortcuts**; static shortcuts for fixed actions; dynamic for context (e.g. last doc). Shortcut short label should be at most 10 chars, long label 25; static labels must be string resources. Icons cannot carry tints.

**Recommendation:**
- **"Scan"** = **static** shortcut in `res/xml/shortcuts.xml` (intent action to MainActivity with deep-link `useplix.app/scan` or a custom action). Works before first run and is localisable.
- **"Add pages to <last doc>"** = **dynamic** shortcut updated whenever the last-edited document changes. Use `quick_actions.setShortcutItems` (simple), or a tiny own Kotlin channel using `ShortcutManagerCompat.pushDynamicShortcut` if titles are truncated or we need stable IDs. Long label limit 25 chars means truncate the doc title.
- Cold-start routing: handle the shortcut `type` in Dart after `initialize`, but be sure the callback fires on a cold start (known plugin pattern; **verify**).
- With alternate icons: see section 4 (meta-data on every alias).

**Spike S5 (0.5 day):** static Scan + dynamic Add pages. **Pass:** long-press shows both; each opens the correct screen from cold start and warm; renaming the doc updates the label within one app session; after icon switch both still present.

---

## 6. Links and attribution

### Android App Links on useplix.app (https://developer.android.com/training/app-links/verify-android-applinks, seen)
- Manifest: intent filter with `android:autoVerify="true"`, actions `VIEW`, categories `BROWSABLE`+`DEFAULT`, scheme `https`, host `useplix.app`, `pathPrefix="/r/"` (and `/scan` etc. if needed).
- Host `https://useplix.app/.well-known/assetlinks.json`; contents: `delegate_permission/common.handle_all_urls`, package name, **SHA-256 of the signing cert**. With **Play App Signing** use the *app signing* key fingerprint from Play Console, and also add the upload/debug fingerprint for testing (**unverified from this session; standard practice**).
- Serve with `Content-Type: application/json`, **no redirects** (the www/apex and http redirect must not apply to this path; **unverified in this session**, widely documented). On Vercel, place under `public/.well-known/assetlinks.json` and set the header in `next.config.js` `headers()` (pattern seen in public Next.js repos and forum posts; a Vercel community thread says route handlers can have their Content-Type altered, so use a static file). Check that Vercel does not redirect `/.well-known/*` and that the domain is not behind trailing-slash redirects.
- **`.app` is on the HSTS preload list** (Wikipedia, ohdear.app), so everything is HTTPS-only; Vercel issues certs automatically. No extra config, but never test with `http://`.
- Verification: Android 6+ at install; wait at least 20 s; `adb shell pm get-app-links com.plix.app` (use real package id). On Android 12+ manual: `pm set-app-links --package ... 0 all` then `pm verify-app-links --re-verify`.
- **Update latency (docs, seen):** on Android 15+, periodic re-verification, changes can take up to **7 days**; on Android 14 and lower the file is read only at install/update. So **get the fingerprints right before launch**; adding a new signing key later is slow.
- Fallback if verification fails: user can manually approve via "Open by default" settings (docs, seen); also keep the web page `useplix.app/r/<slug>` as a landing page with a Play Store button.

### Deferred deep link after install (Play Install Referrer)
- Flow: web page `useplix.app/r/<slug>` (not installed) -> Play Store URL `https://play.google.com/store/apps/details?id=<pkg>&referrer=<url-encoded: r=<slug>&src=link>` -> on **first launch** read the referrer and open the resource.
- Library: `com.android.installreferrer:installreferrer:2.2` (Google docs, seen). **Read it only once on first run**; data is available for **90 days** and does not change unless reinstalled. Response codes: `OK`, `FEATURE_NOT_SUPPORTED`, `SERVICE_UNAVAILABLE`.
- Flutter packages (seen): **`play_install_referrer` 0.6.0** (9 days old; BSD-2-Clause; verified publisher chunkytofustudios.com; Android only, throws on iOS) is the recommended one. `android_play_install_referrer` 0.4.0 is **discontinued** (about 2 years old) in favour of it. Or write our own 30-line channel on `installreferrer:2.2`.
- Sideloaded/APK installs and non-Play stores have **no referrer**. We accept: fallback is "paste link" / clipboard-free: show a "Have a link? Paste it" field (no clipboard reading without user action).
- Never put personal data in the referrer string; only slug + source.

**Spike S6 (1 day):** Vercel test project with assetlinks.json; internal-testing track build. **Pass:** `pm get-app-links` shows `verified`; tapping `useplix.app/r/test` in Chrome/WhatsApp opens the app directly with no chooser; from a device without the app, Play link with referrer -> install from internal testing -> first launch logs `r=test` and navigates there. Need Play Console access (account + fee is a Mikky action).

---

## 7. Push (FCM, Android 13)

- Use `firebase_messaging` + `firebase_core` (**version unverified**; I did not open those pages). Requires `google-services.json`. Use **FCM only for notifications**; points/ledger events are not pushed.
- **Android 13 `POST_NOTIFICATIONS` (docs, seen):** declare `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>`; **target SDK 33+** so the app controls when the dialog shows (target 32 or lower -> system dialog appears at first channel creation, usually on startup, which breaks our plan). New installs on Android 13+ have **notifications off by default**. Swiping away the dialog does not change state. Docs advise asking in context (e.g. after the user follows or submits something) and checking `areNotificationsEnabled()` before sending. Denial recovery: send users to app notification settings from a Settings row.
- **PRD v0.4 timing:** ask after the first **Tag creation** (this is a user-driven moment), with a short pre-prompt screen only if `shouldShowRequestPermissionRationale()` is true. No guilt notifications, no streak reminders (locked).
- Client plumbing: create notification channels (e.g. `activity`, `replies`) before the first notification; store the FCM token on a `devices` table row owned by `auth.uid()`; refresh on `onTokenRefresh`; delete on sign-out.
- Server: a Supabase Edge Function / database webhook calls the FCM HTTP v1 API with a service-account credential kept in Edge Function secrets (**FCM v1 specifics unverified in this session**).
- Free-tier concern: Supabase Free pauses projects after one idle week (pricing page, seen), so pushes would stop; moving to Pro before launch avoids that.

**Spike S7 (0.5 day):** **Pass:** on Android 13/14 emulator: no prompt at install; prompt appears only after Tag creation; allow -> test push from Firebase console arrives in background and foreground; deny twice -> Settings row opens system notification settings; app on Android 12 still gets notifications without a prompt.

---

## 8. Backend: Supabase

**Auth.** `supabase_flutter` 2.18.3 (22 days old; prerelease 3.0.0-dev.15), MIT. Google sign-in: native flow through `google_sign_in`, needs a **web client ID** set in Supabase Dashboard > Auth > Providers > Google; the page says "Skip nonce check" must be on for iOS (not relevant to Android-only). Deep links via `app_links` for OAuth redirect flows (not needed for native flow). Android also needs an **Android OAuth client** with the app SHA-1 in Google Cloud (**standard setup, unverified here**). Spike: Google-only login, no email/password, no anonymous users (needed? "No account needed to explore" means the app works signed out; only publish/backup/report/send require sign-in).

**RLS patterns (docs, seen: supabase.com/docs/guides/database/postgres/row-level-security).**
- Enable RLS on every table in exposed schemas; the doc warns that policies do not undo default grants, so revoke default `anon`/`authenticated` grants and re-grant only what is needed.
- One policy per operation, always `to authenticated` (or `anon` explicitly for public reads).
- Use `(select auth.uid())` for per-statement caching; index columns used in policies; explicit null check for signed-out.
- `security definer` functions: set `search_path = ''`; never authorise from user-editable metadata (`raw_user_meta_data`); views need `security_invoker = true`.
- Service role bypasses RLS: keep it in Edge Functions only.

**Plix mapping (proposal)**

| Table / bucket | Who reads | Who writes | Notes |
|---|---|---|---|
| `profiles` (Tag handle, emoji, colour) | public read of display fields (separate `public_profiles` view, `security_invoker`) | owner | Never expose email. |
| `documents`, `pages` (backups) | **owner only** | owner | Private pages never readable by others; no public policy at all. |
| `resources` (published to Library / share links) | **public read** where `status = 'published'` | owner insert/update; moderation role updates status | Public file lives in a **public bucket or signed URLs**; slug unique for `/r/<slug>`. |
| `points_ledger` | owner reads own rows | **Edge Function / SECURITY DEFINER RPC only** (no insert/update policy for `authenticated` at all) | Append-only; totals derived by view or trigger-maintained `points_totals`. Idempotency key per event to stop double awards. |
| `reports`, `devices` | owner | owner insert | Moderators via a role in `raw_app_meta_data`. |
| Storage `backups/{uid}/...` | owner | owner | Storage policies on `storage.objects` by folder prefix (**Storage RLS not covered by the page I opened; unverified, read the Storage docs in the spike**). |

**Edge Functions for the ledger.** Client calls `award_points` function with an action id; function verifies the event server-side (e.g. resource got N unique downloads, computed in SQL), then inserts with the service role. "Earned icons" read from running totals that never go down (matches PRD note). Concern: abuse (self-download farming); use unique-user counts and rate limits.

**Cost (https://supabase.com/pricing, seen 2026-11-03)**

| | Free ($0) | Pro (from $25/month) |
|---|---|---|
| MAU | 50,000 | 100,000 then $0.00325 per MAU |
| DB | 500 MB | 8 GB then $0.125/GB |
| File storage | 1 GB | 100 GB then $0.0213/GB |
| Egress | 5 GB (+5 GB cached) | 250 GB then $0.09/GB (cached $0.03) |
| Edge Function calls | 500,000 | 2M then $2 per million |
| Backups | none | daily, 7 days |
| Inactivity | **paused after 1 week idle**; max 2 active projects | never paused |
| Credits | | $10/month compute credits (one Micro instance) |

Back-of-envelope (**assumed**): 1 GB file storage is about 4,000 pages at 250 KB, i.e. about 130 users at 30 pages each. **Free tier is fine for dev and beta; it is not a launch tier** (1 GB storage fills fast, no backups, pauses). Plan on Pro ($25/month) at public launch. Egress on shared public PDFs is the lever: Pro has 250 GB. Watch cached vs uncached egress pricing.

**Spike S8 (1 day):** project + Google sign-in from the Android build; tables above with RLS; pgTAP or SQL test as user A and B. **Pass:** B cannot select A's `documents`; anon can read a published `resource` but not a draft; `authenticated` insert on `points_ledger` is **denied**; Edge Function insert succeeds; a Storage upload to another user's folder is denied.

---

## 9. Size and performance budget

NFRs: cold start under 3 s, install under 30 MB, low-end phones.

| Component | Estimate | Evidence |
|---|---|---|
| Flutter engine + framework (arm64 release) | about 6–9 MB **assumed** | not on Flutter docs page I opened (that page only gives old iOS numbers: about 5.4 MB download, 13.7 MB install for Flutter 1.17) |
| PDFium via pdfrx (arm64) | about 3–5 MB **assumed** | pdfrx page publishes no figure |
| ML Kit document scanner SDK | about 0.3 MB (Google: "roughly 300KB increase") | seen |
| ML Kit scanner models/UI | **not in the APK**: downloaded by Google Play services on demand | seen |
| Supabase, Firebase, PostHog, Sentry, drift + sqlite3 libs, Dart code | about 2–4 MB **assumed** | |
| Fonts | 1–2 families, subset: under 1 MB if we subset (assumed) | |
| Emoji font | see below | |
| **Total download via AAB, arm64** | **about 17–24 MB (assumed)** | Play serves per-ABI splits. A universal APK would be much bigger (3 ABIs of native libs), so **ship an AAB** and measure with `flutter build appbundle --analyze-size` and Play Console App size. |

**Noto Color Emoji (FR-PRF-02 style emoji avatars).** Real sizes I could find: `NotoColorEmoji.ttf` (CBDT) "approximately 10 MB" (secondary glossary source, unverified); `Noto-COLRv1.ttf` **4,754,692 to 4,919,572 bytes** (two Fuchsia mirror commits); `Noto-COLRv1-noflags.ttf` **2,932,768 bytes**. Licence: **SIL OFL 1.1** for the fonts (noto-emoji README, seen). **Recommendation:** do not bundle the full font. The avatar picker uses a **curated set** (about 80–200 emojis, **count is a Mikky/design decision**), so subset with `pyftsubset` to those code points, tens to low hundreds of KB (**assumed**, measure). Reason to bundle at all: same look on every phone and on the web share page. Reason not to: system emoji already match the user's OS. Ask Mikky. Check that Flutter's Android renderer draws a subsetted CBDT or COLRv1 font correctly (**unverified**; test in spike S9).

**Cold-start risks on a low-end device (assumed list)**
1. Firebase + Supabase + PostHog + Sentry initialisation on the main isolate. Initialise Supabase/Firebase after first frame; Sentry/Crashlytics first (crash visibility), PostHog lazy.
2. Opening SQLite and running migrations before first frame: use drift's background isolate.
3. PDFium init and first render: lazy, not at launch.
4. Large home list thumbnails: generate thumbnails at save time, store as small WebP/JPEG, never render PDFs on the home screen.
5. Shader jank: Flutter's Impeller on Android (**state of Impeller on Android unverified here**); check on Mali/Adreno low-end.
6. Image decoding of scans: decode in isolate with `cacheWidth`.
7. Android shortcut cold launch passing through the quick_actions callback.

**Spike S9 (1 day, run on the S1 app plus stubs):** build AAB, `--analyze-size`, record per-component. Measure cold start with `adb shell am start -W` on a physical low-end device (borrow ~2–3 GB RAM phone, e.g. Android 10–12 era; **device TBD by Mikky**). **Pass:** download size at or under 25 MB (budget leaves 5 MB for UI assets and fonts); TTID under 2 s median of 10 runs (budget 3 s); a 300-page PDF opens under 1.5 s to first page; steady memory under 250 MB when browsing (assumed target).

---

## 10. Local storage

**drift vs sqflite**

| | drift | sqflite |
|---|---|---|
| Version/date (seen) | 2.35.3 (11 days old), MIT, verified publisher simonbinder.eu; Android/iOS/desktop/web | **unverified** (not opened) |
| Typed queries, streams (reactive lists), schema migrations with tests | Yes (page lists schema migrations) | No: raw SQL, manual |
| Background isolate | Yes (documented pattern; **verify**) | Platform channel |
| Bundled SQLite | via `sqlite3` dep; how it is bundled for Android needs checking in the spike (`sqlite3_flutter_libs` or native assets; page does not say) | Uses system SQLite (smaller, version varies by Android version) |
| Size | adds a bundled sqlite3 build (about 1 MB per ABI, **assumed**) | none |

**Recommendation: drift.** Reactive streams suit document lists, undo, and the append recovery log; migrations will be needed (v1.x). Mitigation for size: it is in budget.

**File layout (proposal)**
```
<app files dir>/                       (context.getFilesDir, never external storage)
  docs/<docId>/
    doc.pdf                            canonical PDF
    doc.pdf.tmp                        only during append; removed on recovery
    pages/<pageId>.jpg                 scanned source pages (kept for scanned docs; optional for imported)
    thumbs/<pageId>.webp               list/grid thumbnails (about 10–20 KB, assumed)
  inbox/                               scanner and share-sheet drop zone; cleaned after commit
  cache/                               rendering cache (cacheDir, safe to purge)
```
- DB tables: `documents(id, title, folderId, subject, source: scanned|imported, pageCount, sizeBytes, updatedAt, lastAppendOp)`, `pages(id, docId, index, jpegPath?, addedInOpId)`, `append_ops(id, docId, state: pending|committed|rolled_back, tmpPath, createdAt)` for AC-REL-01 and FR-DOC-07 "remove pages I just added", `folders`, `backup_state`.
- Exclude `inbox/` and cache from Auto Backup; decide whether `docs/` should be in Android Auto Backup (**open question**; large and user data; our own Supabase backup is the answer for members).
- Android scoped storage: no permissions needed for app-private files; imports through the system picker (`file_picker` or Android intents) and share-sheet intents copy into `inbox/`.
- Undo ("Remove these pages"): keep the pre-append file as `doc.pdf.bak` until the toast expires, or re-render from `pages/*.jpg`; for imported PDFs use `.bak`. Disk cost is a duplicate of the document until committed (document in HANDOFF).

---

## Risk register

| # | Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|---|
| R1 | pdfrx append loses text layer, bookmarks, forms, or fails on odd PDFs (encrypted, linearised, huge) | Medium | **High** (core promise AC-DOC-03b) | Spike S1 with a corpus of 10+ real PDFs; fallback PdfBox-Android; warn and refuse for encrypted files rather than corrupt |
| R2 | "Byte-identical" cannot be met by a rewrite | High | Medium | Reword AC-DOC-03a (content-identical); test `incremental: true`; keep JPEG source for scanned docs |
| R3 | Corruption on kill during save | Low (with design) | **High** | tmp + fsync + atomic rename + `append_ops` recovery; 20-kill test |
| R4 | Memory/ANR on 100 MB+ PDFs on low-end phones | Medium | High | isolates, one source at a time, size cap with message, test on 2–3 GB device |
| R5 | ML Kit scanner unavailable (no Play services, under 1.7 GB RAM, offline first run) | Medium (budget phones, Nigerian/Global market) | Medium | Fallback scanner (cunning_document_scanner or in-app camera + crop) and gallery import; clear errors |
| R6 | Alternate icons break pins/shortcuts, vary by launcher, crash on some devices | Medium | Medium | Own Kotlin implementation, shortcuts meta-data on every alias, warn user, per-launcher test matrix, remote kill-switch for the setting |
| R7 | App Links not verified (wrong fingerprint, redirect, Content-Type) and 7-day re-verify latency on Android 15+ | Medium | High (all share flows) | Get Play App Signing fingerprint first; test on internal track; keep web fallback page |
| R8 | Install Referrer missing (sideload, non-Play) | Medium | Low | Fallback paste-link UI; do not make it required |
| R9 | Supabase free tier pauses or fills | High if left on free | Medium | Pro at launch ($25/month); size warnings; thumbnails only for public lists |
| R10 | Points ledger abuse | Medium | Medium | Server-only writes, idempotency keys, unique-user counting, rate limits |
| R11 | Install size over 30 MB | Low–Medium | Medium | AAB, ABI split, `--analyze-size`, subset fonts/emoji, avoid extra SDKs |
| R12 | Cold start over 3 s on low-end | Medium | Medium | Defer SDK init, drift in isolate, thumbnails, profile on real device |
| R13 | pdfrx / Flutter version churn (requires Flutter 3.47 / Dart 3.13 or later; native build needs C toolchain; very new APIs) | Medium | Medium | Pin versions, CI build, keep PDF engine behind an interface (`PdfEngine`) so PdfBox can swap in |
| R14 | Syncfusion licence terms change/eligibility lost (if used as fallback) | Low | Medium | Only fallback; confirm in writing |
| R15 | Notification prompt timing/denial reduces reach | Medium | Low | Ask after Tag creation; in-app settings recovery; no push dependence |
| R16 | Play policy/data-safety (install referrer, analytics, user content, moderation of public resources) | Medium | Medium | Review Play policies before submission (**not researched here**) |
| R17 | Package maintenance (play_install_referrer, flutter_dynamic_icon_plus, ML Kit wrapper by community) | Low–Medium | Low–Medium | Thin own wrappers around 3 small platform APIs |

---

## Recommended stack

| Area | Choice | Fallback | Licence | Version seen |
|---|---|---|---|---|
| PDF append | pdfrx_engine | PdfBox-Android (platform channel) then Syncfusion Community | MIT / Apache-2.0 / commercial | pdfrx_engine 0.9.0 (README snippet), PdfBox-Android 2.0.27.0 |
| PDF viewer | pdfrx | Android `PdfRenderer` | MIT | 2.11.0 |
| Scanner | google_mlkit_document_scanner | cunning_document_scanner + gallery import | see pub.dev (ML Kit wrapper licence **unverified**) / MIT | 0.6.1 / 3.0.4 |
| App icons | own Kotlin MethodChannel + activity-aliases | flutter_dynamic_icon_plus | n/a / MIT | 1.6.0 |
| Shortcuts | static XML ("Scan") + quick_actions dynamic ("Add pages to...") | own `ShortcutManagerCompat` channel | BSD (flutter.dev, **licence unverified**) | 1.1.1 |
| Links | Android App Links + assetlinks.json on Vercel (Next.js static file) | manual "Open by default" | n/a | n/a |
| Attribution | play_install_referrer | own channel on installreferrer:2.2 | BSD-2-Clause | 0.6.0 |
| Push | firebase_messaging + POST_NOTIFICATIONS flow | none | **unverified** | unverified |
| Backend | Supabase (Auth Google, Postgres RLS, Storage, Edge Functions) | | MIT client | supabase_flutter 2.18.3 |
| Local DB | drift | sqflite | MIT | 2.35.3 |
| Image compression | Dart `image` or native bitmap compress in isolate (**choice unverified**; decide in spike) | | | |
| Analytics / errors | PostHog, Sentry or Crashlytics (**not researched; PRD §11 names them**) | | | |

---

## Open questions for Mikky

1. **Reword AC-DOC-03a?** "Byte-identical" probably cannot hold for a PDF rewrite. OK to say "page content and text unchanged" (and keep byte-identity only where we can: scanned docs built from stored JPEGs)?
2. **Scanned docs: PDF-only or JPEG-source-plus-PDF?** Keeping JPEGs costs disk (about 2x until deduped) but makes append and undo trivial. Preferred?
3. **Fallback scanner:** accept the CAMERA permission appearing in the manifest for everyone (cunning_document_scanner), or build a minimal in-app camera only as fallback?
4. **Emoji avatars:** how many emojis in the curated set; bundle a subset font for identical look, or use system emoji?
5. **Imported PDFs with passwords/encryption or huge size (over 100 MB):** refuse with a message, or best-effort?
6. **Syncfusion:** if needed as fallback, are you willing to register for the Community Licence (account + eligibility ticket)? Any funding plans over the $3M limit?
7. **Hardware:** which low-end Android phone(s) can I test on (RAM, Android version)? Is a Samsung/Xiaomi available for launcher tests?
8. **Accounts you must create:** Google Play Console, Firebase, Supabase (Pro at launch), Vercel domain DNS for useplix.app, Google Cloud OAuth client. Confirm final **Android package id** (assetlinks and OAuth depend on it).
9. **Auto Backup:** should documents be included in Android's own backup, or only our Supabase backup for members?
10. **Play Store listing:** confirm Play-first (referrer flow) and whether to also ship a direct APK (no referrer).

---

## Source list (opened this session)
- https://www.syncfusion.com/products/communitylicense
- https://pub.dev/packages/syncfusion_flutter_pdf
- https://github.com/TomRoush/PdfBox-Android
- https://pub.dev/packages/google_mlkit_document_scanner
- https://developers.google.com/ml-kit/vision/doc-scanner/android
- https://pub.dev/packages/cunning_document_scanner
- https://pub.dev/packages/pdfrx , https://github.com/espresso3389/pdfrx , raw pdfrx_engine README and doc/PDF-Page-Manipulation.md , https://pub.dev/documentation/pdfrx_engine/latest/pdfrx_engine/PdfDocument-class.html
- https://pub.dev/packages/pdf
- https://pub.dev/packages/flutter_dynamic_icon_plus
- https://pub.dev/packages/quick_actions
- https://developer.android.com/develop/ui/views/launch/shortcuts/creating-shortcuts
- https://developer.android.com/training/app-links/verify-android-applinks
- https://developer.android.com/google/play/installreferrer/library
- https://pub.dev/packages/play_install_referrer , https://pub.dev/packages/android_play_install_referrer
- https://developer.android.com/develop/ui/views/notifications/notification-permission
- https://supabase.com/pricing , https://supabase.com/docs/guides/database/postgres/row-level-security , https://pub.dev/packages/supabase_flutter
- https://pub.dev/packages/drift
- https://github.com/googlefonts/noto-emoji
- https://docs.flutter.dev/perf/app-size
- Web searches (snippets only): iText/MuPDF/qpdf/PDFium licences, Syncfusion Flutter merge, `.app` HSTS, Noto emoji sizes, Android icon-switch packages.
**Not opened (unverified):** firebase_messaging, sqflite, PostHog, Sentry, Crashlytics, Supabase Storage docs, Impeller status, pdfrx binary size, any Flutter base-APK size.

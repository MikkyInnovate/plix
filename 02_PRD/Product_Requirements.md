# Plix: Product Requirements Document

**v0.8 · 2026-11-10 (v0.8: Pass it on, `FR-PAS`, P1; good-news alerts, MVP; weekly email and Campus cup, P1; page-level duplicate check; stamp link; see Decision_Log 2026-11-10) · v0.7 · 2026-11-10 (v0.7: S01b intro, one course in onboarding, password on Make private, partial publish, Cover up, footer stamp, compressed imports, locked PDFs; see Decision_Log 2026-11-09 and 2026-11-10) · v0.6 · 2026-11-05 · Phase 02 · Status: approved (v0.2), rolled up for Phase 06.** v0.3 added sending to a handle (MVP) and the future connection to Clastro (Later). v0.4 added alternate app icons (FR-PRF-06), the brand-platform wording answers and the fixes for the five High findings in the UX flow audit (`flows/UX_Flow_Audit.md` H1–H5, M18). v0.5 (2026-11-04) set the "Ship Six" earned icons. **v0.6 rolls in every decision logged since v0.5:** the PM defaults on §15, the approved app architecture (`../05_Design_System/App_Architecture.md`), the four celebration tiers, the approved voice and tone, and the brand rules that bind the screens. **No scope was added beyond logged decisions.** Items marked **PM default (reversible)** are the PM's call under Mikky's "max 3 picks" rule; Mikky can flip any of them.
Source of truth: `../00_Project_Overview/Product_Vision.md` (Mikky, 2026-11-03), plus `../00_Project_Overview/Decision_Log.md`.
Companion files: `User_Flows.md`, `Feature_Specifications.md` (navigation, screens, states), `Acceptance_Criteria.md`. Screen and surface IDs come from `../05_Design_System/App_Architecture.md` (approved 2026-11-05).

> IDs such as `FR-DOC-03` are shared across all four files. **MVP** = ships in v1. **P1** = next release. **Later** = after traction. **TBD** = waiting on Mikky (see section 15).
> **What changed from v0.1:** the product is now global, not built around one university. No account is needed to explore or download. Any saved PDF can have pages added. Textbooks are allowed if they're free-licence. A global leaderboard is in the MVP. Organising by course is replaced by notebooks, folders and subjects.

## Changes in v0.6

| FR / section | Change | Source |
|---|---|---|
| FR-ONB-04 | A "Not listed" university name is kept for the A04 queue | App_Architecture S04 (approved 2026-11-05) · §15 #13 |
| FR-ONB-06 | The Me guest card (S60) opens the sign-in sheet with the "back up" reason | §15 #17 (PM default, Decision_Log 2026-11-04) |
| FR-ONB-07 | Emoji come from a curated set bundled with the app. The Tag is the whole public identity: "Never your real name." No photo | Decision_Log 2026-11-04 (PM defaults, Tech B4) · voice-and-tone §4.1 · Decision_Log 2026-11-05 (photography) |
| FR-ONB-09 | After deleting, the person lands on Explore as a guest | §15 #17 |
| FR-DOC-01 | "No camera permission" is scoped to phones with the ML Kit scanner. The fallback scanner asks for CAMERA, and only when it opens | §15 #10 · Decision_Log 2026-11-04 (PM defaults, Tech B3) |
| FR-DOC-03 | Scanned documents keep their source JPEGs until the document is backed up | Decision_Log 2026-11-04 (Tech B2) |
| FR-DOC-04 | Import cap is 50 MB. Corrupt files are refused kindly (v0.7: password-protected files ask for the password, see §5.2). 300-page cap | §15 #11 · Decision_Log 2026-11-04 (Tech B5) · voice-and-tone §4.3 |
| FR-DOC-07 | Undo copy aligned with the T1 toast ("Undo"), replacing "Remove the pages I just added" | audit L2 (resolved by H1, v0.4) · voice-and-tone §4.3 |
| FR-EXP-04, FR-PRF-01 | The uploader is shown as their Tag. The public profile shows students helped | App_Architecture S32, S61 (approved 2026-11-05) |
| FR-EXP-06, FR-SND-03 | Saved rows and sent references also show "No longer available" when a resource is made private | §15 #14 · voice-and-tone §4.4 |
| FR-PUB-01 | "Make private" lives in S12 ⋯ and the S60 publication row. Effects defined: points stay, Saved and sent references show "No longer available", sent snapshots stay, republishing restores the same resource | §15 #14 (PM default) · audit M4 |
| FR-PUB-05 | Rule unchanged. The in-product string waits on a legal read | voice-and-tone §7 #2 · §15 #3 |
| FR-PUB-07 | The publisher's own private resource with the same hash is restored, not blocked | audit M4 · §15 #14 |
| FR-PUB-08 | Tier 2 celebration toast (T2). "Waiting to publish" replaces "Waiting to upload". "See why" opens the specific reason | celebration.md · §15 #17 · voice-and-tone §7 #5, #9 (PM default 2026-11-04) |
| FR-PRF-02 | Me shows the person's own Tag on the nav tab. Settings get notification switches. Guest Settings rows defined | Decision_Log 2026-11-04 ("show my Tag on Me") · App_Architecture S62 · §15 #15 (PM default) |
| FR-PRF-03 | No real name and no photo anywhere in the app. The emoji avatar on its Tag colour takes the photo's place | voice-and-tone §4.1, §3 · Decision_Log 2026-11-05 (photography) |
| FR-PRF-06 | The earned-icon moment (ICON), running-total definitions, the farm check, overlap rules, all flat, guest behaviour | §15 #12 · Decision_Log 2026-11-04 ("Ship Six", "No gloss") · celebration.md |
| FR-LDB-01 | A leaderboard row opens that person's public profile (S61) | §15 #17 |
| FR-LDB-03 | Making a resource private doesn't remove its point. Moderation removal still does | §15 #14 |
| FR-LDB-05 | Pinned row copy "You · #142 · 7 pts 🎉" | voice-and-tone §4.11 |
| FR-LDB-07 | The four celebration tiers. **Tier 4 "top 10 this month"** added, with its trigger. One moment at a time | §15 #12 · celebration.md · voice-and-tone §7 #4 |
| FR-SND-04 | Guest state of Shared with me (S16). Requests (S17) can't be reached as a guest | §15 #15 (PM default) |
| FR-SND-07 | A sender report goes to a new "People" section in A02 | §15 #16 (PM default) |
| FR-SHR-01 | Working domain `useplix.app`. Share text from the voice deck | Decision_Log 2026-11-03 (working domain) · voice-and-tone §4.15 |
| FR-SHR-02 | W01 uses the approved OG image (09.01 V3). Unavailable and 404 states | Decision_Log 2026-11-05 (09.01) · App_Architecture W01 |
| FR-MOD-04 | A02 handles sender reports as well as resource reports | §15 #16 |
| **FR-NOT-01** (new) | Notification permission asked right after the first Tag (moved from §11 into an FR) | PRD v0.4 §11 (H2) · AC-NOT-01 |
| **FR-NOT-02** (new) | The only pushes Plix sends | App_Architecture E-push (approved 2026-11-05) · voice-and-tone §4.13 |
| **FR-NOT-03** (new) | S62 › Notifications: a switch for each push type | App_Architecture S62 · audit M3 · celebration.md ("switch-off-able") |
| **FR-NOT-04** (new) | At most one push per hour per person. The rest are batched | voice-and-tone §7 #10 (PM default, Decision_Log 2026-11-04) |
| §6 NFR | Permissions, privacy (no Android Auto Backup of documents), limits, distribution (Play first, AAB, no APK), package id `app.useplix` | §15 #10, #11 · Decision_Log 2026-11-04 (Tech B3, B5, B8, B9, B10) |
| §7 Navigation | Me tab shows the Tag. The three accepted nav rules (tab stacks, nav bar hidden on task screens, Scan on Library sub-lists) | Decision_Log 2026-11-04 (two rows) |
| §9 Screens | Matches App_Architecture: 32 app + 4 admin + 3 web = 39, plus 13 surfaces | §15 #9 · App_Architecture §1 |
| §10 Data | Adds `devices`, `notification_settings`, `earned_totals`, `institution_requests`, `moments`. Extends `reports` and `resources.status` | §15 #13 (PM default) |
| §11 Integrations | PDF engine is `pdfrx_engine` (Syncfusion only if the spike fails). Fallback scanner. Bundled emoji subset | Decision_Log 2026-11-04 (Tech B3, B4, B6) |
| §13a Language | "Make private", "Waiting to publish". In-product copy comes from voice-and-tone §4. Campaign lines stay out of the app | voice-and-tone (approved PM default 2026-11-04) · Decision_Log 2026-11-04/05 |
| §13b (new) | Brand and design rules that bind Phase 06 (flat, illustration, photography, Tag, buttons, celebration) | Decision_Log 2026-11-04 (no gloss, buttons, DS v0.1.2), 2026-11-05 (photography, approvals) |
| §14 | C13–C15 added | §15 #10, #11, #14 |
| §15 | Cut from 17 items to 5 open questions, each with a recommended default | This roll-up |

---

## 1. Overview and objectives
Plix is a **free, student-powered app for scanning, managing, publishing and discovering academic resources**. It combines three things:
1. **A digital notebook.** Scan the 9 a.m. class into a PDF. At 10 a.m., open the same PDF and add the new pages, so there's one document per subject, not 40 scattered files.
2. **A PDF manager.** Import, organise, add pages, export and share.
3. **A community library.** Any student, at any university, can explore and download what others publish, with no account. Contributors build a public profile and climb a global leaderboard.

It runs on Android first, built in Flutter. It is completely free, with no AI and no class management.

**v1 objectives**
- A fresher who opens Plix finds something useful in their first session without signing up.
- Whenever a student needs something (notes to keep, materials to find), Plix is the obvious place, at zero cost. **It doesn't need to be a daily habit.** It needs to be there when the need comes: a class, an exam season, a fresher's first week.
- Contributors feel **celebrated**, and that keeps the library growing.

**Product principles** (these override any metric)
1. **Free value at zero cost.** No paywalls, no ads on study materials, no sign-up to explore or download.
2. **Useful when needed, not every day.** No streaks, no guilt notifications, no engagement bait. Notifications only for things that concern the user (the full list is FR-NOT-02).
3. **The leaderboard celebrates people.** It's a thank-you wall, not a pressure ladder. Show who helped, never who fell behind.

## 2. Problem statement
Notes and materials are scattered across galleries, Downloads, WhatsApp groups and one-PDF-per-lecture scanner apps. Freshers arrive with nothing and don't know where to look. Students who have useful materials have no simple place to share them, and no recognition for doing so.

## 3. Users and roles
| Role | Who | Can do |
|---|---|---|
| **Guest** | Anyone who opens the app, with no account | Explore, search, preview, **download**, save to Saved on the device. Scan, import and keep private notes **on the device**. Export and share files. |
| **Member** | Signed in with Google, with a Tag | Everything a guest can, plus **publish**, back up and sync private notes, report, send and receive files, appear on the leaderboard, earn app icons, keep saved items across devices |
| **Trusted member** | 3 or more approved resources and no upheld reports | Publications go live without review (textbooks are always reviewed) |
| **Admin** | The Plix team | Review queue, reports (resources and senders), takedowns, the points ledger and prize audits, the catalogue (subjects, universities) |

**Hero user:** a fresher who has just arrived on campus with nothing to upload, who should get value in the first minute.

## 4. User needs
| Need | Plix answer |
|---|---|
| "One file per subject, not one per lecture" | Add pages to any saved PDF (`FR-DOC-03`) |
| "I'm new, show me what's useful" | Onboarding asks only about interests. Explore shows a fresher shelf. No sign-up. (`FR-ONB`, `FR-EXP`) |
| "Let me find past questions for MTH 101" | Search by keyword or course code, filtered by type, subject and university (`FR-EXP-02`) |
| "I want credit for sharing" | Public profile with a Tag (handle, emoji avatar, colour), publishing history, global rank, celebration moments and earned app icons (`FR-PRF`, `FR-LDB`) |
| "Don't eat my data" | Compressed scans, file sizes shown before download, Wi-Fi-only backup (`FR-DOC-05`, NFR). P1: pass files phone to phone with no data (`FR-PAS`) |

## 5. Functional requirements

### 5.1 Onboarding (`FR-ONB`)
| ID | Requirement | Phase |
|---|---|---|
| FR-ONB-01 | No sign-up is needed to use the app. First launch shows one intro screen (S01b, v0.7), then the skippable questions. | MVP |
| FR-ONB-02 | Q1 "What are you studying?": pick one course or field (v0.7, was 1–3) from a searchable list (e.g. Computer Science, Medicine, Law, Engineering, Economics). | MVP |
| FR-ONB-03 | Q2 "What are you looking for?": multi-select from Past questions, Lecture notes, Textbooks, Study materials. | MVP |
| FR-ONB-04 | Q3 "Which university?": optional, searchable, with "Skip" and "Not listed". It's used to rank results, not to limit them. A "Not listed" name is kept for the A04 catalogue queue (`institution_requests`, §10). | MVP |
| FR-ONB-05 | Answers are stored on the device and can be edited later in Me. They personalise Explore. | MVP |
| FR-ONB-06 | Google sign-in (the only method) is offered only when someone tries to publish, back up, report or send. (v0.4: "join the leaderboard" removed. You join by publishing.) **v0.6:** the Me guest card (S60) uses the "back up" reason. | MVP |
| FR-ONB-07 | First sign-in creates a profile with a **unique handle** and an **emoji + colour avatar**: the **Tag**. The handle is suggested and editable. **v0.6:** emoji are picked from a **curated set bundled with the app**, so every Tag looks the same on every phone (PM default, Tech B4). S06 says it once: "Your Tag is how people see you: a handle, an emoji and a colour. Never your real name." There's no photo field. | MVP |
| FR-ONB-08 | On sign-in, notes created as a guest are kept and offered for backup. | MVP |
| FR-ONB-09 | Delete account inside the app and through a web link (a Play requirement). Members choose to remove their public resources or keep them under "Deleted user". **v0.6:** afterwards the person lands on Explore as a guest. | MVP |

### 5.2 Documents: the digital notebook (`FR-DOC`)
| ID | Requirement | Phase |
|---|---|---|
| FR-DOC-01 | Scan multiple pages with the ML Kit Document Scanner (auto-capture, crop, filters, cleanup). **v0.6:** on phones where the ML Kit scanner runs (Google Play services, 1.7 GB RAM or more), **no camera permission is asked**. Where it can't run, a **fallback scanner** opens instead and asks for **CAMERA only at that moment**. Camera denied → the person is offered Import, and nothing is lost. If no scanner can run at all: "Scanning isn't available on this phone. Import a PDF instead." (PM default, §15 #10.) | MVP |
| FR-DOC-02 | After a scan, the save sheet offers ◉ **Add to an existing document** (the most recent one is preselected) or ○ **New document**. A folder or subject can be set. **v0.4:** the target's first-page thumbnail and title are shown large, with the **last 3 documents as one-tap chips** (recency only, no AI). The toast after saving (tier 1, T1) reads "Added 4 pages to MTH 101 notes · Undo · Move…". Moving the just-added pages to another document is one step and loses nothing. | MVP |
| FR-DOC-03 | **Add pages to any saved PDF**, scanned or imported. New pages go at the end. Existing pages are never altered. **v0.6:** scanned documents keep their source JPEGs on the device until the document is backed up (PM default, Tech B2). | MVP |
| FR-DOC-04 | Import PDFs and images from Files and from the Android share sheet ("Share to Plix" from WhatsApp). **v0.6:** files over **50 MB** are refused ("That file is over 50 MB. Try a smaller one."), and so are unsupported or damaged files ("We can't open that file. Try another."). **v0.7:** a password-protected PDF is no longer refused: Plix asks for the password once and keeps a copy without it. A document can't go over 300 pages (§6 Limits). (§15 #11.) | MVP |
| FR-DOC-05 | Compression: about 1600 px on the long edge, JPEG, aiming for 250 KB or less per page. A "Text mode" uses black and white for 120 KB or less. | MVP |
| FR-DOC-06 | Saved locally first and works fully offline. Members back up in the background, with a Wi-Fi-only option. | MVP |
| FR-DOC-07 | Page tools: reorder, rotate, delete, with an undo snackbar. Right after adding pages, **Undo** on the T1 toast puts the document back exactly as it was (v0.6 wording; was "Remove the pages I just added"). | MVP |
| FR-DOC-08 | Organise: rename, a single level of **folders**, an optional subject tag, sort (recent or name), search by title. | MVP |
| FR-DOC-09 | Export or share as a PDF through the Android share sheet. | MVP |
| FR-DOC-10 | Merge existing PDFs. (v0.7: split moved to FR-PUB-21, compress to FR-DOC-21.) | P1 |
| FR-DOC-21 | **v0.7:** Imported PDFs can be compressed in the Save sheet ("Make file smaller", on by default, old and new size shown). Only images shrink; the text layer stays selectable. | MVP |
| FR-DOC-11 | Full-text search inside your own documents (on-device OCR). | Later |

### 5.3 Explore: the community library (`FR-EXP`)
| ID | Requirement | Phase |
|---|---|---|
| FR-EXP-01 | Explore home: search bar; **Fresher shelf** (shared 100-level courses); "For you" (based on the subjects and types chosen in onboarding); "Popular this week"; "New". | MVP |
| FR-EXP-02 | Search across title, course code (normalised, so "mth101" equals "MTH 101"), subject, university and uploader handle. Results from the user's university rank higher if one is set, but are never restricted to it. | MVP |
| FR-EXP-03 | Filters: type, subject, university, level, year. | MVP |
| FR-EXP-04 | Resource detail: 3-page preview, title, type, subject, course code, university (if set), level and year, licence (for textbooks), uploader's Tag, page count, **file size**, downloads, date. | MVP |
| FR-EXP-05 | **Download without an account.** Downloads open in the in-app viewer and stay available offline. | MVP |
| FR-EXP-06 | Saved: guests save on the device, members save across devices. A saved resource that's later removed or made private shows "No longer available". | MVP |
| FR-EXP-07 | Tap an uploader to see their public profile. | MVP |
| FR-EXP-08 | "This helped" thumbs up (members). | P1 |
| FR-EXP-09 | Follow a subject or course code to get notified of new uploads. **v0.8:** moved up from P1 for the good-news alerts (`FR-NOT-02`). At most one "New notes in MTH 101" push a day, covering all followed courses. | MVP |

### 5.4 Publish (`FR-PUB`)
| ID | Requirement | Phase |
|---|---|---|
| FR-PUB-01 | From any document, tap **Publish to community**. Guests are asked to sign in at this point. Going back to private is always one tap away. **v0.6 (PM default, §15 #14):** the action is labelled **"Make private"** and lives in **S12 ⋯** and on the **S60 publication row**. Making a resource private takes it out of Explore and search at once, and (v0.7) its W01 link then asks for a password the student sets, of at least 4 characters. Points it already earned stay (FR-LDB-03), and so do the earned-icon totals (FR-PRF-06). Other people's Saved rows and sent references show "No longer available" (FR-SND-03). Snapshot copies already sent stay with their recipients (FR-SND-02). Copies already downloaded stay on people's phones. Publishing the same file again **restores the same resource** (same ID and link) and earns no new point (audit M4). **v0.7 requirements:** the password is stored only as a salted hash and checked on the server with rate limiting; the file never reaches the page before the check passes; the owner can change the password. **Open:** moderation rule for password links (Decision_Log 2026-11-09). | MVP |
| FR-PUB-02 | Types: **Past questions · Lecture notes · Study materials · Textbook · Other**. | MVP |
| FR-PUB-03 | Fields: title (required); subject (required); course code and university (**required for Past questions**, optional otherwise); level and year (optional). | MVP |
| FR-PUB-04 | **Textbook** also needs a licence (Open licence such as CC BY, Public domain, or "I wrote it") and a source link for open licences. Textbooks always go to review. | MVP |
| FR-PUB-05 | One short confirmation tick: "I have the right to share this. It isn't something that's sold (commercial textbook or paid handout)." It sits alongside a personal-info reminder (phone numbers, matric numbers, grades). There's no signing step and no other workflow. The final in-product string waits on a legal read (§15 #3). | MVP |
| FR-PUB-21 | **v0.7:** The Publish sheet has **Pages**: the student can publish only some pages of a document. The rest stay private. | MVP |
| FR-PUB-22 | **v0.7:** The Publish sheet has **Cover up**: the student draws boxes over a name, matric number or anything else. The public copy has the underlying pixels and text removed for good, never just hidden. | MVP |
| FR-PUB-23 | **v0.7:** Every published PDF gets a small footer on each page: "Shared on Plix by @handle". **v0.8:** the footer also carries the resource's link, as a tappable PDF link: "Shared on Plix by @handle · useplix.app/r/<slug>". Private documents and exports are never stamped. | MVP |
| FR-PUB-06 | The public version is a **snapshot**. Adding private pages later doesn't change it. "Update published version" creates a new snapshot under the same rules. | MVP |
| FR-PUB-07 | Duplicate check: exact file hash (SHA-256) blocks the upload and links to the existing resource. A near-duplicate title on the same course and type shows a warning. The publisher's own private resource with the same hash is restored, not blocked (FR-PUB-01). **v0.8, page-level check (closes a points loophole):** leaving out a page (FR-PUB-21), adding a Cover up box (FR-PUB-22) or the footer stamp (FR-PUB-23) all change the file hash, so the whole-file check alone lets a copy through. The server also fingerprints each published page with a perceptual hash, ignoring the footer band, so a re-published stamped download still matches. If at least 2 pages and more than half of the published pages match a live resource from another publisher, the publish goes to review (even for trusted members) and earns no point unless a reviewer clears it (FR-LDB-02). The review screen links the matching resource. The threshold is a starting value and must be tested on real scans before launch. | MVP |
| FR-PUB-08 | Status shown to the publisher: In review, Live, Hidden, Removed (with a reason) or Private. **v0.4:** a push for each status change that concerns the publisher ("Your MTH 101 notes are live", "One fix needed on MTH 101 notes"), plus a dot on the Me tab until it's seen. **v0.6:** publishing shows the **tier 2** celebration (S41 card + T2 toast: "It's live. Share it." / "In review. Usually within 24 h."), with no emoji. Offline, a queued publication reads **"Waiting to publish"** in Me (was "Waiting to upload"). On Removed or Needs a fix, **"See why"** opens the specific reason; the list of moderation reasons sits in S51 (PM default, voice §7 #9). | MVP |
| FR-PUB-09 | Rate limit of 20 publications per member per day. Uploads with 2 pages or fewer don't earn points. | MVP |

### 5.5 Profile (`FR-PRF`)
| ID | Requirement | Phase |
|---|---|---|
| FR-PRF-01 | Public profile: Tag (handle, emoji avatar, colour), optional university, global rank, points, students helped, qualifying resources, total downloads of their work, and publishing history (live resources). | MVP |
| FR-PRF-02 | Me (private): edit the Tag, my publications with status (and Make private on each row), onboarding interests, settings. **v0.6:** once signed in, the **Me tab shows the person's own Tag** instead of the outline icon. Settings (S62) include notification switches (FR-NOT-03). **Guest Settings (PM default, §15 #15):** App icon (the default icon, with the six earned icons shown with how to earn them), Text mode default, storage, privacy and terms. Who can send me files, blocked handles, notification switches, Wi-Fi-only backup, sign out and delete account appear only once signed in. | MVP |
| FR-PRF-03 | Real names and emails are never shown publicly. Every publication is tied to the handle. **v0.6:** the Tag is the only identity anywhere in the app: **no real name, no profile photo, no photo upload.** The name and photo on the Google account are never shown, and never stored on the public profile. The emoji avatar on its Tag colour takes the photo's place ("Never your real name."). | MVP |
| FR-PRF-04 | Milestone badges (for example 10, 50, 100 and 500 qualifying resources). | P1 |
| FR-PRF-05 | Shareable "rank card" image. | P1 |
| FR-PRF-06 | **Alternate app icons** (added v0.4; v0.5 "Ship Six", Mikky 2026-11-04). The default icon is always the logo. Settings › App icon also offers **6 earned "Tag face" icons** at launch, each earned by a running total that never goes down: Peek Tag (1 published), Blep Tag (helped 5 students), Wink Flat (5 sent), Dog-ear Tag (10 published), Chill Tag (100 pages), Aww Tag (helped 100 students). More faces arrive in later updates as new rungs on the same totals, **all flat, no gloss** (Mikky, 2026-11-04) (`05b_Illustration/app-icons/`). An earned icon is never taken back (audit M18). Never "unlock" wording. Never sold, never tied to streaks, time, downloads or rank. Built with Android activity-aliases, each with its own adaptive icon; the monochrome themed layer is shared. A warning explains that some launchers move the icon or remove a home-screen shortcut after switching.<br>**v0.6, the running totals** (`earned_totals`, §10): **published** = resources that have gone live at least once; **helped** = lifetime distinct openers of the member's resources, counted only after the FR-LDB-04 farm check, so an icon is never granted on fraudulent opens; **sent** = send actions to accepted or requested handles (unsent or declined still count); **pages** = pages saved from the scanner. Making private, deleting, unsending, a removed point or a month ending never lowers a total.<br>**v0.6, the earned-icon moment (ICON, tier 3):** "You earned the {icon} icon 🎉" + "{reason}. It's in Settings › App icon." with **Use it** (opens S62 with the icon selected and the launcher note) and **Not now** (the icon stays earned). A push "You earned the {icon} icon" (no emoji) that can be switched off. **One moment at a time:** Peek replaces the tier 2 toast (S41 still says "It's live. Share it."). Blep folds into the tier 3 moment as an added line and the Use it button. In any other overlap the higher tier wins and the icon is added as a line. Two icons at once are named together.<br>**v0.6, guests (PM default, §15 #15):** icons are earned by members. A guest sees the six as "earn" tiles. Pages a guest scans count towards Chill once they sign in, as their notes do (FR-ONB-08). | MVP |

### 5.6 Leaderboard and rewards (`FR-LDB`)
| ID | Requirement | Phase |
|---|---|---|
| FR-LDB-01 | **Global leaderboard**, with no per-university boards. Views: This month and All time. A university filter is display-only and not a separate competition (P1). **v0.6:** tapping a row opens that person's public profile (S61), the same as FR-EXP-07. | MVP |
| FR-LDB-02 | **Points = qualifying resources.** A resource earns 1 point when it is live, isn't a duplicate, has passed review (or was auto-live and has had no upheld report for 7 days), hasn't been flagged by the page-level duplicate check (FR-PUB-07, v0.8) unless a reviewer cleared it, and has been **opened by 5 or more distinct people**. | MVP |
| FR-LDB-03 | Every point comes from an append-only **points ledger** (resource, event, timestamp), so admins can audit and reverse it. Removing a resource through moderation (upheld report, takedown, admin removal) removes its point. **v0.6:** the publisher making a resource private does **not** remove its point (PM default, §15 #14). | MVP |
| FR-LDB-04 | Distinct openers are counted per signed-in member or per install ID. Installs that look like a farm (new installs that only open one uploader's work) are excluded. | MVP |
| FR-LDB-05 | My rank is shown in Me and on the leaderboard (a pinned row "You · #142 · 7 pts 🎉"). | MVP |
| FR-LDB-07 | **Celebration tone.** "Helped N students" = distinct openers (v0.4). Copy says "Top contributors" and "Thank you". Never "losers", rank-drop alerts or negative comparisons. Everyone with 1 or more points gets a contributor mark on their profile.<br>**v0.6: four celebration tiers** (`../03_Brand_Identity/shared/design-system/celebration.md`), scaled to the achievement: **1 Micro** pages added (T1, FR-DOC-02) · **2 Small** published (T2, FR-PUB-08) · **3 Big** a resource earns its point (T3) · **4 Huge** top 10 this month (T4).<br>**Tier 3 (T3):** when a resource earns its point, the publisher gets "Your MTH 101 notes just helped 5 students 🎉" + "5 people opened them. That's a point." It shows in the app as a moment card, and as a push they can turn off. Sharing a 9:16 or 4:5 card is an offer.<br>**Tier 4 (T4), added v0.6 (§15 #12):** "You're in this month's top 10. Thank you, @ade." + "Your notes helped people when it mattered.", full screen with the Tag as the hero, then the real figures: students helped first, points second (voice §7 #4). A push "You're in this month's top 10" that can be turned off. A 9:16 share card first. **Trigger (PM default, reversible):** at most once per member per calendar month, at the first leaderboard refresh where their This month rank is 10 or better. Nothing is ever sent when someone leaves the top 10.<br>**Rules for every tier:** one moment at a time and never back to back; one tap dismisses; input stays live; nothing auto-shares; real numbers only; no exclamation marks; one 🎉 at most, only in tiers 3 and 4 (read as decorative by TalkBack); Android "Remove animations" shows the final frame. | MVP |
| FR-LDB-09 | **Campus cup (v0.8).** A monthly view on the leaderboard, next to This month and All time. Each point (FR-LDB-02) also counts for the university on the publisher's profile. It shows only the top 10 universities, and everyone else sees "Your campus helped N students this month". Never a bottom list, a rank drop or a push about losing. At month end the winning campus gets a share card. **Turns on only when 3 campuses each have about 20 active contributors.** A student's campus is locked for the semester, and the farm check (FR-LDB-04) applies. Any prize needs the manual audit (FR-LDB-06). If campus size skews results, split into size groups or rank by students helped per contributor. This is the one exception to "no per-university boards" in FR-LDB-01. | P1 |
| FR-LDB-08 | Monthly **Spotlight**: the top contributors are featured at the top of Explore, each with a thank-you card to share. | P1 |
| FR-LDB-06 | **Rewards** (scholarships, merch, opportunities) are run by the team outside the app, with published rules, eligibility checks and a **manual audit of every winner** before any prize. The app only shows a Rewards page with the rules and past winners. | P1 (rules page). Prizes are TBD (§15 #2). |

### 5.7a Send to a handle (`FR-SND`), added in v0.3
| ID | Requirement | Phase |
|---|---|---|
| FR-SND-01 | **Send to a handle** from a private document (S12) or a public resource (S32). Search handles (prefix match; shows avatar, handle and university), pick up to 10 recipients, add an optional note (140 characters max), then send. The sender needs a handle; guests are asked to sign in. | MVP |
| FR-SND-02 | **Private document → a snapshot copy.** The recipient gets a read-only copy. Sending **never makes anything public**. Edits the sender makes later don't change the copy. | MVP |
| FR-SND-03 | **Public resource → a reference**, with no copy. If the resource is later removed or made private, the item shows "No longer available". | MVP |
| FR-SND-04 | Recipient: Library › **Shared with me**. Items from people the recipient has accepted before arrive directly. Items from first-time senders go to **Requests**, with a preview (sender, title, pages, size) and Accept / Decline / Block. Decline is silent to the sender ("They won't know if you decline."). **v0.6, guests (PM default, §15 #15):** S16 shows an empty state that explains files are sent to a Tag, with no sign-in wall; the Requests row is hidden, so S17 can't be reached. | MVP |
| FR-SND-05 | The recipient can **Save to my Library**, which turns it into their own document. They can add pages, organise it and publish it under the normal rules. | MVP |
| FR-SND-06 | Push notification through FCM: "@tolu sent you a file". For requests: "@tolu wants to send you a file". | MVP |
| FR-SND-07 | Privacy setting: **"Who can send me files": Anyone (first-time senders go to Requests, the default) · Only people I've accepted · No one.** Block list. Report a sender (from S17 ⋯). **v0.6 (PM default, §15 #16):** a sender report goes to a **"People" section in A02**, grouped by handle, with the reported send attached. The admin can open only the copy that was reported. Actions: **Dismiss**, or **Uphold**, which pauses that member's sending until an admin restores it. | MVP |
| FR-SND-08 | Limits: 30 sends a day per member, the same file-size limits as uploads, and only members can receive. A sender can **unsend** until the recipient saves the item. | MVP |
| FR-SND-09 | Private sends never earn leaderboard points. When a resource is sent to someone, their opens count as normal distinct openers, and the audit rules still apply. | MVP |
| FR-SND-10 | Study groups, shared folders and chat. | Later |

### 5.7c Pass it on (`FR-PAS`), added in v0.8
Students next to each other pass a file phone to phone, with no mobile data. **Before this is scheduled:** test the transfer on two low-end Android phones. If it isn't reliable there, it doesn't ship.

| ID | Requirement | Phase |
|---|---|---|
| FR-PAS-01 | **Pass it on (S72)** from the document menu (S12) and the resource screen (S32). The sender's phone shows a QR code. The receiver scans it inside Plix. No account is needed on either side. | P1 |
| FR-PAS-02 | The file goes directly between the two phones (Android Nearby Connections or Wi-Fi Direct, chosen after the test above). It uses no mobile data and nothing passes through Plix's servers. The Bluetooth and nearby-device permissions are asked at first use, with the reason. | P1 |
| FR-PAS-03 | The receiver sees a preview first (sender's Tag, or "A student nearby" for a guest; title, pages, size) and chooses Accept or Decline. An accepted file lands in Library as a private document. | P1 |
| FR-PAS-04 | Passing a private document never makes it public and adds no footer stamp. A public resource passes as its published copy, with the stamp. A removed or hidden resource can't be passed. | P1 |
| FR-PAS-05 | Limits: the same 50 MB and 300-page caps, one file and one receiver per QR code, and the code expires after 5 minutes. Progress with Cancel. A failed transfer saves nothing and says to try again. | P1 |
| FR-PAS-06 | Passes never earn points or count as opens. **Known risk:** a passed copy can't be recalled by a takedown, and only the removed public copy goes away. | P1 |

### 5.7 Sharing (`FR-SHR`)
| ID | Requirement | Phase |
|---|---|---|
| FR-SHR-01 | Share a public resource: the share sheet (WhatsApp first) gets `https://useplix.app/r/<slug>` (**working domain**, Decision_Log 2026-11-03; not bought yet) and the text "MTH 101 past questions · 2.1 MB · 18 pages. Shared by @tolu on Plix." (voice-and-tone §4.15, example data). | MVP |
| FR-SHR-02 | **Web preview page**: title, type, thumbnail, size, uploader's Tag, [Open in Plix], [Get it on Google Play]. Open Graph tags give a rich WhatsApp preview, using the approved OG image (09.01 V3, type-led). Page weight under 100 KB. **v0.6:** a hidden or removed resource shows "This resource is no longer available.", and (v0.7) a private resource asks for its password.; an unknown link shows a 404. | MVP |
| FR-SHR-03 | Android App Links open the resource in the app when it's installed. Play Install Referrer opens it after installing. | MVP |
| FR-SHR-04 | Share private documents as a file (export), or send them to a handle inside the app (`FR-SND`). | MVP |
| FR-SHR-05 | Share a public profile link. | P1 |

### 5.8 Trust and moderation (`FR-MOD`)
| ID | Requirement | Phase |
|---|---|---|
| FR-MOD-01 | Hybrid publishing: a member's first 3 publications are reviewed. Trusted members go live at once. **Textbooks are always reviewed.** | MVP |
| FR-MOD-02 | Members can report a resource: sold or copyrighted material, personal information, wrong details, unreadable, inappropriate, spam or duplicate, other. | MVP |
| FR-MOD-03 | 3 reports from distinct members auto-hide a resource until it's reviewed. | MVP |
| FR-MOD-04 | Admin screens in the app: review queue, reports, takedowns, points ledger and leaderboard audit, catalogue (subjects, universities, the "Not listed" queue). **v0.6:** A02 also has a **People** section for sender reports (FR-SND-07). | MVP |
| FR-MOD-05 | Web takedown form for rights holders. The resource is hidden within 48 hours of a valid request. | MVP |
| FR-MOD-06 | An upheld report removes trusted status and that resource's points. 3 upheld reports suspend publishing. | MVP |

### 5.9 Notifications (`FR-NOT`), added in v0.6
These rules were spread across §11, FR-SND-06, FR-PUB-08, FR-LDB-07 and the architecture. They're now one family. Principle 2 governs them all.
| ID | Requirement | Phase |
|---|---|---|
| FR-NOT-01 | The notification permission is asked **right after the first Tag is created (S06)**, never at cold start, with the pre-permission sheet: "Get told when someone sends you a file or your notes help people" · Allow · Not now · "Nothing else. No reminders." Second chance: the first time the person opens Shared with me. If it's denied, the Library badge and the Me dot still work. (Was §11, v0.4 H2.) | MVP |
| FR-NOT-02 | **The only pushes Plix sends**, all to members: a file sent to you · a send request · **v0.8 good-news alerts:** students opened your notes ("3 students opened your notes", at most one a day) and new notes in a course you follow (FR-EXP-09) · a publication status change (live, needs a fix, removed) · a resource helped 5 students (tier 3) · top 10 this month (tier 4) · an icon earned. Copy is in voice-and-tone §4.13. **Never:** reminders, "you haven't scanned", someone passing you, rank drops, countdowns, "don't lose". Push titles carry no emoji except the tier 3 🎉. | MVP |
| FR-NOT-03 | **S62 › Notifications:** a switch for each push type in FR-NOT-02. All are on once permission is granted (PM default, reversible). Switching one off never hides the in-app badge, dot or moment. | MVP |
| FR-NOT-04 | **At most one push per hour per person.** Anything more is batched into the next push (PM default from voice-and-tone §7 #10, Decision_Log 2026-11-04). | MVP |

### 5.9a Weekly email (`FR-MAIL`), added in v0.8
| ID | Requirement | Phase |
|---|---|---|
| FR-MAIL-01 | One email a week to members who opted in: how many students their notes helped that week, and new notes in the courses they follow. Off by default, with a switch in S62 › Notifications. | P1 |
| FR-MAIL-02 | Good news only, under the same rule as push (`FR-NOT-02`): no reminders, rank drops or "we miss you". Nothing is sent in a week with nothing to report. | P1 |
| FR-MAIL-03 | Every email has a one-tap unsubscribe. It goes to the Google sign-in address, which is never shown publicly (`FR-PRF-03`). Needs an email sending service and a Data safety and privacy update. | P1 |

### 5.10 Future: connect to Clastro (`FR-CLA`), the business end goal (Later)
v1 ships **standalone**, with no Clastro branding or links. Later, Plix connects to Clastro: "Study more with Clastro".
| ID | Requirement | Phase |
|---|---|---|
| FR-CLA-01 | Me → **Connect Clastro**: account linking (OAuth), opt-in, can be revoked at any time. | Later |
| FR-CLA-02 | The user chooses what syncs: all documents, chosen folders, and/or Saved resources. Everything chosen appears in Clastro for studying. Nothing private moves without explicit consent. | Later |
| FR-CLA-03 | Plix stays fully free and usable without Clastro. The connection is never required. | Later (a rule) |
| FR-CLA-04 | **Prepare now (v1):** stable IDs for documents, pages and resources, owner-scoped API access, and a consent model in the data, so the future sync needs no rework. | MVP (architecture only) |

## 6. Non-functional requirements
| Area | Requirement |
|---|---|
| Devices | Android 7.0+ (API 24). Smooth on a phone with 2 GB of RAM. Test devices are handled by Mikky's friend at build time (Decision_Log 2026-11-04). |
| Performance | Cold start under 3 s. First Explore content under 2 s on 3G (cached shelves show immediately). Scan-to-saved under 2 s (local save). |
| App size | Install size under 30 MB. Shipped as an Android App Bundle (AAB). |
| Distribution | **Google Play first. No direct APK** (Tech B10). Package id **`app.useplix`** (Tech B8). |
| Permissions | **v0.6:** CAMERA is used only by the fallback scanner and is asked only when the fallback opens (FR-DOC-01). It's declared in the manifest for every install, so the Play listing and Data safety form show it. Notifications are asked per FR-NOT-01. No other runtime permission. |
| Offline | Documents work fully offline. Downloads open offline. Uploads queue and retry. |
| Data | File size shown before every download. Thumbnails 50 KB or smaller. Wi-Fi-only backup option. |
| Security | Supabase Row Level Security on every table and bucket. Private files are readable only by their owner. Server-side checks on roles and points. Access is never controlled just by hiding UI. Earned totals are written only by the server. |
| Privacy | Private by default. Guests are tracked only by an anonymous install ID. Public identity is the Tag only: no real name, no photo (FR-PRF-03). No ads. Play Data safety form completed. **v0.6:** documents are **excluded from Android Auto Backup**; members' backup is Plix's own (Tech B9). |
| Copyright | Licence field on textbooks, the "if it's sold, it can't be shared" confirmation, report and takedown, an audit trail for every publication. |
| Limits | **Imports and uploads up to 50 MB** (v0.6, §15 #11; replaces the 100 MB tech default) **and 300 pages.** A document can have up to 300 pages. Password-protected PDFs ask for the password once (v0.7, `FR-DOC-04`). |
| Accessibility | Contrast 4.5:1 or better, touch targets 48 dp or more, TalkBack labels, text readable at 1.3× font scale. Celebration emoji are decorative for TalkBack. |
| Motion | Android "Remove animations" is respected: transitions become 150 ms cross-fades, and every celebration shows its final frame. |
| Reliability | Adding pages is atomic (all new pages are saved or none are). Uploads can resume. Corrupt PDFs are rejected clearly. |
| Cost | Storage and bandwidth per active user reviewed weekly. Compression on the device. |

## 7. Navigation
```
Library · Explore · Leaderboard · Me        [ ⊕ Scan ]  ← floating button
```
**v0.4 (Mikky picked option B):** four tabs plus a floating **Scan** button. See `flows/navigation.html` and `../05_Design_System/App_Architecture.md` §2.
- **Library:** your documents and folders, with Shared with me, Saved and Downloads as tabs.
- **Explore:** the community.
- **Scan:** an extended floating button ("⊕ Scan") on **Library, Explore and a Document (S12, where it reads "Add pages")**. It shrinks to an icon while scrolling down and grows back on scroll up. It's hidden on Leaderboard and Me, so it never covers the pinned "You" row, and while a toast shows. Lists get bottom padding so it never hides the last item. **v0.6:** it also shows on the Library lists S11, S14, S15 and S16, and is hidden on S17, S31 and S32 (S31's empty state has its own Scan).
- **Scan from outside the app (v0.4):** long-press the Plix icon for app shortcuts: **"Scan"** and **"Add pages to <last document>"**. One tap from the home screen, even when the button isn't on screen.
- **Leaderboard:** the community's heartbeat.
- **Me:** profile and settings. **v0.6:** signed in, the tab shows the person's own Tag; guests see the outline icon. No indicator pill on the nav bar (Decision_Log 2026-11-04).

**v0.6, accepted nav rules (Decision_Log 2026-11-04):** a screen opens in the stack of the tab you're on, except that S12 always opens in Library, and links and pushes open in the tab that owns the target. The nav bar is hidden on task and full-screen surfaces (S01–S06, S13, S20, S33, S63, T4); sheets sit over it.

New installs land on **Explore**, because freshers have nothing yet. Once a user has documents, the app opens on **Library**.

## 8. Information architecture
```
Personal (device + backup)            Community (public)
Library                               Resource
 ├─ Folders (1 level)                  ├─ type · subject · course code? · university? · level? · year?
 │   └─ Documents (pages[], appendable) ├─ snapshot PDF · thumbnail · licence (textbooks)
 ├─ Shared with me (+ Requests)         └─ publisher → Profile (Tag, rank, history)
 ├─ Saved (bookmarked resources)      Leaderboard ← points ledger ← qualifying resources
 └─ Downloads (offline copies)        Earned icons ← earned totals (never go down)
```
**Subject** is the main way content is organised across the community. University and course code are optional tags, except on past questions, where both are required.

## 9. Screen inventory
**v0.6: matches `../05_Design_System/App_Architecture.md` (approved 2026-11-05).** States and contents per screen are in `Feature_Specifications.md`.
- **32 app screens and sheets:** S01–S06 (first run and Tag) · S10–S17 (Library) · S20–S22 (capture) · S30–S34 (Explore) · S40–S43 (publish and send) · S50–S51 (leaderboard) · S60–S63 (Me).
- **4 admin screens:** A01–A04.
- **3 web pages:** W01–W03.
- **39 in total.** On top of these, **13 surfaces** open inside screens and are named so Phase 06 can design them: S10-folder, S11-dialogs, S12-add, S12-more, S12-move, S32-share, S62-icon, SYS-perm (notification ask), T1–T4 (celebration tiers) and ICON (earned-icon moment). The architecture also names the ways in (E-*) and the Android system hand-offs (SYS-google, SYS-share, SYS-play), which Plix doesn't draw.

## 10. Data requirements (Supabase Postgres)
| Entity | Key fields |
|---|---|
| `profiles` | id, handle (unique), emoji, avatar_colour, university_id?, subjects[], trust (new / trusted / suspended), send_paused (bool, v0.6), approved_count, created_at |
| `installs` | install_id (anonymous), first_seen, onboarding_answers (subjects[], types[], university_id?) |
| `subjects` | id, name, parent_id? (field → subject) |
| `institutions` | id, name, short_name, country, verified |
| `documents` *(private, synced copy)* | id, owner_id, folder_id?, subject_id?, title, source (scan / import), page_count, size_bytes, updated_at |
| `pages` | id, document_id, position, storage_path, size_bytes |
| `folders` | id, owner_id, name |
| `resources` | id, publisher_id, source_document_id?, type, title, subject_id, course_code_norm?, course_code_display?, institution_id?, level?, year?, licence?, source_url?, status (in_review / live / hidden / removed / **private**, v0.6), status_reason?, sha256, pdf_path, thumb_path, page_count, size_bytes, download_count, distinct_openers, qualified_at?, published_at |
| `resource_opens` | resource_id, opener_key (member id or install_id), first_opened_at (unique per resource and opener) |
| `points_ledger` | id, profile_id, resource_id, delta (+1 / −1), reason, created_at, created_by (system / admin) |
| `saves` | owner_key, resource_id |
| `reports` | id, **target (resource / sender, v0.6)**, resource_id?, reported_profile_id?, send_id?, reporter_id, reason, note?, status (open / upheld / dismissed) |
| `resource_page_fingerprints` (v0.8) | resource_id, page_index, phash (FR-PUB-07). Indexed for lookup; never returned to clients |
| `takedown_requests` | id, resource_ref, requester, email, statement, status, due_at |
| `share_links` | slug, resource_id, visits, installs |
| `sends` | id, sender_id, recipient_id, kind (doc_copy / resource_ref), snapshot_path?, resource_id?, note?, status (request / delivered / saved / declined / unsent), created_at, opened_at? |
| `contacts` | owner_id, other_id, state (accepted / blocked) |
| `privacy_settings` | profile_id, who_can_send (anyone / accepted / none) |

**v0.6 additions (PM default, reversible, §15 #13; engineering confirms the shape in Phase 07):**
| Entity | Key fields | For |
|---|---|---|
| `devices` | id, profile_id, install_id, fcm_token, platform, updated_at | Pushes (FR-NOT) |
| `notification_settings` | profile_id, one boolean per push type in FR-NOT-02, updated_at | S62 switches (FR-NOT-03) |
| `earned_totals` | profile_id, published_total, helped_total, sent_total, pages_total, icons_earned[], updated_at. Server-written, increments only | Earned icons (FR-PRF-06) |
| `institution_requests` | id, typed_name, install_id?, profile_id?, created_at, status (open / added / merged) | S04 "Not listed" → A04 |
| `moments` | id, profile_id, kind (status / helped / top10 / icon), ref_id?, period? (for top 10), created_at, seen_at? | Seen state of T3, T4, ICON and the Me dot; once-a-month tier 4 |

**Leaderboard:** a materialised view over `points_ledger`, by month and all-time, refreshed every 15 minutes.
**On the device:** SQLite (drift) for documents, pages, folders and the upload queue, plus page images (including scan source JPEGs until backup) and PDFs on disk. The chosen app icon is a device setting.

## 11. Integrations and dependencies
| Dependency | Use | Risk or note |
|---|---|---|
| Flutter (stable) | The app | — |
| `google_mlkit_document_scanner` | Scanning | Community plugin, beta, Android only. Spike in week 1. Can't run without Play services or under 1.7 GB RAM. |
| Fallback scanner (`cunning_document_scanner`) | Scanning where ML Kit can't run | **v0.6:** needs CAMERA in the manifest (§6 Permissions). Asked only when it opens. |
| PDF engine: **`pdfrx_engine`** (v0.6) | **Adding pages to imported PDFs**, building PDFs from scans, snapshots | Main technical risk, **spike in week 1**. `syncfusion_flutter_pdf` only if the pdfrx spike fails (Tech B6), and then its community-licence eligibility must be checked. |
| PDF viewer (`pdfrx`) | Reading | Test on a low-end phone |
| Emoji avatars | Tag emoji | **v0.6:** a curated subset of an OFL emoji font is bundled, so Tags look identical everywhere (Tech B4) |
| Supabase | Auth (Google), Postgres, Storage, Edge Functions | Watch egress, because guest downloads will be heavy |
| Web layer (Next.js on Vercel) | Share preview, takedown form, account-deletion page, `assetlinks.json` | Working domain `useplix.app` (not bought yet) |
| Play Install Referrer + App Links | Attribution of installs from shared links | — |
| Firebase Cloud Messaging | Pushes (FR-NOT-02) | Needs a notification permission prompt on Android 13+. Asked per FR-NOT-01. Switches in S62 (FR-NOT-03). |
| Activity-alias app icons | FR-PRF-06 | Some launchers move the icon after a switch (the S62-icon note) |
| Analytics (PostHog, proposed) and crash reporting (Sentry or Crashlytics) | Metrics and stability | Must be disclosed in the Data safety form |

## 12. MVP scope and exclusions
**In:** all FR rows marked MVP. That covers onboarding without sign-up, the notebook with adding pages to any PDF, folders, Explore (including download without an account), publishing with types and licences, profiles and Tags, the global leaderboard with the four celebration tiers, the six earned app icons, share links, **sending to a handle (with Requests)**, notifications, and moderation.
**Out:** AI of any kind, class management, iOS, PDF merge (P1), badges and rank cards (P1), in-app reward distribution, comments or chat, paid content, per-university leaderboards (Campus cup is P1, `FR-LDB-09`), commercial textbooks, profile photos.
**Launch gate:** the Fresher shelf seeded with about 10 shared 100-level courses, each with 10 or more resources, covering past questions from at least 3 universities (**course list TBD**, §15 #1).

## 13. Future improvements
- **P1:** Pass it on without data (`FR-PAS`); weekly email (`FR-MAIL`); Campus cup (`FR-LDB-09`); PDF merge; "This helped"; badges; rank cards; profile share links; the Rewards rules page; the display-only university filter on the leaderboard.
- **Later:** **Connect to Clastro (the end goal, `FR-CLA`)**, study groups and chat, iOS, on-device OCR search, the reward programme, partnerships, more earned-icon rungs.

## 13a. Product language (v0.4, from the approved brand platform; updated v0.6)
- **"Stack" is a brand word only.** Marketing uses it ("Scan. Stack. Share."). In the UI, the action is always **"Add pages"**.
- **Library** means your own space (Documents, Shared with me, Saved, Downloads). **Explore** is the community. Neither word is used for the other.
- **"Helped N students"** counts **distinct people** who opened your resources (the same distinct-opener rule as points), not downloads.
- **Leaderboard** stays the nav label. The screen heading is **"Top contributors"**.
- No pidgin or campus slang in the product UI (a little is allowed in campus marketing). At most one emoji per message, only in celebration and Tag moments.
- Never use: unlock, premium, streak, AI, smart, magic, upload (in the UI). The full glossary is in `../03_Brand_Identity/brand/research/04-brand-platform.md` §10.
- **v0.6:** the action is **"Make private"**, never "unpublish". The offline queue reads **"Waiting to publish"**.
- **v0.6: in-product copy comes from `../03_Brand_Identity/brand/foundations/voice-and-tone.md` §4** (approved as PM default, Decision_Log 2026-11-04). Strings quoted in this PRD are from that deck. Example data (MTH 101, @tolu, 5 students, 2.1 MB) is always replaced by real data.
- **v0.6: campaign lines stay out of the app UI.** "One notebook. Everyone's notes.", "Your notes, one PDF.", "Week 1.", "Found last year's past questions." and "One PDF. Every class." are for the store, print and social (voice §4.15). Share cards use the §4.16 lines.

## 13b. Brand and design rules that bind Phase 06 (v0.6)
These are logged decisions, not new requirements. Phase 06 designs from them. The design system is the source for every value, and this PRD doesn't restate tokens.
| Rule | What it means for the screens | Source |
|---|---|---|
| **Flat, everywhere** | No gradients, glows or gloss in the app, alternate icons included | Decision_Log 2026-11-04 ("No gloss, anywhere"), colour.md |
| **Illustration** | In-app art is the flat Sticker book set from `05b_Illustration/` (83 pieces approved), named by screen ID. No mascot (the squirrel is shelved) | Decision_Log 2026-11-04 (style, 05b approved) |
| **No photos of people in the app** | Real-people photography is for print and social only, always die-cut. Never in app screens or app illustration | Decision_Log 2026-11-05 (05.02) |
| **The Tag is the person** | Handle + emoji avatar + Tag colour. No real name, no photo (FR-PRF-03). The Tag is the hero of every celebration, and the Plix mark stays small or absent | voice-and-tone §4.1, celebration.md, Decision_Log 2026-11-05 (16.02) |
| **Buttons** | Pill shape. The primary button and the Scan button get the full treatment (thin tinted Orchid rim + Lift shadow, no glow). Every other button is a flat pill. Pills are for buttons only. Scan is the only Orchid 500 control; filled buttons are Orchid 600 | Decision_Log 2026-11-04 (button final, DS v0.1.2) |
| **Celebration tiers** | Four tiers only, as in FR-LDB-07 and celebration.md. Quiet everywhere else | celebration.md (DS v0.1.2, approved 2026-11-05) |
| **Components** | Screens use only design-system components. The 22 component requests (CR-01 to CR-23) are in `../03_Brand_Identity/shared/TOKEN-REQUESTS.md`. S40 has up to 9 fields, so it's a full-height sheet or a pushed screen, not a short sheet (architecture G6) | App_Architecture §6, §8 |

## 14. Conflicts and changes (flagged)
| # | Earlier | Now | Why |
|---|---|---|---|
| C1 | One university first (OAU) | **Global.** University is an optional tag. | Vision §1 |
| C2 | Course is the folder. Courses picked at onboarding. | **Folders + subject.** Onboarding asks interests only. | Vision §6 |
| C3 | Adding pages only to scanned notebooks | **Adding pages to any PDF** | Vision §2. Needs a PDF-engine spike. |
| C4 | Account needed to download | **No account needed to explore or download.** An account is needed to publish. | Vision §4, §6 |
| C5 | Email sign-in as a fallback | **Google only** | Vision §4. Simpler. |
| C6 | Past questions and student notes only | **+ Lecture notes, Study materials, Textbooks (free-licence), Other.** "If it's sold, it can't be shared." | Vision §3 + Play policy |
| C7 | Leaderboard later, no raw counts | **Global leaderboard in the MVP, counting qualifying resources** | Vision §5 + anti-gaming |
| C8 | Anonymous publishing option | **Handle-based identity.** Real names are never shown. | Vision §4 |
| C9 | Vision says "marketplace" | **Free library. Nothing is bought or sold.** | Vision §7 says "completely free". Avoid "marketplace" in the copy. |
| C10 | Vision calls the identity an "Undo" | **Resolved 2026-11-03: it's called a "Tag"** (handle + emoji avatar + colour). | "Undo" clashed with the Undo action |
| C11 | Private share links were Later | **Send to a handle in the MVP**, with Requests for first-time senders | Mikky's idea, 2026-11-03 |
| C12 | "Remove anything Clastro" | **v1 standalone. Connecting to Clastro is the Later end goal.** | Mikky, 2026-11-03 (business direction) |
| C13 | Audit M4 recommended treating "Make private" as an owner removal (ledger −1) | **Points stay** when the publisher makes a resource private. Only moderation removes a point. | PM default 2026-11-04 (§15 #14), consistent with M18 (nothing earned is taken back) |
| C14 | FR-DOC-01 and AC-DOC-01: "no camera permission" | **No camera ask on ML Kit phones. The fallback scanner asks for CAMERA when it opens.** | PM default 2026-11-04 (§15 #10, Tech B3) |
| C15 | Tech default: refuse imports over 100 MB | **50 MB**, the same as publishing | PM default 2026-11-04 (§15 #11) |

## 15. Open questions
v0.6 closed or decided items 2–17 of the v0.5 list (resolutions below the table). These five are still open. Each has a recommended default that Phase 06 can design to.
| # | Question | Recommended default | Owner |
|---|---|---|---|
| 1 | **Launch catalogue:** the starting subject taxonomy (fields → subjects), the ~10 Fresher shelf courses, and who seeds the first ~100 resources | Use the logged starting set (MTH 101, PHY 101, CHM 101, BIO 101, GST and similar, Decision_Log 2026-11-03). The team seeds them. Research drafts the taxonomy and A04 grows it. Phase 06 designs with these as example data | Mikky |
| 2 | **Reward programme:** budget, first milestone, eligibility rules (P1, but it shapes the leaderboard copy) | No prizes at launch. The MVP leaderboard copy only says thank you. The Rewards rules page waits for P1 | Mikky |
| 3 | **Publish confirmation wording (FR-PUB-05):** the voice deck line "I made this, or I have the right to share it." drops the "isn't something that's sold" clause, which is the core copyright rule | Keep both clauses in one tick: "I made this, or I have the right to share it. It isn't sold." Get a lawyer's read before Play review (voice §7 #2) | Mikky + legal |
| 4 | **"Students helped" after a point is removed:** does the lifetime helped total (earned icons, Me) stay when moderation removes a resource's point? | Yes. People already helped stay helped, and the total never goes down (FR-PRF-06). Fraud is stopped before it counts, by the FR-LDB-04 farm check (celebration.md, "Mikky to confirm") | Mikky |
| 5 | **"#3 on campus" rank card (04.01, approved 2026-11-04)** needs a campus rank, but the MVP leaderboard is global only, with no per-university ranking (FR-LDB-01). The rank card is P1 (FR-PRF-05) | Keep the rank card P1. "#N on campus" is computed from the P1 display-only university filter, never as a separate competition. In the MVP, share cards use the T3 and T4 cards | Mikky |

**Resolved in v0.6** (was in the v0.5 list):
- #2 Domain → working domain `useplix.app` (Decision_Log 2026-11-03). Buying it stays in Open_Picks "later".
- #3 Identity name → "Tag" (v0.3).
- #5 Reference device → test devices handled by Mikky's friend at build time (Decision_Log 2026-11-04).
- #6 90-day goal → a project goal, not a product requirement, so it leaves the PRD. The PM carries it to `Project_Roadmap.md` (still assumed: a live app with real users, case-study quality).
- #7 PDF engine → `pdfrx_engine`, Syncfusion only if the spike fails (Tech B6).
- #9 Screen total → 32 app + 4 admin + 3 web (§9, Feature_Specifications).
- #10 Camera → FR-DOC-01, §6 Permissions.
- #11 Import cap → 50 MB (FR-DOC-04, §6 Limits).
- #12 Tier 4 and the earned-icon moment → FR-LDB-07, FR-PRF-06.
- #13 Data model → §10 additions (PM default, reversible).
- #14 Make private → FR-PUB-01, FR-LDB-03.
- #15 Guest states → FR-SND-04 (S16, S17), FR-PRF-02 (S62), FR-PRF-06 (PM default, reversible).
- #16 Sender reports → FR-SND-07, FR-MOD-04 (PM default, reversible).
- #17 Small confirmations → FR-LDB-01 (row opens S61), FR-PUB-08 ("Waiting to publish"), FR-ONB-06 (S60 card uses "back up"), FR-ONB-09 (lands on Explore as a guest).
- The UX audit's remaining Medium and Low findings (M1–M3, M5–M17, L4, L6, L8, L9, L11, L12) aren't rolled in. They stay with Mikky (Decision_Log 2026-11-03) unless a later decision covers them; M3, M4, L1, L2, L3, L5, L10 and L7 (Saved only) are now covered.

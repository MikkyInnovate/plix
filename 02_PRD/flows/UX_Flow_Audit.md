# Plix: UX Flow Audit

**v1.1 · 2026-11-03 · Phase 02 validation · written against PRD v0.3, updated for PRD v0.4 (H1–H5 and M18 are marked "Resolved in PRD v0.4")** (`Product_Requirements.md`, `User_Flows.md`, `Feature_Specifications.md`, `Acceptance_Criteria.md`, `Product_Vision.md`)
Companion: `index.html` in this folder (the Flow Lab: map, walkthrough, coverage).

This audit records what came up while mapping all 21 flows and wiring every tap. Nothing here changes the PRD. Each item is a proposal for v0.4 that Mikky accepts or rejects. Wherever the PRD says nothing and the Flow Lab had to pick a behaviour, the item is marked **assumed** both here and in the node details.

**Coverage result:** all 39 screens (32 app, 4 admin, 3 web) and all 63 MVP FRs with a UI (including FR-PRF-06, alternate app icons, added in v0.4) are reached by at least one flow. FR-CLA-04 is architecture only, so no flow can reach it. All 490 tap targets (21 flows, after the v0.4 update) were clicked by the test with no dead hotspots and no JS errors.

---

## The verdict in five lines

1. **The "add pages" promise has one sharp edge.** The save sheet preselects the most recently edited document. On a day with back-to-back classes in different subjects, that's the wrong document, and the only undo is "Remove", not "Move". (H1)
2. **"No account to explore" holds.** Every explore and download path in F1, F3 and F6 was walked without hitting a sign-in screen. The risks are the offline first open (an empty screen) and a lost install referrer (the link is forgotten). (M6, M7)
3. **Notifications have a chicken-and-egg problem.** The PRD asks for the Android 13 permission "the first time a send arrives", but a push can't arrive before permission is granted. The first Request, and the "helped 5 students" celebration, will often never be seen. (H2)
4. **The PRD files contradict each other on offline publishing.** One says it's disabled, two say it's queued. Pick one. (H3)
5. **Publishers get no signal after review.** Approved, rejected and removed are all silent because of the notification rules, so a new member's first three publications go into a void. (H4)

---

## Findings

Severity: **High** = breaks a core promise or blocks a flow · **Med** = confusing, extra taps, or an undefined state the build team will have to guess · **Low** = copy, consistency or polish.

### High

| # | Finding | Where | Proposed fix |
|---|---|---|---|
| H1 | **Resolved in PRD v0.4.** Save sheet shows the target large plus 3 recent-document chips; toast reads "Added 4 pages to MTH 101 notes · Undo · Move…" with a working Move… branch (FR-DOC-02, AC-DOC-02b). Lab: F2, F21. (Original finding: **The preselected "Add to" target is often the wrong notebook.**) S21 preselects the *most recently edited* document (FR-DOC-02, AC-DOC-02). That's perfect for 9:00 and 10:00 of the same course, but wrong for CHM 101 at 9:00 followed by MTH 101 at 10:00. Users who tap Save without reading append to the wrong subject. AC-DOC-07 only offers "Remove these pages", not "move them". This is the single biggest risk to the add-pages promise, because the failure is silent. | F2 `s21b`, F18 `s21` · S21, S12 · FR-DOC-02/03/07 | (a) On S21, show the target's first-page thumbnail and title large, plus the **last 3 documents as one-tap chips** (no AI, just recency). (b) Change the post-save toast to "Added 4 pages to MTH 101 notes · [Undo] [Move…]". (c) Add an AC: "Moving just-added pages to another document is one step and lossless." |
| H2 | **Resolved in PRD v0.4.** Permission is asked right after S06, with a denied branch where the Library badge and Me dot still work (§11 FCM, AC-NOT-01). Lab: F4, F10, F11. (Original finding: **Notification permission can't be asked "when a send arrives".**) PRD §11 says to ask on Android 13+ "the first time a send arrives or the user opens Shared with me". Without permission, no push arrives, so the app can only find out when the user next opens it. The first Request (from a classmate, at the moment it matters) is missed, and the sender sees nothing happen. The same applies to the LDB-07 "helped 5 students" push, which has no permission moment at all. | F10 `perm`, `badge`, `ask` · F5 `push` · FR-SND-06, FR-LDB-07 | Ask **right after S06 Tag creation**, with one value line: "Get told when someone sends you a file or your notes help people." Keep the S16 in-context ask as the second chance. Add **notification toggles to S62** (see M3). Add an AC: "A member who denies permission still sees a Library badge for new items." |
| H3 | **Resolved in PRD v0.4.** Publish offline queues ("Queued. Publishes when you're back online" then "Waiting to upload" in Me); Send stays disabled offline (AC-PUB-10). Lab: F12, F4. (Original finding: **PRD conflict: is publishing offline disabled or queued?**) Feature Spec › Global states: "Network-only actions are disabled, with the reason shown." PRD NFR Offline: "Uploads queue and retry." S41 states: "Upload failed → queued". F4 in the Lab models a *mid-upload* drop as queued, and F12 models a publish tap *while offline* as disabled, which is the only way to satisfy both texts. | F4 `up`→`queued`, F12 `msg` · S12, S40, S41 · FR-DOC-06, NFR Offline | Recommend **allow and queue**. A student finishing class with no data is the exact moment Plix is "useful when needed". Let S40 submit offline: "Queued. Publishes when you're back online." Show "Waiting to upload" in Me › My publications. Keep **Send** disabled offline, because a send has to resolve the recipient's settings. Update the Global states row to match. |
| H4 | **Resolved in PRD v0.4.** A push ("Your MTH 101 notes are live" / "needs a fix") plus a dot on the Me tab (FR-PUB-08). Lab: F13, F14. (Original finding: **Publishers hear nothing after review.**) Principle 2 limits notifications to sends, points and follows. Every new member's first 3 publications go to review (FR-MOD-01), so their first experience of contributing is silence: no "it's live", no "rejected, here's why". A rejected newcomer may never find out. | F13 `ap`, `rjs`, `mer` · F14 `me` · S41, S60 · FR-PUB-08, FR-MOD-01 | Add one notification class that concerns the user directly: **"Your MTH 101 notes are live"** and **"Your GST 111 essay needs a fix"**. This fits the principle ("things that concern the user"). Also list status changes in Me with a dot on the Me tab. |
| H5 | **Resolved in PRD v0.4.** "Join the leaderboard" is no longer a sign-in reason (FR-ONB-06, AC-ONB-06). The Leaderboard guest card goes to Library. Lab: F11, F16. (Original finding: **"Join the leaderboard" is a sign-in reason with nothing to resume.**) FR-ONB-06 and AC-ONB-06 list it as a trigger ("the action carries on"). But you join by publishing, and a new guest often has no document to publish. The S50 guest CTA "Publish to join" therefore lands on a sign-in sheet that resumes nothing. The locked facts in `Agent_Deliverables.md` already drop it ("publish, back up, report or send"). | F16 `s50e` → F11 · S50, S05 · FR-ONB-06, AC-ONB-06 | Remove "join the leaderboard" from FR-ONB-06 and AC-ONB-06. Make the S50 guest CTA go to **Library**: Documents if they have any (pick one → Publish, which then asks for sign-in), or the empty state "Scan your first class" if not. |

### Medium

| # | Finding | Where | Proposed fix |
|---|---|---|---|
| M1 | **The duplicate check happens after the upload.** F4 does snapshot → upload → hash check. For a 48 MB textbook on mobile data, that breaks "Don't eat my data", only to say "Already in the library". | F4 `up`, `dup` · S40 · FR-PUB-07, PRD §4 | Hash on the device and **check before uploading** (a small API call with the SHA-256). Run the near-duplicate title check **inline in S40** while the title and course are being typed, not after Publish. |
| M2 | **The rate limit is hit after filling the whole form.** The 21st publish is refused at the Publish tap (AC-PUB-09). | F4 `lim` · S40 | Check on opening S40. If the limit is reached, show the message instead of the form. If close, show "3 left today". |
| M3 | **Notification settings have no screen.** LDB-07 says the celebration push "can be turned off", but S62 has no notifications row. | F19 `s62` · S62 · FR-LDB-07, FR-SND-06 | Add S62 › Notifications: "Files sent to me" · "My resource helped people" (· "Review results" if H4 is accepted). |
| M4 | **"Make private" is undefined beyond one tap.** FR-PUB-01 promises "Going back to private is always one tap away". It doesn't say what happens to the earned point, to people who Saved it, to sends that reference it, or to the leaderboard. There's also a gaming loop: publish → earn → unpublish → republish the same file (is the hash blocked against your own unpublished copy?). | F13 `pv` (**assumed**) · S12 · FR-PUB-01/07, FR-LDB-03 | Treat unpublishing as an owner removal: ledger −1, Saved and sent references show "No longer available", existing downloads stay on phones. Republishing the same hash **restores the same resource ID**, and no new point is earned until it requalifies. |
| M5 | **A published document drifts away from its public version without telling anyone.** The snapshot rule (FR-PUB-06) is right, but the notebook loop means a published "MTH 101 notes" gets new pages every class, and the public copy quietly goes stale. Users will assume the public copy updated. | F13 `ap2` · S12 · FR-PUB-06, AC-PUB-06 | After adding pages to a document with a live version, add to the toast: "Added 4 pages · public version not updated · [Update]". Show "Public: 12 of 16 pages" on the S12 badge. |
| M6 | **Offline on first open greets the hero user with an empty screen.** F1 offline → "Connect to explore". Freshers often arrive with poor data. | F1 `off` · S30 · FR-EXP-01, NFR Performance | Ship the Fresher shelf **metadata** (titles, sizes, thumbnails under 50 KB each) in the install or first payload, so offline Explore shows real course cards with "Download when online". Make the Scan CTA the primary action on that screen. |
| M7 | **A lost install referrer drops the shared link.** F6: if Play Install Referrer is missing (a delay, a different store, a sideloaded APK), the friend lands on onboarding and the resource they came for is gone. | F6 `ref` → `endf1` (**assumed** fallback) · W01, S32 · FR-SHR-03, AC-SHR-03 | Add a clipboard-free fallback: on W01, [Get it on Google Play] also stores the slug in a first-party cookie, and the app's first launch checks `/r/last` once (or shows "Looking for MTH 101 Past questions? [Open]" on Explore if the deferred link resolves late). At minimum, add an AC for the fallback. |
| M8 | **Senders you've accepted can't be blocked or reported from Shared with me.** Block and Report live only in S17 (Requests) ⋯. Once accepted, a sender's items arrive in S16, which has no ⋯. The only route left is Settings, where you can only unblock. | F10 `s16`, `s17m` · S16, S17, S62 · FR-SND-07 | Add ⋯ on each S16 item: Block @x · Report @x · Remove. Add "Remove from accepted" to S62 › Blocked (rename it "Senders"). |
| M9 | **Decline has no rules.** Can the sender tell? Can they send again straight away, which would be a spam loop? | F10 `dec` (**assumed**) · S17 · FR-SND-04 | Decline is silent to the sender. A declined sender can create **one** new pending request per 7 days. Add an AC. |
| M10 | **"No one with that handle" is a dead end.** S42 has no way forward when your friend isn't on Plix. That's the most common case at launch, and the best growth moment. | F9 `nm` · S42 · FR-SND-01, FR-SHR-04 | In the no-match state, offer **"Not on Plix? Share a link instead"**: the public link for a resource, or a file export for a private document. |
| M11 | **The landing-tab rule is ambiguous.** "Explore until the user has at least one document" doesn't say whether Saved, Downloads or received items count, what happens if all documents are deleted, or whether the rule is checked once or at every launch. | F15 `docs` (**assumed**) · S10, S30 · Feature Spec › Navigation | Rule: "At every cold start without a deep link, open Library if Documents has 1 or more items, otherwise Explore. Saved, Downloads and Shared with me don't count." Deep links and notifications always win. |
| M12 | **Textbooks don't fit the page limit.** The NFR says uploads go up to "300 pages (textbooks are big)", but many open textbooks run well over 300 pages (unverified: check the page counts of the titles planned for seeding). The first seeded textbooks may be rejected by Plix's own rule. | F18 `ok`, `max` · S22, S40 · NFR Limits, FR-PUB-04 | Raise the cap for *imported, textbook-type* uploads (e.g. 1,000 pages, 100 MB, Wi-Fi only), or explicitly allow splitting by chapter. Keep 300 for append/scan. |
| M13 | **The 300-page append cap has no UI state.** The NFR caps a document at 300 pages, but S21 has no state for "this would go over". | F18 `max` (**assumed**) · S21 · NFR Limits | Add an S21 state: "MTH 101 notes would reach 312 pages (max 300). [Save as a new document]". |
| M14 | **Self-opens and group farming on points.** FR-LDB-04 counts distinct members or installs but doesn't exclude the publisher's own installs. FR-SND-09 lets sent resources count, so "send to 5 friends = 1 point" is easy, and that's exactly what scholarships would reward. | F5 `farm`, `chk` · A03 · FR-LDB-02/04, FR-SND-09 | Exclude the publisher's member ID and any install that has signed into that member. In A03, flag points where 3 or more of the first 5 openers arrived through the publisher's own sends. Leave them counted, but hold them for the prize audit. |
| M15 | **Sign-out and account deletion don't say what happens to local data.** Is a document on the phone deleted? Kept? Visible to the next person who signs in on a shared phone? | F19 `sod`, F8 `after` (**assumed** kept) · S62, S63 · FR-ONB-09 | Sign-out: "Keep documents on this phone / Remove them" (default keep). Delete account: local documents stay but are detached from the account, and say so on S63. |
| M16 | **Fresher shelf taps are undefined.** Shelf items are *courses* ("shared 100-level courses"), so a tap should open course results (S31), not a single resource. "Popular" and "New" have no "See all" destination either. | F1 `s30`→`s31` (**assumed**) · S30, S31 · FR-EXP-01 | Course card → S31 prefiltered by course code. Add "See all" on each shelf → S31 with that sort. Note it in the S30 row. |
| M18 | **Resolved in PRD v0.4.** Earned icons use running totals only and are never taken back (FR-PRF-06, AC-PRF-06). Lab: F19. (Original finding: **An earned icon tied to "top 10 this month" could be lost the next month.**) FR-PRF-06 (Proposed) lists "top 10 this month" as a celebration icon. If the icon goes away when the rank drops, that's the guilt mechanic Principle 3 forbids, and some launchers also drop the home-screen shortcut each time it switches. | F19 `ern`, `lock` · S62 · FR-PRF-06, AC-PRF-06 | Once earned, an icon stays earned forever. Use only cumulative milestones ("helped 100 students", "first 10 qualifying resources"), not monthly ranks. Show progress on locked tiles ("37 of 100 students helped"), never a countdown. |
| M17 | **Rejected or removed resources can't be fixed and resubmitted.** The publisher sees "Removed: reason" in Me and nothing else. | F13 `mer`, F14 `me` · S60 · FR-PUB-08 | The Removed row opens S40 **prefilled**, with the reason shown at the top: "Fix and resubmit". No appeal flow in the MVP, just this. |

### Low

| # | Finding | Where | Proposed fix |
|---|---|---|---|
| L1 | **The screen count conflicts.** PRD §9 says "26 app screens". The Feature Spec totals say "33 app screens". The inventory actually lists **32** (S01–S06, S10–S17, S20–S22, S30–S34, S40–S43, S50–S51, S60–S63). | PRD §9 · Feature Spec totals | Correct both to 32 app + 4 admin + 3 web = 39. |
| L2 | **The "Remove" toast copy varies.** User_Flows says "[Remove these pages]", the Feature Spec says "Added 4 pages · [Remove]", and FR-DOC-07 says "Remove the pages I just added". | F2 `s12b` · S12 · FR-DOC-07 | Use one: "Added 4 pages · [Undo]". It's shorter, and "Undo" is no longer reserved now that the identity is called a Tag. |
| L3 | **The sign-in trigger lists differ.** FR-ONB-06 lists publish, back up, report and join leaderboard. FR-SND-01 adds send. The locked facts list publish, back up, report and send. | F11 `trig` · FR-ONB-06 | Align FR-ONB-06 to "publish, back up, report, send" (see H5). |
| L4 | **Unsend has no home after the toast.** FR-SND-08 allows unsending until the item is saved, but the only entry point is the S43 toast, which disappears in a few seconds. | F9 `s43`, `s43c` (**assumed**) · S43 · FR-SND-08 | Add a "Sent" list (Me › Sent, or S12 › ⋯ › Sent to) showing status and [Unsend]. |
| L5 | **Password-protected PDFs aren't mentioned.** S22 lists unsupported, corrupt and over 50 MB, but not encrypted. | F18 `err` · S22 · FR-DOC-04 | Add the copy "This PDF is password-protected. Remove the password and try again." |
| L6 | **Should imported PDFs be recompressed?** S21 shows the quality toggle for every save. AC-DOC-03b keeps the text layer, which implies imported pages aren't recompressed. | F18 `s21` · S21 · FR-DOC-05 | Hide the quality toggle for imports, and show "Imported pages are kept as they are" (as the Lab does). |
| L7 | **Saved and Downloads don't say what happens when a resource is removed.** | F14 `rm` · S14, S15 · FR-EXP-05/06 | Saved: the row shows "No longer available". Downloads: the copy stays (it's already on the phone) unless the removal was a rights takedown, in which case it's purged next time the app is online. Decide, then write the AC. |
| L8 | **Editing a handle isn't specified.** S06 is reused for editing, but there are no rules on how often, whether the old handle is released, or whether old share text still resolves. | F19 `s06e` (**assumed**) · S06, S60 · FR-PRF-02 | Allow 1 change per 30 days, hold the old handle for 30 days, and resolve sends by member ID, not handle. |
| L9 | **"Not listed" capture is unspecified.** S04 has "Not listed", and A04 has a "Not listed" queue, but nothing connects them. | F1 `nl` (**assumed**) · S04, A04 · FR-ONB-04 | S04 › Not listed → a text field "Your university's name" → stored on the device, sent anonymously to A04. |
| L10 | **Sender reports have no admin screen.** FR-SND-07 says "Report a sender (goes to admin)", but A02 is defined per resource. | F10 `rp` (**assumed**) · A02 · FR-SND-07 | Add a "People" tab to A02, grouped by handle. |
| L11 | **Guests can't clear their data.** Account deletion covers members only. Guests have an install ID and onboarding answers on the server. | F8 · S62 · ONB-09, Privacy NFR | S62 (guest) › "Clear my data". This also helps the Play Data safety answers. |
| L12 | **The onboarding tap count can shrink.** It takes 3 screens to reach Explore, and skipping all three still costs 3 taps. | F1 `s02`–`s04` · FR-ONB-01 | Add "Skip all" on Q1. A fresher who skips still gets the Fresher shelf and the finish-questions card later. |

---

## Conflicts between PRD files (summary)

| Topic | File A says | File B says | Recommendation |
|---|---|---|---|
| Publishing offline | Feature Spec › Global states: network actions disabled | PRD NFR + S41: uploads queue | Queue (H3) |
| Screen count | PRD §9: 26 | Feature Spec: 33 (actual list: 32) | 32 + 4 + 3 (L1) |
| Sign-in triggers | FR-ONB-06: includes "join leaderboard", omits send | FR-SND-01 + locked facts: send, no leaderboard | Publish · back up · report · send (H5, L3) |
| Remove-pages copy | User_Flows: "Remove these pages" | Spec: "[Remove]" · FR: "Remove the pages I just added" | "[Undo]" (L2) |
| Permission timing | PRD §11: ask when a send arrives | Android: a push can't arrive before permission | Ask after the Tag is created (H2) |
| Fresher shelf | FR-EXP-01: "shared 100-level courses" | User_Flows F1: shelf → S32 (a resource) | Course → S31 (M16) |

---

## Taps to value (key paths)

| Path | Taps (Lab, happy path) | Comment |
|---|---|---|
| New install → a downloaded PDF open (F1) | ~8 (icon, 3× skip/continue, course, result, download, open) | Good. "Skip all" brings it to 6. |
| Append at 10:00 (F2) | 3 (+ Scan, scanner Save, Save) | Excellent. This is the hero interaction. Protect it with H1. |
| Guest's first publish (F4) | ~9 + typing (Publish, Google, account, Done, type, fields, tick, Publish, Done) | Fine for a once-only flow. Prefill subject and course code from the document's folder/subject to cut typing. |
| Send a document to a friend (F9) | 4 + typing (Send, type, pick, Send) | Good. |
| Accept a first-time request (F10) | 3 (notification, Requests, Accept) | Good, *if the push arrives* (H2). |

---

## Flows added beyond F1–F9

F10–F21 (F21 added with PRD v0.4).

| ID | Flow | Why it was needed |
|---|---|---|
| F10 | Receive a file: Requests (accept / decline / block / report, save to Library, removed references, notification permission) | F9 only sketches the recipient in three lines |
| F11 | Guest → sign-in → resume (cancel, failure, existing Tag on a new phone, taken handle, merge, resume) | AC-ONB-06 promises resume, but no flow draws it |
| F12 | Offline mode (cached Explore, scan + append, downloads, export, network-only actions, sync on reconnect) | A core NFR with no flow, and the H3 conflict |
| F13 | Publish outcomes (approve, reject, Me statuses, private pages after publishing, update snapshot, make private) | F4 stops at "In review" |
| F14 | Upheld report → point reversal (ledger −1, trust revoked, suspension, A03 reversal) | F5/F7 mention it in one line each |
| F15 | Landing tab on every launch (deep links, onboarding, Explore → Library rule) | The navigation rule had no flow, and it's ambiguous (M11) |
| F16 | Empty states tour (every empty Library tab, folder, no results, leaderboard guest and empty period, new member profile) | Empty states were listed per screen but never walked |
| F17 | Organise and export (folders, rename, subject, move, export, delete) | FR-DOC-08/09 had no flow, and S11 was otherwise unreachable |
| F18 | Import a PDF (Files, WhatsApp "Share to Plix", validation errors, 300-page cap) | FR-DOC-04 and S22 had no flow |
| F19 | Me, Tag and settings (guest vs member, edit Tag, interests, **app icon: grid → launcher note → changed, plus the earned / not-yet-earned celebration icon branch**, who can send me files, blocked, sign out) | S62 settings, FR-ONB-05 and FR-PRF-06 had no flow |
| F20 | Admin tools (role-gated Review row, A01–A04) | FR-MOD-04 admin screens had no flow |
| F21 | Home-screen shortcuts (long-press "Scan" and "Add pages to <last document>" straight to the scanner, then the save sheet), added for nav option B in v0.4 | PRD §7 shortcuts had no flow |

## Assumptions made in the Lab (to confirm or reject)

Each one is marked "assumed" on its node in `index.html`.
1. A "Not listed" university name is captured on the device and sent anonymously to A04 (F1).
2. Fresher shelf items are courses and open S31 (F1).
3. Scanned pages are held when storage is full (F2).
4. [Upload] on no results opens Import, then Publish (F3).
5. The suspension check runs before S40 opens, with assumed copy (F4).
6. Point qualification is re-checked on approval and on day 7 (F5).
7. A lost install referrer falls back to F1. W01 copy for a hidden resource (F6).
8. Dismissing a report restores an auto-hidden resource (F7).
9. After account deletion, the app stays usable as a guest and local documents are kept (F8).
10. Copy for when Unsend isn't possible (F9). Decline is silent. Sender reports go to A02 (F10).
11. No repeat sign-in prompt after "Not now". Device Saved merges into the account on sign-in (F11).
12. Offline publishing is disabled (F12; see H3 for the recommended reverse).
13. The old snapshot stays live during re-review. Make private reverses the point (F13).
14. A suspended member can still scan, download and send privately (F14).
15. Only Documents count for the landing-tab rule, checked at every cold start (F15).
16. Deleting a document leaves its published snapshot live (F17).
17. The 300-page append error state and its copy (F18).
18. Copy and the progress line on a celebration icon that hasn't been earned yet (F19).
19. Guest settings are on-device only. Local documents are kept on sign-out. S06 is reused for editing (F19).
20. Catalogue re-tagging of "Not listed" entries (F20).

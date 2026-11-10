# Plix: Acceptance Criteria (MVP)

**v0.6 · 2026-11-05.** Every criterion can be tested by QA in Phase 07. Format: Given / When / Then. IDs map to `Product_Requirements.md`.

**Changes in v0.6:** changed AC-ONB-06, AC-ONB-07, AC-DOC-01, AC-DOC-03a, AC-DOC-07, AC-PUB-10, AC-LDB-03, AC-LDB-07, AC-PRF-06, AC-SHR-01/02, AC-NOT-01 (now maps to FR-NOT-01). New AC-ONB-04b, AC-ONB-09b, AC-DOC-01b, AC-DOC-04, AC-EXP-06, AC-PUB-01, AC-PUB-01b, AC-PUB-08, AC-PRF-01, AC-PRF-02, AC-PRF-02b, AC-PRF-03, AC-PRF-06b, AC-PRF-06c, AC-PRF-06d, AC-LDB-01b, AC-LDB-03b, AC-LDB-07b, AC-LDB-07c, AC-SND-04b, AC-SND-04c, AC-SND-07b, AC-SHR-02b, AC-MOD-04, AC-NOT-02, AC-NOT-03, AC-NOT-04, AC-NFR-05. Criteria marked (PM default) test a reversible PM default.

## First run and identity
- **AC-ONB-01:** Given a fresh install, the user can reach Explore and download a resource **without ever seeing a sign-in screen**.
- **AC-ONB-02b (v0.7):** On "What are you studying?", only one course can be selected. Tapping another moves the selection; tapping the selected one clears it.
- **AC-ONB-02/03/04:** Each onboarding question can be skipped. Answers are saved on the device and change what appears in "For you". Skipping all three still shows the Fresher shelf and Popular.
- **AC-ONB-04b:** A university typed under "Not listed" in S04 appears in the A04 "Not listed" queue, with no name or email attached.
- **AC-ONB-06:** Given a guest, when they tap Publish, Back up, Report or Send, then the Google sign-in sheet appears with the matching reason line. After sign-in they're back where they were and the action carries on. The S60 guest card's [Sign in with Google] opens the sheet with the "back up" reason.
- **AC-ONB-07:** Handles are unique, ignoring case. A handle that's already taken is flagged within 1 s and three alternatives are suggested. Every profile has an emoji and a colour. The emoji grid offers only the curated bundled set, and a Tag renders with the same emoji glyph on two different phone brands.
- **AC-ONB-08:** Documents made as a guest are still there after signing in, and get backed up.
- **AC-ONB-09:** After deleting an account with "remove public resources" chosen, private files are purged within 24 h and the user's resources return "No longer available".
- **AC-ONB-09b:** After "Your account is deleted.", the app shows Explore with the person as a guest (outline Me icon, no Tag).

## Documents
- **AC-DOC-01:** On a phone with Google Play services and 1.7 GB RAM or more, Scan opens the ML Kit scanner and no camera permission dialog ever appears.
- **AC-DOC-01b:** On a phone where ML Kit can't run (no Play services, or under 1.7 GB RAM), Scan opens the fallback scanner and the CAMERA permission is asked at that moment, and nowhere else in the app. If it's denied, the screen offers Import, and no document is changed.
- **AC-DOC-03a:** Given a 12-page **scanned** document, adding 4 pages makes it 16 pages. Pages 1–12 keep the same content and order (reworded v0.6, Tech B1: a PDF rewrite can't promise byte identity). Their source JPEGs are still on the device until the document is backed up, and they're byte-identical to before.
- **AC-DOC-03b:** Given an **imported** 30-page PDF, adding 2 scanned pages makes a valid 32-page PDF. The original 30 pages keep their text layer (text can still be selected).
- **AC-DOC-02:** After a scan, the save sheet preselects the most recently edited document, shows its thumbnail and title, and offers the last 3 documents as chips.
- **AC-DOC-02b:** Right after adding pages, [Move…] moves exactly those pages to another document in one step. Both documents stay valid and nothing is lost.
- **AC-DOC-04:** Importing a 50.1 MB PDF is refused with "That file is over 50 MB. Try a smaller one." A 49 MB PDF imports. A damaged file is refused with "We can't open that file. Try another." Nothing is saved in any refused case.
- **AC-DOC-05:** A standard scan of an A4 page is 250 KB or less. Text mode is 120 KB or less. Both stay readable at 100% zoom.
- **AC-DOC-06:** In airplane mode, scan, add pages, reorder and export all work.
- **AC-DOC-07:** **Undo** on the T1 toast, right after adding pages, puts the document back exactly as it was (same page count, same pages, same order).
- **AC-REL-01:** If the app is killed while adding pages, then on relaunch the document has either all the new pages or none. It's never corrupted.

## Explore
- **AC-EXP-01:** A guest's Explore shows the Fresher shelf with at least 10 courses at launch (launch gate).
- **AC-EXP-02:** "mth101", "MTH 101" and "mth-101" return the same results. Setting a university changes the order of results, never the set.
- **AC-EXP-04:** File size is shown on every result row and on the detail screen.
- **AC-EXP-05:** A guest can download a resource, and it opens later with no network.
- **AC-DOC-04b (v0.7):** Importing a password-protected PDF asks for the password. A wrong password shows "That password isn't right. Try again." and saves nothing. The right one continues to the Save sheet, and the saved copy opens with no password.
- **AC-DOC-21 (v0.7):** With "Make file smaller" on, an imported PDF is smaller after saving (or unchanged if it can't shrink) and its text can still be selected.
- **AC-EXP-06:** A saved resource that's then removed or made private shows "No longer available" in Saved, and can't be opened from there.

## Publish
- **AC-PUB-01:** Given a live resource, "Make private" opens from S12 ⋯ and from its S60 row and asks for a password of at least 4 characters (v0.7). After it, the resource is absent from Explore and search within 1 minute and W01 asks for the password; Saved rows and sent references show "No longer available"; a recipient's snapshot copy still opens; a downloaded copy still opens offline; no `points_ledger` row is written; and `earned_totals` is unchanged.
- **AC-PUB-21 (v0.7):** Publishing 12 of 14 pages produces a public PDF of exactly those 12 pages, in order. The other 2 can't be reached through the API.
- **AC-PUB-22 (v0.7):** A covered area can't be recovered from the public PDF: the image data under it is gone, and text extraction returns nothing from that area.
- **AC-PUB-23 (v0.7, v0.8):** Every page of a published PDF has the footer "Shared on Plix by @handle · useplix.app/r/<slug>", and tapping the link opens the resource. An exported private document has none.
- **AC-PUB-01b:** Publishing the same file again after making it private restores the same resource ID and the same `/r/<slug>` link. No new point is awarded.
- **AC-PUB-03:** A past question can't be published without a course code and a university. Other types can.
- **AC-PUB-04:** A textbook can't be published without a licence. Every textbook goes to review, even from a trusted member.
- **AC-PUB-05:** Publish stays disabled until the confirmation is ticked. There's no other step.
- **AC-PUB-10:** Publishing offline queues the submission ("Queued. Publishes when you're back online."), shows "Waiting to publish" in Me › My publications, and publishes automatically within 1 minute of reconnecting. The word "upload" appears nowhere. Send is disabled offline, with the reason shown.
- **AC-PUB-08:** After Publish, S41 shows the tier 2 toast (T2) with no emoji. On a Removed or Needs a fix row, "See why" shows the specific reason, and S51 lists the moderation reasons.
- **AC-PUB-06:** Adding private pages after publishing doesn't change the public PDF.
- **AC-PUB-07:** Uploading a byte-identical file is blocked, with a link to the existing resource.
- **AC-PUB-07b (v0.8):** Publishing another member's document with one page left out goes to review, links the matching resource and creates no points_ledger row unless a reviewer clears it.
- **AC-PUB-07c (v0.8):** The same document with a Cover up box added, and a re-published stamped download of it, are both caught the same way, including for a trusted member.
- **AC-PUB-07d (v0.8):** A single matching page in a 10-page document isn't flagged.
- **AC-PUB-09:** The 21st publication in a day is refused. Resources of 2 pages or fewer never earn points.

## Leaderboard
- **AC-LDB-02:** A live resource opened by 4 distinct openers has 0 points. On the 5th distinct opener, the publisher gets +1 within 15 minutes. The same opener opening it again counts once.
- **AC-LDB-02b:** A new member's resource that's still in review earns no points, however many times it's opened.
- **AC-LDB-03:** Every change to a points total has a matching ledger row. Removing a resource through moderation adds a −1 row and the leaderboard updates.
- **AC-LDB-03b:** When the publisher makes a qualifying resource private, no ledger row is written and their points stay the same (PM default).
- **AC-LDB-01:** The leaderboard is a single global list. A member from any university appears in the same ranking.
- **AC-LDB-01b:** Tapping any leaderboard row opens that person's public profile (S61).
- **AC-LDB-05:** A signed-in member always sees their own pinned rank row.
- **AC-LDB-07:** No leaderboard copy or notification mentions losing rank or falling behind. When a resource earns its point, the publisher sees the tier 3 moment (T3) "Your MTH 101 notes just helped 5 students 🎉" within 15 minutes. One tap dismisses it, and nothing is shared unless they tap Share.
- **AC-LDB-07b:** When a member's This month rank first reaches 10 or better in a calendar month, they see T4 once, within 15 minutes of the leaderboard refresh. Dropping out of the top 10 and coming back in the same month shows nothing more. Leaving the top 10 never sends anything (PM default).
- **AC-LDB-07c:** Celebration moments never stack: when two land together, one moment shows (the higher tier, with the earned icon as an added line). No celebration copy has an exclamation mark, and tiers 1 and 2 have no emoji. With Android "Remove animations" on, each tier shows its final frame with no motion.
- **AC-LDB-sec:** Points can't be written from the client. Only server functions write to the ledger (enforced by RLS).

## Send to a handle
- **AC-SND-01:** Typing "@to" lists handles starting with "to" within 1 s. Only the handle, avatar and university are shown.
- **AC-SND-02:** Sending a private document creates a copy for the recipient. The sender's document stays private and appears nowhere in Explore. If the sender later adds pages, the recipient's copy doesn't change.
- **AC-SND-04:** The first send from @ade to @tolu lands in Requests. After Accept, the next send from @ade lands directly in Shared with me.
- **AC-SND-04b:** A guest who opens Library › Shared with me sees the guest empty state, with no Requests row and no sign-in sheet (PM default).
- **AC-SND-04c:** When @tolu declines a request from @ade, @ade gets no push, no status and no message about it.
- **AC-SND-07:** After @tolu blocks @ade, sends from @ade never reach @tolu. With the setting on "No one", the sender sees "isn't accepting files".
- **AC-SND-07b:** Reporting @ade from S17 ⋯ creates a sender report that appears in A02 › People under @ade, with that send attached. The admin can open that copy and no other private file of @ade's or @tolu's. After Uphold, @ade's next send is refused until an admin restores sending (PM default).
- **AC-SND-08:** The 31st send in a day is refused. Unsend removes an item the recipient hasn't saved yet.
- **AC-SND-09:** Private sends never create a points_ledger row.
- **AC-SND-sec:** A user can't read a send addressed to someone else through the API (RLS).

## Sharing
- **AC-SHR-01/02:** A shared link has the form `https://useplix.app/r/<slug>` and shows a rich preview in WhatsApp with the 09.01 OG image. On a phone without Plix, it opens W01 in under 3 s on 3G, and the page is under 100 KB.
- **AC-SHR-02b:** W01 for a hidden or removed resource shows "This resource is no longer available." W01 for a private resource asks for its password (v0.7): a wrong one shows an error and returns no file data, and repeated wrong tries are rate-limited. An unknown slug returns a 404 page.
- **AC-SHR-03:** With Plix installed, the link opens S32 in the app. After installing from W01, the shared resource opens on first launch.

## Moderation and security
- **AC-MOD-01:** A member's first 3 publications go to review. Once 3 are approved and there are no upheld reports, new publications go live straight away (except textbooks).
- **AC-MOD-03:** A third report from a distinct member hides the resource immediately.
- **AC-MOD-04:** A02 has two sections: resource reports and takedowns, and People (sender reports grouped by handle).
- **AC-MOD-05:** A takedown shows in A02 with a 48 h timer. Hiding the resource removes it from search, W01 and new downloads.
- **AC-MOD-06:** An upheld report reverses that resource's point and removes trusted status. After 3 upheld reports, publishing is suspended.
- **AC-SEC-01:** Member B can't read Member A's private pages through the API, even with the storage path (returns 403).
- **AC-SEC-02:** Non-admins can't call admin endpoints.

## Profile, Tag and earned icons
- **AC-PRF-01:** A public profile (S61) shows "Helped N students", where N is the lifetime count of distinct openers of that member's resources, the same number as their Me screen.
- **AC-PRF-02:** A signed-in member's Me tab shows their own Tag (emoji on its colour). A guest's shows the outline Me icon.
- **AC-PRF-02b:** A guest's S62 shows App icon, Text mode default, storage, privacy and terms only. Who can send me files, blocked handles, notification switches, Wi-Fi-only backup, sign out and delete account are hidden until sign-in (PM default).
- **AC-PRF-03:** No screen, web page, share card or API response for another person shows a real name, an email or a photo. Neither the Google account name nor its photo is stored on `profiles` or `public_profiles`. There's no photo field anywhere in the app.
- **AC-PRF-06b:** Each of the six icons becomes selectable exactly when its total reaches the threshold: Peek at 1 resource live, Blep at 5 students helped, Wink at 5 sends, Dog-ear at 10 resources live, Chill at 100 pages scanned, Aww at 100 students helped. Making a resource private, deleting it, unsending, a removed point or a new month never lowers a total. Opens excluded by the FR-LDB-04 farm check never count towards "helped". Totals can't be written from the client (RLS).
- **AC-PRF-06c:** Earning an icon shows the ICON moment once, with [Use it] (opens S62 with that icon selected and the launcher note) and [Not now] (the icon stays earned). On a first publish, the Peek moment shows instead of the T2 toast, never both. When Blep is earned at the same time as T3, one moment shows, with the Blep line and [Use it].
- **AC-PRF-06d:** Pages a guest scans count towards Chill after they sign in (PM default).

## Notifications
- **AC-NOT-01:** The notification permission is asked right after Tag creation, never at cold start. A member who denies it still sees a Library badge for new items and a Me dot for publication updates. (Maps to FR-NOT-01.)
- **AC-NOT-02:** Over a test week with sends, status changes, a qualifying resource, a top 10 entry and an earned icon, every push received is one of the six FR-NOT-02 types. No reminder or rank-drop push is ever sent. Only the tier 3 push title has an emoji.
- **AC-NOT-03:** S62 › Notifications has one switch per FR-NOT-02 type, all on after permission is granted. With a switch off, that push stops, while the in-app badge, dot or moment still appears.
- **AC-NOT-04:** When three push-worthy events happen within 10 minutes, the member gets at most one push in that hour, and the others arrive batched in the next one.

## Non-functional
- **AC-PRF-06:** Picking an alternate icon in Settings › App icon changes the launcher icon within 10 s without losing data or sign-in. The choice survives an app update. Themed-icon mode shows the shared monochrome mark for every alternate. An earned icon can't be picked until it's earned, and once earned it's never taken back. No S62 copy uses "unlock" or shows a lock.
- **AC-NFR-05:** Documents are excluded from Android Auto Backup: after a device restore from a Google backup, no Plix document comes back that wasn't in the member's Plix backup.
- **AC-NFR-01:** Cold start is under 3 s on the reference device (median of 5 runs).
- **AC-NFR-02:** Install size is under 30 MB.
- **AC-NFR-03:** Every control has a TalkBack label and a touch target of at least 48 dp. Text contrast is at least 4.5:1.
- **AC-NFR-04:** Nothing clips at 1.3× font scale.

## Analytics (each event fires exactly once)
`onboarding_answered {step, skipped}`, `explore_viewed`, `search_performed {results}`, `search_result_opened`, `resource_downloaded {guest:bool}`, `resource_saved`, `scan_saved {pages, appended:bool, source}`, `import_saved`, `pages_appended {doc_age_hours}`, `signin_prompted {reason}`, `signin_completed`, `profile_created`, `publish_submitted {type}`, `publish_live`, `point_awarded`, `share_link_created`, `share_link_visited` (web), `install_from_share`, `report_submitted`, `send_created {kind, recipients}`, `send_opened`, `send_request_accepted`, `send_request_declined`, `user_blocked`, `send_saved_to_library`.

**Core metrics**
- **First-session value:** the share of new installs that open or download a resource in session 1. Target: 50% or more.
- **Value delivered:** resources downloaded or saved per month, and documents created. This is the main measure of free value.
- **Comes back when needed:** the share of users active in one month who return in a later month, especially in exam season. Daily or weekly use is **not** a target.
- **Notebook value:** the share of people who scan a document and later add pages to that same document. It checks the feature is useful, not how often people use it.
- **Search success:** searches followed by a result being opened. Target: 60% or more.
- **Supply:** qualifying resources per week, and unique publishers per week.

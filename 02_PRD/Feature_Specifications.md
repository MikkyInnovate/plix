# Plix: Feature Specifications (navigation, screens, states)

**v0.6 · 2026-11-05** (v0.4 added sending to a handle; v0.6 rolls up the approved app architecture, the celebration tiers and the §15 PM defaults). Android, Flutter. FR IDs are in `Product_Requirements.md`. Screen and surface IDs match `../05_Design_System/App_Architecture.md` (approved 2026-11-05), which also holds components, entry points and data per screen. Copy comes from `../03_Brand_Identity/brand/foundations/voice-and-tone.md` §4.

**Changes in v0.6:** Me tab shows the Tag · nav rules (stacks, hidden nav bar, Scan on Library sub-lists) · "Waiting to publish" · S06 curated emoji and "Never your real name" · S12 ⋯ Make private · S16 guest state · S20 fallback scanner states · S21 300-page state · S22 50 MB and password states · S40 full-height · S41 tier 2 · S43 can't-unsend state · S50 row → S61 · S60 statuses, Make private, guest card reason · S62 notification switches and guest rows · S63 lands on Explore · A02 People section · new table of surfaces (T1–T4, ICON, SYS-perm and the rest) · totals corrected to 32.

## Navigation
```
                                   ┌──────────┐
                                   │ ⊕ Scan   │  floating (Library, Explore, S12)
┌──────────┬──────────┬─────────────┬──────┐
│ Library  │ Explore  │ Leaderboard │  Me  │   v0.4: option B, Mikky
└──────────┴──────────┴─────────────┴──────┘
```
- **Landing tab:** Explore, until the user has at least one document. Library after that. A waiting link or install referrer always wins.
- **Scan** is an extended floating button on Library, Explore and S12 ("Add pages" there). It opens the scanner directly, shrinks to an icon on scroll down, and is hidden on Leaderboard and Me and while a toast shows. **v0.6:** shown on the Library lists S11, S14, S15 and S16; hidden on S17, S31 and S32. Long-press app shortcuts: "Scan" and "Add pages to <last document>".
- **Library** has four tabs: **Documents** (with folders), **Shared with me**, **Saved** and **Downloads**. The Library tab shows a badge for new items received.
- **Me tab (v0.6):** signed in, it shows the person's own Tag; guests see the outline icon. A dot appears when a publication changes status. No indicator pill.
- **Stacks (v0.6):** a screen opens in the stack of the current tab. S12 always opens in Library. Links and pushes open in the tab that owns the target (S32 → Explore, S16/S17 → Library, S60 → Me).
- **Nav bar (v0.6):** hidden on S01–S06, S13, S20, S33, S63 and T4. Sheets sit over it.
- **Android back:** close the sheet → pop the stack → go to the landing tab → exit.
- **Admin:** a "Review" row inside Me, shown only to admins.

## Global states
| State | Pattern |
|---|---|
| Loading | A skeleton in the shape of the layout. Cached shelves show immediately. |
| Offline | Thin banner: "Offline: your documents and downloads still work." Network-only actions are disabled, with the reason shown, **except Publish (v0.4): it queues** ("Queued. Publishes when you're back online.") and shows **"Waiting to publish"** (v0.6, was "Waiting to upload") in Me › My publications. Send stays disabled offline ("Sending needs a connection."). |
| Error | Inline: what happened, plus [Retry]. Raw error codes never show. |
| Sign-in needed | Bottom sheet with the reason (publish, back up, report or send). The user returns to the same place afterwards and the action carries on. |
| Sync (members) | Per item: synced (no icon) · waiting (clock) · failed (warning icon, tap to retry). |
| Remove animations | 150 ms cross-fade. Every celebration shows its final frame. |
| 1.3× font scale | Rows grow. Handles and titles never truncate into nothing. |

## Screen inventory

### First run and identity
| ID | Screen | Contents | States | FR |
|---|---|---|---|---|
| S01 | Splash | Logo only, under 1 s | — | — |
| S01b | Intro (v0.7) | "Missed class? Get the notes." One line, [Get started]. A page of notes bounces in and study stickers burst out. Text and button are there from the first frame | Reduced motion: 150 ms fade | ONB-01 |
| S02 | Q1 Studying | "What are you studying?" Search plus popular fields. Pick one course (v0.7): a new tap moves the pick. [Skip] | Edit mode from Me | ONB-02 |
| S03 | Q2 Looking for | Type chips: Past questions, Lecture notes, Textbooks, Study materials. [Skip] | Edit mode from Me | ONB-03 |
| S04 | Q3 University | Search, "Not listed", [Skip] | No match → "Not listed" (name kept for the A04 queue). Edit mode from Me | ONB-04 |
| S05 | Sign-in sheet | Reason line + [Continue with Google] + "You never need an account to explore or download." | Reasons: publish · back up · report · send. Cancelled or failed → stay, with an inline error | ONB-06 |
| S06 | Create your Tag | "Your Tag is how people see you: a handle, an emoji and a colour. Never your real name." Suggested handle (editable, checked live for uniqueness), **curated emoji grid** + colour, live preview of the Tag, [Done]. **No photo field.** | Handle taken → 3 alternatives within 1 s. Edit mode from Me (Save) | ONB-07, PRF-03 |

### Library (personal)
| ID | Screen | Contents | States | FR |
|---|---|---|---|---|
| S10 | Library · Documents | Folders row, then documents (thumbnail, title, pages, size, updated, sync icon). Search, sort, [New folder]. | **Empty:** "Scan your first class. Each subject stays one document." + [Scan] [Import PDF]. Guest: backup card after the 3rd document | DOC-08 |
| S11 | Folder | Documents in the folder. Rename or delete the folder. | Empty: "Move documents here." | DOC-08 |
| S12 | Document | Pages, page count, size, session dividers ("Tue 9:00"). [Add pages ▾ Scan / Import]. [Publish to community]. [Send to @handle]. ⋯ (rename, move, subject, export, share file, **Make private** when published, delete). Badge for the published version. | New pages tinted 1.5 s after adding, with T1. Large docs load in pages. Offline: Send disabled with the reason, Publish queues. Delete of a published doc: "A published version stays public until you make it private." | DOC-03/07/09, PUB-01 |
| S13 | Edit pages | Grid: drag to reorder, rotate, delete (undo snackbar) | — | DOC-07 |
| S14 | Library · Saved | Saved resources | Empty: "Save resources from Explore." Removed or private resource: row shows "No longer available" | EXP-06 |
| S16 | Library · Shared with me | A **Requests** row at the top (count). Then received items: sender Tag, title, note, pages, size, time. [Save to my Library]. | Empty: "Files your friends send you land here." Requests row hidden when there are none. First open: second-chance notification ask. Reference removed or made private: "No longer available". **Guest (v0.6, PM default):** an empty state that explains files are sent to a Tag, with no sign-in wall and no Requests row (copy to be added to the voice deck) | SND-04/05, NOT-01 |
| S17 | Requests | Each request: sender, preview of the first page, title, size. [Accept] [Decline] ⋯ Block / Report. "They won't know if you decline." | Empty: hidden row. Not reachable as a guest | SND-04/07 |
| S15 | Library · Downloads | Offline copies, total storage used, delete | Empty: "Downloads you make show up here, ready offline." | EXP-05 |

### Capture
| ID | Screen | Contents | States | FR |
|---|---|---|---|---|
| S20 | Scanner | ML Kit system UI (Plix doesn't draw it) | Cancel → back, nothing saved. First run: the module downloads. **v0.6:** ML Kit can't run (no Play services, or under 1.7 GB RAM) → **fallback scanner** → **camera ask** (the only CAMERA ask in the app) → **camera denied**: offer Import, nothing lost. No scanner at all: "Scanning isn't available on this phone. Import a PDF instead." + [Import] | DOC-01 |
| S21 | Save sheet | ◉ Add to [most recent doc] (shown large, last 3 documents as chips) / ○ New document (title suggestion), folder ▾, subject ▾, quality: Standard / Text mode, [Save] | Target fixed (shortcut or S12). Storage full: "Your phone is full. Free up space and try again. Nothing was lost." **Over 300 pages** (architecture state): the target can't take the new pages. Audit M13 suggests [Save as a new document] (assumed until Mikky decides M13) | DOC-02/05 |
| S22 | Import | System picker or a share intent → Save sheet (add to existing, or new) | **v0.6:** over 50 MB: "That file is over 50 MB. Try a smaller one." · Password-protected (v0.7): asks for the password once, then continues; a wrong one says "That password isn't right. Try again." · Unsupported or corrupt: "We can't open that file. Try another." · 300-page cap | DOC-04 |

### Explore (community)
| ID | Screen | Contents | States | FR |
|---|---|---|---|---|
| S30 | Explore home | Search. **Fresher shelf** (shared 100-level courses). For you. Popular this week. New. A card to finish the onboarding questions if they were skipped ("Finish your picks to see better matches."). | Offline: cached shelves + banner. Search offline: "Connect to the internet to search Explore." | EXP-01 |
| S31 | Results | Rows: type tag, title, course code, subject, university, pages, **size**, uploader Tag. Filters: type, subject, university, level, year. | **No results:** "Nobody has shared this yet. Be the first." + [Scan] [Import] | EXP-02/03 |
| S32 | Resource detail | 3-page preview, metadata, licence (textbooks), uploader Tag → profile, downloads, date. [Download 2.1 MB] [Save] [Share ▾ Link / Send to @handle] ⋯ Report | Downloading. Download failed: "Download stopped at 40%. Retry?" Downloaded: "Saved. It's ready offline." Hidden, removed or private: "This resource is no longer available." | EXP-04–07, SHR-01 |
| S33 | Viewer | PDF viewer: pinch zoom, page jump, share | Works offline once downloaded | EXP-05 |
| S34 | Report sheet | Reasons + note → "Thanks. We'll take a look." | Guests → sign-in sheet | MOD-02 |

### Publish
| ID | Screen | Contents | States | FR |
|---|---|---|---|---|
| S40 | Publish sheet | **Full-height sheet or pushed screen (v0.6, up to 9 fields).** Type, title, subject, course code and university (required for past questions), level, year. Textbook: licence + source link. Single confirmation tick. First-page preview. "Publishing shares a snapshot. Later changes stay private." · "You can make it private again any time." [Publish] **v0.7:** rows **Pages** (publish part of a document) and **Cover up** (permanent redaction), and a note about the footer stamp. | Duplicate → "Someone already shared this. View it." Near-duplicate title warning. Rate limit reached. Required field missing → inline message. Offline → queues. Publishing suspended | PUB-02–09 |
| S41 | Published | Live: "It's live. Share it." + [Share]. In review: "In review. Usually within 24 h." Explains points: "You earn a point when 5 people open it." **v0.6:** opens with the tier 2 celebration (T2). If this is the first publish, the Peek icon moment (ICON) replaces T2 | Queued or failed: retries on its own. Needs a fix. Removed (with a reason) | PUB-08, PRF-06 |
| S42 | Send sheet | Handle search (avatar, handle, university). Up to 10 chips. Note field (140 characters). Shows "Private copy, not published" or "Public resource". [Send] | No match → "No one with that handle". Recipient doesn't accept sends → "@x isn't accepting files". Daily limit reached. Offline → "Sending needs a connection." | SND-01/02/03/08 |
| S43 | Sent | Toast "Sent to @tolu and 2 others · Unsend" | Unsent. **Can't unsend:** the recipient already saved it (FR-SND-08) | SND-08 |

### Leaderboard and profile
| ID | Screen | Contents | States | FR |
|---|---|---|---|---|
| S50 | Leaderboard (heading: "Top contributors") | Toggle: This month / All time. Top 3 shown large, then a ranked list (rank, Tag, university, points), each row saying thank you. A row pinned at the bottom: "You · #142 · 7 pts 🎉". A "How points work" link. **v0.6:** tapping a row opens S61 | Guest: "Share your notes to join the thank-you wall." → goes to **Library**. Empty month: "Be first this month." | LDB-01/05 |
| S51 | How points work | The qualifying rules in plain language, and the fair-play rules. **v0.6:** also the short list of moderation reasons that "See why" links to | — | LDB-02, PUB-08 |
| S60 | Me | Tag, rank, points, helped N students. My publications (with status: In review, Live, Needs a fix, Removed, Private, Waiting to publish; each live row has **Make private**; Removed and Needs a fix rows have **See why**). Interests (edit). Settings. Admin: Review. | **Guest:** "You never need an account to explore or download." + [Sign in with Google] (opens S05 with the **back up** reason), plus interests and settings. My publications empty: "Nothing published yet. Share what helped you." Me dot after a status change | PRF-02, PUB-01/08 |
| S61 | Public profile | Tag, university, rank, points, students helped, downloads of their work, publishing history | No live resources: "Nothing published yet." Contributor mark (1 point or more) | PRF-01 |
| S62 | Settings | **App icon** (the default logo plus the six earned icons: current ticked, earned, not yet earned with "Earn this icon by …" and progress "62 of 100 students", plus the launcher note) · **Notifications (v0.6):** a switch per push type (FR-NOT-03) · **Who can send me files** (Anyone with Requests / Only people I've accepted / No one), blocked handles, Wi-Fi-only backup, Text mode as default, storage, sign out, delete account, privacy, terms | **Guest (v0.6, PM default):** App icon (default, with the six as earn tiles), Text mode default, storage, privacy, terms. Member-only rows are hidden | PRF-02, PRF-06, NOT-03, SND-07 |
| S63 | Delete account | "This removes your Tag and your private documents from Plix. This can't be undone." Choose what happens to public resources (remove / keep as "Deleted user"), type DELETE | Deleted: "Your account is deleted." → **Explore as a guest (v0.6)** | ONB-09 |

### Pass it on (v0.8, P1, not designed yet)
| ID | Screen | Contents and states | FR |
|---|---|---|---|
| S72 | Pass it on (P1) | Sender: QR code, title, size, "Ask them to scan this in Plix", expiry. Receiver: scanner, then preview with Accept and Decline. Both: progress with Cancel. Failed: "That didn't finish. Try again." Permission denied: why it's needed and the way to Settings. | PAS-01/02/03/05 |

### Surfaces inside screens (v0.6, from App_Architecture)
These aren't counted as screens. Each one needs a Phase 06 design.
| ID | Surface | Over | Contents and rules | FR |
|---|---|---|---|---|
| S10-folder | New folder dialog | S10 | Name a folder (one level only) | DOC-08 |
| S11-dialogs | Rename / delete folder | S11 | Small dialogs | DOC-08 |
| S12-add | Add pages menu | S12 | Scan · Import. New pages go at the end | DOC-03 |
| S12-more | Document menu | S12 | Rename, Move to folder, Subject, Export, Share file, Make private (published only), Delete | DOC-08/09, PUB-01 |
| S12-move | Move the new pages to… | T1 | Pick another document. Only the just-added pages move | DOC-02 |
| S32-share | Share menu | S32 | Link (Android share sheet, WhatsApp first) · Send to @handle | SHR-01, SND-01 |
| S62-icon | Launcher note / how to earn | S62 | Before switching: "Your launcher may take a moment to show the new icon." Not-yet-earned icon: how to earn it. Copy always says "earn" | PRF-06 |
| SYS-perm | Notification ask | after S06 | "Get told when someone sends you a file or your notes help people" · Allow · Not now · "Nothing else. No reminders." Then the Android 13 dialog | NOT-01 |
| T1 | Tier 1 · Micro | S12 | "Added 4 pages to MTH 101 notes · Undo · Move…" Snackbar, new pages tinted 1.5 s, light haptic, no emoji | DOC-02/07, LDB-07 |
| T2 | Tier 2 · Small | S41 | The Orchid celebration toast. Light haptic when the Tag sticks. No emoji, no auto-share | PUB-08, LDB-07 |
| T3 | Tier 3 · Big | current screen | "Your MTH 101 notes just helped 5 students 🎉" + "5 people opened them. That's a point." Moment card, one tap dismisses, share is an offer (9:16 and 4:5 cards) | LDB-07 |
| T4 | Tier 4 · Huge | full screen | "You're in this month's top 10. Thank you, @ade." + "Your notes helped people when it mattered." The Tag is the hero. Then students helped, then points. 9:16 share card first. At most once a month | LDB-07 |
| ICON | Earned an app icon (tier 3) | current screen | "You earned the {icon} icon 🎉" + "{reason}. It's in Settings › App icon." [Use it] [Not now]. Overlap rules in FR-PRF-06 | PRF-06 |

### Admin (in-app, role-gated)
| ID | Screen | Contents | FR |
|---|---|---|---|
| A01 | Review queue | Oldest first. Textbooks flagged with their licence and source link. [Approve] [Reject + reason] [Edit metadata]. | MOD-01, PUB-04 |
| A02 | Reports + takedowns | **Resources:** grouped by resource. Takedowns show a 48 h timer. [Hide] [Remove] [Dismiss]. **People (v0.6, PM default):** sender reports grouped by handle, with the reported send attached (only that copy can be opened). [Dismiss] [Uphold: pause sending] | MOD-02–06, SND-07 |
| A03 | Points audit | Top ranks with their opener mix (members vs installs, share from a single source), and ledger entries. [Reverse point] [Suspend] | LDB-03/04/06 |
| A04 | Catalogue | Subjects, universities, the "Not listed" queue: [Add] [Merge] | ONB-02/04 |

### Web
| ID | Page | Contents | FR |
|---|---|---|---|
| W01 | Share preview `useplix.app/r/<slug>` | Title, type, thumbnail, size, uploader Tag, [Open in Plix], [Get it on Google Play]. Open Graph tags (OG image 09.01 V3). Under 100 KB. Private (v0.7): asks for the password, then shows the page. States: hidden or removed → "This resource is no longer available."; unknown link → 404 | SHR-02 |
| W02 | Takedown form | Name, email, role, link, statement, declaration | MOD-05 |
| W03 | Account deletion | Google sign-in → choose what happens to public resources → type DELETE | ONB-09 |

**v0.8 adds S72.** It is not in the totals below or in App_Architecture yet, and needs a Phase 06 design.

**Totals (v0.6, matches App_Architecture):** 32 app screens and sheets (S01–S06, S10–S17, S20–S22, S30–S34, S40–S43, S50–S51, S60–S63), 4 admin screens, 3 web pages = 39. Plus the 13 surfaces above.

## Key interaction specs
- **Adding pages is the default path.** S21 preselects the most recently edited document. After saving, S12 scrolls to the new pages, highlights them for 1.5 s, and shows T1: "Added 4 pages to MTH 101 notes · Undo · Move…".
- **One document, many sessions.** S12 shows the date of each session as a quiet divider between groups of pages ("Tue 9:00", "Tue 10:00"). This makes the notebook idea visible.
- **Course code normalisation.** Strip spaces and hyphens and convert to upper case for matching. Show the code as the uploader typed it.
- **Size always visible** before downloading: "2.1 MB · 18 pages".
- **The leaderboard is a celebration.** Top 3 get a warm, confetti-light moment. Every contributor row says thank you, never just a number. The pinned "You" row is encouraging ("You · #142 · 7 pts 🎉"), never "−3 places". No streaks anywhere in the app.
- **Points are explained where they're earned.** S41 and S51 use the same line: "You earn a point when 5 people open it."
- **Celebrations (v0.6).** Four tiers only (T1–T4, plus ICON at tier 3), per `celebration.md`. One moment at a time, never back to back. One tap dismisses. Input stays live. Nothing auto-shares. One 🎉 at most, only in tiers 3 and 4.
- **Make private (v0.6).** One tap from S12 ⋯ or the S60 row. No confirmation step is specified; the S40 line "You can make it private again any time." sets the expectation that it's reversible by publishing again.
- **Reduced motion.** Respect Android's "Remove animations" setting. Transitions become cross-fades.

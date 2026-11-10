# Copy additions for the voice deck (Phase 06, Slices 0–3)

**For:** the voice-and-tone owner (`03_Brand_Identity/brand/voice-and-tone`, §4). The brand is frozen, so this file collects the strings instead of editing the deck.
**Collected:** 2026-11-06 in the `_shared` merge pass, from `UI_Screens/HANDOFF.md` (Slice 0) and `HANDOFF-slice-1.md`, `-2.md` and `-3.md` (§ New copy). Where a handoff named a string without quoting it, the text below is copied from the screen code.
**Status:** new strings unless marked **deck change**. `{x}` is a placeholder. All demo names are examples.

## Decided changes to existing deck lines (Decision_Log 2026-11-06)

| Copy | Where | Note |
|---|---|---|
| "Downloaded. It's ready offline." | S32 Downloaded snackbar | **Deck change.** Was "Saved. It's ready offline." Save means saved to Library. Accepted by the PM. |
| "@tolu already saved this, so it can't be unsent." | S43 Can't unsend | **Deck change.** The deck said "opened"; PRD FR-SND-08 says saved. Accepted by the PM. |
| "It's live. Share it." only | T2 | **Deck change.** The In review and Queued toasts are retired. |
| "We'll tell you when it's live" (In review) · "We'll tell you when your notes help people" (Live) | SYS-perm first ask, now on S41 | **Deck change.** The ask moved from after the first Tag to S41. |
| "Get told when someone sends you a file or your notes help people." | SYS-perm | The reason line under the title. |

## Slice 1: first launch to first publish

| Copy | Where |
|---|---|
| "{n} of 3 picked" · "That's 3. Remove one to pick another." · "No subject matches "{q}". Try a shorter word, or pick the closest field." | S02 |
| "Pick as many as you like." | S03 |
| "Used to rank results, never to hide any." · "Not listed · Keep "{q}" as you typed it" · "Connect to the internet to search universities. You can skip this and pick one later in Me." | S04 |
| "@tolu is taken. Pick one of these, or try another." · "Checking {handle}…" · "Connect to the internet to check your handle." · "That's how people will see you on Plix." (after "{handle} is yours.") · "Edit your Tag" · "Your handle. People find you by it." | S06 |
| "Getting the scanner ready" · "This happens once, the first time you scan." | S20 first-run download |
| "Scan with your camera" · "This phone uses Plix's own scanner, so it needs the camera. Only while you scan." · "Import instead" | S20 camera ask (fallback scanner) |
| "The camera is off for Plix" · "Import a PDF instead. Nothing was lost. You can turn the camera on in Settings." · "Open Settings" | S20 camera denied |
| "Scanning isn't available on this phone" · "Import a PDF instead." | S20 no scanner |
| "This PDF has 412 pages. A document holds up to 300." | S22 |
| "MTH 101 notes has 298 of 300 pages. Save these as a new document." · "Save as a new document" · suggested title "{title}, part 2" | S21 |
| "You can't publish the same file twice." · "You can publish again tomorrow." · "Publishing is paused until {date}." (the reason next to a disabled Publish) · "Publishing…" | S40 |
| "Someone already shared this." · "The same file is already in Explore." · "View it" | S40 duplicate |
| "A similar title is already in Explore" · ""{title}" by {handle}. If it's the same notes, view it instead. If not, publish." | S40 near-duplicate |
| "You've reached today's publishing limit." · "Try again tomorrow. Your document is safe here." | S40 limit |
| "You can still scan, save and download." · "See why" | S40 suspended |
| "Check for phone numbers, matric numbers and grades before you publish." | S40 personal-info note |
| "Textbooks always go to review first." | S40 textbook |
| "Publishes when you're back online." | S40 offline helper |
| "Sent for review" · "Usually within 24 h. We'll tell you when it's live." · "Waiting to publish" · "It goes live on its own when you're back online." · "Needs a fix" · "Removed" | S41 |
| "Waiting to publish. It goes live when you're back online." · action "See" | S12 after an offline publish |

## Slice 2: Library and Explore in depth

| Copy | Where |
|---|---|
| "+{N} more" | S42 picked chips |
| "Open a document, then choose Move to folder in its menu." | S11 empty body |
| "{N} documents · {size}" / "No documents yet" | S11 header line |
| "You already have a {name} folder. Try another name." | S10-folder, S11-dialogs |
| "The {N} documents inside go back to Library. None of them are deleted." / "This folder is empty." | S11 delete |
| "Folder deleted. Its {N} documents are in Library." | S10 snackbar |
| "This deletes all {N} pages from this phone and your backup. This can't be undone." | S12 delete |
| "Made private. It's out of Explore." | S12 snackbar |
| "Helps you find it when you search your Library." | S12 subject helper |
| "Only the {N} pages you just added move. Nothing else changes." / "Moved {N} pages to {doc}" | S12-move |
| "Tap pages to select them. Hold one to move it." / "Nothing selected" / "{N} selected" / "Deleted {N} pages" | S13 |
| "Saved on this phone" | S14 guest |
| "Phone storage" / "{N} downloads use {size}" / "Almost full" / "Delete downloads you don't need to free up space." / "Download deleted" | S15 |
| "Requests ({N})" · meta "{handle} and {N} others want to send you files" | S16 Requests row |
| "Private copy" / "Public resource" / "In your Library" / "Save to my Library" / "Saving needs a connection." / "Saved to your Library" | S16 |
| "People send files to a Tag. You get yours the first time you publish or send." | S16 guest |
| "Friends send to your Tag, {handle}." | S16 empty |
| "Get told when someone sends you a file" + "Nothing else. No reminders." | S16 second-chance ask (inline prompt) |
| "New senders wait here. Nothing opens until you accept." / "No requests right now." / "When someone new sends you a file, it waits here until you say yes." | S17 |
| "Answering needs a connection." / "Accepted. It's in Shared with me." / "Declined" / "Blocked {handle}" | S17 |
| "Search didn't load." | S31 error |
| "Downloads need a connection." / "Saved. Find it in Library." / "Ready offline · {size}" / "Downloading" | S32 |
| "Go to page" / "1 to {N}" / "Becomes your own document. Add pages, organise it, publish it." / "In your Library · Open" | S33 |
| "Send report" / "Reporting needs a connection." / "Report {handle}" / "They won't know who reported them." / sender reasons "Spam or scam · Unsafe or offensive · Something else" | S34 |
| "Recent" / "That's the most for one send: 10 people." | S42 |
| "Unsent. They won't see it." | S43 |

## Slice 3: Leaderboard, Me, settings, celebrations, web

| Copy | Where |
|---|---|
| "How points work" · "See all time" · "Loading more" · "Offline · showing the list from {time}" · "You · #{rank} · {n} pts" | S50 |
| "Share your notes to join the thank-you wall." · "Go to Library" | S50 guest and unranked |
| "The leaderboard didn't load." / "This profile didn't load." / "Your publications didn't load." + "Check your connection, then try again." | S50, S61, S60 errors |
| "You earn a point when 5 people open something you shared." · the 3 steps · the 5 fair-play rules (e.g. "Each person counts once", "Copies don't earn points", "Making it private keeps the point") | S51 |
| "Why something needs a fix or is removed" · Needs a fix: "Details are missing or wrong", "Pages are hard to read" · Removed: "Copyright, or it's being sold", "Personal information", "Unsafe or offensive", "Duplicate or spam" · "A removed resource loses its point." | S51 reasons |
| "You earned the Blep icon." · "Use it" | T3 v=blep |
| "Share a card" · "Your Tag and the number, nothing else." · "Story 9:16" · "Post 4:5" | T3/T4 share sheet |
| "Publishes when you're back online." · "Usually within 24 h." · "Add the course code, then publish again." · "See why" · "Private" · "Out of Explore. The people it helped still count." · "Hidden until we review the reports." · "Make private" · "It's private now. The people it helped still count." + Undo · "Sign in with Google" | S60 |
| "Your launcher may take a moment to show the new icon." · "Earned icons" / "Icons members earn" · "Plix never sends reminders." · "App icon changed to {icon}" | S62 |
| "Earn the {icon} icon" + the per-total lines ("Earn this icon by publishing {n} resources.", "…helping {n} students.", "…sending {n} files.", "…scanning {n} pages.") · "Members earn icons. Sign in to start counting." | S62-icon earn |
| "Type DELETE in capital letters." · "Deleting needs a connection." · "We couldn't delete your account. Nothing has changed. Try again." | S63 |
| "Free. No account needed to download." · "Plenty of other notes are free on Plix. No account needed." | W01 |
| The W02 lede, field helpers and errors, "2 fields need a fix", "Request received." + "We'll review it within 48 hours and reply to the email you gave.", "Back to Plix". The good-faith declaration is a **draft, waiting on legal review**. | W02 |
| The W03 lede · "Sign-in didn't finish. Nothing has changed. Try again." · "Private files are cleared within 24 h." | W03 |
| "We can't find that page." + "Check the link, or find notes from students in the Plix app." (draft) | 404 |

Strings used verbatim from the deck (no change needed): S11, S14, S15 and S16 empty lines; S31 no results; S32 removed, download failed and ready offline; S34 title, reasons, note and thanks; S42 title, search, note, private, public, not accepting, no match, limit and offline; S43 sent and can't unsend; S17 incoming, actions and reassurance; S05 report reason; "Be first this month."; "You never need an account to explore or download."; "Your notes helped people when it mattered."; "This resource is no longer available."; the launcher note and the S63 lines.

Slice 0 (S10, S12, S30) copy is listed in `UI_Screens/HANDOFF.md` § New copy and isn't repeated here.

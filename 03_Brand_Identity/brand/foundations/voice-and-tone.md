# Plix voice and tone guide

**Asset 13.09 · v1 · 2026-11-03 · Status: draft for Mikky's review**
Sources: `research/04-brand-platform.md` (approved: personality, celebration philosophy, glossary, taglines), PRD §1 and §13a (v0.4), `Feature_Specifications.md` (S01–S63), `UX_Flow_Audit.md`.

**Who uses this.** Designers: lengths and tone per moment. Developers: the copy deck is the string source; IDs match screen IDs. Marketers: sections 2 (store and marketing), 5 and 6, and the share-card lines.

**Facts rule.** Plix is pre-launch. Every number in a sample line (5 students, 142, 2.1 MB, 18 pages, 100 students, "@tolu", "@ade", "MTH 101") is an **example**. The numbers that are product rules are real: 5 distinct openers per point, up to 10 recipients, 140-character notes, 50 MB import limit, review "usually within 24 h". Replace every example with real app data in the build. Never publish an example as a fact.

---

## 1. Voice in one paragraph, and the four traits

**Plix talks like a sharp, generous friend who is one year ahead of you and proud when you do well.** It says what a thing is, what it costs (nothing), and what to do next, in as few words as it can. It stays quiet while you work and gets loud only when you have earned it.

| Trait | We sound | We never sound | Example (yes) | Example (no) |
|---|---|---|---|---|
| **Useful** | Direct. Size, page count, next step. | Chatty, clever for its own sake, speech-making. | "2.1 MB · 18 pages. Download?" | "Ready to dive into some amazing notes?" |
| **Sharp** | Precise, confident, says it once. Short sentences. | Smug, techy, slangy, shouting. | "Add pages, not files." | "Supercharge your study workflow!" |
| **Generous** | Free all the way down. Assumes good intent. Gives before it asks. | Teasing, gating, hinting at a catch. | "Free to explore. Free to download. No account." | "Sign up to see more." |
| **Proud of you** | Names the person and what they did, and means it. | Nagging, guilting, a mascot stealing the moment. | "Your MTH 101 notes just helped 5 students 🎉" | "You haven't scanned in a while!" |

**Balance.** Useful and Sharp run the everyday product. Generous sets the rules (what is free, what is private). Proud of you speaks only when a person has earned it. That is where the voice spends its boldness.

---

## 2. Tone dial by moment

Voice stays the same. Tone turns up or down. Volume: 1 = whisper, 5 = the one loud voice.

| Moment | Tone | Vol. | How it works | Example |
|---|---|---|---|---|
| **Everyday UI** | Calm, short, factual | 1 | Labels and values, not sentences. No exclamation marks. No thanks or sorry on routine actions. | "Add pages" · "18 pages · 2.1 MB" |
| **Errors and offline** | Useful, never blaming | 2 | Say what happened, say what is safe, say what to do. Never "you did something wrong". Never a raw code. Always a way out ([Retry], [Try another]). | "Your phone is full. Free up space and try again. Nothing was lost." |
| **Empty states** | Inviting | 2 | Say what will live here, then offer the one action that fills it. No guilt, no "nothing to see". | "Scan your first class." |
| **Sign-in** | Honest about why | 2 | Give the specific reason for this action, say what others will see, remind them that exploring never needs an account. | "Sign in to publish. Your notes go live under your Tag." |
| **Publishing and moderation** | Fair, clear | 2 | Plain rules, plain reasons, a next step. Never accuse. Say who decided (we) and how to fix it. | "Needs a fix: add the course code, then publish again." |
| **Celebration** | The one loud voice | 3–5 | Names the person and the real achievement. Four tiers (below). One emoji at most, only from tier 3. | "You're in this month's top 10. Thank you, @ade." |
| **Requests and Send** | Safe, respectful | 2 | Say who, say what, say it is their call. Decline is silent for the sender. Never pressure a recipient. | "@tolu wants to send you a file" |
| **Notifications** | Only what concerns the user. Never guilt. | 2 | A push exists because something happened to the user's work or inbox. Never because the user was away. | "@tolu sent you a file" |
| **Store and marketing** | Confident, a little campus energy allowed | 3 | Global English. Real course codes and handles. Campus warmth from real people, not slang. No inflated claims. | "One notebook. Everyone's notes." |

### Celebration tiers (volume scales with the achievement)

| Tier | Trigger | Treatment | Voice | Example |
|---|---|---|---|---|
| **1 · Micro** | Pages added, scan saved | Highlight the new pages for 1.5 s, light haptic, snackbar. No confetti. No emoji. | Calm, factual | "Added 4 pages to MTH 101 notes" |
| **2 · Small** | Resource published (live or in review) | Confident confirmation, optional share. No emoji. | Warm, brief | "It's live. Share it." |
| **3 · Big** | A resource earns its point (5 distinct people opened it) | Full in-app moment, a push the user can switch off, a share card. One emoji (🎉). | Proud, specific | "Your MTH 101 notes just helped 5 students 🎉" |
| **4 · Huge** | Top 10 this month (later, Spotlight) | Loudest treatment the brand has. 9:16 share card first. One emoji. | Proud, personal, thankful | "You're in this month's top 10. Thank you, @ade." |

Celebration rules: name the Tag and the thing done; use real numbers only; never block the next action; one tap to dismiss; respect Android "Remove animations" and haptics settings; sharing is an offer, never automatic. A fresher finding what they need gets reliability ("Saved. It's ready offline."), not confetti.

---

## 3. Writing rules

| Rule | Detail |
|---|---|
| **Sentence case** | Everywhere: buttons, titles, tabs, headlines. No ALL CAPS in UI or marketing. The one exception is the confirmation word the user types on S63 (DELETE). Course codes appear as the uploader typed them. |
| **Verbs on buttons** | Start with the action: Scan, Import, Add pages, Publish, Send, Save, Download, Accept. No "OK", "Yes", "Submit", "Click here". |
| **Button length** | 2 words maximum. Longer actions go in the title or helper text, not on the button. ("Add pages", "Continue with Google" is the one system-style exception.) |
| **Title length** | Screen and sheet titles 4 words or fewer where possible. Sheet titles name the action ("Send to a handle"). |
| **Snackbar** | 60 characters maximum, one line, no full stop unless there are two sentences. At most two actions, each one word or `Move…`. Actions come after a middle dot. |
| **Push title** | 40 characters maximum, including the emoji. Body 80 characters maximum, says the detail (title, size). Put the person or the thing first. |
| **Error message** | Three parts at most: what happened, what is safe, what to do. Under 20 words. Never a raw code, never "Oops", never "Something went wrong" if we know more. |
| **Numbers** | Digits always ("5 students", "4 pages"). Size then pages: `2.1 MB · 18 pages`, joined by a middle dot with spaces. One decimal for MB. Ranks as `#142`, points as `7 pts` (tabular figures in UI). Times as the device shows them (`Tue 9:00`). Review window: "Usually within 24 h". |
| **Plurals** | Always handle 1 and many: "1 page", "4 pages", "1 student". The developer uses ICU plural strings. |
| **Handles** | Always with the @ and in the user's case: `@tolu`. Never a real name. Never "user". Use the possessive "@tolu's Tag". |
| **Course codes** | Show as typed ("MTH 101"). Search normalises (spaces and hyphens ignored). |
| **Emoji** | **One per message at most. Only in celebration (tier 3 and 4) and Tag moments** (the emoji avatar, the pinned "You" row). Never in errors, warnings, sign-in, legal, moderation, push for a request, or store text. The celebration emoji is 🎉. |
| **Punctuation** | Full stops on sentences, none on labels and buttons. No exclamation marks in the product, not even in celebration: it earns its energy from the words and the motion. Use a real ellipsis `…` only for "opens more" (`Move…`). Middle dot `·` to separate facts. No em dashes in copy. |
| **Person** | Second person ("your notes"). "We" only for legal, safety, moderation and team messages. |
| **Plain language** | Reading age about 12. Short words. "Make private", not "unpublish". "Phone", not "device" (where it is true). "Sign in with Google", never "authenticate". |
| **Accessibility** | Every icon-only button has a screen-reader label that says the action ("Add pages", "Remove from Saved"). Snackbars and errors are announced (live region). Do not use colour or emoji alone to carry meaning: "7 pts 🎉" must read as "7 points" to a screen reader, so set the emoji as decorative. Links say where they go ("How points work"), never "here". Tap-target labels survive 1.3x font scale. |
| **Localisation-friendly** | No idioms or puns that will not translate ("nail it", "crush", "ace"). No text baked into images. No string joined from fragments: give translators whole sentences with `{placeholders}`. Allow 30% expansion: buttons wrap or truncate gracefully, no fixed-width labels. Dates and numbers use locale formatting. Keep one idea per string. |
| **Words that carry the product** | Use the glossary exactly: Tag, Document, Resource, Add pages, Library, Explore, Requests, Publish, Send, Share. One meaning per word (section 5). |

---

## 4. Copy deck

Strings are English, sentence case, ready to paste. `{ }` marks a variable. `·` separates actions in a snackbar. **Notes** give the rule or the state. Example data is marked (ex.).

### 4.1 Onboarding and Tag (S02–S06)

| ID | String | Notes |
|---|---|---|
| S02 title | What are you studying? | Search field below plus field chips |
| S02 hint | Pick up to 3. We'll show matching notes first. | Helper under the search |
| S02 skip | Skip | Every question has Skip. Never hide it |
| S03 title | What are you looking for? | Q2 |
| S03 chips | Past questions · Lecture notes · Textbooks · Study materials | Chips, multi-select |
| S04 title | Which university? | Q3. Optional, global |
| S04 search | Search your university | Placeholder |
| S04 no match | Not listed | Option at the end of results. Goes to the A04 queue |
| S04 helper | You can change this any time in Me. | Reassurance, shown under the list |
| S30 finish card | Finish your picks to see better matches. | Explore card when onboarding was skipped. Button: "Continue" |
| S06 title | Create your Tag | The brand's biggest identity moment, so keep it light |
| S06 body | Your Tag is how people see you: a handle, an emoji and a colour. Never your real name. | Shown once above the form |
| S06 handle label | Handle | Field label. The @ is a fixed prefix |
| S06 available | @tolu is yours. | Live check passed (ex. handle). No emoji |
| S06 taken | @tolu is taken. Try @tolu_b or @tolu2. | Always offer alternatives |
| S06 done | Done | Button |

### 4.2 Sign-in sheet reasons (S05)

| ID | String | Notes |
|---|---|---|
| S05 publish | Sign in to publish. Your notes go live under your Tag. | Reason line changes by trigger |
| S05 backup | Sign in to back up. Your documents stay private. | Wi-Fi-only by default |
| S05 report | Sign in to report. It helps keep Plix fair. | |
| S05 send | Sign in to send. People see your Tag, not your name. | |
| S05 button | Continue with Google | The only sign-in method |
| S05 reassure | You never need an account to explore or download. | Small text under the button, always |
| S05 dismiss | Not now | Text button. The user returns to where they were |
| S05 failed | Sign-in didn't finish. Try again. | Inline, sheet stays open. No blame |

### 4.3 Scan, save and add pages (S20–S22, S12)

| ID | String | Notes |
|---|---|---|
| S21 add to | Add to {MTH 101 notes} | Preselected radio, most recent document (ex.) |
| S21 new | New document | Radio. Title suggestion below it |
| S21 quality | Standard · Text mode | Text mode helper: "Smaller, high-contrast pages." |
| S21 save | Save | Button |
| S12 snackbar | Added 4 pages to MTH 101 notes · Undo · Move… | 45 chars with the example. Tier 1. Replaces "Remove" (audit L2) |
| S12 divider | Tue 9:00 | Quiet session divider. Shows the notebook growing |
| S12 add | Add pages | Menu: Scan · Import. Never "Stack" in the UI |
| S21 storage full | Your phone is full. Free up space and try again. Nothing was lost. | Error. No button besides Retry |
| S20 no scanner | Scanning isn't available on this phone. Import a PDF instead. | Play services missing. Button: "Import" |
| S22 too big | That file is over 50 MB. Try a smaller one. | 50 MB is the real import limit |
| S22 password | This PDF is password-protected. Remove the password and try again. | Audit L5 |
| S22 corrupt | We can't open that file. Try another. | Unsupported or damaged |

### 4.4 Empty states

| ID | String | Notes |
|---|---|---|
| S10 empty | Scan your first class. Each subject stays one document. | Buttons: Scan · Import PDF |
| S11 empty | Move documents here. | Empty folder |
| S14 empty | Save resources from Explore. | Saved tab |
| S15 empty | Downloads you make show up here, ready offline. | Downloads tab |
| S16 empty | Files your friends send you land here. | Shared with me |
| S31 no results | Nobody has shared this yet. Be the first. | Buttons: Scan · Import. Replaces "Upload" |
| S50 guest | Share your notes to join the thank-you wall. | Leaderboard for guests. Button: "Share notes" |
| S50 empty month | Be first this month. | No qualifying resources yet |
| S60 publications | Nothing published yet. Share what helped you. | Me › My publications |
| S61 empty | Nothing published yet. | Public profile with no live resources |
| S14 removed | No longer available | Saved row after a takedown or removal (audit L7) |

### 4.5 Offline

| ID | String | Notes |
|---|---|---|
| Banner | Offline: your documents and downloads still work. | Thin banner. Spec wording. Never red |
| Search off | Connect to the internet to search Explore. | Disabled-state reason, shown inline |
| Send off | Sending needs a connection. | Send stays disabled offline |
| Publish queued | Queued. Publishes when you're back online. | Snackbar, 42 chars |
| Waiting | Waiting to publish | Me › My publications. Spec says "Waiting to upload"; see open question 5 |
| Saved offline | Saved. It's ready offline. | After a download. Reliability, not confetti |

### 4.6 Errors

| ID | String | Notes |
|---|---|---|
| Generic | We couldn't do that. Try again. | Only when we truly don't know. Button: Retry |
| Publish failed | Couldn't publish. We'll try again when your connection improves. | Item queues, retries automatically |
| Download failed | Download stopped at {40%}. Retry? | Partial progress is kept (ex. number) |
| Duplicate | Someone already shared this. View it. | Link to the existing resource. Not an accusation |
| Required field | Add a course code so people can find this. | Inline under the field. Say why |
| Rate limit | You've reached today's publishing limit. Try again tomorrow. | Number not stated until the limit is set |
| Send limit | You've reached today's sending limit. Try again tomorrow. | Same pattern |
| Handle not found | No one with that handle | S42 no match |
| Removed link | This resource is no longer available. | S32 and W01 for hidden or removed items |

### 4.7 Publish and statuses (S40–S41)

| ID | String | Notes |
|---|---|---|
| S40 title | Publish to community | Matches the glossary |
| S40 checkbox | I made this, or I have the right to share it. | The single confirmation tick. Legal to review wording |
| S40 helper | Publishing shares a snapshot. Later changes stay private. | Snapshot rule (FR-PUB-06) |
| S40 reversible | You can make it private again any time. | One tap, per FR-PUB-01 |
| S40 button | Publish | Disabled until the tick |
| S41 points | You earn a point when 5 people open it. | Same line on S41 and S51 |
| Status in review | In review. Usually within 24 h. | Badge and detail |
| Status live | It's live. Share it. | Tier 2. Button: Share |
| Status needs a fix | Needs a fix: add the course code, then publish again. | The reason is always specific. Button: Fix |
| Status removed | Removed. It didn't meet our rules. See why. | "See why" opens the reason. Never "violated" |
| Moderation reject | Not approved: this looks like a duplicate of {title}. | Rejection reason, always plain and specific |

### 4.8 Report (S34)

| ID | String | Notes |
|---|---|---|
| S34 title | Report this resource | |
| S34 reasons | Wrong or misleading · Copyright, or it's being sold · Unsafe or offensive · Duplicate or spam · Something else | Radio list. "If it's sold, it can't be shared here" |
| S34 sender reasons | Spam or scam · Unsafe or offensive · Something else | Report a sender, from S17 |
| S34 note | Add a note (optional) | |
| S34 thanks | Thanks. We'll take a look. | Don't promise an outcome or a timeline |

### 4.9 Send and Requests (S42, S43, S16, S17)

| ID | String | Notes |
|---|---|---|
| S42 title | Send to a handle | |
| S42 search | Search for a handle | Placeholder. Up to 10 chips |
| S42 note | Add a note · 140 characters | Placeholder with a counter |
| S42 private | Private copy, not published | Label for a private document |
| S42 public | Public resource | Label for a published resource |
| S42 not accepting | @tolu isn't accepting files | Calm. No reason given, no workaround |
| S43 snackbar | Sent to @tolu and 2 others · Unsend | 36 chars (ex.) |
| S43 cannot unsend | @tolu already opened this, so it can't be unsent. | Audit F9 |
| S16 row | Requests (2) | Count in brackets (ex.) |
| S17 incoming | @tolu wants to send you a file | Shows first-page preview and size |
| S17 actions | Accept · Decline | Block and Report in the overflow menu |
| S17 reassure | They won't know if you decline. | Helper line under the actions |

### 4.10 Celebration tiers

| ID | String | Notes |
|---|---|---|
| Tier 1 | Added 4 pages to MTH 101 notes | Snackbar (ex.) |
| Tier 2 | It's live. Share it. | After publish |
| Tier 3 headline | Your MTH 101 notes just helped 5 students 🎉 | In-app moment (ex. title). 5 = distinct openers, real data |
| Tier 3 body | 5 people opened them. That's a point. | Explains the point where it was earned |
| Tier 3 share | Share | Button on the share card. Never automatic |
| Tier 4 headline | You're in this month's top 10. Thank you, @ade. | In-app moment (ex. handle) |
| Tier 4 body | Your notes helped people when it mattered. | Only true when the number is true. Real figures below it |

### 4.11 Leaderboard (S50–S51)

| ID | String | Notes |
|---|---|---|
| Nav label | Leaderboard | Nav keeps this word for clarity |
| S50 title | Top contributors | Screen heading. Never "winners" |
| S50 toggle | This month · All time | Segmented control |
| S50 pinned row | You · #142 · 7 pts 🎉 | Pinned "You" row (ex. numbers). Encouraging, never "−3 places" |
| S50 row | Thank you, @ade | Every row says thanks, not just a number |
| S50 link | How points work | Opens S51 |
| S51 intro | You earn a point when 5 people open something you shared. | Plain rules first, anti-gaming after |

### 4.12 App icon picker (S62)

| ID | String | Notes |
|---|---|---|
| S62 title | App icon | |
| S62 current | Current | Tick label on the active icon |
| S62 earn | Earn this icon by helping 100 students. | "Earn", never "unlock". Threshold is an example |
| S62 progress | 62 of 100 students | Progress under a not-yet-earned icon (ex.) |
| S62 earned | Earned | State on an earned icon |
| S62 launcher | Your launcher may take a moment to show the new icon. | Android launcher note |

### 4.13 Notification permission and pushes

| ID | String | Notes |
|---|---|---|
| Permission title | Get told when someone sends you a file or your notes help people | Pre-permission sheet, asked right after S06 Tag creation (decided, H2 / AC-NOT-01). Second chance: the first time Shared with me opens. Never at cold start |
| Permission buttons | Allow · Not now | |
| Permission reassure | Nothing else. No reminders. | Under the buttons. Say it, then keep to it |
| Push: send | @tolu sent you a file | Title 21 chars. Body: "MTH 101 past questions · 2.1 MB" |
| Push: request | @tolu wants to send you a file | Title 30 chars. Body: "Accept or decline in Requests." |
| Push: helped | Your MTH 101 notes helped 5 students 🎉 | Title 38 chars. Body: "5 people opened them. That's a point." User can switch off |
| Push: live | Your MTH 101 notes are live | Title 27 chars. Body: "Share the link with your class." |
| Push: fix | One fix needed on MTH 101 notes | Title 31 chars. Body: "Add the course code, then publish again." |
| Push: top 10 | You're in this month's top 10 | Title 29 chars. Body: "Thank you, @ade." |
| Never pushed | (none) | No "you haven't scanned", no "@x passed you", no rank drops, no countdowns, no "don't lose" |

### 4.14 Account deletion (S63, W03)

| ID | String | Notes |
|---|---|---|
| S63 title | Delete account | |
| S63 body | This removes your Tag and your private documents from Plix. This can't be undone. | Say what is lost |
| S63 choice | What should happen to your public resources? | Radio |
| S63 options | Remove them · Keep them as "Deleted user" | |
| S63 confirm | Type DELETE to confirm | Only ALL CAPS in the product |
| S63 button | Delete account | Destructive style |
| S63 done | Your account is deleted. | Calm. No goodbye guilt |

### 4.15 Store and marketing

| ID | String | Notes |
|---|---|---|
| Play title | Plix: Scan, Stack, Share Notes | Locked. The comma form lives only in the store title |
| Play short | Scan notes into one PDF, add pages every class, find free past questions. | 73 chars (limit 80). Keeps "past questions" for search |
| Play full 1 | Nobody starts from nothing. Plix is a free app for students: scan your notes into one document and keep adding pages as the term goes on. | First line of the full description |
| Play full 2 | Explore notes and past questions shared by students at any university. No account needed to browse or download, and every file shows its size first. | Second line |
| Play full 3 | Share what helped you. When five people open something you published, Plix celebrates you, by name. | Third line. No paywalls, no ads on study materials |
| Hero line | One notebook. Everyone's notes. | The one thing |
| Tagline | Scan. Stack. Share. | Always all three words, with full stops |
| Poster headline | Your notes, one PDF. | 05.01 semester poster P2 (and its post and story). Says the benefit in four words; the comma joins the two halves. Approved by Mikky 2026-11-04 |
| Semester hook | Week 1. | 05.01 P2 card. Time-bound: use only in the first weeks of a semester, always with the one line of how under it ("Start one PDF per course. Add pages after every class."). Approved by Mikky 2026-11-04 |
| Flyer thought 1 | Found last year's past questions. | 05.02 flyer F1, a speech sticker beside a real student's face (the student's own win, said in first-person past tense). No exclamation mark. Approved by Mikky 2026-11-05 |
| Flyer thought 2 | One PDF. Every class. | 05.02 flyer F1, the Butter speech sticker. Two fragments, full stops, the Sharp trait. Approved by Mikky 2026-11-05 |
| WhatsApp text | MTH 101 past questions · 2.1 MB · 18 pages. Shared by @tolu on Plix. | W01 preview and share text (ex.) |

### 4.16 Share-card lines

| ID | String | Notes |
|---|---|---|
| Card 1 | Your MTH 101 notes just helped 5 students 🎉 | Tier 3, 9:16. Tag is the hero |
| Card 2 | Thank you, @ade. Top contributors this month. | Tier 4 and Spotlight |
| Card 3 | Shared by @tolu on Plix | Attribution on every resource card |
| Card 4 | Somebody already shared it. Free, no account. | Resource and fresher card |
| Card 5 | My notes helped 5 students. Share what helped you. | First person, the user's own card, with a link |
| Card 6 | #3 on campus | Rank card headline (04.01 V1/V2/V3), sentence case, never ALL CAPS. `#N` is the real campus rank. Sits with "Helped N students" and the campus and month. Approved by Mikky 2026-11-04 |

---

## 5. Words we use and never use

Source: glossary and never-use list in `04-brand-platform.md` §10, plus PRD §13a.

### Words we use

| Word | Use it for | Say it like |
|---|---|---|
| Tag | Public identity: handle, emoji, colour | "Create your Tag" |
| Document | A PDF in your Library | "Open the document" |
| Resource | A published item in Explore | "MTH 101 past questions" |
| Add pages | Append scans or imports to a document | "Add pages" (UI) |
| Library | Your own space: Documents, Shared with me, Saved, Downloads | "Save to my Library" |
| Explore | The community collection, no account needed | "Find it in Explore" |
| Publish | Make a snapshot public under your Tag | "Publish to community" |
| Send | Deliver privately to up to 10 handles | "Send to @handle" |
| Share | Send something out of Plix (link, share sheet) | "Share link" |
| Requests | First-time senders waiting for Accept, Decline or Block | "Requests (2)" |
| Earned | How icons and points are gained | "Earn this icon" |
| Top contributors | The leaderboard's heading and voice | "Top contributors this month" |
| Helped N students | Distinct people who opened your live resources | "Helped 5 students" |
| Import | Bring a file into Plix | "Import PDF" |
| Stack (marketing only) | Brand verb in the tagline | "Scan. Stack. Share." |

### Words we never use

| Never | Why | Say instead |
|---|---|---|
| unlock, locked, padlock | Paywall vocabulary | earn, free, open |
| premium, pro, upgrade, free trial | There is no paid tier | (nothing; it is all free) |
| streak, daily goal, "don't lose" | Breaks "useful when needed" | celebrate what was given |
| AI, smart, magic, auto-generated | Locked rule | name the function ("auto-crop") |
| marketplace, buy, sell, price | Nothing is bought or sold | library, free |
| upload (in UI) | Ambiguous | Import, or Publish |
| post, followers, likes | Social-network framing | publish, "helped N students" |
| level up | "Level" means 100-level | rank, top 10 |
| leaked (past questions) | Suggests cheating | past questions |
| users, content | Cold and generic | students, notes, resources |
| winners, losers, "fell behind", "−3 places" | Loss framing | top contributors, thank you |
| Undo (as the identity name) | Clashes with the Undo action | Tag |
| "Stack" as a UI label or a noun for a document | Brand verb only | Add pages, document |
| "community library" for Explore | Library is yours | Explore |
| Naija slang, flag clichés | Global brand | real people, real course codes |
| Oops, whoops, uh-oh | Cute errors | say what happened |

---

## 6. Do and don't pairs

| # | Do | Don't | Why |
|---|---|---|---|
| 1 | Add pages | Stack it | Stack is a brand word, not a button |
| 2 | Added 4 pages to MTH 101 notes · Undo · Move… | Success! Your pages have been successfully added! | Short, factual, Tier 1 stays quiet |
| 3 | Your phone is full. Free up space and try again. Nothing was lost. | Error 507: storage exceeded | No codes, say what is safe |
| 4 | Sign in to publish. Your notes go live under your Tag. | Sign up to get started! | Give the real reason for this action |
| 5 | Free to explore. Free to download. No account. | Join now to unlock all resources | We never gate, tease or "unlock" |
| 6 | Your MTH 101 notes just helped 5 students 🎉 | Congrats! You hit a new milestone! | Name the person's thing and the real number |
| 7 | You're in this month's top 10. Thank you, @ade. | You moved up 3 places! Keep climbing! | Thank, don't pressure |
| 8 | @tolu sent you a file | Hey! Haven't scanned in a while? Come back! | Push only for what concerns the user |
| 9 | @tolu isn't accepting files | @tolu blocked you | Calm, no reason exposed, no blame |
| 10 | Needs a fix: add the course code, then publish again. | Your submission was rejected for violating guidelines | Fair, specific, a next step |
| 11 | Nobody has shared this yet. Be the first. | No results found | Invite, don't dead-end |
| 12 | Import PDF | Upload file | Upload is ambiguous |
| 13 | Earn this icon by helping 100 students. | Unlock this icon with 100 downloads | Earn, and count students, not downloads |
| 14 | 2.1 MB · 18 pages | Large file (approx. 2 megabytes, around 18 pgs) | Real numbers, one format |
| 15 | Get told when someone sends you a file or your notes help people | Enable notifications to stay on track! | Say exactly what will be sent |
| 16 | Top contributors | Winners and rankings | Celebrate people, not a contest |
| 17 | Scan notes into one PDF, add pages every class | AI-powered smart scanner for next-gen learners | Say what it does; none of the banned words |

---

## 7. Open questions for Mikky

| # | Question | Recommendation |
|---|---|---|
| 1 | **Exclamation marks in campus posters.** None in the app. Allow one in a poster headline? | Allow on posters only, never in the app. |
| 2 | **Publish checkbox wording** ("I made this, or I have the right to share it."). It is a legal statement. Who signs it off? | Get a lawyer's read before Play review. Keep it to one sentence. |
| 4 | **"Thank you" voice at tier 4.** Should the leaderboard copy ever include a number of students helped, or only points? | Lead with "helped N students" and show points as the second line. |
| 5 | **"Waiting to upload".** The spec uses it, and "upload" is banned in the UI. Change to "Waiting to publish"? | Change it (done in this deck). Update the spec. |
| 6 | **Tone of tier 4 without a "!".** Is a no-exclamation rule too strict for the Huge tier? | Keep it. Energy comes from the words and the motion. |
| 7 | **Icon thresholds** ("helps 100 students") are examples. Who sets the real milestones and the icon list? | Mikky, with the P1 rewards-rules decision. |
| 8 | **Campus slang.** Locked as "not in the product". Do you want a tested set of local lines for posters only, written by students? | Yes, as a later test, outside this guide. |
| 9 | **Moderation reasons.** Do we publish the exact list of reasons for "Removed" and "Needs a fix" on the rules page? | Yes. A short list on S51-style page, linked from "See why". |
| 10 | **Cap on pushes.** Suggest at most one push per hour per user, batch the rest. OK to add to the notification spec? | Yes. |

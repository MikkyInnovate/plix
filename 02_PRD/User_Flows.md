# Plix: User Flows

**v0.6 · 2026-11-05** (v0.4 added F9; v0.6 updates F2, F4, F5, F8, F9 and adds the v0.6 parts of F13 and F19). Screen IDs are in `Feature_Specifications.md` and `../05_Design_System/App_Architecture.md`. FR IDs are in `Product_Requirements.md`. F10–F21 are drawn in full in the Flow lab (`flows/index.html`); the sections below for F13 and F19 only add what v0.6 decided.

## F1. A fresher's first open (no sign-up)
```
S01 Splash
 └─ S02 Q1 "What are you studying?" (pick 1–3, search)           FR-ONB-02   [Skip]
     └─ S03 Q2 "What are you looking for?" (types, multi-select)   FR-ONB-03   [Skip]
         └─ S04 Q3 "Which university?" (optional)                  FR-ONB-04   [Skip]
             └─ S30 Explore (Fresher shelf + For you), no account     FR-EXP-01
                  └─ S32 Resource → [Download 2.1 MB] → S33 Viewer      FR-EXP-05
```
**Edge cases**
- Arrived from a share link: skip the questions and open S32. The questions are offered later as a card in Explore.
- Offline on first open: Explore shows "Connect to explore". Scanning still works.

## F2. 9 a.m. scan, then 10 a.m. append (the notebook loop)
```
9:00  (+ Scan) → S20 ML Kit scanner → S21 Save sheet
        ○ Add to existing document   ◉ New document "MTH 101 notes"  · folder ▾ · subject ▾
        [Save] → saved on the device → S12 Document (12 pages)            FR-DOC-01/02/06
10:00 (+ Scan) → S20 → S21
        ◉ Add to "MTH 101 notes" (12 pages)  ← most recent, preselected   FR-DOC-03
        [Save] → S12 scrolls to pages 13–16, highlighted
              → T1 "Added 4 pages to MTH 101 notes · Undo · Move…"                 FR-DOC-02/07
Alt:  Library → S12 → [Add pages] → Scan | Import PDF/images → appended
```
Works the same for an **imported** PDF (FR-DOC-03).
**Edge cases**
- Guests: everything is saved on the device. After the 3rd document, a gentle card offers "Back up with Google". It never blocks.
- App killed mid-save: either all the new pages are saved or none are (NFR Reliability).
- **v0.6, no ML Kit scanner** (no Play services, or under 1.7 GB RAM): S20 opens the fallback scanner → camera ask (the only CAMERA ask) → allowed: scan as normal · denied: "Import a PDF instead" → S22. No scanner at all: "Scanning isn't available on this phone. Import a PDF instead."   FR-DOC-01
- **v0.6, import checks** (S22): over 50 MB, password-protected or corrupt → a kind error, nothing saved.   FR-DOC-04

## F3. Find and download
```
S30 Explore ─ search "mth101" → S31 Results (filters: type · subject · university · level · year)   FR-EXP-02/03
  └─ S32 Detail (3-page preview, size, handle) ─┬─ [Download] → offline in Library › Downloads  FR-EXP-05
                                                ├─ [Save] → Library › Saved                    FR-EXP-06
                                                ├─ [Share] → F6
                                                └─ tap @handle → S61 Public profile            FR-EXP-07
```
**No results:** "Nobody has shared this yet. Be the first", with [Scan] and [Import]. Empty states invite people to contribute.

## F4. Publish (sign-in happens here)
```
S12 Document → [Publish to community]                                     FR-PUB-01
 └─ guest? → S05 "Sign in to publish" → Google sign-in → S06 Create your Tag
            (handle suggested, editable · curated emoji + colour · no photo)   FR-ONB-06/07
            → SYS-perm notification ask (Allow · Not now)                 FR-NOT-01
 └─ S40 Publish sheet
      type ▾ (Past questions · Lecture notes · Study materials · Textbook · Other)
      title · subject* · course code (* for past questions) · university (* for past questions) · level · year
      Textbook → licence ▾ + source link                                   FR-PUB-02/03/04
      ☐ I have the right to share this. It isn't something that's sold.    FR-PUB-05
      [Publish]
 └─ snapshot PDF + thumbnail → upload → hash check                         FR-PUB-06/07
      ├─ duplicate → "Already in the library" → link
      ├─ new member (fewer than 3 approved) or Textbook → In review → A01    FR-MOD-01
      └─ trusted → Live
 └─ S41 + T2 (tier 2): "It's live. Share it." | "In review. Usually within 24 h."   FR-PUB-08
      └─ first publish ever → the Peek icon moment (ICON) replaces T2            FR-PRF-06
 └─ offline → "Queued. Publishes when you're back online." → Me: "Waiting to publish"
```

## F5. Earning a leaderboard point
```
Resource Live ─► opened by distinct people (member id or install id) ─► 5th distinct opener
   └─ checks: not a duplicate · passed review (or auto-live with no upheld report for 7 days) · more than 2 pages
        └─ points_ledger +1 → leaderboard view refreshes (≤15 min) → S50 Leaderboard, S60 Me "#142"   FR-LDB-02/03
             └─ T3 (tier 3) "Your MTH 101 notes just helped 5 students 🎉" + push (can be switched off)   FR-LDB-07
                  └─ helped total reaches 5 → the Blep icon folds into the same moment (added line + [Use it])   FR-PRF-06
Leaderboard refresh → This month rank is 10 or better, first time this month
   └─ T4 (tier 4) full screen "You're in this month's top 10. Thank you, @ade." + push   FR-LDB-07
        (at most once a month · nothing is ever sent when someone leaves the top 10)
Upheld report or moderation removal → ledger −1 (audited)                                    FR-MOD-06
Publisher makes it private → no ledger row (the point stays)                                 FR-LDB-03
Prize time (outside the app) → admin audit of the top ranks in A03 → winners announced on the Rewards page (P1)  FR-LDB-06
```

## F6. Share link
```
S32 [Share] → share sheet (WhatsApp first) → recipient taps the link
   ├─ Plix installed → App Link → S32                                  FR-SHR-03
   └─ not installed → W01 web preview → [Get it on Google Play] → install → S32 (referrer)   FR-SHR-02/03
```

## F7. Report and takedown
```
S32 ⋯ Report (members) → S34 reason → 3 distinct reports → auto-hidden → A02     FR-MOD-02/03
Rights holder → W02 form → A02 → hidden within 48 h                            FR-MOD-05
Upheld → resource removed, its points reversed, trust revoked; 3 upheld → publishing suspended   FR-MOD-06
```

## F8. Delete account
```
Me → Settings → Delete account → public resources: remove | keep as "Deleted user" → type DELETE
   → "Your account is deleted." → Explore as a guest (v0.6)                    FR-ONB-09
Web link W03 (Play requirement) → Google sign-in → same outcome
```

## F9. Send to a handle
```
S12 Document or S32 Resource → [Send to @handle]          (guest → sign in first)    FR-SND-01
 └─ S42 Send sheet: type "to" → @tolu (avatar, university) → + up to 10 → note → [Send]
      private doc → snapshot copy (never public) | public resource → reference     FR-SND-02/03
 └─ S43 toast "Sent · [Unsend]"
Recipient @tolu
 ├─ has accepted sender before → Shared with me (S16) + push "@ade sent you MTH 101 notes"   FR-SND-04/06
 ├─ first-time sender → Requests (S17) + push "@ade wants to send you a file"
 │    └─ [Accept] → moves to S16, sender becomes accepted · [Decline] · [Block] (future sends fail quietly)
 └─ setting "No one" → the sender sees "@tolu isn't accepting files"                          FR-SND-07
S16 → [Save to my Library] → becomes @tolu's own document (can add pages, publish)        FR-SND-05
S17 ⋯ Report @ade → A02 › People (grouped by handle, the reported send attached)          FR-SND-07, FR-MOD-04
   └─ admin: [Dismiss] | [Uphold] → @ade's sending is paused until an admin restores it   (PM default)
Guest opens Library › Shared with me → empty state: files are sent to a Tag. No sign-in wall, no Requests row   (PM default)
```

## F13 (v0.6 part). Make private
The full publish-outcomes flow is F13 in the Flow lab. v0.6 sets where Make private lives and what it does (PM default, PRD §15 #14).
```
S12 ⋯ [Make private]  or  S60 › My publications › row [Make private]      FR-PUB-01
 └─ resource.status = private → gone from Explore, search and W01 at once
      ├─ points already earned stay (no ledger row)                          FR-LDB-03
      ├─ earned totals stay                                                  FR-PRF-06
      ├─ others' Saved rows and sent references → "No longer available"     FR-EXP-06, FR-SND-03
      ├─ snapshot copies already sent stay with their recipients             FR-SND-02
      └─ downloaded copies stay on people's phones
Later: S12 → [Publish to community] with the same file → the same resource returns (same ID and link), no new point   FR-PUB-07
```

## F19 (v0.6 part). Earned app icons
The full Me and settings flow is F19 in the Flow lab. v0.6 adds the moment and the counting rules.
```
Server event raises a running total (published · helped · sent · pages)      FR-PRF-06
 └─ total crosses a Ship Six threshold → icon earned (never taken back)
      └─ ICON moment (tier 3): "You earned the {icon} icon 🎉" + "{reason}. It's in Settings › App icon."
           ├─ [Use it] → S62 with the icon selected → launcher note (S62-icon) → icon switched
           └─ [Not now] → dismissed, the icon stays earned
      └─ push "You earned the {icon} icon" (switch in S62 › Notifications, max 1 push an hour)   FR-NOT-02/03/04
Overlaps: Peek replaces T2 · Blep folds into T3 · otherwise the higher tier wins, the icon is an added line
S62 › App icon → a not-yet-earned tile → "Earn this icon by helping 100 students." · "62 of 100 students"
Guest → S62 shows the default icon and the six as earn tiles. Pages scanned as a guest count once they sign in   (PM default)
```

## F21 (v0.8, P1). Pass it on
```
Sender: S12 or S32 → Pass it on → permissions if first time → QR code (S72)  FR-PAS-01/02
Receiver: Plix scanner → reads the code → preview → Accept or Decline        FR-PAS-03
 └─ Accept → progress with Cancel → private document in Library
 └─ failed → nothing saved → "That didn't finish. Try again."                FR-PAS-05
```

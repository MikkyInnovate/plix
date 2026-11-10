# Plix celebration tiers (P4d)

**v0.1.1 · 2026-11-04 · Design System Agent · waiting on Mikky's approval** (v0.1.1: the Ship Six earned icons, the earned-icon moment, tier-2 toast art)
Tokens: `tokens.json` → `component.celebration`, `semantic.motion`, `semantic.haptic`. Flutter: `PlixCelebrations.micro/small/big/huge` and `plixHaptic()`. Sources: brand platform §9, voice-and-tone §2 and §4.10, PRD FR-LDB-07 and FR-PRF-06, UI_Interaction_Guidelines (signature moments), 05b `inventory.md` (art ids). Live demo: the design-system sheet, section 09.

**The rule:** celebrate the person, scale the moment to the achievement, never guilt. Quiet everywhere else so these moments have room. The Tag is the hero; the Plix mark stays small or absent.

## Rules for every tier
1. **Never in the way.** Input stays live during every animation. One tap dismisses. Nothing auto-shares.
2. **Real numbers only.** Every `{n}`, `{course}`, `{handle}` comes from the points ledger or app data. The examples here ("MTH 101", "5 students", "@ade") are examples.
3. **Remove animations** (Android) → each tier shows its final frame with a 150 ms cross-fade, the tier-1 highlight becomes a static 1.5 s tint, stickers don't settle. Haptics still follow the system haptics setting, independently.
4. **Haptics are light only.** No heavy impacts, no vibration patterns, nothing on errors.
5. **Emoji:** none in tiers 1 and 2. Exactly one 🎉 in tiers 3 and 4, marked decorative for TalkBack ("7 pts 🎉" reads "7 points").
6. **No exclamation marks**, no "Congrats", no "unlock", no streak or loss words.
7. **Only the Tag and the stickers overshoot** (`motion.sticker-settle`). UI chrome never bounces.

## The four tiers

| | **1 · Micro** | **2 · Small** | **3 · Big** | **4 · Huge** |
|---|---|---|---|---|
| **Trigger** | Pages added, scan saved | Resource published (live or in review) | A resource earns its point: 5 distinct people opened it | Top 10 this month (later: Spotlight) |
| **Where** | S12, over the document | S41 state card + celebration toast | In-app moment over the current screen, push (switch-off-able) | Full-screen moment, push (switch-off-able) |
| **Surface** | `snackbar` (inverse surface) + the new pages tinted `highlight-new` | `celebration-toast` (Orchid 500, the only orchid toast) and the S41 card | `moment` card, radius 22 (the sticker backing), on `surface-container-low` with scrim | Full screen on `background`, art on `sticker-backing` |
| **Motion** | Scroll to the new pages; tint `highlight-new` for 1500 ms, fade 300 ms `standard`. Snackbar in 200 ms `emphasized-decelerate`, out 150 ms `emphasized-accelerate` | First-page thumbnail flies into the S41 card (`container`, 500 ms). The Tag sticks on (`sticker-settle`, 600 ms) | Moment in with `sheet-enter` (400 ms). Stickers settle one after another, 60 ms stagger, all done by 1200 ms | Moment in with `sheet-enter`. The Tag lands with `sticker-settle` and one wobble −8° → −11° → −8°; fan settles behind it. Done by 1600 ms |
| **Haptic** | `light` when the pages land (`page-added`) | `light` when the Tag sticks (`published`) | `light` when the Tag lands (`celebration-land`) | `light-double`: Tag lands, then 120 ms later (`celebration-huge`) |
| **Copy** (voice-and-tone 4.10) | "Added 4 pages to MTH 101 notes · Undo · Move…" | "It's live. Share it." / "In review. Usually within 24 h." | "Your MTH 101 notes just helped 5 students 🎉" + "5 people opened them. That's a point." | "You're in this month's top 10. Thank you, @ade." + "Your notes helped people when it mattered." |
| **Type** | `bodyMedium` | `titleSmall` (toast) | `headlineMedium` | `displaySmall` |
| **Illustration** (05b inventory) | **#56 `t1-pages-added`**, micro 32 dp, in the snackbar | **#39 `s41-live`**: micro 40 dp in the toast, spot 200 dp on S41 (PM, 2026-11-04). Offline: **#80 `toast-queued`** | **#57 `t3-helped`**, hero 280 dp. Share cards #58/#59 | **#60 `t4-top10`**, hero 312 dp. Share cards #61/#62 |
| **Share** | none | Offer ("Share") | Offer: 9:16 + 4:5 card | 9:16 card first |
| **Dismiss** | Auto after 6 s (it has actions), or swipe | Auto after 6 s, or tap | One tap anywhere, or back | One tap, or back |
| **Push** | no | "Your MTH 101 notes are live" (switch-off-able) | "Your MTH 101 notes helped 5 students 🎉" | "You're in this month's top 10" |
| **Never** | Confetti, emoji, sound | Emoji, auto-share | More than one emoji, a mascot, the brand mark taking the frame | Rank numbers below 10 shown as loss, "keep climbing" |

Flutter: `PlixCelebrations.big.haptic` → `plixHaptic(...)`; `art` names the 05b file (`t3-helped.svg` / `t3-helped-dark.svg`). The four tier Lotties (#56, #39, #57, #60) come from 05b batch 3 and use these timings.

### Quiet wins (not tiers)
Reliability, not confetti (brand platform §9.3). Use the plain snackbar, or the celebration toast only where art exists:
- "Saved. It's ready offline." → **#79 `toast-ready-offline`**
- "Sent to @tolu and 2 others · Unsend" → **#81 `toast-sent`**
- "Queued. Publishes when you're back online." → **#80 `toast-queued`**
No haptic.

## Earned app icons (FR-PRF-06 v0.5, "Ship Six")

**Decided by Mikky, 2026-11-04.** This replaces the v0.1.0 proposal (25 and 100 students helped). The art is in `05b_Illustration/app-icons/` (`index.html`, `src/kept.json`; ignore its gloss rungs, which were dropped). The default icon is always the logo. Six earned "Tag face" icons ship at launch:

| Icon (finish) | Art file | Running total | Earned when |
|---|---|---|---|
| **Peek** (Tag) | `v3-tag/svg/01-peek-*` | Resources published | 1 |
| **Blep** (Tag) | `v3-tag/svg/02-blep-*` | Students helped (distinct openers) | 5 |
| **Wink** (Flat) | `v1-flat/svg/03-wink-*` | Files sent to handles | 5 |
| **Dog-ear** (Tag) | `v3-tag/svg/04-dogear-*` | Resources published | 10 |
| **Chill** (Tag) | `v3-tag/svg/05-chill-*` | Pages scanned | 100 |
| **Aww** (Tag) | `v3-tag/svg/06-aww-*` | Students helped | 100 |

Every alternate icon is **flat**: Tag or Flat finish, no gradients and no gloss (Mikky, 2026-11-04). Later updates may add rungs to the same four totals, still flat. The numbers come from `kept.json` and should be tuned against real totals after launch.

**Counter rules (audit M18):**
- Every total is a **running total that never goes down**. Making a resource private, deleting it, unsending, or a month ending never lowers it.
- An earned icon is **never taken back** and never shown as a lock. On S62, a not-yet-earned icon shows "Earn this icon by helping 100 students." with progress "62 of 100 students" (voice-and-tone §4.12).
- Never tied to streaks, time, downloads, rank or opening the app. Never sold.
- "Students helped" is the lifetime distinct-openers number shown on Me. It is separate from leaderboard **points**: FR-LDB-03 removes a resource's point, but not the people it already helped. *Mikky to confirm.*
- **A03 gaming:** count openers only after the FR-LDB-04 farm check, so an icon is never granted on fraudulent opens and never has to be revoked. *Mikky to confirm.*
- "Files sent" counts distinct send actions to accepted or requested handles. An unsent or declined send still counts, because the total never goes down. Sends are capped at 30 a day (FR-SND-08), which also limits farming.

### The earned-icon moment (draft copy for the copy deck)
It's a **tier 3 (big)** moment: `moment` card, `sheet-enter`, `light` haptic as the icon lands with `sticker-settle`. The art is the earned icon's composite SVG at hero size (160 dp inside the 280 dp art slot), not #57.

| Slot | Copy | Note |
|---|---|---|
| Headline (`headlineMedium`) | **You earned the {icon} icon 🎉** | The one emoji. TalkBack reads "You earned the Blep icon" |
| Body (`bodyLarge`) | **{reason}. It's in Settings › App icon.** | One reason line, filled from the table below |
| Primary button | **Use it** | Opens S62 with this icon selected. S62 shows the launcher note |
| Text button | **Not now** | Dismisses. The icon stays earned |
| Push (switch-off-able) | **You earned the {icon} icon** | No emoji in the push title |

| Icon | {reason} |
|---|---|
| Peek | Your first resource is live |
| Blep | You've helped 5 students |
| Wink | You've sent 5 files |
| Dog-ear | You've published 10 resources |
| Chill | You've scanned 100 pages |
| Aww | You've helped 100 students |

Voice checks: sentence case, no exclamation marks, never "unlock" or "locked", it counts people rather than downloads, and there's one emoji.

**When two moments land together:** one moment at a time, and never back to back.
- **Peek** is earned by the first publish, which is a tier 2 event. The icon moment **replaces** the tier-2 toast; the S41 card still says "It's live. Share it."
- **Blep** often lands when the first resource earns its point (tier 3). Show **one** moment: the tier-3 headline and body, then an added line "You earned the Blep icon." and the **Use it** button. Use the #57 art.
- **Any other overlap** (for example with tier 4): the higher tier wins and the icon gets the added line and button. Two icons at once: name both ("You earned the Peek and Dog-ear icons").

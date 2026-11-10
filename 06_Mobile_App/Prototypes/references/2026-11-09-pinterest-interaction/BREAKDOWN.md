# Pinterest pin breakdown (2026-11-09)

**Status: BLOCKED. The motion was not watched.** This file records what could be seen and stops there. Nothing below describes observed movement.

| | |
|---|---|
| Pin | https://www.pinterest.com/pin/1100145015255582944/ |
| Page title | "inspiration!!" |
| Creator | unverified (no creator shown to a signed-out visitor) |
| Original source link | unverified (none shown) |
| Contact sheet | `contact-sheet.png`, internal reference only, not for publishing |

## How the watch went

- **Desktop, 1280 wide, signed out:** the pin URL loads a "Welcome to Pinterest" login dialog over an empty page. The dialog has no close button. The page held 0 `video` elements and 0 images at the time of checking.
- **iPhone emulation, signed out:** the pin URL redirected to `pinterest.com/ideas/` with the message "We can't find that idea! Try searching for one just like it." The pin was not shown.
- **Not tried, on purpose:** logging in, or deleting or hiding the login dialog through the page code. The brief says to stop and report at a login wall.
- **What was reachable:** the preview image the pin page publishes in its metadata (`og:image`, 720x1280), viewed in the browser and screenshotted. It is panel C on the contact sheet.
- **Is it motion at all? Unverified.** The 720x1280 portrait size and the phone-mockup framing fit a screen-recording video, but a still image could look the same. Mikky calls it an interaction, so it probably moves, but this watch can't confirm that.
- **Metadata mismatch:** the page's `og:url` points to a different pin, `https://it.pinterest.com/pin/679339925084934747/`, with the title "Inspiration!! | Sfondo per galaxy, Finanza, Lavoro". The two pins may be saves of the same media, but that is unverified, so the still might not be the exact media in Mikky's pin.

## 1. What it is

From the still only: a phone mockup of a dark finance app, with a balance screen on top and a white "Transactions" sheet over its lower half. What the interaction does is unknown, because no motion could be seen.

## 2. The sequence

**Not observed.** Trigger, what moves, order and overlaps are all unknown.

What the still does show, as a layout at one instant:

- A dark full-bleed top area: avatar, bell, "Total balance $7,854.43", Send and Request pills.
- A stack of three colour-edged cards (yellow, teal, blue) peeking in from the right edge, cropped by the screen.
- A translucent "Spending $1,385" panel with a small cluster of overlapping app icons and a "+2" counter.
- A white sheet with large top corners, a grab handle, the title "Transactions", and rows for merchants and amounts.
- A floating dark pill nav with three icons and a white active lens on the middle one. List rows blur and fade out underneath it.

These elements *suggest* where motion might live, and only as guesses to test against the real video:

- The grab handle suggests the sheet may drag up and down.
- The cropped card stack suggests the cards may slide or fan in from the edge.
- The icon cluster suggests it may expand or merge.
- The pill nav suggests the lens may travel between tabs.

## 3. Timing, easing, spring feel

**Not observed, so no estimates are given.** One still contains no timing information, and any number written here would be invented.

## 4. What makes it feel good

**Can't be judged for the motion.** The feel of an interaction lives in its timing and overlaps, which weren't seen. Three static details do stand out, for composition only:

1. **Hard contrast between the two zones.** The near-black top against the pure white sheet makes the sheet read as a physical object on top of the screen.
2. **Something cropped at the edge.** The card stack cut off at the right edge implies there's more off-screen.
3. **Content dissolving under the floating nav.** The blur and fade under the pill keep the bar legible without a hard edge.

## 5. How it could apply in Plix

Anything about motion here waits on seeing the video. These notes cover the static composition and the rules a rebuild would have to meet.

**Rules any rebuild has to meet (DS skill, `.claude/skills/plix-design-system/SKILL.md`):**

- A sheet moves on `sheet-enter` 400 emphasized-decelerate and `sheet-exit` 200, with tone plus a 32% scrim.
- Springs are tokenised for the nav only. A sprung sheet or card needs a token request first.
- `sticker-settle` (600 with overshoot) is for Tag and stickers only.
- No entrance animations on content.
- Remove animations means a 150 ms linear cross-fade.

**Fit with the visual rules:**

| What the still shows | Plix verdict |
|---|---|
| Dark full-bleed hero screen | Conflicts. The Plix app UI is pure white and neutral greys. Don't carry this over as a screen style. |
| Three saturated card colours, multicolour status dots | Conflicts with Orchid in small amounts. |
| White sheet over content, with a handle | Fits. Plix already uses `.px-sheet` with a handle. |
| Floating pill nav with a lens | Plix already has its locked Liquid Glass nav. Don't change it because of this reference. |
| Rows blurring under the floating bar | Worth a look against the Plix nav, which has its own glass treatment. A small detail. |

**Screens the composition could suit, if the video confirms a sheet or card-stack interaction:**

- **S21 Save sheet**, **S42 Send sheet**, **S05 Sign-in sheet**, for a sheet rising over existing content.
- **S10 Library** or **S12 Document**, if the card stack turns out to be the idea. A stack of page thumbnails is a natural Plix version.

**Where it wouldn't suit, regardless of what it does:** S20 Scanner (system UI that Plix doesn't draw), and anything on Leaderboard that would read as gamey.

**Against today's pick** (tap, chosen card goes near-black with the dark spreading from the sticker with a small pop, next onboarding page rises from below as a card):

- **Possible kinship, visible in the still:** near-black meeting white, with a white card sitting over a dark area. If Mikky's reference is really about a card rising over darkness, it may support the same idea and could inform how the rising page lands.
- **Possible conflict, can't be assessed yet:** if the pin's motion is drag-driven and today's pick is tap-driven, the two are different models, and the first onboarding pages shouldn't mix them. Whether that applies depends on the video.
- **Token check on today's pick, independent of this pin:** the small pop on the sticker can use `sticker-settle` because it's a sticker moment. The rising page has `sheet-enter` available, and if it should spring it needs a token request.

## 6. Recommendation

Don't choose a screen or build from this yet: have Mikky screen-record the pin from his logged-in Pinterest and drop the file in this folder, so the motion can be broken down frame by frame and sections 2 to 6 finished.

## Still needed

- The real motion (a screen recording from Mikky's account is the simplest route).
- Creator and original source. If the pin links out when logged in, record it here and credit it.
- One question for Mikky: which part of this pin is "the interaction", the sheet, the card stack, the icon cluster or the nav?

---

## Update 2026-11-09 (PM): watched in Mikky's signed-in Chrome

The block above is resolved: the pin is a video and plays when signed in. Sampled by seeking at about 1.5 s intervals (plus 4 close frames around 12 s), so **the order below is observed but no fine timing, easing or overlap was measured**. The uploader shows as "Design.tiwari" (low-res read, unverified, and the uploader may not be the creator). Duration not read; the end frame holds from about 14 s.

Sequence, with a touch dot showing taps:
1. Dark home: total balance, Send and Request, spending, a white Transactions sheet below, a colour card edge peeking at the right.
2. Cards: yellow, teal and blue cards stacked and fanning out on a dark page (about 1.5 to 3 s).
3. Back to home, then Recipients: a grid of round faces with a white list sheet below.
4. White Send page: amount built on a keypad with live maths ($143 × 2 → $286); the phone mock-up itself tilts here for presentation.
5. "Swipe right to confirm" fades in under the amount (about 12 s).
6. Full-screen green success: tick, $286, sent (from about 14 s).

Which of these is "the interaction" is Mikky's to say. Nothing built yet.

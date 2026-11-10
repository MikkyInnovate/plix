# n050 · Library filter

Round 2 (Mikky: "combine A and C"). Page now loads on **D, Fit capsule**; order D, A, C; B dropped. Picks POST `library-filter: D · Fit capsule`.

D: one light capsule, every option has its icon. The chosen option always shows icon and full name on the white thumb. The others get their names while real measured width lasts (priority Bookmarks, Downloads, Documents, Shared, since Shared's count speaks for it), then fold to icons. Result at standard text: 360 is icons only, 402 and 440 have one extra name; at larger text 360 and 402 are icons only, 440 has one extra name. No truncation in any of the 24 width/text/position combinations (no option stuck between name and icon, no name clipped). The Shared count sits on the icon when folded, beside the word when named.
Drag: press the thumb and it follows the finger or mouse, widening or narrowing over each option; on release it snaps to the nearest option with the finger's speed. Grabbing it mid-spring works. Layout under the thumb is frozen during the drag so nothing moves under the finger, and the filter changes on release. A tap still works. Vertical swipes still scroll the page (`touch-action: pan-y`).
Edge fade and pan appear only when even icons don't fit (seen at 260 wide with larger text); never at 360, 402, 440.
Checked: 360/402/440 standard and larger, all four positions; 5 quick taps 90 ms apart settle on the last with no jump (largest per-frame move 22 px); real mouse drag (thumb stayed on the cursor, snapped on release, grab mid-flight); emulated finger drag; Remove animations; 0 console errors; Pick stubbed.
Still open from round 1: not felt on a real phone, light theme only; the DS 2-3 option cap, nav-only springs and the near-black count need a decision if D ships. Nav, Scan, search, sort and content taps do nothing on this page.

---

Round 1 notes below (A and C unchanged; B has been removed from the page).

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n050-library-filter/index.html (`index.*` is the review shell; the phone loads `screen.html?v=a|b|c&tab=0-3&big=0|1`). Nothing is live, no live file was touched. Picks POST to `/api/feedback` as `library-filter: <A|B|C> · <name>`. Loads on A each time.

| | Idea | At 360 / 402 / 440 | Shared count |
|---|---|---|---|
| A Icon capsule (top pick) | One capsule; only the chosen option shows its name, the rest are icons. The capsule resizes as you switch | Fits at every width and at larger text, nothing scrolls | On the Shared icon when not chosen, beside the word when chosen |
| B Ink words | Four words, no capsule; the chosen word goes ink, a short black bar glides under it | All four show at 360–440. At larger text it scrolls with an edge fade | Beside the word |
| C Sliding capsule | One capsule with all four names; drags sideways, edges fade where more is waiting | Scrolls at 360 and 402, fits at 440. Padding eases so the next name always peeks, never a sliver | Beside the word |

## Motion
- One spring loop, same maths as nav.js. Thumb and bar are two edge springs (tapped side leads: `nav-lens-lead`, `nav-lens-trail`). Content moves 24 dp on `nav-scan-fall`; old content fades faster than new arrives.
- Everything retargets from its current position and velocity. Thumb, bar and A's options are transform and clip-path only, so nothing reflows. A's hit areas follow the clip.
- Remove animations: one 150 ms cross-fade (View Transition).

## Checked (Chromium headless, 360 / 402 / 440, standard and larger text, every tab)
- No clipped or cramped labels, no horizontal page overflow, 0 console errors.
- Five taps 90 ms apart in each version: ends on the last tap, no jump. Largest per-frame move 28 px (the thumb travelling, at the fastest point).
- Arrow keys, Home/End, mouse drag on C, Remove animations, Pick (fetch stubbed, nothing sent).

## Needs a decision if one ships
- DS caps `.px-seg` at 3 options and says springs are nav-only. All three go past that.
- A and B/C use a near-black count (`inverse-surface`), not the Orchid count the DS tabs have.
- Tokens only; `lint.mjs` clean on CSS and HTML (it doesn't scan JS).

## Not done
- Not felt on a real phone. Touch drag on C is native scrolling and wasn't run with a finger.
- Light theme only.
- The Shared count stays after opening Shared here, so he can see its place in both states. In the app it should clear.
- Nav, Scan, search, sort and content taps do nothing on this page; only the filter works.
- Orchid on the storage bar, "New" and "Save to my Library" is the live content, left as it is.

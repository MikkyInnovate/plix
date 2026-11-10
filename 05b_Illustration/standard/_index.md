# The illustration standard (05b baseline)

**Set by Mikky on 2026-11-04:** "this is the standard we are looking for. Use it as the baseline." Every 05b piece and the squirrel itself are judged against these three images. We take their **craft**; we don't take their **look**.

## The references (credits are honest; nothing here is ours)
| File | What it is | Source | Creator |
|---|---|---|---|
| `01-pin-508977195390794812.jpg` | Flat geometric orange squirrel, huge round tail, holding an acorn | pinterest.com/pin/508977195390794812 (pinner "L_ K", "Uploaded by user") | **Not verified** |
| `02-pin-924434261028350436.jpg` | Duo, Duolingo's owl, paws at mouth | pinterest.com/pin/924434261028350436 (pinner "jiwoo") | **Duolingo's character and IP.** Artist not verified |
| `03-pin-950189221403534976.png` | Green Duolingo-style dog, waving. Titled "Duolingo köpek. ROAW language learning" | pinterest.com/pin/950189221403534976 (pinner "Arzu") | **Not verified.** Duolingo-derived |
| `07-pin-441352832256333449.jpg` | Six dimensional object icons (open box, cash stack, heart with a house, check coin, books, sign) with grain-stipple shading and hard cast shadows. **The rendering bar for objects** (added 2026-11-04) | pinterest.com/pin/441352832256333449 (pinner "alienzv"; titled "House icon, Icon pack, Google illustration design, Ui illustration") | **Not verified** |
| `08-pin-782289397824732033.jpg` | 3D finance icon set (coins, cash, wallet, safe, piggy bank): glossy soft-3D objects, one object per tile | pinterest.com/pin/782289397824732033 (titled "Finance 3D Icon Assets", via Behance) | **Not verified.** Sent by Mikky 2026-11-04 as inspiration |
| `09-pin-256775616246833551.jpg` | Green and black punchy object icons (lock, laptop, paper plane, megaphone) with burst accents | pinterest.com/pin/256775616246833551 (titled "Business Icon Illustrations: Green and Black Icons Collection") | **Not verified.** Inspiration |
| `10-pin-637189047324760157.jpg` | Cute character app icons ("Lil guy"): a creature face made from the icon shape, soft gloss, bold flat colour | pinterest.com/pin/637189047324760157 (from Dribbble, "App icon design, Cute mascot, Lil guy") | **Not verified.** Mikky: "cook this… three versions". The bar for the **alternate app icons** |
| `11-pin-635711303679470113.jpg` | Fizz icons: black and yellow editorial object pictograms for a student debit card (stamp, hourglass, scissors cutting a card, welcome stairs) | pinterest.com/pin/635711303679470113 (titled "Fizz Icons - Alberto Miranda") | Alberto Miranda, **per the pin title, not verified.** Mikky: "just inspo for the guy cooking illustration" |
| `04-ours-ink-line-now.jpg` | Our squirrel as it stands (route 02 Ink line, the full set paused mid-round) | ours | Plix |

These are for study only. Never trace them, sample them or ship them.

## What the bar actually is (measurable, so we can beat it)
1. **Head-first proportions.** The head is about 40–50% of the character's height, and the limbs are short and soft. Ours: about 30%.
2. **Eyes do the acting.** The eyes are big (about a third of the face's width each), with one or two white highlights, and the pupil position and lid shape carry the emotion. Ours: small dots, so every expression looks about the same.
3. **No black outline.** Form comes from flat fills plus one hard-edged shadow shape and one light shape per mass. There are no gradients and no glows (the brand also bans those).
4. **Built from a few big geometric shapes.** Circles and capsules, consistent curves, and a silhouette that reads filled black at 48 px.
5. **A line of action in every pose.** The body leans, twists or squashes, never the same torso with a new arm. Ours: 10 poses share one body.
6. **One clear read per image.** One emotion, one prop, one action, readable in under a second.
7. **Finish.** Clean joins, no stray points, consistent corner radii, and the same light direction (top-left) everywhere.

## How we beat it (what the references don't do)
- **A brand object with meaning.** The squirrel hands people their **Tag sticker**. Every celebration has the person's Tag as the hero, with the squirrel about a third of its size.
- **It works at 24 dp.** A small-size version is built in, and every piece is checked filled black at 48 and 24.
- **Light and dark mode, colour-blind safe, with reduced-motion stills.** None of the references show this.
- **Motion with follow-through.** The tail overlaps and settles, and the ears lag. Lottie loops are at most 80 KB.
- **Kind, never guilt.** The opposite of the reference brand's nagging persona: no streak shame and no sad-face pressure.

## What we never take from them
- Anything that reads as Duolingo: **green**, an **owl or bird**, Duo's rounded-square eye whites that touch, feather tufts, a guilt-trip personality, streak flames. These are brand-platform bans.
- Copying ref 01's specific squirrel. Ours keeps its own signature: the S-curl tail, cheek pouches, cream belly, and orange only on the squirrel.

## How to check a piece (the gate)
Run `node tools/sheet.mjs <svgDir> out.jpg --cell 240`, then repeat at `--cell 48` and `--cell 24`. Put that sheet next to the references and answer yes or no to each of the 7 bar points. **Ship only on 7/7.**

## Object rendering bar (pin 07, added after the mascot was shelved)
We take its **craft**, not its colours (it is green-heavy; Plix stays Orchid-led):
- Dimensional three-quarter objects with a visible top face and side face, each with real thickness.
- Grain-stipple texture inside the shadow areas instead of smooth gradients. It's texture, not a glow.
- A hard, dark cast shadow on the ground, all falling the same way.
- Strong value contrast: a light face, a mid face and a near-black core shadow.
- One witty storytelling detail per object (a sock falling out of the box, a house inside the heart).

**Production note:** Flutter's `flutter_svg` does not render SVG filters, so grain made with `feTurbulence` will not show in the app. Grained art ships as WebP at 2× and 3×; Lottie loops use flat colour (or baked image layers).

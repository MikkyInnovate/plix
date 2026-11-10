# Plix illustration style: Sticker book (flat v1)

Picked by Mikky on 2026-11-04 (Decision_Log). One page. Every number comes from `routes/src/build.py`, which is the master. Reference art: `routes/svg/r1-{b1,e1,a4}.svg`, sheet `routes/r1-final.jpg`.

## The idea
Every object is a **die-cut sticker**: a flat, chunky student object with a white cut edge, a slight tilt and a flat offset shadow, stuck onto an Orchid-tint backing sheet. The person's **Tag** is itself a sticker in the scene and is the hero of every moment it appears in. The peel comes from logo B (Tag sticker), so the art and the logo speak one language.

## Construction (at the 312-wide master size)

| Part | Rule |
|---|---|
| Backing sheet | Orchid 100 `#FFE0FA`, radius 22, inset 8 from the frame. One per piece, never tilted |
| Sticker cut edge | White, **7** wide (round join) around the silhouette. Small stickers (≤ 30 across) use **4** |
| Sticker shadow | One flat copy of the silhouette in Orchid 300 `#F2A0E9`, offset **(5, 7)**, so the light comes from the top-left. Small stickers use (3, 4). Never blurred |
| Inner shading | At most one shadow shape per mass: its own colour mixed 18–35% toward Orchid 900 `#451441` (`sh()`), on the right side. Never black |
| Peel | Logo B's corner peel: a 45° fold, flap in Orchid 300. **k = 30–40** on props, **54** when the peel is the action (A4). At most one peel per piece, and only on the hero or the object being acted on |
| Tilt | The hero Tag at rest is **−8°** (logo B). Props sit between ±7° and ±38°. Nothing sits at exactly 0° except the swatch grid |
| Corners | Pages 6–10, phone 0.2 × its width, Tag 0.32 × its height, the backing 22 |
| Lines | Round caps only. Ruled lines are 2.4–4 wide, marks and doodles 3–3.6 |
| Text | Only two exceptions, both outlined from **Plix Sans ExtraBold**: the handle (`@tolu`) at 0.44 × the Tag height, and **numerals only** (rank and point stickers, e.g. 10, 1), at about 1.05 × the sticker radius. No words, and no `<text>` in any SVG |

## Palette
- **Ground:** Orchid 50/100. Shadows and flaps: Orchid 300. Accent marks (scan frame, page headings): Orchid 300–500.
- **Objects:** the ten Tag colours. Butter `#F7DD5E`, Apricot `#F6A564`, Coral `#F2786E`, Aqua `#7FE0CF`, Sky `#A6DAF8`, Iris `#9C88EE`, Sand `#D4BC94`, Teal `#155E66`, Night `#2F3A66`, Cocoa `#6B3E26`. Paper is Neutral 50 or Sky. Ink is Neutral 900 `#1A151A`.
- **The Tag colour is the brightest thing in a piece that holds a Tag.** Props around it stay paler or smaller.
- Banned: gradients, glows, sparkles, blur, grain (that's v2, not picked), outlines around shapes, any blue or violet *beside* Orchid as a second brand colour.

## Story rule
Each piece shows **one moment and one witty detail** that pays off on a second look. Examples:
- B1: the coffee ring on the page also shows up in the phone's scan.
- E1: five pages, each with the tab colour of the student it helped, fanning out of the Tag.
- A4: Butter's swatch is missing from the sheet because it's on your Tag.

No faces, hands or people. The person is always present as their Tag.

## Sizes and tiers
| Tier | Use | Width on screen | Contents |
|---|---|---|---|
| Hero | Celebration (big/huge), Tag creation, onboarding | 280–312 dp | 3–7 stickers + Tag |
| Spot | Empty states, permission asks, errors | 160–240 dp | 2–3 stickers |
| Micro | Toasts, earned icons, marks, ≤ 48 dp | 24–48 dp | **One** sticker, no backing sheet, cut edge 4, no inner lines |
| Card | Share cards, OG image, store art | exact px (below) | Hero art on a full-bleed ground, text slot left for the template |

### Card tier (added 2026-11-04, Mikky)
Cards are share and store images at exact pixels. They are hero art scaled evenly onto a full-bleed ground (no inset backing sheet), with live text added by the template, never baked into the art.

| Card | Canvas | Safe zone (keep the Tag and key art inside) | Text slot (template, live text) |
|---|---|---|---|
| Story share (tier 3/4, Spotlight) | 1080 × 1920 | 96 side margins; top 250 and bottom 340 kept clear for the app's own UI (common story guidance, unverified per app) | Top band, y 250–640 |
| Feed share, rank card, resource card | 1080 × 1350 | 72 on every side | Top band, y 72–380 |
| Open Graph (W01) | 1200 × 630 | Key art inside the left 600 × 630; some apps crop to a centred square (unverified), so the Tag sits inside x 285–915 | Right half, x 640–1128 |
| Store screenshot frame | 1080 × 1920 | Device window 600 × 1250 at x 240, y 500 (radius 60, 24 bezel): the real screen sits under a cut-out, never drawn. Stickers sit in the side margins or cross the bezel, never the screen | Top band, y 96–420 |
| Feature graphic | 1024 × 500 | Centre 924 × 400 (edges may crop) | None, or the tagline only |

- **Ground:** Orchid 100 full bleed (dark: Orchid 900). One die-cut scene, scaled evenly from the master, so the cut edge and shadow scale with it.
- **The Tag is the hero:** at least 45 % of the card's width, at −8°, with the logo-B peel. It's the brightest thing, it's inside the safe zone, and it's never cropped. On cards without a person (resource, store), the coffee-ringed page leads.
- **Budget:** the SVG master stays ≤ 30 KB. Exports are PNG/JPEG at the exact size (OG ≤ 100 KB per FR-SHR-02, story ≤ 300 KB).

Size budget: SVG ≤ 30 KB (current: 4–18 KB). Every piece must still read at 48 px (`routes/r1-final-48.jpg`).

## Dark mode (proven 2026-11-04 on all 3 pieces: `routes/r1-final-dark.jpg`)
Swap only the theme colours (`THEME_DARK` in `build.py`):

| Part | Light | Dark |
|---|---|---|
| Backing | Orchid 100 | Orchid 900 `#451441` |
| Sticker shadow | Orchid 300 | `#2A0C28` |
| Peel flap | Orchid 300 | Orchid 400 `#D879CF` |
| Cut line | Orchid 300 | Orchid 700 |
| Empty spot | Orchid 50 | Orchid 800 |

The cut edge stays white and object colours don't change. Ship each piece as `<id>.svg` and `<id>-dark.svg`.

## Do / don't
- **Do:** chunky shapes, big simple silhouettes, real student objects (pages, phone, highlighter, pencil, sticky tabs, mug rings), one hero per piece.
- **Don't:** badges, hearts or smileys as filler; dashed empty boxes; social-media icons; more than one peel; stacking more than 7 stickers; Nigerian clichés; anything that looks AI-generated.

## Flutter
Flat SVGs ship as-is for `flutter_svg`. The peel uses a `<clipPath>`: **check that it renders** in the first build spike (not yet verified), or flatten the peel to plain paths at export. Celebration and Tag-peel loops are Lottie, made from these same shapes.

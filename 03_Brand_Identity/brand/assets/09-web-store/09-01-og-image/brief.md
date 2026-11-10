# 09.01 Share-link OG image (W01): brief

**Status:** PM pick: B (Mikky can flip) · 2026-11-04 · built by the P5 digital asset builder (`brand/assets/_src/gen.mjs`).

## References (`_refs/`, hard links to `brand/inspiration/`, credited in `brand/inspiration/_index.md`)
- 09-share-cards__og-craft.jpg
- 09-share-cards__og-dicebear.jpg
- 09-share-cards__og-discord.jpg
- 09-share-cards__og-fieldnotes.jpg
- 09-share-cards__og-figma.jpg
- 09-share-cards__og-framer.jpg
- 09-share-cards__og-github.jpg
- 09-share-cards__og-gumroad.jpg
- 09-share-cards__og-linear.jpg
- 09-share-cards__og-monzo.jpg
- 09-share-cards__og-notion.jpg
- 09-share-cards__og-obsidian.jpg

What the best of them do: one idea per canvas, the person or the product as the hero, type that does one job. What Plix does differently: the Tag is the hero on every people asset, flat Orchid with no gradients, and every object is a die-cut sticker from the 05b set. Nothing is copied.

## Use
Every shared resource link in WhatsApp and X. Slots: {title} {size} {pages} {handle} {emoji} {tagColour} · 1200 × 630 JPG ≤ 300 KB (aim ≤ 100 KB)

## Variation A
Card tier: the 05b W01 scene on Orchid 100 (key art left, Tag inside the centre square), live text on the right, lockup on a white plate.

## Variation B
On white: lockup, title, size and the uploader Tag chip on the left, the W01 page-and-Tag sheet on the right.

**How they differ:** A is art-first on an Orchid ground with text right. B is text-first on white with the art right (closest to the skill test).

## Copy (voice-and-tone §4, verbatim)
Shared by @tolu on Plix

## Facts
No facts shown as claims. Title, size, pages and @tolu are examples from voice-and-tone §4.15. @tolu is the example persona; the app renders the real handle live (Phase 07).
Emoji render in Noto Color Emoji (SIL OFL 1.1), never the OS emoji font.

## Pick
**PM pick: B** (2026-11-04, PM default, reversible: Mikky can flip it). The uploader Tag is a live chip rendered per share and the lockup sits on an approved ground with no plate; A’s art bakes @tolu.
Finals for every size are in `final/` (`brand/assets/_src/finalise.mjs`).


## Round 2 (2026-11-04 · status: Round 2: waiting for Mikky’s pick)
Why: Mikky flagged the text-left/art-right layout as generic; Round 2 brings in the ID-card language. References: 16-id-team/_round2-refs/refs.md (Mikky's references; structure only, creators not verified). Used for structure only; nothing copied.

| Version | Idea | Why |
|---|---|---|
| **V1 · Hanging badge** | Orchid 500. Big white {title} and {size} · {pages} on the left. A white badge drops in on an Orchid 800 lanyard from the top edge: "Shared by", the {emoji} avatar on {tagColour}, {handle}, a {tagColour} band. L3 lockup bottom-right. | The uploader hangs in as a badge, so every shared link carries a person, not just a file. |
| **V2 · Hi, I'm {title}** | Orchid 100 with a ghost wall of "hi". A white landscape name badge: "Hi, I'm" with a star doodle, {title} in an Orchid 500 label bar, "shared by" + the Tag chip, {size} · {pages}, L1 lockup. | The document introduces itself ("Hi, I'm MTH 101 past questions"), the same joke as the ID. |
| **V3 · Type-led editorial** | Orchid 900. L3 lockup, {title} huge in white, an Orchid 300 rule, {size} · {pages} in Orchid 200, the Tag chip stuck on at −8° as a die-cut sticker; "notes" runs down the right edge as structure. | The title as a poster: biggest possible type for thumbnail size, the Tag stuck on like a sticker. |

**Recommendation: V1.** An Orchid flood stands out in a WhatsApp chat full of white previews, the title is the biggest thing, and the uploader badge sits in the centre square, so the small square thumbnail still shows a person. V3 is the strongest type but its Tag lands outside the square crop.

Slots kept: {title} {size} {pages} {handle} {emoji} {tagColour}. Title tested at 22 characters; keep it to 3 lines max in the live template. In the square WhatsApp crop (centre 630 × 630) V1 keeps the uploader badge, V2 keeps the title bar, V3 keeps the title only.

- Files: `V1.png` (1200 × 630, 1200 × 630); `V2.png` (1200 × 630, 1200 × 630); `V3.png` (1200 × 630, 1200 × 630). Templates in `variations/<version>/`, built by `brand/assets/_src/round2-16-09.mjs` (edit the generator, not the files).
- Checks: every template passes `asset.mjs check` (lint, logo file and approved ground, fonts, exact size, safe zone) and the size and budget check.
- Logo: untouched files only, never rotated or redrawn. Grounds used: L3/S2 on Orchid 900 or 500, L1/S1 on Neutral 0 (the tilted I3 badges keep the logo off the badge, on a white liner, so it stays upright).
- Flat only: the rim light is a flat Orchid 300 outline, the duotone a two-colour tone map, shadows flat offsets. No squirrel. Emoji in Noto Color Emoji via `_tools/fonts/emoji.css`.
- Type rule: Plix Sans has no condensed width, so the "condensed" display lines are ExtraBold with tight tracking (−0.05em), never a squashed font. Sentence case kept ("Ambassador", not "AMBASSADOR") per the typography rule.
- Yoruba: "Ẹ kú àbọ̀" means "welcome" (to someone arriving), not "hi, I'm", and the diacritics weren't checked by a native speaker, so I2 uses English only.
- DRAFT: QR codes encode "PLIX DRAFT QR…" text until the share-link domain is set; @plixapp is DRAFT. Round 1 (A/B) stays below, collapsed in the gallery; its finals are untouched until Mikky picks.


## Decision (2026-11-05, Mikky): V3 Type-led editorial
**Status: Done: V3 (Mikky).** V1 and V2 are not picked (collapsed in the gallery).
- **Square-crop fix:** the lockup, {title}, {size} · {pages} and the Tag now sit in one column inside the centred 630 × 630 (x 285–915). WhatsApp's square thumbnail keeps all of them. The ghost "notes" words frame the full 1200 × 630.
- **Long title:** the column flows, so a 2–3 line {title} pushes the meta and the Tag down without colliding. More than 3 lines are clamped with "…". Tested with "CHM 102 organic chemistry past questions and marking guide" (`V3-long-title.png`).
- **Finals:** `final/09-01-og-image-og@1x.jpg` (48 KB) and `@2x.jpg` (113 KB), both under the 300 KB budget and the 100 KB W01 aim at 1x. Square-crop proofs: `final/09-01-og-image-square-crop-preview.png` and `final/09-01-og-image-long-title-square-crop-preview.png`. The template is `final/template.html`, with every slot live: {title} {size} {pages} {handle} {emoji} {tagColour}.
- `_src/picks.mjs` no longer lists 09.01, so `finalise.mjs` won't overwrite this; re-export with `node _src/round2-16-09.mjs --final=09.01`.

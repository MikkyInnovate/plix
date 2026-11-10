# 09.01 Share-link OG image (W01): self-review

2026-11-04 · P5 digital asset builder, against the plix-brand-asset-builder checklist and the senior-ux-designer lens (hierarchy, focal point, legibility, touch targets). Done by the builder from the rendered previews, not by a separate reviewer.

| Check | Result |
|---|---|
| One focal point | Yes: one hero element per variation (see README "A vs B"). |
| Logo untouched, approved pair, clear space | Yes. Files from shared/brand/logo/, pairs checked by asset.mjs (ground pixel matched). Clear space checked by eye on the previews. |
| Safe zones | asset.mjs check passes on every template. |
| Contrast | From contrast-report.json (README). One computed pair is logged in TOKEN-REQUESTS. |
| ≤ 1 accent | Orchid is the only brand accent; Tag colours appear only as a Tag. |
| Copy | Shared by @tolu on Plix (voice-and-tone §4; new lines flagged in README). No exclamation marks; lint clean. |
| Numbers | No numeric claims (example data labelled). |
| Pattern | None used. |
| Budget | See README previews table. |

## Findings and fixes
- A: the 05b W01 art puts the Tag at x ≈ 150–530, partly outside the centre 630 × 630 square that WhatsApp may crop to. Flag to 05b.
- A: the lockup sits on a white plate because Orchid 100 is not an approved logo ground (PM: fine).
- Lockup height raised to 48 px everywhere so it never drops under its 120 px minimum width.


## Round 2 review (2026-11-04, senior-ux pass on the rendered previews)
- V1: the title broke "MTH / 101 past / questions"; width and size reset so it breaks after "past". V2: the "shared by" chip was too small to read at thumbnail size; scaled up. V3: the Tag sticker lands outside the 630 × 630 square crop: a known trade-off, noted in the recommendation.

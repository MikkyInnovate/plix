# Font sources

## PlixEmoji-Regular.ttf (family `PlixEmoji`)

A subset of **Noto Color Emoji**, the COLRv1 (vector) build. Used only where a Tag emoji is drawn large
(glyph 28 pt and up: Tag avatars from 48 dp, the Tag maker, Tag stickers at 1.75x and up), because Apple
Color Emoji is a bitmap font whose largest strike is ~160 px and goes soft above ~53 pt on a 3x iPhone.
Small emoji stay on the system font.

- Source: Google Fonts' repo, https://github.com/google/fonts/tree/main/ofl/notocoloremoji
  - file: https://github.com/google/fonts/raw/main/ofl/notocoloremoji/NotoColorEmoji-Regular.ttf
  - last upstream commit to the file: 142c8963e7606b510c93a644c82a4c4cdeae6ef9 (2026-09-09)
  - font version: `Version 2.055;GOOG;noto-emoji:20260909:d95d1b76f2c62771c34acbbcd7269145e8398e10`
  - upstream size 25,332,736 bytes (COLR v1 + CPAL + an SVG table), sha256 `4d82a18d8d95f60ba883ce242bbadbf84a576e987745dd7ba38d71c67cff2d73`
- Licence: SIL Open Font License 1.1, Copyright 2021 Google Inc. Full text: `OFL-NotoColorEmoji.txt` (downloaded
  from the same folder). Renamed to "PlixEmoji" as a modified (subset) version, as OFL 1.1 asks.
- Downloaded: 2026-12-01.

### Subset

- Tool: fontTools `pyftsubset`.
- Kept: the 40 emoji offered by the S06 Tag picker (`_allEmojis` in
  `07_Development/app/lib/features/auth/s06_create_tag_screen.dart`, same set as the S06 design), the 13 emoji in
  the app's mock profiles, and 🎉; plus U+200D / U+FE0E / U+FE0F (Noto maps no variation selectors in cmap; the
  shaper ignores them). 47 codepoints, 694 glyphs (COLRv1 paint layers), all GSUB features kept.
- Dropped: the SVG table (the COLR v1 + CPAL tables are what Flutter/Skia draws), hinting.
- Result: 73,000 bytes, sha256 `7275d9181fe7df1de20e46a8b2b4b68d76845ab3da9a54c16b01dc0d318ad836`.
- An emoji outside the subset falls back to the system emoji font per glyph, so a Tag made before a picker change
  still draws.

Command (from the official file above):

```sh
pyftsubset NotoColorEmoji-Regular.ttf \
  --unicodes="U+200D,U+2615,U+26BD,U+270F,U+2B50,U+FE0E,U+FE0F,U+1F30A,U+1F319,U+1F335,U+1F336,U+1F338,U+1F33B,U+1F33F,U+1F341,U+1F344,U+1F349,U+1F34A,U+1F34B,U+1F355,U+1F369,U+1F389,U+1F3A7,U+1F3A8,U+1F3AF,U+1F3B2,U+1F3B8,U+1F3BB,U+1F419,U+1F41D,U+1F422,U+1F433,U+1F438,U+1F43C,U+1F4A1,U+1F4D0,U+1F4DA,U+1F52C,U+1F5C2,U+1F680,U+1F6B2,U+1F951,U+1F96D,U+1F981,U+1F98A,U+1F992,U+1F9E9,U+1F9EA,U+1FA90" \
  --layout-features='*' --drop-tables+=SVG --no-hinting \
  --output-file=PlixEmoji-Regular.ttf
```

**When the Tag picker's emoji set changes, re-run this with the new codepoints** (the full COLRv1 font without
SVG is ~5 MB, too big to ship whole).

# Plix typography (P4b): Plix Sans

**Status:** working pick (2026-11-04). Mikky was drawn to Onest (one family) and said "go ahead" when Plix Sans was recommended. **Waiting on Mikky's confirmation; Inter is the fallback option.**
**Board:** hub → Brand → Type system (`foundations/type/index.html`, 7 sheets, PDF + fonts ZIP in `type/downloads/`).
**Tokens:** `foundations/type/type.tokens.json` (15 roles).

## The family
- **Plix Sans** = Onest (OFL 1.1, The Onest Project Authors) with **ƙ Ƙ (U+0199, U+0198) taken from Noto Sans** (OFL 1.1).
  - Why: Onest's Ƙ hook is a tiny flick. At UI sizes, "Ƙasim" reads as "Kasim". Found by a visual check, because the cmap check passes.
  - Built with fontTools as static instances: 400 Regular, 500 Medium, 600 SemiBold, 700 Bold, 800 ExtraBold.
  - Renamed to Plix Sans. Credits are in name ID 10, and both OFL texts sit in `type/fonts/`.
  - Onest's OFL declares no Reserved Font Name. Renaming is still good practice.
- **One family for everything.** No second display face: the logo and colour carry the personality.
- **Glyph check:** ẹ ọ ṣ ń ụ ị ƙ ɗ (and capitals, tones and ɓ ƴ) render in all 5 weights. Tabular figures (`tnum`) are present.
- **Rejected in the check** (missing ṣ or the dotted vowels): Bricolage, Outfit, Sora, Figtree, DM Sans, Geist, Manrope and others. See the PM log for 2026-11-04.

## Scale (sp, Material 3 names)
| Role | Size / line | Weight | Tracking | Use |
|---|---|---|---|---|
| displayLarge | 48/52 | 800 | −0.035em | Celebration numbers, poster lines |
| displayMedium | 40/44 | 800 | −0.03em | Big celebration headline |
| displaySmall | 32/36 | 800 | −0.025em | Onboarding and empty-state headline |
| headlineLarge | 28/32 | 700 | −0.02em | Screen title |
| headlineMedium | 24/28 | 700 | −0.015em | Section title |
| headlineSmall | 20/24 | 700 | −0.01em | Sheet and dialog title |
| titleLarge | 18/24 | 600 | −0.005em | Card title |
| titleMedium | 16/22 | 600 | 0 | List row title |
| titleSmall | 14/20 | 600 | 0 | Small heading, tab label |
| bodyLarge | 16/24 | 400 | 0 | Reading text |
| bodyMedium | 14/20 | 400 | 0 | Default UI text |
| bodySmall | 12/16 | 400 | +0.005em | Meta (16 pages · 3.1 MB) |
| labelLarge | 14/20 | 600 | +0.005em | Buttons |
| labelMedium | 12/16 | 600 | +0.01em | Chips, nav, Tag chip |
| labelSmall | 11/16 | 500 | +0.02em | Badges only (minimum size) |

## Rules
- Body text is never under 14 sp. 11 sp is only for badges.
- Ranks, points, page counts and file sizes always use **tabular numbers** (`FontFeature.tabularFigures()`).
- Respect the system font scale (Flutter `textScaler`). There are no fixed row heights; rows grow and text never truncates a person's name. Shown at 1.3× on sheet 5.
- Use at most 2 weights per piece of print. No all-caps paragraphs.

## Shipping
- **Flutter:** bundle the TTFs in `pubspec.yaml` as family `PlixSans` (weights 400–800), then `TextTheme(...).apply(fontFamily: 'PlixSans')`. Sample on sheet 7.
- **Web (W01–W03):** self-host the WOFF2 files with `font-family: "Plix Sans", "Noto Sans", system-ui, sans-serif`. No Google Fonts call.

## Still open
- Mikky confirms Plix Sans or switches to Inter.
- A real-device check: a budget Android phone at 12 sp, and at 2.0× scale (the Android 14 maximum).

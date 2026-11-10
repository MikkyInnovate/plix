# Plix design tokens (v0.2.0)

**Source of truth:** `03_Brand_Identity/shared/design-system/tokens.json`. This page is a summary. If the two ever disagree, tokens.json wins.
**Browse them:** the docs site at `03_Brand_Identity/shared/design-system/docs/index.html` (hub: http://localhost:10012/f/03_Brand_Identity/shared/design-system/docs/index.html). Foundations pages show every value in light and dark, with live contrast.
**Rebuild after any change:** `node build.mjs`, then `node docs/build-docs.mjs` (both in `shared/design-system/`). `build.mjs` fails if any contrast pair drops under its minimum.

Mikky approved the foundations at v0.1.2 (2026-11-04). v0.2.0 adds the component tier only. No foundation value changed.

## Three tiers
| Tier | What it holds | Example |
|---|---|---|
| `primitive` | Raw values: Orchid ramp (11 steps), hue-neutral app greys (15, v0.2.1), plum neutrals (15, brand outputs only), status, 10 Tag colours + their text colours, Plix Sans, space, radii, borders, opacities, durations, easings, haptics, icon sizes | `primitive.color.orchid.600` = #93398C |
| `semantic` | Roles, light and dark: 40 colour roles, the Material 3 ColorScheme, 15 type roles, space, radius, elevation, state layers, motion, haptics | `semantic.color.light.primary` → orchid 600 |
| `component` | Parts of the 45 components, each pointing at a semantic role | `component.tabs.selected.indicator` → `primary` |

## Foundations at a glance
| Foundation | Summary | Docs page |
|---|---|---|
| Colour | Orchid primary (600 light, 300 dark). Orchid 500 `brand` appears only on Scan, the celebration toast, share cards and the icon. App surfaces are pure white / neutral near-black with true grey containers and lines (v0.2.1); the plum neutrals stay for brand outputs. Status colours are for status only. Wallpaper dynamic colour is off. 10 Tag colours, the same in both themes | Colour |
| Type | Plix Sans (Onest + Noto Sans Ƙ/ƙ, OFL), 15 roles from displayLarge 48 to labelSmall 11. Body text is never under 14. Numbers use tabular figures. Sentence case | Typography |
| Spacing and grid | 4 dp scale (2 to 80). 16 dp screen inset, 48 dp touch target, 64 dp app bar, 80 dp nav bar, 88 dp list padding under Scan. 360/412 dp phone widths; web pages are one column up to 560 | Spacing |
| Radius | Buttons and Scan are pills (`radius.button` = full). Everything else takes the Tag corner (0.32 × height): chip 10, control 16, field and card 12, thumbnail 6, sheet and moment 22 | Radius |
| Elevation | Tone first, then one flat (2, 3) offset in `sticker-shadow`, only on floating things. The one blurred shadow is `lift`, on the filled button and Scan only | Elevation |
| Icons | Hugeicons free 4.4.0 at stroke 1.75, 24 dp, plus custom (scan, stack, Tag, rank, send, celebrate) and filled nav glyphs | Iconography |
| Motion | Material 3 curves: state-change 200, tab-switch 300, sheet-enter 400, container 500. `sticker-settle` (600, overshoot) is for the Tag and stickers only. Remove animations swaps every transition for a 150 ms linear cross-fade | Motion |
| Haptics | Light only: page added, reorder slot (tick), published, celebration land, top 10 (×2). Nothing on taps, errors or tab switches | Haptics |

## Contrast (checked in code, `contrast-report.json`)
- **102 pairs** across light and dark, plus the 10 Tag colours. **All pass.**
- Lowest text pair: white on Orchid 500 at 4.64. That's Scan and the toast, so text there is 14 sp or larger.
- Lowest UI pair: `field-border` on `surface-container-high` at 3.31 light / 3.55 dark (the switch off thumb), v0.2.1.
- Lowest Tag pair: 6.15.

## Outputs
| For | File |
|---|---|
| Web (W01–W03, assets, docs) | `css/tokens.css` (`--plix-*`, `.plix-<type-role>`, `.plix-num`, `.plix-font-scale-130` specimen helper), `css/fonts.css`, `css/components.css` (`.px-*`) |
| Flutter | `flutter/` package `plix_design_system`: `plixTheme(Brightness)`, `PlixTheme`, `PlixType`, `PlixSpace`, `PlixRadius`, `PlixMotion`, `PlixC` (component sizes), `plixHaptic`, `PlixCelebrations` and the widgets in `Components.md`. Not compiled: there is no Flutter SDK on this machine |
| Change history | `CHANGELOG.md` (semver on tokens.json) |

## v0.2.1 · Orchid budget (2026-11-05)

**Orchid budget (v0.2.1, Mikky).** App surfaces are pure white in light (`background` = `surface` = #FFFFFF) and neutral near-black in dark, with hue-neutral grey containers, lines, fills and skeletons (`primitive.color.grey`). Orchid appears only on: the Scan / primary action, the active nav tab, selected states (tab indicator, checked controls, selected chips, rows and segments), badges and the Me dot, links and text buttons, and celebration moments. Everything else is ink on white: headers, cards, banners, prompt and info cards (grey ground, Orchid action only), empty-state grounds, chips at rest, the You rank row. Tag colours stay on Tags. Never tint a surface, line or card with Orchid; the plum `neutral` ramp is for brand and marketing outputs only.

Remapped (light): `background` neutral.25 #FDF9FC → grey.0 #FFFFFF; `surface-container-low` #F8F4F7 → #F5F5F5; `surface-container` #ECE8EB → #EBEBEB; `surface-container-high` / `line` #DED6DD → #DCDCDC; `line-strong` #C2BBC1 → #C2C2C2; `ink` #1A151A → #1A1A1A; `ink-muted` #5F585E → #5C5C5C; `field-border` #797278 → #767676; `skeleton` → #EBEBEB. Dark: `background` #110C11 → #111111, `surface` #1A151A → #1A1A1A, containers and lines → #222222 / #2D2D2D / #444444. Components: `prompt-card.bg` sticker-backing → surface-container-low; `rank-row.you-pinned` primary-container → surface-container-low + ink.

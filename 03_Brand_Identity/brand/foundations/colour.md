# Plix colour (P4a): Orchid

**Status:** picked by Mikky on 2026-11-04 ("if I pick this can we still use the squirrel" → "okay let's get to work"). PM built the system. **Waiting on Mikky's approval.**
**Board:** hub → Brand → Colour system (`foundations/colour/index.html`, 9 sheets, PDF in `colour/downloads/`).
**Tokens:** `foundations/colour.tokens.json`: primitives, light and dark semantics, Material 3 light and dark, and approximate CMYK.

## The idea
One colour, and people bring the rest. **Orchid #B04FA8** is Plix. The **squirrel keeps a natural orange** (the only orange in Plix), and **each person's Tag colour** is the brightest thing on any card about them.

## How it was picked
Mikky found it hard to pick a whole direction, so colour came first:
1. Three oranges side by side (`colour-pick/index.html`).
2. A 53-colour explorer with live app recolouring, stars and "This or that" duels (`colour-pick/explore.html`).
3. A black-and-white option.
4. Orchid.

This replaces the orange/rust lead (see Decision_Log).

## Orchid ramp (OKLCH, hue 331°)
| Step | Hex | White | Ink | Role |
|---|---|---|---|---|
| 50 | `#FEF1FC` | 1.09 | 16.47 |  |
| 100 | `#FFE0FA` | 1.21 | 14.83 | Primary container (light) |
| 200 | `#FDC3F6` | 1.47 | 12.27 |  |
| 300 | `#F2A0E9` | 1.91 | 9.42 | Primary, links (dark) |
| 400 | `#D879CF` | 2.78 | 6.48 |  |
| 500 | `#B04FA8` | 4.64 | 3.88 | **Brand**: icon, Scan, share cards |
| 600 | `#93398C` | 6.55 | 2.75 | **Primary, buttons, links (light)** |
| 700 | `#792A73` | 8.78 | 2.05 |  |
| 800 | `#5E1F5A` | 11.54 | 1.56 | On container (light), container (dark) |
| 900 | `#451441` | 14.69 | 1.23 |  |
| 950 | `#2D092A` | 17.74 | 1.02 |  |

## Neutrals (plum-tinted, chroma 0.012)
0 `#FFFFFF` · 25 `#FDF9FC` · 50 `#F8F4F7` · 100 `#ECE8EB` · 200 `#DED6DD` · 300 `#C2BBC1` · 400 `#9D969C` · 500 `#797278` · 600 `#5F585E` · 700 `#464045` · 800 `#2F292E` · 850 `#241E23` · 900 `#1A151A` · 950 `#110C11`

## Semantic tokens
| Token | Light | Dark |
|---|---|---|
| `background` | `#FDF9FC` | `#110C11` |
| `surface` | `#FFFFFF` | `#1A151A` |
| `surface-container-low` | `#F8F4F7` | `#241E23` |
| `surface-container` | `#ECE8EB` | `#2F292E` |
| `surface-container-high` | `#DED6DD` | `#464045` |
| `ink` | `#1A151A` | `#F8F4F7` |
| `ink-muted` | `#5F585E` | `#9D969C` |
| `line` | `#DED6DD` | `#464045` |
| `line-strong` | `#C2BBC1` | `#5F585E` |
| `brand` | `#B04FA8` | `#B04FA8` |
| `on-brand` | `#FFFFFF` | `#FFFFFF` |
| `primary` | `#93398C` | `#F2A0E9` |
| `on-primary` | `#FFFFFF` | `#2D092A` |
| `primary-container` | `#FFE0FA` | `#5E1F5A` |
| `on-primary-container` | `#5E1F5A` | `#FFE0FA` |
| `link` | `#93398C` | `#F2A0E9` |
| `focus` | `#93398C` | `#F2A0E9` |
| `mascot` | `#D9782E` | `#D9782E` |
| `success` | `#1E7F55` | `#6FD3A3` |
| `warning` | `#9A5B00` | `#F4B740` |
| `error` | `#C42B3A` | `#FF8A93` |

## Squirrel (mascot only)
fur `#D9782E` · fur-deep `#A6521E` · fur-light `#F2B57A` · belly `#FBEBD6`. Orange is never used for buttons, text or UI.

## Tag colours (10)
| Tag | Hex | Text | Contrast | ΔE from orchid |
|---|---|---|---|---|
| Butter | `#F7DD5E` | `#1A151A` | 13.26 | 42.1 |
| Apricot | `#F6A564` | `#1A151A` | 8.99 | 29.1 |
| Coral | `#F2786E` | `#1A151A` | 6.59 | 19.8 |
| Aqua | `#7FE0CF` | `#1A151A` | 11.55 | 36.3 |
| Sky | `#A6DAF8` | `#1A151A` | 12.01 | 33.7 |
| Iris | `#9C88EE` | `#1A151A` | 6.15 | 15.1 |
| Sand | `#D4BC94` | `#1A151A` | 9.79 | 29.7 |
| Teal | `#155E66` | `#FFFFFF` | 7.43 | 25.5 |
| Night | `#2F3A66` | `#FFFFFF` | 10.95 | 26.3 |
| Cocoa | `#6B3E26` | `#FFFFFF` | 8.97 | 23.8 |

Colour-blind check (Machado 2009, closest pair, ΔE OKLab): normal 7.6 · protan 6.0 · deutan 5.4 · tritan 4.2 (Aqua and Sky). A Tag is always **colour + emoji + handle**, so colour is never the only identifier.

## Contrast (WCAG 2.2)
| Pair | Light | Dark |
|---|---|---|
| Body text on background | 17.26 | 17.77 |
| Body text on surface | 18.01 | 16.53 |
| Muted text on surface | 6.9 | 6.24 |
| Button label on primary | 6.55 | 9.27 |
| Link on surface | 6.55 | 9.42 |
| White on brand (icon, FAB, share card) | 4.64 | 4.64 |
| Text on primary container | 9.5 | 9.5 |
| Error text on surface | 5.59 | 7.98 |
| Success text on surface | 4.97 | 9.88 |
| Warning text on surface | 5.43 | 10.03 |

All pairs pass AA. The lowest is white on orchid 500 at 4.64, so labels on it must be 14 px or larger.

## Distinct from (ΔE OKLab ×100)
Clastro Blue 21.4 · Clastro Marigold 34.7 · Strava 23.1 · Twitch purple 15.1

## Android and print
- **Material 3:** a hand-built ColorScheme (full light and dark in the tokens file). Tertiary is squirrel fur.
- **Dynamic colour (wallpaper) is off.** Don't use DynamicColorBuilder.
- **CMYK (approximate, naive conversion; proof with the printer):** orchid-500 C0 M55 Y5 K31 · orchid-600 C0 M61 Y5 K42 · neutral-900 C0 M19 Y0 K90 · fur C0 M45 Y79 K15

## Rules
- **Do:**
  - Use flat orchid only.
  - Put orchid on Scan, the active tab, the toast, the icon and share cards.
  - Use 600 for small text and buttons.
  - Let the person's Tag be the brightest thing.
- **Don't:**
  - Use gradients, glows or sparkles. Purple-blue gradients are the "AI app" look. (The one soft shadow allowed is the button `lift` elevation, DS v0.1.2.)
  - Put violet or blue next to orchid.
  - Fill the everyday UI with orchid.
  - Use orange for UI.
  - Use wallpaper dynamic colour.
- **Risk:** purple is currently the "AI app" colour. Twitch purple is ΔE 15.1 away. Defended by staying flat, pink-leaning (not violet) and paired with the orange squirrel.

## Still open
- Mikky approves this palette. Then P4b type, P4c icons and P4d tokens.
- The P3 graphic devices (Fore-edge, Marked, Peel & pass) were drawn in orange. Re-pick the graphic direction with orchid.
- The 9 colour-blind and contrast checks are computed in code. Do a real-device check on a cheap Android screen.

# Alternate app icons (S62, FR-PRF-06): HANDOFF

**2026-11-04 · App Icon Designer · Status: 3 versions delivered, waiting for Mikky to pick.**
Brief: Mikky sent pin 637189047324760157 ("Lil guy" character icons: Dribbble, creator not verified) and asked to "cook this… three versions". It was studied for craft only. No character, silhouette or feature was copied: no cats, rabbits, chef hats or skulls. Every face is built from the Plix Tag sticker.

## What was delivered
| Path | What |
|---|---|
| `index.html` | Brand-document page in the `brand/guide/logo.html` template: cover, cast + earn, one sheet per version, side by side, recommendation |
| `v1-flat/`, `v2-gloss/`, `v3-tag/` | Each one holds `svg/NN-<id>-foreground.svg`, `-background.svg` (108 dp adaptive layers) and `-composite.svg`. `png/NN-<id>-512.png` (the 72 dp visible viewport at 512 px), `-masks.png` (circle, squircle and rounded square at 192 and 48 px), `-home.png` (next to the real main icon on a light and a dark wallpaper). `home-row.png` (main icon + all 6, light and dark) and `set.png` |
| `compare.jpg`, `compare-48.jpg` | All 18 icons plus the main icon at 192 px, and at 48 px on light and dark grounds |
| `downloads/plix-alt-icons-<version>.zip` | SVG + PNG for each version |
| `screens/index-1280.png`, `index-375.png` | Playwright full-page screenshots. No horizontal overflow and no errors at either width |
| `src/build.py` · `render.mjs` · `sheets.py` · `build_all.sh` | Generator. Run `./src/build_all.sh` to rebuild everything. `cast.json` holds the names and earn moments |

Checks: 54 SVGs, largest 2.5 KB. No `<text>`. Every hex is a primitive from `colour.tokens.json`, and `build.py` fails the build on any other hex. The main launcher icon is untouched: `shared/brand/logo/` is only read, and copied to a temp folder to render the comparisons.

## The cast (the same six faces in every version, so the choice is about the finish)
| # | Name | Read | Logo riff | Earn moment (running total, never goes down) |
|---|---|---|---|---|
| 1 | Peek | Shy, one eye | The peel moves to the top-right and flips over one eye like a fringe | First resource published (published ≥ 1) |
| 2 | Blep | Cheeky, > < | The tongue is the logo's own p (`marks.p_round`) turned 90°, so it reads as `:p` | Helped 5 students (distinct openers ≥ 5, matches the tier-3 moment) |
| 3 | Wink | Sly | Standard peel | Sent 10 files to handles (sent ≥ 10) |
| 4 | Dog-ear | Blissful | The fold moves to the top-left and becomes an ear. Well-used notes get dog-eared | 10 resources published |
| 5 | Chill | Deadpan, half-lids | A bigger peel (leg 38) that slumps | 100 pages scanned. This rewards people who only scan for themselves |
| 6 | Aww | Adoring, big shiny eyes | Standard peel | Helped 100 students (the PRD's own example) |

Rejected: **top 10**, because rank can drop and it rewards only a handful of people, and anything based on days in a row (a streak).

## Versions
- **V1 Flat sticker buddies:** exactly the Sticker book style. Orchid 100 ground, Tag-colour sticker, a 3 dp white cut edge and a flat Orchid 300 shadow, fitted to a 30 dp radius.
- **V2 Soft gloss:** Orchid-ramp ground gradient, a token-to-token body gradient, one highlight, a rim shade and a soft contact shadow. Fitted to 30.5 dp. It uses gradients, stop opacity and clipPath (API 24+ VectorDrawable). Gradients are allowed for app icons only, as the brief says.
- **V3 Bold Tag colours:** one Tag colour full bleed and an ink sticker (white on Teal, Night and Cocoa). The face is knocked out to the ground, the same way the logo knocks out its p. Fitted to 32.5 dp, the full 66 dp safe zone.

## Self-review (3 rounds, against the pin's craft)
- **R1:** Peek's half-hidden eye looked like a mistake. V3's catchlights read as hollow rings. V2's rim shade was too heavy, so Wink looked muddy.
- **R2:** Hid Peek's eye fully. V3 catchlights became white. Blep's tongue in V3 became the knocked-out p ring. V2 Wink became Coral → Orchid 400. Still wrong: Peek's fold (leg 54) read as a page corner, not a fringe, and V1 was too small at 48 px.
- **R3:** Peek's fold went to leg 44 with the eye tucked fully under it, plus a blush, so it now reads as peekaboo. V1 went up to a 30 dp fit. V2 Peek got a deeper ground for contrast.

Scores out of 10 (personality / one read / 48 px / on brand): V1 8/8/7/9 · V2 9/8/8/6 · V3 8/9/9/8. The weakest single icon is still Peek: the fold has to be read as a fringe.

## Recommendation
**V3 Bold Tag colours.** It reads best at 48 px, its knocked-out face is the logo's own construction, and it can become "wear your Tag": any earned face in your own Tag colour (6 × 10 from one template). V2 is the most charming, but `colour.md` rules out purple gradients as the AI-app look. V1 matches the illustrations best but goes pale on a home screen.

## Open questions for Mikky
1. Which version (or V3 faces with V1's cut edge, if he wants the illustration link)?
2. The PRD (FR-PRF-06) says **1–2 earned** icons. Six earned needs his OK. The alternative is 2 earned (Blep, Aww) and 4 free picks.
3. Sign off the earn ladder above.

## Notes for the next agent
- **Deliberate exception:** faces are banned in the illustration standard. They're allowed here because Mikky asked for character icons, for alternate app icons only. Don't carry faces into illustrations.
- Before shipping, check the masks on a real launcher (Pixel circle, One UI squircle). V1's cut edge sits right at the 66 dp safe-zone edge.
- The themed (monochrome) layer stays the shared logo layer (PRD). There are no per-alternate monochrome files.
- Not done: Android `res/` VectorDrawables and activity-alias XML. Do that after the pick. Hub registration: the brief said not to edit `hub/`, so the PM should add `05b_Illustration/app-icons/index.html` to `hub.config.json`. `Decision_Log`, `Roadmap` and `TRACKER` were not touched.

---

## Update 2026-11-04 · Mikky's cut: 15 kept, mixed finishes
After reviewing `compare.jpg`, Mikky said "keep the rest, get rid of" **V2 Aww, V3 Wink and V2 Dog-ear**. The set now deliberately mixes finishes: V1 has 6, V2 has 4 (Peek, Blep, Wink, Chill) and V3 has 5 (Peek, Blep, Dog-ear, Chill, Aww).

- **Moved, not deleted:** the cut icons' SVGs and PNGs are in `_cut/v2-gloss/` and `_cut/v3-tag/`. `src/build.py` has a `CUT` set, so a rebuild (`src/build_all.sh`) never brings them back.
- **Updated:** `compare.jpg` and `compare-48.jpg` (the cut cells are left blank), each version's `home-row.png` and `set.png`, the ZIPs, and `index.html`. That covers the cut tiles removed, a new **Kept set** sheet (07), and the Recommendation sheet (08), now "Ship six". The screenshots in `screens/` were re-taken: no overflow or errors at 1280 or 375.
- **New:** `kept-set.png` (the main icon + 15 on a 4 × 4 home screen, light and dark, with a dot on the v1 six), `src/kept.json` (the cut list + the ladder) and `downloads/plix-alt-icons-kept-15.zip`.

### Earn ladder (running totals only, never taken back; thresholds assumed)
Each total climbs through the finishes: **Tag first** (the boldest read), then **Flat**, then **Gloss last**, as the rare shiny one. This keeps the gradient finish to a top-rung treat rather than the look.

| Running total | Rungs | Ships in v1 |
|---|---|---|
| Resources published | Peek Tag 1 · Peek Flat 3 · Peek Gloss 5 · Dog-ear Tag 10 · Dog-ear Flat 25 | Peek Tag, Dog-ear Tag |
| Students helped (distinct openers) | Blep Tag 5 · Blep Flat 25 · Blep Gloss 50 · Aww Tag 100 · Aww Flat 250 | Blep Tag, Aww Tag |
| Files sent to handles | Wink Flat 5 · Wink Gloss 25 | Wink Flat |
| Pages scanned | Chill Tag 100 · Chill Flat 500 · Chill Gloss 1,000 | Chill Tag |

**v1 ships 6** (the first rung of every ladder, plus Aww Tag as the headline "helped 100"). **Later: 9.** The thresholds are assumptions. Tune them against real totals after launch so the first rung lands in week one for an active student.

### Still open for Mikky
1. The PRD (FR-PRF-06) allows **1–2 earned icons**, so six in v1 needs a PRD change. Fallback: Blep Tag and Aww Tag earned, and the other four of the v1 six as free picks.
2. Sign off the ladder and its thresholds.
3. The PM should add `05b_Illustration/app-icons/index.html` to `hub/hub.config.json` (hub not edited, per the brief).

---

## Final 2026-11-04 · Mikky's calls: Ship Six picked, no gloss
1. **Ship Six picked by Mikky:** Peek Tag, Blep Tag, Wink Flat, Dog-ear Tag, Chill Tag and Aww Tag, **all earned**, with the thresholds as proposed. The PM has updated PRD FR-PRF-06. *(This closes the earlier open questions on the 1–2 earned limit and the ladder sign-off.)*
2. **No gloss at all.** Every V2 file (SVG, PNG, `home-row.png`, `set.png` and the ZIP) is now in `_cut/v2-gloss/`, and `v2-gloss/` is gone. `src/build.py` `CUT` lists all six gloss icons plus V3 Wink. `build_all.sh` and `sheets.py` build only V1 and V3. The gloss builder code stays in `build.py` for the record, but nothing calls it.

**Kept: 11** (V1 × 6, V3 × 5). The ladder has no gloss rung. On each total the Tag face comes first, then the Flat face:

| Running total | Rungs (v1 rungs in **bold**) |
|---|---|
| Resources published | **Peek Tag 1** · Peek Flat 3 · **Dog-ear Tag 10** · Dog-ear Flat 25 |
| Students helped (distinct openers) | **Blep Tag 5** · Blep Flat 25 · **Aww Tag 100** · Aww Flat 250 |
| Files sent to handles | **Wink Flat 5** |
| Pages scanned | **Chill Tag 100** · Chill Flat 500 |

**Ships in v1: 6. Later: 5** (Peek Flat, Dog-ear Flat, Blep Flat, Aww Flat, Chill Flat). Wink has no later rung now. If a sent-files rung is wanted later, it needs a new face or a V3 Wink redraw.

**Updated:**
- `index.html`: 7 sheets (the V2 sheet is removed, the kept set shows 11, the ladder has no gloss, and sheet 07 "Ship six" is marked "Picked by Mikky · 2026-11-04")
- `compare.jpg` and `compare-48.jpg` (V1 and V3 rows only)
- `kept-set.png` (4 × 3 grid)
- `src/kept.json`
- `downloads/plix-alt-icons-{v1-flat,v3-tag,kept-11}.zip`
- `screens/index-{1280,375}.png`: no overflow, no errors, no broken images

**Next:** build the Android `res/` for the six v1 icons (a VectorDrawable foreground and background for each, and activity-aliases). They are flat fills only, with no gradients or clips. Check the masks on a real Pixel and One UI launcher. The PM should register the page in `hub/hub.config.json`.

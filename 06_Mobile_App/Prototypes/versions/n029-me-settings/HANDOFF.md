# n029 · Me and Settings, 2 versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n029-me-settings/index.html (`index.html`, `bench.css`, `bench.js`). Nothing is live yet. **Mikky picked B (n033); the page now shows B restyled from his references (n034). See the last section, which replaces anything older below.**

## The two versions
| | Structure | Settings |
|---|---|---|
| A · Tile board | Me is a board of sticker tiles in a 6-column grid: Tag tile with three stat tiles, publications as tiles, interests as tiles. Guest gets a sign-in tile and three reason tiles. | A pushed page (gear, back arrow), also tiles. Switches flip in place. |
| B · One page (top pick) | No gear. A segmented switch under the title flips between You and Settings on the same page. Plain grouped rows. | One screen. App icon, Who can send and Notifications fold open in place, one at a time. |

Top pick: B, because it makes Me and Settings one place and stays neat as settings are added.

Every function of today's S60 and S62 is kept: Edit Tag, my publications with status and the ⋯ menu (shown as a note), interests, all settings groups, app icon picker (7 icons, earned state and progress), text mode, storage, privacy, terms, sign out, delete account. Guest Settings exists too (reached from the guest gear or segment); the page's three-way switch shows Settings as a member, as briefed.

## The press
Same in both: dark spreads from the finger through a dark-theme copy of the row or tile, clipped by a growing circle. Picking an app icon keeps the near-black. Reduced motion: 150 ms cross-fade, no clip.

## Mikky's mid-round note (neutral.50 reads purple, "I need white")
- Every card and fill is `surface-container-low` (grey.50). `neutral.50` is not used here.
- Orchid removed from every component on this page. Only the locked nav lens keeps it. The keyboard focus ring is still the DS one.
- `prf-contributor-mark` and `s62-icon-slot` are greyed with a CSS `grayscale` filter so no lilac shows. The other stickers are untouched and some still carry their pink (s60-guest-card, s02-studying, s04-university). If he wants those neutral too, they need an illustration decision, not a filter.

## Token notes (nothing invented; all need a DS decision if a version ships)
Repointed on this page only, using existing roles:
- `button-outlined-fg`, `button-text-fg` to `ink`
- `progress-indicator`, `radio-selected-border`, `radio-selected-dot-color` to `inverse-surface`
- `.px-btn--filled` to `inverse-surface`, no rim or lift shadow
- Switch on-track to `inverse-surface` (DS `switch-on-track` is Orchid)

No token exists for:
- The press circle's radius (worked out from the tile size at tap time).
- The grayscale filter above.

Other:
- `.px-seg` is the current DS component, which another agent changed at 13:53 today (n032, black capsule with a white sliding thumb). This page picks up whatever the DS has, so it will follow further changes.
- nav.css scopes its `--pn-*` variables to `body.app`; this page has no `body.app`, so `.phone-root` carries the same declarations. Layout heights use space tokens.

## Not built or not checked
- Dark mode is not built or checked. The DS `.px-seg` and the near-black overrides would need checking there.
- Doors leave a snackbar naming what they open (S02, S04, S05, S06, S63, the earn sheet). Bottom nav tabs stay on Me on this page.
- 1.3× text is not checked.
- Worst-case data is not checked.

## Checks
- Chromium, 1280 wide and 390 wide: 0 console errors, no horizontal overflow.
- All 3 states of both versions, top and scrolled, plus B's three folds: no clipped text. Lists end 16 dp or more above the nav (measured).
- Pick POST stubbed in testing, so no fake pick reached the queue. Lint: clean.

## n034 · B restyled from Mikky's two references (references supplied by Mikky, source unverified)
Default on load. A is still on the page, unchanged. The Pick buttons are gone; one button, "Looks good, put it in", POSTs `me-settings: B restyled, go`. No version C was built.

Kept from B: You / Settings switch on one page, no gear, long groups fold in place, every function.
New look, scoped to `.vb`:
- `surface-container-low` page, pure white groups (`radius-2xl`), no shadows, hairlines inset to the text, 64 dp rows, Phosphor Regular icons.
- Centred Tag header on You; a Tag row on top of Settings (guest: a neutral sign-in row).
- One near-black banner on You and Settings. Guest: "Back up your notes" + Sign in with Google. Member: "You've helped 35 students" + Share. Plix stickers peek in from the edge and carry the colour.
- Small round arrow buttons instead of chevrons; round grey (`surface-container-low`) because they sit on white cards, where the reference's white would vanish.
- Storage is now a text row (412 MB used, 3.1 GB free); the meter bar is dropped for calm.
- Not taken from the references: search (no settings search exists), Pro or invite content (not in the PRD).

Token notes added: no role for a large card radius (`radius-2xl` used directly) or for grey text on the near-black banner (`grey-300` primitive). Stickers used in the banner still have their pink backing, as drawn.

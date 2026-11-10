# P4c Icon system: HANDOFF

## 2026-11-04 · Design System Agent

### Delivered (all in `03_Brand_Identity/brand/foundations/`)
- `icons.md`: the spec. Hugeicons verified (4.4.0, MIT, © 2024 Halal Labs, URLs cited); 24 dp grid, 1.75 stroke, corner rules; nav state rules; **every PRD v0.4 screen (S01–S63, A01–A04, W01–W03) mapped to icon names**; use rules.
- `icons/custom/`: `scan`, `stack` (Add pages), `tag`, `rank`, `send`, `celebrate`, all outline at 1.75.
- `icons/nav/`: `library`, `explore`, `leaderboard`, `me`, `scan`, each as `<name>.svg` plus `<name>-filled.svg`. Filled states are flat paths (no masks), so they're safe for `flutter_svg`.
- `icons/index.html`: an icon sheet in the brand-document style with 8 sheets: cover, grid and stroke test, base set, custom vs Hugeicons, nav light and dark at 24 dp, the 1x/2x/3x bitmap test, the screen map and rules. Screenshots are `icons/sheet-1280.png` and `icons/sheet-375.png`. Playwright found no JS errors and no horizontal scroll at either width.
- `icons/hugeicons/`: the 77 Hugeicons we use, unmodified and credited. `icons/downloads/plix-icons.zip` holds the custom and nav SVGs.
- `icons/src/build.py` plus `hugeicons-subset.json`: the master. `--refresh <json>` re-checks every name against the package and fails if one is missing.

### Decisions I made (small; Mikky can overrule)
- **Stroke 1.75**, not Hugeicons' 1.5, to match Plix Sans ExtraBold and the chunky sticker art. 2.0 closes up small details.
- **Explore uses `DiscoverCircle`**, because `Compass` reads as a stopwatch.
- **The Leaderboard and Me tabs use our custom `rank` and `tag`**, so the two people-centred tabs carry the brand.
- **No lock icon for unearned app icons**, because "unlock" is banned. **No Hugeicons Tag glyphs for subjects**, because Tag means the person.
- The Google sign-in and Play badges are official assets, not icons.

### Open questions for Mikky
1. **Approve the set?** Especially the Tag-based `me`, `rank` and `celebrate`.
2. **Buy Hugeicons Pro?** My recommendation is no. We drew the 5 filled states ourselves, so Pro would only add solid versions of other icons we don't need. The price is unverified because the pricing page returned an error.
3. **Nav indicator pill:** none (recommended: filled glyph, colour and bold label do the work), or the Material 3 default pill?
4. **Me tab shows the user's own Tag** once they're signed in (proposal, shown on sheet 05)?

### Not done / next
- **The PM must add `foundations/icons.md` and `foundations/icons/index.html` to `hub/hub.config.json`.** I was told not to edit the hub. Decision_Log, Roadmap and TRACKER updates are also the PM's.
- **P4d** should add icon tokens: `icon.size` (16/20/24), `icon.stroke` 1.75, and colours `icon.rest` = ink-muted, `icon.selected` = primary, `fab` = brand/on-brand. Ship `custom/` and `nav/` as Flutter assets, plus `hugeicons: ^4.4.0`.
- The first Flutter build spike should confirm that `flutter_svg` renders the filled nav SVGs and that `HugeIcon(strokeWidth: 1.75)` looks the same on a 2x budget device. I checked this only in Chromium, not on a device.
- To rebuild: `python3 -m venv v && v/bin/pip install skia-pathops && v/bin/python -I icons/src/build.py`, then re-zip `downloads/`.

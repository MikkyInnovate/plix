# `_shared` merge queue (PM)

One pass, after Slices 1–3 finish their inspector fixes. Sources: each HANDOFF-slice-N.md § Merge requests.

- **Slice 1:** add the icons-s1.js keys to icons.js; s1-emoji.woff2 superset font; promote S1.fold, coverCut, the peel and slot helpers into app.js; move the ICON overlay CSS from slice-3 to shared.
- **Slice 2:** fold icons-s2.js into icons.js; app.js lights Explore for S31–S34 and adds the slice-2 folders; scope `.px-iconbtn` position; `libTabs(active)` hides the Shared count when the Library is empty or loading (S10 too); data.js "Past questions" count 1→4; `P.menu` disabled item with a reason line.
- **Slice 3:** fold icons-s3.js into icons.js; P.mount lights the rank and me tabs plus the slice-3 folders; Me-dot option in nav.js; the pinned "dock" in app.css and fitFrame; fix the `.px-iconbtn.px-sl{position:relative}` override; the lint skips the built web CSS bundles.
- **DS v0.2.3 (48 dp hit area):** needs tokens.css v0.2.3 (`--plix-hit-area-min`). Load after components.css:
  `.px-chip, .px-tag, .px-hit { position: relative; } .px-chip::after, .px-tag::after, .px-hit::after { content: ""; position: absolute; top: 50%; left: 50%; transform: translate(-50%, -50%); width: max(100%, var(--plix-hit-area-min)); height: max(100%, var(--plix-hit-area-min)); } .px-chip.is-disabled::after, .px-chip[disabled]::after, .px-tag[disabled]::after, .px-hit[disabled]::after { display: none; }`
- **Data:** @tolu is 🐝 everywhere.
- **After the merge:** re-run all 4 boards (Slice 0 + 1–3) for 0 errors and no sideways scroll, then the PM checks every frame by eye.
- **Slice 1 (pass 2):** merge requests 6–10 in HANDOFF-slice-1 (DS disabled checkbox, S12 title clamps, S30 `picks=done`, S12 `doc=first`, scroll helpers).
- **Docs:** update App_Architecture (via `05_Design_System/_src/architecture-data.mjs`): SYS-perm entry → S41 In review/Live; second chance = S16 inline prompt.
- **Slice 2 (pass 2):** merge requests 7–10 in HANDOFF-slice-2 (S16-only badge/count clear, a non-scrolling fitFrame trim, examPage real page count, readable P.menu disabled reason); retire the in-slice overrides once merged. Voice deck: add the new strings from all three HANDOFFs.

## Status: merged 2026-11-06 (merge pass)

Done, each fix now lives once in core `_shared`:
- icons-s1/s2/s3.js folded into `icons.js` (181 keys); the slice files and their script tags are gone. The superset emoji font is the core `fonts/plix-ui-emoji.woff2`.
- `app.js`: `P.mount({ nav, me, medot, pushed, dock, fit })`, every slice folder, Explore lit for S30–S34, rank/me routing, the S16-only badge rule (`P.sharedEmpty`), `P.menu` disabled items with a reason line (`menuItems`), fitFrame trim at rest (`P.trimFit`), end-of-list pad, Slice 3 whole-row framing (`fit: 'whole'`), clamp-aware text lines, and `P.fold`, `P.coverCut`, `P.scrollToTarget`, `P.atoms` from Slice 1.
- `common.js`: `libTabs(active)` with real tab links, `doc=first`, `?picks=done`. `nav.js`/`nav.css`: the Me dot, the badge 2 dp lower in `--plix-nav-badge`. `app.css`: the dock, the menu reason, the disabled check (interim), the overlay/moment styles (`app-overlay`, `app-moment-*`), the `.px-appbar .px-iconbtn` scope fix; the duplicate chip hit-area rules are gone (DS v0.2.3 has them).
- `data.js`: Past questions holds 4. `pages.js`: `examPage` prints the real page count (`opt.pages`). S12: hero title clamps at 2 lines, app bar title at 1.
- The lint skips files whose first line says `plix-lint: generated` (the two web CSS bundles).
- App_Architecture rebuilt: SYS-perm first ask on S41 In review/Live, second chance on S16. New strings: `../Copy_Additions.md`.

Left (decisions or DS work, not mechanical merges):
- `.s1-peel` → DS `px-tag-sticker--peel` and the disabled `.px-check`: logged in `03_Brand_Identity/shared/TOKEN-REQUESTS.md`.
- ~~Slot overlay~~ Done (PM pick): core `P.slotArt` / `P.sizeSlots` + `.app-slot` for Slices 1–3. A long handle shrinks the sticker to 0.85× at most, then truncates with an ellipsis; the full handle stays in the chip's TalkBack label. Note for the DS owner: typography.md says names never truncate; this is a slot-art exception.
- `S12-first-document/` stays: core `S12?doc=first` exists, but the folder's guest/member/live/waiting variants and snackbars are Slice 1 specific.
- Last pass (2026-11-06): Slice 1 shells post a fit when a board asks (`S12-first-document` frames: S06 After Back, T2 Offline). S06's emoji grid scrolls inside itself, two rows tall, and opens on the selected row (core `P.fold` ignores items an inner scroller has scrolled away).
- **Slice 4:** merge requests 1–5 in HANDOFF-slice-4 (icons-s4 → icons.js, A00–A04 in FOLDERS and the Me tab, the S60 Review row → A00, the notification and system-UI patterns to shared, a multi-line field token request). Then add Slice 4 to review.html.

## Status: Slice 4 merged 2026-11-06 (merge pass 2)

Done, in core `_shared`:
- icons-s4.js folded into `icons.js` (203 keys); the slice file and its script tags are gone.
- `app.js`: A00–A04 and the E-push, E-scan, E-sharein folders in `FOLDERS`; A00–A04 light the Me tab by default. `P.sysLabel` and `P.notif`: the system UI ground and the notification card (CSS `app-sys*`, `app-notif*`, `app-tap` in `app.css`); S4 aliases them.
- One push pattern: Slice 3's v=push frames (T3, T4, ICON) draw the shared card as a heads-up (`.app-headsup`), with the earned icon as the large icon on ICON; `.s3-push` is gone.
- `s60.js` draws the admin Review row (everything waiting, the takedown chip at 6 h or less, → A00) when Slice 4 is on the page (S60-me loads it), and takes `?land=<publication id>` (row tinted `.is-landed` and marked current). `data-s3.js`: `?land` loads the one set of landing numbers (#7, 14 pts, 70 helped), so S60, T3 and ICON agree.
- `ICON-earned-icon?icon=<key>` draws any earned icon with its own reason. The stand-ins `A00-review/from-me.html`, `E-push-notifications/land-me.html`, `land-helped.html`, `land-icon.html` and `slice-4/land-s4.js` are retired; the Slice 4 board points at the core pages.
- Ink text button (decision 20): `.px-btn--text.app-ink` and `.app-ink-acts` in `app.css`; S17 Decline and the admin actions use it. The s4 dialog overrides (`.px-dialog .px-field`, `.px-dialog__body`) moved to core.
- Slice 4 is on review.html; review.html links the prototype.
- Token/component requests 5 (admin item, countdown chip, ledger row, notification accent, audit line, neutral text button): logged in `03_Brand_Identity/shared/TOKEN-REQUESTS.md`.

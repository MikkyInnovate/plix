# n007 · Look (2026-11-08)

**Open:** http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n007-look/index.html

Three asks from Mikky's bench session, in one preview: the nav expands edge to edge at the top of a page and folds back into the locked capsule on scroll (A Raised, B Docked, C Minimise), the Me page all white, and a font check. The phone runs the real S10, S30, S50 and S60 pages (`?proto=1`) in frames. `look.js` hides their own nav and Scan, injects the font and the white-Me CSS, and draws the nav versions over them.

- Files: `index.html`, `look.css`, `look.js` (new files only). `_shared`, nav.js/nav.css, the screens, proto.js and the DS are untouched. Lint clean.
- Checked: 0 console errors and no sideways scroll at 1440×900 and 390×844 (touch). Mid-morph frames at 60–350 ms for fold, unfold, C's tap and an interrupted fold. Nothing clipped, the lens stays aligned (0 px offset after an interrupt), and lists end clear of the full bar. Reduced motion: instant swap with a 150 ms fade.
- Font coverage is measured live by rendering each font's full file (Google Fonts `text=` subset) against two fallbacks. Plix Sans: every glyph, but Yoruba tone marks off-centre. Inter: full, marks right. Schibsted Grotesk, Geist and Hanken Grotesk: no ɓ ɗ. Instrument Sans: no dot-below vowels, no ɓ ɗ.
- Picks: nav B, font Inter (opsz on), ship white Me.
- Open: Scan stays hidden on Me and Leaderboard (PRD §7), so the Me default shows no Scan. A uses hand-drawn `linear()` arcs so Scan clears the right-hand tabs. Graphik isn't loaded (paid licence). Nothing applied to the app until Mikky picks.

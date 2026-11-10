# Google "G" mark: source

- **File:** `google-g.svg`, the G mark only. It was cut from Google's official Sign in with Google asset `Android + Web/SVG/Light/Theme=Light, Show text=No, Shape=Square, Platform=Android+Web.svg`.
  - The button's own background and outline paths were removed.
  - The viewBox was cropped to the 20 × 20 mark (10 10 20 20).
  - The mark's paths, gradient, mask and filters are untouched.
- **Downloaded from:** https://developers.google.com/static/identity/images/signin-assets.zip
  - Linked from https://developers.google.com/identity/branding-guidelines
  - Downloaded 2026-11-06.
- **Use:** only inside the "Continue with Google" button (S05), per Google's Sign in with Google branding guidelines.
  - Keep the standard colours.
  - Don't recolour, stretch or rotate it.
  - Keep the clear space around it.
  - The same multicolour G is used in light and dark themes (the guidelines' Light and Dark buttons share it).
- **For the Flutter build:** use Google's own button assets from the same zip (or the platform sign-in button) rather than this cropped mark, and re-check the guidelines at build time.

- 2026-11-06: `lint-ok` XML comments were added at the end of the 8 lines that carry Google's colours, so the Plix lint passes. Paths, colours and gradients are untouched.

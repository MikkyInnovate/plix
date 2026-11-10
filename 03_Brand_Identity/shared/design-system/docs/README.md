# Plix design system docs

A static documentation site for the Plix design system, in the style of Material 3, Polaris or Primer: top bar with search and a light/dark switch, collapsible sidebar, content column and "On this page". Plain HTML, CSS and JS with no build step for the page itself.

**Open it:** http://localhost:10012/f/03_Brand_Identity/shared/design-system/docs/index.html (served by the project hub). Routes are hashes, for example `#/button` or `#/colour/contrast`.

## How it stays in sync

Everything the site shows comes from the real sources through one generated file, `docs-data.js`:

| Source | Used for |
|---|---|
| `../tokens.json` | Every value, the token tables (component → semantic → value, light and dark) |
| `../contrast-report.json` | The contrast tables |
| `../css/tokens.css`, `../css/components.css` | Live previews (loaded directly) and the CSS variable names |
| `../celebration.md`, `../CHANGELOG.md` | Celebration tiers, Ship Six, the changelog page |
| `../flutter/README.md`, `../flutter/lib/src/**` | Install snippets, widget constructors, the dialog theme |
| `brand/foundations/icons/`, `05b_Illustration/` | Icons (inlined) and illustration files (linked) |

## Rebuild after a token change

```sh
node 03_Brand_Identity/shared/design-system/build.mjs        # tokens.json -> css, flutter, contrast report
node 03_Brand_Identity/shared/design-system/docs/build-docs.mjs   # -> docs/docs-data.js
```

`build-docs.mjs` refuses to run if `css/tokens.css` or `contrast-report.json` are from a different version than `tokens.json`, so run `build.mjs` first.

## Files

| File | What |
|---|---|
| `index.html` | The shell: top bar, sidebar, main, "On this page" |
| `docs.css` | Docs chrome only (Plix neutrals, Plix Sans headings, system UI body). Never restyles a component |
| `docs.js` | Router, search, theme switch, shared component markup (`.px-*` classes only) and page blocks (stage, states, anatomy, do/don't, token table, code with copy) |
| `pages-start.js`, `pages-foundations.js`, `pages-components.js`, `pages-patterns.js` | Page content. Every component page uses the same nine sections |
| `build-docs.mjs` → `docs-data.js` | Data generator (generated file: don't edit by hand) |
| `_shots/` | Playwright screenshots (Overview, Colour, Button, Navigation bar at 1280 and 375, light and dark) |

## Adding a page

Call `DOCS.page({ id, group, title, keywords, lede, sections: () => [...] })` in the right `pages-*.js`. For a component, copy an existing `comp({...})` block so it keeps the nine-section template. Use only `DOCS.ui.*` markup, `--plix-*` variables and real tokens. A value that doesn't exist goes to `../../TOKEN-REQUESTS.md`.

## Checks

- `node ../lint.mjs docs/index.html docs/docs.css` prints "clean".
- Playwright, 2026-11-04: all 30 routes at 1280 and 375, light and dark: 0 console errors or warnings, 0 failed requests, 0 broken images, no horizontal scroll.

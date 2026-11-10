# 00 — Skills and tools for Plix

This maps each phase of `brand-system-studio` to what's installed in this workspace. It was written on 2026-11-02.

| Phase | Primary | Support |
|---|---|---|
| Intake / brief | `brand-system-studio` (BRIEF template) | `project-doc-writer` (turn the PRD into the brief) |
| P1 Research: audit + teardown | `brand-system-studio` audit template, `references/platform-specs.md` | WebSearch / WebFetch (verify every claim) |
| P2 Inspiration | `web-inspiration-capture` (ignore its AMEN brand step) | `inspiration-curator`, headless Playwright |
| P3 Directions | `frontend-design`, `nav-direction-curator`-style taste sorting | `taste-builder`, `cracked-illustrator` |
| Gate: design system | `design:design-system`, `font-pairer` | `color-expert` agent (contrast, palette) |
| P4 Identity / logo | `logo-designer` | `color-expert` (colourways per background) |
| P5 Assets | `brand-system-studio` asset loop | `senior-ux-designer` (critique), `verification-before-completion` |
| P6 Brand guide | `project-hub` (brand system document + ZIP downloads) | static HTML |
| P7 Presentation | `slideshow`, `project-hub` | `case-study-writer` |
| P7 Launch film | `hyperframes` → `motion-graphics` / `product-launch-video` | `hyperframes-audio`, `media-use` (CC0 sound) |
| P8 Figma hand-off | `figma` skill + Figma MCP | — |
| Launch / distribution | `cracked-marketer`, `story-writer` | `demo-and-publish` |
| Usage budget | `pro-plan-agents` (read before any parallel agents or heavy capture) | — |

**Not used here:** the AMEN-only skills (`design-system-usage`, `git-hygiene`, `issue-workflow`, `pre-push-review`, `project-manager-lite`, `mobile-first-ui-qa`), and the Vatar and Clastro brand skills (their tokens and logos belong to those brands).

## App phases 05–08: the Emil Kowalski craft set (added 2026-11-05, Mikky)

Source: [github.com/emilkowalski/skills](https://github.com/emilkowalski/skills) (MIT, © Emil Kowalski, checked at commit `c8a7962`). All 17 are installed in `~/.claude/skills/` and match the repo. His two cheatsheets are copied to `refs/emil-kowalski/`.

**Precedence:** `plix-design-system` wins. Emil's skills set the craft bar (easing, timing, press feedback, states, edge cases); Plix tokens set the values (colour, radius, motion durations, haptics). If they disagree, use the Plix token and log a token request in `03_Brand_Identity/shared/TOKEN-REQUESTS.md`. These skills are web/React-first: in Phase 06 (HTML screens and prototypes) the recipes apply directly; in Phase 07 (Flutter) port the principles, not the CSS.

| Phase / agent | Every brief must load | Use when |
|---|---|---|
| 05 component library | `plix-design-system`, `emil-design-eng` | Every component state: press, focus, disabled, loading |
| 06 UI Design Agent (screens) | `plix-design-system`, `emil-design-eng`, `frontend-design`, `break-ui` | Build each screen, then run `break-ui` (long handles, 300 pages, 0 items, huge counts, non-Latin titles) before calling a screen done |
| 06 motion pass | `animation-vocabulary`, `choreograph`, `find-animation-opportunities`, `animate` | Screen transitions, sheets, celebration tiers, scan → stack hand-off |
| 06 prototypes (`Prototypes/index.html`) | `mobile-native`, `animation-performance` | Make the HTML prototype feel installed on a phone (no tap flash, safe areas, 60fps) |
| 06 "not a fan" rounds | `prototype` (user-invoked only) | Mikky dislikes a screen piece → cook 3 genuinely different variants behind a picker (the cook-3 rule) |
| 06 review (`UI_Review.md`) | `senior-ux-designer`, `review-animations` | Critique every screen and every motion before the gate |
| 07 Flutter build | `plix-design-system`, `emil-design-eng`, `animation-performance` | Port timing/easing rules to Flutter curves; never ease-in on entrances |
| 07 Independent Reviewer | `review-animations`, `break-ui`, `improve-animations` | Motion audit and worst-case data on the real build |
| 08 web pages W01–W03 (Next.js) | `pick-ui-library`, `mobile-native`, `emil-design-eng` | Choosing web dependencies, mobile web feel |
| Any phase, trimming | `remove-animations` | When motion is noise rather than meaning |

**Not for Plix:** `write-swift` (iOS/Swift), `animate-expo` (React Native), `ask-sonner` (a React toast library; Plix uses its own snackbar and celebration toast). `apple-design` is reference only, for craft principles. Plix is Android/Material, so never import iOS patterns.

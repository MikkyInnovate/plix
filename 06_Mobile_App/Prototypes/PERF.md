# Prototype performance pass (2026-11-08)

Mikky: "the app takes time to load and work". This pass made the bench and the prototype load fast and respond at once, with **no visual change**.

## Before and after

How it was measured: Playwright Chromium, the phone path of `device.html` (402 × 874, touch, 3×), the returning student (a week later, Library first), **4× CPU throttle and a Fast-4G-like network** (60 ms RTT, 9 Mbps down). Median of 5 runs (3 for the extra rows). "Requests" are the ones that reach the server (memory and disk cache hits don't count). Long tasks come from a Chrome performance trace (top-level tasks over 50 ms on the renderer main thread, from navigation to the first screen being interactive).

| | Before | After |
|---|---|---|
| **Cold load** (empty cache): first screen visible | 4,167 ms | **1,133 ms** |
| Cold: first screen interactive (no long task for 500 ms) | 4,167 ms | 1,414 ms ¹ |
| Cold: requests / bytes transferred | 147 / 4,707 KB | **53 / 562 KB** |
| **Warm load** (reload): first screen visible | 4,141 ms | **484 ms** |
| Warm: requests / bytes transferred | 147 / 4,707 KB | **9 / 2 KB** |
| Long tasks > 50 ms during boot (count / total / longest) | 4 / 259 ms / 90 ms | 2 / 150 ms / 75 ms ¹ |
| Bench **Reload, same screen** (Me › Settings), also the auto-reload after a note is fixed | 8,538 ms | **579 ms** |
| Tap → next screen visible: Library → document push (preloaded) | 45 ms (settled 469) | 35 ms (settled 468) |
| Tap → next screen visible: tab switch to Explore | 183 ms ² | 186 ms ² |
| Tap → next screen visible: Explore tapped 300 ms after the first screen | 195 ms | 180 ms |
| Tap → next screen visible: a Library tab never preloaded (Saved, S14) | 1,065 ms | **249 ms** |
| Tap Scan → scanner stand-in | 21 ms | 20 ms |
| Scanner **Capture → S21 save sheet** visible | 1,096 ms | **162 ms** ³ |
| Dropped frames (> 25 ms) in the first 650 ms of a push / pop / tab / sheet opened directly, 4× CPU (median of 5) | push 1 · pop 0 · tab 0 · sheet 3 | push 1 · pop 0 · tab 0 · sheet 2 |

¹ After the change, the other three tabs load in idle time *after* the first screen shows, so their small tasks now land after it; before, they all landed before it (and held it back).
² Mostly by design: the lens leads and the page swaps 160 ms in (L1, `tapTab` waits 0.8 × the state-change duration).
³ Includes the 140 ms shutter flash and the stand-in closing.

A confirmation run on the live hub after the restart matched: cold 1,206 ms, warm 417 ms, 50 requests / 562 KB cold, 9 / 2 KB warm, Reload same screen 579 ms.

## What was slow, and what changed

### 1. The hub server (`hub/server.mjs`): biggest win
**Cause.** Every file went out `Cache-Control: no-store`, uncompressed, streamed with no `Content-Length`. Each screen is its own iframe document, so every frame downloaded the same CSS, JS and fonts again: 7 copies of `icons.js` (95 KB), 6 of `components.css` (104 KB), 5 of the emoji font (142 KB) and 6–7 of each Plix Sans weight. 4.7 MB per load, every load. The server also **leaked a file descriptor** every time a request was cancelled mid-stream (an image swapped for its blob, a frame destroyed while loading): the running process held about 2,600 open files.

**Change.** A small static layer in front of the same routes:
- **Versioned URLs.** When the server sends an HTML page it stamps every local `<link href="….css">`, `<script src="….js">` (and font preload) with `?v=<version>`; when it sends a CSS file it stamps every local `url(…)` (fonts, images). A request whose `?v=` matches the file's current version gets `Cache-Control: public, max-age=31536000, immutable`. The version is the file's size + modified time (for CSS, a hash of the stamped text, so a changed font changes the CSS URL too).
- **HTML is always revalidated** (`no-cache` + ETag → `304`), so **an edit shows on the next reload**: the page comes back with the new `?v=` for whatever changed, and only that file is fetched again. Nothing to clear, no hard reload.
- Anything that can't be stamped (CSS/JS a script adds at runtime): `no-cache` + ETag. Fonts reached without a stamp: 1 day. Images and SVG art: 1 hour + ETag.
- **gzip** for text over 1 KB (icons.js 95 → 20 KB). Compressed copies are kept in memory and rebuilt when the file changes. `Content-Length` on every response; keep-alive is Node's default.
- Text and fonts are held in memory (re-read when the file's mtime or size changes); images, video, PDFs and zips stream from disk, and **a stream is now destroyed when the request closes** (no more leaked descriptors: 17 open files after the full test run).
- **Feedback API untouched** except `GET /api/feedback`, which now sends an ETag (hash of `notes.json`) with `no-cache` and answers `304` with no body when the notes haven't changed. POST and PATCH are unchanged (tested end to end on an isolated copy).

### 2. Frames (`proto.js`, `device.js`)
**Cause.** Boot created all four tab roots at once (plus the next likely page), so five documents parsed, styled and ran their scripts on the same main thread while the first screen was trying to show. "Reload, same screen" on the bench was worse: it let boot load every root, then built the whole saved route again from scratch (about 10 frames, 270 requests) before showing anything.

**Change.**
- Only the tab on screen loads at boot. The other roots are created **lazy** (their frame isn't in the document yet) and load **one at a time in idle time** after the first screen (`requestIdleCallback`, `setTimeout` fallback on Safari). If anything needs one sooner (a tab tap), it starts loading at that moment, so nothing ever waits longer than it did before.
- `switchTab` now waits for the whole stack of the tab it lands on, not just the top page, so a page under the top is always ready to pop to.
- `device.js` "Reload, same screen" keeps every page boot already made at the same URL, takes a preloaded page if there is one, loads the tab on screen (and any full-screen task) first, and leaves the other tabs to idle time.
- `frame.css` (added to every screen page after it loads, and awaited) is now listed once in the shell (`index.html`, `media="not all"`, so it never applies there) and each page reuses that stamped URL: a cache hit instead of one more round trip per frame.
- `wire.js` preloads the **S21 save sheet while the scanner stand-in is up**, so Capture opens it at once (it used to load the sheet's page only after Capture).

### 3. Fonts: checked, no change needed
- **Inter is not fetched.** `fonts.css` maps "Plix Sans" to both the Inter variable files (with `unicode-range`) and the static Plix Sans files; browsers pick the static Plix Sans faces, and the Inter files are never requested (0 requests in every run).
- **Only the weights a screen uses load:** 400, 500, 600 and 700 on the tab roots; 800 only on S12. Plus the emoji subset (Tag avatars).
- `font-display: swap` is already set (and `block` on the emoji face, so a Tag never flashes a fallback emoji). `fonts.css` is generated from `tokens.json`, so it was left alone either way.
- **A preload for the main weights was tried and dropped:** it moved the cold first screen by 19 ms (1,050 → 1,031 ms, noise), because the fonts are found as early from the CSS, and the shell itself draws no text, so the preloads would only add "preloaded but not used" console warnings.

### 4. Images and SVG: checked, no change needed
- The 23 university crests (`S04-university/crests/*.png`, 236 KB in all, 34–80 px) already have `width`, `height` and `decoding="async"`. They are already tightly encoded: a lossless re-save (zlib 9, optimize) gained 0 bytes, and no oxipng/zopfli is installed. Going smaller would mean resizing or palette reduction, which is **lossy: not done, needs the PM's OK** (see "What's left").
- `loading="lazy"` was **not** added: S04 deliberately decodes the crests on screen before the frame counts as ready (so rows never show a crest popping in), and S04 belongs to the paused A–Z rail agent.
- Illustration SVGs are 2–5 KB each. `common.js` fetches each one again to strip its backing sheet; with the new caching that second fetch is a cache hit.

### 5. Runtime
- **The bench's rAF loop never slept**: with any note in `notes.json` (there are 12) it ran every frame forever on the bench document. It now runs only while a pin is on screen or something is highlighted, and sleeps otherwise (`wake()`).
- **The 3 s feedback poll** now revalidates (`cache: 'no-cache'` → a body-less `304`) and skips the redraw when the ETag hasn't changed. It already paused while the tab is hidden.
- **Liquid Glass nav `backdrop-filter`**: checked, nothing to change. Only the capsule and Scan blur (10 px, under the 20 px Safari danger zone). Hidden pages are `visibility: hidden`, so nothing behind them paints or blurs; during a push or pop each page's own bar is hidden (`proto-nonav`) and only the shell's single copy blurs; `.pn-scan.is-gone` is `visibility: hidden`. No double glass anywhere.
- **Tap delay**: checked, nothing to change. Every `button` and tab has `touch-action: manipulation` (`app.css`, `nav.css`, `components.css`, `device.css`, `proto.css`), the top document is `width=device-width`, and tap highlight is transparent. Taps don't wait on a 300 ms delay (verified from code; needs a feel check on the iPhone).
- **Motion**: pushes, pops and fades are WAAPI `transform`/`opacity` on the page wrappers; sheets are CSS `transform` transitions; the nav spring loop (`nav.js`) stops when settled; the S32 download loop stops at 100 %. Dropped frames at 4× CPU are in the table; the sheet's came from loading its page as it opened, which the S21 preload removes for the scan path.
- `.pg { will-change: transform }` on hidden pages was looked at and left: hidden layers draw nothing, and changing it risks a 1 px shift for no measured gain.

## No visual change
Screenshots before and after (light and dark, 402 × 874 at 2×) of S01, S02, S04, S10 Library, S12 pushed document, S30 Explore, S20 scanner stand-in, S21 sheet, S50, S60, plus the bench at phone width: **0 pixels differ in all 22 frames.** The bench at 1280 × 900 differs only in the Notes panel's "N min ago" times (the clock moved between runs; two baseline runs differ the same way). `tokens-brand.css` md5 is still `bef992c232d3146b35d418a95526b0de`. `tokens.json`, the generated CSS and the DS build were not touched. Lint: `node 03_Brand_Identity/shared/design-system/lint.mjs 06_Mobile_App/Prototypes/index.html` → clean (no screen file was touched).

Functional check (Playwright, after the change, both the test copy and the live hub): every tab tapped straight after boot; push and pop in each tab; bench "Reload, same screen" from Me › Settings restores the stack and pops back; a real nav tap; Scan → Capture → S21; first run S01 → S02 → S03 → S04 → Explore and all tabs; theme switch to dark rebuilds every tab. 0 console errors throughout.

## Exact lines touched in shared files (for the paused agents to rebase)

**`Prototypes/proto.js`** (nav clone code not touched)
- L102 `create(id, p, kind = 'page', lazy = false)`: new `lazy` parameter.
- L112 `if (!lazy) pagesEl.appendChild(wrap);`
- L114 `e.ready = new Promise(` → `const ready = new Promise(`
- L119–120 new: `e.ready` getter that adds a lazy page's frame to the document the first time it's awaited.
- L124–129 new: `idleLoad()`.
- L134 (`prep`) `frame.css` href: `($('link[data-frame-css]') || {}).href || new URL('frame.css', location.href).href`.
- L373 (`switchTab`) `await b.ready;` → `await Promise.all(tabs[k].map((x) => x.ready));`
- L686–687 (`boot`, first run) roots created lazy + `idleLoad();`
- L691 (`boot`) `create(ROOTS_OF[k], {}, 'page', k !== tab)`
- L693 (`boot`) `… next(tabTop()); idleLoad();`
- L747 (`API`) adds `idleLoad`.

**`Prototypes/wire.js`**
- L173–174 (`scanStart`): `const v = …` moved above the scanner, plus `A.preload('S21', v ? { v } : {});`. Old L175 (`const v`) removed.

**`Prototypes/device.js`** (not contested)
- L57–75 `restoreRoute`: reuse, lazy other tabs, `A.idleLoad()`.
- L236 `drawHl()` calls `wake()`.
- L341–344 `poll`: ETag, `cache: 'no-cache'`, skip redraw when unchanged.
- L410 `drawPins` ends `tick(); wake();`
- L458–462 the rAF loop sleeps (`looping`, `wake()`, `loop()`).

**`Prototypes/index.html`** L19: `<link rel="stylesheet" href="frame.css" media="not all" data-frame-css>`.

**`hub/server.mjs`**: imports `zlib`, `crypto`; new static layer (`load`, `stamp`, `version`, `policy`, `sendFile`) before the feedback section; `GET /api/feedback` ETag/304; the `/f/` branch ends in `sendFile(…)` instead of `createReadStream(file).pipe(res)`.

**`hub/hub.config.json`**: App screens section lists `Prototypes/README.md` and this file.

**Not touched:** `_shared/nav.css`, `_shared/nav.js`, anything in `S04-university/`, the DS (`tokens*.css`, `components.css`, `fonts.css`, `tokens.json`), `proto.css`, `frame.css`.

## Notes for whoever edits next
- **The server stamps references at send time.** Keep `<link>`/`<script>` paths relative and without a query (as they all are), and they'll be cache-busted for free. A script that adds a stylesheet at runtime gets `no-cache` (one 304 per use); if it's on a hot path, list it in the shell like `frame.css`.
- **Lazy tabs.** `create(id, p, kind, true)` makes a page that loads the first time anything reads `e.ready`. Always `await e.ready` before `show()`ing a page (that was already the rule).
- If an image changes and Mikky doesn't see it, it's the 1-hour image cache: a hard reload fixes it, or rename the file.

## What's left
- **Needs a real iPhone check:** the feel of taps (no delay), sheet rise and push on device, and Safari's memory with 6–7 frames. Desktop throttling models a slow CPU, not the phone's GPU or memory.
- **Crests could be about 29 % smaller** (236 → 167 KB, measured in memory) by resizing them to 64 px, 2× their 32 px box; palette quantising would save more. Both are lossy, so they **need the PM's OK**. S04 only, so it's low priority.
- The bench still polls `drawPins` and the key hook once a second (each walks the visible frames). Cheap, but it could follow DOM changes instead.
- Each screen page still parses its CSS (≈ 220 KB of tokens + components) per frame. Caching makes it a memory hit, but the parse remains: a per-screen critical CSS or a shared constructable stylesheet would be the next step if first-screen time matters more.
- The first cold load is dominated by the emoji font (142 KB) and four Plix Sans weights (≈ 150 KB), which `fonts.ready` waits for before a page is revealed. A smaller emoji subset is a DS decision.

## How to re-measure
The scripts lived in `Clastro Studio/tools/` (`plix-perf*.mjs`) during the pass and were removed after it, per the workspace rule. Method: a fresh Chromium context per run, `localStorage['plix-proto-v1']` set to the week-later student, CDP `Emulation.setCPUThrottlingRate {rate: 4}` and `Network.emulateNetworkConditions {latency: 60, download: 9 Mbps, upload: 1.5 Mbps}`, a `devtools.timeline` trace for long tasks, and a 10 ms poll on `PlixProto.api.current()` for "revealed + proto-in".

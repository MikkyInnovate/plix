# n043 · S02 entrance, 3 versions

Page: http://localhost:10012/f/06_Mobile_App/Prototypes/versions/n043-s02-entrance/index.html (`index.html`, `bench.css`, `bench.js`, `reveal.js`). Runs on the real S02 page in a 402 x 874 phone. Nothing outside this folder changed.

Only the cards animate. The text (heading, sub-line, search, Popular, footer) never moves; it only rides the page's existing fade from the splash (`A.swap ... { fade: true }`, 300 ms `tab-switch`), same as today.

## To ship
Replace the whole `REVEAL.S02` in `Prototypes/wire.js` with one block below. Each is self-contained.

### A · Stickers land (top pick)
Grey cards are there from the first frame; only the stickers settle in, row by row. Stickers use `motion-sticker-settle` (the DS sticker token, overshoot included) over `scale`/`rotate`, opacity on `motion-state-change`. Settled at 880 ms.

```js
  REVEAL.S02 = (e, d, w) => {
    if (e.p.v === 'edit' || A.reduce()) return;
    const css = w.getComputedStyle(d.documentElement), tok = (n) => css.getPropertyValue(`--plix-${n}`).trim(), num = (n) => parseFloat(tok(n));
    const settle = num('motion-sticker-settle-duration'), curve = tok('motion-sticker-settle-easing'), fade = num('motion-state-change-duration');
    const edge = d.querySelector('[data-fold]')?.getBoundingClientRect().bottom ?? Infinity;
    d.querySelectorAll('.s02-grid > li').forEach((li, i) => {
      if (li.getBoundingClientRect().top >= edge) return;
      const art = li.querySelector('.s02-tile__art'); if (!art) return;
      const delay = 100 + Math.floor(i / 2) * 40 + (i % 2) * 20; // no stagger token exists
      art.animate([{ scale: 1.22, rotate: '-6deg' }, { scale: 1, rotate: '0deg' }], { duration: settle, delay, easing: curve, fill: 'backwards' });
      art.animate([{ opacity: 0 }, { opacity: 1 }], { duration: fade, delay, easing: 'linear', fill: 'backwards' });
    });
  };
```

### B · Bloom
Cards open out from the middle of the visible grid (delay by distance from the centre), scale 0.92 and a small drift, spring `nav-lens-trail`. Settled at 674 ms.

```js
  REVEAL.S02 = (e, d, w) => {
    if (e.p.v === 'edit' || A.reduce()) return;
    const css = w.getComputedStyle(d.documentElement), num = (n) => parseFloat(css.getPropertyValue(`--plix-${n}`));
    const zeta = num('spring-nav-lens-trail-damping'), om = (2 * Math.PI) / (num('spring-nav-lens-trail-response') / 1000), wd = om * Math.sqrt(1 - zeta * zeta), T = 5 / (zeta * om);
    const pts = Array.from({ length: 40 }, (_, i) => { const t = (i / 39) * T; return (1 - Math.exp(-zeta * om * t) * (Math.cos(wd * t) + (zeta * om / wd) * Math.sin(wd * t))).toFixed(4); });
    pts[39] = '1';
    const curve = `linear(${pts.join(', ')})`, easing = w.CSS.supports('animation-timing-function', curve) ? curve : css.getPropertyValue('--plix-motion-container-easing').trim();
    const fade = num('motion-state-change-duration'), edge = d.querySelector('[data-fold]')?.getBoundingClientRect().bottom ?? Infinity;
    const lis = [...d.querySelectorAll('.s02-grid > li')].filter((li) => li.getBoundingClientRect().top < edge);
    const cen = lis.map((li) => { const r = li.getBoundingClientRect(); return [r.left + r.width / 2, (r.top + Math.min(r.bottom, edge)) / 2]; });
    const cx = cen.reduce((s, c) => s + c[0], 0) / cen.length, cy = cen.reduce((s, c) => s + c[1], 0) / cen.length;
    const dist = cen.map(([x, y]) => Math.hypot(x - cx, y - cy)), far = Math.max(...dist, 1);
    lis.forEach((li, i) => {
      const [x, y] = cen[i], delay = 100 + (dist[i] / far) * 220; // no stagger token exists
      li.animate([{ transform: `translate(${(cx - x) * 0.12}px, ${(cy - y) * 0.12}px) scale(0.92)` }, { transform: 'none' }], { duration: T * 1000, delay, easing, fill: 'backwards' });
      li.animate([{ opacity: 0 }, { opacity: 1 }], { duration: fade, delay, easing: 'linear', fill: 'backwards' });
    });
  };
```

### C · Folders
Top row stays still; the rows below start tucked under it and fan out downward in one movement, spring `nav-lens-trail`, stickers fade in only once their row is nearly out so no sliver of art shows. Settled at 520 ms.

```js
  REVEAL.S02 = (e, d, w) => {
    if (e.p.v === 'edit' || A.reduce()) return;
    const css = w.getComputedStyle(d.documentElement), num = (n) => parseFloat(css.getPropertyValue(`--plix-${n}`));
    const zeta = num('spring-nav-lens-trail-damping'), om = (2 * Math.PI) / (num('spring-nav-lens-trail-response') / 1000), wd = om * Math.sqrt(1 - zeta * zeta), T = 5 / (zeta * om);
    const pts = Array.from({ length: 40 }, (_, i) => { const t = (i / 39) * T; return (1 - Math.exp(-zeta * om * t) * (Math.cos(wd * t) + (zeta * om / wd) * Math.sin(wd * t))).toFixed(4); });
    pts[39] = '1';
    const curve = `linear(${pts.join(', ')})`, easing = w.CSS.supports('animation-timing-function', curve) ? curve : css.getPropertyValue('--plix-motion-container-easing').trim();
    const fade = num('motion-state-change-duration'), edge = d.querySelector('[data-fold]')?.getBoundingClientRect().bottom ?? Infinity;
    const lis = [...d.querySelectorAll('.s02-grid > li')].filter((li) => li.getBoundingClientRect().top < edge);
    const top0 = Math.min(...lis.map((li) => li.getBoundingClientRect().top));
    const tops = [...new Set(lis.map((li) => Math.round(li.getBoundingClientRect().top)))].sort((a, b) => a - b);
    lis.forEach((li) => {
      const t = li.getBoundingClientRect().top, row = tops.indexOf(Math.round(t)), delay = 140, run = T * 1000;
      // paint order for the run only, so each row slides out from under the one above; no layout effect, and it ends with the animation
      li.animate([{ zIndex: 20 - row }, { zIndex: 20 - row }], { duration: run + delay, fill: 'backwards' });
      if (row === 0) return;
      li.animate([{ transform: `translateY(${top0 - t}px)` }, { transform: 'none' }], { duration: run, delay, easing, fill: 'backwards' });
      li.animate([{ opacity: 0 }, { opacity: 1 }], { duration: fade / 2, delay, easing: 'linear', fill: 'backwards' });
      // the sticker waits until its row is nearly out from under the one above, so no sliver of it ever shows during the fan
      li.querySelector('.s02-tile__art')?.animate([{ opacity: 0 }, { opacity: 1 }], { duration: fade, delay: delay + 180, easing: 'linear', fill: 'backwards' });
    });
  };
```

## Rules kept
- Transform and opacity only (A uses the separate `scale` / `rotate` on the art so `tileKit`'s `transform` is untouched). `fill: 'backwards'` only, so nothing stays on the elements. Only cards above the fold animate. Reduced motion: `A.reduce()` returns early, no entrance. Cards stay tappable throughout, no input lock.
- C also holds `z-index` for the length of the run so each row can slide out from under the one above. Paint order only, no layout effect, and it ends with the animation. Separate animation, so the transform stays on the compositor.

## Tokens
- Stagger constants (A's row and column offset, B's distance-to-delay, C's 180 ms sticker wait, the start delays) have no DS token. Add one if a version ships; log it in `shared/TOKEN-REQUESTS.md`.
- `nav-lens-trail` (B, C) is a nav-only spring in the DS, the same borrowing `tileKit` and today's `REVEAL.S02` already do. A needs no spring. The DS line "No entrance animations on content" still stands in the skill; this screen is Mikky's explicit exception.

## Unfinished
- Not felt on a real phone. Taps on this bench use a small stand-in for `SETUP.S02` (picks and redraw, no press springs), so the press feel is the app's, not shown here. Dark mode not built on this bench.

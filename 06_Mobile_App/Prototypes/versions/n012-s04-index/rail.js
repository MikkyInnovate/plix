/* n012 · S04 letter index · three versions. Runs inside the live S04 page (needs window.S04 and #s04-list); the bench injects it after rail.css.
   Config: window.N12CFG = { ver: 'a' | 'b' | 'c', slow: 1 | 4, reduce: bool } (set by the bench before this loads).

   A · Section index (iOS Contacts, refined): sticky letter headers; a thin rail; touch or drag scrubs section by section; the letter under the finger
       swells, a glass bubble beside the thumb snaps from letter to letter on a spring and rolls its glyph in the direction of travel; a tick per letter.
   B · Magnifier: letters near the finger swell and arc away from the edge like a dock, the rest squeeze up a little (never touching);
       a glass lens sits behind the letter under the finger; the list glides continuously with the finger (a spring on the scroll), not in steps.
   C · Letter thumb: nothing at rest, rows keep their full width. Scrolling shows a small glass thumb on the edge carrying the current letter.
       Grab it: it lifts beside the thumb, the A–Z map fades in where it sat, and the list follows the finger 1:1. It tucks away 1.5 s after you stop.

   Shared: the letters come from the real keys (the name without "University of"); the jump target is the first row of that letter, just under the
   pinned search. The rail is a role="slider" (one tab stop, arrows / Home / End / PageUp / PageDown / a letter key; TalkBack swipe up and down),
   hidden while search results show. Springs are Apple's response + damping, integrated per frame, re-targeted from the live value (interruptible).
   Reduce motion: every spring snaps, fades are 150 ms linear opacity, B and C fall back to A's static bubble behaviour, jumps are instant.
   Haptic: navigator.vibrate(5) on each new letter during a drag (Flutter: HapticFeedback.selectionClick()). Never on keyboard. */
(() => {
  'use strict';
  const W = window, D = document, V = W.S04;
  if (!V || W.N12) return;
  const CFG = Object.assign({ ver: 'a', slow: 1, reduce: false }, W.N12CFG || {});
  const ver = CFG.ver;
  const sysRM = matchMedia('(prefers-reduced-motion: reduce)');
  const RM = () => !!CFG.reduce || sysRM.matches;
  const SLOW = () => CFG.slow || 1;
  const EASE_OUT = 'cubic-bezier(0.23, 1, 0.32, 1)';
  const $ = (s, r = D) => r.querySelector(s);
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const norm = (s) => String(s).normalize('NFD').replace(/[̀-ͯ⁠]/g, '');
  const px0 = (name) => parseFloat(getComputedStyle(D.documentElement).getPropertyValue(name)) || 0;
  // the two composed sizes (custom properties come back unresolved, so they're summed here from the same tokens as rail.css)
  const px = (name) => name === '--n12-hit' ? px0('--plix-space-9') + px0('--plix-space-5') : name === '--n12-gutter' ? px0('--plix-space-9') : px0(name);

  const sc = $('.s1-scroll'), stick = $('.s04-stick'), host = $('#s04-list');
  D.body.classList.add('n12', `n12--${ver}`);
  D.body.classList.toggle('n12-rm', RM());
  D.body.style.setProperty('--n12-slow', SLOW());
  const stat = W.N12 = { ver, ticks: 0, letters: [], cur: 0, active: -1, held: false };

  // ---------- springs (Apple: response = seconds to target, damping 1 = no overshoot). One rAF loop drives all of them. ----------
  const live = new Set(); let raf = 0, last = 0;
  const sp = (x) => ({ x, v: 0, to: x, k: 0, c: 0 });
  function go(s, to, response = 0.3, damping = 1) {
    if (RM()) return snap(s, to);
    s.to = to; s.k = (2 * Math.PI / response) ** 2; s.c = (4 * Math.PI * damping) / response; live.add(s); kick();
  }
  function snap(s, to) { s.x = s.to = to; s.v = 0; live.delete(s); kick(); }
  function kick() { if (!raf) { last = performance.now(); raf = requestAnimationFrame(frame); } }
  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000) / SLOW(); last = now;
    const n = Math.max(1, Math.ceil(dt * 240)), h = dt / n;
    for (const s of live) {
      for (let i = 0; i < n; i++) { s.v += (-s.k * (s.x - s.to) - s.c * s.v) * h; s.x += s.v * h; }
      if (Math.abs(s.x - s.to) < 0.002 * Math.max(1, Math.abs(s.to)) + 0.01 && Math.abs(s.v) < 0.05 * Math.max(1, Math.abs(s.to))) { s.x = s.to; s.v = 0; live.delete(s); }
    }
    render();
    raf = live.size ? requestAnimationFrame(frame) : 0;
  }
  // a fade that starts from what's on screen (cancel after reading), so a quick re-touch never jumps
  function fade(el, on, { from = 0.86, out = 0.94 } = {}) {
    const cs = getComputedStyle(el), o0 = +cs.opacity, t0 = cs.transform;
    el.getAnimations().forEach((a) => a.cancel());
    const rm = RM();
    const to = on ? { opacity: 1, transform: 'none' } : { opacity: 0, transform: rm ? 'none' : `scale(${out})` };
    const start = { opacity: o0, transform: rm ? 'none' : (o0 < 0.01 && on ? `scale(${from})` : t0) };
    el.animate([start, to], { duration: (rm ? 150 : on ? 180 : 150) * SLOW(), easing: rm ? 'linear' : EASE_OUT, fill: 'forwards' });
  }
  const tick = () => { stat.ticks++; try { navigator.vibrate?.(5); } catch (e) { /* not allowed yet */ } };

  // ---------- sections ----------
  let secs = [];      // [{ L, el, n }]
  let searching = false;
  const letterOf = (row) => { const u = V.uById(row.dataset.id); return u ? norm(u.key).charAt(0).toUpperCase() : ''; };
  function decorate() {
    const inner = $('.s04-list', host);
    searching = !inner || !!host.querySelector('.s04-count, .s04-none');
    if (!searching) {
      const rows = [...inner.querySelectorAll('.s04-row[data-id]')];
      if (ver === 'a' && !inner.querySelector('.n12-sec')) {
        const keep = sc.scrollTop;
        let sec = null, L0 = '';
        for (const r of rows) {
          const L = letterOf(r);
          if (L !== L0) { L0 = L; sec = D.createElement('div'); sec.className = 'n12-sec'; sec.dataset.l = L; sec.setAttribute('role', 'presentation');
            sec.innerHTML = `<p class="n12-sec__h" aria-hidden="true">${L}</p>`; inner.appendChild(sec); }
          sec.appendChild(r);
        }
        if (sc.scrollTop !== keep) sc.scrollTop = keep; // the list re-drew (a pick): keep the place before anything paints
      }
      const next = [];
      if (ver === 'a') inner.querySelectorAll('.n12-sec').forEach((s) => next.push({ L: s.dataset.l, el: s, n: s.querySelectorAll('.s04-row').length }));
      else for (const r of rows) { const L = letterOf(r); if (!next.length || next[next.length - 1].L !== L) next.push({ L, el: r, n: 0 }); next[next.length - 1].n++; }
      secs = next;
    }
    setSearching(searching);
    if (!searching) { build(); measure(); spy(); }
  }

  // ---------- the rail ----------
  const rail = D.createElement('div');
  rail.className = 'n12-rail';
  rail.setAttribute('role', 'slider');
  rail.setAttribute('aria-orientation', 'vertical');
  rail.setAttribute('aria-label', 'Jump to letter');
  rail.tabIndex = 0;
  rail.innerHTML = `${ver === 'b' ? '<div class="n12-lens" aria-hidden="true"><div class="n12-lens__in n12-glass"></div></div>' : ''}<div class="n12-col" aria-hidden="true"></div>` +
    (ver === 'c' ? '<div class="n12-thumb" aria-hidden="true"><div class="n12-thumb__mid"><div class="n12-thumb__in n12-glass"><span class="n12-thumb__l"></span></div></div></div>' : '');
  // DOM order: search field, then the rail, then the rows (it's fixed, so it can live inside the pinned search and still sit on the screen edge)
  stick.appendChild(rail);
  const col = $('.n12-col', rail);
  const bub = D.createElement('div');
  bub.className = 'n12-bub'; bub.setAttribute('aria-hidden', 'true');
  bub.innerHTML = '<div class="n12-bub__in n12-glass"><span class="n12-bub__l"></span></div>';
  stick.appendChild(bub);
  const bubIn = $('.n12-bub__in', bub);
  const lens = $('.n12-lens', rail), lensIn = lens && $('.n12-lens__in', lens);
  const thumb = $('.n12-thumb', rail), thumbIn = thumb && $('.n12-thumb__in', thumb), thumbL = thumb && $('.n12-thumb__l', thumb);

  let els = [], letters = '';
  function build() {
    const ls = secs.map((s) => s.L).join('');
    if (ls === letters) return;
    letters = ls; stat.letters = secs.map((s) => s.L);
    col.innerHTML = secs.map((s) => `<span class="n12-l">${s.L}</span>`).join('');
    els = [...col.children].map((el) => ({ el, dx: sp(0), dy: sp(0), s: sp(1) }));
    rail.setAttribute('aria-valuemin', '0');
    rail.setAttribute('aria-valuemax', String(secs.length - 1));
  }

  // geometry, in viewport (= phone screen) px. The column sits in the list area under the pinned search, centred, and always below where the
  // search sits at rest, so it never touches the field (no ride, no jump when the header scrolls away).
  const G = { top: 0, h: 0, p: 16, colTop: 0, colH: 0, right: 0 };
  function measure() {
    if (!secs.length) return;
    const s = sc.getBoundingClientRect(), gap = px('--plix-space-4'), stickH = stick.offsetHeight;
    D.body.style.setProperty('--n12-stick-h', `${stickH}px`);
    const head = $('.s04-head'); // (a sticky element's offsetTop includes its stuck offset, so measure from the header above it)
    const restBottom = s.top + head.offsetTop + head.offsetHeight + stickH; // the search's bottom edge with the page at the top
    const r0 = restBottom + gap, r1 = s.bottom - gap, n = secs.length;
    G.p = Math.min(px('--plix-space-6') || 16, Math.floor((r1 - r0) / n));
    G.colH = G.p * n; G.top = r0; G.h = r1 - r0;
    G.colTop = Math.round(r0 + (r1 - r0 - G.colH) / 2);
    G.right = D.documentElement.clientWidth;
    Object.assign(rail.style, { top: `${G.top}px`, height: `${G.h}px` });
    Object.assign(col.style, { top: `${G.colTop - G.top}px`, height: `${G.colH}px` });
    els.forEach((o, i) => { o.el.style.top = `${i * G.p}px`; o.el.style.height = `${G.p}px`; });
    knots();
    render();
  }

  // scroll targets: section i's first row (A: its header) just under the pinned search
  function targetOf(i) {
    // layout offsets, not getBoundingClientRect: the page's own FLIP moves rows with transforms right after a search is cleared
    let el = secs[i].el, y = 0;
    while (el && el !== sc) { y += el.offsetTop; el = el.offsetParent; }
    return clamp(Math.round(y - stick.offsetHeight), 0, sc.scrollHeight - sc.clientHeight); // flush under the search (its own 8 dp padding is the gap): no sliver of the row above
  }
  // B and C map a position on the column (t, 0..1, letter i's centre at i / (n-1)) to a scroll offset and back. Letters whose section can't reach
  // the top (the last few) share the final stretch, so the map stays continuous and the thumb reaches the end with the list.
  let K = [];
  function knots() {
    const n = secs.length, max = sc.scrollHeight - sc.clientHeight;
    K = [];
    for (let i = 0; i < n; i++) { const y = targetOf(i); if (y >= max - 0.5) break; K.push([n > 1 ? i / (n - 1) : 0, y]); }
    K.push([1, max]);
    if (K[0][0] > 0) K.unshift([0, 0]);
  }
  function tToScroll(t) {
    for (let i = 1; i < K.length; i++) if (t <= K[i][0]) { const [t0, y0] = K[i - 1], [t1, y1] = K[i]; return y0 + (t1 > t0 ? (t - t0) / (t1 - t0) : 0) * (y1 - y0); }
    return K[K.length - 1][1];
  }
  function scrollToT(y) {
    for (let i = 1; i < K.length; i++) if (y <= K[i][1]) { const [t0, y0] = K[i - 1], [t1, y1] = K[i]; return t0 + (y1 > y0 ? (y - y0) / (y1 - y0) : 0) * (t1 - t0); }
    return 1;
  }
  const n1 = () => Math.max(1, secs.length - 1);

  // ---------- state shared by the versions ----------
  let drag = null;         // { id, grab }
  let active = -1;         // the letter under the finger / keyboard
  let kbd = false;         // keyboard is driving
  const bubY = sp(0); let bubOn = false;
  const lensX = sp(0), lensY = sp(0); let lensOn = false;
  const thumbY = sp(0), lift = sp(0); let thumbOn = false, hideT = 0;
  const scrollS = sp(0); let scrollOn = false;
  const useBubble = () => ver === 'a' || RM() || kbd && ver !== 'b';

  function setActive(i, haptic) {
    if (i === active) return;
    const dir = i > active ? 1 : -1, had = active >= 0;
    if (active >= 0 && els[active]) els[active].el.classList.remove('is-on');
    active = i; stat.active = i;
    if (i >= 0 && els[i]) els[i].el.classList.add('is-on');
    if (i < 0) return;
    rail.setAttribute('aria-valuenow', String(i));
    rail.setAttribute('aria-valuetext', `${secs[i].L}, ${secs[i].n} ${secs[i].n === 1 ? 'university' : 'universities'}`);
    if (had && haptic) tick();
    if (useBubble()) bubLetter(secs[i].L, had && bubOn ? dir : 0);
    if (thumbL) thumbL.textContent = secs[i].L;
  }
  // the bubble's glyph rolls in the direction of travel (A → B rolls up), 160 ms; first show and Reduce motion swap in place
  function bubLetter(L, dir) {
    const box = bubIn;
    const old = [...box.querySelectorAll('.n12-bub__l')];
    if (!dir || RM()) { old.forEach((o) => o.remove()); box.insertAdjacentHTML('beforeend', `<span class="n12-bub__l">${L}</span>`); return; }
    const prev = old[old.length - 1];
    const nu = D.createElement('span'); nu.className = 'n12-bub__l'; nu.textContent = L; box.appendChild(nu);
    const d = px('--plix-space-6') * dir, o = { duration: 160 * SLOW(), easing: EASE_OUT };
    if (prev) { prev.getAnimations().forEach((a) => a.finish()); const a = prev.animate([{ transform: 'none', opacity: 1 }, { transform: `translateY(${-d}px)`, opacity: 0 }], { ...o, fill: 'forwards' }); a.onfinish = () => prev.remove(); }
    old.slice(0, -1).forEach((x) => x.remove());
    nu.animate([{ transform: `translateY(${d}px)`, opacity: 0 }, { transform: 'none', opacity: 1 }], o);
  }
  const letterY = (i) => G.colTop + (i + 0.5) * G.p;
  function showBubble(i) {
    const y = letterY(i);
    if (!bubOn) { snap(bubY, y); bubOn = true; fade(bubIn, true); }
    else go(bubY, y, 0.2, 1);
  }
  function hideBubble() { if (!bubOn) return; bubOn = false; fade(bubIn, false); }

  // ---------- render: every frame a spring moves ----------
  function render() {
    if (!secs.length) return;
    const R = G.right;
    // bubble: 64 dp, its right edge 12 dp left of the rail's hit area, centred on the letter
    const bs = px('--plix-space-13');
    bub.style.transform = `translate3d(${R - px('--n12-hit') - px('--plix-space-5') - bs}px, ${bubY.x - bs / 2}px, 0)`;
    for (const o of els) {
      if (ver === 'a') o.el.style.transform = o.s.x !== 1 ? `scale(${o.s.x})` : '';
      else if (ver === 'b') o.el.style.transform = (o.dx.x || o.dy.x || o.s.x !== 1) ? `translate3d(${o.dx.x}px, ${o.dy.x}px, 0) scale(${o.s.x})` : '';
    }
    if (lens) lens.style.transform = `translate3d(${lensX.x}px, ${lensY.x}px, 0)`; // rail coordinates (its centre; the margins centre it)
    if (thumb) {
      thumb.style.transform = `translate3d(0, ${thumbY.x - G.top - px('--plix-space-10') / 2}px, 0)`;
      thumbIn.style.transform = lift.x ? `translate3d(${-px('--plix-space-11') * lift.x}px, 0, 0) scale(${1 + 0.5 * lift.x})` : '';
    }
    if (scrollOn) { sc.scrollTop = scrollS.x; if (!live.has(scrollS)) scrollOn = false; }
  }

  // ---------- A ----------
  const A = {
    at(y, first) {
      const i = clamp(Math.floor((y - G.colTop) / G.p), 0, secs.length - 1);
      if (i !== active || first) {
        const prev = active;
        setActive(i, !first);
        if (prev >= 0 && els[prev] && prev !== i) go(els[prev].s, 1, 0.25, 1);
        if (!RM()) go(els[i].s, 1.5, 0.22, 0.75); // a little life on the swell: the finger just landed on it
        sc.scrollTop = targetOf(i); // instant, as iOS: the list is where the finger is
        showBubble(i);
      }
    },
    end() { if (active >= 0 && els[active]) go(els[active].s, 1, 0.3, 1); hideBubble(); },
  };

  // ---------- B ----------
  const B = { S: 2.2, sigma: 1.1, squeeze: 0.86, bulge: 44 };
  // Dock layout: each letter takes p x (squeeze .. S) of height by how close it is to the finger (a Gaussian), stacked in order, then the stack
  // is shifted so the point under the finger stays under the finger. Near letters swell and push apart, far ones squeeze a little (never overlap).
  function dock(yc) {
    const n = secs.length, p = G.p, g = [], y = [];
    let acc = 0;
    for (let j = 0; j < n; j++) {
      const d = ((j + 0.5) * p - yc) / p; g[j] = Math.exp(-(d * d) / (2 * B.sigma * B.sigma));
      const h = p * (B.squeeze + (B.S - B.squeeze) * g[j]); y[j] = acc + h / 2; acc += h;
    }
    // where the finger's point lands in the new stack (between the two letters around it), then anchor it
    const f = clamp((yc - p / 2) / p, 0, n - 1), j0 = Math.floor(f), j1 = Math.min(n - 1, j0 + 1), fr = f - j0;
    const shift = yc - (y[j0] + (y[j1] - y[j0]) * fr);
    return { g, y: y.map((v) => v + shift) };
  }
  B.at = (y, first) => {
    if (RM()) return A.at(y, first); // Reduce motion: no swell, A's static bubble and instant jumps
    const n = secs.length, H = G.colH, p = G.p, yc = clamp(y - G.colTop, p / 2, H - p / 2);
    const t = clamp((yc - p / 2) / (H - p), 0, 1), i = Math.round(t * n1());
    setActive(i, !first);
    const L = dock(yc);
    for (let j = 0; j < n; j++) {
      const o = els[j], base = (j + 0.5) * p;
      go(o.dx, -B.bulge * L.g[j], 0.24, 0.9); go(o.dy, L.y[j] - base, 0.24, 0.9); go(o.s, 1 + (B.S - 1) * L.g[j], 0.24, 0.9);
    }
    // the lens: behind the letter under the finger, at that letter's target place (rail coordinates)
    const lx = px('--n12-hit') - px('--n12-gutter') / 2 - B.bulge * L.g[i];
    const ly = G.colTop - G.top + L.y[i];
    if (!lensOn) { snap(lensX, lx); snap(lensY, ly); lensOn = true; fade(lensIn, true, { from: 0.6 }); }
    else { go(lensX, lx, 0.2, 1); go(lensY, ly, 0.2, 1); }
    // the list glides with the finger: a critically damped spring on the scroll offset, re-targeted every move
    if (!scrollOn) { snap(scrollS, sc.scrollTop); scrollOn = true; }
    go(scrollS, tToScroll(t), 0.22, 1);
  };
  B.end = () => {
    if (RM()) return A.end();
    for (const o of els) { go(o.dx, 0, 0.36, 0.86); go(o.dy, 0, 0.36, 0.86); go(o.s, 1, 0.36, 0.86); }
    if (lensOn) { lensOn = false; fade(lensIn, false, { out: 0.7 }); }
  };

  // ---------- C ----------
  const C = {};
  const thumbRange = () => [G.colTop + G.p / 2, G.colTop + G.colH - G.p / 2];
  function placeThumbFromScroll() {
    if (!secs.length || drag || kbd) return;
    const [a, b] = thumbRange(), t = scrollToT(sc.scrollTop);
    snap(thumbY, a + t * (b - a));
    setActive(clamp(Math.round(t * n1()) || 0, 0, secs.length - 1), false);
  }
  function thumbShow() {
    clearTimeout(hideT);
    if (!thumbOn) { thumbOn = true; thumb.classList.add('is-on'); }
  }
  function thumbHideLater(ms = 1500) { clearTimeout(hideT); hideT = setTimeout(() => { if (drag || kbd) return; thumbOn = false; thumb.classList.remove('is-on'); }, ms * SLOW()); }
  C.start = (e) => {
    drag.grab = e.clientY - thumbY.x;
    rail.classList.add('is-held'); thumb.classList.add('is-held');
    go(lift, 1, 0.3, 0.8); // it lifts out from under the finger, a touch of overshoot
  };
  C.at = (y) => {
    const [a, b] = thumbRange(), cy = clamp(y - (drag ? drag.grab : 0), a, b);
    snap(thumbY, cy); // 1:1 with the finger (respecting where it was grabbed)
    const t = (cy - a) / (b - a || 1);
    setActive(Math.round(t * n1()), true);
    sc.scrollTop = tToScroll(t);
  };
  C.end = () => {
    rail.classList.remove('is-held'); thumb.classList.remove('is-held');
    go(lift, 0, 0.3, 1);
    thumbHideLater();
  };

  const IMPL = { a: A, b: B, c: C }[ver];

  // ---------- pointer: touch, pen and mouse; capture keeps the drag when the finger leaves the rail ----------
  const target = ver === 'c' ? thumb : rail;
  target.addEventListener('pointerdown', (e) => {
    if (drag || searching || (e.pointerType === 'mouse' && e.button !== 0)) return;
    if (ver === 'c' && !thumbOn) return;
    e.preventDefault(); // no focus ring, no text selection, no scroll
    try { target.setPointerCapture(e.pointerId); } catch (x) { /* synthetic */ }
    if (kbd) endKbd();
    measure();
    drag = { id: e.pointerId, grab: 0 }; stat.held = true;
    rail.classList.add('is-held');
    if (ver === 'c') { C.start(e); C.at(e.clientY); }
    else IMPL.at(e.clientY, true);
  });
  target.addEventListener('pointermove', (e) => {
    if (!drag || e.pointerId !== drag.id) return;
    IMPL.at(e.clientY, false);
  });
  const up = (e) => {
    if (!drag || (e && e.pointerId !== drag.id)) return;
    drag = null; stat.held = false;
    rail.classList.remove('is-held');
    IMPL.end();
    if (ver !== 'c') { if (active >= 0 && els[active]) els[active].el.classList.remove('is-on'); active = -1; stat.active = -1; spy(); }
  };
  target.addEventListener('pointerup', up);
  target.addEventListener('pointercancel', up);
  target.addEventListener('lostpointercapture', up);

  // ---------- keyboard: a vertical slider. Arrows move one letter, PageUp/Down five, Home/End the ends, a letter key jumps to it.
  // Keyboard changes never animate (a jump, a static bubble), and never buzz. ----------
  function kbdGo(i) {
    i = clamp(i, 0, secs.length - 1);
    if (!kbd) { kbd = true; rail.classList.add('is-kbd'); if (ver === 'c') { thumbShow(); } }
    setActive(i, false);
    sc.scrollTop = targetOf(i);
    if (ver === 'a' || ver === 'c' || RM()) {
      if (ver === 'c') { const [a, b] = thumbRange(); snap(thumbY, a + (i / n1()) * (b - a)); snap(lift, 1); }
      else { if (!bubOn) { bubOn = true; bubIn.getAnimations().forEach((a) => a.cancel()); bubIn.style.opacity = 1; } snap(bubY, letterY(i)); bubLetter(secs[i].L, 0); }
    } else {
      // B: the magnifier shape, snapped (no motion)
      B.at(letterY(i), true);
      for (const o of els) { snap(o.dx, o.dx.to); snap(o.dy, o.dy.to); snap(o.s, o.s.to); }
      snap(lensX, lensX.to); snap(lensY, lensY.to); lensIn.getAnimations().forEach((a) => a.cancel()); lensIn.style.opacity = 1;
      scrollOn = false; live.delete(scrollS); sc.scrollTop = targetOf(i);
    }
    kick();
  }
  function endKbd() {
    if (!kbd) return;
    kbd = false; rail.classList.remove('is-kbd');
    if (bubOn) { bubOn = false; bubIn.getAnimations().forEach((a) => a.cancel()); bubIn.style.opacity = ''; }
    if (ver === 'b' && !RM()) { for (const o of els) { snap(o.dx, 0); snap(o.dy, 0); snap(o.s, 1); } lensOn = false; lensIn.getAnimations().forEach((a) => a.cancel()); lensIn.style.opacity = ''; }
    if (ver === 'c') { snap(lift, 0); thumbHideLater(0); }
    if (active >= 0 && els[active]) els[active].el.classList.remove('is-on');
    active = -1; spy();
  }
  rail.addEventListener('keydown', (e) => {
    if (searching || !secs.length) return;
    const cur = kbd && active >= 0 ? active : stat.cur;
    const map = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1, PageDown: 5, PageUp: -5 };
    let i = null;
    if (e.key in map) i = cur + map[e.key];
    else if (e.key === 'Home') i = 0;
    else if (e.key === 'End') i = secs.length - 1;
    else if (/^[a-z]$/i.test(e.key) && !e.metaKey && !e.ctrlKey && !e.altKey) { const k = secs.findIndex((s) => s.L === e.key.toUpperCase()); if (k >= 0) i = k; else return; }
    else if (e.key === 'Escape' && kbd) { endKbd(); return; }
    else return;
    e.preventDefault();
    kbdGo(i);
  });
  rail.addEventListener('blur', endKbd);

  // ---------- scroll: the current letter (ink) follows the list; C shows its thumb ----------
  function spy() {
    if (!secs.length || searching) return;
    let k = 0;
    if (ver === 'a') { const y = sc.scrollTop + 1; for (let i = 0; i < secs.length; i++) if (targetOf(i) <= y) k = i; }
    else k = clamp(Math.round(scrollToT(sc.scrollTop) * n1()) || 0, 0, secs.length - 1);
    if (k !== stat.cur || !els[k]?.el.classList.contains('is-cur')) {
      els.forEach((o, i) => o.el.classList.toggle('is-cur', i === k));
      stat.cur = k;
    }
    if (!kbd && active < 0) { rail.setAttribute('aria-valuenow', String(k)); rail.setAttribute('aria-valuetext', `${secs[k].L}, ${secs[k].n} ${secs[k].n === 1 ? 'university' : 'universities'}`); }
  }
  sc.addEventListener('scroll', () => {
    if (searching) return;
    if (!drag && !kbd) spy();
    if (ver === 'c' && !drag && !kbd && !scrollOn) { placeThumbFromScroll(); thumbShow(); thumbHideLater(); }
    if (ver === 'c') kick();
  }, { passive: true });

  function setSearching(on) {
    rail.classList.toggle('is-off', on);
    rail.setAttribute('aria-hidden', String(on));
    rail.tabIndex = on ? -1 : 0;
    if (on) {
      if (drag) up(null);
      if (kbd) endKbd();
      if (thumb) { clearTimeout(hideT); thumbOn = false; thumb.classList.remove('is-on'); }
    }
  }

  // ---------- wiring ----------
  const mo = new MutationObserver(() => {
    const before = searching;
    decorate();
    // back from search to the full list (A): the page's own FLIP measured the rows before the headers went in, so fade the list instead
    if (ver === 'a' && before && !searching) host.querySelectorAll('.s04-row').forEach((r) => r.getAnimations().forEach((a) => a.cancel()));
    if (ver === 'a' && before && !searching && !RM()) host.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 150 * SLOW(), easing: 'linear' });
  });
  mo.observe(host, { childList: true });
  W.addEventListener('resize', () => { measure(); spy(); });
  decorate();
  // fonts and crests can shift rows after first paint
  D.fonts?.ready.then(() => { measure(); spy(); });
  setTimeout(() => { measure(); spy(); }, 300);
  stat.api = { measure, targetOf, tToScroll, scrollToT, G, get secs() { return secs; } };
})();

/* n050 Library filter: the real top of S10 with three filters. ?v=d|a|c &tab=0-3 &big=0|1.
   One spring loop, tokens from DS (same maths as nav.js). Every moving value keeps its position and velocity, so a tap mid-motion retargets.
   Thumbs, bars and A's collapsing options are transform and clip-path only, nothing reflows. Remove animations: one 150 ms cross-fade (View Transition). */
(function () {
  'use strict';
  const { data, icon, esc } = P, D = S2.D, PX = (n) => `${Math.round(n * 100) / 100}px`;
  const q = new URLSearchParams(location.search);
  const V = ['d', 'a', 'c'].includes(q.get('v')) ? q.get('v') : 'd';
  const TABS = [
    { k: 'docs', label: 'Documents', ic: 'files' },
    { k: 'shared', label: 'Shared', ic: 'users', count: data.shared, aria: `Shared with me, ${P.num(data.shared)} new` },
    { k: 'saved', label: 'Bookmarks', ic: 'bookmark' },
    { k: 'downloads', label: 'Downloads', ic: 'download' }
  ];
  let cur = Math.min(3, Math.max(0, Number(q.get('tab')) || 0));

  // ---------- spring loop ----------
  const css = getComputedStyle(document.documentElement);
  const spring = (name) => { const r = parseFloat(css.getPropertyValue(`--plix-spring-${name}-response`)) / 1000, d = parseFloat(css.getPropertyValue(`--plix-spring-${name}-damping`)), w = (2 * Math.PI) / r; return { k: w * w, c: 2 * d * w }; };
  const LEAD = spring('nav-lens-lead'), TRAIL = spring('nav-lens-trail'), CONTENT = spring('nav-scan-fall'), PRESS_S = spring('nav-lens-lead');
  const PRESS = parseFloat(css.getPropertyValue('--plix-nav-capsule-press-scale')) || 1;
  const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const all = new Set();
  const mk = (x, cfg, eps = 0.05) => { const s = { x, v: 0, t: x, k: cfg.k, c: cfg.c, eps, rest: true }; all.add(s); return s; };
  const to = (s, t, cfg) => { s.t = t; if (cfg) { s.k = cfg.k; s.c = cfg.c; } if (s.x !== t || s.v !== 0) s.rest = false; };
  const snap = (s, t) => { s.x = s.t = t; s.v = 0; s.rest = true; };
  let raf = 0, last = 0, paintF = () => {};
  const wake = () => { if (!raf) { last = performance.now(); raf = requestAnimationFrame(tick); } };
  function tick(now) {
    raf = 0;
    const dt = Math.min(0.05, Math.max(0.001, (now - last) / 1000)); last = now;
    const n = Math.max(1, Math.round(dt * 240)), h = dt / n;
    let awake = false;
    all.forEach((s) => {
      if (s.rest) return;
      for (let i = 0; i < n; i++) { s.v += (-s.k * (s.x - s.t) - s.c * s.v) * h; s.x += s.v * h; }
      if (Math.abs(s.x - s.t) < s.eps && Math.abs(s.v) < s.eps * 10) { s.x = s.t; s.v = 0; s.rest = true; } else awake = true;
    });
    paint();
    if (awake) raf = requestAnimationFrame(tick);
  }

  const press = mk(1, PRESS_S, 0.001);
  const clamp01 = (v) => Math.max(0, Math.min(1, v));

  // ---------- horizontal scroller: edge fade, spring to the chosen option, mouse drag ----------
  function scroller(sc) {
    const s = mk(0, TRAIL, 0.5);
    let driven = false;
    const FADE = 24;
    const fade = () => { const max = sc.scrollWidth - sc.clientWidth; sc.style.setProperty('--fl', `${Math.min(FADE, sc.scrollLeft)}px`); sc.style.setProperty('--fr', `${Math.min(FADE, Math.max(0, max - sc.scrollLeft))}px`); };
    sc.addEventListener('scroll', fade, { passive: true });
    const cancel = () => { driven = false; };
    sc.addEventListener('wheel', cancel, { passive: true });
    sc.addEventListener('touchstart', cancel, { passive: true });
    let down = null;
    sc.addEventListener('pointerdown', (e) => { if (e.pointerType === 'mouse' && e.button === 0) { down = { x: e.clientX, left: sc.scrollLeft, id: e.pointerId, moved: false }; cancel(); } });
    sc.addEventListener('pointermove', (e) => {
      if (!down || e.pointerId !== down.id) return;
      const dx = e.clientX - down.x;
      if (!down.moved && Math.abs(dx) > 4) { down.moved = true; sc.setPointerCapture(e.pointerId); }
      if (down.moved) sc.scrollLeft = down.left - dx;
    });
    const up = () => { if (down && down.moved) { const stop = (ev) => { ev.stopPropagation(); ev.preventDefault(); }; sc.addEventListener('click', stop, { capture: true, once: true }); setTimeout(() => sc.removeEventListener('click', stop, { capture: true }), 60); } down = null; };
    sc.addEventListener('pointerup', up); sc.addEventListener('pointercancel', () => { down = null; });
    return {
      fade,
      paint() { if (driven) { sc.scrollLeft = s.x; if (s.rest) driven = false; } },
      center(el, instant) {
        const max = sc.scrollWidth - sc.clientWidth;
        const t = Math.max(0, Math.min(max, el.offsetLeft + el.offsetWidth / 2 - sc.clientWidth / 2));
        if (instant || reduced()) { driven = false; sc.scrollLeft = t; snap(s, t); fade(); return; }
        s.x = sc.scrollLeft; s.v = 0; to(s, t, TRAIL); driven = true; wake();
      }
    };
  }

  // Two edge springs, the side in the direction of travel leads (as the nav lens).
  function edges(a, b) {
    const L = mk(a, LEAD), R = mk(b, LEAD);
    return { L, R,
      go(tl, tr, instant) {
        if (instant) { snap(L, tl); snap(R, tr); return; }
        const right = tl + tr > L.t + R.t;
        to(L, tl, right ? TRAIL : LEAD); to(R, tr, right ? LEAD : TRAIL);
      } };
  }
  const insetX = (layerW, l, r, h, top = 0, bottom = 0) => `inset(${PX(top)} ${PX(Math.max(0, layerW - r))} ${PX(bottom)} ${PX(Math.max(0, l))} round ${h}px)`;

  const glyph = (t) => `<span class="lf-ic lf-focus">${icon(t.ic)}${icon(`${t.ic}Fill`)}</span>`;
  const tabAttrs = (t, i, cls) => `class="lf-opt px-focusable ${cls}" type="button" role="tab" id="tab-${t.k}" aria-controls="panel-${t.k}" aria-selected="${i === cur}" tabindex="${i === cur ? 0 : -1}" data-i="${i}"${t.aria || V !== 'c' ? ` aria-label="${esc(t.aria || t.label)}"` : ''}`;
  const count = (t, cls = '') => (t.count ? `<span class="lf-ct ${cls}" aria-hidden="true">${P.badge(t.count)}</span>` : '');

  // ---------- A, icon capsule ----------
  const A = {
    html: () => `<div class="lf-a" role="tablist" aria-label="Library"><span class="lf-a__track" aria-hidden="true"></span><span class="lf-a__thumb" aria-hidden="true"></span>
      ${TABS.map((t, i) => `<button ${tabAttrs(t, i, 'lf-a__opt')}><span class="lf-a__ic">${glyph(t).replace('</span>', `</span>`)}</span><span class="lf-a__lb">${t.label}</span>${t.count ? `<span class="lf-a__ct">${count(t)}</span>` : ''}</button>`).join('')}</div>`,
    init(host) {
      const root = host.querySelector('.lf-a'), track = root.querySelector('.lf-a__track'), thumb = root.querySelector('.lf-a__thumb');
      const opts = [...root.querySelectorAll('.lf-a__opt')].map((el) => ({ el, ic: el.querySelector('.lf-a__ic'), lb: el.querySelector('.lf-a__lb'), ct: el.querySelector('.lf-a__ct'), s: mk(0, TRAIL) }));
      opts.forEach((o) => { if (o.ct) { const badge = o.ct.querySelector('.lf-ct').cloneNode(true); badge.classList.add('lf-ct--on-icon'); o.ic.querySelector('.lf-ic').appendChild(badge); o.dot = badge; } });
      const PAD = 4, PADL = 14, PADR = 16, GAP = 8, ICON = 20;
      let slot = 48, layer = 0;
      const e0 = edges(0, 0);
      const measure = () => {
        layer = root.clientWidth;
        const avail = layer - PAD * 2;
        opts.forEach((o) => { o.lbw = o.lb.offsetWidth; o.ctw = o.ct ? o.ct.offsetWidth + GAP : 0; o.exp = PADL + ICON + GAP + o.lbw + o.ctw + PADR; o.el.style.width = `${o.exp}px`; });
        const widest = Math.max(...opts.map((o) => o.exp));
        slot = Math.max(40, Math.min(48, Math.floor((avail - widest) / 3)));
      };
      const lefts = () => { let x = PAD; return opts.map((o, i) => { const l = x; x += i === cur ? o.exp : slot; return l; }); };
      const api = {
        place(instant) {
          measure();
          const ls = lefts();
          opts.forEach((o, i) => { const t = i === cur ? o.exp : slot; if (instant) snap(o.s, t); else to(o.s, t, TRAIL); });
          e0.go(ls[cur], ls[cur] + opts[cur].exp, instant);
        },
        paint() {
          let x = PAD;
          opts.forEach((o, i) => {
            const w = o.s.x, e = clamp01((w - slot) / (o.exp - slot));
            o.el.style.transform = `translateX(${PX(x)})`;
            o.el.style.clipPath = `inset(0 ${PX(o.exp - w)} 0 0)`;
            const icX = ((slot - ICON) / 2) * (1 - e) + PADL * e;
            o.ic.style.transform = `translateX(${PX(icX)})`;
            const lx = PADL + ICON + GAP;
            o.lb.style.transform = `translateX(${PX(lx - (1 - e) * 6)})`; o.lb.style.opacity = String(e * e);
            if (o.ct) { o.ct.style.transform = `translateX(${PX(lx + o.lbw + GAP - (1 - e) * 6)})`; o.ct.style.opacity = String(e * e); o.dot.style.opacity = String(1 - e); }
            x += w;
          });
          track.style.clipPath = `inset(0 ${PX(Math.max(0, layer - (x + PAD)))} 0 0 round 999px)`;
          const l = e0.L.x, r = e0.R.x, shrinkX = (r - l) * (1 - press.x) / 2, shrinkY = 16 * (1 - press.x);
          thumb.style.clipPath = insetX(layer, l + shrinkX, r - shrinkX, 999, shrinkY, shrinkY);
        }
      };
      return api;
    }
  };

  // ---------- C, sliding capsule ----------
  const C = {
    html: () => `<div class="lf-c"><span class="lf-c__track" aria-hidden="true"></span><div class="lf-c__sc lf-scroll"><div class="lf-c__strip" role="tablist" aria-label="Library"><span class="lf-c__thumb" aria-hidden="true"></span>
      ${TABS.map((t, i) => `<button ${tabAttrs(t, i, 'lf-c__opt')}><span class="lf-focus">${t.label}</span>${count(t)}</button>`).join('')}</div></div></div>`,
    init(host) {
      const sc = host.querySelector('.lf-c__sc'), strip = sc.querySelector('.lf-c__strip'), thumb = strip.querySelector('.lf-c__thumb');
      const opts = [...strip.querySelectorAll('.lf-c__opt')];
      const scr = scroller(sc), e0 = edges(0, 0);
      let w = 0;
      // the capsule shows there is more by letting the next name peek through the fade: ease the padding until one does
      const peek = () => {
        const cw = sc.clientWidth;
        for (let p = 16; p >= 10; p--) {
          strip.style.setProperty('--c-pad', `${p}px`);
          const lab = opts.map((o) => o.firstElementChild).find((l) => l.offsetLeft + l.offsetWidth + l.offsetParent.offsetLeft > cw);
          if (!lab) continue;
          const shown = cw - (lab.offsetLeft + lab.offsetParent.offsetLeft);
          if (shown >= 24 && shown <= lab.offsetWidth * 0.75) return;
        }
        strip.style.setProperty('--c-pad', '12px');
      };
      return {
        place(instant) {
          // a sliver of overflow reads as a mistake: tighten the options just enough to fit instead
          strip.style.removeProperty('--c-pad');
          const over = strip.scrollWidth - sc.clientWidth;
          if (over > 0 && over <= 24) strip.style.setProperty('--c-pad', `${16 - over / (opts.length * 2)}px`);
          else if (over > 0) peek();
          w = strip.scrollWidth;
          const el = opts[cur];
          e0.go(el.offsetLeft, el.offsetLeft + el.offsetWidth, instant);
          scr.center(el, instant);
        },
        paint() {
          const l = e0.L.x, r = e0.R.x, sx = (r - l) * (1 - press.x) / 2, sy = 16 * (1 - press.x);
          thumb.style.clipPath = insetX(w, l + sx, r - sx, 999, sy, sy);
          scr.paint();
        },
        fade: scr.fade
      };
    }
  };

  // ---------- D, the combined capsule: A's icon collapse + C's drag, decided by measured width ----------
  const X = {
    html: () => `<div class="lf-d"><span class="lf-d__track" aria-hidden="true"></span><div class="lf-d__vp"><div class="lf-d__strip" role="tablist" aria-label="Library"><span class="lf-d__thumb" aria-hidden="true"></span>
      ${TABS.map((t, i) => `<button ${tabAttrs(t, i, 'lf-a__opt')}><span class="lf-a__ic">${glyph(t)}</span><span class="lf-a__lb">${t.label}</span>${t.count ? `<span class="lf-a__ct">${count(t)}</span>` : ''}</button>`).join('')}</div></div></div>`,
    init(host) {
      const root = host.querySelector('.lf-d'), vp = root.querySelector('.lf-d__vp'), strip = root.querySelector('.lf-d__strip'), track = root.querySelector('.lf-d__track'), thumb = root.querySelector('.lf-d__thumb');
      const opts = [...strip.querySelectorAll('.lf-a__opt')].map((el, i) => ({ el, i, ic: el.querySelector('.lf-a__ic'), lb: el.querySelector('.lf-a__lb'), ct: el.querySelector('.lf-a__ct'), s: mk(0, TRAIL) }));
      opts.forEach((o) => { if (o.ct) { const badge = o.ct.querySelector('.lf-ct').cloneNode(true); badge.classList.add('lf-ct--on-icon'); o.ic.querySelector('.lf-ic').appendChild(badge); o.dot = badge; } });
      const PADL = 14, PADR = 16, GAP = 8, ICON = 20, FULL_SLOT = 48, MIN_SLOT = 40, FADE = 24;
      const PRIORITY = [2, 3, 0, 1]; // who gets a name when there's only room for some: Shared last, its count speaks for it
      const e0 = edges(0, 0), pan = mk(0, TRAIL, 0.5);
      let slot = FULL_SLOT, vw = 0, layer = 0, over = false, drag = null, suppress = false;
      const measure = () => {
        vw = vp.clientWidth;
        opts.forEach((o) => { o.lbw = o.lb.offsetWidth; o.ctw = o.ct ? o.ct.offsetWidth + GAP : 0; o.exp = PADL + ICON + GAP + o.lbw + o.ctw + PADR; o.el.style.width = `${o.exp}px`; });
        layer = opts.reduce((a, o) => a + o.exp, 0) + FADE;
        thumb.style.width = `${layer}px`;
      };
      // Chosen always keeps its name. The others get theirs while real width lasts, then fall back to icons; overflow scrolls only if even icons don't fit.
      const plan = () => {
        const base = opts[cur].exp;
        slot = Math.max(MIN_SLOT, Math.min(FULL_SLOT, Math.floor((vw - base) / 3)));
        const named = new Set([cur]);
        let room = vw - base - 3 * FULL_SLOT;
        if (slot === FULL_SLOT) for (const i of PRIORITY) { if (i === cur) continue; const cost = opts[i].exp - FULL_SLOT; if (cost <= room) { named.add(i); room -= cost; } }
        return opts.map((o, i) => (named.has(i) ? o.exp : slot));
      };
      const layout = () => { let x = 0; return opts.map((o) => { const l = x; x += o.s.x; return { l, r: x, c: l + o.s.x / 2, w: o.s.x }; }); };
      const api = {
        place(instant) {
          measure();
          const ws = plan();
          let x = 0;
          const lefts = ws.map((w) => { const l = x; x += w; return l; });
          opts.forEach((o, i) => { if (instant) snap(o.s, ws[i]); else to(o.s, ws[i], TRAIL); });
          if (!drag) e0.go(lefts[cur], lefts[cur] + ws[cur], instant);
          over = x > vw + 0.5;
          root.classList.toggle('is-over', over);
          const panTo = over ? Math.max(0, Math.min(x - vw, lefts[cur] + ws[cur] / 2 - vw / 2)) : 0;
          if (instant) snap(pan, panTo); else to(pan, panTo, TRAIL);
        },
        paint() {
          let x = 0;
          opts.forEach((o) => {
            const w = o.s.x, e = clamp01((w - slot) / (o.exp - slot));
            o.el.style.transform = `translateX(${PX(x)})`;
            o.el.style.clipPath = `inset(0 ${PX(o.exp - w)} 0 0)`;
            o.ic.style.transform = `translateX(${PX(((slot - ICON) / 2) * (1 - e) + PADL * e)})`;
            const lx = PADL + ICON + GAP;
            o.lb.style.transform = `translateX(${PX(lx - (1 - e) * 6)})`; o.lb.style.opacity = String(e * e);
            if (o.ct) { o.ct.style.transform = `translateX(${PX(lx + o.lbw + GAP - (1 - e) * 6)})`; o.ct.style.opacity = String(e * e); o.dot.style.opacity = String(1 - e); }
            x += w;
          });
          strip.style.transform = pan.x ? `translateX(${PX(-pan.x)})` : '';
          track.style.clipPath = `inset(0 ${PX(Math.max(0, vw - x))} 0 0 round 999px)`;
          const l = e0.L.x, r = e0.R.x, sx = (r - l) * (1 - press.x) / 2, sy = 16 * (1 - press.x);
          thumb.style.clipPath = insetX(layer, l + sx, r - sx, 999, sy, sy);
          if (over) { vp.style.setProperty('--fl', `${Math.min(FADE, pan.x)}px`); vp.style.setProperty('--fr', `${Math.min(FADE, Math.max(0, x - vw - pan.x))}px`); }
        }
      };
      const stripX = (cx) => cx - vp.getBoundingClientRect().left + pan.x;
      root.addEventListener('pointerdown', (e) => {
        if (e.button !== 0) return;
        const px = stripX(e.clientX);
        const onThumb = px >= e0.L.x && px <= e0.R.x;
        if (!onThumb && !over) return;
        drag = { id: e.pointerId, x0: e.clientX, moved: false, mode: onThumb ? 'thumb' : 'pan', grab: px - (e0.L.x + e0.R.x) / 2, pan0: pan.x, lastX: e.clientX, lastT: performance.now(), vx: 0, hot: -1 };
      });
      root.addEventListener('pointermove', (e) => {
        if (!drag || e.pointerId !== drag.id) return;
        const dx = e.clientX - drag.x0;
        if (!drag.moved) { if (Math.abs(dx) <= 4) return; drag.moved = true; root.setPointerCapture(e.pointerId); if (drag.mode === 'thumb') root.classList.add('is-dragging'); }
        const now = performance.now(), dt = Math.max(1, now - drag.lastT);
        drag.vx = drag.vx * 0.7 + ((e.clientX - drag.lastX) / dt) * 1000 * 0.3; drag.lastX = e.clientX; drag.lastT = now;
        if (drag.mode === 'pan') { let content = 0; opts.forEach((o) => { content += o.s.x; }); pan.x = pan.t = Math.max(0, Math.min(content - vw, drag.pan0 - dx)); pan.v = 0; pan.rest = true; api.paint(); return; }
        const cells = layout(), first = cells[0], end = cells[cells.length - 1];
        let c = stripX(e.clientX) - drag.grab, w = first.w;
        if (c <= first.c) w = first.w; else if (c >= end.c) w = end.w;
        else for (let i = 0; i < cells.length - 1; i++) { if (c >= cells[i].c && c <= cells[i + 1].c) { w = cells[i].w + (cells[i + 1].w - cells[i].w) * ((c - cells[i].c) / (cells[i + 1].c - cells[i].c)); break; } }
        c = Math.max(first.l + w / 2, Math.min(end.r - w / 2, c));
        e0.L.x = e0.L.t = c - w / 2; e0.R.x = e0.R.t = c + w / 2; e0.L.v = e0.R.v = 0; e0.L.rest = e0.R.rest = true;
        let hot = 0, best = Infinity; cells.forEach((cell, i) => { const d = Math.abs(cell.c - c); if (d < best) { best = d; hot = i; } });
        if (hot !== drag.hot) { drag.hot = hot; opts.forEach((o, i) => o.el.classList.toggle('is-hot', i === hot)); }
        api.paint();
      });
      const finish = (cancelled) => {
        if (!drag) return;
        const d = drag; drag = null;
        if (!d.moved) return;
        root.classList.remove('is-dragging'); opts.forEach((o) => o.el.classList.remove('is-hot'));
        suppress = true; setTimeout(() => { suppress = false; }, 60);
        if (d.mode === 'pan') return;
        e0.L.v = e0.R.v = Math.max(-1500, Math.min(1500, d.vx));
        const c = (e0.L.x + e0.R.x) / 2, cells = layout();
        let i = cur;
        if (!cancelled) { let best = Infinity; cells.forEach((cell, n) => { const dist = Math.abs(cell.c - c); if (dist < best) { best = dist; i = n; } }); }
        if (i !== cur) select(i); else { api.place(reduced()); paint(); wake(); }
      };
      root.addEventListener('pointerup', () => finish(false));
      root.addEventListener('pointercancel', () => finish(true));
      root.addEventListener('click', (e) => { if (suppress) { e.stopPropagation(); e.preventDefault(); } }, true);
      return api;
    }
  };

  const VERSIONS = { d: X, a: A, c: C };
  const version = VERSIONS[V];

  // ---------- panels (the real screens' content) ----------
  const docItem = (d) => {
    const flags = [P.status(d), P.syncState(d)].filter(Boolean).join('');
    return `<button class="pile-item px-focusable" tabindex="-1" aria-label="${esc(`${d.title}, ${P.sizePages(d)}, updated ${d.updated}${P.flagWords(d)}`)}">${P.pile(d, 'pile--grid')}
      <span class="pile-item__title" dir="auto">${esc(d.title)}</span><span class="pile-item__meta">${P.sizePages(d)}</span><span class="pile-item__meta">Updated ${esc(d.updated)}</span>${flags ? `<span class="pile-item__flags">${flags}</span>` : ''}</button>`;
  };
  const docsPanel = () => `${data.folders.length ? `<div class="app-chipwrap" role="group" aria-label="Folders">${data.folders.map((f) => `<button class="px-chip px-sl px-focusable" aria-label="${esc(f.name)}, ${P.pl(f.n, 'document', 'documents')}">${icon('folder')}<span class="chip__t">${esc(f.name)}</span></button>`).join('')}</div>` : ''}<div class="piles">${data.docs.map(docItem).join('')}</div>`;
  const savedPanel = () => `<div class="piles">${D.saved.map(S2.resTile).join('')}</div>`;
  const sharedItem = (it) => {
    const r = it.r;
    const file = it.removed ? `<button class="sh__file is-gone" aria-label="${esc(`${r.title}. No longer available`)}">${S2.gone()}<span class="s2-row__body"><span class="s2-row__title" dir="auto">${esc(r.title)}</span><span class="s2-row__meta">No longer available</span></span></button>`
      : `<button class="sh__file" aria-label="${esc(`Open ${r.title}, ${P.sizePages(r)}`)}">${S2.rowPile(r)}<span class="s2-row__body"><span class="s2-row__title" dir="auto">${esc(r.title)}</span><span class="s2-row__meta">${P.sizePages(r)}</span></span></button>`;
    const acts = it.removed ? '' : it.saved ? `<span class="s2-flag">${icon('checkCircle')}In your Library</span>` : `<button class="px-btn px-btn--text px-sl px-focusable">Save to my Library</button>`;
    return `<article class="sh" aria-label="${esc(`From ${it.by.h}, ${it.when}${it.isNew ? ', new' : ''}`)}"><div class="sh__who">${P.tag(it.by)}<span class="sh__when">${esc(it.when)}</span>${it.isNew ? `<span class="s2-new"><span class="px-badge px-badge--dot px-badge--inline" aria-hidden="true"></span>New</span>` : ''}</div>
      ${it.note ? `<p class="sh__note" dir="auto">${esc(it.note)}</p>` : ''}${file}${acts ? `<div class="sh__acts">${acts}</div>` : ''}</article>`;
  };
  const sharedPanel = () => D.shared.map(sharedItem).join('');
  const downloadsPanel = () => {
    const { used, total } = D.phone, mb = D.downloads.reduce((a, r) => a + r.mb, 0), pct = Math.round((used / total) * 100);
    return `<div class="store"><div class="px-progress px-progress--meter"><div class="px-progress__label"><span>Phone storage</span><span class="px-progress__value">${used.toFixed(1)} GB of ${P.num(total)} GB used</span></div><div class="px-progress__bar" role="progressbar" aria-label="Phone storage" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${pct}"><i style="--value:${pct}%"></i></div></div><p class="s2-count">${P.pl(D.downloads.length, 'download', 'downloads')} use ${P.mb(mb)}</p></div>
      <div class="s2-list">${D.downloads.map((r) => `<div class="s2-row" role="group" aria-label="${esc(r.title)}">${S2.rowPile(r)}<button class="s2-row__body s2-hit px-focusable" aria-label="${esc(`Open ${r.title}, ${P.sizePages(r)}, ready offline`)}"><span class="s2-row__title" dir="auto">${esc(r.title)}</span><span class="s2-row__meta">${P.sizePages(r)}</span><span class="s2-row__meta">Downloaded ${esc(r.when)}</span></button><span class="s2-row__trail"><button class="px-iconbtn px-sl px-focusable" aria-label="${esc(`Delete download, ${r.title}`)}">${icon('del')}</button></span></div>`).join('')}</div>`;
  };
  // P.art's path is relative to UI_Screens/<screen>/, this page sits one level deeper
  const fixArt = (h) => h.replaceAll('src="../../../05b_Illustration', 'src="../../../../05b_Illustration');
  const PANEL = { docs: docsPanel, shared: sharedPanel, saved: savedPanel, downloads: downloadsPanel };

  P.mount({
    screen: 'S10', dir: 'a',
    render: () => `
      <div class="app-bar"><div class="px-appbar"><h2 class="px-appbar__title t-fade" aria-hidden="true">Library</h2>
        <div class="px-appbar__actions"><button class="px-iconbtn px-sl px-focusable" aria-label="Search your documents">${icon('search')}</button>
        <button class="px-iconbtn px-sl px-focusable" aria-label="Sort and new folder" aria-haspopup="menu">${icon('sort')}</button></div></div></div>
      <h1 class="app-largetitle">Library</h1>
      <div class="lf-band" data-band>${version.html()}</div>
      <div class="lf-panels">${TABS.map((t, i) => `<section class="lf-panel" id="panel-${t.k}" role="tabpanel" aria-labelledby="tab-${t.k}" data-p="${i}">${fixArt(PANEL[t.k]())}<div class="app-pad"></div></section>`).join('')}</div>`,
    fab: () => P.fab('Scan', 'scanFilled', 'Scan')
  });
  if (q.get('big') === '1') document.body.classList.add('plix-font-scale-130');

  // This page only tests the filter: other taps stay on the page (the shared go() paths don't resolve from Prototypes/).
  document.addEventListener('click', (e) => { if (e.target.closest('[data-nav], [data-fab], .pn-scan, .lf-panels button, .px-appbar__actions button')) { e.stopPropagation(); e.preventDefault(); } }, true);

  // ---------- wiring ----------
  const band = document.querySelector('[data-band]'), sc = document.querySelector('.scroll');
  const f = version.init(band);
  const tabs = [...band.querySelectorAll('[role="tab"]')];
  const panels = [...document.querySelectorAll('.lf-panel')].map((el, i) => ({ el, i, s: mk(i === cur ? 0 : (i > cur ? 1 : -1), CONTENT, 0.002), shown: i === cur }));
  const DIST = 24;

  function paint() {
    f.paint();
    panels.forEach((p) => {
      const on = p.i === cur;
      const op = on ? 1 - Math.min(1, Math.abs(p.s.x)) : clamp01(1 - Math.abs(p.s.x) * 2);
      p.el.style.transform = p.s.x === 0 ? '' : `translate3d(${PX(p.s.x * DIST)},0,0)`;
      p.el.style.opacity = op >= 1 ? '' : String(op);
      const idle = !on && p.s.rest;
      p.el.classList.toggle('is-off', idle);
      p.el.classList.toggle('is-abs', !on);
      if (idle) { p.el.style.top = ''; p.shown = false; }
    });
  }
  paintF = paint;

  function apply(i, instant) {
    const prev = cur;
    cur = i;
    tabs.forEach((t, n) => { t.setAttribute('aria-selected', String(n === cur)); t.tabIndex = n === cur ? 0 : -1; });
    const top = sc.scrollTop; sc.scrollTop = 0;
    panels.forEach((p) => {
      const rest = Math.sign(p.i - cur);
      if (p.i === cur) { p.el.style.top = ''; p.shown = true; if (instant) snap(p.s, 0); else to(p.s, 0, CONTENT); return; }
      if (p.i === prev && top) p.el.style.top = `${top}px`;
      if (instant) { snap(p.s, rest); return; }
      if (p.i === prev || p.shown) { p.shown = true; to(p.s, rest, CONTENT); } else snap(p.s, rest);
    });
    f.place(instant);
    paint(); wake();
  }
  function select(i) {
    if (i === cur || i < 0 || i > 3) return;
    if (reduced() && document.startViewTransition) { document.startViewTransition(() => apply(i, true)); return; }
    apply(i, reduced());
  }

  band.addEventListener('click', (e) => { const b = e.target.closest('[role="tab"]'); if (b) select(Number(b.dataset.i)); });
  band.addEventListener('pointerdown', (e) => { if (e.target.closest('[role="tab"]') && !reduced()) { to(press, PRESS, PRESS_S); wake(); } });
  ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => band.addEventListener(n, () => { to(press, 1, PRESS_S); wake(); }));
  band.addEventListener('keydown', (e) => {
    const m = { ArrowRight: cur + 1, ArrowLeft: cur - 1, Home: 0, End: 3 }[e.key];
    if (m === undefined) return;
    e.preventDefault();
    const n = (m + 4) % 4; select(n); tabs[n].focus();
  });

  const remeasure = () => { f.place(true); if (f.fade) f.fade(); paint(); };
  remeasure();
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(remeasure);
  new ResizeObserver(remeasure).observe(band);

  window.N050 = { get cur() { return cur; }, select, get settled() { return [...all].every((s) => s.rest); } };
})();

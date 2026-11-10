/* n044 What happens when a course tile opens. ?v=a Unfold, ?v=b Sheet, ?v=c Glide. Explore A from n025, real demo data (_shared/data.js). */
(function () {
  'use strict';
  const { data, icon, esc, params } = P;
  const X = data.explore;
  const v = new URLSearchParams(location.search).get('v') || 'c';
  const dark = params.theme === 'dark';
  const SVG = '../../../../05b_Illustration/svg/';
  const art = (name, untile) => `<img class="app-art" ${untile ? 'data-untile' : ''} src="${SVG}${name}${dark ? '-dark' : ''}.svg" alt="">`;
  const COURSES = { 'MTH 101': ['mathematics', 'Mathematics'], 'CHM 101': ['chemistry', 'Chemistry'], 'GST 111': ['english', 'Use of English'], 'PHY 101': ['physics', 'Physics'], 'BIO 101': ['microbiology', 'Biology'] };
  const CODES = X.fresher.map((r) => r.code);
  const SECTIONS = [['fresher', 'Fresher shelf', 'Fresher'], ['foryou', 'For you', 'For you'], ['popular', 'Popular this week', 'Popular'], ['newest', 'New', 'New']];
  const extraOf = (id, r) => (id === 'popular' && r.helped ? P.helped(r.helped) : id === 'newest' && r.ago ? esc(r.ago) : '');
  const seen = new Set();
  const unique = SECTIONS.flatMap(([id]) => X[id].map((r) => ({ r, id }))).filter(({ r }) => (seen.has(r.id) ? false : seen.add(r.id)));
  const count = (code) => unique.filter(({ r }) => r.code === code).length;
  const countText = (code) => P.pl(count(code), 'resource', 'resources');
  const label = (r) => esc(`${r.title}, ${r.type}, ${P.sizePages(r)}, ${r.uni}, shared by ${r.by.h}`);
  const lead = `<div class="ex-lead">${art('s30-fresher-shelf', true)}<div><h2 class="px-shelf__title">Fresher shelf</h2><p class="ex-sub">100-level courses, shared by students</p></div></div>`;
  const head = (title, inner) => `<div class="px-shelf__head">${inner || `<h2 class="px-shelf__title">${esc(title)}</h2>`}<button class="px-btn px-btn--text px-sl px-focusable" data-all aria-label="See all: ${esc(title)}">See all</button></div>`;
  const top = () => `<div class="app-bar"><div class="px-appbar"><h2 class="px-appbar__title t-fade" aria-hidden="true">Explore</h2></div></div><h1 class="app-largetitle">Explore</h1>`;
  const inner = (r, extra) => `<span class="res__thumb">${P.pile(r, '', { paper: 'paper--s', hidden: true })}</span>
    <span class="res__body"><span class="res__meta">${icon(P.typeIcon(r.type))}${esc(r.type)}</span><span class="res__title" dir="auto">${esc(r.title)}</span><span class="res__meta">${P.sizePages(r)}</span><span class="res__foot">${P.tag(r.by)}<span class="res__uni">${esc(r.uni)}${extra ? ` · ${extra}` : ''}</span></span></span>`;
  const row = (r, extra) => `<li><button class="res px-focusable" data-res aria-label="${label(r)}">${inner(r, extra)}</button></li>`;
  const tile = (r, i) => `<button class="tile px-focusable ${i === 0 ? 'tile--tall' : ''}" data-course="${esc(r.code)}" aria-pressed="false" aria-label="${esc(`${r.code}, ${COURSES[r.code][1]}, ${countText(r.code)}`)}"><span class="spread"></span><span class="tile__art" data-art>${art(`subjects/${COURSES[r.code][0]}`)}</span><span class="tile__text"><span class="tile__code">${esc(r.code)}</span><span class="tile__sub">${esc(COURSES[r.code][1])}</span><span class="tile__sub">${countText(r.code)}</span></span></button>`;
  const layer = (code, withHead) => `<div class="layer" data-layer="${esc(code)}">${withHead ? `<div class="layer__head"><h3>${esc(code)}</h3><span class="ex-sub">${countText(code)}</span></div>` : ''}<ul class="ex-list">${unique.filter(({ r }) => r.code === code).map(({ r, id }) => row(r, extraOf(id, r))).join('')}</ul></div>`;
  const rest = () => SECTIONS.slice(1).map(([id, title]) => `<section class="ex-sec" data-follow aria-label="${esc(title)}">${head(title)}<ul class="ex-list">${X[id].map((r) => row(r, extraOf(id, r))).join('')}</ul></section>`).join('');

  // ---------- motion kit: tileKit's springs (wire.js) with one loop, a draw hook and the 0.25× study speed ----------
  const css = getComputedStyle(document.documentElement);
  const num = (n) => parseFloat(css.getPropertyValue(`--plix-${n}`));
  const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const cfg = (name) => { const r = num(`spring-${name}-response`) / 1000, z = num(`spring-${name}-damping`); return { w: (2 * Math.PI) / r, z }; };
  const live = new Set(); let raf = 0, last = 0, speed = 1, draw = () => {}, settled = () => {};
  const frame = (t) => {
    let dt = Math.min((t - last) / 1000, 1 / 20) * speed; last = t;
    while (dt > 0) { const h = Math.min(dt, 1 / 240); dt -= h; live.forEach((s) => { s.v += (-s.c.w * s.c.w * (s.x - s.goal) - 2 * s.c.z * s.c.w * s.v) * h; s.x += s.v * h; }); }
    live.forEach((s) => { if (Math.abs(s.x - s.goal) < s.eps && Math.abs(s.v) < s.eps * 10) { s.x = s.goal; s.v = 0; live.delete(s); s.fmt?.(s.x); } else s.fmt?.(s.x); });
    draw();
    if (live.size) raf = requestAnimationFrame(frame); else { raf = 0; settled(); }
  };
  const run = (s) => { live.add(s); if (!raf) { last = performance.now(); raf = requestAnimationFrame(frame); } };
  const spring = (x, eps, fmt) => {
    const s = { x, v: 0, goal: x, eps: eps || 0.001, fmt, c: cfg('nav-lens-lead') };
    s.to = (goal, name) => { s.goal = goal; s.c = cfg(name); if (reduced()) { s.x = goal; s.v = 0; live.delete(s); s.fmt?.(goal); return; } run(s); };
    s.set = (val) => { s.x = val; s.goal = val; s.v = 0; live.delete(s); s.fmt?.(val); };
    s.kick = (peak, name) => { if (reduced()) return; s.c = cfg(name); s.goal = 0; const { w, z } = s.c, q = Math.sqrt(1 - z * z); s.v = peak * w * Math.exp(z * w * Math.atan2(q, z) / (w * q)); run(s); };
    return s;
  };
  // every state change runs through act: in Remove animations it happens inside one 150 ms cross-fade, with the springs already jumped to their goals
  const act = (fn) => { if (reduced() && document.startViewTransition) document.startViewTransition(() => { fn(); draw(); settled(); }); else { fn(); draw(); if (reduced()) settled(); } };
  const PRESS = num('nav-capsule-press-scale'), HOLD = num('duration-instant'), POP = num('page-grid-drag-scale') - 1;
  const parts = new WeakMap();
  // the same press, spreading dark and sticker pop as the S02 tiles
  const tileKit = (t, opts = {}) => {
    if (parts.has(t)) return parts.get(t);
    const inkEl = t.querySelector('.spread');
    const m = { card: spring(1, 0.0005, opts.card === false ? null : (x) => { t.style.transform = x === 1 ? '' : `scale(${x})`; }), art: spring(0, 0.0005, opts.art === false ? null : (x) => { t.querySelector('[data-art]').style.transform = x ? `scale(${1 + x})` : ''; }), ink: spring(0, 0.001, opts.ink === false ? null : (x) => { inkEl.style.transform = `scale(${x})`; }), downAt: 0, timer: 0 };
    parts.set(t, m); return m;
  };
  const press = (t) => { if (reduced()) return; const m = parts.get(t); clearTimeout(m.timer); m.downAt = performance.now(); m.card.to(PRESS, 'nav-lens-lead'); };
  const release = (t) => { if (reduced()) return; const m = parts.get(t); if (!m.downAt) return; const wait = Math.max(0, HOLD - (performance.now() - m.downAt) * speed); m.downAt = 0; clearTimeout(m.timer); m.timer = setTimeout(() => m.card.to(1, 'nav-bar-bob'), wait); };
  const paint = (t, on, kick) => { const m = parts.get(t); t.classList.toggle('is-on', on); t.setAttribute('aria-pressed', String(on)); m.ink.to(on ? 1 : 0, 'nav-scan-fall'); if (kick !== false) m.art.kick(on ? POP : -POP, 'nav-scan-squash'); };
  const wireTiles = (tiles, opts, onTap) => tiles.forEach((t) => {
    tileKit(t, opts);
    t.addEventListener('pointerdown', () => { press(t); const up = () => { release(t); ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.removeEventListener(n, up)); }; ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.addEventListener(n, up)); });
    t.addEventListener('click', () => onTap(t));
  });
  const sizeInk = (t) => { const a = t.querySelector('[data-art]'), w = t.offsetWidth, h = t.offsetHeight, cx = a.offsetLeft + a.offsetWidth / 2, cy = a.offsetTop + a.offsetHeight / 2, d = 2 * Math.ceil(Math.max(Math.hypot(cx, cy), Math.hypot(w - cx, cy), Math.hypot(cx, h - cy), Math.hypot(w - cx, h - cy)) + 2); Object.assign(t.querySelector('.spread').style, { width: `${d}px`, height: `${d}px`, left: `${cx - d / 2}px`, top: `${cy - d / 2}px` }); };
  // one layer per course; only opacity and a small transform change, so a fast retap crosses them from wherever they are
  const makeLayers = (root, name, axis) => {
    const ls = {};
    root.querySelectorAll('[data-layer]').forEach((el) => {
      const l = { el, o: spring(0, 0.002), off: spring(0, 0.1), on: false };
      l.paint = () => { const o = Math.pow(Math.max(0, l.o.x), 1.6); el.style.opacity = o; el.style.visibility = l.on || l.o.x > 0.01 ? 'visible' : 'hidden'; el.style.transform = axis === 'x' ? `translateX(${l.off.x}px)` : `translateY(${l.off.x}px)`; };
      el.inert = true; ls[el.dataset.layer] = l;
    });
    return { ls, show(code, from) { Object.entries(ls).forEach(([c, l]) => { const on = c === code; if (on && !l.on && l.o.x < 0.02) l.off.set(from); l.on = on; l.el.inert = !on; l.o.to(on ? 1 : 0, name); l.off.to(on ? 0 : -from * 0.5, name); }); },
      height: (code) => ls[code]?.el.offsetHeight || 0, tallest() { return Math.max(...Object.keys(ls).map((c) => ls[c].el.offsetHeight)); }, paint() { Object.values(ls).forEach((l) => l.paint()); } };
  };
  const scroller = () => document.querySelector('.scroll');
  const scan = () => parseFloat(getComputedStyle(document.body).getPropertyValue('--pn-scan-top')) || num('nav-capsule-list-bottom-pad-scan');
  const barH = () => document.querySelector('.app-bar')?.offsetHeight || num('app-bar-height');
  const docY = (el, sc) => { let y = 0, n = el; while (n && n !== sc) { y += n.offsetTop; n = n.offsetParent; } return y; };
  // the screen follows on the same spring as the opening; a finger on the list takes over
  const follow = () => { const sc = scroller(), s = spring(sc.scrollTop, 0.3, (x) => { sc.scrollTop = x; }); const stop = () => { live.delete(s); s.v = 0; }; ['wheel', 'touchstart', 'pointerdown'].forEach((n) => sc.addEventListener(n, stop, { passive: true })); return { go(y, name) { s.x = sc.scrollTop; s.to(y, name); } }; };
  const stage = (html) => `${top()}<div class="ex-search">${P.exploreSearch()}</div><div class="ex-secs"><section class="ex-sec" aria-label="Fresher shelf">${head('Fresher shelf', lead)}${html}</section>${rest()}</div><div class="app-pad" data-follow></div>`;

  // ---------- A · Unfold: the notes open beneath the tile's row and the wall moves down to make room ----------
  const A = {
    render: () => stage(`<div><div class="wall" data-band="0">${X.fresher.slice(0, 3).map(tile).join('')}</div><div class="slot" data-slot="0"><div class="panel">${CODES.slice(0, 3).map((c) => layer(c, true)).join('')}</div></div><div class="wall band2" data-band="1">${X.fresher.slice(3).map((r) => tile(r, 1)).join('')}</div><div class="slot" data-slot="1"><div class="panel">${CODES.slice(3).map((c) => layer(c, true)).join('')}</div></div></div>`),
    after: () => {
      const SPRING = 'nav-lens-trail';
      const tiles = [...document.querySelectorAll('[data-course]')]; tiles.forEach(sizeInk);
      const slots = [...document.querySelectorAll('[data-slot]')], band2 = document.querySelector('[data-band="1"]');
      const followers = [...document.querySelectorAll('[data-follow]')];
      const panels = slots.map((s) => s.querySelector('.panel')), layers = panels.map((p) => makeLayers(p, SPRING, 'y'));
      const H = [spring(0, 0.3), spring(0, 0.3)], full = [0, 0], scr = follow();
      let current = null;
      const bandOf = (t) => (t.closest('[data-band]').dataset.band === '0' ? 0 : 1);
      draw = () => {
        const [h0, h1] = [H[0].x, H[1].x];
        panels.forEach((p, i) => { const h = H[i].x; p.style.clipPath = `inset(0 0 ${Math.max(0, full[i] - h)}px 0)`; p.style.visibility = h > 0.5 || layers[i].on ? 'visible' : 'hidden'; layers[i].paint(); });
        band2.style.transform = `translateY(${h0}px)`; slots[1].style.transform = `translateY(${h0}px)`;
        followers.forEach((el) => { el.style.transform = `translateY(${h0 + h1}px)`; });
      };
      settled = () => {};
      const choose = (t) => act(() => {
        const was = current; const code = t.dataset.course, closing = was === t;
        if (was) { paint(was, false); was.setAttribute('aria-expanded', 'false'); }
        const targets = [0, 0];
        if (closing) { current = null; layers.forEach((l) => l.show(null, 0)); }
        else {
          current = t; paint(t, true); t.setAttribute('aria-expanded', 'true');
          const b = bandOf(t), l = layers[b];
          full[b] = l.tallest(); panels[b].style.height = `${full[b]}px`;
          targets[b] = l.height(code);
          l.show(code, -num('space-4')); layers[1 - b].show(null, 0);
          layers[b].on = true;
        }
        H[0].to(targets[0], SPRING); H[1].to(targets[1], SPRING);
        // keep the tile in place and bring its notes above Scan, on the same spring
        const sc = scroller();
        if (!closing) {
          const b = bandOf(t);
          const panelBottom = docY(slots[b], sc) + (b === 1 ? targets[0] : 0) + targets[b];
          const wantBottom = panelBottom - (sc.clientHeight - scan() - num('space-4'));
          const tileTop = docY(t, sc) + (b === 1 ? targets[0] : 0) - barH() - num('space-4');
          const anchored = b === 1 ? sc.scrollTop + (targets[0] - H[0].x) : sc.scrollTop;
          const y = Math.max(0, Math.min(Math.max(anchored, wantBottom), tileTop));
          scr.go(y, SPRING);
        }
      });
      wireTiles(tiles, {}, choose);
      addEventListener('keydown', (e) => { if (e.key === 'Escape' && current) choose(current); });
      draw();
    }
  };

  // ---------- B · Sheet: the tile grows into a sheet that carries its sticker; a row of stickers in it changes course ----------
  const B = {
    render: () => stage(`<div class="wall">${X.fresher.map(tile).join('')}</div>`),
    after: () => {
      const OPEN = 'nav-lens-trail', CLOSE = 'nav-scan-fall';
      const main = document.querySelector('.app-main'), sc = scroller();
      main.insertAdjacentHTML('beforeend', `<div class="scrim" data-scrim></div>
        <section class="sheet" data-sheet role="dialog" aria-modal="true" aria-label="Course resources" tabindex="-1">
          <div class="sheet__white" data-white></div>
          <div class="sheet__hero" data-hero><div class="sheet__inkclip" data-inkclip><div class="sheet__disc" data-disc></div></div></div>
          <div class="sheet__art" data-sart>${CODES.map((c) => `<img class="app-art" data-a="${esc(c)}" src="${SVG}subjects/${COURSES[c][0]}${dark ? '-dark' : ''}.svg" alt="" style="position:absolute;inset:0">`).join('')}</div>
          <h2 class="sheet__code" data-scode></h2>
          <div class="sheet__fade" data-fade><p class="sheet__sub" data-sname></p><p class="sheet__sub" data-scount></p></div>
          <button class="sheet__close px-focusable" data-close aria-label="Close">${icon('close')}</button>
          <div class="sheet__rail" data-rail role="tablist" aria-label="Courses"><span class="sheet__lens" data-lens></span>${CODES.map((c) => `<button class="sheet__cr px-focusable" data-cr="${esc(c)}" role="tab" aria-label="${esc(`${c}, ${COURSES[c][1]}`)}" aria-selected="false"><img class="app-art" src="${SVG}subjects/${COURSES[c][0]}${dark ? '-dark' : ''}.svg" alt=""></button>`).join('')}</div>
          <div class="sheet__list" data-list><div class="sheet__listin" data-listin>${CODES.map((c) => layer(c, false)).join('')}</div></div>
        </section>`);
      const $ = (s) => main.querySelector(s);
      const sheet = $('[data-sheet]'), scrim = $('[data-scrim]'), white = $('[data-white]'), hero = $('[data-hero]'), disc = $('[data-disc]'), sart = $('[data-sart]'), scode = $('[data-scode]'), fade = $('[data-fade]'), rail = $('[data-rail]'), lens = $('[data-lens]'), list = $('[data-list]'), listin = $('[data-listin]'), closeBtn = $('[data-close]');
      const tiles = [...document.querySelectorAll('[data-course]')]; tiles.forEach(sizeInk);
      const crs = [...main.querySelectorAll('[data-cr]')];
      const SW = () => sheet.offsetWidth, SH = () => sheet.offsetHeight;
      const HERO = num('space-14') * 3 + num('space-8'); // 272: sticker, title, rail
      hero.style.height = `${HERO}px`; white.style.transform = 'translateY(0)';
      Object.assign(disc.style, { width: '1800px', height: '1800px', marginLeft: '-900px', marginTop: '-900px' });
      list.style.top = `${HERO}px`;
      const RAILT = HERO - num('space-12') - num('space-5');
      rail.style.top = `${RAILT}px`; rail.style.height = `${num('space-12')}px`;
      fade.style.top = `${RAILT - num('space-5') - 2 * num('type-body-medium-line')}px`;
      const CODE_TOP = RAILT - num('space-5') - 2 * num('type-body-medium-line') - num('type-headline-large-line');
      const ART = num('space-14') + num('space-10'), ARTX = () => SW() - num('space-5') - ART, ARTY = num('space-11');
      const layers = makeLayers(listin, OPEN, 'x');
      const S = { x: spring(0, 0.3), y: spring(0, 0.3), w: spring(0, 0.3), h: spring(0, 0.3), hero: spring(0, 0.3), r: spring(0, 0.05), ax: spring(0, 0.3), ay: spring(0, 0.3), as: spring(1, 0.002), cx: spring(0, 0.3), cy: spring(0, 0.3), cs: spring(1, 0.002), o: spring(0, 0.002), lens: spring(0, 0.3) };
      let current = null, closing = false, handed = false;
      const rectOf = (t) => {
        const cr = t.getBoundingClientRect(), mr = sheet.getBoundingClientRect(); const m = parts.get(t);
        const sc = 1 / (m.card.x || 1), x = cr.left + cr.width * (1 - sc) / 2 - mr.left, y = cr.top + cr.height * (1 - sc) / 2 - mr.top; // the tile's own rect, without the press squeeze
        const a = t.querySelector('[data-art]'), code = t.querySelector('.tile__code');
        return { x, y, w: t.offsetWidth, h: t.offsetHeight, ax: x + a.offsetLeft, ay: y + a.offsetTop, as: a.offsetWidth / ART, cx: x + t.querySelector('.tile__text').offsetLeft + code.offsetLeft, cy: y + t.querySelector('.tile__text').offsetTop + code.offsetTop, cs: parseFloat(getComputedStyle(code).fontSize) / num('type-headline-large-size') };
      };
      const artOf = (c) => main.querySelectorAll(`[data-a="${CSS.escape(c)}"]`);
      const setCourse = (c) => { artOf(c)[0] && main.querySelectorAll('[data-a]').forEach((i) => i.classList.toggle('is-on', i.dataset.a === c)); scode.textContent = c; main.querySelector('[data-sname]').textContent = COURSES[c][1]; main.querySelector('[data-scount]').textContent = countText(c); };
      const lensTo = (i) => { S.lens.to(i, 'nav-lens-lead'); crs.forEach((b, k) => b.setAttribute('aria-selected', String(k === i))); };
      const railStep = () => { const w = crs[0].offsetWidth; lens.style.width = `${w}px`; lens.style.transform = `translateX(${S.lens.x * w}px)`; };
      draw = () => {
        const x = S.x.x, y = S.y.x, w = S.w.x, h = S.h.x, r = S.r.x, hh = S.hero.x, o = S.o.x, sw = SW(), sh = SH();
        sheet.style.clipPath = `inset(${y}px ${sw - x - w}px ${sh - y - h}px ${x}px round ${r}px)`;
        hero.style.clipPath = `inset(${y}px ${sw - x - w}px ${HERO - y - hh}px ${x}px)`;
        white.style.transform = `translateY(${y + hh}px)`;
        const disct = current && parts.get(current); const inkx = disct ? disct.ink.x : 1;
        const artCx = S.ax.x + (ART * S.as.x) / 2, artCy = S.ay.x + (ART * S.as.x) / 2;
        const reach = Math.max(Math.hypot(artCx - x, artCy - y), Math.hypot(x + w - artCx, artCy - y), Math.hypot(artCx - x, y + hh - artCy), Math.hypot(x + w - artCx, y + hh - artCy)) + 2;
        disc.style.transform = `translate(${artCx}px, ${artCy}px) scale(${Math.max(0, inkx) * reach / 900})`;
        const pop = disct ? disct.art.x : 0;
        sart.style.transform = `translate(${S.ax.x}px, ${S.ay.x}px) scale(${S.as.x * (1 + pop)})`;
        scode.style.transform = `translate(${S.cx.x}px, ${S.cy.x}px) scale(${S.cs.x})`;
        const f = Math.pow(Math.max(0, o), 2); fade.style.opacity = f; rail.style.opacity = f; closeBtn.style.opacity = f; list.style.opacity = f;
        fade.style.transform = `translate(0, ${(1 - o) * num('space-3')}px)`;
        scrim.style.opacity = Math.max(0, o) * num('sheet-scrim-opacity');
        railStep(); layers.paint();
        if (closing && !handed && current && Math.abs(S.y.x - S.y.goal) < 2 && Math.abs(S.h.x - S.h.goal) < 2) { handed = true; hideShell(); paint(current, false); current.setAttribute('aria-expanded', 'false'); current = null; }
      };
      const hideShell = () => { sheet.style.visibility = 'hidden'; scrim.style.visibility = 'hidden'; scrim.style.pointerEvents = 'none'; rail.style.pointerEvents = ''; };
      settled = () => { if (closing && !handed && current) { handed = true; hideShell(); paint(current, false); current.setAttribute('aria-expanded', 'false'); current = null; } };
      const open = (t, viaTap) => {
        const c = t.dataset.course, wasOpen = current && !closing;
        if (current && current !== t) { paint(current, false, false); current.setAttribute('aria-expanded', 'false'); }
        const dir = current && current !== t ? Math.sign(CODES.indexOf(c) - CODES.indexOf(current.dataset.course)) || 1 : 0;
        const fresh = !current || closing;
        if (current !== t) paint(t, true, viaTap);
        if (!fresh) parts.get(t).ink.set(1); // the shell is already dark: the new course must not re-spread under it
        current = t; closing = false; handed = false;
        t.setAttribute('aria-expanded', 'true'); setCourse(c);
        sheet.style.visibility = 'visible'; scrim.style.visibility = 'visible'; scrim.style.pointerEvents = 'auto'; sc.inert = false;
        const R = rectOf(t), sw = SW(), sh = SH();
        if (fresh && S.h.x < 1) { // starting from rest: the shell is the tile
          S.x.set(R.x); S.y.set(R.y); S.w.set(R.w); S.h.set(R.h); S.hero.set(R.h); S.r.set(num('radius-card'));
          S.ax.set(R.ax); S.ay.set(R.ay); S.as.set(R.as); S.cx.set(R.cx); S.cy.set(R.cy); S.cs.set(R.cs); S.o.set(0);
        }
        Object.entries({ x: 0, y: 0, w: sw, h: sh, hero: HERO, r: num('radius-sheet'), ax: ARTX(), ay: ARTY, as: 1, cx: 0, cy: CODE_TOP, cs: 1, o: 1 }).forEach(([k, g]) => S[k].to(g, OPEN));
        layers.show(c, dir ? dir * num('space-9') : 0);
        lensTo(CODES.indexOf(c));
        if (reduced() || wasOpen) sc.inert = true;
        else setTimeout(() => { if (current === t && !closing) sc.inert = true; }, 320 / speed);
        if (!wasOpen) sheet.focus({ preventScroll: true });
      };
      const close = () => { if (!current || closing) return;
        closing = true; handed = false; sc.inert = false; scrim.style.pointerEvents = 'none';
        const R = rectOf(current); current.focus?.({ preventScroll: true });
        Object.entries({ x: R.x, y: R.y, w: R.w, h: R.h, hero: R.h, r: num('radius-card'), ax: R.ax, ay: R.ay, as: R.as, cx: R.cx, cy: R.cy, cs: R.cs, o: 0 }).forEach(([k, g]) => S[k].to(g, CLOSE));
      };
      wireTiles(tiles, { }, (t) => act(() => { if (current === t && !closing) close(); else open(t, true); }));
      crs.forEach((b) => b.addEventListener('click', () => { const t = tiles.find((x) => x.dataset.course === b.dataset.cr); if (t !== current) act(() => open(t, false)); }));
      closeBtn.addEventListener('click', () => act(close));
      scrim.addEventListener('click', (e) => { // while opening a tap still reaches the wall under the scrim; the newest tap wins
        if (closing || !current) return;
        if (!sc.inert) { const t = document.elementsFromPoint(e.clientX, e.clientY).find((n) => n.matches?.('[data-course]')); if (t && t !== current) { act(() => open(t, true)); return; } }
        act(close);
      });
      addEventListener('keydown', (e) => { if (e.key === 'Escape' && current && !closing) act(close); });
      draw();
    }
  };

  // ---------- C · Glide: the wall stays; the page glides up and the notes travel out of the tile to their places below the wall ----------
  const C = {
    render: () => stage(`<div><div class="wall">${X.fresher.map(tile).join('')}</div><div class="slot" data-slot="c"><div class="panel">${CODES.map((c) => layer(c, true)).join('')}</div></div></div>`),
    after: () => {
      const SPRING = 'nav-lens-trail', STAGGER = num('duration-instant') / 2;
      const tiles = [...document.querySelectorAll('[data-course]')]; tiles.forEach(sizeInk);
      const sc = scroller(), slot = document.querySelector('[data-slot="c"]'), panel = slot.querySelector('.panel');
      const followers = [...document.querySelectorAll('[data-follow]')];
      const layers = {};
      panel.querySelectorAll('[data-layer]').forEach((el) => {
        layers[el.dataset.layer] = { el, on: false, head: spring(0, 0.002), cards: [...el.querySelectorAll('li')].map((li) => ({ li, x: spring(0, 0.3), y: spring(0, 0.3), s: spring(1, 0.002), o: spring(0, 0.002), arriving: false })) };
        el.inert = true;
      });
      const H = spring(0, 0.3), scr = follow();
      let current = null, timers = [], from = 0, moved = false;
      ['wheel', 'touchmove'].forEach((n) => sc.addEventListener(n, () => { moved = true; }, { passive: true }));
      const originOf = (card, t) => { const r = card.li, cx = r.offsetLeft + r.offsetWidth / 2, cy = docY(r, sc) + r.offsetHeight / 2, tx = t.offsetLeft + t.offsetWidth / 2, ty = docY(t, sc) + t.offsetHeight / 2; return { x: tx - cx, y: ty - cy, s: t.offsetWidth / r.offsetWidth }; };
      const tileOf = (code) => tiles.find((t) => t.dataset.course === code);
      const paintLayer = (l) => {
        const any = l.on || l.head.x > 0.01 || l.cards.some((c) => c.o.x > 0.01);
        l.el.style.visibility = any ? 'visible' : 'hidden'; l.el.style.opacity = any ? 1 : 0;
        l.el.firstElementChild.style.opacity = Math.max(0, l.head.x);
        l.cards.forEach((c) => { c.li.style.opacity = Math.min(1, Math.max(0, c.arriving ? c.o.x * 3 : c.o.x)); c.li.style.transform = `translate(${c.x.x}px, ${c.y.x}px) scale(${c.s.x})`; });
      };
      draw = () => {
        const list = Object.values(layers); list.forEach(paintLayer);
        // the tile that is sending or taking back cards stays on top, so they come out from under it
        tiles.forEach((t) => { const l = layers[t.dataset.course]; t.style.zIndex = l.on || l.cards.some((c) => c.o.x > 0.01) ? 2 : ''; });
        panel.style.visibility = H.x > 0.5 || list.some((l) => l.on) ? 'visible' : 'hidden';
        followers.forEach((el) => { el.style.transform = `translateY(${H.x}px)`; });
      };
      const stagger = (fn, i) => { if (reduced() || !i) { fn(); return; } timers.push(setTimeout(fn, (i * STAGGER) / speed)); };
      const show = (code, t) => { timers.forEach(clearTimeout); timers = [];
        Object.entries(layers).forEach(([c, l]) => { const on = c === code; l.on = on; l.el.inert = !on;
          if (on) { l.head.to(1, SPRING); l.cards.forEach((card, i) => {
            if (!card.arriving) { card.arriving = true; card.o.x = Math.min(1, Math.max(0, card.o.x)) / 3; }
            if (card.o.x < 0.02) { const o = originOf(card, t); card.x.set(o.x); card.y.set(o.y); card.s.set(o.s); }
            stagger(() => { card.x.to(0, SPRING); card.y.to(0, SPRING); card.s.to(1, SPRING); card.o.to(1, SPRING); }, i); }); }
          else { l.head.to(0, SPRING); const home = tileOf(c); l.cards.forEach((card) => {
            if (card.arriving) { card.arriving = false; card.o.x = Math.min(1, Math.max(0, card.o.x * 3)); }
            // closing takes the cards back into their tile; changing course lets them fade where they are
            if (!code) { const o = originOf(card, home); card.x.to(o.x, SPRING); card.y.to(o.y, SPRING); card.s.to(o.s, SPRING); }
            card.o.to(0, 'nav-scan-fall'); }); }
        }); };
      const choose = (t) => act(() => {
        const was = current, code = t.dataset.course, closing = was === t;
        if (was) { paint(was, false, !closing); was.setAttribute('aria-expanded', 'false'); }
        if (closing) { current = null; show(null, t); H.to(0, SPRING); if (!moved) scr.go(from, SPRING); return; }
        if (!was) { from = sc.scrollTop; moved = false; }
        current = t; paint(t, true); t.setAttribute('aria-expanded', 'true');
        const l = layers[code], h = l.el.offsetHeight; panel.style.height = `${h}px`;
        show(code, t); H.to(h, SPRING);
        // the glide: as far as the notes need, never so far that the tapped tile leaves the screen
        const tileTop = docY(t, sc) - barH() - num('space-4'), listBottom = docY(slot, sc) + h;
        const need = listBottom - (sc.clientHeight - scan() - num('space-4'));
        scr.go(Math.max(0, Math.min(Math.max(sc.scrollTop, need), tileTop)), SPRING);
      });
      wireTiles(tiles, {}, choose);
      addEventListener('keydown', (e) => { if (e.key === 'Escape' && current) choose(current); });
      draw();
    }
  };

  const V = { a: A, b: B, c: C }[v] || C;
  P.mount({
    screen: 'S30', dir: 'a', nav: 'explore',
    render: V.render,
    fab: () => P.fab('Scan', 'scanFilled', 'Scan'),
    after: () => {
      P.wireExplore();
      V.after();
      document.addEventListener('click', (e) => {
        if (e.target.closest('[data-res]')) { P.note('Resource (S32)'); return; }
        if (e.target.closest('[data-all]')) { P.note('Results (S31)'); return; }
        const b = e.target.closest('[data-nav], [data-fab]'); if (!b) return; e.stopPropagation(); if (b.dataset.nav !== 'explore') P.note(b.dataset.nav ? b.textContent.trim() : 'Scanner (S20)');
      }, true);
      window.N044 = { setSpeed(x) { speed = x; document.documentElement.style.setProperty('--speed', x); } };
    }
  });
})();

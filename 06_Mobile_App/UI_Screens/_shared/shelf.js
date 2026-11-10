/* Library Covers (Mikky's pick, library-shelf B): books on shelves for S10, S14, S15 and S16.
   P.shelf draws the shelf and runs the pull: tap a book, it lifts, turns and opens, then the page's own click handler navigates (the book never owns the route).
   Search (common.js wireLibrarySearch) hides list items; a list is a flat <ul>, so the remaining books close up by themselves. */
(function () {
  'use strict';
  const { icon, esc, num } = window.P;
  const PG = window.PlixPages;
  const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const cssN = (n) => parseFloat(getComputedStyle(document.documentElement).getPropertyValue(n));

  // Book colour and sticker by subject. Proposed as a token (see the report): sticker palette only, never Iris.
  const SUBJ = { mth: ['coral', 'mathematics'], chm: ['teal', 'chemistry'], phy: ['butter', 'physics'], gst: ['cocoa', 'english'], bio: ['aqua', 'microbiology'], csc: ['sky', 'computer-science'], eco: ['sand', 'economics'], sma: ['apricot', 'statistics'] };
  const ART = (name) => `../_shared/covers/${name}.svg`;
  const themed = (name) => `${name}${P.params.theme === 'dark' ? '-dark' : ''}`;
  const art = (name) => `<img class="app-art" src="${ART(themed(name))}" alt="">`;
  const codeOf = (x) => x.code || (x.spec && x.spec.code) || (String(x.title).match(/^[A-Z]{2,4} \d{3}/) || [])[0] || '';
  function labelOf(x) {
    if (x.id === 'form') return 'Hostel form';
    const c = codeOf(x), kind = x.spec && x.spec.kind;
    if (c && kind === 'exam') return `${c} past Qs`;
    return c || String(x.title).split(/\s+/).slice(0, 2).join(' ');
  }
  const pagesWord = (p) => `${num(p)} ${p === 1 ? 'page' : 'pages'}`;
  // Width from real page count. Proposed tokens: width per page 1.2 dp, edge per page 0.4 dp (see the report).
  const spineW = (p) => Math.round(Math.min(cssN('--plix-space-8') + p * 1.2, cssN('--plix-space-8') * 4));
  const edgeW = (p) => Math.round(Math.min(cssN('--plix-space-2') + p * 0.4, cssN('--plix-space-9')));
  const stripes = (e) => Array.from({ length: Math.max(1, Math.floor(e / 4)) }, () => '<i></i>').join('');
  const THIN = 9;

  const bookPaint = (m) => (m.gone ? '--c:var(--plix-surface-container);--on:var(--plix-ink-muted)' : `--c:var(--plix-tag-${m.sj[0]});--on:var(--plix-tag-${m.sj[0]}-on)`);
  const models = new Map(); let nextId = 1;
  function book(x, o = {}) {
    const sj = SUBJ[x.spec && x.spec.subj] || ['sand', 'study-materials'];
    const id = `b${nextId++}`;
    const label = o.label || labelOf(x), gone = !!o.gone;
    const m = { x, o, label, sj, gone, pages: x.pages };
    models.set(id, m);
    const c = bookPaint(m);
    const hidden = `<span class="vh">${esc(x.title)}${o.search ? ` ${esc(o.search)}` : ''}</span>`;
    const talk = o.talk ? `<span class="sb-talk">${o.talk}</span>` : '';
    const flag = o.flag ? `<span class="sb-flag">${icon(o.flag)}</span>` : '';
    const dot = o.isNew ? '<i class="sb-new"></i>' : '';
    if (x.pages <= THIN && !gone) {
      return `<li class="sb-item"><button type="button" class="sb-bk px-focusable" data-book="${id}" ${o.attrs || ''} aria-label="${esc(o.aria || x.title)}" style="--w:${spineW(x.pages)}px;${c}">${flag}<span class="sb-bk__code" dir="auto">${esc(label)}</span><span class="sb-bk__n plix-num">${num(x.pages)}</span>${dot}${hidden}</button>${talk}</li>`;
    }
    const e = edgeW(x.pages);
    return `<li class="sb-item"><button type="button" class="sb-cv px-focusable" data-book="${id}" ${o.attrs || ''} aria-label="${esc(o.aria || x.title)}" style="--e:${e}px;${c}">${coverInner(m, e, flag, dot)}${hidden}</button>${talk}</li>`;
  }
  const coverInner = (m, e, flag = '', dot = '') => `<span class="sb-cv__face">${m.gone ? '' : `<img class="sb-cv__art" src="${ART(m.sj[1])}" alt="">`}<span class="sb-cv__t"><span class="sb-cv__code" dir="auto">${esc(m.label)}</span><span class="sb-cv__n plix-num">${esc(m.o.sub || pagesWord(m.pages))}</span></span>${flag}${dot}</span><span class="sb-cv__edge" style="--e:${e}px">${stripes(e)}</span><span class="sb-cv__back"></span>`;
  const box = (name, n, attrs, aria) => `<li class="sb-item"><button type="button" class="sb-box px-focusable" ${attrs} aria-label="${esc(aria)}"><span class="sb-box__hole"></span><span class="sb-box__name" dir="auto">${esc(name)}</span><span class="sb-box__n plix-num">${num(n)}</span></button></li>`;
  const list = (items, label) => `<ul class="sb-list" aria-label="${esc(label)}">${items.join('')}</ul>`;
  const skeleton = (n, label) => `<ul class="sb-list" role="status" aria-label="${esc(label)}">${Array.from({ length: n }, () => '<li class="sb-item" aria-hidden="true"><span class="px-skel sb-skel"></span></li>').join('')}</ul>`;
  const strip = (rows) => (rows.length ? `<ul class="sb-strip">${rows.join('')}</ul>` : '');
  const empty = ({ art, head, body, acts = '' }) => `<div class="sb-empty"><div class="sb-empty__stage"><span class="sb-empty__end sb-empty__end--l"></span><img class="sb-empty__art" src="${ART(themed(art))}" alt=""><span class="sb-empty__end sb-empty__end--r"></span></div><div class="sb-empty__copy"><h2 class="sb-empty__h">${esc(head)}</h2>${body ? `<p class="sb-empty__b" dir="auto">${esc(body)}</p>` : ''}</div>${acts ? `<div class="sb-empty__acts">${acts}</div>` : ''}</div>`;

  /* ---------- a bookend after the last visible book, when there's room for one ---------- */
  function endShelves() {
    document.querySelectorAll('.sb-list').forEach((ul) => {
      const items = [...ul.children].filter((c) => c.style.display !== 'none' && c.querySelector('[data-book], .sb-box'));
      const last = items[items.length - 1];
      const room = last && ul.getBoundingClientRect().right - cssN('--plix-inset-screen') - last.getBoundingClientRect().right;
      const want = last && room > cssN('--plix-space-9') ? last : null;
      const now = ul.querySelector('.sb-bookend');
      if (now && now.parentElement === want) return;
      if (now) now.remove();
      if (want) { const b = document.createElement('span'); b.className = 'sb-bookend'; b.setAttribute('aria-hidden', 'true'); want.appendChild(b); }
    });
  }

  /* ---------- hold: full name, pages, status, actions ---------- */
  let longed = false;
  function closePeek() { const p = document.querySelector('[data-sb-peek]'); if (p) p.remove(); }
  function peek(m, el) {
    closePeek();
    const v = (typeof m.o.peek === 'function' ? m.o.peek() : m.o.peek) || {};
    const wrap = document.createElement('div');
    wrap.className = 'sb-peek px-scrim'; wrap.dataset.sbPeek = '';
    const acts = (v.actions || []).map((a, i) => (a.disabled ? `<button type="button" class="px-btn px-btn--text px-sl px-focusable" disabled>${esc(a.label)}</button>` : a.primary ? `<button type="button" class="sb-btn px-focusable" data-a="${i}">${esc(a.label)}</button>` : `<button type="button" class="px-btn px-btn--outlined px-sl px-focusable" data-a="${i}">${esc(a.label)}</button>`)).join('');
    wrap.innerHTML = `<div class="px-sheet" role="dialog" aria-modal="true" aria-label="${esc(m.x.title)}"><div class="px-sheet__handle"></div>
      <div class="sb-peek__top">${m.gone ? '' : `<img class="sb-peek__art" src="${ART(m.sj[1])}" alt="">`}<div><h3 class="px-sheet__title" dir="auto">${esc(m.x.title)}</h3><p class="sb-peek__meta">${esc(v.meta || pagesWord(m.pages))}</p></div></div>
      ${v.who ? `<div class="sb-peek__who">${v.who}</div>` : ''}${v.note ? `<p class="sb-peek__note" dir="auto">${esc(v.note)}</p>` : ''}
      ${(v.lines && v.lines.length) ? `<div class="sb-peek__lines">${v.lines.join('')}</div>` : ''}
      <div class="sb-peek__acts">${acts}</div></div>`;
    document.querySelector('.app-main').appendChild(wrap);
    wrap.addEventListener('click', (e) => {
      const a = e.target.closest('[data-a]');
      if (a) { const act = v.actions[Number(a.dataset.a)]; longed = false; closePeek(); act.run && act.run(el); return; }
      if (e.target === wrap) closePeek();
    });
    const sheet = wrap.querySelector('.px-sheet'); sheet.tabIndex = -1; sheet.focus({ preventScroll: true });
  }

  /* ---------- the pull: two springs, one stand-in book, then the page's own click navigates ---------- */
  let R = null;
  const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
  const seg = (x, a, b) => clamp((x - a) / (b - a));
  const ss = (t) => t * t * (3 - 2 * t);
  const lerp = (a, b, t) => a + (b - a) * t;
  const springOf = (name) => ({ r: cssN(`--plix-spring-${name}-response`) / 1000, z: cssN(`--plix-spring-${name}-damping`) });
  function step(o, x, v, target, sp, dt) {
    const k = (2 * Math.PI / sp.r) ** 2, c = 4 * Math.PI * sp.z / sp.r;
    const n = Math.max(1, Math.ceil(dt * 240)), h = dt / n;
    for (let i = 0; i < n; i++) { const a = -k * (o[x] - target) - c * o[v]; o[v] += a * h; o[x] += o[v] * h; }
  }
  function passClick(el) { el.dataset.sbPass = '1'; el.click(); delete el.dataset.sbPass; }

  function pull(m, el) {
    const main = document.querySelector('.app-main');
    const mr = main.getBoundingClientRect(), r0 = el.getBoundingClientRect();
    const isCover = el.classList.contains('sb-cv');
    const H = Math.round(r0.height), W = isCover ? cssN('--plix-space-5') : Math.round(r0.width);
    const coverW = isCover ? Math.round(r0.width) : Math.round(H * 0.72);
    const s1 = Math.min(200 / coverW, (mr.height * 0.5) / H);
    const startX = isCover ? r0.left - mr.left - W : r0.left - mr.left, startY = r0.top - mr.top;
    const endX = (mr.width - coverW * s1) / 2 - W, endY = mr.height * 0.42 - H / 2;
    const c = `--c:var(--plix-tag-${m.sj[0]});--on:var(--plix-tag-${m.sj[0]}-on)`;
    const paper = m.x.sessions ? P.docPaper(m.x, 0, 'paper--m', 'First page') : P.paper(m.x.id, 0, 'paper--m', 'First page');
    const node = document.createElement('div');
    node.className = 'sb-pull'; node.setAttribute('aria-hidden', 'true');
    const e = edgeW(m.pages);
    node.innerHTML = `<div class="sb-pp">${paper}</div><div class="sb-pz" style="width:${W}px;height:${H}px"><div class="sb-pb" style="transform-origin:${W}px 50%">
      ${isCover ? '' : `<div class="sb-ps"><div class="sb-bk" style="${c};--w:${W}px">${el.innerHTML}</div></div>`}
      <div class="sb-pc" style="left:${W}px;width:${coverW}px"><div class="sb-cv" style="${c}">${coverInner(m, e)}</div></div></div></div>`;
    main.appendChild(node);
    PG.hydrate(node);
    el.style.visibility = 'hidden';
    // the neighbours on this shelf close the gap
    const li = el.closest('li'); const row = li.offsetTop;
    const hood = []; for (let n = li.nextElementSibling, i = 0; n; n = n.nextElementSibling) { if (n.style.display === 'none') continue; if (n.offsetTop !== row) break; const t = n.querySelector('button'); if (t) hood.push({ el: t, p: 0, v: 0, delay: i++ * 14 }); }
    const gap = parseFloat(getComputedStyle(li.parentElement).columnGap) || 0;
    R = { m, el, node, zEl: node.querySelector('.sb-pz'), bookEl: node.querySelector('.sb-pb'), coverEl: node.querySelector('.sb-pc'), pageEl: node.querySelector('.sb-pp'), hood, shift: r0.width + gap, dir: 1, x: 0, vx: 0, y: 0, vy: 0, last: performance.now(), since: performance.now(), startX, startY, endX, endY, s1, coverW, H, W, isCover, mw: mr.width, mh: mr.height, sX: springOf('nav-lens-trail'), sY: springOf('nav-scan-fall'), sN: springOf('nav-lens-lead'), fired: false };
    node.addEventListener('click', () => { if (R && !R.fired) { R.dir = -R.dir; R.since = performance.now(); } });
    paint();
    requestAnimationFrame(tick);
  }
  function paint() {
    const { x, y, W, H, coverW, s1 } = R;
    const go = ss(seg(x, 0.22, 1));
    const lift = Math.sin(seg(x, 0, 0.7) * Math.PI) * cssN('--plix-space-8');
    R.zEl.style.transform = `translate3d(${lerp(R.startX, R.endX, go).toFixed(2)}px, ${(lerp(R.startY, R.endY, go) - lift).toFixed(2)}px, 0)`;
    const turn = R.isCover ? -90 : -90 * ss(seg(x, 0.25, 0.9));
    R.bookEl.style.transform = `rotateY(${turn.toFixed(2)}deg) scale(${lerp(1, s1, go).toFixed(4)})`;
    R.coverEl.style.transform = `rotateY(${(90 - 118 * ss(seg(y, 0, 0.75))).toFixed(2)}deg)`;
    const ex = ss(seg(y, 0.3, 1));
    const cL = (R.mw - coverW * s1) / 2, cT = R.mh * 0.42 - H * s1 / 2, cW = coverW * s1, cH = H * s1;
    const L = lerp(cL, 0, ex), T = lerp(cT, 0, ex), Ri = lerp(R.mw - cL - cW, 0, ex), B = lerp(R.mh - cT - cH, 0, ex);
    R.pageEl.style.opacity = y > 0.02 ? 1 : 0;
    R.pageEl.style.clipPath = `inset(${T.toFixed(1)}px ${Ri.toFixed(1)}px ${B.toFixed(1)}px ${L.toFixed(1)}px round ${lerp(cssN('--plix-radius-sm'), 0, ex).toFixed(1)}px)`;
  }
  function tick(now) {
    if (!R) return;
    const dt = Math.min(0.034, (now - R.last) / 1000); R.last = now;
    let tX, tY;
    if (R.dir > 0) { tX = 1; tY = R.x > 0.82 ? 1 : 0; } else { tY = 0; tX = R.y < 0.22 ? 0 : 1; }
    step(R, 'x', 'vx', tX, R.sX, dt); step(R, 'y', 'vy', tY, R.sY, dt);
    const nT = R.dir > 0 && R.x > 0.2 ? -R.shift : 0;
    R.hood.forEach((n) => { if (now - R.since >= n.delay) n.t = nT; step(n, 'p', 'v', n.t || 0, R.sN, dt); n.el.style.setProperty('--nx', `${n.p.toFixed(2)}px`); });
    paint();
    if (!R.fired && R.dir > 0 && R.y > 0.5) { R.fired = true; const el = R.el; passClick(el); watchCovered(); }
    const hoodDone = R.hood.every((n) => Math.abs(n.p - (n.t || 0)) < 0.2 && Math.abs(n.v) < 1);
    if (R.dir < 0 && R.x < 0.004 && R.y < 0.004 && Math.abs(R.vx) < 0.05 && hoodDone) { reset(); return; }
    if (R.fired && R.y > 0.997 && Math.abs(R.vy) < 0.05) return; // rests as a full page until the next screen covers it
    requestAnimationFrame(tick);
  }
  function reset() {
    if (!R) return;
    R.el.style.visibility = '';
    R.node.remove();
    R.hood.forEach((n) => n.el.style.removeProperty('--nx'));
    R = null;
  }
  // the document has taken over: put the book back quietly, so Back finds the shelf as it was left
  function watchCovered() {
    const started = performance.now();
    const frame = window.frameElement;
    const check = () => {
      if (!R) return;
      const gone = frame && frame.closest('.is-hidden');
      if (gone || performance.now() - started > 2000) { reset(); return; }
      setTimeout(check, 100);
    };
    setTimeout(check, 450);
  }

  /* ---------- wiring ---------- */
  function wire() {
    document.body.classList.add('sb-page');
    let timer = null, down = null;
    addEventListener('pointerdown', (e) => {
      longed = false;
      const el = e.target.closest && e.target.closest('[data-book]'); if (!el || e.button) return;
      down = [e.clientX, e.clientY];
      timer = setTimeout(() => { timer = null; longed = true; const m = models.get(el.dataset.book); if (m) peek(m, el); }, 420);
    });
    addEventListener('pointermove', (e) => { if (timer && down && Math.hypot(e.clientX - down[0], e.clientY - down[1]) > 10) { clearTimeout(timer); timer = null; } });
    const stop = () => { if (timer) { clearTimeout(timer); timer = null; } };
    addEventListener('pointerup', stop); addEventListener('pointercancel', stop);
    document.addEventListener('contextmenu', (e) => { const el = e.target.closest && e.target.closest('[data-book]'); if (!el) return; e.preventDefault(); stop(); const m = models.get(el.dataset.book); if (m) peek(m, el); });
    // capture: before the page's and the prototype's own listeners, so a tap plays the pull first and then lets the click through
    document.addEventListener('click', (e) => {
      const el = e.target.closest && e.target.closest('[data-book]');
      if (!el || el.dataset.sbPass) return;
      if (longed) { longed = false; e.stopImmediatePropagation(); e.preventDefault(); return; }
      const m = models.get(el.dataset.book);
      if (m && m.gone) { if (m.o.tapPeek) { e.stopImmediatePropagation(); peek(m, el); } return; } // nothing to open: the hold sheet, or the page's own "no longer available" answer
      if (R) { e.stopImmediatePropagation(); return; }
      if (reduced()) return; // the normal route; the prototype does the 150 ms cross-fade
      e.stopImmediatePropagation();
      if (m) pull(m, el);
    }, true);
    document.addEventListener('keydown', (e) => { if (e.key === 'Escape') closePeek(); });
    addEventListener('pageshow', () => { if (R) reset(); });
    const refresh = () => endShelves();
    // search hides list items; a Delete removes one. The pull's own per-frame styles land on buttons, so they're ignored here.
    const real = (n) => !(n.classList && n.classList.contains('sb-bookend'));
    new MutationObserver((list) => { if (list.some((r) => (r.type === 'attributes' ? r.target.tagName === 'LI' : [...r.addedNodes, ...r.removedNodes].some(real)))) refresh(); })
      .observe(document.querySelector('[role="tabpanel"]') || document.body, { subtree: true, attributes: true, attributeFilter: ['style'], childList: true });
    addEventListener('resize', refresh);
    refresh();
  }

  Object.assign(window.P, { shelf: { book, box, list, skeleton, strip, empty, art, ART, themed, wire, pagesWord } });
})();

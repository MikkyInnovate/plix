/* S12 "pages added" confirmation, version B "Counted in" (picked by Mikky 2026-11-09). Ported from Prototypes/versions/pages-added/screen.js.
   The new pages are in the grid already, dimmed. A stack of their real thumbnails in the bar gains sheets as "Added 1…N" ticks and each page comes up to full.
   The bar slips away after the snackbar hold; swipe down dismisses. Undo reverses it (sheets lift off, count ticks down, grid closes), then runs the real undo.
   One clock (rAF) drives every Mover: springs from DS tokens, writing transform and opacity only, retargetable mid-flight so Undo can interrupt the count.
   PlixAdded.show({ tiles, onUndo, onMove, move }) · PlixAdded.addPages(doc, n, rerender, onMove) (S12) · PlixAdded.whenShown(fn). */
(function () {
  'use strict';
  const P = window.P, PG = window.PlixPages;
  const reduce = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const tok = (name) => parseFloat(getComputedStyle(document.documentElement).getPropertyValue(name));
  const spring = (name) => { const w = (2 * Math.PI) / (tok(`--plix-spring-${name}-response`) / 1000); return { k: w * w, c: 2 * tok(`--plix-spring-${name}-damping`) * w }; };
  const T = {
    instant: () => tok('--plix-duration-instant'), fast: () => tok('--plix-duration-fast'), reduced: () => tok('--plix-motion-reduced-duration'),
    barIn: () => tok('--plix-motion-snackbar-enter-duration'), barOut: () => tok('--plix-motion-snackbar-exit-duration'), hold: () => tok('--plix-snackbar-duration-with-action'),
    stagger: () => tok('--plix-nav-capsule-scan-liquid-ripple-stagger-duration'),
    lift: () => tok('--plix-space-9'), nudge: () => tok('--plix-space-5'), drop: () => tok('--plix-space-4'), press: () => tok('--plix-nav-capsule-press-scale'), dim: () => tok('--plix-state-disabled-content')
  };
  const SPAN = 900; // a big add still counts inside about a second: the per-page beat shrinks to fit

  // ---------- clock and movers ----------
  const Clock = { t: 0, tasks: [], raf: 0, last: 0 };
  const active = new Set();
  const busy = () => active.size || Clock.tasks.length;
  function frame(now) { Clock.raf = 0; const dt = Math.min(now - Clock.last, 64); Clock.last = now; tick(dt); if (busy()) Clock.raf = requestAnimationFrame(frame); }
  function wake() { if (Clock.raf) return; Clock.last = performance.now(); Clock.raf = requestAnimationFrame(frame); }
  function tick(ms) {
    Clock.t += ms;
    Clock.tasks.filter((x) => x.at <= Clock.t).forEach((x) => { Clock.tasks.splice(Clock.tasks.indexOf(x), 1); x.fn(); });
    active.forEach((m) => m.step(ms / 1000));
  }
  const after = (ms, fn) => { Clock.tasks.push({ at: Clock.t + ms, fn }); wake(); };

  const channel = (x) => ({ x, v: 0, to: x, sp: null });
  class Mover {
    constructor(el) { this.el = el; this.y = channel(0); this.s = channel(1); this.o = { x: 1, from: 1, to: 1, t: 0, d: 0 }; this.cb = null; }
    set({ y, s, o }) {
      if (y !== undefined) Object.assign(this.y, channel(y));
      if (s !== undefined) Object.assign(this.s, channel(s));
      if (o !== undefined) Object.assign(this.o, { x: o, from: o, to: o, t: 0, d: 0 });
      this.write(); return this;
    }
    to({ y, s, o, spring: sp, fade, cb }) {
      if (reduce()) { this.set({ y, s }); fade = fade === undefined ? fade : T.reduced(); }
      else { if (y !== undefined) { this.y.to = y; this.y.sp = sp; } if (s !== undefined) { this.s.to = s; this.s.sp = sp; } }
      if (o !== undefined) Object.assign(this.o, { from: this.o.x, to: o, t: 0, d: fade || 0 });
      if (cb) this.cb = cb;
      this.el.style.willChange = 'transform, opacity';
      active.add(this); wake(); return this;
    }
    step(dt) {
      let moving = false;
      for (const c of [this.y, this.s]) {
        if (!c.sp) continue;
        for (let i = 0, n = Math.max(1, Math.ceil(dt * 240)), h = dt / n; i < n; i++) { c.v += (-c.sp.k * (c.x - c.to) - c.sp.c * c.v) * h; c.x += c.v * h; }
        if (Math.abs(c.x - c.to) < 0.04 && Math.abs(c.v) < 0.4) { c.x = c.to; c.v = 0; c.sp = null; } else moving = true;
      }
      const o = this.o;
      if (o.x !== o.to) { o.t += dt * 1000; const p = o.d ? Math.min(1, o.t / o.d) : 1; o.x = o.from + (o.to - o.from) * p; if (p < 1) moving = true; else o.x = o.to; }
      this.write();
      if (!moving) { active.delete(this); this.el.style.willChange = ''; const cb = this.cb; this.cb = null; cb?.(); }
    }
    write() {
      const { y, s, o } = this;
      this.el.style.transform = y.x === 0 && s.x === 1 ? '' : `translate3d(0, ${y.x}px, 0) scale(${s.x})`;
      this.el.style.opacity = o.x === 1 ? '' : o.x;
    }
  }
  const movers = new WeakMap();
  const M = (el) => { let m = movers.get(el); if (!m) { m = new Mover(el); movers.set(el, m); } return m; };

  // ---------- the moment ----------
  let cur = null; // { bar, ts, n, base, landed, stage, dragging, swiped, o }
  const sc = () => document.querySelector('.scroll');
  const numOf = (el) => parseInt((el.textContent || '').replace(/[^\d]/g, ''), 10) || 0;

  function reset() {
    Clock.tasks = []; active.forEach((m) => { m.el.style.willChange = ''; }); active.clear();
    if (cur) { cur.bar?.remove(); cur.ts.forEach((t) => M(t).set({ y: 0, s: 1, o: 1 })); }
    cur = null;
  }

  const heroBox = () => document.querySelector('.hero__count');
  function setCount(n) {
    const box = heroBox(); if (!box) return;
    const t = [...box.childNodes].find((c) => c.nodeType === 3 || c.hasAttribute?.('data-count'));
    if (t) { if (t.nodeType === 3) t.nodeValue = P.num(n); else t.textContent = P.num(n); }
    box.setAttribute('aria-label', P.pages(n));
  }

  // the stack: the last page that was already there, then up to four of the new ones (real thumbnails, cloned from the grid)
  const MAXS = 4;
  const needFor = (j, S, n) => Math.ceil(((j + 1) * n) / S); // sheet j shows once this many pages are counted
  function stackHtml(c) {
    const S = Math.min(c.n, MAXS);
    const prev = [...document.querySelectorAll('.px-page')].filter((t) => !c.ts.includes(t)).sort((a, b) => numOf(b.querySelector('.px-page__n')) - numOf(a.querySelector('.px-page__n')))[0];
    const wrap = document.createElement('span'); wrap.className = 'added-stack'; wrap.setAttribute('aria-hidden', 'true');
    const add = (src, i, isNew) => {
      const s = document.createElement('span'); s.className = 'added-sheet'; s.style.setProperty('--i', i); if (isNew) s.dataset.sheet = '';
      const p = src?.querySelector('.paper'); if (p) { const cl = p.cloneNode(true); cl.removeAttribute('data-pg-label'); s.appendChild(cl); if (!cl.firstChild) PG?.fill?.(cl); }
      wrap.appendChild(s);
    };
    if (prev) add(prev, 0, false);
    for (let j = 0; j < S; j++) add(c.ts[Math.floor((j * c.n) / S)], j + 1, true);
    return wrap;
  }
  function showBar(c) {
    const el = document.createElement('div');
    el.className = 'added-bar';
    el.setAttribute('role', 'status');
    el.append(stackHtml(c));
    el.insertAdjacentHTML('beforeend', `<span class="added-bar__msg"><span aria-hidden="true" data-bar-count>Added ${P.num(reduce() ? c.n : 1)}</span><span class="vh">Added ${P.pages(c.n)}</span></span>
      <span class="added-bar__acts"><button type="button" class="added-act px-focusable" data-undo>Undo</button>${c.o.move === false ? '' : '<button type="button" class="added-act px-focusable" data-move>Move…</button>'}</span>`);
    document.querySelector('.app-main').appendChild(el);
    el.querySelectorAll('[data-pg]').forEach((p) => PG?.fill?.(p));
    c.bar = el;
    M(el).set({ y: T.nudge(), o: 0 }).to({ y: 0, o: 1, spring: spring('nav-lens-trail'), fade: T.barIn() });
    el.querySelector('[data-undo]').addEventListener('click', () => { if (!c.swiped) undo(c); });
    el.querySelector('[data-move]')?.addEventListener('click', () => { if (c.swiped) return; hideBar(c); c.stage = 'done'; c.o.onMove?.(); });
    wireSwipe(c, el);
  }
  function hideBar(c, y = T.nudge()) {
    const el = c.bar; if (!el) return;
    c.bar = null;
    if (el.contains(document.activeElement)) sc()?.focus({ preventScroll: true });
    M(el).to({ y, o: 0, spring: spring('nav-scan-fall'), fade: T.barOut(), cb: () => el.remove() });
  }
  function armTimer(c) { after(T.hold(), () => { if (cur !== c) return; if (c.dragging) { armTimer(c); return; } if (c.bar) { hideBar(c); c.stage = 'done'; } }); }
  const barCount = (c, n) => { const t = c.bar?.querySelector('[data-bar-count]'); if (t) t.textContent = `Added ${P.num(n)}`; };
  function syncSheets(c, landed, lift) {
    if (!c.bar) return;
    const S = Math.min(c.n, MAXS);
    [...c.bar.querySelectorAll('[data-sheet]')].forEach((s, j) => {
      const on = landed >= needFor(j, S, c.n);
      if (on && s.dataset.on !== '1') { s.dataset.on = '1'; M(s).to({ y: 0, o: 1, spring: spring('nav-lens-lead'), fade: T.instant() }); }
      else if (!on && s.dataset.on === '1') { s.dataset.on = '0'; M(s).to({ y: -T.drop(), o: 0, spring: lift, fade: T.fast() }); }
    });
  }

  // swipe the bar down to dismiss: following the finger only moves it down; a flick or a drag past the nudge sends it away
  function wireSwipe(c, el) {
    let st = null;
    el.addEventListener('pointerdown', (e) => { if (e.button) return; st = { id: e.pointerId, y0: e.clientY, last: e.clientY, t: e.timeStamp, vy: 0, on: false }; });
    el.addEventListener('pointermove', (e) => {
      if (!st || e.pointerId !== st.id) return;
      const dy = e.clientY - st.y0;
      if (!st.on) { if (Math.abs(dy) < T.nudge() * 0.75) return; st.on = true; c.dragging = true; el.setPointerCapture(e.pointerId); }
      const dt = Math.max(1, e.timeStamp - st.t); st.vy = (e.clientY - st.last) / dt; st.last = e.clientY; st.t = e.timeStamp;
      if (!reduce()) M(el).set({ y: dy > 0 ? dy : dy * 0.2 });
    });
    const end = (e) => {
      if (!st || e.pointerId !== st.id) return;
      const wasOn = st.on, dy = e.clientY - st.y0, vy = st.vy; st = null; c.dragging = false;
      if (!wasOn) return;
      c.swiped = true; setTimeout(() => { c.swiped = false; }, 0);
      if (dy > T.nudge() * 2 || vy > 0.4) { hideBar(c, Math.max(dy, T.nudge() * 3)); c.stage = 'done'; }
      else M(el).to({ y: 0, spring: spring('nav-lens-lead') });
    };
    el.addEventListener('pointerup', end);
    el.addEventListener('pointercancel', end);
  }

  // start scrolled so the new pages sit clear of the app bar and of Scan's line (the real return from the scanner lands here)
  function place(c) {
    const s = sc(), ab = document.querySelector('.app-bar'), fab = document.querySelector('[data-fab]');
    if (!s || !c.ts.length) return;
    const head = c.ts[0].previousElementSibling, last = c.ts[c.ts.length - 1];
    const headTop = (head && head.classList.contains('px-session') ? head : c.ts[0]).getBoundingClientRect().top;
    const barTop = (fab ? fab.getBoundingClientRect().top : innerHeight) - T.nudge() * 1.5;
    const appBar = (ab ? ab.getBoundingClientRect().bottom : 0) + T.nudge();
    s.scrollTop = Math.max(0, s.scrollTop + Math.min(headTop - appBar, last.getBoundingClientRect().bottom - barTop));
    s.dispatchEvent(new Event('scroll'));
  }

  // B: the pages are already in the grid, dimmed; the stack gains them one by one and each page comes up to full as it's counted
  function play(c) {
    if (cur !== c) return;
    place(c);
    c.stage = 'arriving';
    showBar(c);
    const sheets = [...c.bar.querySelectorAll('[data-sheet]')];
    if (reduce()) { c.ts.forEach((t) => M(t).set({ o: 1 })); sheets.forEach((s) => { s.dataset.on = '1'; }); c.landed = c.n; setCount(c.base + c.n); c.stage = 'shown'; armTimer(c); return; }
    const beat = Math.min(T.fast(), SPAN / c.n);
    sheets.forEach((s) => M(s).set({ y: -T.drop(), o: 0 }));
    c.ts.forEach((t, i) => after(T.barIn() / 2 + i * beat, () => {
      M(t).to({ o: 1, fade: T.fast() });
      c.landed = i + 1; setCount(c.base + c.landed); barCount(c, c.landed); syncSheets(c, c.landed);
      if (c.landed === c.n) c.stage = 'shown';
    }));
    armTimer(c);
  }

  // Undo: the arrival, reversed. Newest page first, each lifts out as its sheet lifts off and the count ticks down; then the real undo runs and the grid closes
  function undo(c) {
    if (cur !== c || (c.stage !== 'shown' && c.stage !== 'arriving')) return;
    c.stage = 'undoing'; Clock.tasks = [];
    if (c.bar?.contains(document.activeElement)) sc()?.focus({ preventScroll: true });
    const head = c.ts[0].previousElementSibling;
    const fall = spring('nav-scan-fall'), shift = spring('nav-lens-trail');
    const gridEl = () => document.querySelector('.grid'), keepers = () => [...(gridEl()?.children || [])].filter((el) => !c.ts.includes(el) && el !== head);
    const done = async () => {
      if (c.bar) hideBar(c);
      setCount(c.base);
      const before = keepers().map((el) => el.offsetTop);
      let r; try { r = c.o.onUndo?.(); if (r && r.then) await r; } catch (e) { /* the page keeps going */ }
      if (cur === c) cur = null;
      if (reduce() || !gridEl()) return;
      const items = [...gridEl().children];
      if (items.length !== before.length) return;
      items.forEach((el, i) => { const dy = before[i] - el.offsetTop; if (Math.abs(dy) > 0.5) M(el).set({ y: dy }).to({ y: 0, spring: shift }); });
    };
    if (head && head.classList.contains('px-session')) M(head).to({ o: 0, fade: T.fast() });
    if (reduce()) { c.ts.forEach((t) => M(t).to({ o: 0, fade: T.reduced() })); c.bar && [...c.bar.querySelectorAll('[data-sheet]')].forEach((s) => M(s).to({ o: 0, fade: T.reduced() })); barCount(c, 0); after(T.reduced(), done); return; }
    const g = Math.min(T.stagger(), SPAN / c.n), ts = c.ts.slice().reverse();
    ts.forEach((t, i) => after(i * g, () => {
      M(t).to({ y: -T.lift(), s: T.press(), o: 0, spring: fall, fade: T.fast() });
      c.landed = Math.max(0, c.landed - 1); setCount(c.base + c.landed); barCount(c, c.landed); syncSheets(c, c.landed, fall);
    }));
    after((ts.length - 1) * g + T.fast(), done);
  }

  // when the screen is really on show (the prototype shell adds proto-in on reveal); a plain page waits as S12 always did
  function whenShown(fn) {
    const html = document.documentElement;
    if (!html.classList.contains('proto')) { setTimeout(fn, 350); return; }
    let n = 0; const iv = setInterval(() => { if (html.classList.contains('proto-in') || ++n > 200) { clearInterval(iv); fn(); } }, 30);
  }

  // o: { tiles (the new pages, in grid order), onUndo (the real undo; may return a promise), onMove, move (false when there's nowhere to move to) }
  function show(o) {
    reset();
    const ts = [...o.tiles];
    if (!ts.length) return;
    const c = cur = { ts, n: ts.length, o, bar: null, landed: 0, stage: 'idle', dragging: false, swiped: false, base: 0 };
    const total = heroBox() ? numOf(heroBox()) : 0;
    c.base = Math.max(0, total - c.n);
    ts.forEach((t) => { t.classList.remove('is-fresh'); t.classList.add('added-tile'); M(t).set({ o: reduce() ? 1 : T.dim() }); });
    if (!reduce()) setCount(c.base);
    whenShown(() => play(c));
  }

  // S12: the same session the old snackbar flow added, then the count
  function addPages(doc, n, rerender, onMove) {
    const date = new Date(2026, 10, 5, 12, 0), prevMb = doc.mb;
    doc.sessions.push({ date, n, fresh: true });
    doc.pages += n; doc.mb = Math.round((doc.mb + n * 0.18) * 10) / 10; doc.updatedAt = date; doc.updated = 'Thu 12:00';
    P.regDoc(doc);
    rerender();
    show({ tiles: document.querySelectorAll('[data-fresh]'), onMove,
      onUndo: () => { doc.sessions.pop(); doc.pages -= n; doc.mb = prevMb; P.regDoc(doc); rerender(); } });
  }

  document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && cur?.bar) { hideBar(cur); cur.stage = 'done'; } });
  window.PlixAdded = { show, addPages, whenShown, dismiss: reset };
})();

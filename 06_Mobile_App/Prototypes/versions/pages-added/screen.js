/* Pages added, three versions over the real S12 grid. ?v=a|b|c&theme&title=long. Review only; the live snackbar in common.js is unchanged.
   One clock drives everything (rAF, or PA.step() under ?manual=1 for frame-by-frame checks). Every moving element is a Mover: springs from DS tokens,
   writing transform and opacity only, retargetable mid-flight so Undo can interrupt an arrival. ?rm=1 forces the reduced-motion path. */
(function () {
  'use strict';
  const { icon, esc } = P;
  const PG = window.PlixPages;
  const q = new URLSearchParams(location.search);
  const manual = q.has('manual'), forceReduce = q.get('rm') === '1';
  const reduce = () => forceReduce || matchMedia('(prefers-reduced-motion: reduce)').matches;

  const N = 4, DATE = new Date(2026, 10, 5, 12, 0);
  const doc = P.currentDoc();
  const NORMAL_TITLE = doc.title, LONG_TITLE = 'MTH 101 notes, calculus and linear algebra worked examples for the second semester';
  const base = { pages: doc.pages, mb: doc.mb };
  let v = ['a', 'b', 'c'].includes(q.get('v')) ? q.get('v') : 'c';
  let long = q.get('title') === 'long';

  // ---------- tokens ----------
  const tok = (name) => parseFloat(getComputedStyle(document.documentElement).getPropertyValue(name));
  const spring = (name) => { const w = (2 * Math.PI) / (tok(`--plix-spring-${name}-response`) / 1000); return { k: w * w, c: 2 * tok(`--plix-spring-${name}-damping`) * w }; };
  const T = {
    instant: () => tok('--plix-duration-instant'), fast: () => tok('--plix-duration-fast'), reduced: () => tok('--plix-motion-reduced-duration'),
    barIn: () => tok('--plix-motion-snackbar-enter-duration'), barOut: () => tok('--plix-motion-snackbar-exit-duration'), hold: () => tok('--plix-snackbar-duration-with-action'),
    stagger: () => (reduce() ? 0 : tok('--plix-nav-capsule-scan-liquid-ripple-stagger-duration')), // borrowed, see HANDOFF
    lift: () => tok('--plix-space-9'), nudge: () => tok('--plix-space-5'), drop: () => tok('--plix-space-4'), press: () => tok('--plix-nav-capsule-press-scale'), dim: () => tok('--plix-state-disabled-content')
  };

  // ---------- clock and movers ----------
  const Clock = { t: 0, tasks: [], raf: 0, last: 0, clear() { this.tasks = []; } };
  const active = new Set();
  const busy = () => active.size || Clock.tasks.length;
  function frame(now) { Clock.raf = 0; const dt = Math.min(now - Clock.last, 64); Clock.last = now; tick(dt); if (busy()) Clock.raf = requestAnimationFrame(frame); }
  function wake() { if (manual || Clock.raf) return; Clock.last = performance.now(); Clock.raf = requestAnimationFrame(frame); }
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
      if (reduce()) { this.set({ y: y === undefined ? undefined : y, s: s === undefined ? undefined : s }); fade = fade === undefined ? fade : T.reduced(); }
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

  // ---------- the document and its grid (markup from S12-document/a-pile.html) ----------
  let sc, grid, heroBox, bar = null, stage = 'idle', landed = 0, dragging = false, swiped = false;

  const hasFresh = () => doc.sessions[doc.sessions.length - 1].fresh;
  function addSession() { doc.sessions.push({ date: DATE, n: N, fresh: true }); doc.pages = base.pages + N; doc.mb = Math.round((base.mb + N * 0.18) * 10) / 10; doc.updated = 'Thu 12:00'; P.regDoc(doc); }
  function dropSession() { doc.sessions.pop(); doc.pages = base.pages; doc.mb = base.mb; P.regDoc(doc); }
  const fresh = () => [...grid.querySelectorAll('[data-fresh]')];
  const freshHead = () => grid.querySelector('[data-fresh-head]');

  const sessionRow = (s) => `<div class="px-session" role="separator"${s.fresh ? ' data-fresh-head' : ''}>${esc(s.label)}</div>`;
  // C: the session row carries the confirmation. The status line is for screen readers; the page numbers carry the marker.
  const markedRow = (s) => `<div class="added-head" data-fresh-head>
      <span class="added-head__label">${esc(s.label)} · <b>${P.num(N)} new</b></span><span class="added-head__rule" aria-hidden="true"></span>
      <div class="added-pill" role="group" aria-label="${P.pages(N)} added"><button type="button" class="added-act px-hit px-focusable" data-undo>Undo</button><button type="button" class="added-act px-hit px-focusable" data-move>Move…</button></div>
      <span class="vh" role="status">Added ${P.pages(N)}</span></div>`;
  const tile = (i, isNew) => `<button class="px-page px-focusable${isNew ? ' added-tile' : ''}" data-page${isNew ? ' data-fresh' : ''} aria-label="Page ${i + 1} of ${doc.pages}${isNew ? ', new' : ''}">${P.docPaper(doc, i, 'paper--m', '')}<span class="px-page__n">${P.num(i + 1)}</span></button>`;
  const tiles = (s) => { let h = ''; for (let i = s.from; i <= s.to; i++) h += tile(i, s.fresh); return h; };
  const baseGrid = () => doc.sessions.slice().reverse().map((s) => sessionRow(s) + tiles(s)).join('');

  function insertFresh() {
    const s = doc.sessions[doc.sessions.length - 1];
    const box = document.createElement('div');
    box.innerHTML = (v === 'c' ? markedRow(s) : sessionRow(s)) + tiles(s);
    const nodes = [...box.children];
    grid.prepend(...nodes);
    nodes.forEach((n) => n.querySelectorAll('[data-pg]').forEach(PG.fill));
    return { head: nodes[0], tiles: nodes.slice(1) };
  }
  function removeFresh() { fresh().forEach((t) => t.remove()); freshHead()?.remove(); dropSession(); heroFacts(); }

  const classes = () => { const s = doc.sessions; return s.length === 1 ? '1 class' : `${P.pl(s.length, 'class', 'classes')} <span class="nw">since ${P.label(s[0].date).replace(/ \d+:\d+$/, '')}</span>`; };
  const heroHtml = () => `<div class="hero">
      ${P.pile(doc, 'pile--hero', { extra: 2, paper: 'paper--m', hidden: true })}
      <div class="hero__info">
        <h1 class="hero__title" dir="auto">${esc(doc.title)}</h1>
        <p class="hero__count" aria-label="${P.pages(doc.pages)}"><span data-count>${P.num(doc.pages)}</span><small>pages</small></p>
        <p class="hero__meta" data-facts>${P.mb(doc.mb)} · ${classes()}</p>
      </div></div>`;
  const setCount = (n) => { const box = heroBox.querySelector('.hero__count'); box.firstElementChild.textContent = P.num(n); box.setAttribute('aria-label', P.pages(n)); };
  const heroFacts = () => { heroBox.querySelector('[data-facts]').innerHTML = `${P.mb(doc.mb)} · ${classes()}`; };

  // the existing pages make room (or close the gap): measure, change the layout, then spring each visible one from where it was
  function flip(mutate, sp, onDone) {
    if (reduce()) { M(grid).to({ o: 0, fade: T.reduced(), cb: () => { const r = mutate(); onDone?.(r); M(grid).to({ o: 1, fade: T.reduced() }); } }); return; }
    const items = [...grid.children].filter((el) => !el.matches('[data-fresh], [data-fresh-head]'));
    const before = items.map((el) => el.offsetTop);
    const r = mutate();
    const top = sc.scrollTop, h = sc.clientHeight, near = (y) => y > top - h && y < top + 2 * h;
    items.forEach((el, i) => {
      if (!near(before[i]) && !near(el.offsetTop)) return;
      const m = M(el), dy = before[i] - el.offsetTop + m.y.x;
      if (Math.abs(dy) > 0.5) m.set({ y: dy }).to({ y: 0, spring: sp });
    });
    onDone?.(r);
  }

  // ---------- the bar (A, B) ----------
  const stackHtml = () => {
    const last = base.pages - 1;
    let h = `<span class="added-sheet" style="--i:0">${P.docPaper(doc, last, 'paper--m', '')}</span>`;
    for (let i = 0; i < N; i++) h += `<span class="added-sheet" data-sheet style="--i:${i + 1}">${P.docPaper(doc, base.pages + i, 'paper--m', '')}</span>`;
    return `<span class="added-stack" aria-hidden="true">${h}</span>`;
  };
  function showBar() {
    const el = document.createElement('div');
    el.className = 'added-bar';
    el.setAttribute('role', 'status');
    el.innerHTML = `${v === 'b' ? stackHtml() : ''}<span class="added-bar__msg"><span aria-hidden="true" data-bar-count>${v === 'b' ? `Added ${P.num(reduce() ? N : 1)}` : `Added ${P.pages(N)}`}</span><span class="vh">Added ${P.pages(N)}</span></span>
      <span class="added-bar__acts"><button type="button" class="added-act px-focusable" data-undo>Undo</button><button type="button" class="added-act px-focusable" data-move>Move…</button></span>`;
    document.querySelector('.app-main').appendChild(el);
    el.querySelectorAll('[data-pg]').forEach(PG.fill);
    bar = el;
    M(el).set({ y: T.nudge(), o: 0 }).to({ y: 0, o: 1, spring: spring('nav-lens-trail'), fade: T.barIn() });
    if (v === 'b') wireSwipe(el);
    return el;
  }
  function hideBar(y = T.nudge()) {
    if (!bar) return;
    const el = bar; bar = null;
    if (el.contains(document.activeElement)) sc.focus({ preventScroll: true });
    M(el).to({ y, o: 0, spring: spring('nav-scan-fall'), fade: T.barOut(), cb: () => el.remove() });
  }
  function armTimer() { after(T.hold(), () => { if (dragging) { armTimer(); return; } if (bar) { hideBar(); stage = 'done'; } }); }
  const barCount = (n) => { const c = bar?.querySelector('[data-bar-count]'); if (c) c.textContent = v === 'b' ? `Added ${P.num(n)}` : `Added ${P.pages(n)}`; };

  // B: swipe the bar down to dismiss. Following the finger only moves it down; a flick or a drag past the nudge sends it away.
  function wireSwipe(el) {
    let st = null;
    el.addEventListener('pointerdown', (e) => { if (e.button) return; st = { id: e.pointerId, y0: e.clientY, last: e.clientY, t: e.timeStamp, vy: 0, on: false }; });
    el.addEventListener('pointermove', (e) => {
      if (!st || e.pointerId !== st.id) return;
      const dy = e.clientY - st.y0;
      if (!st.on) { if (Math.abs(dy) < T.nudge() * 0.75) return; st.on = true; dragging = true; el.setPointerCapture(e.pointerId); }
      const dt = Math.max(1, e.timeStamp - st.t); st.vy = (e.clientY - st.last) / dt; st.last = e.clientY; st.t = e.timeStamp;
      if (!reduce()) { M(el).set({ y: dy > 0 ? dy : dy * 0.2 }); }
    });
    const end = (e) => {
      if (!st || e.pointerId !== st.id) return;
      const wasOn = st.on, dy = e.clientY - st.y0, vy = st.vy; st = null; dragging = false;
      if (!wasOn) return;
      swiped = true; setTimeout(() => { swiped = false; }, 0);
      if (dy > T.nudge() * 2 || vy > 0.4) { hideBar(Math.max(dy, T.nudge() * 3)); stage = 'done'; }
      else M(el).to({ y: 0, spring: spring('nav-lens-lead') });
    };
    el.addEventListener('pointerup', end);
    el.addEventListener('pointercancel', end);
  }

  // ---------- arrivals ----------
  const land = () => { landed++; setCount(base.pages + landed); if (landed === N) { heroFacts(); stage = 'shown'; } };

  // A: the grid opens, the pages land one after another, then the bar holds the count and the actions.
  function playA() {
    addSession();
    flip(insertFresh, spring('nav-lens-trail'), ({ head, tiles: ts }) => {
      if (reduce()) { for (let i = 0; i < N; i++) land(); after(T.reduced(), () => { showBar(); armTimer(); }); return; }
      const first = T.instant(), g = T.stagger(), lead = spring('nav-lens-lead');
      M(head).set({ o: 0 }).to({ o: 1, fade: T.fast() });
      ts.forEach((t, i) => {
        M(t).set({ y: -T.lift(), s: T.press(), o: 0 });
        after(first + i * g, () => { M(t).to({ y: 0, s: 1, o: 1, spring: lead, fade: T.fast() }); land(); });
      });
      after(first + (N - 1) * g + T.barIn(), () => { showBar(); armTimer(); });
    });
  }

  // B: the pages are already in the grid, dimmed. The stack in the bar gains them one by one and each page comes up to full as it's counted.
  function playB() {
    showBar();
    const sheets = [...bar.querySelectorAll('[data-sheet]')], ts = fresh();
    if (reduce()) { ts.forEach((t) => M(t).set({ o: 1 })); for (let i = 0; i < N; i++) land(); armTimer(); return; }
    const beat = T.fast(), lead = spring('nav-lens-lead');
    sheets.forEach((s) => M(s).set({ y: -T.drop(), o: 0 }));
    sheets.forEach((s, i) => after(T.barIn() / 2 + i * beat, () => {
      M(s).to({ y: 0, o: 1, spring: lead, fade: T.instant() });
      M(ts[i]).to({ o: 1, fade: T.fast() });
      land(); barCount(landed);
    }));
    armTimer();
  }

  // C: no bar. The session row with Undo and Move… leads, the pages settle in place with their numbers marked. Nothing times out.
  function playC() {
    addSession();
    flip(insertFresh, spring('nav-lens-trail'), ({ head, tiles: ts }) => {
      if (reduce()) { for (let i = 0; i < N; i++) land(); return; }
      const first = T.instant(), g = T.stagger(), nudge = T.nudge(), trail = spring('nav-lens-trail');
      M(head).set({ o: 0 }).to({ o: 1, fade: T.barIn() });
      ts.forEach((t, i) => {
        M(t).set({ y: nudge, s: T.press(), o: 0 });
        after(first + i * g, () => { M(t).to({ y: 0, s: 1, o: 1, spring: trail, fade: T.fast() }); land(); });
      });
    });
  }

  // ---------- undo: the arrival, reversed. Newest page first, each one lifts out and the grid closes behind them ----------
  function undo() {
    if (stage !== 'shown' && stage !== 'arriving') return;
    stage = 'undoing'; Clock.clear();
    if (document.activeElement && document.activeElement.closest('.added-bar, .added-head')) sc.focus({ preventScroll: true });
    const ts = fresh().reverse(), head = freshHead(), g = T.stagger(), fall = spring('nav-scan-fall'), shift = spring('nav-lens-trail');
    const sheets = bar ? [...bar.querySelectorAll('[data-sheet]')].reverse() : [];
    if (v === 'a') hideBar();
    M(head).to({ o: 0, fade: T.fast() });
    const finish = () => { if (bar) hideBar(); setCount(base.pages); flip(removeFresh, shift, () => { stage = 'idle'; landed = 0; }); };
    if (reduce()) { ts.forEach((t) => M(t).to({ o: 0, fade: T.reduced() })); sheets.forEach((s) => M(s).to({ o: 0, fade: T.reduced() })); landed = 0; barCount(0); after(T.reduced(), finish); return; }
    ts.forEach((t, i) => after(i * g, () => {
      M(t).to({ y: -T.lift(), s: T.press(), o: 0, spring: fall, fade: T.fast() });
      if (sheets[i]) M(sheets[i]).to({ y: -T.drop(), o: 0, spring: fall, fade: T.fast() });
      if (landed > 0) { landed--; setCount(base.pages + landed); barCount(landed); }
    }));
    after((ts.length - 1) * g + T.fast(), finish);
  }
  function moveNote() { try { window.parent?.PA_note?.('Move… opens Move pages (S12-move), not built in this review.'); } catch (e) { /* standalone */ } }

  // ---------- run ----------
  function setup() {
    Clock.tasks = []; active.forEach((m) => { m.el.style.willChange = ''; }); active.clear();
    bar?.remove(); bar = null; dragging = false; landed = 0;
    if (hasFresh()) dropSession();
    doc.title = long ? LONG_TITLE : NORMAL_TITLE;
    document.body.classList.remove('v-a', 'v-b', 'v-c'); document.body.classList.add(`v-${v}`);
    heroBox.innerHTML = heroHtml();
    const bt = document.querySelector('.px-appbar__title'); if (bt) bt.textContent = doc.title;
    M(grid).set({ o: 1 });
    grid.innerHTML = baseGrid();
    PG.hydrate(document);

    // start scrolled so the four new pages will sit clear of the app bar and of the Scan line (the real return from the scanner lands here too)
    addSession();
    const probe = insertFresh();
    sc.scrollTop = 0;
    const lastBottom = probe.tiles[N - 1].getBoundingClientRect().bottom, headTop = probe.head.getBoundingClientRect().top;
    const barTop = document.querySelector('[data-fab]').getBoundingClientRect().top - T.nudge() * 1.5;
    const appBar = document.querySelector('.app-bar').getBoundingClientRect().bottom + T.nudge();
    const scrollTo = Math.max(0, Math.min(headTop - appBar, lastBottom - barTop));
    if (v === 'b') { probe.tiles.forEach((t) => M(t).set({ o: reduce() ? 1 : T.dim() })); }
    else { probe.head.remove(); probe.tiles.forEach((t) => t.remove()); dropSession(); }
    sc.scrollTop = scrollTo;
    sc.dispatchEvent(new Event('scroll'));
    stage = 'idle';
  }
  function run() { setup(); after(T.instant() * 3.5, () => { if (stage !== 'idle') return; stage = 'arriving'; ({ a: playA, b: playB, c: playC })[v](); }); }

  window.PA = {
    set(o) { v = o.v || v; if (o.theme) document.documentElement.dataset.theme = o.theme; long = o.title === 'long'; run(); },
    replay: run, undo, step(ms) { for (let t = 0; t < ms; t += 16) tick(16); }, get stage() { return stage; }, get landed() { return landed; }
  };

  P.mount({
    screen: 'S12', dir: 'a',
    render: () => `<div class="app-bar"><div class="px-appbar"><button class="px-iconbtn px-sl px-focusable" aria-label="Back to Library" data-back>${icon('back')}</button>
        <h2 class="px-appbar__title t-fade" aria-hidden="true" dir="auto">${esc(doc.title)}</h2>
        <div class="px-appbar__actions"><button class="px-iconbtn px-sl px-focusable" aria-label="Send to a handle" data-send>${icon('send')}</button>
        <button class="px-iconbtn px-sl px-focusable" aria-label="More options" data-more>${icon('more')}</button></div></div></div>
      <div data-hero></div>
      <div class="actions"><button class="px-btn px-sl px-focusable">${icon('publish')}Publish</button><button class="px-btn px-sl px-focusable">${icon('edit')}Edit pages</button></div>
      <div data-grid><div class="px-pages grid"></div></div>
      <div class="app-pad"></div>`,
    fab: () => P.fab('Add pages', 'stack', 'Add pages'),
    after: () => {
      sc = document.querySelector('.scroll'); grid = document.querySelector('.grid'); heroBox = document.querySelector('[data-hero]');
      const main = document.querySelector('.app-main');
      main.addEventListener('click', (e) => {
        if (swiped) return;
        if (e.target.closest('[data-undo]')) undo();
        else if (e.target.closest('[data-move]')) moveNote();
        else if (e.target.closest('[data-fab]')) run();
      });
      document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && bar) { hideBar(); stage = 'done'; } });
      document.fonts.ready.then(() => { if (!manual) run(); else setup(); });
    }
  });
})();

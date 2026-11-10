/* n020 bench: three ways onboarding moves to the next page, on the real S02, S03 and S04 (cloned from hidden frames).
   One number drives each move: p, 0 on the earlier page, 1 on the later one. Continue springs p to 1, Back springs it to 0, so Back is the exact reverse, and either can interrupt the other from where it is.
   Spring response and damping come from the DS tokens (nav-only so far: see HANDOFF.md). The fractions of p below are choreography, to become motion tokens for whichever version ships. */
(() => {
  'use strict';
  const I = window.PlixIcons, $ = (s, r = document) => r.querySelector(s);
  const ROOT = '../../../UI_Screens/';
  const SCREENS = [{ path: 'S02-studying/index.html', top: '.s02-top' }, { path: 'S03-looking-for/index.html', top: '.s1-backrow' }, { path: 'S04-university/index.html', top: '.s1-backrow' }];
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n020-continue-motion/index.html';
  const VERSIONS = {
    A: { name: 'Opens from Continue', spring: 'nav-scan-rise', d: 'Continue gives under your finger, then the next page opens out of the button in a growing circle, the same move as the dark spreading from a sticker. Back closes it into the button.',
      mine: 'It is the move you just loved on the card, so the whole flow speaks one gesture, and it adds nothing new to the next pages.' },
    B: { name: 'Stickers come with you', spring: 'nav-lens-trail', d: 'The other cards clear, and the stickers you chose lift out of their cards and ride up to the corner of the next page, where they stay. Back flies them home.',
      flag: 'Adds a small stack of your stickers to the top of S03 and S04, which is new.' },
    C: { name: 'Picks hold, then push', spring: 'nav-scan-rise', d: 'Everything you did not choose clears while your picks hold and give a small pop, then the page pushes across the iOS way. Back brings them back.' },
  };
  const css = getComputedStyle(document.documentElement), num = (n) => parseFloat(css.getPropertyValue(`--plix-${n}`));
  const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const clamp = (x) => Math.min(1, Math.max(0, x)), q = (p, a, b) => clamp((p - a) / (b - a)), lerp = (a, b, t) => a + (b - a) * t;
  const POP = num('page-grid-drag-scale') - 1, GAP = num('space-4'), PRESS = num('nav-capsule-press-scale'), HOLD = num('duration-instant');
  const PARALLAX = 0.3; // how far the old page drifts under an iOS push (a share of its width)

  /* ---------- springs: interruptible, one loop that sleeps when settled ---------- */
  const S = { ver: 'A', slow: 1, cur: 0, picks: [], looking: [] };
  const cfg = (n) => { const r = num(`spring-${n}-response`) / 1000, z = num(`spring-${n}-damping`); return { w: (2 * Math.PI) / r, z }; };
  const live = new Set(); let raf = 0, last = 0;
  function frame(t) {
    let dt = Math.min((t - last) / 1000, 1 / 20) / S.slow; last = t;
    const step = (s, h) => { if (s.rate) { s.x += Math.sign(s.goal - s.x) * Math.min(Math.abs(s.goal - s.x), s.rate * h); } else { s.v += (-s.c.w * s.c.w * (s.x - s.goal) - 2 * s.c.z * s.c.w * s.v) * h; s.x += s.v * h; } };
    while (dt > 0) { const h = Math.min(dt, 1 / 240); dt -= h; live.forEach((s) => step(s, h)); }
    live.forEach((s) => { if (Math.abs(s.x - s.goal) < s.eps && Math.abs(s.v) < s.eps * 10) { s.x = s.goal; s.v = 0; live.delete(s); s.apply(s.x); s.done(); } else s.apply(s.x); });
    raf = live.size ? requestAnimationFrame(frame) : 0;
  }
  function spring(x, eps, apply, done) {
    const s = { x, v: 0, goal: x, eps, apply, done: done || (() => {}), c: cfg('nav-lens-lead'), rate: 0 };
    const run = () => { live.add(s); if (!raf) { last = performance.now(); raf = requestAnimationFrame(frame); } };
    s.to = (goal, name) => { s.goal = goal; if (name) { s.c = cfg(name); s.rate = 0; } run(); };
    s.tween = (goal, ms) => { s.goal = goal; s.rate = 1000 / ms; run(); };
    s.kick = (peak, name) => { s.c = cfg(name); s.goal = 0; const { w, z } = s.c, r = Math.sqrt(1 - z * z); s.v = peak * w * Math.exp(z * w * Math.atan2(r, z) / (w * r)); run(); };
    return s;
  }

  /* ---------- the real pages ---------- */
  let stage, foot, cont, carried, layers = [], scale = 1;
  const load = () => Promise.all(SCREENS.map((s) => new Promise((res, rej) => {
    const f = document.createElement('iframe'); f.className = 'n20-harvest'; f.tabIndex = -1; f.title = ''; f.src = `${ROOT}${s.path}?proto=1&theme=light`;
    $('#harvest').append(f);
    const t0 = performance.now(), poll = () => { let w; try { w = f.contentWindow; } catch (e) { w = null; } if (w && w.__s1Ready && w.document.querySelector('.s1-scroll')) return res(w.document); if (performance.now() - t0 > 15000) return rej(new Error('a screen did not load')); setTimeout(poll, 50); };
    f.addEventListener('load', poll);
  })));
  async function build() {
    const docs = await load();
    const main = $('#main');
    main.innerHTML = `<div class="n20-stage" id="stage"><div class="n20-carried" id="carried"></div></div>${docs[0].querySelector('.s1-foot').outerHTML}`;
    stage = $('#stage'); carried = $('#carried'); foot = $('.s1-foot', main); cont = $('.px-btn--filled', foot);
    layers = docs.map((d, i) => { const L = document.createElement('div'); L.className = 'n20-layer'; L.dataset.i = i; const top = d.querySelector(SCREENS[i].top); L.innerHTML = (top ? top.outerHTML : '') + d.querySelector('.s1-scroll').outerHTML; L.querySelectorAll('img[src]').forEach((im) => { im.src = new URL(im.getAttribute('src'), d.URL).href; }); L.hidden = i !== 0; stage.insertBefore(L, carried); return L; });
    paint(); chrome();
  }
  const tiles = () => [...layers[0].querySelectorAll('.s02-tile')], rows = () => [...layers[1].querySelectorAll('.s1-opt')];
  function paint() {
    const full = S.picks.length >= 3;
    tiles().forEach((t) => { const on = S.picks.includes(t.dataset.pick); t.setAttribute('aria-pressed', on); if (full && !on) t.setAttribute('aria-disabled', 'true'); else t.removeAttribute('aria-disabled'); });
    const n = S.picks.length, c = layers[0].querySelector('.s02-count'); if (c) c.innerHTML = n ? `<b class="plix-num">${n}</b> of 3` : '';
    const lab = layers[0].querySelector('.s02-head .s1-label'); if (lab) lab.textContent = full ? 'That’s 3. Remove one to pick another.' : 'Popular';
    const ICON = { 'Past questions': 'pq', 'Lecture notes': 'note', Textbooks: 'book', 'Study materials': 'files' };
    rows().forEach((r) => { const t = r.querySelector('.px-row__title').textContent.trim(), on = S.looking.includes(t); r.setAttribute('aria-checked', on); r.classList.toggle('is-selected', on); r.querySelector('.px-row__lead').innerHTML = I[on ? `${ICON[t]}Fill` : ICON[t]]; r.querySelector('.px-row__trail').innerHTML = on ? `<span class="px-row__check">${I.checkCircleFill}</span>` : '<span class="s1-opt__box" aria-hidden="true"></span>'; });
  }
  const chrome = () => { cont.disabled = !(S.cur === 0 ? S.picks.length : S.cur === 1 ? S.looking.length : 0); };

  /* the tile's tap, as live in wire.js */
  const tileParts = new WeakMap();
  const partsOf = (t) => {
    if (!tileParts.has(t)) {
      const art = t.querySelector('.s02-tile__art'), ink = t.querySelector('.s02-tile__ink'), clear = (el) => () => { el.style.transform = ''; };
      tileParts.set(t, { card: spring(1, 0.0005, (x) => { t.style.transform = `scale(${x})`; }, clear(t)), art: spring(0, 0.0005, (x) => { art.style.transform = `scale(${1 + x})`; }, clear(art)), ink: spring(t.getAttribute('aria-pressed') === 'true' ? 1 : 0, 0.001, (x) => { ink.style.transform = `scale(${x})`; }, clear(ink)), downAt: 0, timer: 0 });
    }
    return tileParts.get(t);
  };
  const pressTile = (t) => { if (reduced() || t.getAttribute('aria-disabled') === 'true') return; const m = partsOf(t); clearTimeout(m.timer); m.downAt = performance.now(); m.card.to(PRESS, 'nav-lens-lead'); };
  const releaseTile = (t) => { if (reduced()) return; const m = partsOf(t); if (!m.downAt) return; const wait = Math.max(0, HOLD - (performance.now() - m.downAt)); m.downAt = 0; clearTimeout(m.timer); m.timer = setTimeout(() => m.card.to(1, 'nav-bar-bob'), wait); };

  /* ---------- the three moves. Each returns apply(p) and writes only through `set`, so clean-up is exact ---------- */
  const blocks = (L) => [...L.querySelector('.s1-scroll').children].filter((x) => !x.matches('.s1-end'));
  function writer() {
    const seen = new Map();
    const set = (el, prop, v) => { if (!seen.has(el)) seen.set(el, new Set()); seen.get(el).add(prop); el.style[prop] = v; };
    return { set, clean: () => seen.forEach((props, el) => props.forEach((p) => { el.style[p] = ''; })) };
  }
  const paper = (L, set) => set(L, 'background', 'var(--plix-background)');
  const contKick = spring(0, 0.0005, (x) => { cont.style.transform = x ? `scale(${1 + x})` : ''; }, () => { cont.style.transform = ''; });
  const FX = {
    A(Lo, Ln) {
      const { set, clean } = writer();
      set(Lo, 'zIndex', 1); set(Ln, 'zIndex', 3); paper(Ln, set);
      const r = Ln.getBoundingClientRect(), b = cont.getBoundingClientRect(), w = r.width / scale, h = r.height / scale;
      const x = (b.left + b.width / 2 - r.left) / scale, y = (b.top + b.height / 2 - r.top) / scale, R = Math.hypot(Math.max(x, w - x), Math.max(y, h - y));
      const inner = blocks(Ln);
      return { clean, apply(p) { set(Ln, 'clipPath', `circle(${Math.max(0, p) * R}px at ${x}px ${y}px)`); const t = (1 - q(p, 0.2, 1)) * GAP; inner.forEach((el) => set(el, 'transform', t ? `translateY(${t}px)` : 'none')); } };
    },
    B(Lo, Ln, low) {
      const { set, clean } = writer();
      set(Lo, 'zIndex', 1); set(Ln, 'zIndex', 2);
      const enter = blocks(Ln);
      if (low !== 0) {
        const leave = blocks(Lo);
        return { clean, apply(p) { leave.forEach((el) => set(el, 'opacity', 1 - q(p, 0, 0.4))); enter.forEach((el) => { const t = q(p, 0.35, 1); set(el, 'opacity', t); set(el, 'transform', `translateY(${(1 - t) * GAP}px)`); }); } };
      }
      const all = tiles(), chosen = S.picks.map((n) => all.find((t) => t.dataset.pick === n)).filter(Boolean);
      const others = all.filter((t) => !chosen.includes(t)), page = blocks(Lo).filter((x) => !x.matches('.s02-list'));
      const list = Lo.querySelector('.s02-head'), origin = stage.getBoundingClientRect();
      carried.innerHTML = ''; const fly = chosen.map((t, i) => {
        const art = t.querySelector('.s02-tile__art'), a = art.getBoundingClientRect(), img = document.createElement('img');
        img.src = art.src; img.alt = ''; const pos = slot(i, chosen.length); img.style.left = `${pos.x}px`; img.style.top = `${pos.y}px`; carried.append(img);
        set(art, 'opacity', 0);
        return { img, dx: (a.left - origin.left) / scale - pos.x, dy: (a.top - origin.top) / scale - pos.y, from: a.width / scale / num('space-9') };
      });
      return { clean, apply(p) {
        others.forEach((el) => set(el, 'opacity', 1 - q(p, 0, 0.35))); chosen.forEach((el) => set(el, 'opacity', 1 - q(p, 0.15, 0.5)));
        [...page, list].forEach((el) => set(el, 'opacity', 1 - q(p, 0, 0.35)));
        enter.forEach((el) => { const t = q(p, 0.45, 1); set(el, 'opacity', t); set(el, 'transform', `translateY(${(1 - t) * GAP}px)`); });
        fly.forEach((f, i) => { const t = q(p, i * 0.06, 0.85 + i * 0.05), up = 1 - (1 - t) ** 1.4, pop = 1 + POP * Math.sin(Math.PI * q(p, 0.72, 1)); f.img.style.transform = `translate(${f.dx * (1 - t)}px, ${f.dy * (1 - up)}px) scale(${lerp(f.from, 1, t) * pop})`; });
      } };
    },
    C(Lo, Ln, low) {
      const { set, clean } = writer();
      set(Lo, 'zIndex', 1); set(Ln, 'zIndex', 3); paper(Ln, set); paper(Lo, set);
      const items = low === 0 ? tiles() : rows(), isOn = (el) => el.getAttribute(low === 0 ? 'aria-pressed' : 'aria-checked') === 'true';
      const chosen = items.filter(isOn), others = items.filter((el) => !isOn(el)), w = Lo.getBoundingClientRect().width / scale;
      return { clean, apply(p) {
        const pop = 1 + POP * Math.sin(Math.PI * q(p, 0, 0.24)), s = q(p, 0.22, 1);
        others.forEach((el) => set(el, 'opacity', 1 - q(p, 0, 0.26))); chosen.forEach((el) => set(el, 'transform', `scale(${pop})`));
        set(Lo, 'transform', `translateX(${-PARALLAX * w * s}px)`); set(Ln, 'transform', `translateX(${w * (1 - s)}px)`);
      } };
    },
    RM(Lo, Ln) { const { set, clean } = writer(); set(Ln, 'zIndex', 3); return { clean, apply(p) { set(Lo, 'opacity', 1 - q(p, 0, 0.5)); set(Ln, 'opacity', q(p, 0.5, 1)); } }; },
  };
  // where a carried sticker rests: the end of the back row, slightly overlapped, newest on top
  function slot(i, n) { const s = num('space-9'), overlap = num('space-3'), w = stage.offsetWidth; return { x: w - num('inset-screen') - s - (n - 1 - i) * (s - overlap), y: num('space-4') }; }
  function restCarried() {
    if (S.ver !== 'B' || S.cur < 1) { carried.innerHTML = ''; return; }
    const all = tiles(), picks = S.picks.map((n) => all.find((t) => t.dataset.pick === n)).filter(Boolean);
    carried.innerHTML = '';
    picks.forEach((t, i) => { const img = document.createElement('img'); img.src = t.querySelector('.s02-tile__art').src; img.alt = ''; const pos = slot(i, picks.length); img.style.left = `${pos.x}px`; img.style.top = `${pos.y}px`; carried.append(img); });
  }

  /* ---------- the engine ---------- */
  let T = null;
  function go(dir) {
    if (!stage) return;
    if (T) { if ((T.s.goal === 1 ? 1 : -1) === dir) return; T.s.goal = dir > 0 ? 1 : 0; T.s[T.rm ? 'tween' : 'to'](T.s.goal, T.rm ? 150 : undefined); S.cur = T.low + (dir > 0 ? 1 : 0); chrome(); return; }
    const low = dir > 0 ? S.cur : S.cur - 1; if (low < 0 || low + 1 >= SCREENS.length) return;
    const Lo = layers[low], Ln = layers[low + 1], p0 = dir > 0 ? 0 : 1, rm = reduced();
    Lo.hidden = false; Ln.hidden = false; if (dir > 0) Ln.querySelector('.s1-scroll').scrollTop = 0;
    scale = $('#phone').getBoundingClientRect().width / $('#phone').offsetWidth;
    const fx = (rm ? FX.RM : FX[S.ver])(Lo, Ln, low);
    fx.apply(p0);
    const t = { low, rm, fx, s: null };
    t.s = spring(p0, 0.001, fx.apply, () => { if (T !== t) return; fx.clean(); T = null; layers.forEach((L, i) => { L.hidden = i !== S.cur; }); restCarried(); });
    T = t; S.cur = low + (dir > 0 ? 1 : 0); chrome();
    if (rm) { t.s.tween(1 - p0, 150); carried.innerHTML = ''; } else t.s.to(1 - p0, VERSIONS[S.ver].spring);
    if (!rm && S.ver === 'A' && dir > 0) contKick.kick(POP, 'nav-bar-bob');
  }
  function reset() { if (T) { live.delete(T.s); T.fx.clean(); T = null; } S.cur = 0; carried.innerHTML = ''; layers.forEach((L, i) => { L.hidden = i !== 0; L.querySelector('.s1-scroll').scrollTop = 0; }); paint(); chrome(); }

  const glass = $('#glass');
  glass.addEventListener('pointerdown', (e) => { const t = e.target.closest('.s02-tile'); if (!t) return; pressTile(t); const up = () => { releaseTile(t); ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.removeEventListener(n, up)); }; ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.addEventListener(n, up)); });
  glass.addEventListener('click', (e) => {
    const b = e.target.closest('button'); if (!b) return;
    if (b.closest('.s1-backrow') && b.classList.contains('px-iconbtn')) return go(-1);
    if (b === cont) return b.disabled ? null : go(1);
    if (b.matches('.s02-skip, .s1-skip')) return go(1);
    if (b.classList.contains('s02-tile')) {
      const n = b.dataset.pick, m = partsOf(b), was = S.picks.includes(n);
      if (was) S.picks = S.picks.filter((x) => x !== n); else if (S.picks.length < 3) S.picks = [...S.picks, n]; else return;
      if (e.detail === 0) { pressTile(b); releaseTile(b); }
      paint(); chrome();
      if (!reduced()) { m.ink.to(was ? 0 : 1, 'nav-scan-fall'); m.art.kick(was ? -POP : POP, 'nav-scan-squash'); }
      return;
    }
    if (b.classList.contains('s1-opt')) { const t = b.querySelector('.px-row__title').textContent.trim(); S.looking = S.looking.includes(t) ? S.looking.filter((x) => x !== t) : [...S.looking, t]; paint(); chrome(); }
  });

  /* ---------- panel ---------- */
  const seg = $('#seg');
  seg.innerHTML = Object.entries(VERSIONS).map(([k]) => `<button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="${k === S.ver}" data-v="${k}">${I.tick}<span>${k}</span></button>`).join('');
  const setVer = (k) => { reset(); S.ver = k; seg.querySelectorAll('[data-v]').forEach((b) => b.setAttribute('aria-checked', b.dataset.v === k)); };
  seg.addEventListener('click', (e) => { const b = e.target.closest('[data-v]'); if (b) setVer(b.dataset.v); });
  $('#vers').innerHTML = Object.entries(VERSIONS).map(([k, v]) => `<li class="n20-ver"><h2>${k} · ${v.name}</h2><p>${v.d}</p>${v.flag ? `<p>${v.flag}</p>` : ''}${v.mine ? `<p class="n20-mine"><b>My pick.</b> ${v.mine}</p>` : ''}<div class="n20-ver__pick"><button type="button" class="px-btn px-btn--outlined px-focusable" data-send="${k}">Pick ${k}</button><span class="n20-ver__status" role="status"></span></div></li>`).join('');
  $('#vers').addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-send]'); if (!btn) return;
    const k = btn.dataset.send, status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `continue-motion: ${k} · ${VERSIONS[k].name}`, screen: SCREEN, text: 'Onboarding: the move to the next page' }) });
      if (!r.ok) throw new Error(r.status);
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  document.querySelectorAll('[data-tick]').forEach((t) => { t.innerHTML = I.tick; });
  $('#slow').addEventListener('change', (e) => { S.slow = e.target.checked ? 4 : 1; });

  let play = 0;
  const wait = (ms) => new Promise((r) => setTimeout(r, ms * S.slow));
  const until = async (me) => { while (T && me === play) await new Promise((r) => setTimeout(r, 40)); };
  $('#replay').addEventListener('click', async () => {
    const me = ++play; reset();
    if (!S.picks.length) S.picks = ['Computer Science', 'Economics'];
    if (!S.looking.length) S.looking = ['Past questions'];
    paint(); chrome();
    for (const d of [1, 1, -1, -1]) {
      await wait(800); if (me !== play) return;
      if (d > 0 && !cont.disabled) { cont.classList.add('is-pressed'); await wait(num('duration-instant')); cont.classList.remove('is-pressed'); if (me !== play) return; }
      go(d); await until(me); if (me !== play) return;
    }
  });

  function fit() {
    const box = $('#fit'), phone = $('#phone'), col = box.parentElement, cs = getComputedStyle(col);
    const aw = col.clientWidth - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight), W = phone.offsetWidth, H = phone.offsetHeight;
    const ah = matchMedia('(max-width: 860px)').matches ? Infinity : innerHeight - parseFloat(cs.paddingTop) - parseFloat(cs.paddingBottom);
    const s = Math.min(1, aw / W, ah / H); phone.style.transform = `scale(${s})`; box.style.width = `${W * s}px`; box.style.height = `${H * s}px`;
  }
  addEventListener('resize', fit); fit();
  build().catch((e) => { $('#main').innerHTML = `<p class="n20-load">The screens did not load (${e.message}). Reload the page.</p>`; });
  window.__n20 = { S, go, reset, setVer, get T() { return T; }, seek(p) { if (T) { live.delete(T.s); T.fx.apply(p); } } };
})();

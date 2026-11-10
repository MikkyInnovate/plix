/* n028 bench: two restrained S03 bentos. Same tap as S02 and the live S03: press, the dark spreads from the sticker, the sticker pops, deselect reverses.
   Springs read the DS response and damping tokens. Picks go to the PM through /api/feedback; nothing changes in the app. */
(function () {
  const OPTIONS = [
    { k: 'A', name: 'Even 2 x 2', cls: 'even', d: 'Four equal tiles, the same size of art in each.' },
    { k: 'B', name: 'Offset rows', cls: 'offset', d: 'Shorter tiles, two of them a little wider.' },
  ];
  const ITEMS = [['past-questions', 'Past questions'], ['lecture-notes', 'Lecture notes'], ['textbooks', 'Textbooks'], ['study-materials', 'Study materials']];
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n028-s03-bento/index.html';
  const ART = '../../../../05b_Illustration/svg/looking-for/';
  const icons = window.PlixIcons;
  const css = getComputedStyle(document.documentElement);
  const num = (name) => parseFloat(css.getPropertyValue(`--plix-${name}`));
  const reduced = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  /* ---------- an interruptible spring, the same integration as wire.js ---------- */
  const cfg = (name) => ({ w: (2 * Math.PI) / (num(`spring-${name}-response`) / 1000), z: num(`spring-${name}-damping`) });
  const live = new Set(); let raf = 0, last = 0;
  const frame = (t) => {
    let dt = Math.min((t - last) / 1000, 1 / 20); last = t;
    while (dt > 0) { const h = Math.min(dt, 1 / 240); dt -= h; live.forEach((s) => { s.v += (-s.c.w * s.c.w * (s.x - s.goal) - 2 * s.c.z * s.c.w * s.v) * h; s.x += s.v * h; }); }
    live.forEach((s) => { if (Math.abs(s.x - s.goal) < s.eps && Math.abs(s.v) < s.eps * 10) { s.x = s.goal; s.v = 0; live.delete(s); s.el.style.transform = ''; } else s.el.style.transform = s.fmt(s.x); });
    raf = live.size ? requestAnimationFrame(frame) : 0;
  };
  const spring = (el, x, eps, fmt) => {
    const s = { el, x, v: 0, goal: x, eps, fmt, c: cfg('nav-lens-lead') };
    const run = () => { live.add(s); if (!raf) { last = performance.now(); raf = requestAnimationFrame(frame); } };
    s.to = (goal, name) => { s.goal = goal; s.c = cfg(name); run(); };
    s.kick = (peak, name) => { s.c = cfg(name); s.goal = 0; const { w, z } = s.c, q = Math.sqrt(1 - z * z); s.v = peak * w * Math.exp(z * w * Math.atan2(q, z) / (w * q)); run(); };
    return s;
  };
  const parts = new WeakMap();
  const of = (t) => {
    if (!parts.has(t)) parts.set(t, {
      card: spring(t, 1, 0.0005, (x) => `scale(${x})`),
      art: spring(t.querySelector('.tile__art'), 0, 0.0005, (x) => `scale(${1 + x})`),
      ink: spring(t.querySelector('.tile__ink'), t.getAttribute('aria-pressed') === 'true' ? 1 : 0, 0.001, (x) => `scale(${x})`),
      downAt: 0, timer: 0,
    });
    return parts.get(t);
  };
  const press = (t) => { if (reduced()) return; const m = of(t); clearTimeout(m.timer); m.downAt = performance.now(); m.card.to(num('nav-capsule-press-scale'), 'nav-lens-lead'); };
  const release = (t) => { if (reduced()) return; const m = of(t); if (!m.downAt) return; const wait = Math.max(0, num('duration-instant') - (performance.now() - m.downAt)); m.downAt = 0; clearTimeout(m.timer); m.timer = setTimeout(() => m.card.to(1, 'nav-bar-bob'), wait); };
  const play = (t, on) => { if (reduced()) return; const m = of(t), pop = num('page-grid-drag-scale') - 1; m.ink.to(on ? 1 : 0, 'nav-scan-fall'); m.art.kick(on ? pop : -pop, 'nav-scan-squash'); };

  /* ---------- the page ---------- */
  const tile = ([slug, label]) => `<button type="button" class="tile px-focusable" aria-pressed="false"><span class="tile__layer"><span class="tile__ink"></span></span><img class="tile__art" src="${ART}${slug}.svg" alt="" decoding="async"><span class="tile__t"><span class="tile__off">${label}</span><span class="tile__on" aria-hidden="true">${label}</span></span><span class="tile__check" aria-hidden="true">${icons.checkCircleFill}</span></button>`;
  const col = (o) => `<section class="col" data-k="${o.k}">
    <h2 class="col__t">${o.k} · ${o.name}</h2>
    <p class="col__d">${o.d}</p>
    <div class="col__pick"><button type="button" class="px-btn px-btn--outlined px-focusable" data-send="${o.k}">Pick ${o.k}</button><span class="col__status" role="status"></span></div>
    <div class="ph">
      <div class="ph__status" aria-hidden="true"></div>
      <div class="ph__back" aria-hidden="true"><span>${icons.back}</span></div>
      <div class="ph__head"><h3 class="ph__title">What are you looking for?</h3><p class="ph__lede">Pick as many as you like.</p></div>
      <div class="grid grid--${o.cls}" role="group" aria-label="Resource types">${ITEMS.map(tile).join('')}</div>
      <div class="ph__foot"><button type="button" class="px-btn px-btn--text px-focusable">Skip</button><button type="button" class="px-btn px-btn--filled px-focusable" data-go disabled>Continue</button></div>
    </div>
  </section>`;
  document.getElementById('cols').innerHTML = OPTIONS.map(col).join('');

  document.addEventListener('pointerdown', (ev) => {
    const t = ev.target.closest('.tile'); if (!t) return;
    press(t);
    const up = () => { release(t); ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.removeEventListener(n, up)); };
    ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.addEventListener(n, up));
  });
  document.addEventListener('click', async (ev) => {
    const t = ev.target.closest('.tile');
    if (t) {
      const on = t.getAttribute('aria-pressed') !== 'true';
      of(t);
      if (ev.detail === 0) { press(t); release(t); }
      t.setAttribute('aria-pressed', on);
      play(t, on);
      const ph = t.closest('.ph');
      ph.querySelector('[data-go]').disabled = !ph.querySelector('.tile[aria-pressed="true"]');
      return;
    }
    const btn = ev.target.closest('[data-send]'); if (!btn) return;
    const o = OPTIONS.find((x) => x.k === btn.dataset.send), status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ mode: 'pick', note: `s03-bento: ${o.k} · ${o.name}`, screen: SCREEN, text: 'S03: bento size' }) });
      if (!r.ok) throw new Error(r.status);
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) {
      status.textContent = 'That did not send. Try again.';
      btn.disabled = false;
    }
  });
})();

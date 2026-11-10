/* n016 + n018 bench: three whole-card concepts for S02, each with its own tap. Picks go to the PM through /api/feedback; nothing changes in the app.
   Springs: response and damping come from the DS tokens (--plix-spring-*), integrated here so a tap can interrupt a running one from its current position and speed.
   Tokens are nav-only so far: the use on the subject card is logged in HANDOFF.md as a token request. */
(function () {
  const OPTIONS = [
    { k: 'A', name: 'Pale grey cards', tap: 'Soft press, then the tick draws itself in.',
      d: 'Pale grey cards on the white page. Chosen turns the card pure white with the Orchid outline and check.',
      tokens: 'Page <code>background</code> · card <code>surface-container-low</code> (grey.50) · chosen <code>surface</code> + <code>selected-border</code>',
      mine: 'It is the only one that keeps the white page and your white-with-pink-outline note, and the flip from pale to white is easy to see.' },
    { k: 'B', name: 'Grey page', tap: 'Quick press, the sticker tips, and the ring closes onto the card.',
      d: 'White cards on a pale grey page, like iOS grouped lists. Chosen adds a near-black outline and check.',
      tokens: 'Page <code>surface-container-low</code> (grey.50) · card <code>surface</code> · chosen <code>ink</code>',
      flag: 'Changes the page colour, so every screen would have to follow.' },
    { k: 'C', name: 'Warm cards', tap: 'Press, then the dark spreads out from the sticker and it gives a small pop.',
      d: 'Slightly warm off-white cards on the white page. Chosen turns the card near-black with light text.',
      tokens: 'Page <code>background</code> · card <code>neutral.50</code> · chosen <code>inverse-surface</code> + <code>on-inverse-surface</code>',
      flag: 'The warm greys are kept for brand work today, so this needs your OK.' },
  ];
  const SUBJECTS = ['Computer Science', 'Medicine and Surgery', 'Law', 'Economics', 'Accounting', 'Nursing', 'Pharmacy', 'Biochemistry'];
  const START = ['Computer Science', 'Economics'];
  const MAX = 3;
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n016-s02-selected/index.html';
  const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
  const icons = window.PlixIcons;
  const count = (n) => (n ? `<b class="plix-num">${n}</b> of ${MAX}` : '');
  const rootCss = getComputedStyle(document.documentElement);
  const num = (name) => parseFloat(rootCss.getPropertyValue(`--plix-${name}`));
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');

  /* ---------- a small interruptible spring ---------- */
  const cfg = (name) => { const r = num(`spring-${name}-response`) / 1000, z = num(`spring-${name}-damping`), w = (2 * Math.PI) / r; return { w, z }; };
  const live = new Set(); let raf = 0, last = 0;
  const STEP = 1 / 240;
  function frame(t) {
    let dt = Math.min((t - last) / 1000, 1 / 20); last = t;
    while (dt > 0) {
      const h = Math.min(dt, STEP); dt -= h;
      live.forEach((s) => { const a = -s.c.w * s.c.w * (s.x - s.goal) - 2 * s.c.z * s.c.w * s.v; s.v += a * h; s.x += s.v * h; });
    }
    live.forEach((s) => {
      if (Math.abs(s.x - s.goal) < s.eps && Math.abs(s.v) < s.eps * 10) { s.x = s.goal; s.v = 0; live.delete(s); s.clear(); } else s.apply(s.x);
    });
    raf = live.size ? requestAnimationFrame(frame) : 0;
  }
  function spring(x, eps, apply, clear) {
    const s = { x, v: 0, goal: x, eps, apply, clear, c: cfg('nav-lens-lead') };
    const run = () => { live.add(s); if (!raf) { last = performance.now(); raf = requestAnimationFrame(frame); } };
    s.to = (goal, name) => { s.goal = goal; s.c = cfg(name); run(); };
    // a kick leaves from where it is and comes back: the speed is worked out so the swing peaks at exactly `peak`
    s.kick = (peak, name) => { s.c = cfg(name); s.goal = 0; const { w, z } = s.c, wd = w * Math.sqrt(1 - z * z), tp = Math.atan2(Math.sqrt(1 - z * z), z) / wd; s.v = peak * w * Math.exp(z * w * tp); run(); };
    return s;
  }

  /* ---------- the card ---------- */
  const check = (k) => (k === 'A'
    ? `<span class="a-disc"></span><span class="a-wipe"><span class="a-wipe__in">${icons.tick}</span></span>`
    : icons.checkCircleFill);
  const label = (k, s) => (k === 'C' ? `<span class="c-t"><span class="c-t__off">${s}</span><span class="c-t__on" aria-hidden="true">${s}</span></span>` : s);
  const tile = (k, s) => `<li><button type="button" class="s02-tile px-focusable" aria-pressed="${START.includes(s)}" data-pick="${s}">` +
    `<span class="s02-tile__layer">${k === 'C' ? '<span class="c-ink"></span>' : ''}</span>` +
    `<img class="s02-tile__art" src="../../../../05b_Illustration/svg/subjects/${slug(s)}.svg" alt="" width="48" height="48" decoding="async">` +
    `<span class="s02-tile__t">${label(k, s)}</span><span class="s02-tile__check" aria-hidden="true">${check(k)}</span></button></li>`;

  document.getElementById('cols').innerHTML = OPTIONS.map((o) => `
    <section class="col v-${o.k.toLowerCase()}" aria-labelledby="t-${o.k}" data-k="${o.k}">
      <div class="col__text">
        <h2 class="col__t" id="t-${o.k}">${o.k} · ${o.name}</h2>
        <p class="col__d">${o.d}</p>
        <p class="col__tap"><b>The tap:</b> ${o.tap}</p>
        <p class="col__tokens">${o.tokens}</p>
        ${o.flag ? `<p class="col__tokens">${o.flag}</p>` : ''}
        ${o.mine ? `<p class="col__mine"><b>My pick.</b> ${o.mine}</p>` : ''}
      </div>
      <div class="col__pick">
        <button type="button" class="px-btn px-btn--outlined px-focusable" data-send="${o.k}">Pick ${o.k}</button>
        <span class="col__status" role="status"></span>
      </div>
      <div class="phone">
        <div class="s02-head"><h3 class="s02-label">Popular</h3><p class="s02-count" aria-live="polite">${count(START.length)}</p></div>
        <ul class="s02-grid" role="group" aria-label="Subjects, version ${o.k}">${SUBJECTS.map((s) => tile(o.k, s)).join('')}</ul>
      </div>
    </section>`).join('');

  /* ---------- the tap, per concept ---------- */
  const PRESS = num('nav-capsule-press-scale');
  const RELEASE = { A: 'nav-scan-rise', B: 'nav-lens-lead', C: 'nav-bar-bob' };
  const HOLD = num('duration-instant');      // a quick tap still shows the card giving
  const TILT = num('tag-tilt');              // degrees
  const POP = num('page-grid-drag-scale') - 1;
  const RING = num('page-grid-drag-scale');

  function wire(b, k) {
    const on = () => b.getAttribute('aria-pressed') === 'true';
    const art = b.querySelector('.s02-tile__art'), layer = b.querySelector('.s02-tile__layer'), ink = b.querySelector('.c-ink');
    const card = spring(1, 0.0005, (x) => { b.style.transform = `scale(${x})`; }, () => { b.style.transform = ''; });
    let swing, ring, spread;
    if (k === 'B') {
      swing = spring(0, 0.02, (x) => { art.style.transform = `rotate(${x}deg)`; }, () => { art.style.transform = ''; });
      ring = spring(on() ? 1 : RING, 0.0005, (x) => { layer.style.transform = `scale(${x})`; }, () => { layer.style.transform = ''; });
    }
    if (k === 'C') {
      swing = spring(0, 0.0005, (x) => { art.style.transform = `scale(${1 + x})`; }, () => { art.style.transform = ''; });
      spread = spring(on() ? 1 : 0, 0.001, (x) => { ink.style.transform = `scale(${x})`; }, () => { ink.style.transform = ''; });
    }
    let downAt = 0, timer = 0;
    const press = () => { if (reduced.matches) return; clearTimeout(timer); downAt = performance.now(); card.to(PRESS, 'nav-lens-lead'); };
    const release = () => { if (reduced.matches || !downAt) return; const wait = Math.max(0, HOLD - (performance.now() - downAt)); downAt = 0; clearTimeout(timer); timer = setTimeout(() => card.to(1, RELEASE[k]), wait); };
    b.addEventListener('pointerdown', press);
    ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => b.addEventListener(n, release));
    b.keyTap = () => { press(); release(); };
    // choosing and un-choosing run the same parts in opposite directions; springs pick up from wherever they are
    b.play = (chosen) => {
      if (reduced.matches) return;
      if (k === 'B') { ring.to(chosen ? 1 : RING, 'nav-lens-lead'); swing.kick(chosen ? TILT : -TILT, 'nav-lens-lead'); }
      if (k === 'C') { spread.to(chosen ? 1 : 0, 'nav-scan-fall'); swing.kick(chosen ? POP : -POP, 'nav-scan-squash'); }
    };
  }

  // each phone keeps its own picks; a fourth pick releases the oldest, so every card stays tappable here (the app disables the rest at 3)
  document.querySelectorAll('.col').forEach((col) => {
    const k = col.dataset.k, picks = [...START];
    const countEl = col.querySelector('.s02-count');
    col.querySelectorAll('.s02-tile').forEach((b) => wire(b, k));
    const set = (name, on) => { const b = col.querySelector(`[data-pick="${name}"]`); b.setAttribute('aria-pressed', on); b.play(on); };
    col.querySelector('.s02-grid').addEventListener('click', (e) => {
      const b = e.target.closest('.s02-tile'); if (!b) return;
      if (e.detail === 0) b.keyTap();     // keyboard: there was no pointer press
      const name = b.dataset.pick, i = picks.indexOf(name);
      if (i >= 0) { picks.splice(i, 1); set(name, false); }
      else {
        if (picks.length >= MAX) set(picks.shift(), false);
        picks.push(name); set(name, true);
      }
      countEl.innerHTML = count(picks.length);
    });
  });

  document.getElementById('cols').addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-send]'); if (!btn) return;
    const o = OPTIONS.find((x) => x.k === btn.dataset.send);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ mode: 'pick', note: `s02-card: ${o.k} · ${o.name}`, screen: SCREEN, text: 'S02: subject card look' }) });
      if (!r.ok) throw new Error(r.status);
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) {
      status.textContent = 'That did not send. Try again.';
      btn.disabled = false;
    }
  });
})();

/* S07 Welcome to Plix (n031's unboxing, unchanged): first run only. All motion runs off the DS duration, easing and spring tokens.
   Layers are plain 2D art so the same plan works in Flutter (see Prototypes/versions/n031-welcome/HANDOFF.md). Haptics are logged to window.__haptics
   at the points the app would fire them (primitive.haptic.tick and semantic haptic.celebration-land). */
(() => {
  const A = window.WELCOME_ART;
  const $ = (id) => document.getElementById(id);
  const root = getComputedStyle(document.documentElement);
  const tok = (name) => root.getPropertyValue(`--plix-${name}`).trim();
  const ms = (name) => parseFloat(tok(name));
  const REDUCED = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const SPEED = parseFloat(new URLSearchParams(location.search).get('speed')) || 1; // ?speed=0.25 slows the whole moment for checking the feel

  const params = new URLSearchParams(location.search);
  let dark = params.get('theme') === 'dark';
  if (dark) document.documentElement.dataset.theme = 'dark';
  const THEME = () => (dark ? '-dark' : '');
  const ART = '../../../05b_Illustration/svg/welcome/', ART_V = 3; // bump ART_V when the art is rebuilt, so the hub's browser cache can't show a stale layer

  // ---- geometry, dp on the phone (art coordinates) --------------------------------
  const FOLD_TOP = 216, BOX_H = 340, RATIO = 0.78, Tmax = BOX_H / RATIO, TAB_REST = 222, CX = 201, HINGE = 556;
  const THRESHOLD = 0.55 * Tmax;       // release past this and the peel finishes itself
  const ANCHOR_Y = 136, ANCHOR_X = 50, STRIP_END = 110;
  const LOGO_W = 200, LOGO_H = LOGO_W * (424.84 / 419.38);
  const LOGO_END = { cx: CX, cy: 262 + LOGO_H / 2 }, LOGO_START = { cy: 640, s: 0.72 };

  const PLACE = {
    'box-bed': [61, 208], 'flap-left-in': [9, 208], 'flap-right-in': [325, 208],
    'flap-left-out': [69, 216], 'flap-right-out': [201, 216], tape: [178, 216], 'box-front': [0, HINGE - 70], 'tape-flap': [0, 0],
  };
  const SHRED_REST = { 'shred-f': [204, 634], 'shred-d': [96, 668], 'shred-b': [306, 658], 'shred-a': [98, 730], 'shred-c': [208, 740], 'shred-e': [306, 730] };

  const el = {};
  const mk = (id, parent, cls = 'wl-art') => {
    const i = new Image();
    i.className = cls; i.alt = ''; i.draggable = false;
    i.style.width = `${A[id].w}px`; i.style.height = `${A[id].h}px`;  // sized from the art manifest, never from a cached file
    i.dataset.art = id;
    el[id] = i; parent.appendChild(i);
    return i;
  };
  const place = (i, x, y) => { i.style.left = `${x}px`; i.style.top = `${y}px`; };
  const sources = () => Object.values(el).forEach((i) => { if (i.dataset.art) i.src = `${ART}${i.dataset.art}${THEME()}.svg?v=${ART_V}`; });

  ['box-bed', 'flap-left-in', 'flap-right-in', 'flap-left-out', 'flap-right-out', 'tape'].forEach((id) => { mk(id, $('top')); place(el[id], ...PLACE[id]); });
  mk('box-front', $('frontwrap')); place(el['box-front'], ...PLACE['box-front']);
  Object.keys(SHRED_REST).forEach((id) => { const i = mk(id, $('shreds'), 'wl-art wl-shred'); const [x, y] = SHRED_REST[id]; place(i, x - A[id].cx, y - A[id].cy); });
  mk('tape-flap', $('flapwrap'));

  const ph = $('ph'), logo = $('logo'), tab = $('tab'), top = $('top'), front = el['box-front'], flap = el['tape-flap'], tapeImg = el.tape;
  el['flap-left-out'].style.transformOrigin = '0 50%';
  el['flap-right-out'].style.transformOrigin = '100% 50%';
  el['flap-left-in'].style.transformOrigin = '60px 50%';
  el['flap-right-in'].style.transformOrigin = '8px 50%';
  front.style.transformOrigin = '50% 70px';
  [el['flap-left-in'], el['flap-right-in']].forEach((i) => { i.style.transform = 'scaleX(0)'; });
  front.style.transform = 'scaleY(0)';

  // ---- the art is drawn on a 402 x 874 stage; it fills the screen at one even scale, centred ------
  let SCALE = 1;
  const fit = () => {
    const w = document.documentElement.clientWidth || innerWidth || 402, h = document.documentElement.clientHeight || innerHeight || 874;
    SCALE = Math.min(w / 402, h / 874);
    ph.style.transform = `translate(${(w - 402 * SCALE) / 2}px, ${(h - 874 * SCALE) / 2}px) scale(${SCALE})`;
  };
  addEventListener('resize', fit); fit();

  // ---- springs from the DS tokens (response ms, damping ratio); interruptible ------
  const cfg = (name) => { const w = (2 * Math.PI) / (ms(`spring-${name}-response`) / 1000), z = parseFloat(tok(`spring-${name}-damping`)); return { k: w * w, c: 2 * z * w }; };
  const makeSpring = (value, onFrame, opts = {}) => {
    let x = value, v = 0, target = value, c = null, raf = 0, last = 0, done = null;
    const step = (now) => {
      let dt = Math.min(0.05, (now - last) / 1000) * SPEED; last = now;
      while (dt > 0) { const h = Math.min(dt, 1 / 240); dt -= h; v += (-c.k * (x - target) - c.c * v) * h; x += v * h; }
      if (opts.min !== undefined && x < opts.min) { x = opts.min; v = Math.max(0, v); }
      if (opts.max !== undefined && x > opts.max) { x = opts.max; v = Math.min(0, v); }
      onFrame(x);
      const settled = Math.abs(x - target) < 0.15 && Math.abs(v) < 2;
      if (settled) { x = target; v = 0; onFrame(x); raf = 0; const d = done; done = null; if (d) d(); return; }
      raf = requestAnimationFrame(step);
    };
    return {
      get x() { return x; }, get v() { return v; },
      set(val, vel = 0) { x = val; v = vel; target = val; if (raf) cancelAnimationFrame(raf); raf = 0; done = null; onFrame(x); },
      stop() { if (raf) cancelAnimationFrame(raf); raf = 0; done = null; v = 0; },
      to(t, name, cb) { target = t; c = cfg(name); done = cb || null; if (!raf) { last = performance.now(); raf = requestAnimationFrame(step); } },
    };
  };

  // ---- the peel: everything is a function of the tab's travel t ---------------------
  let lateral = 0;
  const renderPeel = (t) => {
    const fold = FOLD_TOP + t * RATIO;
    const tabY = TAB_REST + t;
    const cut = Math.max(0, fold - FOLD_TOP);
    tapeImg.style.clipPath = `inset(${cut}px 0 0 0)`;
    const flapLen = tabY - fold;
    const clip = Math.min(STRIP_END, ANCHOR_Y - flapLen);
    const rot = Math.max(-9, Math.min(9, lateral * 0.08));
    flap.style.clipPath = `inset(${clip}px 0 0 0)`;
    flap.style.transformOrigin = `${ANCHOR_X}px ${clip}px`;
    flap.style.transform = `translate(${CX - ANCHOR_X + lateral * 0.25}px, ${tabY - ANCHOR_Y}px) rotate(${rot}deg)`;
    tab.style.transform = `translate(${CX - 48 + lateral * 0.25}px, ${tabY - 48}px)`;
  };
  const T = makeSpring(0, renderPeel);
  // "resistance": the tape holds for the first few dp, then gives, a little behind the finger
  const STICK = 24, STICK_T = 11, GIVE = 0.93;
  const resist = (d) => (d <= 0 ? 0 : d < STICK ? (d * STICK_T) / STICK : STICK_T + (d - STICK) * GIVE);
  const unresist = (t) => (t <= STICK_T ? (t * STICK) / STICK_T : STICK + (t - STICK_T) / GIVE);

  // ---- logo position: only moved and scaled evenly (logo rules: no rotation, no squash) ------
  let lx = 0, ly = 0;
  const renderLogo = () => { logo.style.transform = `translate(${LOGO.cx - LOGO_W / 2 + lx}px, ${LOGO.cy - LOGO_H / 2 + ly}px) scale(${LOGO.s})`; };
  const LOGO = { cx: LOGO_END.cx, cy: LOGO_END.cy, s: 1 };
  const LY = makeSpring(LOGO_START.cy, (v) => { LOGO.cy = v; renderLogo(); });
  const LS = makeSpring(LOGO_START.s, (v) => { LOGO.s = v; renderLogo(); });
  const DRAGX = makeSpring(0, (v) => { lx = v; renderLogo(); });
  const DRAGY = makeSpring(0, (v) => { ly = v; renderLogo(); });

  window.__haptics = [];
  const haptic = (name) => { window.__haptics.push(name); };

  // ---- the run ----------------------------------------------------------------------
  let state = 'idle', anims = [], timers = [], crossed = false, hintLeft = 0;
  const anim = (node, frames, opts) => { const a = node.animate(frames, { fill: 'both', ...opts }); a.playbackRate = SPEED; anims.push(a); return a; };
  const later = (fn, t) => { const id = setTimeout(fn, t / SPEED); timers.push(id); return id; };
  const clearAll = () => { anims.forEach((a) => a.cancel()); anims = []; timers.forEach(clearTimeout); timers = []; };
  const ease = {
    accel: tok('ease-emphasized-accelerate'), decel: tok('ease-emphasized-decelerate'), settle: tok('ease-settle'), std: tok('ease-standard'),
  };
  const dur = { short: ms('duration-short'), medium: ms('duration-medium'), long: ms('duration-long'), longer: ms('duration-longer'), settle: ms('duration-settle') };

  const showEnd = () => {
    LOGO.cy = LOGO_END.cy; LOGO.s = 1; LY.set(LOGO_END.cy); LS.set(1); lx = ly = 0; DRAGX.set(0); DRAGY.set(0); renderLogo();
    ph.classList.remove('is-run'); ph.classList.add('is-end');
    clearAll();
    ph.classList.add('is-float');
    $('cap').textContent = '';
    state = 'end';
  };

  // reduced motion: 150 ms linear cross-fade, nothing moves
  const fadeToEnd = () => {
    if (state === 'end' || state === 'out') return;
    clearAll();
    T.stop();
    state = 'end';
    showEnd();
    const dur150 = ms('motion-reduced-duration');
    const opts = { duration: dur150, easing: 'linear' };
    ['top', 'frontwrap', 'flapwrap'].forEach((id) => anim($(id), { opacity: [1, 0] }, opts));
    [logo, $('hero'), $('cta')].forEach((n) => anim(n, { opacity: [0, 1] }, opts));
    document.querySelectorAll('.wl-shred').forEach((n) => anim(n, { opacity: [0, 1] }, opts));
    later(() => clearAll(), dur150 + 20);
  };

  const finish = () => {
    if (state === 'finishing' || state === 'reveal' || state === 'end' || state === 'out') return;
    if (REDUCED) { fadeToEnd(); return; }
    state = 'finishing';
    lateral = 0;
    if (!crossed) haptic('tick:threshold');   // the drag path fires this at the crossing; a tap or key press fires it here
    T.to(Tmax, 'nav-lens-trail', reveal);
  };

  const reveal = () => {
    if (state !== 'finishing') return;
    state = 'reveal';
    T.stop();
    anim($('cap'), { opacity: [1, 0] }, { duration: dur.short, easing: ease.std });
    anim($('skip'), { opacity: [1, 0] }, { duration: dur.short, easing: ease.std });
    const fl = flap.style.transform;
    // 1. the peeled tape comes away
    anim(flap, [{ transform: fl }, { transform: `translate(${CX - ANCHOR_X}px, ${TAB_REST + Tmax - ANCHOR_Y + 620}px) rotate(14deg)` }], { duration: dur.medium, easing: ease.accel });
    anim(tapeImg, { opacity: [1, 0] }, { duration: dur.short, easing: 'linear' });
    // 2. the flaps open: the outer face folds to its edge, the inner face turns out and settles (sticker-settle easing, 2D scale only)
    const flapDelay = 80;
    const open = (out, inn, delay) => {
      anim(out, { transform: ['scaleX(1)', 'scaleX(0)'] }, { duration: ms('duration-fast'), delay, easing: ease.accel });
      anim(inn, { transform: ['scaleX(0)', 'scaleX(1)'] }, { duration: dur.medium + dur.short, delay: delay + ms('duration-fast'), easing: ease.settle });
    };
    open(el['flap-left-out'], el['flap-left-in'], flapDelay);
    open(el['flap-right-out'], el['flap-right-in'], flapDelay + 70);
    later(viewChange, flapDelay + 70 + ms('duration-fast') + dur.short);
  };

  const viewChange = () => {
    // 3. the view moves to the front: the top plane folds toward the near edge while the front wall opens out of it, in 2D
    const flat = 0.02;
    anim(top, { transform: ['scaleY(1)', `scaleY(${flat})`], opacity: [1, 1, 0], offset: [0, 0.8, 1] }, { duration: dur.medium + dur.short, easing: ease.decel });
    anim(front, { transform: [`scaleY(${flat})`, 'scaleY(1)'] }, { duration: dur.longer, easing: ease.decel });
    later(rise, dur.medium);
  };

  const rise = () => {
    // 4. the logo rises out on nav-scan-rise and settles; scaled evenly only, always on white
    ph.classList.add('is-run');
    LOGO.cy = LOGO_START.cy; LOGO.s = LOGO_START.s; renderLogo();
    LY.set(LOGO_START.cy); LS.set(LOGO_START.s);
    LY.to(LOGO_END.cy, 'nav-scan-rise', land);
    LS.to(1, 'nav-scan-rise');
    let fired = false;
    const check = () => {
      if (!fired && LOGO.cy <= LOGO_END.cy + 6) { fired = true; haptic('celebration-land'); return; }
      if (!fired && state === 'reveal') requestAnimationFrame(check);
    };
    requestAnimationFrame(check);
    // 5. the box falls away and the torn notes tumble to the bottom
    later(fall, dur.short + 60);
  };

  const fall = () => {
    anim(front, { transform: ['translateY(0)', 'translateY(420px)'] }, { duration: dur.medium + dur.short, easing: ease.accel });
    const ids = Object.keys(SHRED_REST);
    ids.forEach((id, i) => {
      const n = el[id];
      const [x, y] = SHRED_REST[id];
      const dy = 560 - y - 30 * (i % 2), dx = (CX - x) * 0.55;
      anim(n, {
        transform: [`translate(${dx}px, ${dy}px)`, `translate(${dx * 0.3}px, ${dy * 0.25 - 44}px)`, 'translate(0, 0)'],
        opacity: [0, 1, 1], offset: [0, 0.32, 1],
      }, { duration: dur.settle + 60, delay: i * 26, easing: ease.settle });
    });
  };

  const land = () => {
    if (state !== 'reveal') return;
    // 6. words, then the button, then done
    anim($('hero'), { opacity: [0, 1], transform: ['translateY(6px)', 'translateY(0)'] }, { duration: dur.medium, easing: ease.decel });
    anim($('cta'), { opacity: [0, 1] }, { duration: dur.short, delay: dur.short, easing: ease.std }).finished.then(() => { if (state === 'reveal') showEnd(); }).catch(() => {});
  };

  // ---- drag -----------------------------------------------------------------------
  let drag = null;
  const startDrag = (e) => {
    if (state !== 'idle' && state !== 'returning') return;
    if (REDUCED) { fadeToEnd(); return; }
    e.preventDefault();
    tab.setPointerCapture(e.pointerId);
    clearHint();
    const base = unresist(T.x);
    T.stop();
    state = 'dragging';
    crossed = T.x >= THRESHOLD;
    drag = { id: e.pointerId, x: e.clientX, y: e.clientY, base, moved: 0, at: performance.now(), lastY: e.clientY, lastT: performance.now(), vy: 0 };
    ph.classList.add('is-dragging');
  };
  const moveDrag = (e) => {
    if (!drag || e.pointerId !== drag.id) return;
    const dx = (e.clientX - drag.x) / SCALE, dy = (e.clientY - drag.y) / SCALE;
    drag.moved = Math.max(drag.moved, Math.hypot(dx, dy));
    const d = drag.base + dy;
    let t = Math.max(0, resist(d));
    lateral = Math.max(-60, Math.min(60, dx));
    const now = performance.now();
    drag.vy = ((e.clientY - drag.lastY) / SCALE) / Math.max(1, now - drag.lastT); drag.lastY = e.clientY; drag.lastT = now;
    if (t >= Tmax) { t = Tmax; T.set(t); endDrag(e, true); finish(); return; }
    if (!crossed && t >= THRESHOLD) { crossed = true; haptic('tick:threshold'); }
    if (crossed && t < THRESHOLD) crossed = false;
    T.set(t);
    renderPeel(t);
  };
  const endDrag = (e, keep) => {
    if (!drag || (e && e.pointerId !== drag.id)) return;
    const d = drag; drag = null;
    ph.classList.remove('is-dragging');
    if (keep) return;
    const isTap = d.moved < 6 && performance.now() - d.at < 320;
    const flick = d.vy > 1.1 && T.x > 80;
    if (isTap || T.x >= THRESHOLD || flick) { finish(); return; }
    state = 'returning';
    lateral = 0;
    T.to(0, 'nav-lens-trail', () => { if (state === 'returning') state = 'idle'; });
  };

  tab.addEventListener('pointerdown', startDrag);
  tab.addEventListener('pointermove', moveDrag);
  tab.addEventListener('pointerup', (e) => endDrag(e));
  tab.addEventListener('pointercancel', (e) => endDrag(e));
  tab.addEventListener('click', (e) => { if (e.detail === 0 && (state === 'idle' || state === 'returning')) finish(); }); // keyboard and TalkBack

  // the logo: the finger can tug it, and it comes back (moved only, per the logo rules)
  let ld = null;
  logo.addEventListener('pointerdown', (e) => {
    if (state !== 'end' || REDUCED) return;
    e.preventDefault(); logo.setPointerCapture(e.pointerId);
    DRAGX.stop(); DRAGY.stop();
    ld = { id: e.pointerId, x: e.clientX - lx * SCALE, y: e.clientY - ly * SCALE };
    ph.classList.add('is-dragging');
  });
  const rubber = (v) => Math.sign(v) * Math.min(90, 0.34 * Math.abs(v));
  logo.addEventListener('pointermove', (e) => {
    if (!ld || e.pointerId !== ld.id) return;
    lx = rubber((e.clientX - ld.x) / SCALE); ly = rubber((e.clientY - ld.y) / SCALE);
    DRAGX.set(lx); DRAGY.set(ly); renderLogo();
  });
  const relLogo = (e) => {
    if (!ld || e.pointerId !== ld.id) return;
    ld = null; ph.classList.remove('is-dragging');
    DRAGX.to(0, 'nav-scan-rise'); DRAGY.to(0, 'nav-scan-rise');
  };
  logo.addEventListener('pointerup', relLogo); logo.addEventListener('pointercancel', relLogo);

  // ---- idle hint: the tab tugs once in a while, stops once you've touched it --------
  let hintTimer = 0;
  const clearHint = () => { clearTimeout(hintTimer); hintLeft = 0; };
  const hint = () => {
    if (state !== 'idle' || REDUCED || hintLeft <= 0) return;
    hintLeft -= 1;
    T.to(18, 'nav-lens-trail', () => {
      if (state !== 'idle') return;
      T.to(0, 'nav-lens-trail', () => { if (state === 'idle' && hintLeft > 0) hintTimer = setTimeout(hint, 1600); });
    });
  };
  const startHint = () => { hintLeft = 3; hintTimer = setTimeout(hint, 1100); };

  // ---- reset / replay -----------------------------------------------------------------
  const reset = () => {
    clearAll(); clearHint(); drag = null; ld = null; lx = ly = 0; lateral = 0;
    T.set(0); LY.set(LOGO_START.cy); LS.set(LOGO_START.s); DRAGX.set(0); DRAGY.set(0);
    ph.classList.remove('is-run', 'is-end', 'is-float', 'is-dragging');
    $('cap').textContent = REDUCED ? 'Tap the tab to open' : 'Pull the tab to open';
    window.__haptics = [];
    renderPeel(0);
    state = 'idle';
    crossed = false;
  };

  // Skip and Start exploring: the prototype takes it from here (wire.js SETUP.S07); opened on its own, the page starts again
  const toExplore = () => {
    if (state === 'out') return;
    clearAll(); clearHint(); T.stop(); state = 'out';
    if (window.__welcome.onDone) window.__welcome.onDone(); else reset(), startHint();
  };
  $('skip').addEventListener('click', toExplore);
  $('cta').addEventListener('click', toExplore);

  sources();
  reset();
  window.__welcome = { get state() { return state; }, get t() { return T.x; }, Tmax, THRESHOLD, reset, REDUCED, onDone: null, start: startHint };
  // the prototype shows this page only once every layer is decoded (proto.js prep waits on P.artReady), so the box never appears half-drawn
  window.P = { artReady: Promise.all([...document.images].map((i) => (i.decode ? i.decode().catch(() => {}) : null))) };
  // in the prototype the idle hint starts when the page is shown (wire.js REVEAL.S07); opened on its own, now
  if (!params.has('proto')) startHint();
})();

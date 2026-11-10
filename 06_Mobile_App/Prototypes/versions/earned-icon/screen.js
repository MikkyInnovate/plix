/* ICON earned-icon moment, two versions.
   A Peel: drag a sticker off its liner onto the home row. B The page: the whole screen is a sticker, peeled to find your home screen under it.
   Colours and durations come from tokens; springs read --plix-spring-* (nav tokens, borrowed, see HANDOFF for the requests).
   Haptics are noted as FLUTTER comments, DS tokens only: `plixHaptic(...)`. */
(function () {
  'use strict';
  const q = new URLSearchParams(location.search);
  const ART = window.EI_ART;
  const stage = document.getElementById('stage'), layers = document.getElementById('layers'), scrim = document.getElementById('scrim'),
    page = document.getElementById('page'), frame = document.getElementById('backdrop'), snack = document.getElementById('snack');
  let MODE = (q.get('v') || 'a').toLowerCase(), ICON = q.get('icon') || 'peek';
  const THEME = q.get('theme') === 'dark' ? 'dark' : 'light';
  document.documentElement.dataset.theme = THEME;
  let REDUCED = q.get('motion') === 'reduced' || matchMedia('(prefers-reduced-motion: reduce)').matches;
  frame.src = `../../../UI_Screens/S12-first-document/index.html?v=live&theme=${THEME}`;

  /* tokens */
  const css = (n) => getComputedStyle(document.documentElement).getPropertyValue(n).trim();
  const ms = (n) => parseFloat(css(n)) || 0;
  const SPR = (n) => [ms(`--plix-spring-nav-${n}-response`) / 1000, parseFloat(css(`--plix-spring-nav-${n}-damping`))];
  const lead = SPR('lens-lead'), trail = SPR('lens-trail'), rise = SPR('scan-rise'), fall = SPR('scan-fall');
  const settle = [0.3223, 0.513]; // primitive.spring.settle (mass 1, stiffness 380, damping 20) from tokens.json; tokens.css doesn't expose it yet
  const SHEET_EXIT = () => ({ duration: ms('--plix-motion-sheet-exit-duration'), easing: css('--plix-motion-sheet-exit-easing') });
  const SHEET_ENTER = () => ({ duration: ms('--plix-motion-sheet-enter-duration'), easing: css('--plix-motion-sheet-enter-easing') });
  const SLOW = Math.max(1, parseFloat(q.get('slow')) || 1); // review only: ?slow=N stretches the springs, timers and WAAPI for frame-by-frame checks
  const REDUCED_MS = () => ms('--plix-motion-reduced-duration');

  /* spring + one rAF loop that sleeps when everything has settled */
  function Spring(x, spec) { this.x = x; this.v = 0; this.to = x; this.spec(spec); }
  Spring.prototype.spec = function (s) { const w = 2 * Math.PI / s[0]; this.k = w * w; this.c = 2 * s[1] * w; return this; };
  Spring.prototype.step = function (dt) { const a = -this.k * (this.x - this.to) - this.c * this.v; this.v += a * dt; this.x += this.v * dt; return Math.abs(this.x - this.to) > 0.04 || Math.abs(this.v) > 0.4; };
  const ticks = new Set(); let raf = 0, last = 0;
  const loop = (t) => { const dt = Math.min(1 / 30, (t - last) / 1000 || 1 / 60) / SLOW; last = t; for (const f of [...ticks]) if (f(dt) === false) ticks.delete(f); raf = ticks.size ? requestAnimationFrame(loop) : 0; };
  const tick = (f) => { ticks.add(f); if (!raf) { last = performance.now(); raf = requestAnimationFrame(loop); } };

  /* timers and WAAPI handles, cleared on every replay */
  const timers = new Set(); let anims = [];
  const after = (t, f) => { const id = setTimeout(() => { timers.delete(id); f(); }, (REDUCED && t > 0 ? Math.min(t, 80) : t) * SLOW); timers.add(id); return id; };
  const hold = (t, f) => { const id = setTimeout(() => { timers.delete(id); f(); }, t * SLOW); timers.add(id); return id; };
  const anim = (el, kf, opt) => { const a = el.animate(kf, Object.assign({ fill: 'both' }, opt)); if (SLOW !== 1) a.playbackRate = 1 / SLOW; anims.push(a); return a; };
  let handlers = [];
  const on = (el, ev, f, o) => { el.addEventListener(ev, f, o); handlers.push(() => el.removeEventListener(ev, f, o)); };

  /* the peel: mirror what's past the fold line, flat, the way the logo's corner fold is flat */
  const SQ = Math.SQRT1_2;
  const capture = (el, id) => { try { el.setPointerCapture(id); } catch (x) {} };
  const CORNER = { tr: [1, 0, -SQ, SQ], br: [1, 1, -SQ, -SQ], tl: [0, 0, SQ, SQ], bl: [0, 1, SQ, -SQ] };
  function Peel(o) {
    const c = CORNER[o.corner], C = [o.w * c[0], o.h * c[1]], u = [c[2], c[3]], B = Math.max(o.w, o.h) * 3;
    const rect = [[-B, -B], [o.w + B, -B], [o.w + B, o.h + B], [-B, o.h + B]];
    const clip = (poly, M, e, keep) => { const out = []; for (let i = 0; i < poly.length; i++) { const a = poly[i], b = poly[(i + 1) % poly.length], da = keep * ((a[0] - M[0]) * e[0] + (a[1] - M[1]) * e[1]), db = keep * ((b[0] - M[0]) * e[0] + (b[1] - M[1]) * e[1]); if (da >= 0) out.push(a); if (da * db < 0) { const t = da / (da - db); out.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]); } } return out; };
    const polyCss = (p) => `polygon(${p.map((v) => `${v[0].toFixed(2)}px ${v[1].toFixed(2)}px`).join(',')})`;
    return {
      C, u,
      set(px, py) {
        const vx = px - C[0], vy = py - C[1], L = Math.hypot(vx, vy);
        if (L < 0.6) { o.top.style.clipPath = 'none'; o.flap.style.visibility = 'hidden'; if (o.shadow) o.shadow.style.visibility = 'hidden'; return; }
        const e = [-vx / L, -vy / L], M = [C[0] + vx / 2, C[1] + vy / 2], d = [-e[1], e[0]];
        o.top.style.clipPath = polyCss(clip(rect, M, e, -1));
        const R11 = 2 * d[0] * d[0] - 1, R12 = 2 * d[0] * d[1], R22 = 2 * d[1] * d[1] - 1;
        const tx = M[0] - (R11 * M[0] + R12 * M[1]), ty = M[1] - (R12 * M[0] + R22 * M[1]);
        const m = `matrix(${R11.toFixed(5)},${R12.toFixed(5)},${R12.toFixed(5)},${R22.toFixed(5)},${tx.toFixed(2)},${ty.toFixed(2)})`;
        const pc = polyCss(clip(rect, M, e, 1));
        o.flap.style.visibility = 'visible'; o.flap.style.transform = m; o.flap.style.clipPath = pc;
        if (o.shadow) { o.shadow.style.visibility = 'visible'; o.shadow.style.transform = `translate(${o.sh[0]}px,${o.sh[1]}px) ${m}`; o.shadow.style.clipPath = pc; }
      }
    };
  }

  /* character reactions: small, transform and opacity on the art's own parts (data-part hooks in art.js). Flutter: a short Lottie per icon, or these same transforms. */
  const part = (root, name) => [...root.querySelectorAll(`[data-part="${name}"]`)];
  const REACT = {
    // Peek peeks: its eye slides out from under the fringe, the fringe lifts, then it goes shy again
    peek(r) { part(r, 'eye').forEach((e) => anim(e, [{ transform: 'none' }, { transform: 'translate(2.4px,-1.2px)', offset: .3 }, { transform: 'translate(2.4px,-1.2px)', offset: .62 }, { transform: 'none' }], { duration: 820, easing: 'ease-in-out', fill: 'none' })); part(r, 'flap').forEach((e) => anim(e, [{ transform: 'none' }, { transform: 'rotate(-7deg)', offset: .3 }, { transform: 'rotate(-7deg)', offset: .62 }, { transform: 'none' }], { duration: 820, easing: 'ease-in-out', fill: 'none' })); },
    // Blep sticks its tongue out a little further
    blep(r) { part(r, 'tongue').forEach((e) => anim(e, [{ transform: 'none' }, { transform: 'translateY(3px) scaleY(1.14)', offset: .3 }, { transform: 'translateY(1.6px) scaleY(1.06)', offset: .55 }, { transform: 'translateY(3px) scaleY(1.14)', offset: .75 }, { transform: 'none' }], { duration: 900, easing: 'ease-in-out', fill: 'none' })); },
    // Wink squeezes the wink tighter and the smile tips up with it
    wink(r) { part(r, 'wink').forEach((e) => anim(e, [{ transform: 'none' }, { transform: 'scale(1.1,.55) translateY(1.4px)', offset: .3 }, { transform: 'none' }], { duration: 560, easing: 'ease-in-out', fill: 'none' })); part(r, 'smile').forEach((e) => anim(e, [{ transform: 'none' }, { transform: 'scale(1.07) rotate(-2deg)', offset: .35 }, { transform: 'none' }], { duration: 560, easing: 'ease-in-out', fill: 'none' })); },
    // Dog-ear flicks its ear twice
    dogear(r) { part(r, 'ear').forEach((e) => anim(e, [{ transform: 'none' }, { transform: 'rotate(-11deg)', offset: .22 }, { transform: 'none', offset: .46 }, { transform: 'rotate(-9deg)', offset: .68 }, { transform: 'none' }], { duration: 760, easing: 'ease-in-out', fill: 'none' })); },
    // Chill does a slow, unbothered blink
    chill(r) { part(r, 'lid').forEach((e) => anim(e, [{ transform: 'none' }, { transform: 'scaleY(.25)', offset: .4 }, { transform: 'scaleY(.25)', offset: .62 }, { transform: 'none' }], { duration: 1100, easing: 'ease-in-out', fill: 'none' })); },
    // Aww's eyes go a bit bigger and the shine brightens
    aww(r) { part(r, 'eye').forEach((e) => anim(e, [{ transform: 'none' }, { transform: 'scale(1.1)', offset: .4 }, { transform: 'none' }], { duration: 800, easing: 'ease-in-out', fill: 'none' })); part(r, 'spark').forEach((e) => anim(e, [{ transform: 'none' }, { transform: 'scale(1.45)', offset: .4 }, { transform: 'none' }], { duration: 800, easing: 'ease-in-out', fill: 'none' })); }
  };
  const react = (root) => { if (REDUCED) return; (REACT[ICON] || (() => {}))(root); };

  /* shared pieces */
  const title = () => `You earned the ${ART[ICON].name} icon`;
  const buttons = () => `<div class="ui__acts" data-acts><button type="button" class="ei-btn ei-btn--use" data-use>Use it</button><button type="button" class="ei-btn ei-btn--no" data-no>Not now</button></div>`;
  const rowHtml = (cap) => `<div class="row-layer" data-row><div class="row"><div class="row__tiles">${['', '', 'Plix', ''].map((n) => `<div class="row__cell${n ? ' row__cell--slot' : ''}"><div class="row__tile"${n ? ' data-slot' : ''}></div>${n ? `<span class="row__label">${n}</span>` : ''}</div>`).join('')}</div>${cap ? `<p class="row__cap" data-cap>Your launcher may take a moment to show the new icon.</p>` : ''}</div></div>`;
  const rect = (el) => el.getBoundingClientRect();
  function snackBar(msg) { snack.innerHTML = `<div class="px-snackbar"><span class="px-snackbar__msg">${msg}</span></div>`; hold(2600, () => { snack.innerHTML = ''; }); }
  function clear() { snack.innerHTML = ''; layers.innerHTML = ''; timers.forEach(clearTimeout); timers.clear(); ticks.clear(); if (raf) cancelAnimationFrame(raf); raf = 0; anims.forEach((a) => { try { a.cancel(); } catch (e) {} }); anims = []; handlers.forEach((h) => h()); handlers = []; page.style.clipPath = ''; page.style.visibility = ''; scrim.classList.remove('is-on', 'is-deep'); stage.classList.remove('is-grab-stage'); }
  function closeAll(fadeLayers = true) { scrim.classList.remove('is-on', 'is-deep'); if (fadeLayers) [...layers.children].forEach((l) => l.classList.add('is-fading')); hold(fadeLayers ? ms('--plix-motion-state-change-duration') + 40 : 0, () => { layers.innerHTML = ''; ticks.clear(); }); }
  // the dialog takes focus (screen readers land on it, Tab goes to Use it first). Flutter: autofocus on Use it.
  const focusFirst = (root) => { const d = root.querySelector('[role="dialog"]'); if (d) { d.setAttribute('tabindex', '-1'); d.focus({ preventScroll: true }); } };
  const notNowMsg = 'It’s in Settings › App icon.';

  /* The sticker flies to its home-row slot on a spring and lands with the sticker settle. */
  function flyToRow(el, r, s, vx, vy, slot, flight, onLanded) {
    flight.appendChild(el); el.classList.add('flying'); el.style.width = r.width + 'px'; el.style.height = r.height + 'px';
    const stageR = rect(stage), sr = rect(slot);
    const cx0 = r.left - stageR.left + r.width / 2, cy0 = r.top - stageR.top + r.height / 2;
    const cx1 = sr.left - stageR.left + sr.width / 2, cy1 = sr.top - stageR.top + sr.height / 2;
    const scale1 = sr.width / r.width;
    const X = new Spring(cx0, trail), Y = new Spring(cy0, trail), Z = new Spring(s, settle), RO = new Spring(0, rise);
    X.to = cx1; Y.to = cy1; X.v = vx; Y.v = vy; Z.to = scale1; RO.to = 0; RO.v = Math.max(-340, Math.min(340, vx * 0.28));
    const w = r.width, h = r.height;
    const draw = () => { el.style.transform = `translate(${(X.x - w / 2).toFixed(2)}px,${(Y.x - h / 2).toFixed(2)}px) rotate(${RO.x.toFixed(2)}deg) scale(${Z.x.toFixed(4)})`; };
    let landed = false;
    tick((dt) => { const a = X.step(dt), b = Y.step(dt), c = Z.step(dt), d = RO.step(dt); draw(); if (!landed && Math.hypot(X.x - cx1, Y.x - cy1) < 2) { landed = true; onLanded(); } return a || b || c || d; });
    draw();
  }

  /* ========== A Peel: a sticker on its liner. Drag it off, or tap Use it. ========== */
  function A() {
    const name = ART[ICON].name, S = Math.min(176, Math.round(stage.clientWidth * 0.46)), corner = ART[ICON].corner;
    stage.style.setProperty('--a-s', S + 'px');
    layers.innerHTML = rowHtml(true) + `<div class="ui" role="dialog" aria-modal="true" aria-labelledby="ei-t">
      <div class="ui__mid"><div class="a-sheet" data-sheet><div class="a-ghost">${ART[ICON].reason}</div><div class="a-sticker" data-sticker><div class="a-tile" data-tile>${ART[ICON].svg}</div><div class="a-sh" data-sh></div><div class="a-flap" data-flap></div></div></div>
        <h2 class="ui__title" id="ei-t" data-t>${title()}</h2><p class="ui__hint" data-hint>Peel it off</p></div>
      <div class="ui__foot">${buttons()}</div></div><div class="flight" data-flight></div>`;
    const $ = (s) => layers.querySelector(s);
    const sheet = $('[data-sheet]'), sticker = $('[data-sticker]'), tile = $('[data-tile]'), flap = $('[data-flap]'), sh = $('[data-sh]'),
      flight = $('[data-flight]'), row = $('[data-row]'), slot = $('[data-slot]'), acts = $('[data-acts]'), t = $('[data-t]'), hint = $('[data-hint]'), cap = $('[data-cap]');
    const peel = Peel({ w: S, h: S, corner, top: tile, flap, shadow: sh, sh: [3, 5] });
    const C = peel.C, u = peel.u, diag = Math.SQRT2 * S, rest = S * 0.12;
    const P = { x: new Spring(C[0] + u[0] * rest, lead), y: new Spring(C[1] + u[1] * rest, lead) };
    const draw = () => peel.set(P.x.x, P.y.x);
    draw();
    const moveTo = (along, spec) => { P.x.spec(spec).to = C[0] + u[0] * along; P.y.spec(spec).to = C[1] + u[1] * along; };
    let state = 'rest', nudged = false;
    const springTick = (dt) => { const a = P.x.step(dt), b = P.y.step(dt); draw(); return a || b; };
    const run = () => tick(springTick);
    const along = () => (P.x.x - C[0]) * u[0] + (P.y.x - C[1]) * u[1];
    if (REDUCED) { peel.set(C[0], C[1]); [t, acts].forEach((e) => e.classList.add('is-shown')); hint.hidden = true; focusFirst(layers); anim(sheet, [{ opacity: 0 }, { opacity: 1 }], { duration: REDUCED_MS(), easing: 'linear' }); }
    else {
      anim(sheet, [{ transform: `translateY(${stage.clientHeight * 0.62}px)` }, { transform: 'none' }], SHEET_ENTER());
      after(ms('--plix-motion-sheet-enter-duration') - 60, () => { [t, hint, acts].forEach((e) => e.classList.add('is-shown')); focusFirst(layers); });
      // one nudge, only once, to show the corner is loose
      after(ms('--plix-motion-sheet-enter-duration') + 140, () => { if (state === 'rest' && !nudged) { nudged = true; moveTo(S * 0.30, lead); run(); after(ms('--plix-motion-tab-switch-duration'), () => { if (state === 'rest') { moveTo(rest, trail); run(); } }); } });
    }
    /* Detach: fly to the Plix slot while the fold relaxes flat */
    function detach(vx = 0, vy = 0) {
      if (state === 'leaving') return; state = 'leaving';
      // FLUTTER: plixHaptic(PlixHaptic.celebrationLand) on the moment it comes free
      sheet.classList.remove('is-grabbing'); [t, hint, acts].forEach((e) => e.classList.remove('is-shown'));
      row.classList.add('is-shown'); scrim.classList.add('is-deep');
      const r = rect(sticker);
      moveTo(0, trail); run();
      anim(sheet, [{ transform: 'none', opacity: 1 }, { transform: `translateY(${stage.clientHeight * 0.5}px)`, opacity: 0 }], SHEET_EXIT());
      flyToRow(sticker, r, 1, vx, vy, slot, flight, () => { react(tile); if (cap) cap.classList.add('is-shown'); after(1500, () => closeAll()); });
    }
    function notNow() { if (state === 'leaving') return; state = 'leaving'; [t, hint, acts].forEach((e) => e.classList.remove('is-shown')); if (REDUCED) { anim(sheet, [{ opacity: 1 }, { opacity: 0 }], { duration: REDUCED_MS(), easing: 'linear' }); } else anim(sheet, [{ transform: 'none' }, { transform: `translateY(${stage.clientHeight * 0.62}px)` }], SHEET_EXIT()); snackBar(notNowMsg); after(ms('--plix-motion-sheet-exit-duration'), () => closeAll()); }
    on($('[data-use]'), 'click', () => { if (state !== 'rest') return;
      if (REDUCED) { state = 'leaving'; [t, acts].forEach((e) => e.classList.remove('is-shown')); anim(sheet, [{ opacity: 1 }, { opacity: 0 }], { duration: REDUCED_MS(), easing: 'linear' }); row.classList.add('is-shown'); scrim.classList.add('is-deep'); const clone = sticker; slot.appendChild(clone); clone.style.cssText = 'position:absolute;left:0;top:0;width:100%;height:100%;'; slot.style.position = 'relative'; peel.set(C[0], C[1]); tile.style.borderRadius = 'var(--plix-radius-xl)'; if (cap) cap.classList.add('is-shown'); hold(1400, () => closeAll()); return; }
      state = 'auto'; moveTo(diag * 0.82, lead); tick((dt) => { const a = springTick(dt); if (along() > diag * 0.66) { detach(0, -60); return false; } return a; }); });
    on($('[data-no]'), 'click', notNow);
    on(window, 'keydown', (e) => { if (e.key === 'Escape') notNow(); });
    if (REDUCED) return;
    /* drag: follows the finger 1:1, interruptible (grab it mid-spring and it keeps its place) */
    let id = null, sx = 0, sy = 0, bx = 0, by = 0, samples = [];
    on(sheet, 'pointerdown', (e) => {
      if (id !== null || (state !== 'rest' && state !== 'auto')) return;
      id = e.pointerId; capture(sheet, id); sheet.classList.add('is-grabbing'); state = 'drag'; ticks.delete(springTick); hint.classList.remove('is-shown');
      sx = e.clientX; sy = e.clientY; bx = P.x.x; by = P.y.x; P.x.v = 0; P.y.v = 0; samples = [[performance.now(), e.clientX, e.clientY]];
      // FLUTTER: plixHaptic(PlixHaptic.reorderSlot) as the fold picks up
    });
    on(sheet, 'pointermove', (e) => {
      if (e.pointerId !== id) return;
      samples.push([performance.now(), e.clientX, e.clientY]); if (samples.length > 6) samples.shift();
      let nx = bx + e.clientX - sx, ny = by + e.clientY - sy;
      let al = (nx - C[0]) * u[0] + (ny - C[1]) * u[1];
      if (al < 4) { nx += u[0] * (4 - al); ny += u[1] * (4 - al); al = 4; }
      // friction past the tile's far corner
      if (al > diag) { const extra = (al - diag) * 0.45; nx -= u[0] * extra; ny -= u[1] * extra; }
      P.x.x = nx; P.y.x = ny; draw();
      if (al > diag * 0.88) { const v = vel(); endDrag(e); detach(v[0], v[1]); }
    });
    const vel = () => { const a = samples[0], b = samples[samples.length - 1], dt = Math.max(16, b[0] - a[0]); return [(b[1] - a[1]) / dt * 1000, (b[2] - a[2]) / dt * 1000]; };
    function endDrag(e) { if (e && id !== null) { try { sheet.releasePointerCapture(id); } catch (x) {} } id = null; sheet.classList.remove('is-grabbing'); }
    const onUp = (e) => {
      if (e.pointerId !== id) return;
      const v = vel(); const dragged = Math.hypot(e.clientX - sx, e.clientY - sy);
      endDrag(e);
      const al = along(), velAlong = v[0] * u[0] + v[1] * u[1];
      if (dragged < 6 && performance.now() - samples[0][0] < 400) { state = 'rest'; hint.classList.add('is-shown'); moveTo(S * 0.34, lead); run(); after(ms('--plix-motion-tab-switch-duration'), () => { if (state === 'rest') { moveTo(rest, trail); run(); } }); return; }
      if (al > diag * 0.46 || (velAlong > 900 && al > S * 0.16)) { detach(v[0], v[1]); return; }
      state = 'rest'; P.x.v = v[0]; P.y.v = v[1]; hint.classList.add('is-shown'); moveTo(rest, lead); run();
    };
    on(sheet, 'pointerup', onUp); on(sheet, 'pointercancel', onUp);
  }

  /* ========== B The page: the whole screen peels from its corner, like the logo, and your home screen is underneath ========== */
  function B() {
    const W = stage.clientWidth, H = stage.clientHeight, gap = 18;
    const t = Math.floor((W - 48 - gap * 3) / 4), M = Math.min(132, Math.round(W * 0.36));
    stage.style.setProperty('--b-t', t + 'px'); stage.style.setProperty('--b-gap', gap + 'px');
    const under = document.createElement('div'); under.className = 'b-home'; under.dataset.bhome = '';
    const cells = Array.from({ length: 12 }, (_, i) => `<div class="b-cell"><div class="b-cell__tile"${i === 3 ? ' data-slot' : ''}>${i === 3 ? ART[ICON].svg : ''}</div>${i === 3 ? `<span class="b-cell__name">Plix</span>` : ''}</div>`).join('');
    under.innerHTML = `<div class="b-grid" data-grid style="padding:64px 24px 0;">${cells}</div>`;
    stage.insertBefore(under, page);
    handlers.push(() => under.remove());
    layers.innerHTML = `<div data-bflap class="b-flap"><div data-crease class="b-crease"></div></div>
      <div class="ui" role="dialog" aria-modal="true" aria-labelledby="ei-t"><div class="ui__mid"></div><div class="ui__foot"><div class="b-badge ui__fade" data-badgewrap><div class="b-badge__in" data-badge>${ART[ICON].svg}</div></div><div class="b-copy"><h2 class="ui__title" id="ei-t" data-t>${title()}</h2><p class="ui__hint" data-hint>Peel the corner</p></div>${buttons()}</div></div>`;
    const $ = (s) => layers.querySelector(s);
    const flap = $('[data-bflap]'), crease = $('[data-crease]'), badge = $('[data-badge]'), bwrap = $('[data-badgewrap]'), hint = $('[data-hint]'), acts = $('[data-acts]'), tt = $('[data-t]');
    // the fold is a strict 45 degrees from the top-right corner, where the logo's own peel lives. The whole screen is the sticker.
    const peel = Peel({ w: W, h: H, corner: 'tr', top: page, flap });
    const C = peel.C, u = peel.u;
    // at rest only the corner is up: a small lift that shows a sliver of what's underneath. The big fold exists only under the finger.
    const REST = 96 * Math.SQRT2, COMMIT = Math.min(W * 1.02, 92 + 2 * M) * Math.SQRT2, FAR = (W + H) * Math.SQRT2 * 1.06, MIN = 60;
    const P = { x: new Spring(C[0], lead), y: new Spring(C[1], lead) };
    const along = () => (P.x.x - C[0]) * u[0] + (P.y.x - C[1]) * u[1];
    // the crease shadow rides the fold line inside the flap, so it can only ever fall on the fold; the rest of the flap stays flat paper
    const drawCrease = () => { const vx = P.x.x - C[0], vy = P.y.x - C[1], L = Math.hypot(vx, vy) || 1, e = [-vx / L, -vy / L], mx = C[0] + vx / 2, my = C[1] + vy / 2; crease.style.transform = `translate(${mx.toFixed(2)}px,${my.toFixed(2)}px) rotate(${Math.atan2(-e[0], e[1]).toFixed(4)}rad)`; };
    // the small icon by the title hands over to the big one under the page as the fold opens. Opacity only.
    const drawBadge = () => { const o = 1 - Math.max(0, Math.min(1, (along() - REST * 1.5) / (COMMIT * 0.45))); badge.style.opacity = o.toFixed(3); };
    const draw = () => { peel.set(P.x.x, P.y.x); drawCrease(); drawBadge(); };
    const moveTo = (al, spec) => { P.x.spec(spec).to = C[0] + u[0] * al; P.y.spec(spec).to = C[1] + u[1] * al; };
    const springTick = (dt) => { const p = P.x.step(dt), q2 = P.y.step(dt); draw(); return p || q2; };
    const run = () => tick(springTick);
    let state = 'rest';
    // macro: the home screen pushed in so the Plix cell is the hero. z 0 = macro, 1 = true size. Transform only.
    const grid = under.querySelector('[data-grid]'), slot = under.querySelector('[data-slot]');
    const sc = { x: 24 + 3 * (t + gap) + t / 2, y: 64 + t / 2 };
    const m = M / t, macroCx = W - 20 - M / 2, macroCy = 56 + M / 2;
    const Z = new Spring(0, fall);
    const drawGrid = () => { const z = Z.x, s = m + (1 - m) * z, cx = macroCx + (sc.x - macroCx) * z, cy = macroCy + (sc.y - macroCy) * z; grid.style.transform = `translate(${(cx - sc.x * s).toFixed(2)}px,${(cy - sc.y * s).toFixed(2)}px) scale(${s.toFixed(4)})`; };
    drawGrid();
    if (REDUCED) {
      moveTo(REST, lead); P.x.x = P.x.to; P.y.x = P.y.to; draw(); hint.hidden = true; [tt, bwrap, acts].forEach((e) => e.classList.add('is-shown')); focusFirst(layers);
      anim(under, [{ opacity: 0 }, { opacity: 1 }], { duration: REDUCED_MS(), easing: 'linear' });
    } else {
      draw();
      after(180, () => { moveTo(REST, rise); run(); });
      after(ms('--plix-motion-state-change-duration') + 120, () => { [tt, hint, bwrap, acts].forEach((e) => e.classList.add('is-shown')); focusFirst(layers); });
      // one nudge, once, so the corner reads as loose
      after(1100, () => { if (state === 'rest') { moveTo(REST * 1.45, lead); run(); after(ms('--plix-motion-tab-switch-duration'), () => { if (state === 'rest') { moveTo(REST, trail); run(); } }); } });
    }
    function complete() {
      if (state === 'leaving') return; state = 'leaving';
      // FLUTTER: plixHaptic(PlixHaptic.celebrationLand) as the fold clears the icon
      [tt, hint, bwrap, acts].forEach((e) => e.classList.remove('is-shown'));
      if (REDUCED) {
        anim(page, [{ opacity: 1 }, { opacity: 0 }], { duration: REDUCED_MS(), easing: 'linear' });
        [flap].forEach((e) => anim(e, [{ opacity: 1 }, { opacity: 0 }], { duration: REDUCED_MS(), easing: 'linear' }));
        Z.x = 1; Z.to = 1; drawGrid();
        hold(1500, () => { [under].forEach((e) => anim(e, [{ opacity: 1 }, { opacity: 0 }], { duration: REDUCED_MS(), easing: 'linear' })); hold(REDUCED_MS(), () => { page.style.clipPath = ''; anims.forEach((a2) => a2.cancel()); anims = []; closeAll(); }); });
        return;
      }
      moveTo(FAR, rise); run();
      after(320, () => react(slot));
      after(1000, () => { page.style.visibility = 'hidden'; Z.to = 1; tick((dt) => { const c2 = Z.step(dt); drawGrid(); return c2; }); });
      after(1000 + 1500, () => { page.style.visibility = ''; moveTo(0, trail); run(); after(420, () => closeAll()); });
    }
    function notNow() { if (state === 'leaving') return; state = 'leaving'; [tt, hint, bwrap, acts].forEach((e) => e.classList.remove('is-shown')); snackBar(notNowMsg); if (REDUCED) { [flap].forEach((e) => anim(e, [{ opacity: 1 }, { opacity: 0 }], { duration: REDUCED_MS(), easing: 'linear' })); anim(under, [{ opacity: 1 }, { opacity: 0 }], { duration: REDUCED_MS(), easing: 'linear' }); hold(REDUCED_MS(), () => closeAll()); return; } moveTo(0, trail); run(); after(380, () => closeAll()); }
    on($('[data-use]'), 'click', () => { if (state === 'rest') complete(); });
    on($('[data-no]'), 'click', notNow);
    on(window, 'keydown', (e) => { if (e.key === 'Escape') notNow(); });
    if (REDUCED) return;
    stage.classList.add('is-grab-stage');
    let id = null, sx = 0, sy = 0, bx = 0, by = 0, samples = [];
    on(stage, 'pointerdown', (e) => {
      if (e.target.closest('button') || id !== null || state === 'leaving') return;
      id = e.pointerId; capture(stage, id); ticks.delete(springTick); state = 'drag'; hint.classList.remove('is-shown');
      sx = e.clientX; sy = e.clientY; bx = P.x.x; by = P.y.x; P.x.v = 0; P.y.v = 0; samples = [[performance.now(), e.clientX, e.clientY]];
      // FLUTTER: plixHaptic(PlixHaptic.reorderSlot)
    });
    on(stage, 'pointermove', (e) => {
      if (e.pointerId !== id) return;
      samples.push([performance.now(), e.clientX, e.clientY]); if (samples.length > 6) samples.shift();
      let nx = bx + e.clientX - sx, ny = by + e.clientY - sy, al = (nx - C[0]) * u[0] + (ny - C[1]) * u[1];
      if (al < MIN) { nx += u[0] * (MIN - al); ny += u[1] * (MIN - al); }
      P.x.x = nx; P.y.x = ny; draw();
    });
    const onUp = (e) => {
      if (e.pointerId !== id) return;
      const a2 = samples[0], b = samples[samples.length - 1], dt = Math.max(16, b[0] - a2[0]), vx = (b[1] - a2[1]) / dt * 1000, vy = (b[2] - a2[2]) / dt * 1000;
      try { stage.releasePointerCapture(id); } catch (x) {}
      id = null;
      const al = along(), velAlong = vx * u[0] + vy * u[1];
      if (al > COMMIT || (velAlong > 900 && al > REST * 1.4)) { P.x.v = vx; P.y.v = vy; state = 'rest'; complete(); return; }
      state = 'rest'; P.x.v = vx; P.y.v = vy; hint.classList.add('is-shown'); moveTo(REST, lead); run();
    };
    on(stage, 'pointerup', onUp); on(stage, 'pointercancel', onUp);
  }

  const VERSIONS = { a: A, b: B };
  function play(o = {}) {
    if (o.v) MODE = o.v; if (o.icon) ICON = o.icon; if (o.reduced !== undefined) REDUCED = o.reduced || matchMedia('(prefers-reduced-motion: reduce)').matches;
    clear();
    const under = document.querySelector('.b-home'); if (under) under.remove();
    scrim.classList.add('is-on');
    (VERSIONS[MODE] || A)();
  }
  window.EI = { play };
  frame.addEventListener('load', () => play(), { once: true });
})();

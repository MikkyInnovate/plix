/* Plix Phase 06 · the bottom nav bar and the Scan button, as ONE swappable component.
   FINAL NAV (v0.2.6 look, Mikky 2026-11-08, n009 S1; v0.2.7 motion, Mikky 2026-11-08, n010 L1 "Droplet stretch"):
   - A floating Liquid Glass capsule across the whole bottom (328 x 68 at 360 dp: full width minus 16 dp gutters), 12 dp above the gesture band.
   - 4 equal 79 x 56 slots, inset 6 (4 under 390 dp): the Phosphor glyph (24 dp) with its label under it (Explore, Library, Leaderboard, Me). Each tab
     also carries its name as aria-label (TalkBack) and shows it in a tooltip on a 500 ms long-press (the large view of a fixed-size label; it never switches).
   - At rest: Phosphor Regular in ink, the label in grey-700. Active: the Orchid glass lens (Orchid 600 at 88 %) over it, with the Fill glyph and the
     label in white. The lens changes colour, not the icon.
   - The Library count is a 16 dp badge on the glyph (never the label); on the lens it flips to white with Orchid numerals. Me signed in = the 24 dp Tag.
   - Scan is a 56 dp glass circle 12 dp above the capsule, its right edge on the capsule's; it hides on Leaderboard and Me and under a snackbar (PRD 7).
   MOTION (L1, DS v0.2.7 springs; exploration Prototypes/versions/n010-liquid-nav/):
   - The lens is two edge springs: the edge on the side you tapped leads (spring nav-lens-lead, 0.30 s / 0.68), the other trails (nav-lens-trail,
     0.40 / 0.9). It's drawn as a droplet: a full-radius head and a tail that thins to 72 % as it stretches; the stretch stops at 1.7 slots (surface
     tension); its height follows its width (-14 % ... +5 %). The white tab content is a copy of the row clipped to the lens, so whatever the lens
     covers turns white, mid-flight too (no colour cross-fade).
   - Scan leaves by falling into the bar (nav-scan-fall, 0.40 / 1.0): it squashes on contact, sinks behind a mask at the capsule's edge, sends two
     rings through the glass and bobs the bar ~2 dp. It comes back rising out of it (nav-scan-rise, 0.50 / 0.72) on an hourglass neck that pinches
     240 ms after it emerges, then wobbles round. The lens leads; Scan follows 60 ms behind going out and 90 ms coming back.
   - One rAF loop for everything; it sleeps when settled. Only transform, opacity, clip-path and mask are written. Any tap mid-flight retargets the
     springs from where they are, velocity included. Reduced motion: a 150 ms linear cross-fade of the lens and of Scan; nothing moves.
   Material: 04_UI_Research/liquid-glass-spec.md "Recipe for Plix". Styles live in nav.css.

   Contract (what app.js expects; unchanged):
     PlixNav.bottom(active, ctx) -> HTML for everything under the content: the nav bar + the gesture handle.
        active: 'library' | 'explore' | 'rank' | 'me'
        ctx:    { guest, libraryBadge, me: { t, e, h }, icon(name), num(n), badge(n), meDot }
        Each real tab carries data-nav="<key>" so app.js can route it (the white copy under the lens has none).
     PlixNav.fab(label, iconName, aria, ctx) -> HTML for the Scan button. Carries data-fab. It's drawn inside .app-main and placed by
        nav.css 12 dp above the capsule's right end. .is-collapsed (app.js, on scroll) has no effect: the circle never changes size.
   Motion API (the prototype hands the motion from page to page so it never restarts):
     PlixNav.snapshot() -> the motion state (or null) · PlixNav.adopt(state) continues it here · PlixNav.reset(key) lands at rest on key
     PlixNav.go(key) selects with motion · PlixNav.setScan(want) · PlixNav.whenSettled(maxMs) -> Promise · PlixNav.unbind() */
(function () {
  'use strict';
  const escA = (s) => String(s).replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;');
  const TABS = [
    { k: 'explore', label: 'Explore', off: 'navExplore', on: 'navExploreOn' }, // first: it's where a new user starts (Mikky, n048)
    { k: 'library', label: 'Library', off: 'navLibrary', on: 'navLibraryOn' },
    { k: 'rank', label: 'Leaderboard', off: 'navRank', on: 'navRankOn' },
    { k: 'me', label: 'Me', off: 'navMe', on: 'navMeOn' }
  ];
  const IDX = Object.fromEntries(TABS.map((t, i) => [t.k, i]));
  const SCAN_TABS = new Set(['library', 'explore']);
  const clamp = (x, a, b) => Math.min(b, Math.max(a, x));

  /* ---------- markup ---------- */
  function bottom(active, ctx) {
    const { icon, guest } = ctx;
    const i = IDX[active] ?? 0;
    const parts = (t) => {
      const tagMe = t.k === 'me' && !guest;
      let name = t.label;
      let badge = '';
      if (t.k === 'library' && ctx.libraryBadge) {
        name += `, ${ctx.num(ctx.libraryBadge)} new`;
        badge = `<span class="px-badge pn-badge" aria-hidden="true">${ctx.badge(ctx.libraryBadge)}</span>`;
      }
      if (tagMe) name += `, ${ctx.me.h}`;
      const dot = tagMe && ctx.meDot ? '<span class="px-badge px-badge--dot pn-medot" aria-hidden="true"></span>' : '';
      if (dot) name += ', a publication changed';
      const g = (on) => (tagMe ? `<span class="pn-me" data-tag="${ctx.me.t}">${ctx.me.e}</span>` : `<span class="pn-g">${icon(on ? t.on : t.off)}</span>`);
      return { name, ico: (on) => `<span class="pn-ico" aria-hidden="true">${g(on)}${badge}${dot}</span>` };
    };
    const tab = (t) => {
      const sel = t.k === active, p = parts(t);
      return `<button class="pn-tab" type="button" role="tab" data-nav="${t.k}" aria-selected="${sel}" tabindex="${sel ? 0 : -1}" aria-label="${escA(p.name)}">` +
        `${p.ico(false)}<span class="pn-lbl" aria-hidden="true">${t.label}</span><span class="pn-tip" aria-hidden="true">${t.label}</span></button>`;
    };
    /* the white copy of the row: Fill glyphs, white labels, the badge flipped. It's clipped to the lens, so it shows only where the lens is */
    const ov = (t) => `<span class="pn-ovtab" data-ov="${t.k}">${parts(t).ico(true)}<span class="pn-lbl">${t.label}</span></span>`;
    return `<div class="app-bottom pn" data-active="${TABS[i].k}"><div class="pn-row"><nav class="pn-cap" role="tablist" aria-label="Main" style="--i:${i}">` +
      `<span class="pn-lensset" aria-hidden="true"><span class="pn-glow"></span><span class="pn-lens"></span><span class="pn-lensfill"><span class="pn-ov">${TABS.map(ov).join('')}</span></span></span>` +
      `${TABS.map(tab).join('')}<span class="pn-rip" aria-hidden="true"></span><span class="pn-neck" aria-hidden="true" hidden><i></i></span></nav></div>` +
      `<div class="app-gesture" aria-hidden="true"><i></i></div></div>`;
  }

  /* Scan: the Phosphor scan glyph (Regular, ink) in the glass circle; Add pages on S12 keeps its own glyph */
  const fab = (label, ic, aria, ctx) => {
    const g = ic === 'scanFilled' || ic === 'scan' ? 'scan' : ic;
    return `<button class="pn-scan" type="button" data-fab aria-label="${escA(aria || label)}">${ctx.icon(g)}</button>`;
  };

  /* ---------- springs: response (s) + damping ratio, as Apple's; semi-implicit Euler in 4 ms substeps ---------- */
  class Spring {
    constructor(x, resp = 0.4, damp = 1) { this.x = x; this.v = 0; this.t = x; this.set(resp, damp); }
    set(resp, damp) { this.resp = resp; this.damp = damp; this.k = (2 * Math.PI / resp) ** 2; this.c = (4 * Math.PI * damp) / resp; return this; }
    step(dt) {
      const n = Math.max(1, Math.ceil(dt / 0.004)), h = dt / n;
      for (let i = 0; i < n; i++) { this.v += (-this.k * (this.x - this.t) - this.c * this.v) * h; this.x += this.v * h; }
    }
    rest(eps = 0.02) { return Math.abs(this.x - this.t) < eps && Math.abs(this.v) < eps * 20; }
    snap(x = this.t) { this.x = this.t = x; this.v = 0; }
  }

  /* ---------- tokens (DS v0.2.7), read once from tokens.css; the fallbacks are the same values ---------- */
  let K = null;
  function tokens() {
    if (K) return K;
    const cs = getComputedStyle(document.documentElement);
    const n = (name, fb) => { const v = parseFloat(cs.getPropertyValue(name)); return Number.isFinite(v) ? v : fb; };
    const spring = (name, r, d) => [n(`--plix-spring-${name}-response`, r * 1000) / 1000, n(`--plix-spring-${name}-damping`, d)];
    const L = '--plix-nav-lens-liquid-', S = '--plix-nav-capsule-scan-liquid-';
    K = {
      lead: spring('nav-lens-lead', 0.30, 0.68), trail: spring('nav-lens-trail', 0.40, 0.9),
      fall: spring('nav-scan-fall', 0.40, 1), rise: spring('nav-scan-rise', 0.50, 0.72),
      squash: spring('nav-scan-squash', 0.32, 0.42), bob: spring('nav-bar-bob', 0.34, 0.45),
      stretch: n(L + 'stretch-max-ratio', 1.7), tail: n(L + 'tail-min-ratio', 0.72),
      hMin: n(L + 'height-min-ratio', 0.86), hMax: n(L + 'height-max-ratio', 1.05), hExp: n(L + 'height-exponent', -0.3), give: n(L + 'edge-give', 3),
      gone: n(S + 'gone-y', -60), out: n(S + 'follow-out-duration', 60) / 1000, back: n(S + 'follow-back-duration', 90) / 1000,
      hold: n(S + 'neck-hold-duration', 40) / 1000, pinch: n(S + 'neck-pinch-duration', 240) / 1000,
      rip: n(S + 'ripple-duration', 520) / 1000, ripGap: n(S + 'ripple-stagger-duration', 80) / 1000,
      fade: n('--plix-motion-reduced-duration', 150) / 1000
    };
    return K;
  }
  const osReduce = matchMedia('(prefers-reduced-motion: reduce)');
  const reduced = () => osReduce.matches;
  const IN_PROTO = /[?&]proto=1/.test(location.search);

  /* ---------- state: one nav per document ---------- */
  const E = { cap: null };
  let G = null;   // geometry, measured
  const Z = {
    T: 0, active: 'library', dir: 1,
    eL: new Spring(0), eR: new Spring(1), y: new Spring(12), q: new Spring(0), bob: new Spring(0),
    want: false, pend: null, tEmerge: -9, attach: 0, rings: [], sop: 1, sTw: null, fade: null, ghost: null
  };

  function bind() {
    const cap = document.querySelector('.pn-cap');
    if (!cap || !cap.querySelector('.pn-lensset')) { if (E.cap && !E.cap.isConnected) unbind(); return false; }
    if (E.cap === cap) { findScan(); return true; }
    unbind();
    E.cap = cap; E.root = cap.closest('.pn') || cap; E.row = cap.closest('.pn-row') || cap;
    E.set = cap.querySelector('.pn-lensset'); E.glow = cap.querySelector('.pn-glow'); E.rim = cap.querySelector('.pn-lens'); E.fill = cap.querySelector('.pn-lensfill');
    E.rip = cap.querySelector('.pn-rip'); E.neck = cap.querySelector('.pn-neck');
    E.tabs = [...cap.querySelectorAll('.pn-tab')]; E.ov = [...cap.querySelectorAll('.pn-ovtab')];
    tokens();
    const s = Z;
    [s.q, s.bob].forEach((sp, i) => sp.set(...(i ? K.bob : K.squash)));
    Z.active = E.root.dataset.active || 'library';
    findScan(); measure(); snapAll();
    return true;
  }
  function unbind() {
    stop();
    if (Z.ghost) { Z.ghost.remove(); Z.ghost = null; } Z.fade = null;
    Z.rings.forEach((g) => g.el.remove()); Z.rings = [];
    if (E.ghostScan && E.ghostScan.isConnected) E.ghostScan.remove();
    Object.keys(E).forEach((k) => { E[k] = null; });
  }
  /* the Scan this nav moves: the page's own, or a quiet stand-in (aria-hidden, never tappable) on pages without one, so Scan can still fall
     out of and rise back into the bar on Leaderboard and Me and on pushed pages */
  function findScan() {
    const real = document.querySelector('.pn-scan:not(.pn-scan--ghost)');
    if (real) { if (E.ghostScan) { E.ghostScan.remove(); E.ghostScan = null; } E.scan = real; E.real = true; return; }
    if (!E.ghostScan || !E.ghostScan.isConnected) {
      const host = document.querySelector('.app-main') || (E.root && E.root.parentNode);
      if (!host) { E.scan = null; return; }
      const el = document.createElement('span');
      el.className = 'pn-scan pn-scan--ghost is-gone'; el.setAttribute('aria-hidden', 'true'); el.hidden = true;
      el.innerHTML = (window.PlixIcons && window.PlixIcons.scan) || '';
      host.appendChild(el); E.ghostScan = el;
    }
    E.scan = E.ghostScan; E.real = false;
  }
  function measure() {
    if (!E.cap) return;
    const cs = getComputedStyle(E.cap), IN = parseFloat(cs.paddingLeft) || 6;
    const W = E.cap.clientWidth, H = E.cap.clientHeight, TW = W - 2 * IN, TH = H - 2 * IN;
    const S = (E.scan && E.scan.offsetWidth) || parseFloat(cs.getPropertyValue('--pn-scan')) || 56;
    G = { W, H, IN, TW, TH, SW: TW / 4, LH: TH, CY: H / 2, S, LIFT: parseFloat(cs.getPropertyValue('--pn-lift')) || 12, RAD: H / 2 };
  }
  const snack = () => document.body.classList.contains('has-snack');
  const restWant = (key = Z.active) => !!(E.real && SCAN_TABS.has(key) && !snack());

  /* ---------- selection ---------- */
  function mark(key) {
    const i = IDX[key];
    E.tabs.forEach((b) => { const on = b.dataset.nav === key; b.setAttribute('aria-selected', on); b.tabIndex = on ? 0 : -1; });
    E.cap.style.setProperty('--i', i);
    E.root.dataset.active = key;
  }
  function go(key) {
    if (IDX[key] === undefined || !bind()) return;
    const prev = Z.active;
    mark(key); Z.active = key;
    if (prev !== key) retargetLens(IDX[key], IDX[prev]);
    const want = SCAN_TABS.has(key) && !snack();
    setScan(want, want ? K.back : K.out);
    render();   // in the same frame as --i changes, so nav.css's rest pose for the new tab never shows first
    kick();
  }
  function retargetLens(i, was) {
    const { SW } = G, l = i * SW;
    if (reduced()) { crossfadeLens(was); Z.eL.snap(l); Z.eR.snap(l + SW); return; }
    const dir = Math.sign(l + SW / 2 - (Z.eL.x + Z.eR.x) / 2) || 1;
    (dir > 0 ? Z.eR : Z.eL).set(...K.lead); (dir > 0 ? Z.eL : Z.eR).set(...K.trail);
    Z.dir = dir; Z.eL.t = l; Z.eR.t = l + SW;
  }
  function crossfadeLens(was) {
    if (Z.ghost) Z.ghost.remove();
    Z.ghost = E.set.cloneNode(true); Z.ghost.classList.add('is-ghost');
    if (was !== undefined) Z.ghost.style.setProperty('--i', was);   // the old lens stays where it was while it fades
    E.set.after(Z.ghost);
    Z.fade = { t0: Z.T };
  }

  /* ---------- Scan: the lens leads, Scan follows ---------- */
  function setScan(want, delay = 0) {
    if (!E.scan) return;
    if (want === Z.want && !Z.pend) return;
    Z.want = want;
    scanA11y(want);
    Z.pend = { want, at: Z.T + (reduced() ? 0 : delay) };
    render();   // same frame as the class change, so a returning Scan never shows a frame at rest before it rises
    kick();
  }
  function scanA11y(want) {
    const s = E.scan; if (!s) return;
    s.classList.toggle('is-gone', !want);
    if (!E.real) return;
    s.tabIndex = want ? 0 : -1;
    if (want) s.removeAttribute('aria-hidden'); else s.setAttribute('aria-hidden', 'true');
  }
  function applyScan(want) {
    if (reduced()) { Z.y.snap(G.LIFT); Z.q.snap(0); Z.sTw = { from: Z.sop, to: want ? 1 : 0, t0: Z.T }; return; }
    Z.sop = 1; Z.sTw = null;
    if (want) Z.y.set(...K.rise).t = G.LIFT; else Z.y.set(...K.fall).t = K.gone;
  }

  /* ---------- the clock ---------- */
  function step(dt) {
    Z.T += dt;
    if (Z.pend && Z.T >= Z.pend.at) { const p = Z.pend; Z.pend = null; applyScan(p.want); }
    [Z.eL, Z.eR, Z.q, Z.bob].forEach((s) => s.step(dt));
    /* surface tension: never past 1.7 slots; beyond that the trailing edge is pulled along at the leading edge's speed */
    const over = Z.eR.x - Z.eL.x - G.SW * K.stretch;
    if (over > 0) { const [lead, trail] = Z.dir > 0 ? [Z.eR, Z.eL] : [Z.eL, Z.eR]; trail.x += over * (Z.dir > 0 ? 1 : -1); trail.v = lead.v; }
    const y0 = Z.y.x; Z.y.step(dt); const y1 = Z.y.x;
    if (Z.sTw) { const p = clamp((Z.T - Z.sTw.t0) / K.fade, 0, 1); Z.sop = Z.sTw.from + (Z.sTw.to - Z.sTw.from) * p; if (p >= 1) Z.sTw = null; }
    if (reduced()) return;
    const cx = G.W - G.S / 2;
    if (y0 >= 0 && y1 < 0 && Z.y.v < 0) {            // contact on the way down: squash, two rings, the bar bobs
      const vv = Math.abs(Z.y.v);
      Z.q.v += clamp(vv * 0.011, 1.2, 4.5); Z.bob.v += clamp(vv * 0.12, 20, 46);
      ring(cx, 1.7, 1); ring(cx, 1.1, 0.7, K.ripGap);
    }
    if (y0 < 0 && y1 >= 0 && Z.y.v > 0) { Z.tEmerge = Z.T; ring(cx, 0.9, 0.5); }   // it surfaces on the way back: the neck starts
    const prev = Z.attach, age = Z.T - Z.tEmerge;
    Z.attach = Z.want && age < K.pinch + 0.16 ? clamp(1 - (age - K.hold) / (K.pinch - K.hold), 0, 1) : 0;
    if (prev > 0 && Z.attach === 0 && Z.want) { Z.q.v -= 2.2; Z.bob.v -= 14; }   // it lets go: a little stretch, the bar springs back
  }
  function ring(x, grow, a, delay = 0) {
    if (!E.rip) return;
    const el = document.createElement('span');
    el.className = 'pn-ring';
    E.rip.appendChild(el);
    Z.rings.push({ el, x, t0: Z.T + delay, grow, a });
  }
  const lensRest = () => Z.eL.rest(0.05) && Z.eR.rest(0.05);
  const scanRest = () => Z.y.rest() && Z.q.rest(0.002) && Z.bob.rest(0.01) && !Z.sTw && !Z.pend && Z.attach === 0;
  const settled = () => lensRest() && scanRest() && !Z.rings.length && !Z.fade;
  /* "done enough" for a page swap in the standalone screens: nothing left that moves more than a third of a dp */
  const quiet = () => Z.eL.rest(0.3) && Z.eR.rest(0.3) && Z.y.rest(0.3) && Z.q.rest(0.005) && Z.bob.rest(0.15) && !Z.pend && !Z.sTw && !Z.fade && Z.attach === 0;

  let raf = 0, last = 0, waiters = [];
  function frame(now) {
    const dt = Math.min(0.064, Math.max(0, (now - last) / 1000)); last = now;
    if (!E.cap || !E.cap.isConnected) { raf = 0; flush(true); return; }
    step(dt); render();
    if (quiet()) flush(true);
    if (settled()) { raf = 0; land(); } else raf = requestAnimationFrame(frame);
  }
  function kick() { if (raf || !E.cap) return; last = performance.now(); raf = requestAnimationFrame(frame); }
  function stop() { if (raf) cancelAnimationFrame(raf); raf = 0; flush(true); }
  function flush(ok) { const w = waiters; waiters = []; w.forEach((f) => f(ok)); }
  function whenSettled(max = 700) {
    if (!bind() || !raf) return Promise.resolve(true);
    return new Promise((res) => { const t = setTimeout(() => res(false), max); waiters.push((ok) => { clearTimeout(t); res(ok); }); });
  }
  /* settled: snap off the last hundredths and hand the rest pose back to nav.css (so a resize or the narrow-phone rule just works) */
  function land() {
    Z.eL.snap(); Z.eR.snap(); Z.y.snap(); Z.q.snap(0); Z.bob.snap(0);
    render();
    flush(true);
  }
  function snapAll() {
    if (!E.cap) return;
    stop();
    const i = IDX[Z.active] ?? 0;
    measure();
    Z.eL.snap(i * G.SW); Z.eR.snap((i + 1) * G.SW);
    Z.want = restWant(); scanA11y(Z.want);
    Z.pend = null; Z.sTw = null; Z.sop = Z.want ? 1 : 0; Z.attach = 0; Z.tEmerge = -9;
    Z.y.snap(Z.want ? G.LIFT : K.gone); Z.q.snap(0); Z.bob.snap(0);
    Z.rings.forEach((g) => g.el.remove()); Z.rings = [];
    if (Z.ghost) { Z.ghost.remove(); Z.ghost = null; } Z.fade = null;
    render();
  }

  /* ---------- the frame ---------- */
  const px = (n) => `${Math.round(n * 100) / 100}px`;
  const rubber = (x, lo, hi, max) => (x < lo ? lo - max * (1 - Math.exp(-(lo - x) / max)) : x > hi ? hi + max * (1 - Math.exp(-(x - hi) / max)) : x);
  let lastMask = null, lastNeck = null;
  function render() {
    if (!E.cap || !G) return;
    renderLens(); renderScan(); renderRings();
    E.row.style.transform = Math.abs(Z.bob.x) < 0.01 ? '' : `translateY(${px(Z.bob.x)})`;
    if (Z.fade) {
      const p = clamp((Z.T - Z.fade.t0) / K.fade, 0, 1);
      E.set.style.opacity = p < 1 ? p.toFixed(3) : '';
      if (Z.ghost) Z.ghost.style.opacity = (1 - p).toFixed(3);
      if (p >= 1) { Z.fade = null; if (Z.ghost) { Z.ghost.remove(); Z.ghost = null; } }
    }
  }
  function renderLens() {
    const { W, H, IN, TW, SW, LH, CY } = G, i = IDX[Z.active] ?? 0;
    const atRest = lensRest() && Math.abs(Z.eL.x - i * SW) < 0.05;
    if (atRest) {   // nav.css draws the rest pose from --i
      if (E.rim.style.clipPath) { E.rim.style.clipPath = ''; E.fill.style.clipPath = ''; E.glow.style.transform = ''; }
      return;
    }
    let l = Z.eL.x, r = Z.eR.x;
    const h = LH * clamp(Math.max(1, r - l) / SW, 0.01, 9) ** K.hExp;
    const hh = clamp(h, LH * K.hMin, LH * K.hMax);
    l = rubber(l, 0, TW, K.give); r = rubber(r, 0, TW, K.give);
    const w = r - l, t = CY - hh / 2, b = CY + hh / 2, L = IN + l, R = IN + r;
    if (w > SW + 1) {
      /* a droplet, not a long pill: the head keeps the full radius, the tail thins as it stretches (to 72 % at the 1.7-slot cap) */
      const taper = 1 - (1 - K.tail) * clamp((w - SW) / ((K.stretch - 1) * SW), 0, 1);
      E.rim.style.clipPath = drop(L, R, hh / 2, taper, Z.dir, 0, CY, W);
      E.fill.style.clipPath = drop(L, R, hh / 2, taper, Z.dir, 1, CY, W);
    } else {
      E.rim.style.clipPath = `inset(${px(t)} ${px(W - R)} ${px(H - b)} ${px(L)} round ${px(hh / 2)})`;
      E.fill.style.clipPath = `inset(${px(t + 1)} ${px(W - R + 1)} ${px(H - b + 1)} ${px(L + 1)} round ${px(hh / 2 - 1)})`;
    }
    E.glow.style.transform = `translate(${px(l)}, ${px(t - IN)}) scale(${(w / SW).toFixed(4)}, ${(hh / LH).toFixed(4)})`;
  }
  /* the hull of two circles on the lens's centre line: the head (radius R) on the leading side, the tail (R x taper) behind, joined by their
     outer tangents. ins insets it (the fill sits 1 dp inside the rim) */
  function drop(l, r, R, taper, dir, ins, cy, W) {
    const Rh = R - ins, Rt = R * taper - ins;
    const xh = dir > 0 ? r - R : l + R, xt = dir > 0 ? l + R * taper : r - R * taper, d = Math.abs(xh - xt);
    if (d < 0.5) return `inset(${px(cy - Rh)} ${px(W - r + ins)} ${px(cy - Rh)} ${px(l + ins)} round ${px(Rh)})`;
    const nx = -(Rh - Rt) / d * Math.sign(xh - xt), ny = -Math.sqrt(Math.max(0, 1 - nx * nx)), g = (n) => n.toFixed(2);
    const ht = [xh + Rh * nx, cy + Rh * ny], hb = [xh + Rh * nx, cy - Rh * ny], tt = [xt + Rt * nx, cy + Rt * ny], tb = [xt + Rt * nx, cy - Rt * ny];
    const sw = dir > 0 ? 1 : 0;
    return `path("M${g(tt[0])} ${g(tt[1])}L${g(ht[0])} ${g(ht[1])}A${g(Rh)} ${g(Rh)} 0 1 ${sw} ${g(hb[0])} ${g(hb[1])}L${g(tb[0])} ${g(tb[1])}A${g(Rt)} ${g(Rt)} 0 0 ${sw} ${g(tt[0])} ${g(tt[1])}Z")`;
  }
  function renderScan() {
    const s = E.scan; if (!s || !s.isConnected) return;
    const { S, LIFT, RAD } = G, y = Z.y.x, rm = reduced();
    const gone = rm ? Z.sop < 0.005 && !Z.want : !Z.want && y <= K.gone + 0.5;
    const rest = Z.want && Math.abs(y - LIFT) < 0.01 && Math.abs(Z.q.x) < 0.002 && Math.abs(Z.bob.x) < 0.01 && Z.sop >= 0.999 && !Z.pend;
    if (gone || rest) {   // at rest or gone, nav.css owns it (.is-gone hides it)
      if (s.style.transform || s.style.opacity || s.style.visibility) { s.style.transform = ''; s.style.opacity = ''; s.style.visibility = ''; }
      setMask(s, '');
      if (!E.real) s.hidden = true;
      renderNeck('');
      return;
    }
    if (!E.real) s.hidden = false;
    let sx = 1, sy = 1;
    if (!rm) {
      const fly = y > 0 ? clamp(Math.abs(Z.y.v) / 2400, 0, 0.12) : 0;   // a little stretch along the fall
      sx = 1 + Z.q.x - fly * 0.7; sy = 1 - 0.9 * Z.q.x + fly;
    }
    s.style.visibility = 'visible';
    s.style.opacity = Z.sop >= 0.999 ? '' : Z.sop.toFixed(3);
    s.style.transform = `translateY(${px(LIFT - y + Z.bob.x)}) scale(${sx.toFixed(4)}, ${sy.toFixed(4)})`;
    /* while it touches the bar, everything inside the capsule is masked off, in Scan's own (pre-transform) coordinates: one layer for all
       above the capsule's top edge, one for what lies outside its rounded right end. A mask, because Chrome lets a backdrop blur leak past a
       polygon or path clip-path but not past a mask */
    let mask = '';
    if (y < 1 && !rm) {
      const f = (n) => `${n.toFixed(2)}px`, top = S + y / sy, ax = S / 2 + (S / 2 - RAD) / sx, ay = S + (y + RAD) / sy;
      const rx = RAD / sx, ry = RAD / sy, tw = Math.max(0, S - ax), soft = (0.7 / Math.min(rx, ry)) * 100;
      mask = `linear-gradient(180deg, var(--plix-scrim) ${f(top - 0.5)}, transparent ${f(top + 0.5)}) 0 0 / 100% 100% no-repeat, ` +   // only the alpha counts
        `radial-gradient(${f(rx)} ${f(ry)} at 0 ${f(ay)}, transparent ${(100 - soft).toFixed(2)}%, var(--plix-scrim) 100%) ${f(ax)} 0 / ${f(tw)} 100% no-repeat`;
    }
    setMask(s, mask);
    /* the neck: an hourglass of glass from the surface to Scan's bottom, only on the way back, pinching as attach runs out */
    let neck = '';
    if (!rm && Z.want && Z.attach > 0 && y > -1) {
      const top = 40 - y + 3, bot = 41, mid = (top + bot) / 2, a = Z.attach, c = 36;
      const wt = 26 * sx, ww = Math.max(0, 18 * a - 3), wb = 24 + 30 * a, k = Math.max(1, (bot - top) * 0.35);
      neck = `path("M${c - wt / 2} ${top}C${c - wt / 2} ${top + k} ${c - ww / 2} ${mid - k} ${c - ww / 2} ${mid}C${c - ww / 2} ${mid + k} ${c - wb / 2} ${bot - k} ${c - wb / 2} ${bot}` +
        `H${c + wb / 2}C${c + wb / 2} ${bot - k} ${c + ww / 2} ${mid + k} ${c + ww / 2} ${mid}C${c + ww / 2} ${mid - k} ${c + wt / 2} ${top + k} ${c + wt / 2} ${top}Z")`.replace(/(\d+\.\d{2})\d+/g, '$1');
    }
    renderNeck(neck);
  }
  function setMask(s, mask) {
    if (mask === lastMask && s === E.lastMaskEl) return;
    s.style.webkitMask = mask; s.style.mask = mask; lastMask = mask; E.lastMaskEl = s;
  }
  function renderNeck(neck) {
    if (!E.neck || neck === lastNeck) return;
    lastNeck = neck;
    E.neck.hidden = !neck;
    if (neck) { E.neck.firstChild.style.clipPath = neck; E.neck.style.transform = `translate(${px(G.W - G.S / 2 - 36)}, -40px)`; }
  }
  function renderRings() {
    Z.rings = Z.rings.filter((g) => {
      const p = (Z.T - g.t0) / (K.rip - K.ripGap);
      if (p >= 1) { g.el.remove(); return false; }
      if (p < 0) return true;
      const e = 1 - (1 - p) ** 3, s = 0.25 + e * g.grow;
      g.el.style.transform = `translate(${px(g.x - 40)}, -8px) scale(${s.toFixed(3)}, ${(s * 0.8).toFixed(3)})`;
      g.el.style.opacity = ((1 - p) ** 2 * g.a).toFixed(3);
      return true;
    });
  }

  /* ---------- hand-off between pages (the prototype's frames; the standalone screens across a page load) ---------- */
  function snapshot() {
    if (!bind() || !G) return null;
    const u = G.SW, sp = (s, k = 1) => [s.x / k, s.v / k, s.t / k, s.resp, s.damp];
    return { v: 1, active: Z.active, dir: Z.dir, eL: sp(Z.eL, u), eR: sp(Z.eR, u), y: sp(Z.y), q: [Z.q.x, Z.q.v], bob: [Z.bob.x, Z.bob.v],
      want: Z.want, pend: Z.pend ? { want: Z.pend.want, in: Math.max(0, Z.pend.at - Z.T) } : null,
      emerge: Math.min(9, Z.T - Z.tEmerge), sop: Z.sop, rings: Z.rings.map((g) => ({ age: Z.T - g.t0, grow: g.grow, a: g.a })), moving: !!raf };
  }
  function adopt(s) {
    if (!s || s.v !== 1 || !bind()) return false;
    if (IDX[s.active] === undefined) return false;
    mark(s.active); Z.active = s.active;
    if (reduced()) { snapAll(); return true; }
    stop(); measure();
    const u = G.SW, put = (sp, a, k = 1) => { sp.set(a[3], a[4]); sp.x = a[0] * k; sp.v = a[1] * k; sp.t = a[2] * k; };
    put(Z.eL, s.eL, u); put(Z.eR, s.eR, u); put(Z.y, s.y);
    Z.q.x = s.q[0]; Z.q.v = s.q[1]; Z.bob.x = s.bob[0]; Z.bob.v = s.bob[1];
    Z.dir = s.dir; Z.want = s.want; scanA11y(Z.want);
    Z.pend = s.pend ? { want: s.pend.want, at: Z.T + s.pend.in } : null;
    Z.tEmerge = Z.T - s.emerge; Z.attach = 0; Z.sop = s.sop; Z.sTw = null;
    Z.rings.forEach((g) => g.el.remove()); Z.rings = [];
    s.rings.forEach((g) => ring(G.W - G.S / 2, g.grow, g.a, -g.age));
    Z.attach = Z.want && s.emerge < K.pinch + 0.16 ? clamp(1 - (s.emerge - K.hold) / (K.pinch - K.hold), 0, 1) : 0;
    render(); kick();
    /* this page may not be able to show what the last one wanted (a tab's top page without a Scan): it says what it shows */
    const rw = restWant();
    if (rw !== Z.want && (!rw || E.real)) setScan(rw, Z.pend ? Math.max(0, Z.pend.at - Z.T) : 0);
    return true;
  }
  function reset(key) {
    if (!bind()) return;
    if (key && IDX[key] !== undefined) { mark(key); Z.active = key; }
    snapAll();
  }
  /* standalone screens: a tab tap loads another page, so the state rides along in sessionStorage (never in the prototype) */
  const SK = 'plix-nav-motion';
  addEventListener('pagehide', () => {
    if (IN_PROTO || !raf) return;
    try { const s = snapshot(); if (s) sessionStorage.setItem(SK, JSON.stringify(Object.assign(s, { at: Date.now() }))); } catch (e) { /* storage off */ }
  });
  function boot() {
    if (!bind()) return;
    let snk = snack();   // PRD 7: Scan leaves while a snackbar shows, and comes back after
    new MutationObserver(() => { if (snack() === snk || !bind()) return; snk = snack(); const w = restWant(); if (w !== Z.want) setScan(w, 0); }).observe(document.body, { attributes: true, attributeFilter: ['class'] });
    if (IN_PROTO) return;
    try {
      const raw = sessionStorage.getItem(SK); sessionStorage.removeItem(SK);
      const s = raw && JSON.parse(raw);
      if (s && Date.now() - s.at < 1500 && s.active === Z.active) adopt(s);
    } catch (e) { /* nothing to carry */ }
  }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', () => requestAnimationFrame(boot)); else requestAnimationFrame(boot);
  addEventListener('resize', () => { if (!E.cap) return; measure(); if (!raf) snapAll(); else render(); });
  osReduce.addEventListener?.('change', () => { if (E.cap) snapAll(); });

  /* ---------- input, wired once for whatever bar is on the page ---------- */
  let tipT = 0, hideT = 0, longPress = false;
  const hideTips = () => document.querySelectorAll('.pn-tab.is-tip').forEach((x) => x.classList.remove('is-tip'));
  const tabOf = (e) => e.target.closest && e.target.closest('.pn-tab');
  const ovOf = (b) => b.closest('.pn-cap')?.querySelector(`.pn-ovtab[data-ov="${b.dataset.nav}"]`);
  document.addEventListener('pointerdown', (e) => {
    const b = tabOf(e); if (!b) return;
    b.classList.add('is-pressed'); ovOf(b)?.classList.add('is-pressed'); clearTimeout(tipT); clearTimeout(hideT); longPress = false;
    tipT = setTimeout(() => { hideTips(); b.classList.add('is-tip'); longPress = true; }, 500);
  });
  ['pointerup', 'pointercancel', 'pointerout'].forEach((ev) => document.addEventListener(ev, (e) => {
    const b = tabOf(e); if (!b) return;
    b.classList.remove('is-pressed'); ovOf(b)?.classList.remove('is-pressed'); clearTimeout(tipT); clearTimeout(hideT); hideT = setTimeout(hideTips, 1500);
  }));
  document.addEventListener('contextmenu', (e) => { if (tabOf(e)) e.preventDefault(); });
  /* capture: runs before app.js's per-tab routing (and the prototype's), so a long-press never switches, and a tap moves the lens first */
  document.addEventListener('click', (e) => {
    const b = tabOf(e); if (!b) return;
    if (longPress) { longPress = false; e.stopPropagation(); e.preventDefault(); return; }
    go(b.dataset.nav);
  }, true);
  document.addEventListener('keydown', (e) => {
    const b = tabOf(e); if (!b) return;
    const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
    if (!d) return;
    e.preventDefault();
    const n = TABS[(IDX[b.dataset.nav] + d + TABS.length) % TABS.length].k;
    go(n); b.closest('.pn-cap').querySelector(`[data-nav="${n}"]`).focus();
  });
  /* Scan lights from under the finger (the glass recipe's press glow) */
  document.addEventListener('pointerdown', (e) => {
    const s = e.target.closest && e.target.closest('.pn-scan'); if (!s) return;
    const r = s.getBoundingClientRect();
    s.style.setProperty('--pn-press-x', `${Math.round(((e.clientX - r.left) / r.width) * 100)}%`); s.style.setProperty('--pn-press-y', `${Math.round(((e.clientY - r.top) / r.height) * 100)}%`);
    s.classList.add('is-pressed');
  });
  ['pointerup', 'pointercancel', 'pointerout'].forEach((ev) => document.addEventListener(ev, (e) => { const s = e.target.closest && e.target.closest('.pn-scan'); if (s) s.classList.remove('is-pressed'); }));

  window.PlixNav = {
    bottom, fab, go, snapshot, adopt, reset, whenSettled, unbind,
    setScan: (want) => { if (bind()) setScan(!!want, 0); },
    __debug: { Z, get G() { return G; }, settled, quiet }
  };
})();

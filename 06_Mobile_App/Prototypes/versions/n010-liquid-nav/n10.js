/* n010 · Liquid nav. n009 S1's glass nav over the real tab-root screens, with four motions for the lens and for Scan's hide and return:
   Today (n009's rigid 200 ms slide and 150 ms fade), L1 droplet stretch, L2 gooey merge, L3 water lens. Preview only.
   One clock drives everything (rAF, ×4 in slow motion, or stepped by hand with ?clock=manual for frame capture). Every moving value is a spring
   (or, for Today, a tween that restarts from the current value), so any tap mid-flight just retargets: velocity carries, nothing restarts. */
(function () {
  'use strict';
  const I = window.PlixIcons;
  const $ = (s, r = document) => r.querySelector(s);
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;');
  const clamp = (x, a, b) => Math.min(b, Math.max(a, x));

  /* ---------- geometry (n009 S1 at Pro, 402 x 874) ---------- */
  const W = 402, H = 874, M = 16, CH = 68, IN = 6, GEST = 16, ABOVE = 12, SCAN = 56, LIFT = 12, BAR = 92;
  const CAP_L = M, CAP_W = W - 2 * M, CAP_TOP = H - GEST - ABOVE - CH, CAP_R = CAP_L + CAP_W, RAD = CH / 2;
  const SW = (CAP_W - 2 * IN) / 4, LH = CH - 2 * IN, CY = CH / 2;   // 89.5 x 56 slots; the lens is a concentric pill (34 - 6 = 28)
  const SCAN_X = CAP_R - SCAN, SCAN_CX = SCAN_X + SCAN / 2;          // Scan's right edge on the capsule's; 12 above it
  const PAD = H - (CAP_TOP - LIFT - SCAN) + 24;                      // lists end 24 above Scan
  const slotL = (i) => IN + i * SW, slotC = (i) => IN + (i + 0.5) * SW;

  const TABS = [
    { k: 'library', label: 'Library', off: 'navLibrary', on: 'navLibraryOn', url: 'S10-library/a-pile.html', scan: true, badge: 2 },
    { k: 'explore', label: 'Explore', off: 'navExplore', on: 'navExploreOn', url: 'S30-explore/a-pile.html', scan: true },
    { k: 'rank', label: 'Leaderboard', off: 'navRank', on: 'navRankOn', url: 'S50-top-contributors/index.html', scan: false },
    { k: 'me', label: 'Me', url: 'S60-me/index.html', scan: false }
  ];
  const IDX = Object.fromEntries(TABS.map((t, i) => [t.k, i]));
  const ME = { h: '@ifeoma', t: 'apricot', e: '🦒' };
  const tabName = (t) => t.label + (t.badge ? `, ${t.badge} new` : '') + (t.k === 'me' ? `, ${ME.h}` : '');

  const VERSIONS = {
    T: { name: 'Today', title: 'Today · rigid slide',
      line: 'n009 S1 as approved: the lens slides to the new tab in 200 ms on the standard curve, and Scan fades and shrinks to 0.9 in 150 ms (back in 200 ms). Here for comparison.',
      flutter: '<code>AnimatedPositioned</code> (200 ms, <code>PlixMotion.stateChange</code>) and <code>AnimatedOpacity</code> + <code>AnimatedScale</code> on <code>PlixScanButton</code>.' },
    L1: { name: 'L1', title: 'L1 · Droplet stretch',
      line: 'The lens is two springs, one per edge. The edge on the side you tapped leads (response 0.30 s, damping 0.68) and the other catches up (0.40, 0.9), so the droplet stretches toward the tab with a fat head and a thinning tail (never past 1.7 slots), overshoots by a few dp and settles a touch taller. Scan falls into the bar: it squashes on contact, sinks through the surface, sends a ripple through the glass and bobs the bar 2 dp. It comes back as a bulge that rises out of the bar, pulls a neck, snaps free and wobbles round.',
      flutter: 'Two <code>SpringSimulation</code>s (leading and trailing edge) feeding a lens <code>RRect</code> in a <code>CustomPainter</code>, with the white row in a <code>ClipRRect</code> on the same rect. Scan: one height spring, a squash spring kicked on contact, the neck a <code>Path</code> in the painter and the ripple a 520 ms <code>AnimationController</code>.' },
    L2: { name: 'L2', title: 'L2 · Gooey merge',
      line: 'Metaballs. The crisp lens moves on one spring (0.38, 0.8) while a liquid tail follows on a slower one (0.6, 1.0), joined by a bridge that thins as it stretches and snaps on a long jump; then the tail drains back into the lens. Scan melts: as it nears the bar the glass reaches up to meet it, and it drains into the capsule. On the way back the bar swells, Scan rises out of it on a strand that thins and lets go.',
      flutter: 'A <code>FragmentShader</code> metaball (a smooth-min of two capsule SDFs plus Scan\'s circle), or without shaders a <code>saveLayer</code> with <code>MaskFilter.blur</code> and a threshold <code>ColorFilter.matrix</code>. Two <code>SpringSimulation</code>s for lens and tail. No shader support: fall back to L1.' },
    L3: { name: 'L3', title: 'L3 · Water lens',
      line: 'The lens is a drop of water. It travels on one spring (0.42, 0.78) and lifts while it moves: it swells up to 7 % and magnifies the glyphs under it up to 1.2×, so the icons it passes bulge, then it lands crisp. Scan sinks through the glass surface: above it, Scan stays sharp; below it, Scan is seen through the capsule, refracted (shifted up a quarter of its depth, 6 % wider) and blurred more the deeper it goes, then it dissolves. It comes back up through the same surface.',
      flutter: 'One <code>SpringSimulation</code> whose velocity drives <code>Transform.scale</code> on the lens and on the white row inside its <code>ClipRRect</code>. Scan as two layers: a <code>ClipPath</code> above the bar, and under it <code>ImageFiltered(ImageFilter.blur)</code> + <code>Transform</code> clipped to the capsule.' }
  };
  const ORDER = ['T', 'L1', 'L2', 'L3'];

  /* ---------- springs: response (s) and damping ratio, as Apple's; semi-implicit Euler at 250 Hz ---------- */
  class Spring {
    constructor(x, resp = 0.4, damp = 1) { this.x = x; this.v = 0; this.t = x; this.set(resp, damp); }
    set(resp, damp) { this.k = (2 * Math.PI / resp) ** 2; this.c = (4 * Math.PI * damp) / resp; return this; }
    step(dt) {
      const n = Math.max(1, Math.ceil(dt / 0.004)), h = dt / n;
      for (let i = 0; i < n; i++) { this.v += (-this.k * (this.x - this.t) - this.c * this.v) * h; this.x += this.v * h; }
    }
    rest(eps = 0.02) { return Math.abs(this.x - this.t) < eps && Math.abs(this.v) < eps * 20; }
    snap(x = this.t) { this.x = this.t = x; this.v = 0; }
  }
  /* the DS state-change curve, cubic-bezier(0.2, 0, 0, 1), for Today */
  const bez = (p1x, p1y, p2x, p2y) => (x) => {
    let t = x;
    for (let i = 0; i < 8; i++) {
      const cx = 3 * p1x * t * (1 - t) ** 2 + 3 * p2x * t * t * (1 - t) + t ** 3 - x;
      const d = 3 * p1x * (1 - t) ** 2 + 6 * (p2x - p1x) * t * (1 - t) + 3 * (1 - p2x) * t * t;
      if (Math.abs(cx) < 1e-5 || !d) break;
      t = clamp(t - cx / d, 0, 1);
    }
    return 3 * p1y * t * (1 - t) ** 2 + 3 * p2y * t * t * (1 - t) + t ** 3;
  };
  const stdEase = bez(0.2, 0, 0, 1), outEase = bez(0.23, 1, 0.32, 1);

  /* ---------- state ---------- */
  const S = { v: 'L1', theme: 'light', slow: false, rm: false, goo: true, active: 'library' };
  try { const s = JSON.parse(localStorage.getItem('n010') || '{}'); ['v', 'theme', 'slow', 'rm', 'goo'].forEach((k) => { if (k in s) S[k] = s[k]; }); } catch (e) { /* private mode */ }
  const save = () => { try { localStorage.setItem('n010', JSON.stringify({ v: S.v, theme: S.theme, slow: S.slow, rm: S.rm, goo: S.goo })); } catch (e) { /* ignore */ } };
  if (!ORDER.includes(S.v)) S.v = 'L1';
  const osReduce = matchMedia('(prefers-reduced-motion: reduce)');
  const reduced = () => osReduce.matches || S.rm;
  /* the goo is an SVG filter on inline SVG shapes; if the filter primitives are missing, or Increase Contrast / Reduce Transparency is on, L2 plays L1 */
  const gooOK = () => typeof window.SVGFEColorMatrixElement !== 'undefined' && typeof window.SVGFEGaussianBlurElement !== 'undefined'
    && !matchMedia('(prefers-contrast: more)').matches && !matchMedia('(prefers-reduced-transparency: reduce)').matches;
  const mode = () => (reduced() ? 'R' : S.v === 'L2' && !(S.goo && gooOK()) ? 'L1' : S.v);

  /* ---------- the nav DOM ---------- */
  const nav = $('#nav');
  const glyph = (t, on) => (t.k === 'me' ? `<span class="l-me" data-tag="${ME.t}">${ME.e}</span>` : (I[on ? t.on : t.off] || ''));
  const tabHTML = (t, i, on) => {
    const pos = `style="left:${slotL(i)}px;top:${IN}px;width:${SW}px;height:${LH}px"`;
    const inner = `<span class="l-ico" aria-hidden="true">${glyph(t, on)}</span><span class="l-lbl" aria-hidden="true">${t.label}</span>` +
      (t.badge ? `<span class="px-badge" aria-hidden="true">${t.badge}</span>` : '');
    return on ? `<span class="l-tab l-tab--on" data-k="${t.k}" ${pos}>${inner}</span>`
      : `<button class="l-tab" type="button" role="tab" data-k="${t.k}" ${pos}>${inner}</button>`;
  };
  const capBox = `left:${CAP_L}px;top:${CAP_TOP}px;width:${CAP_W}px;height:${CH}px`;
  /* the static "outside the capsule" clip (screen minus the capsule's rounded rect), for the L2 Scan goo */
  const rrect = (x0, y0, x1, y1, rx, ry) => `M${x0 + rx} ${y0}H${x1 - rx}A${rx} ${ry} 0 0 1 ${x1} ${y0 + ry}V${y1 - ry}A${rx} ${ry} 0 0 1 ${x1 - rx} ${y1}` +
    `H${x0 + rx}A${rx} ${ry} 0 0 1 ${x0} ${y1 - ry}V${y0 + ry}A${rx} ${ry} 0 0 1 ${x0 + rx} ${y0}Z`;
  const outside = `path(evenodd, "M0 0H${W}V${H}H0Z ${rrect(CAP_L, CAP_TOP, CAP_R, CAP_TOP + CH, RAD, RAD)}")`;

  nav.innerHTML = `<div class="l-bar" id="bar">
    <span class="lg-capsule l-cap" aria-hidden="true" style="${capBox}"></span>
    <svg class="l-goo" aria-hidden="true" focusable="false" width="${CAP_W}" height="${CH}" viewBox="0 0 ${CAP_W} ${CH}" style="${capBox}" hidden>
      <g filter="url(#n10-goo)"><rect class="g-main"/><rect class="g-tail"/><rect class="g-bridge"/></g></svg>
    <div class="l-inner" aria-hidden="true" style="${capBox}"><span class="l-inner-disc"><span class="l-inner-glyph">${I.scan}</span></span></div>
    <div class="l-row" role="tablist" aria-label="Main" style="${capBox}">${TABS.map((t, i) => tabHTML(t, i, false)).join('')}</div>
    <div class="l-lens" aria-hidden="true" style="${capBox}"><span class="l-glow" style="width:${SW}px;height:${LH}px"></span><span class="l-rim"></span>
      <span class="l-fill"><span class="l-ovrow" style="position:absolute;inset:0">${TABS.map((t, i) => tabHTML(t, i, true)).join('')}</span></span></div>
    <div class="l-rip" aria-hidden="true" style="${capBox}"></div>
    <svg class="l-sgoo" aria-hidden="true" focusable="false" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" style="left:0;top:0" hidden>
      <g filter="url(#n10-goo-s)"><path d="${rrect(CAP_L + 2, CAP_TOP + 2, CAP_R - 2, CAP_TOP + CH - 2, RAD - 2, RAD - 2)}"/><circle class="g-disc"/><rect class="g-strand"/></g></svg>
    <span class="l-neckwrap" aria-hidden="true" style="visibility:hidden"><span class="l-neck" style="width:72px;height:48px"></span></span>
    <button class="l-scan" type="button" aria-label="Scan"><span class="l-scan-sh" aria-hidden="true"></span><span class="l-disc lg-button l-scan-face" aria-hidden="true"></span><span class="l-scan-in l-scan-face" aria-hidden="true">${I.scan}</span></button>
  </div>`;
  const E = {
    bar: $('#bar'), row: $('.l-row'), tabs: [...nav.querySelectorAll('.l-row .l-tab')], ovTabs: [...nav.querySelectorAll('.l-ovrow .l-tab')],
    lens: $('.l-lens'), glow: $('.l-glow'), rim: $('.l-rim'), fill: $('.l-fill'), ovrow: $('.l-ovrow'),
    goo: $('.l-goo'), gMain: $('.g-main'), gTail: $('.g-tail'), gBridge: $('.g-bridge'),
    sgoo: $('.l-sgoo'), gDisc: $('.g-disc'), gStrand: $('.g-strand'),
    rip: $('.l-rip'), neck: $('.l-neck'), neckWrap: $('.l-neckwrap'), inner: $('.l-inner-disc'),
    scan: $('.l-scan'), sh: $('.l-scan-sh'), disc: $('.l-disc'), glyph: $('.l-scan-in')
  };

  E.sgoo.style.clipPath = outside;   // set here: its path() quotes can't sit inside a style attribute

  /* ---------- the simulation ---------- */
  const GONE = { L1: -60, L2: -60, L3: -72 };
  const Z = {
    T: 0,                                         // sim clock (s)
    eL: new Spring(slotL(0)), eR: new Spring(slotL(0) + SW),   // L1 edges
    c: new Spring(slotC(0)), tail: new Spring(slotC(0)),        // L2 main + tail, L3 centre
    tw: null,                                     // Today lens tween
    y: new Spring(LIFT), q: new Spring(0, 0.32, 0.42), bob: new Spring(0, 0.34, 0.45),
    want: true, pend: null, tEmerge: -9, attach: 0, wasUnder: false, sTw: null, op: 1, sc: 1,
    rings: [], fade: null, ghost: null, dir: 1
  };

  function retargetLens(i, m) {
    const tc = slotC(i), l = slotL(i), cur = lensBox();
    if (m === 'R') { crossfadeLens(); snapLens(i); return; }
    if (m === 'T') { Z.tw = { from: (cur.l + cur.r) / 2, to: tc, t0: Z.T, dur: 0.2 }; return; }
    if (m === 'L1') {
      const dir = Math.sign(tc - (Z.eL.x + Z.eR.x) / 2) || 1;
      const lead = [0.30, 0.68], trail = [0.40, 0.9];
      (dir > 0 ? Z.eR : Z.eL).set(...lead); (dir > 0 ? Z.eL : Z.eR).set(...trail);
      Z.dir = dir; Z.eL.t = l; Z.eR.t = l + SW; return;
    }
    if (m === 'L2') { Z.c.set(0.38, 0.8).t = tc; Z.tail.set(0.6, 1).t = tc; return; }
    if (m === 'L3') { Z.c.set(0.42, 0.78).t = tc; }
  }
  /* keep every representation of the lens on the same spot, so a version switch or reduced motion never jumps */
  function snapLens(i) {
    const l = slotL(i), c = slotC(i);
    Z.eL.snap(l); Z.eR.snap(l + SW); Z.c.snap(c); Z.tail.snap(c); Z.tw = null;
  }
  function lensBox() {
    const m = mode();
    if (m === 'T' && Z.tw) { const p = clamp((Z.T - Z.tw.t0) / Z.tw.dur, 0, 1), c = Z.tw.from + (Z.tw.to - Z.tw.from) * stdEase(p); return { l: c - SW / 2, r: c + SW / 2 }; }
    if (m === 'L1') return { l: Z.eL.x, r: Z.eR.x };
    if (m === 'L2' || m === 'L3') return { l: Z.c.x - SW / 2, r: Z.c.x + SW / 2 };
    const c = slotC(IDX[S.active]); return { l: c - SW / 2, r: c + SW / 2 };
  }

  /* Scan: wanted on Library and Explore, and not while a toast shows (PRD §7). The lens leads; Scan follows 60 ms (out) / 90 ms (back) behind */
  function setScan(want, delay = 0) {
    if (want === Z.want && !Z.pend) return;
    Z.want = want;
    E.scan.tabIndex = want ? 0 : -1;
    if (want) E.scan.removeAttribute('aria-hidden'); else E.scan.setAttribute('aria-hidden', 'true');
    E.scan.style.pointerEvents = want ? '' : 'none';
    Z.pend = { want, at: Z.T + (reduced() ? 0 : delay) };
    kick();
  }
  function applyScan(want) {
    const m = mode();
    if (m === 'R') { Z.y.snap(LIFT); Z.q.snap(0); Z.sTw = { from: Z.op, to: want ? 1 : 0, t0: Z.T, dur: 0.15, sc: false }; return; }
    if (m === 'T') { Z.y.snap(LIFT); Z.sTw = { from: Z.op, to: want ? 1 : 0, t0: Z.T, dur: want ? 0.2 : 0.15, sc: true, sc0: Z.sc }; return; }
    Z.op = 1; Z.sTw = null; Z.sc = 1;
    if (want) Z.y.set(0.5, m === 'L2' ? 0.82 : m === 'L3' ? 0.8 : 0.72).t = LIFT;
    else Z.y.set(m === 'L3' ? 0.5 : m === 'L2' ? 0.48 : 0.4, 1).t = GONE[m];
  }

  /* ---------- the frame ---------- */
  const px = (n) => `${Math.round(n * 100) / 100}px`;
  const rubber = (x, lo, hi, max = 3) => (x < lo ? lo - max * (1 - Math.exp(-(lo - x) / max)) : x > hi ? hi + max * (1 - Math.exp(-(x - hi) / max)) : x);
  let lastNeck = '', lastClip = '';
  function render() {
    const m = mode();
    /* --- lens --- */
    let { l, r } = lensBox(), h = LH, mag = 1;
    if (m === 'L1') { h = LH * clamp(((r - l) / SW) ** -0.3, 0.86, 1.05); }
    if (m === 'L3') {
      const s = clamp(Math.abs(Z.c.v) / 900, 0, 1), w = SW * (1 + 0.07 * s); h = LH * (1 + 0.07 * s); mag = 1 + 0.2 * s;
      l = Z.c.x - w / 2; r = Z.c.x + w / 2;
    }
    l = rubber(l, IN, CAP_W - IN); r = rubber(r, IN, CAP_W - IN);
    const t = CY - h / 2, b = CY + h / 2, w = r - l;
    if (m === 'L1' && w > SW + 1) {
      /* a droplet, not a long pill: the head keeps the full radius, the tail thins as it stretches (down to 72 %) */
      const taper = 1 - 0.28 * clamp((w - SW) / (0.7 * SW), 0, 1);
      E.rim.style.clipPath = drop(l, r, h / 2, taper, Z.dir, 0);
      E.fill.style.clipPath = drop(l, r, h / 2, taper, Z.dir, 1);
    } else {
      E.rim.style.clipPath = `inset(${px(t)} ${px(CAP_W - r)} ${px(CH - b)} ${px(l)} round ${px(h / 2)})`;
      E.fill.style.clipPath = `inset(${px(t + 1)} ${px(CAP_W - r + 1)} ${px(CH - b + 1)} ${px(l + 1)} round ${px(h / 2 - 1)})`;
    }
    E.glow.style.transform = `translate(${px(l)}, ${px(t)}) scale(${(w / SW).toFixed(4)}, ${(h / LH).toFixed(4)})`;
    const cx = (l + r) / 2;
    E.ovrow.style.transform = mag === 1 ? '' : `matrix(${mag}, 0, 0, ${mag}, ${(cx * (1 - mag)).toFixed(2)}, ${(CY * (1 - mag)).toFixed(2)})`;
    /* L2 goo under the lens: the main blob (1 dp inside the crisp lens), a tail on a slower spring, and a bridge that thins with distance */
    const gooOn = m === 'L2' && (Math.abs(Z.c.x - Z.tail.x) > 0.6 || Math.abs(Z.tail.v) > 4);
    E.goo.toggleAttribute('hidden', !gooOn);
    if (gooOn) {
      const d = Math.abs(Z.c.x - Z.tail.x), tw = Math.max(22, SW * 0.6 - d * 0.1), th = Math.max(22, 40 - d * 0.07), bh = clamp(17 - d * 0.055, 0, 17);
      attrs(E.gMain, { x: l + 1, y: t + 1, width: w - 2, height: h - 2, rx: h / 2 - 1 });
      attrs(E.gTail, { x: Z.tail.x - tw / 2, y: CY - th / 2, width: tw, height: th, rx: th / 2 });
      attrs(E.gBridge, { x: Math.min(Z.tail.x, Z.c.x), y: CY - bh / 2, width: d, height: bh, rx: bh / 2 });
    }

    /* --- Scan --- */
    let y = Z.y.x, sx = 1, sy = 1;               // y: the gap between Scan's bottom and the capsule's top (12 at rest, negative = under the surface)
    const v = Z.y.v, under = y < 0;
    if (m === 'L1') {
      const fly = y > 0 ? clamp(Math.abs(v) / 2400, 0, 0.12) : 0;
      sx = 1 + Z.q.x - fly * 0.7; sy = 1 - 0.9 * Z.q.x + fly;
    }
    if (m === 'L2') { const sink = clamp(-y / 56, 0, 1); sx = sy = 1 - 0.12 * sink; }
    if (m === 'T' || m === 'R') { sx = sy = Z.sc; }
    const ty = CAP_TOP - y - SCAN;
    E.scan.style.transformOrigin = m === 'T' ? '50% 50%' : '50% 100%';
    E.scan.style.transform = `translate(${px(SCAN_X)}, ${px(ty)}) scale(${sx.toFixed(4)}, ${sy.toFixed(4)})`;
    const op = m === 'T' || m === 'R' ? Z.op : 1;
    const gone = (m === 'T' || m === 'R') ? op < 0.005 : (!Z.want && y <= GONE[m] + 0.5);
    E.scan.style.visibility = gone ? 'hidden' : '';
    E.disc.style.opacity = E.glyph.style.opacity = op === 1 ? '' : op.toFixed(3);
    E.sh.style.opacity = (op * clamp((y + 2) / 8, 0, 1)).toFixed(3);   // the shadow holds until the drop is about to touch
    /* the faces are masked to "outside the capsule" while they touch it, in their own pre-transform coordinates: one layer for everything above
       the capsule's top edge, one for what lies outside its rounded right end. A mask, because Chrome lets the backdrop blur leak past a
       polygon or path clip-path but not past a mask */
    let mask = '';
    if (y < 1 && m !== 'T' && m !== 'R') {
      const ox = SCAN / 2, oy = SCAN, X = (gx) => ox + (gx - SCAN_X - ox) / sx, Y = (gy) => oy + (gy - ty - oy) / sy;
      const top = Y(CAP_TOP), ax = X(CAP_R - RAD), ay = Y(CAP_TOP + RAD), rx = RAD / sx, ry = RAD / sy, f = (n) => `${n.toFixed(2)}px`;
      const tw = Math.max(0, SCAN - ax), soft = (0.7 / Math.min(rx, ry)) * 100;
      mask = `linear-gradient(180deg, black ${f(top - 0.5)}, transparent ${f(top + 0.5)}) 0 0 / 100% 100% no-repeat, ` +
        `radial-gradient(${f(rx)} ${f(ry)} at 0 ${f(ay)}, transparent ${(100 - soft).toFixed(2)}%, black 100%) ${f(ax)} 0 / ${f(tw)} 100% no-repeat`;
    }
    if (mask !== lastClip) {
      [E.disc, E.glyph].forEach((el) => { el.style.webkitMask = mask; el.style.mask = mask; });
      lastClip = mask;
    }

    /* L1 neck: an hourglass from the surface to Scan's bottom, only on the way back, pinching as attach runs out */
    let neck = '';
    if ((m === 'L1') && Z.want && Z.attach > 0 && y > -1) {
      const top = 40 - y + 3, bot = 41, mid = (top + bot) / 2, a = Z.attach;
      const wt = 26 * sx, ww = Math.max(0, 18 * a - 3), wb = 24 + 30 * a, c = 36, k = Math.max(1, (bot - top) * 0.35);
      neck = `path("M${c - wt / 2} ${top}C${c - wt / 2} ${top + k} ${c - ww / 2} ${mid - k} ${c - ww / 2} ${mid}C${c - ww / 2} ${mid + k} ${c - wb / 2} ${bot - k} ${c - wb / 2} ${bot}` +
        `H${c + wb / 2}C${c + wb / 2} ${bot - k} ${c + ww / 2} ${mid + k} ${c + ww / 2} ${mid}C${c + ww / 2} ${mid - k} ${c + wt / 2} ${top + k} ${c + wt / 2} ${top}Z")`.replace(/(\d+\.\d{2})\d+/g, '$1');
    }
    if (neck !== lastNeck) {
      E.neckWrap.style.visibility = neck ? '' : 'hidden';
      if (neck) { E.neck.style.clipPath = neck; E.neckWrap.style.transform = `translate(${px(SCAN_CX - 36)}, ${px(CAP_TOP - 40)})`; }
      lastNeck = neck;
    }

    /* L2 goo strand: grows as Scan nears the surface on the way down; on the way up it stretches from the swelling bar and thins as attach runs out */
    const sgooOn = m === 'L2' && !gone && (y < LIFT - 0.5 || Z.attach > 0);
    E.sgoo.toggleAttribute('hidden', !sgooOn);
    if (sgooOn) {
      const discCy = CAP_TOP - y - SCAN / 2 * sy, rr = SCAN / 2 * sx - 1.5;
      const sw = !Z.want ? 46 * clamp(1 - y / 11, 0, 1) : 30 * Z.attach;
      attrs(E.gDisc, { cx: SCAN_CX, cy: discCy, r: Math.max(0, rr) });
      attrs(E.gStrand, { x: SCAN_CX - sw / 2, y: CAP_TOP - y - 10, width: sw, height: Math.max(0, y + 16), rx: sw / 2 });
    }

    /* L3: the part under the surface, seen through the glass: refracted up by a quarter of its depth, 6 % wider, blurred with depth, then dissolved */
    if (m === 'L3' && y < 0 && !gone) {
      const d = -y, iy = (CAP_TOP - y - SCAN) - CAP_TOP - d * 0.25, ix = SCAN_X - CAP_L - SCAN * 0.03;
      E.inner.style.opacity = clamp(1 - (d - 14) / 52, 0, 1).toFixed(3);
      E.inner.style.transform = `translate(${px(ix)}, ${px(iy)}) scale(1.06, 1)`;
      E.inner.style.filter = `blur(${(0.6 + d * 0.075).toFixed(2)}px)`;
    } else if (E.inner.style.opacity !== '0') { E.inner.style.opacity = '0'; E.inner.style.filter = ''; }

    /* ripples (L1) */
    Z.rings = Z.rings.filter((g) => {
      const p = (Z.T - g.t0) / 0.42;
      if (p >= 1) { g.el.remove(); return false; }
      if (p < 0) return true;
      const e = outEase(p), s = 0.25 + e * g.grow;
      g.el.style.transform = `translate(${px(g.x - 40)}, ${px(-8)}) scale(${s.toFixed(3)}, ${(s * 0.8).toFixed(3)})`;
      g.el.style.opacity = ((1 - p) ** 2 * g.a).toFixed(3);
      return true;
    });
    E.bar.style.transform = Math.abs(Z.bob.x) < 0.01 ? '' : `translateY(${px(Z.bob.x)})`;

    /* reduced-motion lens cross-fade */
    if (Z.fade) {
      const p = clamp((Z.T - Z.fade.t0) / 0.15, 0, 1);
      E.lens.style.opacity = p < 1 ? p.toFixed(3) : '';
      if (Z.ghost) Z.ghost.style.opacity = (1 - p).toFixed(3);
      if (p >= 1) { Z.fade = null; if (Z.ghost) { Z.ghost.remove(); Z.ghost = null; } }
    }
  }
  /* the hull of two circles on the lens's centre line: the head (radius R) on the leading side, the tail (R x taper) behind, joined by their
     outer tangents. ins insets it (the fill sits 1 dp inside the rim) */
  function drop(l, r, R, taper, dir, ins) {
    const Rh = R - ins, Rt = R * taper - ins, cy = CY;
    const xh = dir > 0 ? r - R : l + R, xt = dir > 0 ? l + R * taper : r - R * taper, d = Math.abs(xh - xt);
    if (d < 0.5) return `inset(${px(cy - Rh)} ${px(CAP_W - r + ins)} ${px(CH - cy - Rh)} ${px(l + ins)} round ${px(Rh)})`;
    const nx = -(Rh - Rt) / d * Math.sign(xh - xt), ny = -Math.sqrt(Math.max(0, 1 - nx * nx)), g = (n) => n.toFixed(2);
    const ht = [xh + Rh * nx, cy + Rh * ny], hb = [xh + Rh * nx, cy - Rh * ny], tt = [xt + Rt * nx, cy + Rt * ny], tb = [xt + Rt * nx, cy - Rt * ny];
    const sw = dir > 0 ? 1 : 0;
    return `path("M${g(tt[0])} ${g(tt[1])}L${g(ht[0])} ${g(ht[1])}A${g(Rh)} ${g(Rh)} 0 1 ${sw} ${g(hb[0])} ${g(hb[1])}L${g(tb[0])} ${g(tb[1])}A${g(Rt)} ${g(Rt)} 0 0 ${sw} ${g(tt[0])} ${g(tt[1])}Z")`;
  }
  function attrs(el, o) { for (const k in o) el.setAttribute(k, (Math.round(o[k] * 100) / 100).toString()); }
  function ring(x, grow = 2.2, a = 1, delay = 0) {
    const el = document.createElement('span');
    el.className = 'l-ring'; el.style.width = '80px'; el.style.height = '16px'; el.style.transformOrigin = '40px 8px';
    E.rip.appendChild(el);
    Z.rings.push({ el, x, t0: Z.T + delay, grow, a });
  }
  function crossfadeLens() {
    if (Z.ghost) Z.ghost.remove();
    Z.ghost = E.lens.cloneNode(true); Z.ghost.style.opacity = '1';
    E.lens.after(Z.ghost);
    Z.fade = { t0: Z.T };
  }

  function step(dt) {
    Z.T += dt;
    const m = mode();
    if (Z.pend && Z.T >= Z.pend.at) { const p = Z.pend; Z.pend = null; applyScan(p.want); }
    [Z.eL, Z.eR, Z.c, Z.tail, Z.q, Z.bob].forEach((s) => s.step(dt));
    /* L1 surface tension: the droplet never stretches past 1.7 slots; past that the trailing edge is pulled along at the leading edge's speed */
    const over = Z.eR.x - Z.eL.x - SW * 1.7;
    if (over > 0) { const [lead, trail] = Z.dir > 0 ? [Z.eR, Z.eL] : [Z.eL, Z.eR]; trail.x += over * (Z.dir > 0 ? 1 : -1); trail.v = lead.v; }
    const y0 = Z.y.x; Z.y.step(dt); const y1 = Z.y.x;
    if (Z.sTw) {
      const p = clamp((Z.T - Z.sTw.t0) / Z.sTw.dur, 0, 1);   // opacity linear, scale on the standard curve (n009)
      Z.op = Z.sTw.from + (Z.sTw.to - Z.sTw.from) * p;
      const sTo = Z.sTw.to ? 1 : parseFloat(goneScale);
      Z.sc = Z.sTw.sc ? Z.sTw.sc0 + (sTo - Z.sTw.sc0) * stdEase(p) : 1;
      if (p >= 1) Z.sTw = null;
    }
    if (m === 'L1' || m === 'L2' || m === 'L3') {
      /* contact on the way down: squash, ripple, bob (L1) */
      if (y0 >= 0 && y1 < 0 && Z.y.v < 0 && m === 'L1') {
        const vv = Math.abs(Z.y.v);
        Z.q.v += clamp(vv * 0.011, 1.2, 4.5); Z.bob.v += clamp(vv * 0.12, 20, 46);
        ring(SCAN_CX - CAP_L, 1.7, 1); ring(SCAN_CX - CAP_L, 1.1, 0.7, 0.08);
      }
      /* emergence on the way back: start the neck (L1) or strand (L2) */
      if (y0 < 0 && y1 >= 0 && Z.y.v > 0) { Z.tEmerge = Z.T; if (m === 'L1') ring(SCAN_CX - CAP_L, 0.9, 0.5); }
      const prev = Z.attach;
      Z.attach = Z.want && Z.T - Z.tEmerge < 0.4 ? clamp(1 - (Z.T - Z.tEmerge - 0.04) / 0.2, 0, 1) : 0;
      if (prev > 0 && Z.attach === 0 && Z.want && m === 'L1') { Z.q.v -= 2.2; Z.bob.v -= 14; }   // it lets go: a little stretch, the bar springs back
    }
  }
  function settled() {
    return [Z.eL, Z.eR, Z.c, Z.tail, Z.y, Z.q, Z.bob].every((s) => s.rest()) && !Z.sTw && !Z.pend && !Z.rings.length && !Z.fade && Z.attach === 0
      && !(Z.tw && Z.T - Z.tw.t0 < Z.tw.dur);
  }
  let goneScale = '0.9';

  /* the loop: rAF while anything moves, or stepped by hand (?clock=manual) */
  const MANUAL = /[?&]clock=manual/.test(location.search);
  let raf = 0, last = 0;
  function frame(now) {
    const dt = Math.min(0.064, (now - last) / 1000) / (S.slow ? 4 : 1);   // keeps real time down to ~16 fps; the 4 ms substeps stay stable
    last = now;
    step(dt); render();
    raf = settled() ? 0 : requestAnimationFrame(frame);
  }
  function kick() { if (MANUAL || raf) return; last = performance.now(); raf = requestAnimationFrame(frame); }
  window.__n10 = { advance(ms) { const n = Math.round(ms / 4); for (let i = 0; i < n; i++) step(0.004 / (S.slow ? 4 : 1)); render(); }, state: () => ({ y: Z.y.x, l: lensBox() }), settled };

  /* ---------- tabs ---------- */
  function setActive(k, user = true) {
    const i = IDX[k], prev = S.active;
    if (user && prev !== k) retargetLens(i, mode());   // before S.active changes: Today's tween starts from where the lens is
    S.active = k;
    E.tabs.forEach((b, j) => { b.setAttribute('aria-selected', j === i); b.setAttribute('aria-label', tabName(TABS[j])); b.tabIndex = j === i ? 0 : -1; });
    const want = TABS[i].scan && !toastOn;
    setScan(want, want ? 0.09 : 0.06);
    kick();
  }
  const SCREENS = '../../../UI_Screens/';
  const GF = 'https://fonts.googleapis.com/css2?family=Inter:opsz,wght@14..32,400..800&display=swap';
  const frames = {}, keep = {};
  const scroller = (k) => frames[k]?.contentDocument?.querySelector('.scroll');
  const frameCss = () => `html:root { --plix-font-sans: "Inter", "Plix Sans", system-ui, sans-serif; }
    .app-bottom, .pn-scan, [data-fab] { display: none !important; }
    body.app .app-pad { height: ${PAD}px !important; }
    body.app .app-snack { bottom: calc(${BAR}px + var(--plix-space-6)) !important; }
    body.app.has-dock .app-dock { padding-bottom: ${H - CAP_TOP}px; }`;
  function inject(k) {
    const d = frames[k]?.contentDocument;
    if (!d || !d.head) return;
    if (!d.getElementById('n10-gf')) { const ln = d.createElement('link'); ln.id = 'n10-gf'; ln.rel = 'stylesheet'; ln.href = GF; d.head.appendChild(ln); }
    let st = d.getElementById('n10-css');
    if (!st) { st = d.createElement('style'); st.id = 'n10-css'; d.head.appendChild(st); }
    st.textContent = frameCss();
  }
  const screen = $('#screen');
  function load(k) {
    const t = TABS[IDX[k]];
    let f = frames[k];
    if (!f) {
      f = document.createElement('iframe');
      f.className = 'n10-page'; f.title = `${t.label} screen`; f.dataset.k = k;
      screen.insertBefore(f, nav);
      frames[k] = f;
      f.addEventListener('load', () => { inject(k); const sc = scroller(k); if (sc && keep[k]) sc.scrollTop = keep[k]; });
    }
    f.src = `${SCREENS}${t.url}?proto=1&theme=${S.theme}`;
  }
  const show = (k) => Object.entries(frames).forEach(([kk, f]) => f.classList.toggle('is-on', kk === k));
  let swapT = 0;
  function switchTo(k) {
    if (k === S.active) return;
    setActive(k);
    clearTimeout(swapT);
    swapT = setTimeout(() => show(k), (reduced() ? 0 : 120) * (S.slow ? 4 : 1));   // the nav answers first, then the page swaps
  }

  /* ---------- input ---------- */
  let toastOn = false, toastT = 0;
  E.tabs.forEach((b, i) => {
    const ov = E.ovTabs[i];
    b.addEventListener('pointerdown', () => { b.classList.add('is-pressed'); ov.classList.add('is-pressed'); });
    ['pointerup', 'pointercancel', 'pointerleave'].forEach((ev) => b.addEventListener(ev, () => { b.classList.remove('is-pressed'); ov.classList.remove('is-pressed'); }));
    b.addEventListener('contextmenu', (e) => e.preventDefault());
    b.addEventListener('click', () => {
      const k = b.dataset.k;
      if (k === S.active) { const sc = scroller(k); if (sc) sc.scrollTo({ top: 0, behavior: reduced() ? 'auto' : 'smooth' }); return; }
      switchTo(k);
    });
    b.addEventListener('keydown', (e) => {
      const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
      if (!d) return;
      e.preventDefault();
      const n = TABS[(i + d + TABS.length) % TABS.length].k;
      switchTo(n); E.tabs[IDX[n]].focus();
    });
  });
  E.scan.addEventListener('pointerdown', (e) => {   // the glow starts under the finger
    const r = E.scan.getBoundingClientRect();
    E.disc.style.setProperty('--lg-press-x', `${((e.clientX - r.left) / r.width) * 100}%`); E.disc.style.setProperty('--lg-press-y', `${((e.clientY - r.top) / r.height) * 100}%`);
    E.scan.classList.add('is-pressed');
  });
  ['pointerup', 'pointercancel', 'pointerleave'].forEach((ev) => E.scan.addEventListener(ev, () => E.scan.classList.remove('is-pressed')));
  E.scan.addEventListener('click', () => {
    const t = $('#toast'); t.textContent = 'Scan opens the scanner. It isn\'t in this preview.'; t.classList.add('is-on');
    toastOn = true; setScan(false, 0);   // PRD §7: Scan hides while a toast shows
    clearTimeout(toastT);
    toastT = setTimeout(() => { t.classList.remove('is-on'); toastOn = false; setScan(TABS[IDX[S.active]].scan, 0); }, 2400 * (S.slow ? 2 : 1));
  });

  /* ---------- controls ---------- */
  const seg = (box, opts, cur, onPick) => {
    box.innerHTML = opts.map(([k, l]) => `<button type="button" class="px-seg__opt px-sl px-focusable" role="radio" aria-checked="${k === cur}" data-k="${k}">${I.tick}<span>${esc(l)}</span></button>`).join('');
    box.querySelectorAll('.px-seg__opt').forEach((o) => o.addEventListener('click', () => {
      box.querySelectorAll('.px-seg__opt').forEach((x) => x.setAttribute('aria-checked', x === o));
      onPick(o.dataset.k);
    }));
  };
  const why = () => {
    const v = VERSIONS[S.v];
    $('#why-v').innerHTML = `<b>${v.title}.</b> ${v.line}<br><br><b>In Flutter:</b> ${v.flutter}`;
    $('#goo-row').hidden = S.v !== 'L2';
  };
  /* a version switch, theme or reduced-motion change lands everything at rest first, so nothing carries over half-played */
  function settleAll() {
    snapLens(IDX[S.active]);
    const want = TABS[IDX[S.active]].scan && !toastOn;
    Z.want = want; Z.pend = null; Z.sTw = null; Z.y.snap(want ? LIFT : (GONE[mode()] ?? GONE.L1)); Z.op = want ? 1 : 0; Z.sc = want ? 1 : parseFloat(goneScale);
    Z.q.snap(0); Z.bob.snap(0); Z.attach = 0; Z.rings.forEach((g) => g.el.remove()); Z.rings = [];
    if (Z.ghost) { Z.ghost.remove(); Z.ghost = null; } Z.fade = null; E.lens.style.opacity = '';
    render();
  }
  seg($('[data-ctl="v"]'), ORDER.map((k) => [k, k === 'T' ? 'Today (rigid slide)' : VERSIONS[k].name]), S.v, (k) => { S.v = k; save(); why(); settleAll(); });
  seg($('[data-ctl="theme"]'), [['light', 'Light'], ['dark', 'Dark']], S.theme, (k) => {
    S.theme = k; save(); document.documentElement.dataset.theme = k;
    Object.keys(frames).forEach((kk) => { const sc = scroller(kk); keep[kk] = sc ? sc.scrollTop : 0; load(kk); });
  });
  document.querySelectorAll('[data-icon]').forEach((el) => { el.innerHTML = I[el.dataset.icon]; });
  const slow = $('#slow'), rm = $('#rm'), goo = $('#goo');
  slow.checked = S.slow; rm.checked = S.rm; goo.checked = S.goo;
  slow.addEventListener('change', () => { S.slow = slow.checked; save(); });
  rm.addEventListener('change', () => { S.rm = rm.checked; save(); settleAll(); });
  goo.addEventListener('change', () => { S.goo = goo.checked; save(); settleAll(); });
  osReduce.addEventListener('change', settleAll);
  const k4 = (ms) => ms * (S.slow ? 4 : 1);
  let demo = [];
  const play = (seq) => { demo.forEach(clearTimeout); demo = seq.map(([k, at]) => setTimeout(() => switchTo(k), k4(at))); };
  $('#play-lens').addEventListener('click', () => play(S.active === 'library' ? [['explore', 0], ['library', 900]] : [['library', 0]]));
  $('#play-scan').addEventListener('click', () => play(S.active === 'library' ? [['me', 0], ['library', 1100]] : [['library', 0]]));
  $('#play-fast').addEventListener('click', () => play([['explore', 0], ['me', 110], ['library', 220], ['rank', 330], ['explore', 440], ['library', 560]]));

  /* ---------- phone fit ---------- */
  function fit() {
    const box = $('#fit'), ph = $('#phone'), w = W + 40, h = H + 40;
    const vw = Math.min(window.innerWidth, window.screen?.width || window.innerWidth);   // on a phone, innerWidth can briefly report the widened layout viewport
    const avail = vw > 960 ? vw - 420 - 48 - 64 : vw - 48;
    const s = Math.min(1, avail / w, vw > 960 ? Math.max(0.6, (window.innerHeight - 64) / h) : 1);
    ph.style.transform = `scale(${s})`;
    box.style.width = `${w * s}px`; box.style.height = `${h * s}px`;
  }
  addEventListener('resize', fit);

  /* ---------- go ---------- */
  document.documentElement.dataset.theme = S.theme;
  goneScale = getComputedStyle(document.documentElement).getPropertyValue('--plix-nav-capsule-scan-gone-scale').trim() || '0.9';
  why(); fit();
  setActive(S.active, false);
  settleAll();
  TABS.forEach((t) => load(t.k));
  show(S.active);
})();

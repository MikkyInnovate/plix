/* n009 · Nav from the reference. One renderer draws today's E1 and R1 / R2 / R3, over the real tab-root screens (phone) and at rest (strip).
   Preview only. The fold mechanics follow n007-look version B (Docked): one bar-sized surface clipped between the full bar and the pill. */
(function () {
  'use strict';
  const I = window.PlixIcons;
  const $ = (s, r = document) => r.querySelector(s);
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;');

  /* the locked nav grid (nav.css), in px at the phone's width */
  const M = 16, GAP = 8, SCAN = 56, CAP_H = 56, INS = 4, GEST = 16, ABOVE = 12, SH = 48, BAR = 92;
  const LIFT = 12, RING = 4;   // round 2: Scan floats 12 above the bar (S1, S2); S3's ring is 4
  const SIZES = { pro: { w: 402, h: 874, name: 'Pro' }, max: { w: 440, h: 956, name: 'Pro Max' } };
  /* E1 and round 1: the locked grid, the capsule pushed left for Scan. S1-S3 (round 4, Mikky): a glass capsule across the whole bottom, the full
     width minus 16 dp gutters and 64 dp tall. Its 8 dp inset keeps the lens 48 tall with a concentric radius (32 - 8 = 24), and the glyphs stay 24.
     At 402 that's four 88.5 dp slots (92.5 per tab with the inset). S1: Scan 12 dp above the capsule's right end. S2: centred above. S3: on the top
     edge at the right end, with a seat so the tabs shift over */
  const geo = (W, H, v = 'R1', scanOn = true) => {
    const isS = v[0] === 'S', CH = isS ? CAP_H + 12 : CAP_H, IN = isS ? INS + 2 : INS, LH = CH - 2 * IN;   // S: 68 tall, inset 6, so the lens (56, icon + label) has a concentric radius (34 - 6 = 28)
    const CAP_TOP = H - GEST - ABOVE - CH, TODAY_W = W - M - GAP - SCAN - M;
    const CAP_W = isS ? W - 2 * M : TODAY_W;
    const CAP_L = M;
    const seat = SCAN + RING + IN;                            // S3: Scan's seat at the right end
    const SW = (CAP_W - 2 * IN - (v === 'S3' && scanOn ? seat : 0)) / 4;
    const BTN = SW;   // S3: the buttons (and lens) widen into Scan's seat with the slide, so "Leaderboard" always fits its droplet
    let SCAN_X = W - M - SCAN, SCAN_Y = CAP_TOP;
    if (v === 'S1') { SCAN_X = CAP_L + CAP_W - SCAN; SCAN_Y = CAP_TOP - LIFT - SCAN; }
    if (v === 'S2') { SCAN_X = (W - SCAN) / 2; SCAN_Y = CAP_TOP - LIFT - SCAN; }
    if (v === 'S3') { SCAN_X = CAP_L + CAP_W - IN - SCAN; SCAN_Y = CAP_TOP - SCAN / 2; }
    const top = Math.min(H - BAR, SCAN_Y);
    return { W, H, CAP_W, CAP_L, CH, IN, SW, BTN, CAP_TOP, SLOT_Y: CAP_TOP + IN, BAR_TOP: H - BAR, SCAN_X, SCAN_Y, LH, PAD: H - top + 24 };   // PAD: the list end clears bar and Scan by 24
  };

  const TABS = [
    { k: 'library', label: 'Library', off: 'navLibrary', on: 'navLibraryOn', url: 'S10-library/a-pile.html', scan: true, badge: 2 },
    { k: 'explore', label: 'Explore', off: 'navExplore', on: 'navExploreOn', url: 'S30-explore/a-pile.html', scan: true },
    { k: 'rank', label: 'Leaderboard', off: 'navRank', on: 'navRankOn', url: 'S50-top-contributors/index.html', scan: false },
    { k: 'me', label: 'Me', url: 'S60-me/index.html', scan: false }
  ];
  const IDX = Object.fromEntries(TABS.map((t, i) => [t.k, i]));
  const ME = { h: '@ifeoma', t: 'apricot', e: '🦒' };   // demo Tag, as data.js
  const tabName = (t) => t.label + (t.badge ? `, ${t.badge} new` : '') + (t.k === 'me' ? `, ${ME.h}` : '');

  const VERSIONS = {
    R1: { name: 'R1', title: 'R1 · Faithful',
      line: 'The reference, in Plix. A soft grey pill (surface-container, opaque), no edge, no shadow, no lens. The active tab is its Phosphor Fill glyph in Orchid; Scan is a solid Orchid circle with a white glyph and the soft shadow, on its own to the right.',
      flutter: '<code>PlixNavDock</code> with the bar as a <code>DecoratedBox</code> (<code>StadiumBorder</code>, <code>surfaceContainer</code>, no shadow), each tab an <code>AnimatedSwitcher</code> (fade + <code>ScaleTransition</code> 0.88 → 1, 200 ms), and <code>PlixScanButton</code> as a 56 dp <code>brand</code> circle with the nav shadow.' },
    R2: { name: 'R2', title: 'R2 · Faithful + fold',
      line: 'R1, plus the fold. At the top of a page the grey runs edge to edge with the Orchid Scan docked in the fifth column (no shadow). Leave the top and the bar folds left into R1\'s pill; Scan never moves, it just gains its shadow. The fold is n007 B\'s: one surface, clipped, on a 500 ms critically damped spring.',
      flutter: 'R1, plus one <code>AnimationController</code> on a <code>SpringSimulation</code> fed by a <code>ScrollController</code> listener (≤ 4 px: open, > 24 px: fold); a <code>ClipPath</code> lerps the full <code>Rect</code> to the stadium <code>RRect</code>, tabs ride <code>Transform.translate</code>, Scan stays a fixed <code>Positioned</code>.' },
    R3: { name: 'R3', title: 'R3 · Ink + dot',
      line: 'R1\'s pill and Scan, with one change: the active tab is its Phosphor Fill glyph in ink, and a 4 dp Orchid dot under it slides to the new tab (M1\'s slide, without the lens). In R1 the Orchid Library glyph and its Orchid badge touch and read as one blob; here the badge stays a badge, and the Orchid Scan is the one strong colour in the bar.',
      flutter: 'R1\'s widget, the active glyph in <code>navIcon</code>, and the dot an <code>AnimatedAlign</code> (200 ms, <code>PlixMotion.stateChange</code>) in a <code>Stack</code> under the row.' },
    S1: { name: 'S1', title: 'S1 · Glass, Scan above',
      line: 'Today\'s nav as glass across the whole bottom: a 68 dp capsule, full width minus 16 dp gutters, Liquid Glass: white 84 → 76 % over blur(10px) saturate(180%), a bright top-left rim, specular lines, a bevel and a faint hairline over today\'s soft shadow. Each tab is a glyph over its label; the active one sits on an Orchid 600 stained-glass lens (88 %) that slides (M1), with the glyph and label in white. Scan is the same glass, floating 12 dp above the capsule\'s right end.',
      flutter: '<code>PlixNavBar</code> in a <code>ClipRRect(StadiumBorder)</code> + <code>BackdropFilter(ImageFilter.blur(10, 10))</code> under a white 84 → 76 % gradient, the rim as a <code>DecoratedBox</code> foreground, the lens an <code>AnimatedPositioned</code> pill in Orchid 600 at 88 %, and <code>PlixScanButton</code> as the <code>floatingActionButton</code> with the same glass and a <code>StandardFabLocation</code> subclass 12 dp above the bar\'s right end.' },
    S2: { name: 'S2', title: 'S2 · Glass, Scan centred',
      line: 'The same glass capsule, labels and droplet, with Scan centred 12 dp above it. It reads as the one main action, but it floats over the middle of the reading column, and on Leaderboard and Me it leaves a gap in the middle.',
      flutter: 'As S1 with <code>FloatingActionButtonLocation.centerFloat</code> and the same 12 dp offset.' },
    S3: { name: 'S3', title: 'S3 · Glass, Scan on the edge',
      line: 'The same glass capsule, labels and droplet, with Scan centred on its top edge at the right end. The capsule keeps a seat for it, so the tabs narrow to 73 dp and "Leaderboard" only just fits; on Leaderboard and Me, Scan leaves first and the tabs then widen into its seat.',
      flutter: '<code>FloatingActionButtonLocation.endDocked</code> (it centres the button on the bar\'s top edge), and <code>PlixNavBar</code>\'s tabs in a <code>Padding(right: 66)</code> while Scan shows.' },
    E1: { name: 'Today', title: 'Today · E1',
      line: 'The locked nav as it ships: the white capsule pushed left, the glass lens sliding (M1), and the white Scan circle on the same row.',
      flutter: 'Shipped as <code>PlixNavBar</code> + <code>PlixScanButton</code> (DS v0.2.2).' }
  };

  /* springs as CSS linear() (critically damped, as n007) */
  function spring(zeta, response, dur = 0.5, n = 48) {
    const w = (2 * Math.PI) / response, pts = [];
    for (let i = 0; i <= n; i++) {
      const t = (i / n) * dur;
      const x = zeta >= 1 ? 1 - (1 + w * t) * Math.exp(-w * t)
        : (() => { const wd = w * Math.sqrt(1 - zeta * zeta); return 1 - Math.exp(-zeta * w * t) * (Math.cos(wd * t) + ((zeta * w) / wd) * Math.sin(wd * t)); })();
      pts.push(+x.toFixed(4));
    }
    pts[n] = 1;
    return `linear(${pts.join(', ')})`;
  }
  if (CSS.supports('transition-timing-function', 'linear(0, 1)')) document.documentElement.style.setProperty('--n9-spring', spring(1, 0.42));

  /* ---------- the renderer ---------- */
  function makeNav(root, opts) {
    const o = Object.assign({ v: 'R1', W: 402, H: 874, active: 'library', st: 'cap', live: false }, opts);
    root.innerHTML = `<div class="r-surf" aria-hidden="true"></div><span class="r-lift lg-capsule" aria-hidden="true"></span><span class="r-lens" aria-hidden="true"></span>` +
      `<div role="tablist" aria-label="Main">${TABS.map((t) => {
        const glyph = t.k === 'me' ? `<span class="r-me" data-tag="${ME.t}">${ME.e}</span>`
          : `<span class="r-g r-g--off">${I[t.off]}</span><span class="r-g r-g--on">${I[t.on]}</span>`;
        const badge = t.badge ? `<span class="px-badge" aria-hidden="true">${t.badge}</span>` : '';
        return `<button class="r-tab" type="button" role="tab" data-k="${t.k}"><span class="r-ico" aria-hidden="true">${glyph}</span><span class="r-lbl" aria-hidden="true">${t.label}</span>${badge}<span class="r-tip" aria-hidden="true">${t.label}</span></button>`;
      }).join('')}</div><span class="r-dot" aria-hidden="true"></span>` +
      `<div class="r-scanpos"><button class="r-scan" type="button" aria-label="Scan"><span class="r-disc lg-button" aria-hidden="true"></span><span class="r-scan-in">${I.scan}</span></button></div>`;
    const surf = $('.r-surf', root), lift = $('.r-lift', root), lens = $('.r-lens', root), dot = $('.r-dot', root);
    const tabs = [...root.querySelectorAll('.r-tab')], scanPos = $('.r-scanpos', root), scan = $('.r-scan', root), disc = $('.r-disc', root);
    if (!o.live) { tabs.forEach((b) => { b.tabIndex = -1; }); scan.tabIndex = -1; root.setAttribute('inert', ''); }

    function targets() {
      const a = IDX[o.active], scanOn = TABS[a].scan, g = geo(o.W, o.H, o.v, scanOn), full = o.v === 'R2' && o.st === 'full';
      const xs = TABS.map((_, i) => g.CAP_L + g.IN + (i + 0.5) * g.SW - g.BTN / 2);
      let clip = [g.CAP_TOP - g.BAR_TOP, o.W - g.CAP_L - g.CAP_W, o.H - g.CAP_TOP - g.CH, g.CAP_L, g.CH / 2];
      if (full) {
        clip = [0, 0, 0, 0, 0];
        if (scanOn) {
          /* five even columns whose fifth centre is Scan's resting centre, so Scan never moves */
          const c5 = g.SCAN_X + SCAN / 2, p = (c5 - 4.5 * (o.W / 5)) / (1 - 4.5 * 2 / 5), cw = (o.W - 2 * p) / 5;
          xs.forEach((_, i) => { xs[i] = p + i * cw + cw / 2 - g.BTN / 2; });
        } else xs.forEach((_, i) => { xs[i] = (i + 0.5) * (o.W / 4) - g.BTN / 2; });
      }
      return { g, a, scanOn, full, clip, xs };
    }
    let last = null;
    function apply(cause) {
      const t = targets(), g = t.g;
      root.dataset.v = o.v; root.dataset.state = full2(t);
      root.classList.toggle('is-e1', o.v === 'E1' || o.v[0] === 'S');
      root.classList.toggle('is-glass', o.v[0] === 'S');
      surf.style.height = `${BAR}px`;
      const [ct, cr, cb, cl, rad] = t.clip;
      surf.style.clipPath = `inset(${ct}px ${cr}px ${cb}px ${cl}px round ${rad}px)`;
      Object.assign(lift.style, { left: `${g.CAP_L}px`, top: `${g.CAP_TOP}px`, width: `${g.CAP_W}px`, height: `${g.CH}px` });
      tabs.forEach((b, i) => {
        const tab = TABS[i], sel = i === t.a;
        b.style.width = `${g.BTN}px`; b.style.height = `${g.LH}px`;
        b.style.transform = `translate(${t.xs[i]}px, ${g.SLOT_Y}px)`;
        b.setAttribute('aria-selected', sel);
        b.setAttribute('aria-label', tabName(tab));
        if (o.live) b.tabIndex = sel ? 0 : -1;
      });
      Object.assign(lens.style, { width: `${g.BTN}px`, height: `${g.LH}px`, transform: `translate(${t.xs[t.a]}px, ${g.SLOT_Y}px)` });
      dot.style.transform = `translate(${t.xs[t.a] + g.BTN / 2 - 2}px, ${g.SLOT_Y + SH - 12}px)`;
      scanPos.style.transform = `translate(${g.SCAN_X}px, ${g.SCAN_Y}px)`;
      disc.style.setProperty('--r-sh', t.full ? 0 : 1);
      scan.classList.toggle('is-gone', !t.scanOn);
      root.classList.toggle('is-seat-free', !t.scanOn);
      if (o.live) { scan.tabIndex = t.scanOn ? 0 : -1; if (t.scanOn) scan.removeAttribute('aria-hidden'); else scan.setAttribute('aria-hidden', 'true'); }
      const moved = last && (last.full !== t.full || last.clip.join() !== t.clip.join());
      if (o.reduced && moved && cause === 'morph') root.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 150 * (o.slow ? 4 : 1), easing: 'linear' });
      last = t;
    }
    const full2 = (t) => (t.full ? 'full' : 'cap');
    /* reduced motion: the dot and the lens jump, so hide them for a frame and fade them back */
    function setActive(k) {
      if (o.reduced) { [dot, lens].forEach((el) => el.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 150 * (o.slow ? 4 : 1), easing: 'linear' })); }
      o.active = k; apply('switch');
    }
    apply('init');
    return { o, apply, setActive, tabs, scan, root };
  }

  /* ---------- state ---------- */
  const S = { v: 'S1', theme: 'light', size: 'pro', slow: false, rm: false, active: 'library', st: 'full' };
  try { const s = JSON.parse(localStorage.getItem('n009c') || '{}'); ['v', 'theme', 'size', 'slow', 'rm'].forEach((k) => { if (k in s) S[k] = s[k]; }); } catch (e) { /* private mode */ }
  const save = () => { try { localStorage.setItem('n009c', JSON.stringify({ v: S.v, theme: S.theme, size: S.size, slow: S.slow, rm: S.rm })); } catch (e) { /* ignore */ } };
  const osReduce = matchMedia('(prefers-reduced-motion: reduce)');
  const reduced = () => osReduce.matches || S.rm;
  const dims = () => SIZES[S.size];

  const screen = $('#screen'), navEl = $('#nav');
  let nav = null;
  function build() {
    const d = dims();
    screen.style.setProperty('--n9-w', `${d.w}px`); screen.style.setProperty('--n9-h', `${d.h}px`);
    nav = makeNav(navEl, { v: S.v, W: d.w, H: d.h, active: S.active, st: S.st, live: true, reduced: reduced(), slow: S.slow });
    navEl.classList.toggle('is-slow', S.slow); navEl.classList.toggle('is-reduced', reduced());
    wire();
    fit(); strip();
  }

  /* ---------- the four real screens ---------- */
  const SCREENS = '../../../UI_Screens/';
  const GF = 'https://fonts.googleapis.com/css2?family=Inter:opsz,wght@14..32,400..800&display=swap';
  const frames = {}, keep = {};
  const scroller = (k) => frames[k]?.contentDocument?.querySelector('.scroll');
  const scY = (k) => { const sc = scroller(k); return sc ? sc.scrollTop : 0; };
  /* the list's end clears the bar and Scan by 24 (geo().PAD), per version */
  const padNow = () => { const d = dims(); return geo(d.w, d.h, S.v, true).PAD; };
  const dockNow = () => { const d = dims(); return d.h - geo(d.w, d.h, S.v, true).CAP_TOP; };   // a pinned dock (S50's You row) ends on the capsule's top edge
  const frameCss = () => `html:root { --plix-font-sans: "Inter", "Plix Sans", system-ui, sans-serif; }
    .app-bottom, .pn-scan, [data-fab] { display: none !important; }
    body.app .app-pad { height: ${padNow()}px !important; }
    body.app .app-snack { bottom: calc(${BAR}px + var(--plix-space-6)) !important; }
    body.app.has-dock .app-dock { padding-bottom: ${dockNow()}px; }`;
  function inject(k) {
    const d = frames[k]?.contentDocument;
    if (!d || !d.head) return;
    if (!d.getElementById('n9-gf')) { const ln = d.createElement('link'); ln.id = 'n9-gf'; ln.rel = 'stylesheet'; ln.href = GF; d.head.appendChild(ln); }
    let st = d.getElementById('n9-css');
    if (!st) { st = d.createElement('style'); st.id = 'n9-css'; d.head.appendChild(st); }
    st.textContent = frameCss();
  }
  function load(k) {
    const t = TABS[IDX[k]];
    let f = frames[k];
    if (!f) {
      f = document.createElement('iframe');
      f.className = 'n9-page'; f.title = `${t.label} screen`; f.dataset.k = k;
      screen.insertBefore(f, navEl);
      frames[k] = f;
      f.addEventListener('load', () => {
        inject(k);
        const sc = scroller(k);
        if (!sc) return;
        if (keep[k]) sc.scrollTop = keep[k];
        sc.addEventListener('scroll', () => { if (k === S.active) onScroll(); }, { passive: true });
        if (k === S.active) onScroll();
      });
    }
    f.src = `${SCREENS}${t.url}?proto=1&theme=${S.theme}`;
  }
  const show = (k) => Object.entries(frames).forEach(([kk, f]) => f.classList.toggle('is-on', kk === k));

  /* scroll: R2 folds (hysteresis so a fast up-and-down never flickers) */
  function onScroll() {
    const y = scY(S.active);
    let st = S.st;
    if (y <= 4) st = 'full'; else if (S.st === 'full' && y > 24) st = 'cap';
    if (st === S.st) return;
    S.st = st; nav.o.st = st; nav.apply('morph');
  }
  let swapT = 0;
  function switchTo(k) {
    if (k === S.active) return;
    S.active = k;
    const y = scY(k);
    S.st = y <= 4 ? 'full' : 'cap'; nav.o.st = S.st;
    nav.setActive(k);
    clearTimeout(swapT);
    swapT = setTimeout(() => show(k), (reduced() ? 0 : 200) * (S.slow ? 4 : 1));   // M1: the nav answers first, then the page swaps
  }

  /* ---------- input: tap, long-press name, arrows, press scale ---------- */
  let tipT = 0, hideT = 0, longPress = false, toastT = 0;
  function wire() {
    const hideTips = () => nav.tabs.forEach((x) => x.classList.remove('is-tip'));
    nav.tabs.forEach((b) => {
      b.addEventListener('pointerdown', () => {
        b.classList.add('is-pressed'); clearTimeout(tipT); clearTimeout(hideT); longPress = false;
        tipT = setTimeout(() => { hideTips(); b.classList.add('is-tip'); longPress = true; }, 500);
      });
      ['pointerup', 'pointercancel', 'pointerleave'].forEach((ev) => b.addEventListener(ev, () => {
        b.classList.remove('is-pressed'); clearTimeout(tipT); clearTimeout(hideT); hideT = setTimeout(hideTips, 1500);
      }));
      b.addEventListener('contextmenu', (e) => e.preventDefault());
      b.addEventListener('click', () => {
        if (longPress) { longPress = false; return; }   // a long-press only names the tab
        const k = b.dataset.k;
        if (k === S.active) { const sc = scroller(k); if (sc) sc.scrollTo({ top: 0, behavior: reduced() ? 'auto' : 'smooth' }); return; }
        switchTo(k);
      });
      b.addEventListener('keydown', (e) => {
        const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
        if (!d) return;
        e.preventDefault();
        const n = TABS[(IDX[b.dataset.k] + d + TABS.length) % TABS.length].k;
        switchTo(n); nav.tabs[IDX[n]].focus();
      });
    });
    const s = nav.scan;
    s.addEventListener('pointerdown', (e) => {   // the glow starts under the finger
      const r = s.getBoundingClientRect(), dsc = s.querySelector('.r-disc');
      dsc.style.setProperty('--lg-press-x', `${((e.clientX - r.left) / r.width) * 100}%`); dsc.style.setProperty('--lg-press-y', `${((e.clientY - r.top) / r.height) * 100}%`);
      s.classList.add('is-pressed');
    });
    ['pointerup', 'pointercancel', 'pointerleave'].forEach((ev) => s.addEventListener(ev, () => s.classList.remove('is-pressed')));
    s.addEventListener('click', () => {
      const t = $('#toast'); t.textContent = 'Scan opens the scanner. It isn\'t in this preview.'; t.classList.add('is-on'); navEl.classList.add('has-snack');   // PRD §7: Scan hides while a toast shows
      clearTimeout(toastT); toastT = setTimeout(() => { t.classList.remove('is-on'); navEl.classList.remove('has-snack'); }, 2400);
    });
  }

  /* ---------- controls ---------- */
  const seg = (box, opts, cur, onPick) => {
    box.innerHTML = opts.map(([k, l]) => `<button type="button" class="px-seg__opt px-sl px-focusable" role="radio" aria-checked="${k === cur}" data-k="${k}">${I.tick}<span>${esc(l)}</span></button>`).join('');
    box.querySelectorAll('.px-seg__opt').forEach((o) => o.addEventListener('click', () => {
      box.querySelectorAll('.px-seg__opt').forEach((x) => x.setAttribute('aria-checked', x === o));
      onPick(o.dataset.k);
    }));
  };
  const why = () => { const v = VERSIONS[S.v]; $('#why-v').innerHTML = `<b>${v.title}.</b> ${v.line}<br><br><b>In Flutter:</b> ${v.flutter}`; };
  const pickV = (k) => {
    S.v = k; save(); why(); nav.o.v = k; nav.apply('morph'); strip(); Object.keys(frames).forEach(inject);
    document.querySelectorAll('[data-ctl="v"] .px-seg__opt').forEach((x) => x.setAttribute('aria-checked', x.dataset.k === k));
  };
  if (!['E1', 'S1', 'S2', 'S3'].includes(S.v)) S.v = 'S1';
  seg($('[data-ctl="v"]'), ['E1', 'S1', 'S2', 'S3'].map((k) => [k, VERSIONS[k].name]), S.v, pickV);
  seg($('[data-ctl="theme"]'), [['light', 'Light'], ['dark', 'Dark']], S.theme, (k) => {
    S.theme = k; save(); document.documentElement.dataset.theme = k;
    Object.keys(frames).forEach((kk) => { keep[kk] = scY(kk); load(kk); });
  });
  seg($('[data-ctl="w"]'), Object.entries(SIZES).map(([k, v]) => [k, v.name]), S.size, (k) => { S.size = k; save(); build(); });
  document.querySelectorAll('[data-icon]').forEach((el) => { el.innerHTML = I[el.dataset.icon]; });
  const slow = $('#slow'), rm = $('#rm');
  slow.checked = S.slow; rm.checked = S.rm;
  slow.addEventListener('change', () => { S.slow = slow.checked; nav.o.slow = S.slow; navEl.classList.toggle('is-slow', S.slow); save(); });
  const setRm = () => { nav.o.reduced = reduced(); navEl.classList.toggle('is-reduced', reduced()); };
  rm.addEventListener('change', () => { S.rm = rm.checked; save(); setRm(); });
  osReduce.addEventListener('change', setRm);
  $('#to-end').addEventListener('click', () => { const sc = scroller(S.active); if (sc) sc.scrollTo({ top: sc.scrollHeight, behavior: reduced() ? 'auto' : 'smooth' }); });
  $('#to-top').addEventListener('click', () => { const sc = scroller(S.active); if (sc) sc.scrollTo({ top: 0, behavior: reduced() ? 'auto' : 'smooth' }); });

  /* ---------- phone fit ---------- */
  function fit() {
    const box = $('#fit'), ph = $('#phone'), d = dims();
    const w = d.w + 40, h = d.h + 40;
    const avail = window.innerWidth > 960 ? window.innerWidth - 420 - 48 - 64 : window.innerWidth - 48;   // the stage column is sized by the phone, so measure the window
    const s = Math.min(1, avail / w, window.innerWidth > 960 ? Math.max(0.6, (window.innerHeight - 64) / h) : 1);
    ph.style.transform = `scale(${s})`;
    box.style.width = `${w * s}px`; box.style.height = `${h * s}px`;
  }

  /* ---------- the strip: each version at rest, same width ---------- */
  const STRIP_H = 184;
  const CELLS = [
    ['E1', 'Today · E1', 'Capsule pushed left, Scan on the row'],
    ['S1', 'S1 · Glass, Scan above', 'Full-width glass, labels, Orchid droplet; Scan 12 dp above the right end'],
    ['S2', 'S2 · Glass, Scan centred', 'Full-width glass, labels, Orchid droplet; Scan 12 dp above the centre'],
    ['S3', 'S3 · Glass, Scan on the edge', 'Full-width glass, labels, Orchid droplet; Scan half over the right end']
  ];
  function strip() {
    const d = dims(), box = $('#cells');
    const cell = ([v, t, s]) => `<figure class="n9-cell" data-v="${v}"><div class="n9-mini"><div class="n9-mini__in" style="width:${d.w}px;height:${STRIP_H}px"><div class="r-nav"></div></div></div>` +
      `<figcaption>${esc(t)}<span>${esc(s)}</span></figcaption></figure>`;
    box.innerHTML = `<div class="n9-cells">${CELLS.map(cell).join('')}</div>`;
    box.querySelectorAll('.n9-cell').forEach((c) => {
      const v = c.dataset.v;
      makeNav($('.r-nav', c), { v, W: d.w, H: STRIP_H, active: 'library', st: v === 'R2' ? 'full' : 'cap' });
    });
    fitStrip();
  }
  function fitStrip() {
    const d = dims();
    document.querySelectorAll('.n9-mini').forEach((m) => {
      const s = m.clientWidth / d.w;
      m.style.height = `${STRIP_H * s}px`;
      $('.n9-mini__in', m).style.transform = `scale(${s})`;
    });
  }
  addEventListener('resize', () => { fit(); fitStrip(); });

  /* ---------- go ---------- */
  document.documentElement.dataset.theme = S.theme;
  why(); build();
  TABS.forEach((t) => load(t.k));
  show(S.active);
})();

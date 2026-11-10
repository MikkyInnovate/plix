/* n007 · Look preview. Draws nav versions A, B and C over the real tab-root screens, switches the font and theme inside them,
   whitens Me, and checks Yoruba / Igbo / Hausa coverage by rendering. Preview only. */
(function () {
  'use strict';
  const I = window.PlixIcons;
  const $ = (s, r = document) => r.querySelector(s);
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;');

  /* ---------- geometry (402 x 874 screen, the locked nav grid from nav.css) ---------- */
  const W = 402, H = 874, BAR = 92;                 // full bar: from the screen's bottom edge to 8 above the capsule's top
  const M = 16, GAP = 8, SCAN = 56, CAP_H = 56, INS = 4, GEST = 16, ABOVE = 12;
  const CAP_W = W - M - GAP - SCAN - M;              // 306
  const SW = (CAP_W - 2 * INS) / 4, SH = 48;         // 74.5 x 48 slots
  const CAP_TOP = H - GEST - ABOVE - CAP_H;          // 790
  const SLOT_Y = CAP_TOP + INS;                      // 794: the slot row never moves vertically, so the fold reads as one horizontal gesture
  const BAR_TOP = H - BAR;                           // 782
  const SCAN_REST = { x: W - M - SCAN / 2, y: CAP_TOP + CAP_H / 2 };   // the folded Scan circle's centre (358, 818)
  const RAISED_Y = BAR_TOP + 4;                      // A and C: Scan's centre just under the bar's top edge, so it breaks it by 24

  const TABS = [
    { k: 'library', label: 'Library', off: 'navLibrary', on: 'navLibraryOn', url: 'S10-library/a-pile.html', scan: true, badge: 2 },
    { k: 'explore', label: 'Explore', off: 'navExplore', on: 'navExploreOn', url: 'S30-explore/a-pile.html', scan: true },
    { k: 'rank', label: 'Leaderboard', off: 'navRank', on: 'navRankOn', url: 'S50-top-contributors/index.html', scan: false },
    { k: 'me', label: 'Me', url: 'S60-me/index.html', scan: false }
  ];
  const IDX = Object.fromEntries(TABS.map((t, i) => [t.k, i]));
  const ME = { h: '@ifeoma', t: 'apricot', e: '🦒' };   // demo Tag, as data.js

  const VERSIONS = {
    A: { name: 'A · Raised', line: '<b>A · Raised Scan.</b> At rest Scan rises out of the bar\'s centre. Leave the top and the bar pulls in from both edges into the capsule while Scan arcs down to its circle on the right.',
      flutter: 'One <code>AnimationController</code> on a <code>SpringSimulation</code>, driven by a <code>ScrollController</code> listener; a <code>CustomMultiChildLayout</code> delegate lerps the four tab offsets and Scan\'s, and a <code>ShapeBorderClipper</code> lerps <code>RoundedRectangleBorder</code> to <code>StadiumBorder</code>.' },
    B: { name: 'B · Docked', line: '<b>B · Docked Scan.</b> At rest Scan is the bar\'s fifth slot, at the right end. Leave the top and the bar contracts left into the capsule; Scan stays where it is and its white circle pops in around it.',
      flutter: 'The same controller; <code>ClipRRect</code> with <code>RRect.lerp</code> for the bar, <code>Transform.translate</code> per tab, and Scan\'s disc in a <code>ScaleTransition</code> + <code>FadeTransition</code> on a delayed <code>Interval(0.3, 1)</code>.' },
    C: { name: 'C · Minimise', line: '<b>C · Minimise (iOS 26 style).</b> At rest Scan sits on the bar\'s right corner. Leave the top and the bar shrinks to a pill holding only the current tab; tap the pill for all four, scroll down and it shrinks again.',
      flutter: 'A three-state controller (full, capsule, pill) fed by <code>ScrollController.position.userScrollDirection</code>; the other tabs in a <code>FadeTransition</code>, the pill a <code>GestureDetector</code> that animates to the capsule. Flutter has no built-in minimising tab bar, so this one is custom either way.' }
  };

  /* ---------- fonts ---------- */
  const GF = 'https://fonts.googleapis.com/css2?family=Inter:opsz,wght@14..32,400..800&family=Geist:wght@400..800&family=Schibsted+Grotesk:wght@400..800&display=swap';
  const FONTS = [
    { k: 'plix', name: 'Plix Sans', note: 'Today. Onest + Noto Sans Ƙ/ƙ. Every letter is there, but the Yoruba tone marks over ẹ and ọ sit off-centre.',
      stack: '"Plix Sans", "Noto Sans", system-ui, sans-serif', link: null },
    { k: 'inter', name: 'Inter', gf: 'Inter', note: 'Even and quiet, drawn for screens; optical sizes tighten the big titles. Every test letter and tone mark is right.',
      stack: '"Inter", "Plix Sans", system-ui, sans-serif', link: 'https://fonts.google.com/specimen/Inter' },
    { k: 'schibsted', name: 'Schibsted Grotesk', gf: 'Schibsted Grotesk', note: 'Closest to Graphik\'s compact, newsy feel and the cleanest tone marks, but it has no ɓ or ɗ, so Hausa breaks.',
      stack: '"Schibsted Grotesk", "Plix Sans", system-ui, sans-serif', link: 'https://fonts.google.com/specimen/Schibsted+Grotesk' },
    { k: 'geist', name: 'Geist', gf: 'Geist', note: 'Sharp and a little wide, more developer tool than reading app. No ɓ or ɗ, so Hausa breaks.',
      stack: '"Geist", "Plix Sans", system-ui, sans-serif', link: 'https://fonts.google.com/specimen/Geist' }
  ];
  const CHECKED_ONLY = [{ k: 'hanken', name: 'Hanken Grotesk', gf: 'Hanken Grotesk' }, { k: 'instrument', name: 'Instrument Sans', gf: 'Instrument Sans' }];
  const LINES = [
    { k: 'yo', name: 'Yoruba', need: 'ẹ ọ ṣ with tone marks', text: 'Ọ̀jọ̀gbọ́n Adéṣínà · Ẹ̀kọ́ · Ọ̀ṣun · Ìbàdàn' },
    { k: 'ig', name: 'Igbo', need: 'ị ọ ụ ṅ', text: 'Ụmụahịa · Ọnịcha · Nnamdị · ṅụọ mmiri' },
    { k: 'ha', name: 'Hausa', need: 'ɓ ɗ ƙ Ƙ', text: 'Ƙasim · ɗalibi · ɓera · ƙasa · Ɗanladi' }
  ];
  const MARK_PAIRS = [['ẹ́', 'é'], ['ọ̀', 'ò'], ['Ọ̀', 'Ò']];

  /* ---------- state ---------- */
  const S = { v: 'B', font: 'plix', theme: 'light', slow: false, white: true, active: 'me', st: 'full', capAnchor: 0 };
  try { const saved = JSON.parse(localStorage.getItem('n007') || '{}'); ['v', 'font', 'theme', 'slow', 'white'].forEach((k) => { if (k in saved) S[k] = saved[k]; }); } catch (e) { /* private mode */ }
  const save = () => { try { localStorage.setItem('n007', JSON.stringify({ v: S.v, font: S.font, theme: S.theme, slow: S.slow, white: S.white })); } catch (e) { /* ignore */ } };
  const reduce = matchMedia('(prefers-reduced-motion: reduce)');

  /* springs as CSS linear() curves (critically damped for the morph; a little bounce only on B's Scan pop) */
  function spring(zeta, response, dur = 0.5, n = 48) {
    const w = (2 * Math.PI) / response, pts = [];
    for (let i = 0; i <= n; i++) {
      const t = (i / n) * dur;
      let x;
      if (zeta >= 1) x = 1 - (1 + w * t) * Math.exp(-w * t);
      else { const wd = w * Math.sqrt(1 - zeta * zeta); x = 1 - Math.exp(-zeta * w * t) * (Math.cos(wd * t) + ((zeta * w) / wd) * Math.sin(wd * t)); }
      pts.push(+x.toFixed(4));
    }
    pts[n] = 1;
    return `linear(${pts.join(', ')})`;
  }
  if (CSS.supports('transition-timing-function', 'linear(0, 1)')) {
    const root = document.documentElement.style;
    root.setProperty('--n7-spring', spring(1, 0.42));
    root.setProperty('--n7-spring-y', spring(1, 0.3));
    root.setProperty('--n7-spring-pop', spring(0.7, 0.36));
  }

  /* ---------- nav DOM ---------- */
  const nav = $('#nav'), screen = $('#screen');
  nav.innerHTML = `<div class="n7-shade" aria-hidden="true"><div class="n7-surf" id="surf"><i class="n7-fill"></i><i class="n7-fill n7-fill--fold"></i><i class="n7-hair"></i></div></div>
    <span class="n7-lens" aria-hidden="true"></span>
    <div role="tablist" aria-label="Main">${TABS.map((t) => {
      const glyph = t.k === 'me' ? `<span class="n7-me" data-tag="${ME.t}">${ME.e}</span>`
        : `<span class="n7-g n7-g--off">${I[t.off]}</span><span class="n7-g n7-g--on">${I[t.on]}</span>`;
      const badge = t.badge ? `<span class="px-badge" aria-hidden="true">${t.badge}</span>` : '';
      return `<button class="n7-tab" type="button" role="tab" data-k="${t.k}"><span class="n7-ico" aria-hidden="true">${glyph}</span>${badge}</button>`;
    }).join('')}</div>
    <div class="n7-scanx"><div class="n7-scany"><button class="n7-scan" type="button" aria-label="Scan"><span class="n7-disc" aria-hidden="true"></span><span class="n7-scan-in">${I.scan}</span></button></div></div>`;
  const surf = $('#surf'), lens = $('.n7-lens', nav), hair = $('.n7-hair', nav), foldFill = $('.n7-fill--fold', nav);
  const tabEls = [...nav.querySelectorAll('.n7-tab')], scanX = $('.n7-scanx', nav), scanY = $('.n7-scany', nav), scanBtn = $('.n7-scan', nav), disc = $('.n7-disc', nav);

  const tabName = (t) => t.label + (t.badge ? `, ${t.badge} new` : '') + (t.k === 'me' ? `, ${ME.h}` : '');

  /* every state as targets: clip insets of the 402 x 92 surface, a position per tab, the lens, Scan */
  function targets() {
    const v = S.v, st = S.st, a = IDX[S.active], scanOn = TABS[a].scan;
    const tabs = TABS.map((_, i) => ({ x: M + INS + i * SW, y: SLOT_Y, o: 1, s: 1 }));
    const even = (cols, at) => { const cw = W / cols; at.forEach((c, i) => { tabs[i].x = c * cw + (cw - SW) / 2; }); };
    let clip, scan = { x: SCAN_REST.x, y: SCAN_REST.y, disc: 1 };
    const capClip = [CAP_TOP - BAR_TOP, W - M - CAP_W, H - CAP_TOP - CAP_H, M, CAP_H / 2];
    if (st === 'full') {
      clip = [0, 0, 0, 0, 0];
      if (v === 'A') { if (scanOn) even(5, [0, 1, 3, 4]); else even(4, [0, 1, 2, 3]); scan = { x: W / 2, y: RAISED_Y, disc: 1 }; }
      if (v === 'B') { if (scanOn) { even(5, [0, 1, 2, 3]); scan = { x: W - W / 10, y: SLOT_Y + SH / 2, disc: 0 }; } else even(4, [0, 1, 2, 3]); }
      if (v === 'C') {
        if (scanOn) { const cw = (W - M - SCAN) / 4; tabs.forEach((t, i) => { t.x = i * cw + (cw - SW) / 2 + INS; }); } else even(4, [0, 1, 2, 3]);
        scan = { x: SCAN_REST.x, y: RAISED_Y, disc: 1 };
      }
    } else if (st === 'mini') {
      clip = [capClip[0], W - M - SW - 2 * INS, capClip[2], M, CAP_H / 2];
      tabs.forEach((t, i) => { if (i === a) t.x = M + INS; else { t.o = 0; t.s = 0.9; } });
    } else clip = capClip;
    return { clip, tabs, lens: { x: tabs[a].x, y: SLOT_Y }, scan, scanOn, full: st === 'full' };
  }

  let last = null;
  function apply(cause = 'morph') {
    const t = targets();
    const moved = !last || JSON.stringify(t.tabs) !== JSON.stringify(last.tabs) || t.clip.join() !== last.clip.join();
    nav.classList.toggle('is-switch', cause === 'switch' && !moved);
    if (last && last.full !== t.full) nav.classList.toggle('is-folding', !t.full);
    nav.dataset.v = S.v; nav.dataset.state = S.st;
    const [ct, cr, cb, cl, rad] = t.clip;
    surf.style.clipPath = `inset(${ct}px ${cr}px ${cb}px ${cl}px round ${rad}px)`;
    hair.style.opacity = t.full ? 1 : 0;
    foldFill.style.opacity = t.full ? 0 : 1;
    t.tabs.forEach((p, i) => {
      const b = tabEls[i], tab = TABS[i], sel = tab.k === S.active, hidden = p.o === 0;
      b.style.transform = `translate(${p.x}px, ${p.y}px) scale(${p.s})`;
      b.style.opacity = p.o;
      if (!hidden && b.classList.contains('is-hidden')) b.classList.add('is-showing'); else if (hidden || moved) b.classList.remove('is-showing');
      b.classList.toggle('is-hidden', hidden);
      b.style.setProperty('--n7-i', Math.abs(i - IDX[S.active]));
      b.setAttribute('aria-selected', sel);
      b.tabIndex = sel ? 0 : -1;
      if (hidden) b.setAttribute('aria-hidden', 'true'); else b.removeAttribute('aria-hidden');
      const mini = S.st === 'mini' && sel;
      b.setAttribute('aria-label', mini ? `${tabName(tab)}. Show all tabs` : tabName(tab));
      if (mini) b.setAttribute('aria-expanded', 'false'); else b.removeAttribute('aria-expanded');
    });
    lens.style.transform = `translate(${t.lens.x}px, ${t.lens.y}px)`;
    scanX.style.transform = `translateX(${t.scan.x - SCAN / 2}px)`;
    scanY.style.transform = `translateY(${t.scan.y - SCAN / 2}px)`;
    const popping = t.scan.disc === 1 && last && last.scan.disc === 0;
    disc.classList.toggle('is-pop', popping);
    disc.style.setProperty('--n7-lift', t.scan.disc);
    disc.style.transform = t.scan.disc ? 'none' : 'scale(0.86)';
    scanBtn.classList.toggle('is-gone', !t.scanOn);
    scanBtn.tabIndex = t.scanOn ? 0 : -1;
    if (t.scanOn) scanBtn.removeAttribute('aria-hidden'); else scanBtn.setAttribute('aria-hidden', 'true');
    if (reduce.matches && last && moved && cause !== 'init') nav.animate([{ opacity: 0 }, { opacity: 1 }], { duration: 150 * (S.slow ? 4 : 1), easing: 'linear' });
    last = t;
  }

  function setState(st, cause = 'morph') { if (st === S.st) return; S.st = st; apply(cause); }

  /* ---------- the four real screens ---------- */
  const SCREENS = '../../../UI_Screens/';
  const frames = {};
  const scY = (k) => { const d = frames[k]?.contentDocument; const sc = d && d.querySelector('.scroll'); return sc ? sc.scrollTop : 0; };
  const keep = {};

  function frameCss(k) {
    const f = FONTS.find((x) => x.k === S.font);
    let css = `html:root { --plix-font-sans: ${f.stack}; }
      /* the screen's own nav, Scan and gesture band: the preview draws its own over them */
      .app-bottom, .pn-scan, [data-fab] { display: none !important; }
      body.app .app-pad { height: calc(${BAR}px + var(--plix-space-6)) !important; }
      body.app .app-snack { bottom: calc(${BAR}px + var(--plix-space-6)) !important; }
      body.app.has-dock .app-dock { padding-bottom: ${BAR - 8}px; }`;
    if (k === 'me' && S.white) css += `
      /* Me, all white: one ground (dark: the base surface); groups split by space and hairlines, never a grey panel */
      body.app, body.app .app-main, body.app .scroll, body.app .app-status, body.app .px-appbar { background: var(--plix-background) !important; }
      body.app .scroll .px-row, body.app .scroll .px-set, body.app .scroll .s3-group, body.app .scroll .px-stats, body.app .scroll .px-profile { background: transparent !important; }
      body.app .scroll .s3-group { position: relative; }
      body.app .scroll .s3-group::after { content: ""; position: absolute; left: var(--plix-inset-screen); right: var(--plix-inset-screen); bottom: 0; height: var(--plix-border-hairline); background: var(--plix-line); }`;
    return css;
  }
  function inject(k) {
    const d = frames[k]?.contentDocument;
    if (!d || !d.head) return;
    let ln = d.getElementById('n7-gf');
    if (!ln && S.font !== 'plix') { ln = d.createElement('link'); ln.id = 'n7-gf'; ln.rel = 'stylesheet'; ln.href = GF; d.head.appendChild(ln); }
    let st = d.getElementById('n7-css');
    if (!st) { st = d.createElement('style'); st.id = 'n7-css'; d.head.appendChild(st); }
    st.textContent = frameCss(k);
  }
  function load(k) {
    const t = TABS[IDX[k]];
    let f = frames[k];
    if (!f) {
      f = document.createElement('iframe');
      f.className = 'n7-page'; f.title = `${t.label} screen`; f.dataset.k = k;
      screen.insertBefore(f, nav);
      frames[k] = f;
      f.addEventListener('load', () => {
        inject(k);
        const d = f.contentDocument, sc = d && d.querySelector('.scroll');
        if (!sc) return;
        if (keep[k]) sc.scrollTop = keep[k];
        sc.addEventListener('scroll', () => { if (k === S.active) onScroll(); }, { passive: true });
        if (k === S.active) onScroll(true);
      });
    }
    f.src = `${SCREENS}${t.url}?proto=1&theme=${S.theme}`;
  }

  /* ---------- scroll: hysteresis so a fast up-and-down never flickers ---------- */
  function onScroll(init) {
    const y = scY(S.active);
    if (y <= 4) return setState('full', init ? 'init' : 'morph');
    if (S.st === 'full' && y > 24) { S.capAnchor = y; return setState(S.v === 'C' ? 'mini' : 'cap'); }
    if (S.v === 'C' && S.st === 'cap') { if (y < S.capAnchor) S.capAnchor = y; else if (y > S.capAnchor + 24) setState('mini'); }
    if (S.v !== 'C' && S.st === 'mini') setState('cap');
  }

  function show(k) { Object.entries(frames).forEach(([kk, f]) => f.classList.toggle('is-on', kk === k)); }
  let swapT = 0;
  function switchTo(k) {
    if (k === S.active) return;
    S.active = k;
    const y = scY(k);
    const st = y <= 4 ? 'full' : S.v === 'C' ? (S.st === 'cap' ? 'cap' : 'mini') : 'cap';
    if (st !== S.st) { S.st = st; S.capAnchor = y; apply('morph'); } else apply('switch');
    clearTimeout(swapT);
    swapT = setTimeout(() => show(k), (reduce.matches ? 0 : 200) * (S.slow ? 4 : 1));   // M1: the lens slides first, then the tab shows
  }

  /* ---------- input ---------- */
  tabEls.forEach((b) => {
    b.addEventListener('click', () => {
      const k = b.dataset.k;
      if (S.st === 'mini') { if (k === S.active) { S.capAnchor = scY(k); setState('cap'); } return; }
      if (k === S.active) { const sc = frames[k]?.contentDocument?.querySelector('.scroll'); if (sc) sc.scrollTo({ top: 0, behavior: reduce.matches ? 'auto' : 'smooth' }); return; }
      switchTo(k);
    });
    b.addEventListener('keydown', (e) => {
      const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
      if (!d || S.st === 'mini') return;
      e.preventDefault();
      const n = TABS[(IDX[b.dataset.k] + d + TABS.length) % TABS.length].k;
      switchTo(n); tabEls[IDX[n]].focus();
    });
  });
  const press = (el, on) => el && el.classList.toggle('is-pressed', on);
  nav.addEventListener('pointerdown', (e) => press(e.target.closest('.n7-tab, .n7-scan'), true));
  ['pointerup', 'pointercancel', 'pointerleave', 'pointerout'].forEach((ev) => nav.addEventListener(ev, (e) => press(e.target.closest && e.target.closest('.n7-tab, .n7-scan'), false)));
  let toastT = 0;
  scanBtn.addEventListener('click', () => {
    const t = $('#toast'); t.textContent = 'Scan opens the scanner. It isn\'t in this preview.'; t.classList.add('is-on');
    clearTimeout(toastT); toastT = setTimeout(() => t.classList.remove('is-on'), 2400);
  });

  /* ---------- controls ---------- */
  const seg = (box, opts, cur, onPick) => {
    box.innerHTML = opts.map(([k, l]) => `<button type="button" class="px-seg__opt px-sl px-focusable" role="radio" aria-checked="${k === cur}" data-k="${k}">${I.tick}<span>${esc(l)}</span></button>`).join('');
    box.querySelectorAll('.px-seg__opt').forEach((o) => o.addEventListener('click', () => {
      box.querySelectorAll('.px-seg__opt').forEach((x) => x.setAttribute('aria-checked', x === o));
      onPick(o.dataset.k);
    }));
  };
  const why = () => { $('#why-v').innerHTML = `${VERSIONS[S.v].line}<br><br><b>In Flutter:</b> ${VERSIONS[S.v].flutter}`; };
  seg($('[data-ctl="v"]'), Object.entries(VERSIONS).map(([k, v]) => [k, v.name]), S.v, (k) => {
    S.v = k; save(); why();
    const y = scY(S.active);
    S.st = y <= 4 ? 'full' : k === 'C' ? 'mini' : 'cap';
    S.capAnchor = y;
    apply('morph');
  });
  seg($('[data-ctl="theme"]'), [['light', 'Light'], ['dark', 'Dark']], S.theme, (k) => { S.theme = k; save(); setTheme(); });
  document.querySelectorAll('[data-icon]').forEach((el) => { el.innerHTML = I[el.dataset.icon]; });
  const slow = $('#slow'), white = $('#white');
  slow.checked = S.slow; white.checked = S.white;
  slow.addEventListener('change', () => { S.slow = slow.checked; nav.classList.toggle('is-slow', S.slow); save(); });
  white.addEventListener('change', () => { S.white = white.checked; inject('me'); save(); });
  nav.classList.toggle('is-slow', S.slow);

  $('#fonts').innerHTML = FONTS.map((f) => `<label class="px-check px-check--top"><input type="radio" name="font" class="px-check__input" value="${f.k}"${f.k === S.font ? ' checked' : ''}>` +
    `<span class="px-check__box px-check__box--radio"></span><span class="px-check__text"><span class="n7-fname" data-font="${f.k}">${esc(f.name)}</span>` +
    `<span class="px-check__helper">${esc(f.note)}${f.link ? ` <a class="n7-link" href="${f.link}" target="_blank" rel="noopener">Specimen</a>` : ''}</span></span></label>`).join('') +
    `<p class="n7-hint" style="margin-top: var(--plix-space-4)">Pocket's UI font is Graphik (Commercial Type, 2009), a paid licence, so it isn't loaded here. <a class="n7-link" href="https://medium.com/pocket-design/reading-types-deserve-the-best-type-for-reading-c348753b070b" target="_blank" rel="noopener">Pocket's post on it</a>. All four fonts above are free under the OFL.</p>`;
  document.querySelectorAll('[data-font]').forEach((el) => { el.style.fontFamily = FONTS.find((f) => f.k === el.dataset.font).stack; });
  document.querySelectorAll('input[name="font"]').forEach((r) => r.addEventListener('change', () => {
    S.font = r.value; save(); Object.keys(frames).forEach(inject); renderCov();
  }));

  function setTheme() {
    document.documentElement.dataset.theme = S.theme;
    Object.keys(frames).forEach((k) => { keep[k] = scY(k); load(k); });
  }

  /* ---------- phone fit ---------- */
  function fit() {
    const box = $('#fit'), ph = $('#phone');
    const w = 402 + 40, h = 874 + 40;
    const avail = Math.min(box.parentElement.clientWidth, window.innerWidth - 32);
    const s = Math.min(1, avail / w, window.innerWidth > 960 ? Math.max(0.6, (window.innerHeight - 64) / h) : 1);
    ph.style.transform = `scale(${s})`;
    box.style.width = `${w * s}px`; box.style.height = `${h * s}px`;
  }
  addEventListener('resize', fit);

  /* ---------- coverage, by rendering ---------- */
  const ALL_TEXT = [...new Set([...LINES.map((l) => l.text).join(''), ...MARK_PAIRS.flat().join('')])].join('');
  const seg8 = new Intl.Segmenter('en', { granularity: 'grapheme' });
  const graphemes = (s) => [...seg8.segment(s)].map((x) => x.segment);
  const cv = document.createElement('canvas'); cv.width = cv.height = 140;
  const cx = cv.getContext('2d', { willReadFrequently: true });
  const draw = (fam, fb, s) => { cx.clearRect(0, 0, 140, 140); cx.font = `400 72px "${fam}", ${fb}`; cx.fillText(s, 28, 100); return cx.getImageData(0, 0, 140, 140).data; };
  const diff = (a, b, rows = 140) => { let d = 0; for (let i = 3; i < rows * 140 * 4; i += 4) if (Math.abs(a[i] - b[i]) > 40) d++; return d; };
  const COV = {};
  async function covFamily(f) {
    if (f.k === 'plix') { await document.fonts.load('400 48px "Plix Sans"', ALL_TEXT); return 'Plix Sans'; }
    const css = await (await fetch(`https://fonts.googleapis.com/css2?family=${f.gf.replace(/ /g, '+')}:wght@400&text=${encodeURIComponent(ALL_TEXT)}`)).text();
    const url = (css.match(/url\(([^)]+)\)/) || [])[1];
    if (!url) throw new Error('no font file');
    const face = new FontFace(`n7cov-${f.k}`, `url(${url})`, { weight: '400' });
    await face.load(); document.fonts.add(face);
    return `n7cov-${f.k}`;
  }
  async function check(f) {
    const fam = await covFamily(f);
    const miss = {};
    LINES.forEach((l) => { miss[l.k] = [...new Set(graphemes(l.text).filter((g) => g.trim() && g !== '·' && diff(draw(fam, 'monospace', g), draw(fam, 'serif', g)) > 0))]; });
    const marksTestable = MARK_PAIRS.every((p) => p.every((g) => diff(draw(fam, 'monospace', g), draw(fam, 'serif', g)) === 0));
    const markOff = marksTestable ? Math.max(...MARK_PAIRS.map(([a, b]) => diff(draw(fam, 'monospace', a), draw(fam, 'monospace', b), 96))) : null;
    COV[f.k] = { fam, miss, marks: markOff === null ? 'missing' : markOff > 80 ? 'off' : 'ok' };
  }
  const OK = () => I.tick;
  function renderCov() {
    const f = FONTS.find((x) => x.k === S.font), c = COV[f.k];
    $('#cov-font').textContent = f.name;
    $('#cov-lines').innerHTML = LINES.map((l) => {
      const miss = c ? c.miss[l.k] : [];
      const line = graphemes(l.text).map((g) => (miss.includes(g) ? `<span class="n7-miss">${esc(g)}</span>` : esc(g))).join('');
      const v = !c ? '<span class="n7-verdict">Checking…</span>'
        : miss.length ? `<span class="n7-verdict is-bad">Missing ${esc(miss.join(' '))}</span>`
          : l.k === 'yo' && c.marks === 'off' ? '<span class="n7-verdict is-bad">Tone marks off-centre</span>'
            : `<span class="n7-verdict is-ok">${OK()}Sets in full</span>`;
      return `<div class="n7-lang"><div class="n7-lang__name"><span>${l.name} · ${esc(l.need)}</span>${v}</div>` +
        `<p class="n7-lang__line" lang="${l.k}" style="font-family: ${c ? `'${c.fam}'` : 'inherit'}, monospace">${line}</p></div>`;   // lint-ok: the coverage face, then monospace so a missing letter shows
    }).join('');
    $('#cov-table tbody').innerHTML = [...FONTS, ...CHECKED_ONLY].map((x) => {
      const r = COV[x.k];
      if (!r) return `<tr><td>${esc(x.name)}</td><td colspan="4">Checking…</td></tr>`;
      const cell = (k) => r.miss[k].length ? `<td class="is-bad">No ${esc(r.miss[k].filter((g) => [...g].length === 1).slice(0, 4).join(' ') || r.miss[k][0])}</td>` : '<td class="is-ok">Full</td>';
      const mk = r.marks === 'ok' ? '<td class="is-ok">Right</td>' : r.marks === 'off' ? '<td class="is-bad">Off-centre</td>' : '<td class="is-bad">Can\'t set</td>';
      return `<tr class="${x.k === S.font ? 'is-on' : ''}"><td>${esc(x.name)}</td>${cell('yo')}${cell('ig')}${cell('ha')}${mk}</tr>`;
    }).join('');
  }

  /* ---------- go ---------- */
  why(); fit();
  document.documentElement.dataset.theme = S.theme;
  TABS.forEach((t) => load(t.k));
  show(S.active);
  apply('init');
  renderCov();
  Promise.all([...FONTS, ...CHECKED_ONLY].map((f) => check(f).catch(() => { COV[f.k] = null; }))).then(() => { renderCov(); document.body.dataset.cov = 'done'; });
})();

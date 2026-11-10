/* Plix · nav round 3 (2026-11-05) · the iOS tab bar from Mikky's refs (refs-mikky/refs.md: ref 4 = T1/T2, ref 3 = T3, Mikky's pick).
   NavR3.bottom({ t: 1|2|3, active, guest, badge, dot, scan, scanKind, pressed, live }) -> HTML string, gesture handle included.
   NavR3.mount(el, { t, m: 1|2|3, active, guest, badge, dot, slow, reduce, onTab, onScan }) -> a live controller for the tab-switch demo.
   Geometry (T3, 360 dp): capsule 256 x 64, inner padding 4 on every side = lens inset; 4 equal slots of 62 x 56; the lens is one slot.
   The lens and the travelling disc sit on a track inside the padding and move by translateX(index x 100%) of their own slot width.
   Icon-only (io): capsule 264 x 56, inset 4, slots 64 x 48, no visible labels (aria-label + long-press tooltip).
   Motion: M1 Slide · M2 Liquid stretch · M3 Quiet. Transform and opacity only; colour is the only thing reduced motion keeps. */
(function () {
  'use strict';
  const I = window.PlixNavIcons;
  const H = window.PlixHG || {}, H_S = window.PlixHG_SCALE || {};
  const PH = window.PlixPH || { reg: {}, fill: {} };   /* Phosphor pass (ph-icons.js): Regular at rest, Fill active */
  const ME = { t: 'apricot', e: '🦒', h: '@ifeoma' };
  const TABS = [
    { k: 'library', label: 'Library', ic: 'library' },
    { k: 'explore', label: 'Explore', ic: 'explore' },
    { k: 'rank', label: 'Leaderboard', alt: 'Ranks', ic: 'rank' },
    { k: 'me', label: 'Me', ic: 'me' }
  ];
  const IDX = Object.fromEntries(TABS.map((t, i) => [t.k, i]));
  const badgeText = (n) => (n > 99 ? '99+' : String(n));
  const gesture = '<div class="app-gesture" aria-hidden="true"><i></i></div>';

  function tab(t, o) {
    const sel = o.active === t.k;
    const tagMe = t.k === 'me' && !o.guest;
    const label = t.k === 'rank' && o.ranks ? t.alt : t.label;
    /* T1/T2: filled at rest (ref 4). T3: outline at rest, filled white in the Orchid disc when selected (icons.md §4). */
    /* ic 1|2|3 (I1 Disc, I2 Tint, I3 iOS weight): stock Hugeicons stroke glyphs (hg-icons.js), the same glyph at rest and active */
    /* o.g (glyph picker): optional { library|explore|rank|me|scan: { svg, s } } overrides per key; defaults to hg-icons.js */
    const gsvg = (k) => (o.g && o.g[k] ? o.g[k].svg : H[k]);
    const hg = (k) => `style="--s:${o.g && o.g[k] ? o.g[k].s : H_S[k]}"`;
    const glyph = tagMe
      ? `<span class="r3-me" data-tag="${ME.t}">${ME.e}</span>`
      : o.ph
        ? `<span class="r3-g r3-g--off">${PH.reg[t.k]}</span><span class="r3-g r3-g--on">${PH.fill[t.k]}</span>`   /* ph: no disc; the Fill glyph turns Orchid on the glass lens */
      : o.ic
        ? `<span class="r3-disc"></span><span class="r3-g r3-g--off" ${hg(t.k)}>${gsvg(t.k)}</span><span class="r3-g r3-g--on" ${hg(t.k)}>${gsvg(t.k)}</span>`
        : `<span class="r3-disc"></span><span class="r3-g r3-g--off">${I[o.t === 3 ? t.ic : t.ic + 'On']}</span><span class="r3-g r3-g--on">${I[t.ic + 'On']}</span>`;
    let extra = '', sr = '';
    if (t.k === 'library' && o.badge && !o.guest) { extra = `<span class="px-badge r3-badge">${badgeText(o.badge)}</span>`; sr = `, ${o.badge > 99 ? 'more than 99' : o.badge} new`; }
    if (t.k === 'me' && o.dot && !o.guest) { extra = '<span class="px-badge px-badge--dot r3-badge"></span>'; sr = ', publication status changed'; }
    const vis = o.io ? `<span class="r3-tip" aria-hidden="true">${t.label}</span>` : `<span class="r3-label" aria-hidden="true">${label}</span>`;
    const slotBadge = (o.ic || o.ph) && extra && !(t.k === 'me');   /* ic: the count pins to the slot's top-right, clear of the disc */
    return `<button class="r3-tab${o.pressed === t.k ? ' is-pressed' : ''}${tagMe ? ' is-tag' : ''}${o.tip === t.k ? ' is-tip' : ''}" type="button" role="tab" data-nav="${t.k}" aria-selected="${sel}" tabindex="${sel ? 0 : -1}" aria-label="${label}${tagMe ? `, ${ME.h}` : ''}${sr}">
      <span class="r3-ico" aria-hidden="true">${glyph}${slotBadge ? '' : extra}</span>${slotBadge ? extra.replace('class="px-badge r3-badge"', 'class="px-badge r3-badge r3-badge--slot" aria-hidden="true"') : ''}${vis}</button>`;
  }

  function bottom(opts) {
    const o = Object.assign({ t: 3, active: 'library', guest: false, badge: 2, dot: true, scan: true, scanKind: 'scan', pressed: null, live: false, ranks: false, io: false, tip: null, ic: 0, g: null, ph: 0, edge: 0 }, opts);
    const i = IDX[o.active];
    const label = o.scanKind === 'add' ? 'Add pages' : 'Scan';
    const scanBtn = `<button class="r3-scan${o.pressed === 'scan' ? ' is-pressed' : ''}${o.scan ? '' : ' is-gone'}" type="button" data-fab aria-label="${label}"${o.scan ? '' : ' aria-hidden="true" tabindex="-1"'}>${o.ph ? `<span class="r3-g">${PH.reg[o.scanKind === 'add' ? 'addPages' : 'scan']}</span>` : o.ic ? (o.scanKind !== 'add' && o.g && o.g.scan ? `<span class="r3-g" style="--s:${o.g.scan.s}">${o.g.scan.svg}</span>` : `<span class="r3-g" style="--s:${H_S[o.scanKind === 'add' ? 'addPages' : 'scan']}">${H[o.scanKind === 'add' ? 'addPages' : 'scan']}</span>`) : I[o.scanKind === 'add' ? 'stack' : 'scanOn']}</button>`;
    const scan = o.scan || o.live ? scanBtn : '';
    const tagActive = o.active === 'me' && !o.guest;
    const track = `<div class="r3-track${tagActive ? ' on-tag' : ''}" aria-hidden="true"><span class="r3-lens"></span><span class="r3-rail"><span class="r3-rail__disc"></span><span class="r3-rail__sp"></span></span></div>`;
    const tabs = TABS.map((t) => tab(t, o)).join('');
    return `<div class="r3 r3--t${o.t}${o.io ? ' r3--io' : ''}${o.ic ? ` r3--hg r3--i${o.ic}` : ''}${o.ph ? ` r3--ph r3--g${o.ph}` : ''}${o.edge ? ` r3--e${o.edge}` : ''}"><div class="r3-row${o.scan || o.live ? '' : ' no-scan'}"><nav class="r3-cap" role="tablist" aria-label="Main" style="--i:${i}">${track}${tabs}</nav>${scan}</div>${gesture}</div>`;
  }

  /* ---------- live controller ---------- */
  function mount(el, opts) {
    const o = Object.assign({ t: 3, m: 1, active: 'library', guest: false, badge: 2, dot: true, slow: false, reduce: false, onTab: null, onScan: null }, opts);
    const scanOn = (k) => k === 'library' || k === 'explore';
    el.innerHTML = bottom(Object.assign({}, o, { scan: scanOn(o.active), live: true }));
    const root = el.querySelector('.r3');
    const cap = root.querySelector('.r3-cap');
    const track = cap.querySelector('.r3-track');
    const lens = cap.querySelector('.r3-lens');
    const rail = cap.querySelector('.r3-rail');
    const scan = root.querySelector('.r3-scan');
    const k = o.slow ? 4 : 1;                       /* 0.25x slow motion */
    root.classList.add(`r3--m${o.m}`, 'is-live');
    root.style.setProperty('--r3-k', k);
    const mq = window.matchMedia('(prefers-reduced-motion: reduce)');
    const reduced = () => o.reduce || mq.matches;
    if (o.reduce) root.classList.add('is-rm');
    let cur = IDX[o.active];

    /* M2: the lens stretches toward the target, then settles. WAAPI from wherever it is now, so a fast tap retargets with no jump. */
    const DUR = 260;                                /* token request: motion.nav-lens-travel (interim) */
    const EASE = 'cubic-bezier(0.2, 0, 0, 1)';      /* = --plix-motion-state-change-easing */
    function nowTransform(node) { const t = getComputedStyle(node).transform; return t === 'none' ? 'translateX(0px) scaleX(1)' : t; }
    function stretch(from, to) {
      const slot = track.getBoundingClientRect().width / 4;
      const m = new DOMMatrixReadOnly(nowTransform(lens) === 'translateX(0px) scaleX(1)' ? undefined : getComputedStyle(lens).transform);
      const x0 = m.e, s0 = m.a;                      /* current left edge and width factor */
      const x1 = to * slot;
      const left0 = x0, right0 = x0 + slot * s0;
      const left1 = x1, right1 = x1 + slot;
      /* at 45%: the leading edge has almost arrived, the trailing edge has only begun to follow */
      const lead = 0.85, trail = 0.3;
      const right = x1 >= x0 ? right0 + (right1 - right0) * lead : right0 + (right1 - right0) * trail;
      const left = x1 >= x0 ? left0 + (left1 - left0) * trail : left0 + (left1 - left0) * lead;
      const mid = { transform: `translateX(${left}px) scaleX(${Math.max(1, (right - left) / slot)})`, offset: 0.45 };
      lens.getAnimations().forEach((a) => a.cancel());
      return lens.animate([{ transform: `translateX(${x0}px) scaleX(${s0})` }, mid, { transform: `translateX(${x1}px) scaleX(1)` }], { duration: DUR * k, easing: EASE });
    }
    function glide(node, to) {
      const from = nowTransform(node);
      const slot = track.getBoundingClientRect().width / 4;
      node.getAnimations().forEach((a) => a.cancel());
      return node.animate([{ transform: from }, { transform: `translateX(${to * slot}px)` }], { duration: DUR * k, easing: EASE });
    }

    function select(key) {
      const next = IDX[key];
      if (next === undefined) return;
      const tagActive = key === 'me' && !o.guest;
      cap.querySelectorAll('.r3-tab').forEach((b) => { const on = b.dataset.nav === key; b.setAttribute('aria-selected', on); b.tabIndex = on ? 0 : -1; });
      track.classList.toggle('on-tag', tagActive);
      if (o.m === 2 && !reduced() && next !== cur) {
        /* read the in-flight positions first, then move the base value under them */
        stretch(cur, next); glide(rail, next);
      }
      cap.style.setProperty('--i', next);
      const showScan = scanOn(key);
      scan.classList.toggle('is-gone', !showScan);
      if (showScan) { scan.removeAttribute('aria-hidden'); scan.tabIndex = 0; } else { scan.setAttribute('aria-hidden', 'true'); scan.tabIndex = -1; }
      cur = next;
      o.onTab && o.onTab(key);
    }

    /* press: the tapped slot scales to 0.96 while held (pointer events, so it works on touch too) */
    /* icon-only: long-press (500 ms, Android's tooltip timing) shows the name; it hides 1.5 s after release */
    let tipT = 0, hideT = 0, longPress = false;
    const hideTips = () => cap.querySelectorAll('.r3-tab.is-tip').forEach((x) => x.classList.remove('is-tip'));
    cap.querySelectorAll('.r3-tab').forEach((b) => {
      b.addEventListener('pointerdown', () => { b.classList.add('is-pressed'); clearTimeout(tipT); clearTimeout(hideT); longPress = false; if (o.io) tipT = setTimeout(() => { hideTips(); b.classList.add('is-tip'); longPress = true; }, 500); });
      ['pointerup', 'pointerleave', 'pointercancel'].forEach((ev) => b.addEventListener(ev, () => { b.classList.remove('is-pressed'); clearTimeout(tipT); clearTimeout(hideT); hideT = setTimeout(hideTips, 1500); }));
      b.addEventListener('contextmenu', (e) => { if (o.io) e.preventDefault(); });
      b.addEventListener('click', () => { if (longPress) { longPress = false; return; } select(b.dataset.nav); }); /* a long-press only names the tab, like Android */
      b.addEventListener('keydown', (e) => {
        const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
        if (!d) return;
        e.preventDefault();
        const n = TABS[(IDX[b.dataset.nav] + d + TABS.length) % TABS.length].k;
        select(n); cap.querySelector(`[data-nav="${n}"]`).focus();
      });
    });
    scan.addEventListener('pointerdown', () => scan.classList.add('is-pressed'));
    ['pointerup', 'pointerleave', 'pointercancel'].forEach((ev) => scan.addEventListener(ev, () => scan.classList.remove('is-pressed')));
    scan.addEventListener('click', () => o.onScan && o.onScan());
    return { select, get active() { return TABS[cur].k; } };
  }

  window.NavR3 = { bottom, mount, TABS, ME };
})();

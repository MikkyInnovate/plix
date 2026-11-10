/* Plix Phase 06 · pieces every direction shares: Library tabs and their other panels, empty and guest states,
   the sort menu, and the S12 "Add pages" flow (S12-add menu → pages appended → tier 1: tint 1.5 s + snackbar). */
(function () {
  'use strict';
  const { icon, esc, params, data, guest } = window.P;
  const PG = window.PlixPages, PD = window.PlixData;
  const dark = params.theme === 'dark';
  // 05b art, shown without its Orchid backing sheet (DS v0.2.1 Orchid budget: no tinted grounds in app UI).
  // The 05b files stay untouched: the page fetches the SVG, drops the first-layer backing sheet (inset 8, radius 22)
  // and shows the same sticker on the app's own white or grey. Micro art has no sheet, so it passes through as is.
  const art = (name, cls = '') => `<img class="${cls} app-art" data-untile src="../../../05b_Illustration/svg/${name}${dark ? '-dark' : ''}.svg" alt="">`;
  const BACKING = /<g><rect x="8" y="8"[^>]*rx="22"[^>]*\/><\/g>/;
  const untile = () => {
    const imgs = [...document.querySelectorAll('img[data-untile]')];
    window.P.artReady = Promise.all(imgs.map(async (img) => {
      try {
        const svg = (await (await fetch(img.src)).text()).replace(BACKING, '');
        await new Promise((res) => { img.onload = img.onerror = res; img.src = URL.createObjectURL(new Blob([svg], { type: 'image/svg+xml' })); });
      } catch (e) { /* keep the file as it is */ }
      img.removeAttribute('data-untile');
    }));
    return window.P.artReady;
  };

  // Library filter (n050 D "Fit capsule", Mikky 2026-11-09; replaces the underlined tab row). One light capsule: every option has its icon, the chosen one
  // always shows icon and name on the white thumb, the others show their names while real measured width lasts and fold to icons when it runs out.
  // Counts only where the count is news (new received items). "Shared" is the short label for S16 "Shared with me".
  // libTabs(active): the selected tab ('docs' | 'shared' | 'saved' | 'downloads'); each tab opens its own screen (S10, S16, S14, S15).
  // The Shared count clears when Shared with me itself is empty or loading, and on a first-launch Library (P.noInbox, PM 2026-11-06).
  const LIB_TABS = [['docs', 'S10', 'Documents', 'files'], ['shared', 'S16', 'Shared', 'users'], ['saved', 'S14', 'Bookmarks', 'bookmark'], ['downloads', 'S15', 'Downloads', 'download']];
  const libTabs = (active = 'docs') => {
    const count = !guest && data.shared && !P.noInbox();
    return `<div class="lib-cap" data-active="${LIB_TABS.findIndex(([k]) => k === active)}"><span class="lib-cap__track" aria-hidden="true"></span><div class="lib-cap__vp"><div class="lib-cap__strip" role="tablist" aria-label="Library"><span class="lib-cap__thumb" aria-hidden="true"></span>${LIB_TABS.map(([k, , label, ic], i) => {
      const n = k === 'shared' && count ? `<span class="lib-cap__ct" aria-hidden="true">${P.badge(data.shared)}</span>` : '';
      return `<button class="lib-cap__opt" type="button" role="tab" id="tab-${k}" aria-controls="panel-${k}" aria-selected="${k === active}"${k === active ? '' : ' tabindex="-1"'} data-i="${i}" aria-label="${k === 'shared' && count ? `Shared with me, ${P.num(data.shared)} new` : k === 'shared' ? 'Shared with me' : label}">
        <span class="lib-cap__ic"><span class="lib-cap__g">${icon(ic)}${icon(`${ic}Fill`)}${n ? n.replace('lib-cap__ct', 'lib-cap__ct lib-cap__ct--dot') : ''}</span></span><span class="lib-cap__lb">${label}</span>${n ? `<span class="lib-cap__inl">${n}</span>` : ''}</button>`;
    }).join('')}</div></div></div>`;
  };

  // The capsule's motion: one spring loop (DS springs, tapped side leads), everything transform and clip-path. Each tab is a separate page, so the page you leave
  // hands its moving state to the page you land on (window.PlixLibFilter, called from Prototypes/proto.js swap), as the nav lens does with snapshot/adopt.
  function wireLibFilter() {
    const root = document.querySelector('.lib-cap'); if (!root) return;
    const css = getComputedStyle(document.documentElement), tok = (n) => parseFloat(css.getPropertyValue(n));
    const spring = (n) => { const r = tok(`--plix-spring-${n}-response`) / 1000, d = tok(`--plix-spring-${n}-damping`), w = (2 * Math.PI) / r; return { k: w * w, c: 2 * d * w }; };
    const LEAD = spring('nav-lens-lead'), TRAIL = spring('nav-lens-trail'), PRESS = tok('--plix-nav-capsule-press-scale') || 1;
    const SLOT = tok('--plix-space-11'), MIN_SLOT = tok('--plix-space-10'), PADL = tok('--plix-space-5'), PADR = tok('--plix-space-6'), GAP = tok('--plix-space-4'), ICON = tok('--plix-icon-md'), FADE = tok('--plix-space-8'), DRIFT = tok('--plix-space-3'), MOVE = tok('--plix-space-8');
    const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
    const all = new Set();
    const mk = (x, cfg, eps = 0.05) => { const s = { x, v: 0, t: x, k: cfg.k, c: cfg.c, eps, rest: true }; all.add(s); return s; };
    const to = (s, t, cfg) => { s.t = t; if (cfg) { s.k = cfg.k; s.c = cfg.c; } if (s.x !== t || s.v !== 0) s.rest = false; };
    const snap = (s, t) => { s.x = s.t = t; s.v = 0; s.rest = true; };
    let raf = 0, last = 0;
    const wake = () => { if (!raf) { last = performance.now(); raf = requestAnimationFrame(tick); } };
    function tick(now) {
      raf = 0;
      const dt = Math.min(0.05, Math.max(0.001, (now - last) / 1000)); last = now;
      const n = Math.max(1, Math.round(dt * 240)), h = dt / n;
      let awake = false;
      all.forEach((s) => {
        if (s.rest) return;
        for (let i = 0; i < n; i++) { s.v += (-s.k * (s.x - s.t) - s.c * s.v) * h; s.x += s.v * h; }
        if (Math.abs(s.x - s.t) < s.eps && Math.abs(s.v) < s.eps * 10) { s.x = s.t; s.v = 0; s.rest = true; } else awake = true;
      });
      paint();
      if (awake) raf = requestAnimationFrame(tick);
    }
    const px = (n) => `${Math.round(n * 100) / 100}px`;
    const vp = root.querySelector('.lib-cap__vp'), strip = root.querySelector('.lib-cap__strip'), track = root.querySelector('.lib-cap__track'), thumb = root.querySelector('.lib-cap__thumb');
    const tabs = [...strip.querySelectorAll('[role="tab"]')];
    const opts = tabs.map((el, i) => ({ el, i, ic: el.querySelector('.lib-cap__ic'), lb: el.querySelector('.lib-cap__lb'), ct: el.querySelector('.lib-cap__inl'), dot: el.querySelector('.lib-cap__ct--dot'), s: mk(0, TRAIL) }));
    const PRIORITY = [2, 3, 0, 1]; // who gets a name when only some fit: Shared last, its count speaks for it
    const landed = Number(root.dataset.active) || 0;
    const L = mk(0, LEAD), R = mk(0, LEAD), pan = mk(0, TRAIL, 0.5), press = mk(1, spring('nav-lens-lead'), 0.001);
    let cur = landed, slot = SLOT, vw = 0, layer = 0, over = false, drag = null, suppress = false;
    const measure = () => {
      vw = vp.clientWidth;
      opts.forEach((o) => { o.lbw = o.lb.offsetWidth; o.ctw = o.ct ? o.ct.offsetWidth + GAP : 0; o.exp = PADL + ICON + GAP + o.lbw + o.ctw + PADR; o.el.style.width = `${o.exp}px`; });
      layer = opts.reduce((a, o) => a + o.exp, 0) + FADE;
      thumb.style.width = `${layer}px`;
    };
    const plan = () => {
      const base = opts[cur].exp;
      slot = Math.max(MIN_SLOT, Math.min(SLOT, Math.floor((vw - base) / 3)));
      const named = new Set([cur]);
      let room = vw - base - 3 * SLOT;
      if (slot === SLOT) for (const i of PRIORITY) { if (i === cur) continue; const cost = opts[i].exp - SLOT; if (cost <= room) { named.add(i); room -= cost; } }
      return opts.map((o, i) => (named.has(i) ? o.exp : slot));
    };
    const cells = () => { let x = 0; return opts.map((o) => { const l = x; x += o.s.x; return { l, r: x, c: l + o.s.x / 2, w: o.s.x }; }); };
    function place(instant) {
      measure();
      const ws = plan();
      let x = 0;
      const lefts = ws.map((w) => { const l = x; x += w; return l; });
      opts.forEach((o, i) => { if (instant) snap(o.s, ws[i]); else to(o.s, ws[i], TRAIL); });
      if (!drag) {
        const tl = lefts[cur], tr = tl + ws[cur];
        if (instant) { snap(L, tl); snap(R, tr); } else { const right = tl + tr > L.t + R.t; to(L, tl, right ? TRAIL : LEAD); to(R, tr, right ? LEAD : TRAIL); }
      }
      over = x > vw + 0.5;
      root.classList.toggle('is-over', over);
      const panTo = over ? Math.max(0, Math.min(x - vw, lefts[cur] + ws[cur] / 2 - vw / 2)) : 0;
      if (instant) snap(pan, panTo); else to(pan, panTo, TRAIL);
    }
    function paint() {
      let x = 0;
      opts.forEach((o) => {
        const w = o.s.x, e = Math.max(0, Math.min(1, (w - slot) / (o.exp - slot)));
        o.el.style.transform = `translateX(${px(x)})`;
        o.el.style.clipPath = `inset(0 ${px(Math.max(0, o.exp - w))} 0 0)`;
        o.ic.style.transform = `translateX(${px(((slot - ICON) / 2) * (1 - e) + PADL * e)})`;
        const lx = PADL + ICON + GAP;
        o.lb.style.transform = `translateX(${px(lx - (1 - e) * DRIFT)})`; o.lb.style.opacity = String(e * e);
        if (o.ct) { o.ct.style.transform = `translateX(${px(lx + o.lbw + GAP - (1 - e) * DRIFT)})`; o.ct.style.opacity = String(e * e); o.dot.style.opacity = String(1 - e); }
        x += w;
      });
      strip.style.transform = pan.x ? `translateX(${px(-pan.x)})` : '';
      track.style.clipPath = `inset(0 ${px(Math.max(0, vw - x))} 0 0 round 999px)`;
      const sx = (R.x - L.x) * (1 - press.x) / 2, sy = (thumb.offsetHeight / 2) * (1 - press.x);
      thumb.style.clipPath = `inset(${px(sy)} ${px(Math.max(0, layer - (R.x - sx)))} ${px(sy)} ${px(Math.max(0, L.x + sx))} round 999px)`;
      if (over) { vp.style.setProperty('--fl', px(Math.min(FADE, pan.x))); vp.style.setProperty('--fr', px(Math.min(FADE, Math.max(0, x - vw - pan.x)))); }
    }
    const setAria = () => tabs.forEach((t, n) => { t.setAttribute('aria-selected', String(n === cur)); t.tabIndex = n === cur ? 0 : -1; });
    function select(i) {
      if (i === cur || i < 0 || i >= tabs.length) return;
      cur = i;
      if (reduced() && document.startViewTransition) document.startViewTransition(() => { setAria(); place(true); paint(); });
      else { setAria(); place(reduced()); paint(); wake(); }
      P.go(LIB_TABS[i][1]); // the page swap follows; the capsule has already moved
    }
    root.addEventListener('click', (e) => {
      if (suppress) { e.stopPropagation(); e.preventDefault(); return; }
      const b = e.target.closest('[role="tab"]'); if (b) select(Number(b.dataset.i));
    }, true);
    root.addEventListener('keydown', (e) => {
      const m = { ArrowRight: cur + 1, ArrowLeft: cur - 1, Home: 0, End: tabs.length - 1 }[e.key];
      if (m === undefined) return;
      e.preventDefault();
      const n = (m + tabs.length) % tabs.length; select(n); tabs[n].focus();
    });
    root.addEventListener('pointerdown', (e) => { if (e.target.closest('[role="tab"]') && !reduced()) { to(press, PRESS); wake(); } });
    ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => root.addEventListener(n, () => { to(press, 1); wake(); }));
    // dragging the thumb: it follows the finger, the layout under it holds still, and release snaps to the nearest option
    const stripX = (cx) => cx - vp.getBoundingClientRect().left + pan.x;
    root.addEventListener('pointerdown', (e) => {
      if (e.button !== 0) return;
      const p = stripX(e.clientX), onThumb = p >= L.x && p <= R.x;
      if (!onThumb && !over) return;
      drag = { id: e.pointerId, x0: e.clientX, moved: false, mode: onThumb ? 'thumb' : 'pan', grab: p - (L.x + R.x) / 2, pan0: pan.x, lastX: e.clientX, lastT: performance.now(), vx: 0, hot: -1 };
    });
    root.addEventListener('pointermove', (e) => {
      if (!drag || e.pointerId !== drag.id) return;
      const dx = e.clientX - drag.x0;
      if (!drag.moved) { if (Math.abs(dx) <= 4) return; drag.moved = true; root.setPointerCapture(e.pointerId); if (drag.mode === 'thumb') root.classList.add('is-dragging'); }
      const now = performance.now(), dt = Math.max(1, now - drag.lastT);
      drag.vx = drag.vx * 0.7 + ((e.clientX - drag.lastX) / dt) * 700; drag.lastX = e.clientX; drag.lastT = now;
      if (drag.mode === 'pan') { let content = 0; opts.forEach((o) => { content += o.s.x; }); snap(pan, Math.max(0, Math.min(content - vw, drag.pan0 - dx))); paint(); return; }
      const cs = cells(), first = cs[0], end = cs[cs.length - 1];
      let c = stripX(e.clientX) - drag.grab, w = first.w;
      if (c >= end.c) w = end.w;
      else if (c > first.c) for (let i = 0; i < cs.length - 1; i++) if (c >= cs[i].c && c <= cs[i + 1].c) { w = cs[i].w + (cs[i + 1].w - cs[i].w) * ((c - cs[i].c) / (cs[i + 1].c - cs[i].c)); break; }
      c = Math.max(first.l + w / 2, Math.min(end.r - w / 2, c));
      snap(L, c - w / 2); snap(R, c + w / 2);
      let hot = 0, best = Infinity; cs.forEach((cell, i) => { const d = Math.abs(cell.c - c); if (d < best) { best = d; hot = i; } });
      if (hot !== drag.hot) { drag.hot = hot; opts.forEach((o, i) => o.el.classList.toggle('is-hot', i === hot)); }
      paint();
    });
    const finish = (cancelled) => {
      if (!drag) return;
      const d = drag; drag = null;
      if (!d.moved) return;
      root.classList.remove('is-dragging'); opts.forEach((o) => o.el.classList.remove('is-hot'));
      suppress = true; setTimeout(() => { suppress = false; }, 60);
      if (d.mode === 'pan') return;
      L.v = R.v = Math.max(-1500, Math.min(1500, d.vx));
      const c = (L.x + R.x) / 2;
      let i = cur;
      if (!cancelled) { let best = Infinity; cells().forEach((cell, n) => { const dist = Math.abs(cell.c - c); if (dist < best) { best = dist; i = n; } }); }
      if (i !== cur) select(i); else { place(reduced()); paint(); wake(); }
    };
    root.addEventListener('pointerup', () => finish(false));
    root.addEventListener('pointercancel', () => finish(true));
    const remeasure = () => { if (drag) return; const wasRest = [...all].every((s) => s.rest); place(wasRest); if (wasRest) paint(); else wake(); };
    place(true); paint();
    document.fonts?.ready.then(remeasure);
    const ro = new ResizeObserver(remeasure); ro.observe(root); opts.forEach((o) => ro.observe(o.lb));

    // the hand-over between the Library's pages
    const panel = () => document.querySelector('[role="tabpanel"]:not([hidden])');
    const shift = (el, from, to2) => { if (el && from !== to2) el.animate([{ transform: `translateX(${from}px)` }, { transform: `translateX(${to2}px)` }], { duration: tok('--plix-motion-tab-switch-duration'), easing: css.getPropertyValue('--plix-motion-tab-switch-easing').trim() }); };
    window.PlixLibFilter = {
      landed,
      snapshot(toIndex) {
        const dir = Math.sign(toIndex - landed);
        if (dir && !reduced()) shift(panel(), 0, -dir * MOVE);
        const v = (s) => ({ x: s.x, v: s.v, t: s.t });
        return { cur, landed, ws: opts.map((o) => v(o.s)), L: v(L), R: v(R), pan: v(pan), press: press.x, focused: !!root.querySelector(':focus-visible') };
      },
      adopt(st) {
        if (!st) return;
        const dir = Math.sign(landed - st.landed);
        cur = st.cur; setAria(); measure();
        if (reduced()) { place(true); paint(); }
        else {
          const set = (s, q) => { s.x = q.x; s.v = q.v; s.t = q.t; s.rest = false; };
          opts.forEach((o, i) => set(o.s, st.ws[i])); set(L, st.L); set(R, st.R); set(pan, st.pan); press.x = st.press;
          place(false); paint(); wake();
          if (dir) shift(panel(), dir * MOVE, 0);
        }
        if (st.focused) tabs[cur].focus();
      }
    };
  }

  // The other three tabs belong to S14–S16 (designed after the pick). Shown here in their approved empty states so tab switching is real.
  const libPanels = () => `
    <section id="panel-shared" role="tabpanel" aria-labelledby="tab-shared" hidden><div class="px-empty px-empty--compact">${art('s16-empty-shared')}<p class="px-empty__head">Files your friends send you land here.</p></div></section>
    <section id="panel-saved" role="tabpanel" aria-labelledby="tab-saved" hidden><div class="px-empty px-empty--compact">${art('s14-empty-saved')}<p class="px-empty__head">Save resources from Explore.</p></div></section>
    <section id="panel-downloads" role="tabpanel" aria-labelledby="tab-downloads" hidden><div class="px-empty px-empty--compact">${art('s15-empty-downloads')}<p class="px-empty__head">Downloads you make show up here, ready offline.</p></div></section>`;

  const libEmpty = () => `<div class="px-empty">${art('s10-empty-library')}
    <h2 class="px-empty__head">Scan your first class.</h2><p class="px-empty__body">Each subject stays one document.</p>
    <div class="px-empty__actions"><button class="px-btn px-btn--outlined px-sl px-focusable" data-empty-scan>${icon('scan')}Scan</button>
    <button class="px-btn px-btn--outlined px-sl px-focusable" data-note="Import (S22)">${icon('fileImport')}Import PDF</button></div></div>`;

  // Guest with 3+ documents: the backup offer (PRD S10 · CR-11 prompt card · 05b micro s05-reason-backup, same line as s10-backup-offer; micro tier fits the 64 dp prompt art). New copy: title + button.
  const backupPrompt = () => `<div class="px-prompt app-prompt">${art('s05-reason-backup')}<div class="px-prompt__body">
    <p class="px-prompt__title">Back up your documents</p><p class="px-prompt__text">Sign in to back up. Your documents stay private.</p>
    <div class="px-prompt__actions"><button class="px-btn px-btn--text px-sl px-focusable" data-note="Sign-in (S05)">Back up</button></div></div>
    <button class="px-iconbtn px-sl px-focusable" aria-label="Dismiss" data-dismiss>${icon('close')}</button></div>`;

  // Offline (voice deck §4.5: neutral, never red, says what still works) and the error banner with Retry (§4.6)
  const offlineBanner = () => `<div class="px-banner px-banner--offline app-banner" role="status">${icon('offline')}<span class="px-banner__msg">Offline: your documents and downloads still work.</span></div>`;
  const errorBanner = (msg) => `<div class="app-banner-wrap"><div class="px-banner px-banner--error" role="alert">${icon('alert')}<span class="px-banner__msg">${esc(msg)}</span><button class="px-btn px-btn--text px-sl px-focusable" data-note="Retry">Retry</button></div></div>`;

  // Sort is a choice of one: radio items with the tick trailing (CR-08), then the one action
  let sortBy = 'Last updated';
  function sortMenu(btn) {
    P.menu(btn, [
      ...['Last updated', 'Name', 'Size'].map((label) => ({ label, radio: true, checked: label === sortBy, run: () => { sortBy = label; } })), '-',
      { label: 'New folder', icon: 'folderAdd', run: () => P.note('New folder (S10-folder)') }
    ], 'app-menu--top');
  }

  // The app-bar Search (n051): opens a field under the tabs that narrows the current tab as you type. Pressing Search again, or Esc, closes it and clears the filter.
  function wireLibrarySearch() {
    const btn = document.querySelector('[data-search]'), tabs = document.querySelector('.app-tabs');
    if (!btn || !tabs) return;
    const panel = document.querySelector('[role="tabpanel"]:not([hidden])') || document;
    const items = () => [...panel.querySelectorAll(':is(.piles, ul, ol) > *')];
    const extras = () => [...panel.querySelectorAll('.app-chipwrap, .px-prompt')];
    let box = null, none = null;
    const apply = (q) => {
      const k = q.trim().toLowerCase();
      let hits = 0;
      items().forEach((el) => { const on = !k || el.textContent.toLowerCase().includes(k); el.style.display = on ? '' : 'none'; if (on) hits += 1; });
      extras().forEach((x) => { x.style.display = k ? 'none' : ''; });
      if (none) { none.hidden = !k || hits > 0; none.textContent = `Nothing here matches “${q.trim()}”.`; }
    };
    const close = () => { apply(''); box?.remove(); none?.remove(); box = none = null; btn.setAttribute('aria-expanded', 'false'); btn.focus(); };
    const open = () => {
      box = document.createElement('div');
      box.style.padding = 'var(--plix-space-4) var(--plix-inset-screen) 0';
      box.innerHTML = `<label class="px-search" style="--plix-search-bg:var(--plix-surface-container-low);--plix-search-focused-bg:var(--plix-surface-container-low);--plix-search-border-width:0px;--plix-search-focused-border:var(--plix-ink)"><span class="vh">Search this tab</span>${icon('search')}<input type="search" placeholder="Course, title or topic" autocomplete="off" enterkeyhint="search"><button class="px-search__clear px-focusable" type="button" aria-label="Clear search" style="appearance:none;border:0;padding:0;background:none;display:grid;place-items:center;flex:none;cursor:pointer;width:var(--plix-touch-target);height:var(--plix-touch-target)">${icon('xCircleFill')}</button></label>`;
      box.querySelector('.px-search__clear svg').style.cssText = 'width:var(--plix-icon-md);height:var(--plix-icon-md)';
      none = document.createElement('p');
      none.setAttribute('role', 'status'); none.hidden = true;
      none.style.cssText = 'margin:0;padding:var(--plix-space-7) var(--plix-inset-screen);color:var(--plix-ink-muted);text-align:center';
      tabs.after(box, none);
      const input = box.querySelector('input');
      input.addEventListener('input', () => apply(input.value));
      input.addEventListener('keydown', (e) => { if (e.key === 'Escape') close(); });
      box.querySelector('.px-search__clear').addEventListener('click', (e) => { e.preventDefault(); input.value = ''; apply(''); input.focus(); });
      btn.setAttribute('aria-expanded', 'true');
      input.focus();
      if (!matchMedia('(prefers-reduced-motion: reduce)').matches) {
        const css = getComputedStyle(document.documentElement);
        box.animate([{ opacity: 0, transform: 'translateY(-6px)' }, { opacity: 1, transform: 'none' }], { duration: parseFloat(css.getPropertyValue('--plix-motion-state-change-duration')), easing: css.getPropertyValue('--plix-motion-state-change-easing').trim() });
      }
    };
    btn.setAttribute('aria-expanded', 'false');
    btn.addEventListener('click', () => (box ? close() : open()));
  }

  function wireLibrary() {
    wireLibFilter();
    document.querySelector('[data-sort]')?.addEventListener('click', (e) => sortMenu(e.currentTarget));
    wireLibrarySearch();
    document.querySelector('[data-empty-scan]')?.addEventListener('click', () => document.querySelector('[data-fab]')?.click());
    document.querySelectorAll('[data-dismiss]').forEach((b) => b.addEventListener('click', () => b.closest('.px-prompt').remove()));
    document.querySelectorAll('[data-folder]').forEach((b) => b.addEventListener('click', () => P.note('Folder (S11)')));
  }

  // ---------- S12: the document being viewed ----------
  // doc=first: the fresher's first document (MTH 101 notes, 4 pages from the first class, Thu 5 Nov 12:00), as in Slice 1's journey
  function firstDoc() {
    const d = { id: 'first1', title: 'MTH 101 notes', spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' }, sessions: [{ date: new Date(2026, 10, 5, 12, 0), n: 4 }],
      pages: 4, mb: 0.7, updated: 'Thu 12:00', sync: guest ? 'none' : 'synced' };
    d.updatedAt = d.sessions[0].date;
    return P.regDoc(d);
  }
  function currentDoc() {
    if (params.doc === 'first') return firstDoc();
    if (params.state === 'empty') { // "first document": one page, just saved
      const d = { id: 'first', title: 'MTH 101 notes', pages: 1, mb: 0.2, updatedAt: new Date(2026, 10, 5, 9, 0), spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' }, sync: guest ? 'none' : 'synced' };
      d.sessions = [{ date: d.updatedAt, n: 1 }]; d.updated = 'Thu 9:00';
      return P.regDoc(d);
    }
    return data.docs.find((d) => d.id === params.doc) || data.docs[0];
  }

  // Add n pages at the end as a new session ("Thu 12:00"), then hand back to the direction to re-render.
  function addPages(doc, n, rerender) {
    const date = new Date(2026, 10, 5, 12, 0);
    const prevMb = doc.mb;
    doc.sessions.push({ date, n, fresh: true });
    doc.pages += n; doc.mb = Math.round((doc.mb + n * 0.18) * 10) / 10; doc.updatedAt = date; doc.updated = 'Thu 12:00';
    P.regDoc(doc);
    rerender();
    const fresh = [...document.querySelectorAll('[data-fresh]')];
    fresh.forEach((el) => el.classList.add('is-fresh'));
    fresh[0]?.scrollIntoView({ block: 'center', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
    setTimeout(() => fresh.forEach((el) => el.classList.add('is-fading')), 1500);
    P.snackbar(`Added ${P.pages(n)} to ${doc.title}`, [
      { label: 'Undo', run: () => { doc.sessions.pop(); doc.pages -= n; doc.mb = prevMb; P.regDoc(doc); rerender(); } },
      { label: 'Move…', run: () => P.note('Move the new pages (S12-move)') }
    ]);
  }

  function addMenu(btn, doc, rerender) {
    P.menu(btn, [
      { label: 'Scan', icon: 'scan', run: () => addPages(doc, 4, rerender) },
      { label: 'Import', icon: 'fileImport', run: () => addPages(doc, 2, rerender) }
    ], 'app-menu--fab px-menu--from-above');
  }

  function moreMenu(btn, doc) {
    const items = [
      { label: 'Rename', icon: 'rename' }, { label: 'Move to folder', icon: 'move' }, { label: 'Subject', icon: 'subject' },
      { label: 'Export', icon: 'export' }, { label: 'Share file', icon: 'share' }];
    const isPriv = new URLSearchParams(location.search).get('priv') === doc.id; // the prototype: made private with a password
    if (isPriv) items.push({ label: 'Change password', icon: 'lock' }, { label: 'Make public', icon: 'globe' }, { label: 'Share link', icon: 'share' });
    else if (doc.status === 'live') items.push({ label: 'Make private', icon: 'globe' });
    items.push('-', { label: 'Delete', icon: 'del', danger: true });
    items.forEach((it) => { if (it !== '-') it.run = () => P.note(`${it.label} (S12-more)`); });
    P.menu(btn, items, 'app-menu--top');
  }

  // ---------- S30 shared ----------
  // Search (CR-06). Placeholder is new copy. Explore never needs an account.
  const exploreSearch = (cls = '') => `<label class="px-search ${cls}"><span class="vh">Search Explore</span>${icon('search')}<input type="search" placeholder="Course code or topic" data-xsearch><button class="px-iconbtn px-search__clear px-sl px-focusable" type="button" aria-label="Clear search" data-xclear>${icon('close')}</button></label>`;
  // Shown when the onboarding questions were skipped (copy deck S30 finish card, 05b s30-finish-picks).
  // picks=done: the fresher answered all 3 questions, so there's no finish card (it's only for people who skipped or came by a link)
  const finishCard = () => guest && new URLSearchParams(location.search).get('picks') !== 'done' ? `<div class="px-prompt app-prompt">${art('s30-finish-picks')}<div class="px-prompt__body"><p class="px-prompt__title">Finish your picks to see better matches.</p>
    <div class="px-prompt__actions"><button class="px-btn px-btn--text px-sl px-focusable" data-note="Questions (S02)">Continue</button></div></div>
    <button class="px-iconbtn px-sl px-focusable" aria-label="Dismiss" data-dismiss>${icon('close')}</button></div>` : '';
  const typeIcon = (t) => ({ 'Past questions': 'pq', 'Lecture notes': 'note', 'Study materials': 'files', Textbook: 'book' }[t] || 'note');
  // The resource row (resource-card A, Byline). label is the row's whole spoken description, with the details the card leaves to S32.
  const resCard = (r, label) => { const fact = (html, cls = '') => `<span class="res-card__fact ${cls}">${html}</span>`, facts = (...items) => `<span class="res-card__facts">${items.join('')}</span>`;
    return `<button class="res-card px-focusable" data-res="${P.esc(r.id)}" aria-label="${P.esc(label)}"><span class="res-card__page" aria-hidden="true">${P.paper(r.id, 0, 'paper--s', `${r.title}, first page`)}</span>
      <span class="res-card__body"><span class="res-card__title" dir="auto">${P.esc(r.title).replace(/(\d)–(\d)/g, '$1\u2060–\u2060$2')}</span>
      ${facts(fact(`${P.icon(typeIcon(r.type))}${P.esc(r.type)}`, 'res-card__fact--keep'), fact(P.pages(r.pages), 'res-card__fact--keep'))}
      <span class="res-card__by">${P.avatar(r.by, 24)}${facts(fact(P.esc(r.by.h), 'res-card__fact--name'))}</span></span></button>`; };
  function wireExplore() {
    const inp = document.querySelector('[data-xsearch]');
    inp?.addEventListener('keydown', (e) => { if (e.key === 'Enter') P.note('Results (S31)'); });
    document.querySelector('[data-xclear]')?.addEventListener('click', () => { inp.value = ''; inp.focus(); });
    document.querySelectorAll('[data-dismiss]').forEach((b) => b.addEventListener('click', () => b.closest('.px-prompt').remove()));
    document.querySelectorAll('[data-res]').forEach((b) => b.addEventListener('click', () => P.note('Resource (S32)')));
    document.querySelectorAll('[data-all]').forEach((b) => b.addEventListener('click', () => P.note('Results (S31)')));
  }

  Object.assign(window.P, { untile, offlineBanner, errorBanner, exploreSearch, finishCard, typeIcon, resCard, wireExplore, art, libTabs, libPanels, libEmpty, backupPrompt, wireLibrary, currentDoc, addPages, addMenu, moreMenu });
})();

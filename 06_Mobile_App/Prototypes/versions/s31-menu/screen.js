/* S31 filter menu, three versions. ?ver=a|b|c. Shared: the chip row, the option model, keyboard, close rules. Each version only owns how its layer appears.
   Springs come from DS tokens (--plix-spring-nav-*): response and damping are turned into a CSS linear() easing, so transitions stay interruptible. */
(function () {
  'use strict';
  const { icon, esc, params } = P;
  const D = S2.D;
  const q = new URLSearchParams(location.search);
  let ver = (q.get('ver') || 'a').toLowerCase();
  const LONG = q.get('mode') === 'long';
  const LONG_SUBJECT = 'Engineering Mathematics and Applied Statistics for Second-Year Students';
  const LONG_UNI = 'University of Agriculture and Environmental Sciences, Umuagwo';

  const FILTERS = [
    { id: 'type', name: 'Type', any: 'Any type', opts: ['Past questions', 'Lecture notes', 'Study materials', 'Textbook'] },
    { id: 'subject', name: 'Subject', any: 'Any subject', opts: ['Mathematics', 'Physics', 'Chemistry', 'Computer Science'].concat(LONG ? [LONG_SUBJECT] : ['Accounting']) },
    { id: 'university', name: 'University', any: 'Any university', opts: ['UI', 'OAU', 'UNN', 'University of Ghana'].concat(LONG ? [LONG_UNI] : []) },
    { id: 'level', name: 'Level', any: 'Any level', opts: ['100 level', '200 level', '300 level', '400 level', '500 level'] },
    { id: 'year', name: 'Year', any: 'Any year', opts: ['2024', '2023', '2022', '2021'] }
  ];
  const value = {};
  if (LONG) value.subject = LONG_SUBJECT;
  const byId = (id) => FILTERS.find((f) => f.id === id);
  const optionsOf = (f) => [f.any].concat(f.opts);
  const isChosen = (f, label) => (value[f.id] || f.any) === label;

  // ---- motion: a CSS easing and duration from a spring token ----
  const REDUCE = matchMedia('(prefers-reduced-motion: reduce)').matches;
  function spring(response, damping) {
    const w0 = 2 * Math.PI / (response / 1000), z = damping, wd = z < 1 ? w0 * Math.sqrt(1 - z * z) : 0;
    const x = (t) => z < 1 ? 1 - Math.exp(-z * w0 * t) * (Math.cos(wd * t) + (z * w0 / wd) * Math.sin(wd * t)) : 1 - (1 + w0 * t) * Math.exp(-w0 * t);
    let T = 0.05; for (let t = 0.05; t < 2; t += 0.005) { if (Math.abs(1 - x(t)) > 0.001) T = t + 0.005; }
    const pts = []; const N = 48;
    for (let i = 0; i <= N; i++) { const p = i / N; pts.push(`${x(p * T).toFixed(4)} ${(p * 100).toFixed(1)}%`); }
    return { ease: `linear(${pts.join(', ')})`, dur: Math.round(T * 1000) };
  }
  const cs = getComputedStyle(document.documentElement);
  const tok = (name) => { const raw = cs.getPropertyValue(name).trim(); return parseFloat(raw); };
  const SPR = {
    lead: spring(tok('--plix-spring-nav-lens-lead-response'), tok('--plix-spring-nav-lens-lead-damping')),   // A opening: small overshoot
    trail: spring(tok('--plix-spring-nav-lens-trail-response'), tok('--plix-spring-nav-lens-trail-damping')), // B and C travel: almost no overshoot
    fall: spring(tok('--plix-spring-nav-scan-fall-response'), tok('--plix-spring-nav-scan-fall-damping'))     // every close: critically damped
  };
  const root = document.documentElement.style;
  Object.keys(SPR).forEach((k) => { root.setProperty(`--sm-${k}`, SPR[k].ease); root.setProperty(`--sm-${k}-dur`, `${SPR[k].dur}ms`); });
  const nextFrame = (fn) => requestAnimationFrame(() => requestAnimationFrame(fn));
  const px = (name) => { const probe = document.createElement('div'); probe.style.cssText = `position:absolute;width:var(${name});visibility:hidden`; document.body.appendChild(probe); const w = probe.getBoundingClientRect().width; probe.remove(); return w; };

  // ---- chips ----
  const chipHtml = (f) => {
    const v = value[f.id];
    return `<button class="px-chip fchip px-focusable ${v ? 'is-set' : ''}" aria-haspopup="menu" aria-expanded="false" aria-label="${esc(f.name)}${v ? `: ${esc(v)}` : ''}" data-filter="${f.id}"><span class="chip__name">${esc(v || f.name)}</span>${icon('down')}</button>`;
  };
  const refreshChip = (f) => { const el = document.querySelector(`[data-filter="${f.id}"]`); if (!el) return; el.outerHTML = chipHtml(f); };
  const chipOf = (f) => document.querySelector(`[data-filter="${f.id}"]`);

  // ---- option rows (A and B) ----
  const rowHtml = (f) => optionsOf(f).map((label) => {
    const on = isChosen(f, label);
    return `<button class="opt px-focusable" role="menuitemradio" aria-checked="${on}" data-opt="${esc(label)}"><span class="opt__l" dir="auto">${esc(label)}</span>${on ? `<span class="opt__t">${icon('tick')}</span>` : ''}</button>`;
  }).join('');

  let open = null;
  const isOpen = () => !!open;

  function focusChosen(el) {
    const c = el.querySelector('[aria-checked="true"]') || el.querySelector('[role^="menuitem"]');
    c?.focus({ preventScroll: true });
    if (c && c.scrollIntoView) { const sc = c.closest('.pop, .sheet__list'); if (sc && sc.scrollHeight > sc.clientHeight) sc.scrollTop = Math.max(0, c.offsetTop - sc.clientHeight / 2); }
  }
  function wireMenu(el, f) {
    const items = () => [...el.querySelectorAll('[role="menuitemradio"]')];
    el.addEventListener('keydown', (e) => {
      const list = items(); const i = list.indexOf(document.activeElement);
      const go = (n) => { e.preventDefault(); e.stopPropagation(); const t = list[(n + list.length) % list.length]; t.focus({ preventScroll: false }); };
      if (e.key === 'ArrowDown' || e.key === 'ArrowRight') go(i + 1);
      else if (e.key === 'ArrowUp' || e.key === 'ArrowLeft') go(i - 1);
      else if (e.key === 'Home') go(0);
      else if (e.key === 'End') go(list.length - 1);
      else if (e.key === 'Tab') { e.preventDefault(); close({ focus: true }); }
    });
    el.addEventListener('click', (e) => { const b = e.target.closest('[data-opt]'); if (!b || !el.contains(b)) return; e.stopPropagation(); choose(f, b.dataset.opt); });
  }
  function choose(f, label) {
    value[f.id] = label === f.any ? undefined : label;
    close({ focus: true, chose: true });
  }
  function close(o = {}) {
    if (!open) return;
    const cur = open; open = null;
    const chip = chipOf(cur.f);
    if (chip) chip.setAttribute('aria-expanded', 'false');
    cur.teardown();
    if (o.chose) { refreshChip(cur.f); const c = chipOf(cur.f); if (c) revealChip(c); } // a longer value must stay whole on screen
    if (o.focus) { const c = chipOf(cur.f); c?.focus({ preventScroll: true }); }
  }
  const later = (el, ms) => setTimeout(() => el.remove(), ms);

  // keep the tapped chip whole inside the sideways row before measuring from it
  function revealChip(chip) {
    const row = chip.closest('.app-chipwrap'); if (!row) return;
    const r = row.getBoundingClientRect(), c = chip.getBoundingClientRect(), pad = px('--plix-inset-screen');
    if (c.left < r.left + pad) row.scrollLeft -= r.left + pad - c.left;
    else if (c.right > r.right - pad) row.scrollLeft += c.right - (r.right - pad);
  }

  // ---- A · Unfold ----
  function openPop(f, chip) {
    revealChip(chip);
    const main = document.querySelector('.app-main'), R = main.getBoundingClientRect();
    const el = document.createElement('div');
    el.className = 'pop'; el.setAttribute('role', 'menu'); el.setAttribute('aria-label', f.name); el.innerHTML = rowHtml(f);
    main.appendChild(el);
    const inset = px('--plix-inset-screen'), gap = px('--plix-space-4');
    const c = chip.getBoundingClientRect(), W = el.offsetWidth;
    const left = Math.max(inset, Math.min(c.left - R.left, R.width - inset - W));
    const top = c.bottom - R.top + gap;
    const cap = document.querySelector('.pn-cap, .pn-row'), floor = cap ? cap.getBoundingClientRect().top : R.bottom;
    Object.assign(el.style, { left: `${left}px`, top: `${top}px`, maxHeight: `${Math.max(120, floor - R.top - top - gap)}px` });
    el.style.setProperty('--ox', `${c.left + c.width / 2 - R.left - left}px`);
    el.style.setProperty('--cl', `${Math.max(0, c.left - R.left - left)}px`);
    el.style.setProperty('--cr', `${Math.max(0, W - (c.right - R.left - left))}px`);
    wireMenu(el, f);
    nextFrame(() => el.classList.add('is-in'));
    const at = performance.now();
    const onScroll = () => { if (performance.now() - at > 150) close({}); };
    const sc = document.querySelector('.scroll'), row = document.querySelector('.app-chipwrap');
    sc.addEventListener('scroll', onScroll, { passive: true }); row.addEventListener('scroll', onScroll, { passive: true });
    window.addEventListener('resize', onScroll);
    const teardown = () => {
      sc.removeEventListener('scroll', onScroll); row.removeEventListener('scroll', onScroll); window.removeEventListener('resize', onScroll);
      el.classList.remove('is-in'); el.style.pointerEvents = 'none'; later(el, REDUCE ? 170 : SPR.fall.dur + 40);
    };
    return { el, teardown };
  }

  // ---- B · Thumb sheet ----
  function openSheet(f, chip) {
    revealChip(chip); // the chip behind the scrim is whole too, so its new value lands in view
    const scrim = document.createElement('div'); scrim.className = 'sm-scrim'; scrim.setAttribute('aria-hidden', 'true');
    const el = document.createElement('section');
    el.className = 'sheet'; el.setAttribute('role', 'dialog'); el.setAttribute('aria-modal', 'true'); el.setAttribute('aria-label', f.name);
    el.innerHTML = `<div class="sheet__top"><span class="sheet__grab" aria-hidden="true"></span><h2 class="sheet__title">${esc(f.name)}</h2></div><div class="sheet__list" role="menu" aria-label="${esc(f.name)}">${rowHtml(f)}</div>`;
    document.body.append(scrim, el);
    wireMenu(el, f);
    nextFrame(() => { scrim.classList.add('is-in'); el.classList.add('is-in'); });
    // drag the top of the sheet down to dismiss; a release keeps its speed through the spring
    let drag = null;
    const top = el.querySelector('.sheet__top');
    top.addEventListener('pointerdown', (e) => { drag = { y: e.clientY, h: el.offsetHeight, last: e.clientY, t: performance.now(), v: 0 }; top.setPointerCapture(e.pointerId); el.style.transition = 'none'; });
    top.addEventListener('pointermove', (e) => { if (!drag) return; const d = Math.max(0, e.clientY - drag.y); el.style.transform = `translateY(${d}px)`; const n = performance.now(); drag.v = (e.clientY - drag.last) / Math.max(1, n - drag.t); drag.last = e.clientY; drag.t = n; });
    const end = (e) => {
      if (!drag) return; const d = Math.max(0, e.clientY - drag.y), v = drag.v, h = drag.h; drag = null;
      el.style.transition = ''; el.style.transform = '';
      if (d > h * 0.3 || v > 0.6) close({ focus: true });
    };
    top.addEventListener('pointerup', end); top.addEventListener('pointercancel', end);
    const teardown = () => { el.classList.remove('is-in'); scrim.classList.remove('is-in'); el.style.pointerEvents = 'none'; later(el, REDUCE ? 170 : SPR.fall.dur + 40); later(scrim, REDUCE ? 170 : Math.max(SPR.fall.dur, 220) + 40); };
    return { el, teardown };
  }

  // ---- C · In place ----
  function moveResults(apply) {
    const a = document.querySelector('.fr-after');
    const before = a.getBoundingClientRect().top;
    apply();
    a.style.transition = 'none'; a.style.transform = 'none';
    const after = a.getBoundingClientRect().top;
    const d = before - after;
    if (REDUCE || !d) { a.style.transition = ''; a.style.transform = ''; return; }
    a.style.transform = `translateY(${d}px)`; a.getBoundingClientRect();
    a.style.transition = ''; a.style.transform = '';
  }
  function openInline(f, chip) {
    const wrap = document.querySelector('.fr-wrap'), old = wrap.querySelector('.fr-opts'), hostRow = wrap.querySelector('.app-chipwrap');
    const panel = old.cloneNode(false); old.replaceWith(panel); // a fresh node each open, so its menu wiring never doubles up
    panel.hidden = false; panel.className = 'fr-opts';
    const c0 = chip.getBoundingClientRect();
    const chips = optionsOf(f).map((label) => {
      const on = isChosen(f, label);
      return `<button class="fo-chip px-focusable" role="menuitemradio" aria-checked="${on}" data-opt="${esc(label)}">${on ? icon('tick') : ''}<span class="fo-chip__l" dir="auto">${esc(label)}</span></button>`;
    }).join('');
    panel.innerHTML = `<button class="fo-head px-focusable" type="button" data-head aria-label="Close ${esc(f.name)}">${esc(f.name)}${icon('down')}</button><div class="fo-list" role="menu" aria-label="${esc(f.name)}">${chips}</div>`;
    hostRow.inert = true;
    moveResults(() => { wrap.classList.add('is-open'); wrap.style.minHeight = `${panel.offsetHeight}px`; });
    const head = panel.querySelector('[data-head]');
    if (!REDUCE) {
      const h = head.getBoundingClientRect();
      head.animate([{ transform: `translate(${c0.left - h.left}px, ${c0.top - h.top}px)` }, { transform: 'none' }], { duration: SPR.trail.dur, easing: SPR.trail.ease });
    }
    wireMenu(panel, f);
    head.addEventListener('click', (e) => { e.stopPropagation(); close({ focus: true }); });
    nextFrame(() => panel.classList.add('is-in'));
    const teardown = () => {
      const rect = head.getBoundingClientRect();
      panel.classList.remove('is-in');
      hostRow.inert = false;
      moveResults(() => { wrap.classList.remove('is-open'); wrap.style.minHeight = ''; });
      const live = chipOf(f);
      if (!REDUCE && live) { const c = live.getBoundingClientRect(); head.animate([{ transform: 'none' }, { transform: `translate(${c.left - rect.left}px, ${c.top - rect.top}px)` }], { duration: SPR.fall.dur, easing: SPR.fall.ease }); }
      setTimeout(() => { panel.hidden = true; panel.innerHTML = ''; }, REDUCE ? 170 : SPR.fall.dur + 40);
    };
    return { el: panel, teardown };
  }

  const OPEN = { a: openPop, b: openSheet, c: openInline };
  function openMenu(f, chip) {
    if (open) { const same = open.f === f; close({ focus: same }); if (same) return; }
    chip.setAttribute('aria-expanded', 'true');
    open = Object.assign({ f }, OPEN[ver](f, chip));
    focusChosen(open.el);
  }

  // tap outside closes and swallows the tap, so a card under it doesn't open; tapping another chip switches menus
  document.addEventListener('click', (e) => {
    if (!open) return;
    const t = e.target;
    if (open.el.contains(t)) return;
    const c = t.closest && t.closest('[data-filter]');
    if (c && document.querySelector('.fr-wrap:not(.is-open)')) return;
    e.stopPropagation(); e.preventDefault();
    close({ focus: true });
  }, true);
  document.addEventListener('keydown', (e) => {
    if (open && e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); close({ focus: true }); }
  }, true);

  // ---- page ----
  const rows = () => D.results.map((r) => S2.resRow(r)).join('');
  P.mount({
    screen: 'S31', dir: 'a',
    render: () => `
      <div class="app-bar"><div class="px-appbar"><button class="px-iconbtn px-sl px-focusable" aria-label="Back to Explore" data-back>${icon('back')}</button>
        <label class="px-search"><span class="vh">Search Explore</span>${icon('search')}<input type="search" value="${esc(D.query)}" dir="auto"><button class="px-iconbtn px-search__clear px-sl px-focusable" type="button" aria-label="Clear search">${icon('close')}</button></label></div></div>
      <div class="fr-wrap"><div class="fr-chips-host"><div class="app-chipwrap" role="group" aria-label="Filters" data-chips>${FILTERS.map(chipHtml).join('')}</div></div><div class="fr-opts" hidden></div></div>
      <div class="fr-after"><p class="s2-count" role="status">${P.pl(D.results.length, 'result', 'results')}</p><div class="s2-list">${rows()}</div><div class="app-pad"></div></div>`,
    after: () => {
      S2.noFab();
      FILTERS.forEach((f) => { if (value[f.id]) revealChip(chipOf(f)); }); // a value already set shows whole on load
      document.querySelector('[data-chips]').addEventListener('click', (e) => {
        const b = e.target.closest('[data-filter]'); if (!b) return;
        openMenu(byId(b.dataset.filter), b);
      });
      document.querySelectorAll('[data-res]').forEach((b) => b.addEventListener('click', () => P.note('Resource (S32)')));
    }
  });

  window.SM = { set(v) { if (v === ver) return; close({}); ver = v; }, get ver() { return ver; }, isOpen };
})();

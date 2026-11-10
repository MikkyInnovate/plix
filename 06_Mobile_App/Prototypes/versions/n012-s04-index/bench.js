/* n012 bench: the switcher (version, theme, width, slow-mo, reduce motion) around the live S04 in an iframe. Each change reloads the screen and
   injects rail.css, s04-wire.js and rail.js with window.N12CFG. URL: ?v=a|b|c&theme=light|dark&w=402|360&slow=1|4&rm=0|1 (&bare=1: the screen alone, 1:1). */
(() => {
  'use strict';
  const I = window.PlixIcons || {};
  const icon = (k) => I[k] || '';
  const $ = (s, r = document) => r.querySelector(s);
  const Q = new URLSearchParams(location.search);
  const SIZES = { 402: 874, 360: 800 };
  const VERS = {
    a: ['Section index', 'The iOS index, refined. Sticky letters in the list; drag the rail and a glass bubble beside your thumb snaps letter to letter, with a tick for each.'],
    b: ['Magnifier', 'Letters near your finger swell and arc out like a dock, the rest squeeze up. The list glides with your finger instead of jumping.'],
    c: ['Letter thumb', 'Nothing at rest; rows keep full width. Scroll and a small letter thumb rides the edge. Grab it: it lifts beside your thumb and the A–Z map fades in.'],
  };
  const S = { ver: VERS[Q.get('v')] ? Q.get('v') : 'a', theme: Q.get('theme') === 'dark' ? 'dark' : 'light', w: SIZES[Q.get('w')] ? +Q.get('w') : 402,
    slow: Q.get('slow') === '4' ? 4 : 1, rm: Q.get('rm') === '1', bare: Q.get('bare') === '1' };
  if (S.bare) document.body.classList.add('bare');
  const ifr = $('#screen');
  const here = (f) => new URL(f, location.href).href;

  function seg(sel, items, cur, key) {
    $(sel).innerHTML = items.map(([v, l]) => `<button type="button" role="radio" aria-checked="${String(v) === String(cur)}" data-${key}="${v}">${l}</button>`).join('');
  }
  function controls() {
    $('#vers').innerHTML = Object.entries(VERS).map(([k, [t, d]]) => `<button type="button" class="ver" role="radio" aria-checked="${S.ver === k}" data-ver="${k}"><span class="ver__l">${k.toUpperCase()}</span><span><span class="ver__t">${t}</span><span class="ver__d">${d}</span></span><span class="ver__c" aria-hidden="true">${icon('checkCircleFill')}</span></button>`).join('');
    seg('#theme', [['light', 'Light'], ['dark', 'Dark']], S.theme, 'theme');
    seg('#width', [[360, '360'], [402, '402']], S.w, 'w');
    seg('#slow', [[1, '1×'], [4, 'Slow ×4']], S.slow, 'slow');
    seg('#rmseg', [['0', 'Off'], ['1', 'On']], S.rm ? '1' : '0', 'rm');
  }
  function syncUrl() {
    const p = new URLSearchParams({ v: S.ver, theme: S.theme, w: S.w });
    if (S.slow !== 1) p.set('slow', S.slow); if (S.rm) p.set('rm', '1'); if (S.bare) p.set('bare', '1');
    history.replaceState(null, '', '?' + p);
  }
  function fit() {
    const h = SIZES[S.w], ph = $('#ph'), dev = $('#dev'), box = $('#devbox');
    Object.assign(ph.style, { width: `${S.w}px`, height: `${h}px` });
    $('#cap').textContent = `${S.w} × ${h}`;
    if (S.bare) return;
    const pad = 20, avail = Math.max(320, innerHeight - 120), scale = Math.min(1, avail / (h + pad));
    dev.style.transform = `scale(${scale})`;
    Object.assign(box.style, { width: `${(S.w + pad) * scale}px`, height: `${(h + pad) * scale}px` });
  }
  let gen = 0;
  function load() {
    document.documentElement.dataset.theme = S.theme;
    const my = ++gen;
    ifr.classList.remove('is-ready');
    ifr.onload = () => inject(my);
    ifr.src = here(`../../../UI_Screens/S04-university/index.html?proto=1&theme=${S.theme}&n12=${S.ver}${S.rm ? '&rm=1' : ''}`);
  }
  const wait = (fn, ms = 4000) => new Promise((res, rej) => { const t0 = performance.now(); (function f() { let v; try { v = fn(); } catch (e) { v = null; } if (v) return res(v); if (performance.now() - t0 > ms) return rej(new Error('timeout')); requestAnimationFrame(f); })(); });
  async function inject(my) {
    const w = ifr.contentWindow, d = ifr.contentDocument;
    try { await wait(() => w.S04 && d.querySelector('#s04-list .s04-row')); } catch (e) { console.warn('n012: S04 did not render'); return; }
    if (my !== gen) return;
    w.N12CFG = { ver: S.ver, slow: S.slow, reduce: S.rm };
    await new Promise((res) => { const l = d.createElement('link'); l.rel = 'stylesheet'; l.href = here('rail.css'); l.onload = res; l.onerror = res; d.head.appendChild(l); });
    for (const f of ['s04-wire.js', 'rail.js']) await new Promise((res) => { const s = d.createElement('script'); s.src = here(f); s.onload = res; s.onerror = res; d.body.appendChild(s); });
    if (my !== gen) return;
    requestAnimationFrame(() => { ifr.classList.add('is-ready'); document.body.dataset.ready = S.ver; });
  }
  document.addEventListener('click', (e) => {
    const b = e.target.closest('button'); if (!b) return;
    if (b.dataset.ver) S.ver = b.dataset.ver;
    else if (b.dataset.theme) S.theme = b.dataset.theme;
    else if (b.dataset.w) S.w = +b.dataset.w;
    else if (b.dataset.slow) S.slow = +b.dataset.slow;
    else if (b.dataset.rm) S.rm = b.dataset.rm === '1';
    else return;
    delete document.body.dataset.ready;
    controls(); syncUrl(); fit(); load();
  });
  // radiogroups: arrow keys move the choice
  document.addEventListener('keydown', (e) => {
    const g = e.target.closest('[role="radiogroup"]'); if (!g || !['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'].includes(e.key)) return;
    const bs = [...g.querySelectorAll('[role="radio"]')], i = bs.indexOf(e.target.closest('[role="radio"]'));
    const n = bs[(i + (e.key === 'ArrowRight' || e.key === 'ArrowDown' ? 1 : -1) + bs.length) % bs.length];
    e.preventDefault(); n.click(); requestAnimationFrame(() => { const m = [...g.querySelectorAll('[role="radio"]')].find((x) => x.getAttribute('aria-checked') === 'true'); m?.focus(); });
  });
  addEventListener('resize', fit);
  controls(); fit(); load();
})();

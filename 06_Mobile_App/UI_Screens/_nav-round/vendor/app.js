/* COPY for the nav round (_nav-round/vendor/app.js, 2026-11-05). Changes vs _shared/app.js: mount() draws NavRound's capsule row
   instead of the stock nav + floating Scan; nav taps switch the capsule in place; scroll condenses V2; doc and Scan taps stay on this page.
   Plix Phase 06 · shared screen shell for the anchor-screen directions.
   URL params (all optional): theme=light|dark · state=populated|empty|guest · data=demo|worst|one · doc=<id> · added=<n>
   Each direction file calls P.mount({ screen, dir, render, after }). Everything visual comes from the design system
   (tokens.css + components.css) and _shared/app.css. Copy comes from voice-and-tone §4; new strings are listed in HANDOFF.md. */
(function () {
  'use strict';
  const I = window.PlixIcons, PD = window.PlixData, PG = window.PlixPages;
  const q = new URLSearchParams(location.search);
  const params = { round: Number(q.get('round') || 1), r: Number(q.get('r') || 1), t: Number(q.get('t') || 3), m: Number(q.get('m') || 1), slow: q.get('slow') === '1', rm: q.get('rm') === '1', ranks: q.get('ranks') === '1', io: q.get('io') === '1', ic: Number(q.get('ic') || 0), ph: Number(q.get('ph') || 0), edge: Number(q.get('edge') || 0), v: Number(q.get('v') || 1), active: q.get('active') || 'library', scrolled: q.get('scroll') === '1', glass: q.get('glass') === '1', theme: q.get('theme') === 'dark' ? 'dark' : 'light', state: q.get('state') || 'populated', data: q.get('data') || 'demo', doc: q.get('doc'), added: Number(q.get('added') || 0) };
  document.documentElement.dataset.theme = params.theme;
  const data = PD.sets[params.data] || PD.sets.demo;
  // states: populated · empty · guest · loading (skeleton) · offline · error. Only "guest" is signed out.
  const guest = params.state === 'guest';
  const offline = params.state === 'offline', loading = params.state === 'loading', failed = params.state === 'error';
  if ('scrollRestoration' in history) history.scrollRestoration = 'manual';
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  const icon = (n) => I[n] || '';

  // ---------- formatting (voice-and-tone §3: digits, ICU plurals, tabular) ----------
  const nf = new Intl.NumberFormat('en');
  const num = (n) => nf.format(n);
  const pl = (n, one, many) => `${num(n)} ${n === 1 ? one : many}`;
  const pages = (n) => pl(n, 'page', 'pages');
  const mb = (n) => `${n.toFixed(1)} MB`;
  const sizePages = (r) => `${mb(r.mb)} · ${pages(r.pages)}`;
  const badge = (n) => (n > 99 ? '99+' : String(n));
  const helped = (n) => `Helped ${pl(n, 'student', 'students')}`;
  const tagLabel = (t) => `${t.h}, ${t.t[0].toUpperCase() + t.t.slice(1)} Tag`;

  // ---------- small builders ----------
  const tag = (t, cls = '') => `<span class="px-tag ${cls}" data-tag="${t.t}" role="img" aria-label="${esc(tagLabel(t))}"><span class="px-tag__emoji" aria-hidden="true">${t.e}</span><span class="px-tag__h" aria-hidden="true">${esc(t.h)}</span></span>`;
  const avatar = (t, size = 40, cls = '') => `<span class="px-avatar ${cls}" data-tag="${t.t}" style="--size:${size}px" role="img" aria-label="${esc(tagLabel(t))}"><span aria-hidden="true">${t.e}</span></span>`;
  // a page thumbnail: lazily drawn paper. key = registered spec key, i = page index
  const paper = (key, i, cls = '', label = '') => `<span class="paper ${cls}" data-pg="${key}|${i}" data-pg-label="${esc(label)}"></span>`;
  function regDoc(d) {
    // one spec per session so the handwritten date on each page matches its class
    let idx = 0;
    d.sessions.forEach((s, si) => {
      PG.register(`${d.id}@${si}`, Object.assign({}, d.spec, { date: PD.handDate(s.date), seed: d.id }));
      s.from = idx; idx += s.n; s.to = idx - 1; s.label = PD.label(s.date); s.key = `${d.id}@${si}`;
    });
    PG.register(d.id, Object.assign({}, d.spec, { date: PD.handDate(d.sessions[0].date), seed: d.id }));
    return d;
  }
  data.docs.forEach(regDoc);
  const regRes = (r) => { PG.register(r.id, Object.assign({ code: r.code }, r.spec)); return r; };
  Object.values(data.explore).forEach((list) => list.forEach(regRes));
  // page i of a doc -> the session key that holds it
  const pageKey = (d, i) => { const s = d.sessions.find((s) => i >= s.from && i <= s.to) || d.sessions[d.sessions.length - 1]; return `${s.key}|${i}`; };
  const docPaper = (d, i, cls = '', label) => `<span class="paper ${cls}" data-pg="${pageKey(d, i)}" data-pg-label="${esc(label || `${d.title}, page ${i + 1}`)}"></span>`;

  const syncState = (d) => d.sync === 'waiting' ? `<span class="px-sync px-sync--waiting">${icon('clock')}Waiting to back up</span>`
    : d.sync === 'failed' ? `<span class="px-sync px-sync--failed">${icon('alert')}Backup failed · Retry</span>` : '';
  // the same flags as words, for the row's screen-reader label (the button's aria-label hides its children)
  const flagWords = (d) => [d.status === 'live' ? 'Live' : d.status === 'review' ? 'In review' : '', guest ? '' : d.sync === 'waiting' ? 'Waiting to back up' : d.sync === 'failed' ? 'Backup failed' : ''].filter(Boolean).map((w) => `, ${w}`).join('');
  const status = (d) => d.status === 'live' ? `<span class="px-status px-status--live">${icon('globe')}Live</span>`
    : d.status === 'review' ? `<span class="px-status px-status--review">${icon('clock')}In review</span>` : '';

  // ---------- shell ----------
  const statusBar = () => `<div class="app-status" aria-hidden="true"><span class="plix-num">9:30</span><span class="app-status__icons">
    <svg viewBox="0 0 16 16"><path d="M8 13.5 1.2 6.3a9.6 9.6 0 0 1 13.6 0Z" fill="currentColor"/></svg>
    <svg viewBox="0 0 16 16"><path d="M14.5 2v12H2.5Z" fill="currentColor"/></svg>
    <svg viewBox="0 0 16 16"><rect x="4.5" y="1.5" width="7" height="13" rx="1.5" fill="none" stroke="currentColor"/><rect x="6" y="5" width="4" height="8" rx=".5" fill="currentColor"/></svg></span></div>`;

  // nav bar + Scan come from nav.js (one swappable component; the nav redesign drops in there)
  const navCtx = () => ({ guest, icon, num, badge, me: PD.people.me, libraryBadge: !guest && !['empty', 'loading'].includes(params.state) ? data.libraryBadge : 0 });
  const fab = (label, ic, aria) => window.PlixNav.fab(label, ic, aria, navCtx());

  // ---------- navigation between direction screens ----------
  const FILES = { a: 'a-pile.html', b: 'b-term.html', c: 'c-index.html' };
  const FOLDERS = { S10: 'S10-library', S12: 'S12-document', S30: 'S30-explore' };
  let DIR = 'a';
  function go(screen, extra = {}) {
    const p = new URLSearchParams(location.search);
    ['doc', 'added'].forEach((k) => p.delete(k));
    Object.entries(extra).forEach(([k, v]) => p.set(k, v));
    location.href = `../${FOLDERS[screen]}/${FILES[DIR]}?${p}`;
  }

  // ---------- snackbar, menus, review notes ----------
  let snackTimer;
  function snackbar(msg, actions = [], opts = {}) {
    const root = document.querySelector('.app-main');
    root.querySelector('.app-snack')?.remove();
    const el = document.createElement('div');
    el.className = 'app-snack px-snackbar';
    el.setAttribute('role', 'status');
    el.innerHTML = `<span class="px-snackbar__msg">${esc(msg)}</span>` + (actions.length ? `<span class="px-snackbar__acts">${actions.map((a, i) => `<button class="px-snackbar__act px-focusable" data-i="${i}">${esc(a.label)}</button>`).join('')}</span>` : '');
    root.appendChild(el);
    document.body.classList.add('has-snack');
    el.querySelectorAll('button').forEach((b) => b.addEventListener('click', () => { actions[b.dataset.i].run?.(); closeSnack(); }));
    clearTimeout(snackTimer);
    snackTimer = setTimeout(closeSnack, opts.ms || (actions.length ? 6000 : 4000));
  }
  function closeSnack() { const el = document.querySelector('.app-snack'); if (!el) return; el.classList.add('is-leaving'); document.body.classList.remove('has-snack'); setTimeout(() => el.remove(), 160); }
  // Review-only note for actions whose screens come after the pick (S40, S42, S05…). Not product copy.
  const note = (what) => snackbar(`${what} isn't in this slice yet`);

  let openMenu = null;
  function menu(anchor, items, cls = '') {
    closeMenu();
    const root = document.querySelector('.app-main');
    const el = document.createElement('div');
    el.className = `px-menu is-entering app-menu ${cls}`;
    el.setAttribute('role', 'menu');
    el.innerHTML = items.map((it, i) => it === '-' ? '<div class="px-menu__sep" role="separator"></div>' :
      it.radio ? `<button class="px-menu__item px-sl px-focusable" role="menuitemradio" aria-checked="${!!it.checked}" data-i="${i}">${esc(it.label)}${it.checked ? icon('tick') : ''}</button>`
        : `<button class="px-menu__item px-sl px-focusable ${it.danger ? 'px-menu__item--danger' : ''}" role="menuitem" data-i="${i}">${icon(it.icon)}${esc(it.label)}</button>`).join('');
    root.appendChild(el);
    el.querySelectorAll('[data-i]').forEach((b) => b.addEventListener('click', (e) => { e.stopPropagation(); closeMenu(); items[b.dataset.i].run?.(); }));
    openMenu = { el, anchor };
    anchor?.setAttribute('aria-expanded', 'true');
    el.querySelector('button')?.focus({ preventScroll: true });
  }
  function closeMenu() { if (!openMenu) return; openMenu.anchor?.setAttribute('aria-expanded', 'false'); openMenu.el.remove(); openMenu = null; }
  document.addEventListener('click', (e) => { if (openMenu && !openMenu.el.contains(e.target) && !openMenu.anchor?.contains(e.target)) closeMenu(); });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') { if (openMenu) { const a = openMenu.anchor; closeMenu(); a?.focus(); } else closeSnack(); } });

  // ---------- scroll: Scan button shrinks on scroll down, grows on scroll up; app bar gets its line ----------
  function wireScroll(sc) {
    let last = sc.scrollTop;
    sc.addEventListener('scroll', () => {
      const y = sc.scrollTop, f = document.querySelector('[data-fab]');
      document.querySelectorAll('.px-appbar, .px-appbar-large').forEach((b) => b.classList.toggle('is-scrolled', y > 2));
      const r = document.querySelector('.cap-row--v2');
      if (Math.abs(y - last) > 6) { r?.classList.toggle('is-condensed', y > last && y > 24); last = y; }
    }, { passive: true });
  }

  // ---------- tabs: aria-selected + panels ----------
  function wireTabs(root) {
    root.querySelectorAll('.px-tabs').forEach((bar) => {
      const tabs = [...bar.querySelectorAll('.px-tab')];
      const select = (t) => {
        tabs.forEach((x) => { const on = x === t; x.setAttribute('aria-selected', on); x.tabIndex = on ? 0 : -1; const p = document.getElementById(x.getAttribute('aria-controls')); if (p) p.hidden = !on; });
        t.scrollIntoView({ block: 'nearest', inline: 'nearest' });
        PG.hydrate();
      };
      tabs.forEach((t) => {
        t.addEventListener('click', () => select(t));
        t.addEventListener('keydown', (e) => { const i = tabs.indexOf(t); const n = e.key === 'ArrowRight' ? tabs[i + 1] : e.key === 'ArrowLeft' ? tabs[i - 1] : null; if (n) { n.focus(); select(n); } });
      });
    });
  }

  // ---------- mount ----------
  let navState;
  function drawNav() {
    const el = document.querySelector('.app-bottom');
    const scan = navState.active === 'library' || navState.active === 'explore';
    const badge = params.state === 'empty' ? 0 : data.libraryBadge;
    if (params.round === 3) {
      /* round 3: one live controller, mounted once, so tab switches animate instead of re-rendering */
      window.NavR3.mount(el, { t: params.t, m: params.m, active: navState.active, guest, badge, dot: true, slow: params.slow, reduce: params.rm, ranks: params.ranks, io: params.io, ic: params.ic, ph: params.ph, edge: params.edge,
        onTab: (k) => { navState.active = k; }, onScan: () => note('The scanner') });
      return;
    }
    el.innerHTML = params.round === 2
      ? window.NavR2.bottom({ r: params.r, active: navState.active, guest, badge, dot: true, scan })
      : window.NavRound.row({ v: params.v, active: navState.active, guest, badge, dot: true, scan, condensed: navState.condensed, glass: params.glass }) + '<div class="app-gesture" aria-hidden="true"><i></i></div>';
    el.querySelectorAll('[data-nav]').forEach((b) => b.addEventListener('click', () => { navState.active = b.dataset.nav; navState.condensed = false; drawNav(); el.querySelector(`[data-nav="${navState.active}"]`)?.focus(); }));
    el.querySelector('[data-fab]')?.addEventListener('click', () => note('The scanner'));
  }
  function mount(cfg) {
    DIR = cfg.dir;
    document.body.classList.add('px-surface', 'app', 'cap-app');
    if (params.round === 2 && params.r === 3) document.body.classList.add('is-docked');
    document.body.dataset.screen = cfg.screen;
    document.body.innerHTML = `${statusBar()}<main class="app-main"><div class="scroll" tabindex="-1">${cfg.render()}</div></main><div class="app-bottom"></div>`;
    navState = { active: params.active, condensed: params.scrolled };
    drawNav();
    const sc = document.querySelector('.scroll');
    wireScroll(sc); wireTabs(document);
    document.querySelectorAll('[data-open-doc]').forEach((b) => b.addEventListener('click', () => note('The document (S12)')));
    document.querySelectorAll('[data-note]').forEach((b) => b.addEventListener('click', () => note(b.dataset.note)));
    cfg.after?.();
    PG.hydrate();
    if (params.scrolled) { sc.scrollTop = Number(q.get('st') || 520); document.querySelectorAll('.px-appbar').forEach((b) => b.classList.add('is-scrolled')); PG.hydrate(); }
  }

  window.P = { params, data, guest, offline, loading, failed, esc, icon, num, pl, pages, mb, sizePages, badge, helped, tag, avatar, paper, docPaper, regDoc, syncState, status, flagWords,
    fab, go, snackbar, closeSnack, note, menu, closeMenu, mount, people: PD.people, label: PD.label };
})();

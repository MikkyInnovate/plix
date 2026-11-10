/* Plix prototype · the router (Phase 06 Step 3). Runs the approved screen pages in frames and makes them one app:
   - 4 tab stacks (Library · Explore · Leaderboard · Me), each with its own back stack, plus layers above them (sheets and full-screen tasks).
   - Pushes slide in iOS-style while the floating nav (and Scan) hold still; sheets rise and drag down to dismiss. Tab taps play the L1 liquid
     lens (DS v0.2.7, _shared/nav.js): the motion is handed from page to page (PlixNav.snapshot / adopt), so it never restarts on a swap, and Scan
     falls into the bar or rises out of it on tab changes and on pushes and pops.
   - Back: close the sheet → pop the stack → go to the landing tab. Browser back and the Android back gesture do the same (a history guard).
   - Every page is fully rendered off screen before it moves (no layout jank), and the next likely page is preloaded.
   The pages hand their navigations to window.PlixProto through the ?proto=1 hook in _shared (app.js P.nav / P.note / P.back).
   Screen behaviour that the static frames don't carry lives in wire.js. All data is made up for the demo. */
(function () {
  'use strict';
  const $ = (s, r = document) => r.querySelector(s);
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const raf2 = (w = window) => new Promise((r) => w.requestAnimationFrame(() => w.requestAnimationFrame(r)));
  const BASE = new URL('../UI_Screens/', location.href);
  const reduce = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const tok = (n) => getComputedStyle(document.documentElement).getPropertyValue(n).trim();
  const ms = (n) => parseFloat(tok(n)) || 300;

  // ---------- the screens: id -> page ----------
  const R = {
    S01: 'S01-splash/index.html', S01b: 'S01b-intro/index.html', S02: 'S02-studying/index.html', S03: 'S03-looking-for/index.html', S04: 'S04-university/index.html',
    S05: 'S05-sign-in/index.html', S06: 'S06-create-tag/index.html', S07: 'S07-welcome/index.html', S08: 'S08-level/index.html',
    S10: 'S10-library/a-pile.html', S11: 'S11-folder/a-pile.html', S12: 'S12-document/a-pile.html', S12f: 'S12-first-document/index.html', T1: 'T1-pages-added/index.html',
    S13: 'S13-edit-pages/a-pile.html', S14: 'S14-saved/a-pile.html', S15: 'S15-downloads/a-pile.html', S16: 'S16-shared-with-me/a-pile.html', S17: 'S17-requests/a-pile.html',
    S20: 'S20-scanner/index.html', S21: 'S21-save-sheet/index.html', S22: 'S22-import/index.html',
    S30: 'S30-explore/a-pile.html', S31: 'S31-results/a-pile.html', S32: 'S32-resource/a-pile.html', S33: 'S33-viewer/a-pile.html',
    S40: 'S40-publish/index.html', S41: 'S41-published/index.html', T2: 'T2-published-toast/index.html', PERM: 'SYS-perm-notifications/index.html',
    S50: 'S50-top-contributors/index.html', S51: 'S51-how-points-work/index.html', S60: 'S60-me/index.html', S61: 'S61-public-profile/index.html',
    S62: 'S62-settings/index.html', S62b: 'S62-blocked/index.html', S62i: 'S62-icon-launcher-earn/index.html', S63: 'S63-delete-account/index.html', S64: 'S64-privacy/index.html', S65: 'S65-terms/index.html',
    T3: 'T3-helped/index.html', T4: 'T4-top10/index.html', ICON: 'ICON-earned-icon/index.html',
    // review hosts for overlays: the prototype draws these live over the real screen (wire.js), it never loads the host page
    'S10-folder': 'S10-folder-new-folder/a-pile.html', 'S11-dialogs': 'S11-dialogs-folder/a-pile.html', 'S12-add': 'S12-add-pages/a-pile.html', 'S12-more': 'S12-more-menu/a-pile.html',
    'S12-move': 'S12-move-pages/a-pile.html', 'S32-share': 'S32-share-menu/a-pile.html', S34: 'S34-report-sheet/a-pile.html', S42: 'S42-send-sheet/a-pile.html', S43: 'S43-sent/a-pile.html'
  };
  const FOLDER = Object.fromEntries(Object.entries(R).map(([id, p]) => [p.split('/')[0], id]));
  const SHEETS = new Set(['S05', 'S20', 'S21', 'S22', 'S40', 'S41', 'T2', 'PERM']);
  const ROOTS = { S10: 'library', S30: 'explore', S50: 'rank', S60: 'me' };
  const LIBTABS = new Set(['S10', 'S14', 'S15', 'S16']); // tabs inside Library: they replace each other, they don't push
  // the tab whose stack a screen belongs to (the tab its page lights); unlisted screens open in the tab you're on
  const OWNER = { S10: 'library', S11: 'library', S12: 'library', S12f: 'library', T1: 'library', S13: 'library', S14: 'library', S15: 'library', S16: 'library', S17: 'library',
    S30: 'explore', S31: 'explore', S32: 'explore', S50: 'rank', S60: 'me', S62: 'me', S62i: 'me', S63: 'me', S64: 'me', S65: 'me' };
  const OFFLINE_OK = new Set(['S10', 'S11', 'S12', 'S14', 'S15', 'S16', 'S17', 'S30', 'S31', 'S32', 'S33', 'S50', 'S60', 'S61', 'S62', 'S63', 'S64', 'S65']);
  const TABS = ['library', 'explore', 'rank', 'me'];

  // ---------- state (saved on this browser; every read and write can fail in a private window) ----------
  const KEY = 'plix-proto-v1';
  const FIRST = () => ({ theme: 'light', online: true, persona: 'fresher', signedIn: false, tag: null, stage: 'new', answered: false, hasDoc: false, published: false, permAsked: false, appIcon: 'plix', myUni: null, myLevel: null });
  // a week later: the same student (same Tag, same MTH 101 notes, grown by three classes), now with a few saved and received items
  const RETURNING = () => ({ theme: S.theme, online: S.online, persona: 'member', signedIn: true, tag: S.tag, stage: 'done', answered: true, hasDoc: true, published: S.published, permAsked: true, appIcon: S.appIcon || 'plix', myUni: S.myUni, myLevel: S.myLevel });
  let S = FIRST();
  try { const s = JSON.parse(localStorage.getItem(KEY) || 'null'); if (s && typeof s === 'object') S = Object.assign(FIRST(), s); } catch (e) { /* no storage: start fresh */ }
  const save = () => { try { localStorage.setItem(KEY, JSON.stringify(S)); } catch (e) { /* not saved */ } };
  if (!['light', 'dark'].includes(S.theme)) S.theme = 'light';
  const fresher = () => S.persona === 'fresher';
  const week = () => S.persona === 'member';
  const guest = () => !S.signedIn;
  const landing = () => (fresher() && !S.hasDoc ? 'explore' : 'library');

  // ---------- urls ----------
  // p: the screen's own params (v, doc, added, state…). The prototype adds theme, the signed-in Tag, the network and guest state, and the fresher's data.
  function url(id, p = {}) {
    const q = new URLSearchParams();
    q.set('proto', '1'); q.set('theme', S.theme);
    Object.entries(p).forEach(([k, v]) => { if (v !== undefined && v !== null && !['proto', 'theme', 'me', 'fresh', 'pub', 'cur', 'myuni', 'mylevel', 'priv', 'blocked'].includes(k)) q.set(k, v); });
    if (S.tag && S.signedIn) q.set('me', `${S.tag.h}|${S.tag.t}|${S.tag.e}`);
    if (S.privateDoc && ['S60', 'S12', 'S12f'].includes(id)) q.set('priv', S.privateDoc);
    if (id === 'S62' && S.blocked != null) q.set('blocked', S.blocked);
    if (fresher() || week()) {
      // the student's own data: the fresher's first document, or the same notes a week later (fresh=week)
      const mine = fresher() ? ['S10', 'S11', 'S12f', 'T1', 'S14', 'S15', 'S16', 'S17', 'S21', 'S40', 'S60', 'S62', 'S62i']
        : ['S10', 'S11', 'S12', 'S12-add', 'S12-more', 'S12-move', 'S13', 'S14', 'S15', 'S16', 'S17', 'S21', 'S40', 'S60', 'S62', 'S62i'];
      if (mine.includes(id) && !q.has('data')) { q.set('data', 'one'); q.set('fresh', fresher() ? '1' : 'week'); if (S.published) q.set('pub', '1'); }
      if (id === 'S10' && !S.hasDoc) q.set('state', 'empty');
      if (id === 'S30' && S.answered) q.set('picks', 'done');
      if (id === 'S50' && S.signedIn && !q.has('v')) q.set('v', 'unranked');
      if (id === 'S60' && S.signedIn && !S.published && !q.has('v')) q.set('state', 'empty');
    }
    if ((id === 'S62' || id === 'S62i') && S.appIcon) q.set('cur', S.appIcon);
    if (id === 'S31' && S.myUni) q.set('myuni', S.myUni); // what the student already told us: S31 drops those filter chips and ranks their notes first
    if (id === 'S31' && S.myLevel) q.set('mylevel', S.myLevel.label);
    if (id === 'S12f' && p.v !== 'waiting') q.set('v', S.published ? 'live' : S.signedIn ? 'member' : 'guest');
    const st = q.get('state');
    if (!st || st === 'guest' || st === 'populated') {
      if (!S.online && OFFLINE_OK.has(id)) q.set('state', 'offline');
      else if (guest()) q.set('state', 'guest');
      else q.delete('state');
    }
    return new URL(R[id] + '?' + q, BASE).href;
  }
  function parse(abs) {
    const u = new URL(abs, location.href);
    const parts = u.pathname.split('/');
    const id = FOLDER[parts[parts.length - 2]];
    const p = Object.fromEntries(u.searchParams);
    ['proto', 'theme', 'me', 'fresh', 'pub', 'cur', 'myuni', 'mylevel', 'priv', 'blocked', 'fit', 'fid'].forEach((k) => delete p[k]);
    if (p.state === 'guest' || p.state === 'offline') delete p.state; // the prototype decides these from its own state
    if (p.data === 'one' && (fresher() || week())) delete p.data;
    return { id, p };
  }

  // ---------- pages ----------
  const pagesEl = $('[data-pages]'), screenEl = $('[data-screen]'), navClone = $('[data-navclone]'), sysEl = $('[data-sys]');
  const all = new Set();
  let seq = 0;
  function create(id, p, kind = 'page', lazy = false) {
    const e = { n: ++seq, id, p, kind, url: url(id, p) };
    const wrap = document.createElement('div');
    wrap.className = 'pg is-hidden' + (kind === 'sheet' ? ' is-clear' : '');
    const f = document.createElement('iframe');
    f.title = `Plix ${id}`;
    f.setAttribute('allow', 'clipboard-write');
    const dim = document.createElement('div'); dim.className = 'pg__dim';
    wrap.append(f, dim);
    f.src = e.url; // set before it joins the document: a new frame never adds a history entry
    if (!lazy) pagesEl.appendChild(wrap);
    Object.assign(e, { wrap, frame: f, dim });
    const ready = new Promise((res) => f.addEventListener('load', async () => {
      e.win = f.contentWindow; e.doc = f.contentDocument;
      try { await prep(e); } catch (err) { console.warn('prototype: prep', id, err); }
      res(e);
    }, { once: true }));
    // a lazy page (a tab you aren't on, PERF.md) loads the first time anything waits on it, or in idle time after the first screen (idleLoad)
    Object.defineProperty(e, 'ready', { configurable: true, get() { if (!wrap.isConnected && all.has(e)) pagesEl.appendChild(wrap); return ready; } });
    all.add(e);
    return e;
  }
  // the lazy pages load one at a time once the main thread is free, so they never compete with the screen on show
  function idleLoad() {
    const idle = (f) => (window.requestIdleCallback ? requestIdleCallback(f, { timeout: 1200 }) : setTimeout(f, 250));
    const go = () => { const e = [...all].find((x) => !x.wrap.isConnected); if (e) e.ready.then(() => idle(go)); };
    idle(go);
  }
  async function prep(e) {
    const d = e.doc, w = e.win, html = d.documentElement;
    html.classList.add('proto');
    if (e.kind === 'sheet') html.classList.add('proto-sheet');
    const link = d.createElement('link'); link.rel = 'stylesheet'; link.href = ($('link[data-frame-css]') || {}).href || new URL('frame.css', location.href).href; d.head.appendChild(link);
    await new Promise((r) => { link.onload = link.onerror = r; });
    // iPhone test bench only (index.html?device=…, see proto.css): the page pads past its own 32 status band and 24 gesture band to the
    // island and home-indicator zones; scrims and full-bleed pages still reach the glass because the padding is inside the body
    if (document.documentElement.classList.contains('dev-ios') && matchMedia('(max-width: 440px)').matches) {
      html.classList.add('proto-dev');
      const st = d.createElement('style');
      st.textContent = 'html.proto-dev body{box-sizing:border-box;padding-top:calc(59px - var(--plix-space-8));padding-bottom:calc(34px - var(--plix-space-6))}'
        + 'html.proto-dev .s1-sheetwrap{top:calc(59px + var(--plix-space-4))}';
      d.head.appendChild(st);
    }
    // the page is ready once its fonts, art and slice shells have settled
    const settle = async () => {
      for (let i = 0; i < 60 && !(d.querySelector('.app-main, main, .s1-sheetwrap, .s1-moment') && (w.P || w.S1)); i++) await wait(25);
      if (d.body.classList.contains('s1-static')) for (let i = 0; i < 60 && !w.__s1Ready; i++) await wait(25);
      await Promise.race([Promise.all([d.fonts.ready, w.P && w.P.artReady]), wait(1500)]);
    };
    await settle();
    e.hasNav = !!d.querySelector('.app-bottom .pn-cap');
    e.navKey = d.querySelector('.app-bottom.pn')?.dataset.active || null;
    w.history.back = () => API.back(); // a page's own history.back() is the app's back
    window.PlixWire.page(e, API);
    await raf2(w);
  }
  function destroy(e) { if (!e) return; all.delete(e); e.wrap.remove(); }
  function show(e, z) { e.wrap.style.zIndex = z; e.wrap.classList.remove('is-hidden'); reveal(e); }
  function reveal(e) {
    if (e.revealed) return; e.revealed = true;
    const html = e.doc.documentElement;
    e.win.requestAnimationFrame(() => e.win.requestAnimationFrame(() => { html.classList.add('proto-in'); window.PlixWire.revealed(e, API); }));
  }
  const hide = (e) => e && e.wrap.classList.add('is-hidden');

  // preload: the next likely page, rendered off screen, taken as is when it's opened
  const pool = new Map();
  function preload(id, p = {}, kind) {
    const u = url(id, p);
    if (pool.has(u) || pool.size > 5) return;
    for (const e of all) if (e.url === u && !e.revealed) return;
    const e = create(id, p, kind || (SHEETS.has(id) ? 'sheet' : 'page'));
    pool.set(u, e);
  }
  function take(id, p, kind) {
    const u = url(id, p), e = pool.get(u);
    if (e) { pool.delete(u); e.kind = kind; return e; }
    return create(id, p, kind);
  }
  function flushPool() { pool.forEach(destroy); pool.clear(); }

  // ---------- the model ----------
  const tabs = { library: [], explore: [], rank: [], me: [] };
  let tab = 'explore';
  const layers = []; // { kind: 'sheet' | 'stack', pages: [entry], modal }
  const tabTop = () => tabs[tab][tabs[tab].length - 1];
  const topLayer = () => layers[layers.length - 1];
  const current = () => { const L = topLayer(); return L ? L.pages[L.pages.length - 1] : tabTop(); };
  const findEntry = (win) => [...all].find((e) => e.win === win);
  function stackOf(e) { for (const k of TABS) if (tabs[k].includes(e)) return tabs[k]; for (const L of layers) if (L.pages.includes(e)) return L.pages; return null; }
  function zOf(e) { for (const k of TABS) if (tabs[k].includes(e)) return 1 + tabs[k].indexOf(e); const i = layers.findIndex((L) => L.pages.includes(e)); return i < 0 ? 95 : 100 + i * 20 + layers[i].pages.indexOf(e); } // 95: a page on its way out

  // what's on screen: the tab's top page, then each layer's top page (sheets are see-through; a full-screen layer hides what's under it)
  function paint() {
    let opaque = -1; layers.forEach((L, i) => { if (L.kind === 'stack') opaque = i; });
    const vis = new Set();
    if (opaque < 0 && tabTop()) vis.add(tabTop());
    layers.forEach((L, i) => { if (i >= opaque) vis.add(L.pages[L.pages.length - 1]); });
    for (const e of all) { if (vis.has(e)) show(e, zOf(e)); else if (!e.moving) hide(e); }
    themeChrome();
    where();
  }
  // the shell's status bar and home indicator follow the screen under them (white on the dark scanner and splash)
  function themeChrome() {
    const top = current(), dark = S.theme === 'dark';
    const onDark = !!sysEl.querySelector('.scan') || (top && top.id === 'S01' && dark);
    $('.sbar').classList.toggle('is-on-dark', onDark || dark);
    $('.hbar').classList.toggle('is-on-dark', onDark || dark);
    const m = $('meta[name="theme-color"]'); if (m) m.content = tok('--plix-background');
  }

  // ---------- motion ----------
  let busy = 0, queued = null;
  const lock = () => { busy++; screenEl.classList.add('is-busy'); };
  const release = () => { busy = Math.max(0, busy - 1); if (!busy) { screenEl.classList.remove('is-busy'); if (queued) { const q = queued; queued = null; q(); } } };
  const anim = (el, kf, o) => el.animate(kf, Object.assign({ fill: 'both' }, o)).finished.catch(() => {});
  // the nav (and Scan) hold still while pages slide under them: a live copy in the shell (nav.js runs there too) takes over the motion from the
  // page you leave, plays Scan out or back for the page you land on, and hands the motion on at the end. Never throws: no bar, no hold.
  const navOf = (e) => { try { return e && e.win && e.win.PlixNav && e.win.PlixNav.snapshot ? e.win.PlixNav : null; } catch (err) { return null; } };
  const realFab = (e) => (e && e.doc && e.doc.querySelector('.pn-scan[data-fab]:not(.pn-scan--ghost)')) || null;
  function holdNav(from, to) {
    try {
      const bar = from && from.doc && from.doc.querySelector('.app-bottom.pn'); if (!bar) return false;
      navClone.innerHTML = bar.outerHTML;
      const fa = realFab(from), fb = to ? realFab(to) : null, src = fb || fa;
      if (src) {
        const f = document.importNode(src, true);
        f.removeAttribute('style'); f.classList.remove('is-pressed', 'is-collapsed', 'is-gone'); f.tabIndex = -1;
        // both pages have one but with different glyphs (Scan -> Add pages on S12): the old glyph fades out as the new one fades in
        if (fa && fb && fa.innerHTML !== fb.innerHTML && fa.querySelector('svg')) {
          const was = document.importNode(fa.querySelector('svg'), true); f.prepend(was);
          const D = reduce() ? ms('--plix-motion-reduced-duration') : ms('--plix-duration-fast');
          was.animate([{ opacity: 1 }, { opacity: 0 }], { duration: D, fill: 'forwards' });
          f.querySelector('svg:last-child').animate([{ opacity: 0 }, { opacity: 1 }], { duration: D, fill: 'backwards' });
        }
        navClone.appendChild(f);
      }
      const N = window.PlixNav, from0 = navOf(from);
      if (N && N.adopt) {
        const snap = from0 ? from0.snapshot() : null;
        if (snap) N.adopt(snap); else N.reset(bar.dataset.active);
        N.setScan(!!fb && !(to.doc.body.classList.contains('has-snack')));
      }
      return true;
    } catch (err) { console.warn('prototype: holdNav', err); navClone.innerHTML = ''; return false; }
  }
  function releaseNav(to) {
    const N = window.PlixNav, n = navOf(to);
    try { const snap = N && N.snapshot ? N.snapshot() : null; if (snap && n) n.adopt(snap); } catch (err) { /* the page lands at rest */ }
    if (N && N.unbind) N.unbind();
  }
  const navOff = (e, on) => e && e.doc && e.doc.documentElement.classList.toggle('proto-nonav', on);
  // a: the page that stays under, b: the page on top. dir 'in' = b slides in over a; 'out' = b slides away, revealing a.
  async function slide(a, b, dir) {
    const both = a && b && a.hasNav && b.hasNav;
    const [from, to] = dir === 'in' ? [a, b] : [b, a];
    let held = false;
    if (both && holdNav(from, to)) { held = true; navOff(a, true); navOff(b, true); }
    a && (a.moving = true); b.moving = true;
    // a page sliding in starts off screen: without this it showed at rest for the two frames before its slide began
    if (dir === 'in' && !reduce()) b.wrap.style.transform = 'translateX(100%)';
    if (dir === 'in' && reduce()) b.wrap.style.opacity = '0';
    a && show(a, zOf(a) ); show(b, Math.max(zOf(b), a ? zOf(a) + 1 : 0));
    if (a && dir === 'out') b.wrap.style.zIndex = Number(a.wrap.style.zIndex) + 1;
    await raf2();
    const D = dir === 'in' ? ms('--plix-duration-long') : ms('--plix-duration-medium');
    const E = dir === 'in' ? tok('--plix-motion-container-easing') : tok('--plix-motion-state-change-easing');
    const jobs = [];
    if (reduce()) {
      const R0 = ms('--plix-motion-reduced-duration');
      jobs.push(anim(b.wrap, dir === 'in' ? [{ opacity: 0 }, { opacity: 1 }] : [{ opacity: 1 }, { opacity: 0 }], { duration: R0, easing: 'linear' }));
    } else {
      const off = [{ transform: 'translateX(0)' }, { transform: 'translateX(-28%)' }];
      const on = [{ transform: 'translateX(100%)' }, { transform: 'translateX(0)' }];
      jobs.push(anim(b.wrap, dir === 'in' ? on : on.slice().reverse(), { duration: D, easing: E }));
      if (a) {
        jobs.push(anim(a.wrap, dir === 'in' ? off : off.slice().reverse(), { duration: D, easing: E }));
        jobs.push(anim(a.dim, dir === 'in' ? [{ opacity: 0 }, { opacity: 0.12 }] : [{ opacity: 0.12 }, { opacity: 0 }], { duration: D, easing: E }));
      }
    }
    await Promise.all(jobs);
    [a, b].forEach((e) => { if (!e) return; e.wrap.getAnimations().forEach((x) => x.cancel()); e.dim.getAnimations().forEach((x) => x.cancel()); e.moving = false; });
    if (dir === 'in') { b.wrap.style.transform = ''; b.wrap.style.opacity = ''; }
    if (held) releaseNav(to);
    navClone.innerHTML = ''; navOff(a, false); navOff(b, false);
  }
  // Onboarding, S02 <-> S03 <-> S04 (Mikky, n020: "I want the next card to come from below"): the next page rises as a full card with a rounded top, the page behind recedes and dims.
  // Transform and opacity only. nav-scan-fall is critically damped, so the card can't pass the top; Back plays it the other way. The dim sits across the whole screen, so the receding page shows no edge,
  // and it lifts as the card lands: the corners are about to square off, and they must have nothing darker behind them.
  const ONBOARD = new Set(['S01b', 'S02', 'S03', 'S04', 'S08', 'S07']);
  const isRise = (a, b) => !!a && !!b && ONBOARD.has(a.id) && ONBOARD.has(b.id);
  function riseTiming() {
    const w = (2 * Math.PI) / (ms('--plix-spring-nav-scan-fall-response') / 1000), T = 9.2 / w; // settled to within 0.1 %
    const pts = Array.from({ length: 40 }, (_, i) => { const t = (i / 39) * T; return (1 - (1 + w * t) * Math.exp(-w * t)).toFixed(4); });
    pts[39] = '1';
    const curve = `linear(${pts.join(', ')})`;
    return { duration: T * 1000, easing: CSS.supports('animation-timing-function', curve) ? curve : tok('--plix-motion-container-easing') };
  }
  async function rise(a, b, dir) {
    if (reduce()) return slide(a, b, dir); // its reduced branch is the 150 ms cross-fade
    a.moving = true; b.moving = true;
    const R = tok('--plix-radius-sheet'), DIM = 0.12;
    b.wrap.style.overflow = 'hidden'; b.wrap.style.borderRadius = `${R} ${R} 0 0`;
    if (dir === 'in') b.wrap.style.transform = 'translateY(100%)';
    show(a, zOf(a)); show(b, Math.max(zOf(b), zOf(a) + 1));
    if (dir === 'out') b.wrap.style.zIndex = Number(a.wrap.style.zIndex) + 1;
    const scrim = document.createElement('div'); scrim.className = 'pg__dim'; scrim.style.zIndex = a.wrap.style.zIndex; pagesEl.appendChild(scrim); // same z as the page, later in the DOM: above it, under the card
    await raf2();
    const o = riseTiming(), back = (kf) => (dir === 'in' ? kf : kf.slice().reverse().map((k) => ('offset' in k ? { ...k, offset: 1 - k.offset } : k)));
    const scale = tok('--plix-dialog-enter-from-scale');
    await Promise.all([
      anim(b.wrap, back([{ transform: 'translateY(100%)' }, { transform: 'translateY(0)' }]), o),
      anim(a.wrap, back([{ transform: 'scale(1)' }, { transform: `scale(${scale})` }]), o),
      anim(scrim, back([{ opacity: 0, offset: 0 }, { opacity: DIM, offset: 0.85 }, { opacity: 0, offset: 1 }]), o),
    ]);
    [a, b].forEach((e) => { e.wrap.getAnimations().forEach((x) => x.cancel()); e.moving = false; });
    scrim.remove();
    b.wrap.style.transform = ''; b.wrap.style.borderRadius = ''; b.wrap.style.overflow = '';
  }
  async function fadeIn(b) {
    b.moving = true; b.wrap.style.opacity = '0'; show(b, zOf(b)); await raf2(); // starts at 0: no full-opacity frames before the fade (seen on the S01 hand-off, n001)
    await anim(b.wrap, [{ opacity: 0 }, { opacity: 1 }], { duration: reduce() ? ms('--plix-motion-reduced-duration') : ms('--plix-motion-tab-switch-duration'), easing: tok('--plix-motion-tab-switch-easing') });
    b.wrap.style.opacity = ''; b.wrap.getAnimations().forEach((x) => x.cancel()); b.moving = false;
  }
  async function fadeOut(b) {
    b.moving = true;
    await anim(b.wrap, [{ opacity: 1 }, { opacity: 0 }], { duration: reduce() ? ms('--plix-motion-reduced-duration') : ms('--plix-motion-tab-switch-duration'), easing: tok('--plix-motion-tab-switch-easing') });
    b.moving = false;
  }

  // ---------- operations ----------
  function owner(id) { return OWNER[id] || tab; }
  async function push(id, p = {}, opt = {}) {
    if (opt.inLayer && ONBOARD.has(id) && busy) return null; // a second tap on Continue mid-move is ignored
    const e = take(id, p, 'page');
    lock();
    try {
      await e.ready;
      const L = opt.inLayer ? topLayer() : null;
      const st = L ? L.pages : tabs[tab];
      const a = st[st.length - 1];
      st.push(e);
      await (opt.inLayer && isRise(a, e) ? rise : slide)(a, e, 'in');
      paint(); hide(a);
      next(e);
    } finally { release(); sync(); }
    return e;
  }
  // a pushed page (or a stack layer's page) goes, revealing the one under it
  async function pop() {
    const L = topLayer();
    const st = L && L.kind === 'stack' ? L.pages : tabs[tab];
    if (st.length < 2) return false;
    lock();
    try {
      const b = st.pop(), a = st[st.length - 1];
      await (L && L.kind === 'stack' && isRise(a, b) ? rise : slide)(a, b, 'out');
      destroy(b); paint();
    } finally { release(); sync(); }
    return true;
  }
  async function popToRoot(k = tab) {
    const st = tabs[k];
    if (st.length < 2) return;
    if (k !== tab) { st.splice(1).forEach(destroy); return; }
    const top = st[st.length - 1];
    st.splice(1, st.length - 2).forEach(destroy);
    await pop();
    if (top && st.includes(top)) destroy(top);
  }
  // replace a page in place with another state of it (a variant, a Library tab): rendered first, then swapped, scroll kept
  async function swap(old, id, p = {}, opt = {}) {
    const st = stackOf(old);
    const e = take(id, p, old.kind);
    if (opt.instantSheet && e.kind === 'sheet') e.instant = true;
    if (!opt.live) lock();
    try {
      await e.ready;
      if (opt.live) try { const a = old.win && old.win.PlixLibFilter, b = e.win && e.win.PlixLibFilter; if (a && b) b.adopt(a.snapshot(b.landed)); } catch (err) { /* lands at rest */ }
      try {
        const so = old.doc.querySelector('.scroll, [data-fold]'), sn = e.doc.querySelector('.scroll, [data-fold]');
        if (so && sn && opt.keepScroll !== false) sn.scrollTop = so.scrollTop;
      } catch (err) { /* nothing to keep */ }
      const sheetSwap = e.kind === 'sheet';
      // a sheet's next state is already up (no second rise) and borrows the old one's scrim until the old one goes (no double dim)
      if (sheetSwap) { e.doc.documentElement.classList.add('proto-instant', 'proto-in', 'proto-noscrim'); e.revealed = true; }
      if (st) st[st.indexOf(old)] = e;
      e.wrap.style.zIndex = old.wrap.style.zIndex;
      const visible = !old.wrap.classList.contains('is-hidden');
      if (visible) {
        if (opt.fade) await fadeIn(e); else show(e, zOf(e));
      }
      await raf2();
      destroy(old);
      if (sheetSwap) { e.doc.documentElement.classList.remove('proto-noscrim'); await raf2(e.win); e.doc.documentElement.classList.remove('proto-instant'); window.PlixWire.revealed(e, API); }
      paint();
      next(e);
    } finally { if (!opt.live) release(); sync(); }
    return e;
  }
  // Library's filter (n050): its four pages replace each other under one capsule that keeps moving. No lock, so it takes taps while a page loads; the newest tap wins.
  let libTo = null;
  async function libTabSwap(from, id, p) {
    if (libTo) { libTo = { id, p }; return; }
    libTo = { id, p };
    let e = from;
    while (libTo) {
      const t = libTo;
      if (t.id !== e.id) e = await swap(e, t.id, t.p, { live: true, fade: true });
      if (libTo === t) libTo = null;
    }
  }
  async function switchTab(k, opt = {}) {
    if (!TABS.includes(k)) return;
    const a = tabTop();
    if (opt.toRoot) await popToRoot(k);
    if (!tabs[k].length) tabs[k].push(take(ROOTS_OF[k], {}, 'page'));
    const b = tabs[k][tabs[k].length - 1];
    await Promise.all(tabs[k].map((x) => x.ready));
    // the lens (and Scan) carry on in the page you land on, from exactly where they are: no restart, no jump
    const na = a && a !== b ? navOf(a) : null, nb = navOf(b);
    if (na && nb && b.hasNav) {
      try { const snap = na.snapshot(); if (snap && nb.adopt(snap) && b.navKey && snap.active !== b.navKey) nb.go(b.navKey); } catch (err) { console.warn('prototype: nav hand-off', err); }
    }
    tab = k;
    paint();
    if (a && a !== b) resetNav(a);
    // re-tap or switch: the lens in the page you land on is already on its tab
    sync();
  }
  const ROOTS_OF = { library: 'S10', explore: 'S30', rank: 'S50', me: 'S60' };
  // a hidden page's lens goes back to its own tab, without motion (nav.js moved it when the other tab was tapped)
  function resetNav(e) {
    const d = e.doc, cap = d && d.querySelector('.pn-cap'); if (!cap || !e.navKey) return;
    const n = navOf(e);
    if (n && n.reset) { n.reset(e.navKey); return; }
    d.documentElement.classList.add('proto-instant');
    cap.querySelectorAll('.pn-tab').forEach((b) => { const on = b.dataset.nav === e.navKey; b.setAttribute('aria-selected', on); b.tabIndex = on ? 0 : -1; });
    cap.style.setProperty('--i', TABS.indexOf(e.navKey));
    const root = cap.closest('.pn'); if (root) root.dataset.active = e.navKey;
    const scan = d.querySelector('.pn-scan');
    if (scan) { const showIt = e.navKey === 'library' || e.navKey === 'explore'; scan.classList.toggle('is-gone', !showIt); }
    cap.getBoundingClientRect();
    e.win.requestAnimationFrame(() => d.documentElement.classList.remove('proto-instant'));
  }
  let tabNext = null; // a switch on its way: a newer tap only changes where it lands (the lens already went there), it never gets dropped
  async function tapTab(k, from) {
    if (tabNext) { tabNext = k; return; }
    if (busy) { resetNav(from); return; } // a push or sheet is moving: the tap doesn't count, so the lens goes back
    if (k === tab) {
      if (tabs[k].length > 1) { await popToRoot(k); return; }
      const sc = from.doc.querySelector('.scroll'); sc && sc.scrollTo({ top: 0, behavior: reduce() ? 'auto' : 'smooth' });
      return;
    }
    tabNext = k; // no lock here: the nav keeps taking taps while the lens travels (a lock would block the pages, and drop them)
    await wait(ms('--plix-motion-state-change-duration') * 0.8); // the lens leads; the page swaps under it while it travels (L1)
    const dest = tabNext; tabNext = null;
    if (dest !== tab) await switchTab(dest);
  }

  // sheets: a see-through page over the live screen; it rises on reveal and drags down to dismiss
  async function sheet(id, p = {}, opt = {}) {
    const e = take(id, p, 'sheet');
    lock();
    try {
      await e.ready;
      layers.push({ kind: 'sheet', pages: [e], onClose: opt.onClose });
      paint();
      await wait(ms('--plix-motion-state-change-duration')); // the sheet takes taps while it settles
    } finally { release(); sync(); }
    return e;
  }
  async function closeSheet(L = topLayer()) {
    if (!L || L.kind !== 'sheet') return;
    const e = L.pages[0];
    lock();
    try {
      e.doc.documentElement.classList.remove('proto-in');
      await wait(ms('--plix-motion-sheet-exit-duration') + 20);
      layers.splice(layers.indexOf(L), 1); destroy(e); paint();
      L.onClose && L.onClose();
    } finally { release(); sync(); }
  }
  // a full-screen task (onboarding, S06, T4): its own little stack above the tabs
  async function task(id, p = {}, opt = {}) {
    const e = take(id, p, 'page');
    lock();
    try {
      await e.ready;
      layers.push({ kind: 'stack', pages: [e], modal: !!opt.modal });
      if (opt.fade) await fadeIn(e); else await slide(null, e, 'in');
      paint();
      next(e);
    } finally { release(); sync(); }
    return e;
  }
  async function closeTask(opt = {}) {
    const L = topLayer(); if (!L || L.kind !== 'stack') return;
    lock();
    try {
      const e = L.pages[L.pages.length - 1];
      layers.pop();
      paint(); show(e, 150);
      if (opt.fade) await fadeOut(e); else await slide(null, e, 'out');
      L.pages.forEach(destroy); paint();
    } finally { release(); sync(); }
  }
  async function closeAll() {
    while (layers.length) {
      const L = topLayer();
      if (L.kind === 'sheet') await closeSheet(L); else { layers.pop(); L.pages.forEach(destroy); }
    }
    paint(); sync();
  }

  // ---------- back ----------
  let sysClose = null;
  function canBack() { return !!sysClose || layers.some((L) => !(L.modal && L.pages.length < 2)) || tabs[tab].length > 1 || tab !== landing(); }
  async function doBack() {
    if (busy) { queued = doBack; return; }
    if (sysClose) { sysClose(); return; }
    const top = current();
    if (top && window.PlixWire.back(top, API)) return; // a page's own overlay (a dialog, a sheet, a menu) closes first
    const L = topLayer();
    if (L) {
      if (L.kind === 'sheet') return closeSheet(L);
      if (L.pages.length > 1) return pop();
      if (!L.modal) return closeTask();
      return;
    }
    if (tabs[tab].length > 1) return pop();
    if (tab !== landing()) return switchTab(landing());
  }
  let guard = false;
  function sync() { if (!guard && canBack()) { try { history.pushState({ plix: 1 }, ''); guard = true; } catch (e) { /* no history */ } } }
  addEventListener('popstate', () => { guard = false; doBack().then(() => setTimeout(sync, 0)); });
  const back = () => { if (guard) history.back(); else doBack(); };

  // ---------- routing: a page asked to go somewhere ----------
  async function open(abs, fromWin) {
    const { id, p } = parse(abs);
    const from = findEntry(fromWin) || current();
    if (!id) return;
    return route(id, p, from);
  }
  async function route(id, p, from, opt = {}) {
    // a resource keeps its id from its page to its viewer and through its own states
    if (from && from.p && from.p.res && !p.res && ['S32', 'S33'].includes(id) && ['S32', 'S33'].includes(from.id)) p = Object.assign({}, p, { res: from.p.res });
    if (window.PlixWire.route(id, p, from, API)) return; // live overlays and special cases (wire.js)
    // a fresher's document is the first document, as Slice 1 draws it
    if (id === 'S12' && fresher()) { id = 'S12f'; p = {}; }
    const st = from ? stackOf(from) : null;
    // going to the page right under this one is going back
    const under = st && st.length > 1 && from === st[st.length - 1] ? st[st.length - 2] : null;
    if (under && from.id !== id && (under.id === id || (id === 'S12f' && under.id === 'T1'))) return back();
    if (id === 'S61' || id === 'S51') { const ok = id === 'S61' ? ['explore'] : ['explore', 'me', 'library']; if (ok.includes(tab) && !layers.length) p.tab = tab; else if (tab !== 'rank') { await closeAll(); await switchTab('rank'); } }
    if (from && id === from.id && !ROOTS[id]) return swap(from, id, p);
    if (from && (id === 'S62i' && from.id === 'S62' || id === 'S62' && from.id === 'S62i')) return swap(from, id, p);
    if (LIBTABS.has(id) && from && LIBTABS.has(from.id) && tabs.library.includes(from)) return libTabSwap(from, id, p);
    if (ROOTS[id] || LIBTABS.has(id)) {
      const k = ROOTS[id] || 'library';
      await closeAll();
      if (opt.tabTap) { if (k !== tab) await switchTab(k); else await popToRoot(k); return; }
      if (k !== tab) await switchTab(k, { toRoot: true }); else await popToRoot(k);
      const root = tabs[k][0];
      if (root.id !== id || JSON.stringify(root.p) !== JSON.stringify(p)) await swap(root, id, p, { keepScroll: false });
      return;
    }
    if (SHEETS.has(id)) return sheet(id, p);
    const k = owner(id);
    if (layers.length && !(topLayer().kind === 'stack' && !OWNER[id])) await closeAll();
    if (topLayer() && topLayer().kind === 'stack') return push(id, p, { inLayer: true });
    if (k !== tab) await switchTab(k);
    return push(id, p);
  }
  function note(what, fromWin) { return window.PlixWire.note(what, findEntry(fromWin) || current(), API); }

  // ---------- the next likely page ----------
  const NEXT = { S01: [['S01b']], S01b: [['S02']], S02: [['S03']], S03: [['S04']], S30: [['S32'], ['S31']], S31: [['S32']], S32: [['S33']], S10: [['S12', { doc: 'one' }]], S16: [['S17']], S50: [['S61'], ['S51']], S60: [['S62']], S62: [['S63']] };
  function next(e) {
    const n = NEXT[e.id]; if (!n) return;
    setTimeout(() => n.forEach(([id, p]) => {
      if (id === 'S12' && fresher()) return;
      preload(id, Object.assign({}, p || {}, id === 'S61' && e.id !== 'S50' ? { tab: tab } : {}));
    }), 600);
  }

  // ---------- system stand-ins ----------
  const I = window.PlixIcons;
  function sys(html, cls = '') {
    const w = document.createElement('div'); w.className = `sys__wrap is-pre ${cls}`; w.innerHTML = html; sysEl.appendChild(w);
    requestAnimationFrame(() => requestAnimationFrame(() => w.classList.remove('is-pre')));
    const close = () => new Promise((r) => { if (!w.isConnected) return r(); w.classList.add('is-out'); setTimeout(() => { w.remove(); if (sysClose === close) sysClose = null; themeChrome(); r(); }, ms('--plix-motion-sheet-exit-duration') + 20); });
    sysClose = close; sync(); themeChrome();
    w.querySelector('.sys__scrim')?.addEventListener('click', close);
    return { w, close };
  }
  const label = (t) => `<p class="sys__label">${I.info || ''}${t}</p>`;
  function scanner(n = 4) {
    return new Promise((resolve) => {
      const { w, close } = sys(`<div class="scan" role="dialog" aria-modal="true" aria-label="Scanner stand-in">
        <div class="scan__top">${label('Stand-in · the ML Kit scanner is system UI')}<button class="scan__x" type="button" aria-label="Close scanner" data-x>${I.close}</button></div>
        <div class="scan__view"><div class="scan__page" aria-hidden="true"></div><p class="scan__hint">The real scanner finds the page edges, captures and crops.<br>Here, one tap stands in for it.</p></div>
        <div class="scan__acts"><button class="px-btn px-btn--filled px-btn--block px-sl px-focusable" type="button" data-cap>${I.scan}Capture ${n} ${n === 1 ? 'page' : 'pages'}</button>
          <button class="px-btn px-btn--text px-btn--block px-sl px-focusable" type="button" data-x>Cancel</button></div></div>`);
      w.querySelectorAll('[data-x]').forEach((b) => b.addEventListener('click', () => { close(); resolve(false); }));
      w.querySelector('[data-cap]').addEventListener('click', async () => {
        const pg = w.querySelector('.scan__page'); pg.classList.add('is-snap'); await wait(140); pg.classList.remove('is-snap');
        sysClose = null; close(); resolve(true);
      });
    });
  }
  function filePicker() {
    const FILES = [['checking', 'MTH 101 notes.pdf', '2.1 MB · 4 pages'], ['toobig', 'Anatomy atlas full scan.pdf', '62 MB'], ['password', 'MTH 101 notes (locked).pdf', '180 KB · Password: plix101'], ['corrupt', 'lecture-3 (1).pdf', '1.4 MB · Damaged'], ['cap', 'Engineering maths complete.pdf', '28 MB · 412 pages']];
    return new Promise((resolve) => {
      const { w, close } = sys(`<div class="sys__scrim"></div><div class="sys__sheet" role="dialog" aria-modal="true" aria-label="File picker stand-in">
        ${label('Stand-in · the file picker is system UI')}
        <p class="sys__h">Choose a file</p><p class="sys__p">Downloads</p>
        <div class="sys__list">${FILES.map(([v, n, m]) => `<button class="sys__item" type="button" data-file="${v}"><span class="sys__badge" aria-hidden="true">${I.filePdf || 'P'}</span><span>${n}<small>${m}</small></span></button>`).join('')}</div></div>`);
      w.querySelectorAll('[data-file]').forEach((b) => b.addEventListener('click', () => { sysClose = null; close(); resolve(b.dataset.file); }));
      w.querySelector('.sys__scrim').addEventListener('click', () => resolve(false));
    });
  }
  function google() {
    return new Promise((resolve) => {
      const { w, close } = sys(`<div class="sys__scrim"></div><div class="sys__sheet" role="dialog" aria-modal="true" aria-label="Google account picker stand-in">
        ${label('Stand-in · Google’s account picker is system UI')}
        <p class="sys__h">Choose an account</p><p class="sys__p">to continue to Plix</p>
        <div class="sys__list"><button class="sys__item" type="button" data-pick><span class="sys__badge" aria-hidden="true">D</span><span>Demo Student<small>demo.student@example.com</small></span></button>
          <button class="sys__item" type="button" onclick="this.previousElementSibling.click()"><span class="sys__badge" aria-hidden="true">${I.plus || '+'}</span><span>Use another account<small>Stand-in: signs in as the same demo student</small></span></button></div></div>`);
      w.querySelector('[data-pick]').addEventListener('click', () => { sysClose = null; close(); resolve(true); });
      w.querySelector('.sys__scrim').addEventListener('click', () => resolve(false));
    });
  }
  function apple() {
    return new Promise((resolve) => {
      const { w, close } = sys(`<div class="sys__scrim"></div><div class="sys__sheet" role="dialog" aria-modal="true" aria-label="Apple sign-in stand-in">
        ${label('Stand-in · Apple’s sign-in sheet is system UI')}
        <p class="sys__h">Sign in to Plix</p><p class="sys__p">with your Apple Account</p>
        <div class="sys__list"><button class="sys__item" type="button" data-pick><span class="sys__badge" aria-hidden="true">D</span><span>Demo Student<small>Hide My Email</small></span></button></div></div>`);
      w.querySelector('[data-pick]').addEventListener('click', () => { sysClose = null; close(); resolve(true); });
      w.querySelector('.sys__scrim').addEventListener('click', () => resolve(false));
    });
  }
  function androidDialog(title, body, yes = 'Allow', no = 'Don’t allow') {
    return new Promise((resolve) => {
      const { w, close } = sys(`<div class="sys__scrim"></div><div class="sys__dialog" role="alertdialog" aria-modal="true" aria-label="${title}">
        ${label('Stand-in · Android system dialog')}<p class="sys__h">${title}</p>${body ? `<p class="sys__p">${body}</p>` : ''}
        <div class="sys__acts"><button class="px-btn px-btn--text px-sl px-focusable" type="button" data-no>${no}</button><button class="px-btn px-btn--text px-sl px-focusable" type="button" data-yes>${yes}</button></div></div>`);
      w.querySelector('[data-yes]').addEventListener('click', () => { sysClose = null; close(); resolve(true); });
      w.querySelector('[data-no]').addEventListener('click', () => { sysClose = null; close(); resolve(false); });
      w.querySelector('.sys__scrim').addEventListener('click', () => resolve(false));
    });
  }
  function shareSheet(what = 'Link') {
    return new Promise((resolve) => {
      const { w, close } = sys(`<div class="sys__scrim"></div><div class="sys__sheet" role="dialog" aria-modal="true" aria-label="Android share sheet stand-in">
        ${label('Stand-in · the Android share sheet is system UI')}<p class="sys__h">Share ${what.toLowerCase()}</p>
        <div class="sys__list">${[['WhatsApp', 'send'], ['Copy link', 'link'], ['Files', 'folder']].map(([t, ic]) => `<button class="sys__item" type="button" data-t="${t}"><span class="sys__badge" aria-hidden="true">${I[ic] || ''}</span><span>${t}</span></button>`).join('')}</div></div>`);
      w.querySelectorAll('[data-t]').forEach((b) => b.addEventListener('click', () => { sysClose = null; close(); toast(b.dataset.t === 'Copy link' ? 'Link copied' : `Shared to ${b.dataset.t} (stand-in)`); resolve(b.dataset.t); }));
      w.querySelector('.sys__scrim').addEventListener('click', () => resolve(null));
    });
  }
  function toast(msg) {
    // the screen's own snackbar when it has one (one message at a time, in the snackbar's place)
    const tt = tabTop();
    if (!layers.length && tt && tt.win && tt.win.P && tt.win.P.snackbar && tt.doc.querySelector('.app-main')) { tt.win.P.snackbar(msg); return; }
    const t = document.createElement('div'); t.className = 'sys__toast'; t.setAttribute('role', 'status'); t.textContent = msg; sysEl.appendChild(t);
    setTimeout(() => t.remove(), 2200);
  }

  // ---------- overlays drawn by the review host pages (slice 2), into the live screen ----------
  // runHost('S12-more', { v: 'rename' }, entry): loads the host page out of sight; its S2.host() hands its overlay to hosted(), which draws it
  // into the live page (same markup and styles as the review board). The host frame stays until the overlay closes.
  const hostBox = document.createElement('div'); hostBox.hidden = true; document.body.appendChild(hostBox);
  const jobs = new Map();
  function runHost(id, p = {}, e = current()) {
    return new Promise((resolve) => {
      const f = document.createElement('iframe');
      const q = new URLSearchParams({ proto: '1', theme: S.theme });
      if (!S.online) q.set('state', 'offline'); else if (guest()) q.set('state', 'guest');
      Object.entries(p).forEach(([k, v]) => q.set(k, v));
      f.src = new URL(R[id] + '?' + q, BASE).href;
      hostBox.appendChild(f);
      f.addEventListener('load', () => { jobs.set(f.contentWindow, { e, id, p, f, resolve }); try { f.contentWindow.__protoGo && f.contentWindow.__protoGo(); } catch (err) { /* waits for hosted() */ } }, { once: true });
      // the host's script runs before load; if it called hosted() first, it waits on this job
      f.__job = { e, id, p, f, resolve };
    });
  }
  async function hosted(hwin, cfg, kit) {
    let job = jobs.get(hwin);
    for (let i = 0; !job && i < 200; i++) { const f = [...hostBox.children].find((x) => x.contentWindow === hwin); if (f && f.__job) job = f.__job; else await wait(10); }
    if (!job) return;
    const { e } = job, win = e.win, doc = e.doc;
    try {
      kit.joinRanges(win.PlixData);
      Object.assign(win.PlixIcons, hwin.PlixIcons);
      if (!doc.__s2css) {
        doc.__s2css = new Set();
        const link = doc.createElement('link'); link.rel = 'stylesheet'; link.href = new URL('../_shared/slice-2/s2.css', hwin.location.href).href; doc.head.appendChild(link);
        await new Promise((r) => { link.onload = link.onerror = r; });
      }
      if (!doc.__s2css.has(job.id)) { doc.__s2css.add(job.id); hwin.document.querySelectorAll('head style').forEach((st) => doc.head.appendChild(st.cloneNode(true))); }
      const before = new Set(doc.querySelectorAll('.s2-layer, .s2-menu, .app-menu'));
      await cfg.ready(win, doc);
      win.PlixPages && win.PlixPages.hydrate();
      win.P.untile && await win.P.untile();
      const els = [...doc.querySelectorAll('.s2-layer, .s2-menu, .app-menu')].filter((x) => !before.has(x));
      job.resolve({ els, frame: job.f, win, doc, P: win.P, D: hwin.S2D && hwin.S2.D, v: job.p.v || '' });
    } catch (err) { console.warn('prototype: host', job.id, err); job.resolve({ els: [], frame: job.f, win, doc, P: win.P, v: job.p.v || '' }); }
  }

  // ---------- state changes ----------
  // every page is rebuilt with the new state (theme, account, network), keeping each tab's stack; open sheets close
  // reload every tab page that isn't on screen, so it shows new state (a publish) the next time it's seen
  function refreshHidden() {
    const top = tabTop();
    for (const k of TABS) tabs[k] = tabs[k].map((e) => { if (e === top) return e; const n = e.id === 'T1' ? create('S12f', {}, 'page') : create(e.id, e.p, 'page'); destroy(e); return n; });
    paint();
  }
  async function refreshAll(opt = {}) {
    flushPool();
    if (!opt.keepLayers) for (const L of layers.splice(0)) L.pages.forEach(destroy);
    applyTheme();
    const keep = {};
    for (const k of TABS) keep[k] = opt.roots ? [] : tabs[k].map((e) => [e.id === 'T1' ? 'S12f' : e.id, e.id === 'T1' ? {} : Object.fromEntries(Object.entries(e.p).filter(([x]) => x !== 'added'))]);
    const inLayers = new Set(layers.flatMap((L) => L.pages));
    const old = [...all].filter((e) => !inLayers.has(e));
    for (const k of TABS) tabs[k] = keep[k].map(([id, p]) => create(id, p, 'page'));
    if (opt.tab) tab = opt.tab;
    if (!tabs[tab].length) tabs[tab].push(create(ROOTS_OF[tab], {}, 'page'));
    await tabTop().ready;
    old.forEach(destroy);
    TABS.forEach((k) => { if (!tabs[k].length) tabs[k].push(create(ROOTS_OF[k], {}, 'page')); });
    paint(); sync();
  }
  function applyTheme() { document.documentElement.dataset.theme = S.theme; themeChrome(); }
  function set(patch) { Object.assign(S, patch); save(); }

  // ---------- boot ----------
  async function boot() {
    applyTheme();
    for (const e of [...all]) destroy(e);
    TABS.forEach((k) => { tabs[k] = []; }); layers.length = 0; pool.clear();
    if (S.stage === 'new') {
      tab = 'explore';
      tabs.explore.push(create('S30', {}, 'page'));
      const splash = create('S01', {}, 'page');
      preload('S01b'); // ready under the splash, so the hand-off at 0.78 s isn't held up by the intro loading
      await splash.ready;
      layers.push({ kind: 'stack', pages: [splash], modal: true });
      paint();
      TABS.forEach((k) => { if (!tabs[k].length) tabs[k].push(create(ROOTS_OF[k], {}, 'page', true)); });
      idleLoad();
      return;
    }
    tab = landing();
    TABS.forEach((k) => tabs[k].push(create(ROOTS_OF[k], {}, 'page', k !== tab)));
    await tabTop().ready;
    paint(); sync(); next(tabTop()); idleLoad();
  }

  // ---------- the prototype's own settings ----------
  const dbg = $('[data-dbg]');
  const SEGS = { theme: [['light', 'Light'], ['dark', 'Dark']], account: [['guest', 'Guest'], ['member', 'Member']], net: [['online', 'Online'], ['offline', 'Offline']] };
  const segVal = { theme: () => S.theme, account: () => (S.signedIn ? 'member' : 'guest'), net: () => (S.online ? 'online' : 'offline') };
  function drawDbg() {
    Object.entries(SEGS).forEach(([k, opts]) => {
      $(`[data-dbg-seg="${k}"]`).innerHTML = opts.map(([v, l]) => `<button type="button" class="px-seg__opt px-sl px-focusable" role="radio" aria-checked="${segVal[k]() === v}" data-v="${v}">${I.tick}<span>${l}</span></button>`).join('');
    });
  }
  function where() {
    const e = current(), el = $('[data-dbg-where]'); if (!el) return;
    el.textContent = `On screen: ${e ? e.id.replace('S12f', 'S12').replace('S62i', 'S62-icon').replace('PERM', 'SYS-perm') : '—'} · ${S.persona === 'fresher' ? 'first-run student' : 'a week later'}${S.tag ? ` · ${S.tag.h}` : ''}`;
  }
  const openDbg = () => { drawDbg(); where(); dbg.hidden = false; dbg.querySelector('.px-seg__opt[aria-checked="true"]')?.focus(); };
  const closeDbg = () => { dbg.hidden = true; };
  document.querySelectorAll('[data-dbg-open]').forEach((b) => b.addEventListener('click', openDbg));
  dbg.querySelector('[data-dbg-close]').addEventListener('click', closeDbg);
  addEventListener('keydown', (e) => { if (e.key === 'Escape' && !dbg.hidden) closeDbg(); });
  dbg.addEventListener('click', async (e) => {
    const opt = e.target.closest('.px-seg__opt');
    if (opt) {
      const k = opt.parentElement.dataset.dbgSeg, v = opt.dataset.v;
      if (k === 'theme') set({ theme: v });
      if (k === 'account') set({ signedIn: v === 'member', tag: v === 'member' ? S.tag : S.tag });
      if (k === 'net') set({ online: v === 'online' });
      drawDbg(); closeDbg();
      if (S.stage !== 'new') await refreshAll(); else { applyTheme(); boot(); }
      return;
    }
    const act = e.target.closest('[data-dbg-act]')?.dataset.dbgAct;
    if (!act) return;
    closeDbg();
    if (act === 'reset') { S = Object.assign(FIRST(), { theme: S.theme }); save(); boot(); }
    if (act === 'returning') { S = RETURNING(); save(); boot(); }
    if (act === 'moment-t3' || act === 'moment-t4') {
      if (S.stage === 'new') { S = RETURNING(); save(); await boot(); }
      if (!S.signedIn) { set({ signedIn: true }); await refreshAll(); }
      if (act === 'moment-t3') { await closeAll(); await switchTab('me', { toRoot: true }); await swap(tabs.me[0], 'T3', {}, { fade: true }); }
      else await task('T4', {}, { fade: true });
    }
  });

  // ---------- fit the device to a short desktop window ----------
  function fit() {
    const st = $('.stage'), h = innerHeight, w = innerWidth;
    const s = Math.min(1, (h - 64) / 844, (w - 32) / 390);
    st.style.setProperty('--scale', s.toFixed(3));
  }
  addEventListener('resize', fit); fit();

  const API = { get S() { return S; }, set, runHost, hosted, R, SHEETS, OWNER, ROOTS_OF, all, create, take, show, hide, destroy, zOf, holdNav, slide, fadeIn, fadeOut, themeChrome, lock, release, sync, get busy() { return busy; }, save, url, parse, route, open, note, back, doBack, push, pop, popToRoot, swap, switchTab, tapTab, sheet, closeSheet, task, closeTask, closeAll,
    refreshAll, refreshHidden, boot, preload, idleLoad, current, topLayer, tabTop, layers, tabs, get tab() { return tab; }, findEntry, stackOf, fresher, guest, landing, scanner, filePicker, google, apple, androidDialog, shareSheet, toast,
    wait, raf2, ms, tok, reduce, paint, FIRST, RETURNING, S2field: (o) => window.S2.field(o) };
  window.PlixProto = { open, note, back: () => back(), api: API };
  window.addEventListener('DOMContentLoaded', () => {});
  setTimeout(boot, 0);
})();

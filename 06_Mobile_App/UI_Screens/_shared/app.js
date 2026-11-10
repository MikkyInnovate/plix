/* Plix Phase 06 · shared screen shell for the anchor-screen directions.
   URL params (all optional): theme=light|dark · state=populated|empty|guest · data=demo|worst|one · doc=<id> · added=<n>
   Each direction file calls P.mount({ screen, dir, render, after }). Everything visual comes from the design system
   (tokens.css + components.css) and _shared/app.css. Copy comes from voice-and-tone §4; new strings are listed in HANDOFF.md. */
(function () {
  'use strict';
  const I = window.PlixIcons, PD = window.PlixData, PG = window.PlixPages;
  const q = new URLSearchParams(location.search);
  const params = { theme: q.get('theme') === 'dark' ? 'dark' : 'light', state: q.get('state') || 'populated', data: q.get('data') || 'demo', doc: q.get('doc'), added: Number(q.get('added') || 0) };
  document.documentElement.dataset.theme = params.theme;
  const data = PD.sets[params.data] || PD.sets.demo;
  // states: populated · empty · guest · loading (skeleton) · offline · error. Only "guest" is signed out.
  const guest = params.state === 'guest';
  const offline = params.state === 'offline', loading = params.state === 'loading', failed = params.state === 'error';
  if ('scrollRestoration' in history) history.scrollRestoration = 'manual';
  // Prototype hook (Phase 06 Step 3, 06_Mobile_App/Prototypes/): a page opened by the prototype carries ?proto=1 and hands every navigation
  // to the prototype shell (window.top.PlixProto) instead of loading a new page. Boards and direct links never set it: nothing changes there.
  const proto = q.has('proto');
  const PX = () => { if (!proto) return null; try { return window.top.PlixProto || null; } catch (e) { return null; } };
  const nav = (url) => { const px = PX(); if (px) px.open(new URL(url, location.href).href, window); else location.href = url; };
  const back = () => { const px = PX(); if (px) px.back(window); else history.back(); };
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

  // nav bar + Scan come from nav.js (one component). The Library badge, and the Shared count on the Library tabs, clear only when Shared with me
  // itself is empty or loading: an empty folder, tab or search says nothing about what's been shared (merge pass 2026-11-06, Slice 2 #7).
  const sharedEmpty = () => /\/S16-/.test(location.pathname) && ['empty', 'loading'].includes(params.state);
  // a first-launch Library (S10 empty, and its loading state) has received nothing yet: no Library badge, no Shared count (PM 2026-11-06)
  const firstLaunch = () => /\/S10-library\//.test(location.pathname) && ['empty', 'loading'].includes(params.state);
  const noInbox = () => sharedEmpty() || firstLaunch();
  let NAV = {}; // per-screen nav options from mount(): { me, meDot }
  // first launch (S10 empty): a brand-new user is a guest with no Tag yet, so Me shows the guest glyph (PM 2026-11-06). Loading keeps the Tag.
  const navCtx = () => ({ guest: guest || (firstLaunch() && params.state === 'empty'), icon, num, badge, me: NAV.me || PD.people.me, meDot: !!NAV.meDot, libraryBadge: !guest && !noInbox() ? data.libraryBadge : 0 });
  const fab = (label, ic, aria) => window.PlixNav.fab(label, ic, aria, navCtx());

  // ---------- navigation between direction screens ----------
  const FILES = { a: 'a-pile.html', b: 'b-term.html', c: 'c-index.html' };
  // every screen folder P.go() can reach (Slice 0, then Slice 2's Library and Explore screens, then Slice 3's single-file screens)
  const FOLDERS = { S10: 'S10-library', S12: 'S12-document', S30: 'S30-explore',
    'S10-folder': 'S10-folder-new-folder', S11: 'S11-folder', 'S11-dialogs': 'S11-dialogs-folder', 'S12-add': 'S12-add-pages', 'S12-more': 'S12-more-menu', 'S12-move': 'S12-move-pages',
    S13: 'S13-edit-pages', S14: 'S14-saved', S15: 'S15-downloads', S16: 'S16-shared-with-me', S17: 'S17-requests', S31: 'S31-results', S32: 'S32-resource', 'S32-share': 'S32-share-menu',
    S33: 'S33-viewer', S34: 'S34-report-sheet', S42: 'S42-send-sheet', S43: 'S43-sent',
    S50: 'S50-top-contributors/index.html', S51: 'S51-how-points-work/index.html', S60: 'S60-me/index.html', S61: 'S61-public-profile/index.html',
    S62: 'S62-settings/index.html', S63: 'S63-delete-account/index.html',
    // Slice 4 (merge pass 2): admin, reached from the Review row on Me, and the ways in
    A00: 'A00-review/index.html', A01: 'A01-review-queue/index.html', A02: 'A02-reports-takedowns/index.html', A03: 'A03-points-audit/index.html', A04: 'A04-catalogue/index.html',
    'E-push': 'E-push-notifications/index.html', 'E-scan': 'E-scan-shortcut/index.html', 'E-sharein': 'E-sharein-import/index.html' };
  const TAB_SCREEN = { library: 'S10', explore: 'S30', rank: 'S50', me: 'S60' };
  const EXPLORE_SCREENS = ['S30', 'S31', 'S32', 'S33', 'S34']; // Explore's pushed screens keep Explore lit
  let DIR = 'a';
  function go(screen, extra = {}) {
    const p = new URLSearchParams(location.search);
    ['doc', 'added'].concat(proto ? ['v', 'tab', 'picks'] : []).forEach((k) => p.delete(k)); // the prototype passes only what the next screen needs
    Object.entries(extra).forEach(([k, v]) => p.set(k, v));
    const f = FOLDERS[screen];
    nav(`../${f.includes('/') ? f : `${f}/${['S10', 'S12', 'S30'].includes(screen) ? FILES[DIR] : FILES.a}`}?${p}`);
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
  const note = (what) => { const px = PX(); if (px && px.note(what, window)) return; snackbar(`${what} isn't in this slice yet`); };

  // menu items: '-' is a separator; { radio, checked } a choice of one; { disabled, sub } an item that can't run now, with the reason under it
  // (only the label and icon dim; the reason stays ink-muted at full opacity, ≥ 4.5:1. Merge pass, Slice 2 #6 and #10)
  const menuItems = (items) => items.map((it, i) => it === '-' ? '<div class="px-menu__sep" role="separator"></div>' :
    it.radio ? `<button class="px-menu__item px-sl px-focusable" role="menuitemradio" aria-checked="${!!it.checked}" data-i="${i}">${esc(it.label)}${it.checked ? icon('tick') : ''}</button>`
      : `<button class="px-menu__item px-sl px-focusable ${it.danger ? 'px-menu__item--danger' : ''}" role="menuitem" data-i="${i}"${it.disabled ? ' aria-disabled="true"' : ''}>${icon(it.icon)}${it.sub
        ? `<span class="app-menu__text"><span>${esc(it.label)}</span><span class="app-menu__sub">${esc(it.sub)}</span></span>` : esc(it.label)}</button>`).join('');
  let openMenu = null;
  function menu(anchor, items, cls = '') {
    closeMenu();
    const root = document.querySelector('.app-main');
    const el = document.createElement('div');
    el.className = `px-menu is-entering app-menu ${cls}`;
    el.setAttribute('role', 'menu');
    el.innerHTML = menuItems(items);
    root.appendChild(el);
    el.querySelectorAll('[data-i]').forEach((b) => b.addEventListener('click', (e) => { e.stopPropagation(); if (b.getAttribute('aria-disabled') === 'true') return; closeMenu(); items[b.dataset.i].run?.(); }));
    openMenu = { el, anchor };
    anchor?.setAttribute('aria-expanded', 'true');
    el.querySelector('button')?.focus({ preventScroll: true });
  }
  function closeMenu() { if (!openMenu) return; openMenu.anchor?.setAttribute('aria-expanded', 'false'); openMenu.el.remove(); openMenu = null; }
  document.addEventListener('click', (e) => { if (openMenu && !openMenu.el.contains(e.target) && !openMenu.anchor?.contains(e.target)) closeMenu(); });
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') { if (openMenu) { const a = openMenu.anchor; closeMenu(); a?.focus(); } else closeSnack(); } });

  // ---------- scroll: Scan button shrinks on scroll down, grows on scroll up; app bar gets its line ----------
  // the line appears as soon as content scrolls under the bar; the small title only once the large title has gone (never two titles at once)
  // bottom edge of whatever header is stuck at the top right now (app bar, plus the tabs once they stick)
  function headerBottom() {
    const mt = document.querySelector('.app-main').getBoundingClientRect().top;
    return Math.max(mt, ...[...document.querySelectorAll('.scroll .app-bar, .scroll .app-tabs, .scroll .top')].map((e) => {
      const r = e.getBoundingClientRect(); return Math.abs(r.top - (mt + (parseFloat(getComputedStyle(e).top) || 0))) < 1.5 ? r.bottom : mt; }));
  }
  function setBars(y) {
    const lt = document.querySelector('.app-largetitle, .hero__title, .head__title');
    let gone = y > 2;
    // a tab root's large title sits on the app bar's own line and is drawn over it (app.css, n007), so it's gone once it leaves the top of the
    // scroll area, not once it passes under the bar; any other title (S12 hero, S61 head) scrolls under the stuck header as before
    const over = lt && lt.matches('.app-bar + .app-largetitle');
    if (lt) { const rg = document.createRange(); rg.selectNodeContents(lt); const rs = [...rg.getClientRects()]; gone = (rs.length ? rs[rs.length - 1].bottom : lt.getBoundingClientRect().bottom) <= (over ? document.querySelector('.app-main').getBoundingClientRect().top : headerBottom()) + 1; }
    document.querySelectorAll('.px-appbar, .px-appbar-large').forEach((b) => { b.classList.toggle('is-scrolled', y > 2); b.classList.toggle('is-titled', gone); });
  }
  function wireScroll(sc) {
    let last = sc.scrollTop;
    sc.addEventListener('scroll', () => {
      const y = sc.scrollTop, f = document.querySelector('[data-fab]');
      setBars(y);
      if (f && Math.abs(y - last) > 6) { f.classList.toggle('is-collapsed', y > last && y > 24); last = y; }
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

  // ---------- review-board framing (?fit=minH-maxH) ----------
  // A static review frame must never show readable text under Scan, under the nav, or cut by an edge. The board asks each screen for
  // the tallest frame height in [minH, maxH] (and, if none works at rest, the smallest scroll offset) where every text line is either
  // fully visible and clear of the floating controls, or fully hidden. It reads the real Scan and nav boxes, so a new nav design drops in.
  // Result: window.__plixFit = { h, s } and a postMessage to the board.
  async function fitFrame(sc, range, mode) {
    const [minH, maxH] = range.split('-').map(Number);
    await document.fonts.ready;
    await window.P.artReady;
    await new Promise((r) => setTimeout(r, 150));
    const Hc = innerHeight;
    const main = document.querySelector('.app-main');
    const floating = [document.querySelector('[data-fab]'), document.querySelector('.app-bottom')].filter(Boolean).map((el) => {
      const r = el.getBoundingClientRect(); return { l: r.left, r: r.right, t: r.top - Hc, b: r.bottom - Hc };
    });
    const mainOff = main.getBoundingClientRect().bottom - Hc;
    const textLines = () => {
      const out = [], w = document.createTreeWalker(sc, NodeFilter.SHOW_TEXT);
      for (let n = w.nextNode(); n; n = w.nextNode()) {
        if (!n.nodeValue.trim()) continue;
        const el = n.parentElement;
        if (el.closest('.paper, .vh, [hidden], .pile') || getComputedStyle(el).opacity === '0') continue;
        const rg = document.createRange(); rg.selectNodeContents(n);
        // lines a clamp or an ellipsis hides are not on screen (from Slice 1)
        const clip = getComputedStyle(el).overflow !== 'visible' ? el.getBoundingClientRect() : null;
        for (const r of rg.getClientRects()) if (r.width && r.height && !(clip && (r.top >= clip.bottom - 1 || r.left >= clip.right - 1))) out.push(r);
      }
      // controls count too: a field, chip, Tag, button or card must be whole or hidden, never half under a bar or under Scan
      sc.querySelectorAll('.px-search, .px-chip, .px-tag, .px-btn, .px-prompt, .px-banner, .px-sync, .px-status').forEach((el) => {
        if (el.closest('[hidden]')) return; const r = el.getBoundingClientRect(); if (r.width && r.height) out.push(r); });
      return out;
    };
    const stickyBottom = headerBottom;
    const hit = (r, H) => {
      const vb = H + mainOff;
      if (r.top >= vb) return false; // fully below the fold: not shown
      if (r.bottom > vb) return true; // cut by the nav edge
      return floating.some((o) => r.right > o.l && r.left < o.r && r.bottom > H + o.t && r.top < H + o.b);
    };
    let best = null;
    // at rest: try the top first, then scroll down a little. At the end of the list: start at the bottom and back up until nothing is cut.
    const maxS = sc.scrollHeight - sc.clientHeight;
    const tries = q.get('scroll') === 'end' ? Array.from({ length: 80 }, (_, i) => maxS - i * 4).filter((v) => v >= 0) : Array.from({ length: 31 }, (_, i) => i * 8);
    for (const s of tries) {
      if (best) break;
      sc.scrollTop = s;
      setBars(s);
      const lines = textLines(), top = stickyBottom();
      if (sc.scrollTop && lines.some((r) => r.top < top && r.bottom > top + 1)) continue; // a line or control cut under the app bar (even one whose top has scrolled past main)
      for (let H = maxH; H >= minH; H -= 2) if (!lines.some((r) => hit(r, H))) { best = { h: H, s }; break; }
    }
    // last resort before a clash: the floating bar needs an 84 dp clear band, so a screen whose content has no such gap in range may go
    // up to 24 dp shorter than minH at rest (S30 guest at 360 dp lands at 632). Still a real small-phone height.
    if (!best) { sc.scrollTop = 0; setBars(0); const lines = textLines(); for (let H = minH - 2; H >= minH - 24; H -= 2) if (!lines.some((r) => hit(r, H))) { best = { h: H, s: 0 }; break; } }
    if (!best) { best = { h: maxH, s: 0, clash: true }; sc.scrollTop = 0; }
    window.__plixFit = best; window.__plixFitCore = best;
    // the rules every slice asked for, folded in from the slices (merge pass 2026-11-06):
    if (mode === 'whole') return refineWhole(range); // rows, tiles and art whole too; may scroll (Slice 3 screens)
    if (q.get('scroll') === 'end') { post(best); if (best.clash) await padEnd(); return; } // end of the list (Slice 2)
    if (best.clash || best.s > 0 || document.querySelector('.app-snack')) return trimFit(range, true); // at rest: never scroll, trim whole items (Slice 2)
    post(best);
  }
  const post = (f) => { window.__plixFit = f; parent.postMessage({ plixFit: f, id: q.get('fid') }, '*'); };

  // ---------- at rest: trim, never scroll (from Slice 2's refit) ----------
  // A frame shows its state, and the state lives at the top (banners, the storage meter, filters, the hero), so an at-rest frame never scrolls.
  // When the core fit clashes or would scroll, the frame stays at the top and hides whole list items that would sit under or below the bar
  // (visibility only: the layout doesn't move). A snackbar counts as a floating band too. Of every height in range it keeps the one with the least
  // blank above the bar (ties: the taller). An item's [data-s2-tail] line (S16's Save) may hide on its own. A review host (S2.host) calls this again,
  // forced, after it draws its overlay into the screen.
  const UNITS = '.px-page, .px-session, .s2-row, .sh, .reqrow, .px-request, .facts > div, .preview, .acts, .pile-item, .px-shelf, .s2-count, .app-chipwrap, .store, .px-prompt, .px-empty, .intro, .hint';
  async function trimFit(range, force) {
    for (let i = 0; i < 100 && !window.__plixFit; i++) await new Promise((r) => setTimeout(r, 50));
    const fit = window.__plixFitCore || window.__plixFit;
    if (!fit || !(force || fit.clash || fit.s > 0 || document.querySelector('.app-snack'))) return;
    const [minH, maxH] = range.split('-').map(Number);
    const d = document, sc = d.querySelector('.scroll'), main = d.querySelector('.app-main');
    sc.scrollTop = 0; sc.dispatchEvent(new Event('scroll'));
    await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)));
    const Hc = innerHeight, mainOff = main.getBoundingClientRect().bottom - Hc;
    const floating = [d.querySelector('[data-fab]'), d.querySelector('.app-bottom'), d.querySelector('.app-snack')].filter(Boolean).map((el) => { const r = el.getBoundingClientRect(); return { l: r.left, r: r.right, t: r.top - Hc }; });
    const bandTop = (H) => H + Math.min(mainOff, ...floating.map((o) => o.t));
    const units = [...sc.querySelectorAll(UNITS)].filter((u) => !u.closest('[hidden]') && !u.parentElement.closest(UNITS));
    const lines = () => {
      const out = [], tw = d.createTreeWalker(sc, NodeFilter.SHOW_TEXT);
      for (let n = tw.nextNode(); n; n = tw.nextNode()) {
        if (!n.nodeValue.trim()) continue; const el = n.parentElement;
        if (el.closest('.paper, .vh, [hidden], .pile') || getComputedStyle(el).visibility === 'hidden' || getComputedStyle(el).opacity === '0') continue;
        const rg = d.createRange(); rg.selectNodeContents(n); for (const r of rg.getClientRects()) if (r.width && r.height) out.push(r);
      }
      sc.querySelectorAll('.px-search, .px-chip, .px-tag, .px-btn, .px-prompt, .px-banner, .px-sync, .px-status').forEach((el) => {
        if (el.closest('[hidden]') || getComputedStyle(el).visibility === 'hidden') return; const r = el.getBoundingClientRect(); if (r.width && r.height) out.push(r); });
      return out;
    };
    // where an item's ink ends (its padding may sit under the bar; nothing in it can)
    const inkBottom = (u) => { const kids = [...u.children].filter((k) => k.getBoundingClientRect().height && !k.hasAttribute('data-s2-tail')); return kids.length ? Math.max(...kids.map((k) => k.getBoundingClientRect().bottom)) : u.getBoundingClientRect().bottom; };
    const trim = (H) => {
      units.forEach((u) => { u.style.visibility = ''; });
      const top = bandTop(H);
      // an item that reaches into the bar's band goes, and so does everything after it in reading order
      let cut = false;
      units.forEach((u) => { if (cut || inkBottom(u) > top) { cut = true; u.style.visibility = 'hidden'; } });
      sc.querySelectorAll('[data-s2-tail]').forEach((t) => { t.style.visibility = t.getBoundingClientRect().bottom > top ? 'hidden' : ''; });
      const ls = lines();
      if (ls.some((r) => r.top < H + mainOff && r.bottom > top)) return null;
      const shown = units.filter((u) => u.style.visibility !== 'hidden').map(inkBottom);
      const tails = [...sc.querySelectorAll('[data-s2-tail]')].filter((t) => t.style.visibility === 'hidden' && t.parentElement.style.visibility !== 'hidden').length;
      return top - Math.max(0, ...shown, ...ls.filter((r) => r.bottom <= top).map((r) => r.bottom)) + tails * 48; // a hidden tail costs a row
    };
    let best = null;
    for (let H = maxH; H >= minH; H -= 2) { const gap = trim(H); if (gap !== null && (!best || gap < best.gap - 1)) best = { H, gap }; }
    units.forEach((u) => { u.style.visibility = ''; }); sc.querySelectorAll('[data-s2-tail]').forEach((t) => { t.style.visibility = ''; });
    if (best) { trim(best.H); post({ h: best.H, s: 0, trimmed: true }); } else post(fit);
  }

  // ---------- end of the list: grow the end pad until the header edge lands between two items (from Slice 2's refitEnd) ----------
  async function padEnd() {
    const fit = window.__plixFit;
    const sc = document.querySelector('.scroll'), pad = sc.querySelector('.app-pad'); if (!pad) return;
    const base = pad.getBoundingClientRect().height;
    const header = () => Math.max(...[...sc.querySelectorAll('.app-bar, .app-tabs')].map((e) => e.getBoundingClientRect().bottom));
    const cutLines = () => { const hb = header(); const w = document.createTreeWalker(sc, NodeFilter.SHOW_TEXT);
      for (let n = w.nextNode(); n; n = w.nextNode()) { if (!n.nodeValue.trim() || n.parentElement.closest('.paper, .vh, .pile, .app-bar, .app-tabs')) continue;
        const rg = document.createRange(); rg.selectNodeContents(n); for (const r of rg.getClientRects()) if (r.height && r.top < hb && r.bottom > hb + 1) return true; }
      return [...sc.querySelectorAll('.px-btn, .px-tag, .px-chip')].some((el) => { if (el.closest('.app-bar, .app-tabs')) return false; const r = el.getBoundingClientRect(); return r.height && r.top < hb && r.bottom > hb + 1; }); };
    for (let k = 0; k <= 400; k += 4) {
      pad.style.height = `${base + k}px`; sc.scrollTop = sc.scrollHeight; sc.dispatchEvent(new Event('scroll'));
      await new Promise((r) => requestAnimationFrame(r));
      if (!cutLines()) { post({ h: fit.h, s: sc.scrollTop, padded: k }); return; }
    }
    pad.style.height = '';
  }

  // ---------- whole-item framing (from Slice 3's refineFit; P.mount({ fit: 'whole' })) ----------
  // Keeps every row, avatar, thumbnail, icon tile, step and stat whole or hidden at the top bar and at the dock or nav edge, and a section heading
  // with its first row. ?scroll=end frames sit at the true end; ?s3focus=<css> frames scroll just far enough to show that element whole.
  const WHOLE = '.px-rank, .px-row, .px-set, .s3-pod, .px-avatar, .s3-thumb, .s3-step, .px-icontile, .px-field, .px-check, .px-stat, .px-empty > img, .px-empty > .app-slot, .app-art, .px-seg, .px-prompt, .px-banner, .px-btn, .px-tag, .px-status, .px-progress, .s3-skel-rank, .s3-skel-row, .s3-skel-pod, .s3-more';
  async function refineWhole(range) {
    const core = window.__plixFit;
    const [minH, maxH] = range.split('-').map(Number);
    const sc = document.querySelector('.scroll'), main = document.querySelector('.app-main');
    const fire = (y) => { sc.scrollTop = y; sc.dispatchEvent(new Event('scroll')); };
    fire(0); await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)));
    const scR = sc.getBoundingClientRect(), vh0 = innerHeight, ch0 = sc.clientHeight;
    const bar = sc.querySelector(':scope > .app-bar');
    const hb = bar ? bar.getBoundingClientRect().bottom - scR.top : 0;
    const ab = document.querySelector('.app-bottom'), mr = main.getBoundingClientRect();
    let under = ab && !document.querySelector('.app-dock') ? Math.max(0, mr.bottom - ab.getBoundingClientRect().top) : 0; // a gesture band over main (no dock)
    const snack = document.querySelector('.app-snack'); // a snackbar on show: the frame's content ends above it
    if (snack) under = Math.max(under, mr.bottom - snack.getBoundingClientRect().top + 8);
    const boxes = [];
    const add = (r) => { if (r.width && r.height) boxes.push([r.top - scR.top, r.bottom - scR.top]); };
    const w = document.createTreeWalker(sc, NodeFilter.SHOW_TEXT);
    for (let n = w.nextNode(); n; n = w.nextNode()) {
      if (!n.nodeValue.trim()) continue; const el = n.parentElement;
      if (el.closest('.app-bar, .paper, .vh, [hidden], .pile') || getComputedStyle(el).opacity === '0') continue;
      const rg = document.createRange(); rg.selectNodeContents(n); [...rg.getClientRects()].forEach(add);
    }
    sc.querySelectorAll(WHOLE).forEach((el) => { if (!el.closest('.app-bar, [hidden]')) { add(el.getBoundingClientRect()); boxes[boxes.length - 1] && (boxes[boxes.length - 1].el = el); } });
    sc.querySelectorAll('.s3-sec, .s3-sub').forEach((h) => {
      const n = h.nextElementSibling; if (!n || h.closest('[hidden]')) return;
      const first = n.matches('ul, ol, div, fieldset, section') ? (n.querySelector('.px-set, .px-row, .px-rank, .px-check, .px-icontile, .px-progress, .px-banner, .s3-skel-row, .px-empty') || n) : n;
      const a = h.getBoundingClientRect(), z = first.getBoundingClientRect();
      if (z.bottom - a.top < 200) add({ top: a.top, bottom: z.bottom, width: 1, height: z.bottom - a.top });
    });
    const focusEl = q.get('s3focus') ? sc.querySelector(q.get('s3focus')) : null;
    const fr = focusEl ? focusEl.getBoundingClientRect() : null, fb = fr ? [fr.top - scR.top, fr.bottom - scR.top] : null;
    const clientH = (H) => ch0 - (vh0 - H) - under;
    const ok = (H, s) => {
      const top = s + hb, bot = s + clientH(H);
      if (fb && (fb[0] < top - 0.5 || fb[1] > bot + 0.5)) return false;
      return boxes.every(([y0, y1]) => y1 <= top + 0.5 || y0 >= bot - 0.5 || (y0 >= top - 0.5 && y1 <= bot + 0.5));
    };
    const maxS = (H) => Math.max(0, sc.scrollHeight - clientH(H) - under);
    let best = null;
    if (q.get('scroll') === 'end') { for (let H = maxH; H >= minH && !best; H -= 1) if (ok(H, maxS(H))) best = { h: H, s: maxS(H) }; }
    else for (let s = 0; s <= 900 && !best; s += 1) for (let H = maxH; H >= minH; H -= 1) { if (s > maxS(H)) continue; if (ok(H, s)) { best = { h: H, s }; break; } }
    if (!best) best = core ? Object.assign({ s3: 'core' }, core) : { h: maxH, s: 0, clash: true };
    window.__s3Fit = best;
    const apply = () => fire(best.s);
    apply(); addEventListener('resize', apply);
    post(best);
  }

  // ---------- -slot art: the live Tag sticker on a 05b -slot picture (one rule for every slice, PM 2026-11-06) ----------
  // Numbers from 05b_Illustration/svg/slots.json. w = master width (viewBox units), c = slot centre in % of the art, th = Tag height as % of the
  // width, max = widest chip the slot holds (viewBox units), card = a share card (a short handle steps up to 45 % of the card width, never past max).
  // Long handles: the sticker shrinks to 0.85x of its slot size at most, then the handle truncates with an ellipsis. The chip's TalkBack label
  // always carries the full handle (P.tag's aria-label).
  const SLOTS = {
    's41-live-slot': { w: 312, c: [62.82, 72.73], th: 17.31, max: 200 },
    's17-request-slot': { w: 312, c: [48.08, 48.8], th: 15.38, max: 268 },
    't3-helped-slot': { w: 312, c: [50, 60.71], th: 24.36, max: 280 },
    't3-card-story-slot': { w: 1080, c: [50, 63.3], th: 20.03, max: 888, card: true },
    't3-card-feed-slot': { w: 1080, c: [50, 69.56], th: 21.11, max: 936, card: true },
    't4-card-story-slot': { w: 1080, c: [48.42, 56.48], th: 18.45, max: 853.8, card: true },
    't4-card-feed-slot': { w: 1080, c: [48.41, 59.5], th: 18.54, max: 901.7, card: true },
    's60-empty-publications-slot': { w: 312, c: [63.46, 72.73], th: 16.03, max: 196 },
    's61-empty-slot': { w: 312, c: [33.33, 50.91], th: 10.9, max: 176 },
    't4-rank-hero': { w: 312, c: [48.08, 44.67], th: 22.44, max: 280 } // #98: slot at 150,134 of 312 x 300, 70 tall
  };
  const SLOT_MIN = 0.85;
  const slotArt = (id, t, cls = '') => { const sl = SLOTS[id];
    return `<span class="app-slot ${cls}" data-slot="${id}">${window.P.art(id)}<span class="px-tag-sticker app-slot__tag" style="left:${sl.c[0]}%;top:${sl.c[1]}%">${tag(t)}</span></span>`; };
  function sizeSlot(el) {
    const sl = SLOTS[el.dataset.slot], st = el.querySelector('.app-slot__tag'), chip = st && st.querySelector('.px-tag'), W = el.clientWidth;
    if (!sl || !chip || !W) return;
    st.style.setProperty('--s', 1); chip.style.maxWidth = '';
    const w1 = chip.offsetWidth || 1, h1 = chip.offsetHeight || 28, maxW = W * sl.max / sl.w;
    let s = W * sl.th / 100 / h1;
    if (sl.card) s = Math.max(s, Math.min(0.45 * W / w1, maxW / w1));
    if (w1 * s > maxW) {
      const fit = Math.max(maxW / w1, SLOT_MIN * s);
      if (w1 * fit > maxW) chip.style.maxWidth = `${(maxW / fit).toFixed(1)}px`; // still too wide at 0.85x: the handle truncates
      s = fit;
    }
    st.style.setProperty('--s', s.toFixed(3));
  }
  const slotObs = window.ResizeObserver ? new ResizeObserver((es) => es.forEach((e) => sizeSlot(e.target))) : null;
  function sizeSlots(root = document) {
    root.querySelectorAll('.app-slot').forEach((el) => { sizeSlot(el); if (slotObs && !el.__slotObs) { el.__slotObs = 1; slotObs.observe(el); } });
  }

  // ---------- system UI (from Slice 4, merge pass 2): what Android draws, labelled as such, with only what Plix supplies inside ----------
  const sysLabel = (title, body) => `<p class="app-sys__label">${icon('info')}<span><b>${esc(title)}</b> ${esc(body)}</span></p>`;
  // n: { t: title, b: body, when, large: tag | img src, kids: [n] }
  const notif = (n, o = {}) => {
    const large = n.large ? (typeof n.large === 'string' ? `<span class="app-notif__large"><img src="${n.large}" alt=""></span>` : `<span class="app-notif__large">${avatar(n.large, 40)}</span>`) : '';
    const tt = (t) => esc(t).replace('🎉', '<span aria-hidden="true">🎉</span>').replace(/\u2068([^\u2069]*)\u2069/g, '<bdi>$1</bdi>'); // an isolated handle never sets the line's direction
    const title = tt(n.t);
    const kids = n.kids ? `<div class="app-notif__kids">${n.kids.map((k) => `<div class="app-notif__kid"><span class="app-notif__txt"><p class="app-notif__t" dir="auto">${tt(k.t)}</p><p class="app-notif__b" dir="auto">${esc(k.b)}</p></span>${k.large ? (typeof k.large === 'string' ? `<span class="app-notif__large"><img src="${k.large}" alt=""></span>` : `<span class="app-notif__large">${avatar(k.large, 40)}</span>`) : ''}</div>`).join('')}</div>` : '';
    return `<div class="app-notif ${o.solo ? 'is-solo' : ''} ${o.expanded ? 'is-expanded' : ''} ${o.pressed ? 'is-pressed' : ''}" role="img" aria-label="${esc(`Plix notification: ${n.kids ? n.kids.map((k) => `${k.t}. ${k.b}`).join(' ') : `${n.t}. ${n.b}`}`.replace(' 🎉', ''))}">
      <div class="app-notif__head" aria-hidden="true"><span class="app-notif__ic"></span><span class="app-notif__app">Plix</span><span>·</span><span>${esc(n.when || 'now')}</span>${n.kids ? `<span>· ${n.kids.length}</span>` : ''}<span class="app-notif__chev">${icon(o.expanded || n.kids ? 'up' : 'down')}</span></div>
      ${n.kids ? kids : `<span class="app-notif__txt" aria-hidden="true"><p class="app-notif__t" dir="auto">${title}</p><p class="app-notif__b" dir="auto">${esc(n.b)}</p></span>${large}`}</div>`;
  };

  // ---------- static-frame helpers for screens with their own shell (from Slice 1's S1.fold, coverCut and scrollTo) ----------
  // The fold rule (no broken mockups): in a static frame every readable line and every control inside a scroll area ([data-fold]) is either fully
  // visible or fully below its fold. A block that would be cut is moved down whole (the gap reads as section spacing). Repeats until nothing straddles.
  const ATOMS = '.px-btn, .px-chip, .px-field, .px-field__box, .px-search, .px-tag, .px-row, .px-check, .px-emoji, .px-swatch, .px-seg, .px-prompt, .px-banner, .px-status, .paper, .pile, .s1-card, .s1-target, img, .px-skel, .px-strip, .px-progress, .px-card';
  function atoms(sc) {
    const out = [];
    // an inner scroll area (S06's emoji grid) hides what it has scrolled away: those items are not on screen, so they never count as cut
    const scroller = (el) => { for (let a = el.parentElement; a && a !== sc; a = a.parentElement) if (/auto|scroll/.test(getComputedStyle(a).overflowY)) return a.getBoundingClientRect(); return null; };
    const hidden = (r, box) => box && (r.bottom <= box.top + 1 || r.top >= box.bottom - 1);
    const w = document.createTreeWalker(sc, NodeFilter.SHOW_TEXT);
    for (let n = w.nextNode(); n; n = w.nextNode()) {
      if (!n.nodeValue.trim()) continue;
      const el = n.parentElement; if (el.closest('.paper, .vh, [hidden], .pile, .px-vh')) continue;
      const rg = document.createRange(); rg.selectNodeContents(n);
      // lines a clamp or an ellipsis hides are not on screen
      const clip = getComputedStyle(el).overflow !== 'visible' ? el.getBoundingClientRect() : null, box = scroller(el);
      for (const r of rg.getClientRects()) if (r.width && r.height && !(clip && (r.top >= clip.bottom - 1 || r.left >= clip.right - 1)) && !hidden(r, box)) out.push({ r, el });
    }
    sc.querySelectorAll(ATOMS).forEach((el) => { if (el.closest('[hidden]')) return; const r = el.getBoundingClientRect(); if (r.width && r.height && !hidden(r, scroller(el))) out.push({ r, el }); });
    return out;
  }
  // soft: a form under a sticky footer (S40). Boxes may run under the footer as the scroll cue; only a sliced line of text moves, by just enough.
  function fold(soft = false) {
    if (proto) return; // a live prototype scrolls: the static-frame fold would only add gaps
    document.querySelectorAll('[data-fold]').forEach((sc) => {
      for (let k = 0; k < 16; k++) {
        const r0 = sc.getBoundingClientRect();
        // floating things over the list (snackbar, nav, Scan): their top is the fold
        const over = [...document.querySelectorAll('.app-snack, .app-bottom .pn-cap, .pn-scan')].map((e) => e.getBoundingClientRect()).filter((r) => r.height && r.top < r0.bottom && r.bottom > r0.top);
        const fold = Math.min(r0.bottom, ...over.map((r) => r.top - 4));
        // with something floating, the band under it must stay empty too: anything that reaches into it moves past the screen's edge
        const box = { top: r0.top, bottom: over.length ? r0.bottom : fold };
        const cut = atoms(sc).filter(({ r, el }) => (!soft || !el.matches(ATOMS)) && r.top < box.bottom - 0.5 && r.bottom > fold + 0.5 && !(r.top >= r0.bottom)).sort((a, b) => a.r.top - b.r.top)[0];
        if (!cut) break;
        const top = cut.r.top;
        if (soft) {
          let u = cut.el.closest('.px-field, .px-check, .px-row, li') || cut.el; if (!sc.contains(u)) u = cut.el;
          while (u.parentElement && u.parentElement !== sc && getComputedStyle(u).display === 'inline') u = u.parentElement;
          const pp = u.parentElement, pd = pp ? getComputedStyle(pp).display : '';
          const peers = pp && pp !== sc && (pd.includes('grid') || pd.includes('flex')) && !pd.includes('column') && getComputedStyle(pp).flexDirection !== 'column' ? [...pp.children].filter((c) => Math.abs(c.getBoundingClientRect().top - u.getBoundingClientRect().top) < 2) : [u];
          const sh = fold - top + 2;
          peers.forEach((el) => { el.style.marginTop = `${(parseFloat(getComputedStyle(el).marginTop) || 0) + sh}px`; });
          continue;
        }
        // the outermost box that starts on the cut item's line (so the move takes the whole row and what follows, never a half section)
        let unit = null;
        for (let el = cut.el; el && el !== sc; el = el.parentElement) { if (el.getBoundingClientRect().top >= top - 2) unit = el; }
        if (!unit) { unit = cut.el; while (unit.parentElement !== sc && getComputedStyle(unit).display === 'inline') unit = unit.parentElement; }
        // a single-line flex row (icon + text) moves as one
        while (unit.parentElement && unit.parentElement !== sc) { const cs = getComputedStyle(unit.parentElement); if (cs.display.includes('flex') && cs.flexWrap === 'nowrap' && cs.flexDirection.startsWith('row')) unit = unit.parentElement; else break; }
        // a section label never sits alone at the fold: it moves down with what it names
        const prev = unit.previousElementSibling;
        if (prev && prev.matches('.px-tagmaker__label, .s1-label, .px-field__label') && unit.getBoundingClientRect().top - prev.getBoundingClientRect().bottom < 24) unit = prev;
        const shift = box.bottom - unit.getBoundingClientRect().top + (over.length ? 16 : 2);
        const par = unit.parentElement, d = par ? getComputedStyle(par).display : '';
        // in a grid or a wrapping row, every item on that line moves together so the row stays aligned
        const peers = par && (d.includes('grid') || d.includes('flex')) && par !== sc
          ? [...par.children].filter((c) => Math.abs(c.getBoundingClientRect().top - unit.getBoundingClientRect().top) < 2) : [unit];
        peers.forEach((el) => { el.style.marginTop = `${(parseFloat(getComputedStyle(el).marginTop) || 0) + shift}px`; });
      }
    });
  }
  // A short sheet must not slice through a button or a line of the screen behind it (a .s1-backdrop frame): grow the sheet up until its top edge sits in a gap.
  async function coverCut() {
    const f = document.querySelector('.s1-backdrop'), sh = document.querySelector('.s1-sheetwrap:not(.is-full) > .px-sheet');
    if (!f || !sh) return;
    await new Promise((r) => { const t = setTimeout(r, 4000); const ok = () => { try { const w = f.contentWindow; if (w.document.readyState === 'complete' && (w.__s1Ready || w.__plixFit || w.document.querySelector('.app-main, main'))) { clearTimeout(t); w.document.fonts.ready.then(() => setTimeout(r, 150)); return; } } catch { clearTimeout(t); r(); return; } setTimeout(ok, 60); }; ok(); });
    let d; try { d = f.contentDocument; } catch { return; }
    if (!d) return;
    const SEL = '.px-btn, .px-chip, .px-tag, .px-field, .px-row, .px-card, .px-status, .px-search, .paper, .pile, h1, h2, h3, p, figcaption, .app-tile, img';
    const els = [...d.querySelectorAll(SEL), ...[...d.body.querySelectorAll('*')].filter((e) => !e.closest('.paper, .pile, .px-page') && [...e.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim()))].map((e) => e.getBoundingClientRect()).filter((r) => r.width > 0 && r.height > 0);
    const bsc = d.querySelector('.s1-doc')?.closest('[data-fold]');
    if (bsc) {
      const top = sh.getBoundingClientRect().top;
      const bar = d.querySelector('.app-bar'), barB = () => (bar ? bar.getBoundingClientRect().bottom : 0);
      const items = () => [...d.querySelectorAll(SEL), ...[...d.body.querySelectorAll('*')].filter((e) => !e.closest('.paper, .pile, .px-page, .app-bar') && [...e.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim()))].filter((e) => !e.closest('.app-bar, .app-bottom')).map((e) => e.getBoundingClientRect()).filter((r) => r.width > 0 && r.height > 0 && r.height < 120);
      // a page thumbnail may run under the sheet, but not as a sliver that reads as a stray line
      const sliver = () => [...d.querySelectorAll('.px-page')].map((e) => e.getBoundingClientRect()).some((r) => r.top < top - 1 && r.bottom > top + 1 && top - r.top < 24);
      const ok = () => { const b = barB(); return !sliver() && !items().some((r) => (r.top < top - 1 && r.bottom > top + 1) || (r.top < b - 1 && r.bottom > b + 1)); };
      for (let y = 0; y <= 320 && !ok(); y += 4) bsc.scrollTop = y;
      if (ok()) { if (bsc.scrollTop > 0) bar?.querySelector('.px-appbar')?.classList.add('is-titled'); return; }
      bsc.scrollTop = 0;
    }
    for (let k = 0; k < 8; k++) {
      const top = sh.getBoundingClientRect().top;
      const cut = els.filter((r) => r.top < top - 1 && r.bottom > top + 1 && r.height < 120);
      if (!cut.length) break;
      const want = Math.min(...cut.map((r) => r.top)) - 8;
      sh.style.minHeight = `${innerHeight - want}px`;
    }
  }
  // A state whose point is further down opens scrolled to it (a block start, so nothing is cut at the top). Sticky-app-bar aware; tucks a sliver
  // under the bar when the target stays in view; adds room at the end of a short list so the target can reach the top.
  function scrollToTarget(sel) {
    const el = document.querySelector(sel), sc = el?.closest('[data-fold]');
    if (!sc) return;
    const bar = sc.querySelector('.app-bar'); const barH = bar && getComputedStyle(bar).position === 'sticky' ? bar.getBoundingClientRect().height : 0;
    const want = el.getBoundingClientRect().top - sc.getBoundingClientRect().top - barH - 12;
    const room = want + 24 - (sc.scrollHeight - sc.clientHeight - sc.scrollTop);
    if (room > 0) sc.insertAdjacentHTML('beforeend', `<div class="s1-room" aria-hidden="true" style="height:${Math.ceil(room)}px"></div>`);
    sc.scrollTop += want;
    // if the list ran out of room, step back until nothing is cut at the top edge (under a sticky app bar, its bottom edge)
    for (let k = 0; k < 12; k++) {
      const t = sc.getBoundingClientRect().top + barH;
      const cut = atoms(sc).filter(({ r }) => r.top < t - 0.5 && r.bottom > t + 0.5).sort((a, b) => a.r.top - b.r.top)[0];
      if (!cut) break;
      const fwd = Math.max(...atoms(sc).filter(({ r }) => r.top < t - 0.5 && r.bottom > t + 0.5).map(({ r }) => r.bottom)) - t + 2;
      if (fwd <= 16 && el.getBoundingClientRect().top - fwd >= t) { sc.scrollTop += fwd; continue; }
      let unit = cut.el; for (let e = cut.el; e && e !== sc; e = e.parentElement) if (e.getBoundingClientRect().bottom > t && e.getBoundingClientRect().top >= cut.r.top - 2) unit = e;
      sc.scrollTop -= t - Math.min(cut.r.top, unit.getBoundingClientRect().top) + 12;
    }
    document.querySelector('.s1-fullhead, .s1-sheet__top')?.classList.add('is-over');
    if (barH && sc.scrollTop > 0) bar.querySelector('.px-appbar')?.classList.add('is-titled');
  }

  // ---------- mount ----------
  // cfg: { screen, dir, render, fab, after,
  //        nav: 'library' | 'explore' | 'rank' | 'me' | null (null = a task screen: no nav, only the gesture band). Default: Explore for S30–S34, else Library.
  //        me: the Tag on the Me tab · medot: a publication changed (dot on the Me Tag) · pushed: tapping the lit tab goes back to its root
  //        dock: a static row between the scroll and the nav (HTML, e.g. S50's pinned You row, or true for an empty band) so nothing scrolls under the bar
  //        fit: 'whole' keeps rows, tiles and art whole in review frames (see refineWhole) }
  function mount(cfg) {
    DIR = cfg.dir || 'a';
    const navActive = cfg.nav !== undefined ? cfg.nav : EXPLORE_SCREENS.includes(cfg.screen) ? 'explore' : /^A0\d/.test(cfg.screen) ? 'me' : 'library'; // admin (A00–A04) is pushed from Me
    NAV = { me: cfg.me, meDot: cfg.medot };
    document.body.classList.add('px-surface', 'app');
    document.body.dataset.screen = cfg.screen;
    document.body.innerHTML = `${statusBar()}<main class="app-main"><div class="scroll" tabindex="-1">${cfg.render()}</div>${cfg.fab ? cfg.fab() : ''}</main>
      ${navActive ? window.PlixNav.bottom(navActive, navCtx()) : '<div class="app-bottom pn"><div class="app-gesture" aria-hidden="true"><i></i></div></div>'}`;
    // the dock takes the body's last grid row, so the list ends at its edge (from Slice 3). An empty dock ends the content above the nav band.
    if (cfg.dock) { document.body.insertAdjacentHTML('beforeend', typeof cfg.dock === 'string' ? `<div class="app-dock">${cfg.dock}</div>` : '<div class="app-dock app-dock--empty" aria-hidden="true"></div>'); document.body.classList.add('has-dock'); }
    const sc = document.querySelector('.scroll');
    wireScroll(sc); wireTabs(document);
    let navTo = null; // the newest tap wins: fast taps never load a tab the lens has already left
    document.querySelectorAll('[data-nav]').forEach((b) => b.addEventListener('click', () => {
      const k = b.dataset.nav;
      navTo = k;
      if (k === navActive && !cfg.pushed) return;
      // the lens and Scan finish their liquid move (v0.2.7, nav.js) before this review page loads the next one; nav.js carries any rest over
      const nv = window.PlixNav;
      (nv && nv.whenSettled ? nv.whenSettled(700) : new Promise((r) => setTimeout(r, 220))).then(() => { if (navTo === k) go(TAB_SCREEN[k]); });
    }));
    // Library tabs open their own screens (S10 Documents, S16 Shared with me, S14 Saved, S15 Downloads)
    document.querySelectorAll('[data-lib-tab]').forEach((t) => t.addEventListener('click', () => { if (t.getAttribute('aria-selected') !== 'true' || t.dataset.libTab !== cfg.screen) go(t.dataset.libTab); }));
    document.querySelectorAll('[data-open-doc]').forEach((b) => b.addEventListener('click', () => go('S12', { doc: b.dataset.openDoc })));
    document.querySelectorAll('[data-note]').forEach((b) => b.addEventListener('click', () => note(b.dataset.note)));
    const f = document.querySelector('[data-fab]');
    if (f && cfg.screen !== 'S12') f.addEventListener('click', () => go('S12', { doc: data.docs[0]?.id || 'mth101', added: 4 })); // demo: scanner → S21 → back on S12 with 4 new pages
    cfg.after?.();
    PG.hydrate();
    window.P.untile?.();
    // horizontal scrollers always open on the 16 dp gutter (never restored mid-scroll)
    const resetX = () => document.querySelectorAll('.app-chiprow, .px-shelf__list, .px-tabs, .hscroll').forEach((el) => { el.scrollLeft = 0; });
    resetX(); requestAnimationFrame(resetX); addEventListener('pageshow', resetX);
    if (q.get('fit')) fitFrame(sc, q.get('fit'), cfg.fit);
    // review boards can open a screen scrolled to the end of its list (?scroll=end) to show nothing sits under Scan or the nav
    else if (q.get('scroll') === 'end') setTimeout(() => { sc.scrollTop = sc.scrollHeight; sc.dispatchEvent(new Event('scroll')); }, 300);
  }

  window.P = { proto, PX, nav, back, params, data, guest, offline, loading, failed, esc, icon, num, pl, pages, mb, sizePages, badge, helped, tag, avatar, paper, docPaper, regDoc, syncState, status, flagWords,
    fab, go, snackbar, closeSnack, note, menu, menuItems, closeMenu, mount, people: PD.people, label: PD.label, sharedEmpty, firstLaunch, noInbox, trimFit, FOLDERS,
    atoms, fold, coverCut, scrollToTarget, slotArt, sizeSlots, SLOTS, sysLabel, notif };
})();

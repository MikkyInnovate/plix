/* Plix Phase 06 · slice 2 · helpers for Library and Explore in depth. Loads after the approved _shared scripts (icons, data, pages,
   nav, app, common, pile) and never changes them. Adds: routing between slice-2 screens, the nav tab for Explore screens, the Library
   header with any tab selected, the pile tile / row builders, sheets, dialogs and static menus, and S2.host() for review pages that show
   a sheet, dialog, menu or snackbar over a real screen (the screen runs in a frame; the overlay is drawn into its document).
   URL: ?v=<variant> picks a screen's extra state (menu, downloading, picked…); state/theme/data work as in app.js. */
(function () {
  'use strict';
  const q = new URLSearchParams(location.search);
  const v = q.get('v') || '';
  const S = window.P || null; // absent in a host page
  const params = S ? S.params : { theme: q.get('theme') === 'dark' ? 'dark' : 'light', state: q.get('state') || 'populated', data: q.get('data') || 'demo' };
  const D = window.S2D.sets[params.data] || window.S2D.sets.demo;
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  const icon = (n) => window.PlixIcons[n] || '';

  // a range (2015–2023, weeks 1–6) never breaks at its dash: word joiners (U+2060) hold it together in every title and fact
  const joinRanges = (root) => { const seen = new WeakSet(); const walk = (o) => { if (!o || typeof o !== 'object' || seen.has(o)) return; seen.add(o);
    for (const k of Object.keys(o)) { const val = o[k]; if (typeof val === 'string' && /\d–\d/.test(val)) o[k] = val.replace(/(\d)–(\d)/g, '$1\u2060–\u2060$2'); else walk(val); } }; walk(root); };
  joinRanges(window.S2D); if (S) joinRanges(window.PlixData);

  // every resource this slice draws gets its page spec (app.js registers only the current set's Explore lists)
  const reg = (r) => { if (r && window.PlixPages) window.PlixPages.register(r.id, Object.assign({ code: r.code }, r.spec)); return r; };
  [D.saved, D.downloads, D.results, (D.requests || []).map((x) => x.r), (D.shared || []).map((x) => x.r), [D.resource, D.textbook], D.folder.docs || []].flat().forEach(reg);

  // ---------- routing ----------
  const FOLDERS = { S10: 'S10-library', S12: 'S12-document', S30: 'S30-explore', 'S10-folder': 'S10-folder-new-folder', S11: 'S11-folder', 'S11-dialogs': 'S11-dialogs-folder',
    'S12-add': 'S12-add-pages', 'S12-more': 'S12-more-menu', 'S12-move': 'S12-move-pages', S13: 'S13-edit-pages', S14: 'S14-saved', S15: 'S15-downloads',
    S16: 'S16-shared-with-me', S17: 'S17-requests', S31: 'S31-results', S32: 'S32-resource', 'S32-share': 'S32-share-menu', S33: 'S33-viewer', S34: 'S34-report-sheet',
    S42: 'S42-send-sheet', S43: 'S43-sent' };
  function href(id, extra = {}, base = '..') {
    const p = new URLSearchParams();
    ['theme', 'data'].forEach((k) => q.get(k) && p.set(k, q.get(k)));
    if (q.get('state') === 'guest') p.set('state', 'guest');
    Object.entries(extra).forEach(([k, val]) => p.set(k, val));
    return `${base}/${FOLDERS[id]}/a-pile.html?${p}`;
  }
  const go = (id, extra) => { const u = href(id, extra); if (S && S.nav) S.nav(u); else location.href = u; }; // P.nav: the prototype hook

  // ---------- nav ----------
  // The tab (Explore for S31–S34), the Library badge rule (S16-only) and tab routing are core now (app.js mount, merged 2026-11-06).
  // full-screen task surfaces (S13, S33) have no nav and no Scan
  const noNav = () => document.querySelectorAll('.app-bottom, [data-fab]').forEach((el) => el.remove());
  const noFab = () => document.querySelectorAll('[data-fab]').forEach((el) => el.remove());

  // ---------- Library header: S10's own app bar, large title and tabs, with any tab selected (core P.libTabs(active)) ----------
  const libHeader = (active = 'docs') => `
    <div class="app-bar"><div class="px-appbar"><h2 class="px-appbar__title t-fade" aria-hidden="true">Library</h2>
      <div class="px-appbar__actions"><button class="px-iconbtn px-sl px-focusable" aria-label="Search your documents" data-search>${icon('search')}</button>
      <button class="px-iconbtn px-sl px-focusable" aria-label="Sort and new folder" aria-haspopup="menu" data-sort>${icon('sort')}</button></div></div></div>
    <h1 class="app-largetitle">Library</h1>
    <div class="app-tabs">${S.libTabs(active)}</div>`;

  // ---------- builders ----------
  const typeIcon = (t) => S.typeIcon(t);
  const tagOf = (t) => S.tag(t);
  const uni = (t) => window.S2D.uniOf[t.h] || '';
  // a document from your Library, exactly as S10 draws it
  function docTile(d, P = S) { // P: the screen's own P (a host page passes its hosted screen's)
    const flags = [P.status(d), P.guest ? '' : P.syncState(d)].filter(Boolean).join('');
    return `<button class="pile-item px-focusable" data-open-doc="${d.id}" aria-label="${esc(`${d.title}, ${P.sizePages(d)}, updated ${d.updated}${P.flagWords(d)}`)}">
      ${P.pile(d, 'pile--grid')}
      <span class="pile-item__title" dir="auto">${esc(d.title)}</span>
      <span class="pile-item__meta">${P.sizePages(d)}</span>
      <span class="pile-item__meta">Updated ${esc(d.updated)}</span>
      ${flags ? `<span class="pile-item__flags">${flags}</span>` : ''}</button>`;
  }
  const skelTile = () => `<div class="pile-item" aria-hidden="true"><span class="px-skel app-skel-page"></span><span class="px-skel px-skel--title app-skel-w80"></span><span class="px-skel px-skel--line app-skel-w60"></span></div>`;
  const skelRow = () => `<div class="s2-row" aria-hidden="true"><span class="px-skel app-skel-page"></span><span class="s2-row__body"><span class="px-skel px-skel--title app-skel-w80"></span><span class="px-skel px-skel--line app-skel-w60"></span><span class="px-skel px-skel--line app-skel-w40"></span></span></div>`;
  const gone = (cls = '') => `<span class="s2-gone ${cls}" aria-hidden="true">${S.art('s14-removed-row')}</span>`;
  // a small pile for rows (its own page depth, drawn at 56 dp)
  const rowPile = (r) => r.removed ? gone() : S.pile(r, '', { paper: 'paper--s', hidden: true });
  const readyOffline = () => `<span class="s2-flag">${icon('download')}Ready offline</span>`;
  // a resource someone shared, on the S10 grid: the S30 shelf card's lines (type, title, size, uploader Tag)
  function resTile(r) {
    if (r.removed) return `<button class="pile-item px-focusable is-gone" data-gone aria-label="${esc(`${r.title}. No longer available`)}">${gone()}
      <span class="pile-item__title" dir="auto">${esc(r.title)}</span><span class="pile-item__meta">No longer available</span></button>`;
    return `<button class="pile-item px-focusable" data-res="${r.id}" aria-label="${esc(`${r.title}, ${r.type}, ${S.sizePages(r)}, shared by ${r.by.h}${r.downloaded ? ', ready offline' : ''}`)}">
      ${S.pile(r, '', { paper: 'paper--m', hidden: true })}
      <span class="s2-type">${icon(typeIcon(r.type))}${esc(r.type)}</span>
      <span class="pile-item__title" dir="auto">${esc(r.title)}</span>
      <span class="pile-item__meta">${S.sizePages(r)}</span>
      ${r.downloaded ? `<span class="pile-item__flags">${readyOffline()}</span>` : ''}
      ${tagOf(r.by)}</button>`;
  }
  // a search result, the same card as Explore's rows (P.resCard); the PRD's course code, subject, university and size are in the row's label and on S32
  const SUBJECT = { mth: 'Mathematics', sma: 'Mathematics', chm: 'Chemistry', phy: 'Physics', bio: 'Biology', csc: 'Computer Science', eco: 'Economics', gst: 'Use of English' };
  const subjectOf = (r) => r.subject || SUBJECT[(r.spec || {}).subj] || '';
  function resRow(r) {
    return P.resCard(r, `${r.title}, ${r.type}, ${[r.code, subjectOf(r), r.uni].filter(Boolean).join(', ')}, ${S.sizePages(r)}, shared by ${r.by.h}${r.helped ? `, ${S.helped(r.helped)}` : ''}`);
  }

  // ---------- overlays ----------
  let did = 0;
  // dialog (CR-07): only for a can't-undo decision or one text field. actions = [{ label, kind: 'text'|'filled'|'danger', disabled }]
  function dialog({ title, body = '', field = '', actions = [] }) {
    const id = `s2d${++did}`;
    return `<div class="px-dialog-scrim"><div class="px-dialog s2-dialog is-entering" role="dialog" aria-modal="true" aria-labelledby="${id}">
      <h2 class="px-dialog__title" id="${id}" dir="auto">${title}</h2>${body ? `<p class="px-dialog__body" dir="auto">${body}</p>` : ''}${field}
      <div class="px-dialog__actions">${actions.map((a) => `<button class="px-btn px-btn--${a.kind || 'text'} px-sl px-focusable" ${a.disabled ? 'disabled' : ''}>${a.label}</button>`).join('')}</div></div></div>`;
  }
  // a text field in a dialog. state: '' | 'focus' | 'error'
  // review frames draw the value as text so it wraps whole; it is still a labelled textbox for TalkBack (the prototype swaps in a real input)
  let fid = 0;
  const field = ({ label, value = '', helper = '', state = '', icon: ic = '', placeholder = '' }) => { const id = `s2f${++fid}`; return `<div class="px-field s2-field ${state ? 'is-' + state : ''}"><span class="px-field__label" id="${id}l">${esc(label)}</span>
    <span class="px-field__box">${ic ? icon(ic) : ''}<span class="px-field__value ${value ? '' : 'is-placeholder'}" dir="auto" role="textbox" tabindex="0" aria-multiline="true" aria-labelledby="${id}l"${helper ? ` aria-describedby="${id}h"` : ''}${value ? '' : ` aria-placeholder="${esc(placeholder)}"`}${state === 'focus' || state === 'error' ? ' data-autofocus' : ''}${state === 'error' ? ' aria-invalid="true"' : ''}>${esc(value || placeholder)}${state === 'focus' || state === 'error' ? '<span class="s2-caret" aria-hidden="true"></span>' : ''}</span></span>
    ${helper ? `<span class="px-field__helper" id="${id}h">${state === 'error' ? icon('alert') : ''}<span>${esc(helper)}</span></span>` : ''}</div>`; };
  // bottom sheet (tone + scrim, handle, title that names the action); the gesture band continues it to the bottom edge
  function sheet(inner, { label = '' } = {}) {
    return `<div class="px-scrim"></div><div class="px-sheet s2-sheet" role="dialog" aria-modal="true" aria-label="${esc(label)}"><div class="px-sheet__handle"></div>${inner}</div><div class="app-gesture" aria-hidden="true"><i></i></div>`;
  }
  // draw an overlay into a document (this one, or a hosted screen's)
  // ---------- -slot art: core P.slotArt / P.sizeSlots (one rule for every slice, merged 2026-11-06) ----------
  const slotArt = (name, who) => S.slotArt(`${name}-slot`, who, 's2-slot');
  const fitSlots = (root = document) => S.sizeSlots(root);
  function layer(doc, html) {
    const el = doc.createElement('div');
    el.className = 's2-layer';
    el.innerHTML = html;
    doc.body.appendChild(el);
    // a pick list that scrolls fades its last row so the cut reads as "more below"
    requestAnimationFrame(() => el.querySelectorAll('.s2-picklist').forEach((l) => l.classList.toggle('is-more', l.scrollHeight > l.clientHeight + 1)));
    return el;
  }
  // a static menu at a fixed spot, for review hosts that have no P of their own (same markup as core P.menuItems: disabled + reason)
  function menuHtml(items, cls = 's2-menu--top', style = '') {
    return `<div class="px-menu s2-menu ${cls}" role="menu" style="${style}">${items.map((it) => it === '-' ? '<div class="px-menu__sep" role="separator"></div>'
      : `<button class="px-menu__item px-sl px-focusable ${it.danger ? 'px-menu__item--danger' : ''}" role="menuitem" ${it.disabled ? 'aria-disabled="true"' : ''}>${icon(it.icon)}${it.sub
        ? `<span class="app-menu__text"><span>${esc(it.label)}</span><span class="app-menu__sub">${esc(it.sub)}</span></span>` : esc(it.label)}</button>`).join('')}</div>`;
  }

  // ---------- review host: a real screen in a frame, with an overlay drawn into it ----------
  // cfg: { screen: 'S12', extra: { doc: 'gst111' }, ready(win, doc) }
  function host(cfg) {
    // prototype hook: the overlay is drawn into the live screen the prototype is showing (never a second copy of it)
    if (q.has('proto')) { let px = null; try { px = window.top.PlixProto; } catch (e) { /* not in the prototype */ } if (px && px.api && px.api.hosted) { px.api.hosted(window, cfg, { joinRanges }); return; } }
    document.documentElement.classList.add('s2-host-doc');
    document.documentElement.dataset.theme = params.theme;
    const p = new URLSearchParams();
    ['theme', 'data', 'state'].forEach((k) => q.get(k) && p.set(k, q.get(k)));
    Object.entries(cfg.extra || {}).forEach(([k, val]) => p.set(k, val));
    // the board's fit always passes through: the screen behind a sheet or dialog is composed like any frame (nothing cut by the frame edge, even under the scrim)
    if (q.get('fit')) { p.set('fit', q.get('fit')); p.set('fid', 'bg'); }
    const f = document.createElement('iframe');
    f.className = 's2-host'; f.title = cfg.title || ''; f.src = `../${FOLDERS[cfg.screen]}/a-pile.html?${p}`;
    document.body.appendChild(f);
    addEventListener('message', (e) => { if (e.source === f.contentWindow && e.data && e.data.plixFit) parent.postMessage({ plixFit: e.data.plixFit, id: q.get('fid') }, '*'); });
    f.addEventListener('load', async () => {
      const win = f.contentWindow, doc = f.contentDocument;
      for (let i = 0; i < 100 && !(win.P && doc.querySelector('.app-main')); i++) await new Promise((r) => setTimeout(r, 30));
      joinRanges(win.PlixData); // titles the overlay draws from the hosted screen's data
      Object.assign(win.PlixIcons, window.PlixIcons); // slice-2 glyphs for menus drawn by the screen's own P.menu
      const link = doc.createElement('link'); link.rel = 'stylesheet'; link.href = new URL('../_shared/slice-2/s2.css', location.href).href; doc.head.appendChild(link);
      await new Promise((r) => { link.onload = link.onerror = r; });
      document.querySelectorAll('head style').forEach((st) => doc.head.appendChild(st.cloneNode(true))); // the review page's own overlay styles
      if (win.P.artReady) await win.P.artReady;
      cfg.ready && await cfg.ready(win, doc);
      if (win.P.untile) await win.P.untile();
      // the hosted screen trimmed itself at mount (core trimFit); with the overlay drawn in, trim again where it needed it or a snackbar now shows
      const core = win.__plixFitCore;
      if (q.get('fit') && ((core && (core.clash || core.s > 0)) || doc.querySelector('.app-snack'))) await win.P.trimFit(q.get('fit'), true);
      doc.activeElement && doc.activeElement.blur && doc.activeElement.blur(); // a static frame shows no focus ring
      document.documentElement.dataset.ready = '1';
    });
  }
  // a snackbar that stays (static frame), in the screen's own snackbar slot
  const snack = (win, msg, actions = []) => win.P.snackbar(msg, actions.map((label) => ({ label })), { ms: 1e9 });



  window.S2 = { v, D, params, esc, icon, reg, slotArt, fitSlots, href, go, noNav, noFab, libHeader, docTile, skelTile, skelRow, gone, rowPile, readyOffline, resTile, resRow, uni,
    dialog, field, sheet, layer, menuHtml, host, snack, FOLDERS };
})();

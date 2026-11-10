/* Plix Phase 06 · pieces every direction shares: Library tabs and their other panels, empty and guest states,
   the sort menu, and the S12 "Add pages" flow (S12-add menu → pages appended → tier 1: tint 1.5 s + snackbar). */
(function () {
  'use strict';
  const { icon, esc, params, data, guest } = window.P;
  const PG = window.PlixPages, PD = window.PlixData;
  const dark = params.theme === 'dark';
  const art = (name, cls = '') => `<img class="${cls}" src="../../../05b_Illustration/svg/${name}${dark ? '-dark' : ''}.svg" alt="" loading="lazy">`;

  // Library tabs (CR-02). Counts only where the count is news (new received items), never as decoration.
  // Four fixed tabs that share the width, so all four labels read whole at 360 dp. "Shared" is the short tab label for S16 "Shared with me".
  const libTabs = () => `<div class="px-tabs app-tabs-fixed" role="tablist" aria-label="Library">
    <button class="px-tab px-focusable" role="tab" aria-selected="true" aria-controls="panel-docs" id="tab-docs">Documents</button>
    <button class="px-tab px-focusable" role="tab" aria-selected="false" tabindex="-1" aria-controls="panel-shared" id="tab-shared" aria-label="Shared with me${!guest && data.shared ? `, ${P.num(data.shared)} new` : ''}">Shared${!guest && data.shared ? `<span class="px-tab__count">${P.badge(data.shared)}</span>` : ''}</button>
    <button class="px-tab px-focusable" role="tab" aria-selected="false" tabindex="-1" aria-controls="panel-saved" id="tab-saved">Saved</button>
    <button class="px-tab px-focusable" role="tab" aria-selected="false" tabindex="-1" aria-controls="panel-downloads" id="tab-downloads">Downloads</button></div>`;

  // The other three tabs belong to S14–S16 (designed after the pick). Shown here in their approved empty states so tab switching is real.
  const libPanels = () => `
    <section id="panel-shared" role="tabpanel" aria-labelledby="tab-shared" hidden><div class="px-empty px-empty--compact">${art('s16-empty-shared')}<p class="px-empty__head">Files your friends send you land here.</p></div></section>
    <section id="panel-saved" role="tabpanel" aria-labelledby="tab-saved" hidden><div class="px-empty px-empty--compact">${art('s14-empty-saved')}<p class="px-empty__head">Save resources from Explore.</p></div></section>
    <section id="panel-downloads" role="tabpanel" aria-labelledby="tab-downloads" hidden><div class="px-empty px-empty--compact">${art('s15-empty-downloads')}<p class="px-empty__head">Downloads you make show up here, ready offline.</p></div></section>`;

  const libEmpty = () => `<div class="px-empty">${art('s10-empty-library')}
    <h2 class="px-empty__head">Scan your first class.</h2><p class="px-empty__body">Each subject stays one document.</p>
    <div class="px-empty__actions"><button class="px-btn px-btn--filled px-sl px-focusable" data-empty-scan>${icon('scan')}Scan</button>
    <button class="px-btn px-btn--outlined px-sl px-focusable" data-note="Import (S22)">${icon('fileImport')}Import PDF</button></div></div>`;

  // Guest with 3+ documents: the backup offer (PRD S10 · CR-11 prompt card · 05b s10-backup-offer). New copy: title + button.
  const backupPrompt = () => `<div class="px-prompt app-prompt">${art('s10-backup-offer')}<div class="px-prompt__body">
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

  function wireLibrary() {
    document.querySelector('[data-sort]')?.addEventListener('click', (e) => sortMenu(e.currentTarget));
    document.querySelector('[data-search]')?.addEventListener('click', () => P.note('Library search'));
    document.querySelector('[data-empty-scan]')?.addEventListener('click', () => document.querySelector('[data-fab]')?.click());
    document.querySelectorAll('[data-dismiss]').forEach((b) => b.addEventListener('click', () => b.closest('.px-prompt').remove()));
    document.querySelectorAll('[data-folder]').forEach((b) => b.addEventListener('click', () => P.note('Folder (S11)')));
  }

  // ---------- S12: the document being viewed ----------
  function currentDoc() {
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
    if (doc.status === 'live') items.push({ label: 'Make private', icon: 'globe' });
    items.push('-', { label: 'Delete', icon: 'del', danger: true });
    items.forEach((it) => { if (it !== '-') it.run = () => P.note(`${it.label} (S12-more)`); });
    P.menu(btn, items, 'app-menu--top');
  }

  // ---------- S30 shared ----------
  // Search (CR-06). Placeholder is new copy. Explore never needs an account.
  const exploreSearch = (cls = '') => `<label class="px-search ${cls}"><span class="vh">Search Explore</span>${icon('search')}<input type="search" placeholder="Course code or topic" data-xsearch><button class="px-iconbtn px-search__clear px-sl px-focusable" type="button" aria-label="Clear search" data-xclear>${icon('close')}</button></label>`;
  // Shown when the onboarding questions were skipped (copy deck S30 finish card, 05b s30-finish-picks).
  const finishCard = () => guest ? `<div class="px-prompt app-prompt">${art('s30-finish-picks')}<div class="px-prompt__body"><p class="px-prompt__title">Finish your picks to see better matches.</p>
    <div class="px-prompt__actions"><button class="px-btn px-btn--text px-sl px-focusable" data-note="Questions (S02)">Continue</button></div></div>
    <button class="px-iconbtn px-sl px-focusable" aria-label="Dismiss" data-dismiss>${icon('close')}</button></div>` : '';
  const typeIcon = (t) => ({ 'Past questions': 'pq', 'Lecture notes': 'note', 'Study materials': 'files', Textbook: 'book' }[t] || 'note');
  function wireExplore() {
    const inp = document.querySelector('[data-xsearch]');
    inp?.addEventListener('keydown', (e) => { if (e.key === 'Enter') P.note('Results (S31)'); });
    document.querySelector('[data-xclear]')?.addEventListener('click', () => { inp.value = ''; inp.focus(); });
    document.querySelectorAll('[data-dismiss]').forEach((b) => b.addEventListener('click', () => b.closest('.px-prompt').remove()));
    document.querySelectorAll('[data-res]').forEach((b) => b.addEventListener('click', () => P.note('Resource (S32)')));
    document.querySelectorAll('[data-all]').forEach((b) => b.addEventListener('click', () => P.note('Results (S31)')));
  }

  Object.assign(window.P, { offlineBanner, errorBanner, exploreSearch, finishCard, typeIcon, wireExplore, art, libTabs, libPanels, libEmpty, backupPrompt, wireLibrary, currentDoc, addPages, addMenu, moreMenu });
})();

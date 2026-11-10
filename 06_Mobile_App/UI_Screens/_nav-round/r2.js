/* Plix · nav round 2 · builds everything under the content for one version and one state, gesture handle included.
   NavR2.bottom({ r: 1|2|3, active: 'library'|'explore'|'rank'|'me', guest, badge, dot, scan: true|false, scanKind: 'scan'|'add',
                  scanStyle: 'plain'|'solid', pressed: 'scan' | <tab key> }) -> HTML string */
(function () {
  'use strict';
  const I = window.PlixNavIcons; /* approved Plix nav set (icons.md §4), untouched */
  const ME = { t: 'apricot', e: '🦒', h: '@ifeoma' };
  const TABS = [
    { k: 'library', label: 'Library', ic: 'library' },
    { k: 'explore', label: 'Explore', ic: 'explore' },
    { k: 'rank', label: 'Leaderboard', ic: 'rank' },
    { k: 'me', label: 'Me', ic: 'me' }
  ];
  const badgeText = (n) => (n > 99 ? '99+' : String(n));
  const gesture = '<div class="app-gesture" aria-hidden="true"><i></i></div>';

  function tab(t, o) {
    const sel = o.active === t.k;
    const tagMe = t.k === 'me' && !o.guest;
    const glyph = tagMe ? `<span><span class="r2-me" data-tag="${ME.t}">${ME.e}</span></span>` : `<span class="off">${I[t.ic]}</span><span class="on">${I[t.ic + 'On']}</span>`;
    let extra = '', sr = '';
    if (t.k === 'library' && o.badge && !o.guest) { extra = `<span class="px-badge">${badgeText(o.badge)}</span>`; sr = `, ${o.badge > 99 ? 'more than 99' : o.badge} new`; }
    if (t.k === 'me' && o.dot && !o.guest) { extra = '<span class="px-badge px-badge--dot"></span>'; sr = ', publication status changed'; }
    return `<button class="r2-tab${o.pressed === t.k ? ' is-pressed' : ''}" type="button" role="tab" data-nav="${t.k}" aria-selected="${sel}" aria-label="${t.label}${tagMe ? `, ${ME.h}` : ''}${sr}">
      <span class="r2-ico" aria-hidden="true">${glyph}${extra}</span><span aria-hidden="true">${t.label}</span></button>`;
  }

  function bottom(opts) {
    const o = Object.assign({ r: 1, active: 'library', guest: false, badge: 2, dot: true, scan: true, scanKind: 'scan', scanStyle: 'plain', pressed: null }, opts);
    const label = o.scanKind === 'add' ? 'Add pages' : 'Scan';
    const scan = o.scan ? `<button class="r2-scan${o.scanStyle === 'solid' ? ' r2-scan--solid' : ''}${o.pressed === 'scan' ? ' is-pressed' : ''}" type="button" data-fab aria-label="${label}">${I[o.scanKind === 'add' ? 'stack' : 'scanOn']}</button>` : '';
    const tabs = TABS.map((t) => tab(t, o)).join('');
    if (o.r === 3) {
      return `<div class="r2 r2--docked"><div class="r3-scanrow">${scan}</div><div class="r3-bar"><nav class="r3-tabs" role="tablist" aria-label="Main">${tabs}</nav>${gesture}</div></div>`;
    }
    return `<div class="r2${o.r === 2 ? ' r2--glass' : ''}"><div class="r2-row${o.scan ? '' : ' no-scan'}"><nav class="r2-cap" role="tablist" aria-label="Main">${tabs}</nav>${scan}</div>${gesture}</div>`;
  }

  window.NavR2 = { bottom, TABS, ME };
})();

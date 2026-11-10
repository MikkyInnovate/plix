/* Plix · nav round · builds the capsule row for one version and one state. Used by the board (index.html) and the live S10 shell (screen.html).
   NavRound.row({ v: 1|2|3, active: 'library'|'explore'|'rank'|'me', guest, badge, dot, scan: true|false, scanKind: 'scan'|'add',
                  condensed, glass, pressed: 'scan' | <tab key> }) -> HTML string */
(function () {
  'use strict';
  const I = window.PlixIcons;
  const icon = (n) => I[n] || '';
  const ME = { t: 'apricot', e: '🦒', h: '@ifeoma' };
  const TABS = [
    { k: 'library', label: 'Library', off: 'navLibrary', on: 'navLibraryOn' },
    { k: 'explore', label: 'Explore', off: 'navExplore', on: 'navExploreOn' },
    { k: 'rank', label: 'Leaderboard', off: 'navRank', on: 'navRankOn' },
    { k: 'me', label: 'Me', off: 'navMe', on: 'navMeOn' }
  ];
  const badgeText = (n) => (n > 99 ? '99+' : String(n));

  function tab(t, o) {
    const sel = o.active === t.k;
    const tagMe = t.k === 'me' && !o.guest;
    let glyph = `<span class="off">${icon(t.off)}</span><span class="on">${icon(t.on)}</span>`;
    if (tagMe) glyph = `<span class="tag"><span class="px-nav__me" data-tag="${ME.t}" aria-hidden="true">${ME.e}</span></span>`;
    let extra = '', sr = '', inline = '', wide = false;
    if (t.k === 'library' && o.badge && !o.guest) {
      extra = `<span class="px-badge" aria-hidden="true">${badgeText(o.badge)}</span>`; sr = `, ${o.badge > 99 ? 'more than 99' : o.badge} new`;
      inline = `<span class="px-badge px-badge--inline cap-inline-badge" aria-hidden="true">${badgeText(o.badge)}</span>`; wide = o.badge > 9;
    }
    if (t.k === 'me' && o.dot && !o.guest) { extra = '<span class="px-badge px-badge--dot" aria-hidden="true"></span>'; sr = ', publication status changed'; }
    const cls = ['cap-tab', 'px-focusable', tagMe ? 'cap-tab--tag' : '', wide ? 'cap-tab--wide' : '', o.pressed === t.k ? 'is-pressed' : ''].filter(Boolean).join(' ');
    return `<button class="${cls}" type="button" role="tab" data-nav="${t.k}" aria-selected="${sel}"${tagMe ? ` data-tag="${ME.t}"` : ''} aria-label="${t.label}${tagMe ? `, ${ME.h}` : ''}${sr}">
      <span class="cap-ico" aria-hidden="true">${glyph}${extra}</span><span class="cap-lbl" aria-hidden="true">${t.label}</span>${inline}</button>`;
  }

  function row(opts) {
    const o = Object.assign({ v: 1, active: 'library', guest: false, badge: 2, dot: true, scan: true, scanKind: 'scan', condensed: false, glass: false, pressed: null }, opts);
    const scanLabel = o.scanKind === 'add' ? 'Add pages' : 'Scan';
    const scanIcon = o.scanKind === 'add' ? 'stack' : 'scanFilled';
    const scan = o.scan ? `<button class="px-fab px-sl px-focusable cap-scan${o.pressed === 'scan' ? ' is-pressed' : ''}" type="button" data-fab aria-label="${scanLabel}">${icon(scanIcon)}</button>` : '';
    const cls = ['cap-row', `cap-row--v${o.v}`, o.scan ? '' : 'no-scan', o.condensed && o.v === 2 ? 'is-condensed' : ''].filter(Boolean).join(' ');
    return `<div class="${cls}" data-v="${o.v}"><nav class="cap${o.glass ? ' is-glass' : ''}" role="tablist" aria-label="Main">${TABS.map((t) => tab(t, o)).join('')}</nav>${scan}</div>`;
  }

  window.NavRound = { row, TABS, ME };
})();

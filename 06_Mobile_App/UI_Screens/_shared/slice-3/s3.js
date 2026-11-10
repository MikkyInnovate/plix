/* Plix Phase 06 · Slice 3 shell on top of _shared/app.js (P). Never edits the core files: it wraps P.mount, then
   - swaps the nav to the right tab (Leaderboard or Me) with the same PlixNav component, and routes its taps,
   - adds the pinned You row (S50) as a floating item so fitFrame keeps text clear of it (it carries data-fab),
   - adds overlays (moments, sheets, dialogs, a push) above the screen.
   URL: the core params (theme, state, data, fit, fid, scroll) plus v=<variant> for slice-3 variants. Demo data only. */
(function () {
  'use strict';
  const { esc, icon, num, pl } = P;
  const q = new URLSearchParams(location.search);
  const v = q.get('v') || '';
  const setKey = ['demo', 'worst', 'one'].includes(P.params.data) ? P.params.data : 'demo';
  const D = window.PlixS3Data;
  const me = D.me[setKey];
  const meTag = me.tag;

  const ROUTES = { library: '../S10-library/a-pile.html', explore: '../S30-explore/a-pile.html', rank: '../S50-top-contributors/index.html', me: '../S60-me/index.html' };
  const keep = (extra = {}) => { const p = new URLSearchParams(); ['theme', 'data'].forEach((k) => q.get(k) && p.set(k, q.get(k))); if (P.guest) p.set('state', 'guest'); Object.entries(extra).forEach(([k, x]) => p.set(k, x)); return p.toString(); };
  const go = (path, extra) => P.nav(`${path}?${keep(extra)}`); // P.nav: the prototype hook (a plain page load everywhere else)

  // ---------- small builders ----------
  const avatar = (t, size, cls = '') => P.avatar(t, size, cls);
  const pts = (n) => `${num(n)} ${n === 1 ? 'pt' : 'pts'}`;
  const ptsWords = (n) => pl(n, 'point', 'points');
  const statusChip = (s) => ({
    live: `<span class="px-status px-status--live">${icon('globe')}Live</span>`,
    review: `<span class="px-status px-status--review">${icon('clock')}In review</span>`,
    'needs-fix': `<span class="px-status px-status--needs-fix">${icon('alert')}Needs a fix</span>`,
    removed: `<span class="px-status px-status--removed">${icon('prohibit')}Removed</span>`,
    hidden: `<span class="px-status px-status--hidden">${icon('eyeSlash')}Hidden</span>`,
    private: `<span class="px-status px-status--hidden s3-status--private">${icon('lock')}Private</span>`,
    waiting: `<span class="px-status px-status--waiting">${icon('cloud')}Waiting to publish</span>`
  }[s] || '');
  const statusWords = { live: 'Live', review: 'In review', 'needs-fix': 'Needs a fix', removed: 'Removed', hidden: 'Hidden', private: 'Private', waiting: 'Waiting to publish' };
  const thumb = (r) => { window.PlixPages.register(r.id, Object.assign({ code: r.spec.code }, r.spec)); return `<span class="s3-thumb" aria-hidden="true">${P.paper(r.id, 0, 'paper--s')}</span>`; };
  const sec = (label, first) => `<h2 class="s3-sec ${first ? 's3-sec--first' : ''}">${esc(label)}</h2>`;
  const setRow = (o) => {
    const el = o.sw !== undefined ? 'label' : 'button';
    const end = (o.value ? `<span>${esc(o.value)}</span>` : '') + (o.dot ? '<span class="px-badge px-badge--dot px-badge--inline" aria-hidden="true"></span>' : '') +
      (o.sw !== undefined ? `<span style="display:inline-grid">${sw(o.sw, o.label)}</span>` : '') + (o.chev ? icon('chev') : '') + (o.out ? icon('openOut') : '');
    return `<${el}${el === 'button' ? ' type="button"' : ''} class="px-set ${o.icon ? 'px-set--lead' : ''} ${o.danger ? 'px-set--danger' : ''} px-sl ${el === 'button' ? 'px-focusable' : ''}"${o.note ? ` data-note="${esc(o.note)}"` : ''}${o.go ? ` data-go="${esc(o.go)}"` : ''}${o.aria ? ` aria-label="${esc(o.aria)}"` : ''}>` +
      `${o.icon ? icon(o.icon) : ''}<span class="px-set__text"><span class="px-set__label">${esc(o.label)}</span>${o.helper ? `<span class="px-set__helper">${esc(o.helper)}</span>` : ''}</span><span class="px-set__end">${end}</span></${el}>`;
  };
  const sw = (on, label) => `<span class="px-switch"><input type="checkbox" role="switch" class="px-switch__input"${on ? ' checked' : ''} aria-label="${esc(label)}"><span class="px-switch__track"></span><span class="px-switch__thumb">${icon('tick')}</span></span>`;
  const radio = (name, label, checked, o = {}) => `<label class="px-check"><input type="radio" class="px-check__input" name="${name}"${checked ? ' checked' : ''}${o.disabled ? ' disabled' : ''}><span class="px-check__box px-check__box--radio"></span><span class="px-check__text"><span>${esc(label)}</span>${o.helper ? `<span class="px-check__helper">${esc(o.helper)}</span>` : ''}</span></label>`;
  const field = (label, o = {}) => {
    const cls = o.cls || '';
    const helper = o.helper ? `<span class="px-field__helper"${o.hid ? ` id="${o.hid}"` : ''}>${o.helperIcon ? icon(o.helperIcon) : ''}<span>${esc(o.helper)}</span></span>` : '';
    return `<label class="px-field ${cls}"><span class="px-field__label">${esc(label)}</span><span class="px-field__box">${o.prefix ? `<span class="px-field__prefix">${esc(o.prefix)}</span>` : ''}<input value="${esc(o.value || '')}" placeholder="${esc(o.ph || '')}"${o.disabled ? ' disabled' : ''}${cls.includes('is-error') ? ' aria-invalid="true"' : ''}${o.hid ? ` aria-describedby="${o.hid}"` : ''} autocomplete="off" spellcheck="false"></span>${helper}</label>`;
  };
  const progress = (pct, label, value, cls = '') => `<div class="px-progress ${cls}"><div class="px-progress__bar" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${Math.round(pct)}" aria-label="${esc(label)}"><i style="--value:${pct}%"></i></div>` +
    `<span class="px-progress__label"><span>${esc(label)}</span>${value ? `<span class="px-progress__value">${esc(value)}</span>` : ''}</span></div>`;
  const btn = (kind, label, o = {}) => `<button type="button" class="px-btn px-btn--${kind} ${o.block ? 'px-btn--block' : ''} px-sl px-focusable ${o.cls || ''}"${o.note ? ` data-note="${esc(o.note)}"` : ''}${o.go ? ` data-go="${esc(o.go)}"` : ''}${o.disabled ? ' disabled' : ''}${o.attrs || ''}>${o.icon ? icon(o.icon) : ''}${esc(label)}</button>`;
  const appbar = (o) => `<div class="app-bar"><div class="px-appbar">${o.back ? `<button class="px-iconbtn px-sl px-focusable" aria-label="${esc(o.back)}" data-back>${icon('back')}</button>` : ''}<h2 class="px-appbar__title ${o.fade ? 't-fade' : ''}"${o.fade ? ' aria-hidden="true"' : ''}>${esc(o.title || '')}</h2>${o.actions ? `<div class="px-appbar__actions">${o.actions}</div>` : ''}</div></div>`;
  const iconBtn = (ic, label, attrs = '') => `<button class="px-iconbtn px-sl px-focusable" aria-label="${esc(label)}"${attrs}>${icon(ic)}</button>`;
  const empty = (artId, head, body, actions = '', compact = true) => `<div class="px-empty ${compact ? 'px-empty--compact' : ''} s3-state">${artId ? (artId.startsWith('<') ? artId : P.art(artId)) : ''}<p class="px-empty__head">${esc(head)}</p>${body ? `<p class="px-empty__body">${esc(body)}</p>` : ''}${actions ? `<div class="px-empty__actions">${actions}</div>` : ''}</div>`;
  const errorState = (head) => empty('', head, 'Check your connection, then try again.', btn('outlined', 'Retry', { icon: 'refresh', note: 'Retry' }));

  // a 05b app icon composite (Ship Six) or the default Plix icon
  const ICONS = [
    { k: 'plix', name: 'Plix', src: '../../../03_Brand_Identity/shared/brand/logo/app-icon/play-store-icon-512.png' },
    { k: 'peek', name: 'Peek', src: '../../../05b_Illustration/app-icons/v3-tag/svg/01-peek-composite.svg', total: 'published', need: 1, earn: (n) => `Earn this icon by publishing ${pl(n, 'resource', 'resources')}.`, of: (a, b) => `${num(a)} of ${num(b)} published`, reason: 'Your first resource is live' },
    { k: 'blep', name: 'Blep', src: '../../../05b_Illustration/app-icons/v3-tag/svg/02-blep-composite.svg', total: 'helped', need: 5, earn: (n) => `Earn this icon by helping ${pl(n, 'student', 'students')}.`, of: (a, b) => `${num(a)} of ${num(b)} students`, reason: "You've helped 5 students" },
    { k: 'wink', name: 'Wink', src: '../../../05b_Illustration/app-icons/v1-flat/svg/03-wink-composite.svg', total: 'sent', need: 5, earn: (n) => `Earn this icon by sending ${pl(n, 'file', 'files')}.`, of: (a, b) => `${num(a)} of ${num(b)} files`, reason: "You've sent 5 files" },
    { k: 'dogear', name: 'Dog-ear', src: '../../../05b_Illustration/app-icons/v3-tag/svg/04-dogear-composite.svg', total: 'published', need: 10, earn: (n) => `Earn this icon by publishing ${pl(n, 'resource', 'resources')}.`, of: (a, b) => `${num(a)} of ${num(b)} published`, reason: "You've published 10 resources" },
    { k: 'chill', name: 'Chill', src: '../../../05b_Illustration/app-icons/v3-tag/svg/05-chill-composite.svg', total: 'pages', need: 100, earn: (n) => `Earn this icon by scanning ${pl(n, 'page', 'pages')}.`, of: (a, b) => `${num(a)} of ${num(b)} pages`, reason: "You've scanned 100 pages" },
    { k: 'aww', name: 'Aww', src: '../../../05b_Illustration/app-icons/v3-tag/svg/06-aww-composite.svg', total: 'helped', need: 100, earn: (n) => `Earn this icon by helping ${pl(n, 'student', 'students')}.`, of: (a, b) => `${num(a)} of ${num(b)} students`, reason: "You've helped 100 students" }
  ];
  const totals = D.totals[setKey];

  // ---------- 05b -slot art + the live Tag: core P.slotArt / P.sizeSlots (one rule for every slice, merged 2026-11-06) ----------
  const slotArt = (id, tag, cls = '') => P.slotArt(id, tag, `s3-slot ${cls}`);
  const sizeSlots = () => P.sizeSlots();

  // ---------- nav ----------
  // The tab (rank / me / none), the Me dot, the Tag on Me, tab routing and the dock are core P.mount options now (merged 2026-11-06).

  function wire() {
    document.querySelectorAll('[data-go]').forEach((b) => b.addEventListener('click', (e) => { e.preventDefault(); const [path, extra] = b.dataset.go.split('?'); go(path, Object.fromEntries(new URLSearchParams(extra || ''))); }));
    document.querySelectorAll('[data-dismiss-overlay]').forEach((b) => b.addEventListener('click', (e) => { if (e.target === b || b.tagName === 'BUTTON') document.querySelector('.app-overlay')?.remove(); }));
  }

  function mount(cfg) {
    if (q.get('fs') === '130') document.documentElement.classList.add('plix-font-scale-130');
    P.mount({
      screen: cfg.screen, dir: 'a', render: cfg.render,
      // Every slice-3 tab screen ends its content above the nav band: a dock takes the body's last grid row (empty, or holding the pinned row on S50).
      nav: cfg.nav || null, me: meTag, medot: cfg.medot, pushed: cfg.pushed, dock: cfg.pinned || (cfg.nav ? true : undefined), fit: 'whole',
      after: () => {
        if (cfg.overlay) document.body.insertAdjacentHTML('beforeend', cfg.overlay);
        if (cfg.push) document.body.insertAdjacentHTML('beforeend', pushCard(cfg.push));
        document.querySelectorAll('[data-back]').forEach((b) => b.addEventListener('click', () => (cfg.back && !P.proto ? go(cfg.back) : P.back())));
        wire();
        cfg.after?.();
        sizeSlots();
      }
    });
  }

  // ---------- review framing: core fitFrame's 'whole' mode (app.js refineWhole, merged 2026-11-06) ----------

  // a push: the shared heads-up (core P.notif, merge pass 2), so every push frame reads as system UI; p.large is an image src or a Tag
  const pushCard = (p) => `<div class="app-headsup">${P.notif({ t: p.title, b: p.body, large: p.large }, { solo: true })}</div>`;

  window.S3 = { slotArt, sizeSlots, q, v, D, me, meTag, setKey, mount, go, keep, ROUTES, avatar, pts, ptsWords, statusChip, statusWords, thumb, sec, setRow, sw, radio, field, progress, btn, appbar, iconBtn, empty, errorState, ICONS, totals, pushCard };
})();

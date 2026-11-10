/* Plix Phase 06 · Slice 1 · shared shell and builders for S01–S06, SYS-perm, S20–S22, T1, S40, S41, T2. New file.
   Loads after ../icons.js, ../data.js, ../pages.js, ../nav.js, ../app.js, ../common.js and ../pile.js (the Slice 1 glyphs and Tag emoji are core since the merge pass).
   Reuses window.P (formatting, Tags, pages, art) and PlixNav without changing them. Every frame is a static design.
   URL params: theme=light|dark · v=<variant> (each screen's states) · data=demo|worst.
   Demo person for this slice: the new member from the 05b art and the copy deck (@tolu, Sunflower, Butter). Made up. */
(function () {
  'use strict';
  const { esc, icon } = window.P;
  const q = new URLSearchParams(location.search);
  const v = q.get('v') || 'default';
  const theme = q.get('theme') === 'dark' ? 'dark' : 'light';
  const worst = q.get('data') === 'worst';
  const ME = { h: '@tolu', t: 'butter', e: '🐝' }; // the same @tolu as data.js people.tolu (PM 2026-11-06)
  // prototype hook: ?me=<handle>|<tag colour>|<emoji> is the Tag the student made in the prototype's S06 (boards never set it)
  if (q.get('me')) { const [h, t, e] = q.get('me').split('|'); if (h && t && e) Object.assign(ME, { h: h.startsWith('@') ? h : `@${h}`, t, e }); }
  const ROOT = '..'; // every slice-1 screen lives one folder below UI_Screens

  const statusBar = () => `<div class="app-status" aria-hidden="true"><span class="plix-num">9:30</span><span class="app-status__icons">
    <svg viewBox="0 0 16 16"><path d="M8 13.5 1.2 6.3a9.6 9.6 0 0 1 13.6 0Z" fill="currentColor"/></svg>
    <svg viewBox="0 0 16 16"><path d="M14.5 2v12H2.5Z" fill="currentColor"/></svg>
    <svg viewBox="0 0 16 16"><rect x="4.5" y="1.5" width="7" height="13" rx="1.5" fill="none" stroke="currentColor"/><rect x="6" y="5" width="4" height="8" rx=".5" fill="currentColor"/></svg></span></div>`;

  // ---------- builders (DS markup, as in the docs site) ----------
  const btn = (label, kind = 'filled', o = {}) => `<button type="button" class="px-btn px-btn--${kind} ${o.block ? 'px-btn--block' : ''} px-sl px-focusable ${o.cls || ''}"${o.disabled ? ' disabled' : ''}${o.aria ? ` aria-label="${esc(o.aria)}"` : ''}>${o.spin ? '<span class="px-spin" aria-hidden="true"></span>' : o.img ? `<img class="s1-btnimg" src="${o.img}" alt="">` : o.icon ? icon(o.icon) : ''}${o.spin && o.hideLabel ? `<span class="vh">${esc(label)}</span>` : esc(label)}</button>`;
  const ib = (ic, label, cls = '') => `<button type="button" class="px-iconbtn px-sl px-focusable ${cls}" aria-label="${esc(label)}">${icon(ic)}</button>`;
  const chip = (label, sel = false, o = {}) => `<button type="button" class="px-chip px-sl px-focusable ${o.cls || ''}" aria-pressed="${sel}"${o.disabled ? ' aria-disabled="true"' : ''}>${sel ? icon('tick') : o.lead ? icon(o.lead) : ''}<span dir="auto">${esc(label)}</span></button>`;
  const field = (label, o = {}) => {
    const helper = o.helper ? `<span class="px-field__helper" id="${o.id || 'f'}-h" ${o.live ? 'aria-live="polite"' : ''}>${o.spin ? '<span class="px-spinner" aria-hidden="true"></span>' : o.helperIcon ? icon(o.helperIcon) : ''}<span>${o.helperHtml || esc(o.helper)}</span></span>` : '';
    return `<label class="px-field ${o.cls || ''}"><span class="px-field__label">${esc(label)}${o.req ? ' <span class="s1-req">· Required</span>' : ''}</span>
      <span class="px-field__box">${o.icon ? icon(o.icon) : ''}${o.prefix ? `<span class="px-field__prefix">${esc(o.prefix)}</span>` : ''}<input dir="auto" value="${esc(o.value || '')}" placeholder="${esc(o.ph || '')}"${o.helper ? ` aria-describedby="${o.id || 'f'}-h"` : ''}${(o.cls || '').includes('is-error') ? ' aria-invalid="true"' : ''}${o.disabled ? ' disabled' : ''}></span>${helper}</label>`;
  };
  const dropdown = (label, value, o = {}) => `<div class="px-field ${o.cls || ''}"><span class="px-field__label">${esc(label)}${o.req ? ' <span class="s1-req">· Required</span>' : ''}</span>
    <button type="button" class="px-field__box px-focusable" aria-haspopup="listbox" aria-expanded="false"${o.disabled ? ' disabled' : ''}><span class="px-field__value ${value ? '' : 'is-placeholder'}" dir="auto">${esc(value || o.ph || 'Choose one')}</span>${icon('down')}</button>
    ${o.helper ? `<span class="px-field__helper">${o.helperIcon ? icon(o.helperIcon) : ''}<span>${esc(o.helper)}</span></span>` : ''}</div>`;
  const check = (label, o = {}) => `<label class="px-check ${o.top ? 'px-check--top' : ''} ${o.cls || ''}"><input type="${o.radio ? 'radio' : 'checkbox'}" class="px-check__input"${o.name ? ` name="${o.name}"` : ''}${o.checked ? ' checked' : ''}${o.disabled ? ' disabled' : ''}>` +
    `<span class="px-check__box${o.radio ? ' px-check__box--radio' : ''}">${o.radio ? '' : icon('tick')}</span><span class="px-check__text"><span dir="auto">${o.html || esc(label)}</span>${o.helper ? `<span class="px-check__helper">${esc(o.helper)}</span>` : ''}</span></label>`;
  const seg = (items, sel, label) => `<div class="px-seg px-seg--block" role="radiogroup" aria-label="${esc(label)}">${items.map((l, i) => `<button type="button" class="px-seg__opt px-sl px-focusable" role="radio" aria-checked="${i === sel}">${icon('tick')}<span>${esc(l)}</span></button>`).join('')}</div>`;
  const progress = (pct, label, o = {}) => `<div class="px-progress ${o.cls || ''}"><div class="px-progress__bar" role="progressbar" aria-valuemin="0" aria-valuemax="100"${o.indet ? '' : ` aria-valuenow="${pct}"`} aria-label="${esc(label)}"><i style="--value:${pct}%"></i></div>${o.label ? `<span class="px-progress__label"><span>${esc(o.label)}</span>${o.value ? `<span class="px-progress__value">${esc(o.value)}</span>` : ''}</span>` : ''}</div>`;
  const tagSticker = (t = ME) => `<span class="px-tag-sticker"><span class="px-tag" data-tag="${t.t}" role="img" aria-label="${esc(t.h)}, ${t.t[0].toUpperCase() + t.t.slice(1)} Tag"><span class="px-tag__emoji" aria-hidden="true">${t.e}</span><span class="px-tag__h" aria-hidden="true">${esc(t.h)}</span></span></span>`;
  const art = (name, cls = '') => window.P.art(name, cls);
  const note = (ic, html, cls = '') => `<p class="s1-note ${cls}">${icon(ic)}<span>${html}</span></p>`;
  const card = (o) => `<div class="s1-card ${o.cls || ''}" ${o.role ? `role="${o.role}"` : ''}>${o.art ? art(o.art) : icon(o.icon || 'info')}<div><p class="s1-card__title">${o.title}</p>${o.text ? `<p class="s1-card__text">${o.text}</p>` : ''}${o.action ? `<button type="button" class="px-btn px-btn--text px-sl px-focusable">${esc(o.action)}</button>` : ''}</div></div>`;

  // ---------- shells ----------
  // Full-screen task (nav hidden): status bar, a scroll body and an optional footer, then the gesture handle.
  function screen(cfg) {
    base(cfg);
    document.body.innerHTML = `${statusBar()}<main class="app-main"><div class="s1-main">${cfg.top || ''}<div class="s1-scroll" data-fold tabindex="-1">${cfg.body}</div>${cfg.foot ? `<div class="s1-foot">${cfg.foot}</div>` : ''}</div>${cfg.over || ''}</main><div class="s1-gesture app-gesture" aria-hidden="true"><i></i></div>`;
    finish(cfg);
  }
  // A sheet over the screen it opened from. The backdrop is that real screen (same theme), dimmed by the 32 % scrim. Nav stays under the sheet.
  function sheet(cfg) {
    base(cfg);
    // the prototype shows the live screen behind the sheet (the page is transparent), so it skips the static backdrop
    const bd = cfg.backdrop && !window.P.proto ? `<iframe class="s1-backdrop" src="${cfg.backdrop}${cfg.backdrop.includes('?') ? '&' : '?'}theme=${theme}" tabindex="-1" aria-hidden="true" title=""></iframe>` : '';
    const top = `<div class="s1-sheet__top"><div class="px-sheet__handle" aria-hidden="true"></div>${cfg.head || ''}</div>`;
    const inner = cfg.full ? `${cfg.fullhead}<div class="s1-sheet__body" data-fold tabindex="-1">${cfg.body}</div>` : `${top}<div class="s1-sheet__body" data-fold tabindex="-1">${cfg.body}</div>`;
    document.body.style.display = 'block';
    document.body.innerHTML = `${bd}<div class="s1-scrim px-scrim" aria-hidden="true"></div>
      <div class="s1-sheetwrap ${cfg.full ? 'is-full' : ''}"><section class="px-sheet" role="dialog" aria-modal="true" aria-label="${esc(cfg.label)}">${inner}${cfg.foot ? `<div class="s1-sheet__foot">${cfg.foot}</div>` : ''}</section></div>${cfg.over || ''}`;
    finish(cfg);
  }
  // A tab screen with the nav (T1 on S12): status bar, scroll, Scan, the shared nav.
  function tabScreen(cfg) {
    base(cfg);
    const ctx = { guest: cfg.guest, icon, num: window.P.num, badge: window.P.badge, me: cfg.me || ME, libraryBadge: 0 };
    document.body.innerHTML = `${statusBar()}<main class="app-main"><div class="scroll" data-fold tabindex="-1">${cfg.body}</div>${cfg.fab ? window.PlixNav.fab(cfg.fab[0], cfg.fab[1], cfg.fab[2], ctx) : ''}${cfg.over || ''}</main>${window.PlixNav.bottom(cfg.active || 'library', ctx)}`;
    finish(cfg);
  }

  // 1.3x text (Android font scale) as a stress state: ?scale=130
  function base(cfg) {
    document.body.classList.add('px-surface', 'app', 's1-static');
    if (q.get('scale') === '130') document.body.classList.add('plix-font-scale-130');
    document.body.dataset.screen = cfg.screen;
  }
  // the fold rule, coverCut and the scroll-to-target helper are core (app.js P.fold / P.coverCut / P.scrollToTarget, merged 2026-11-06)
  const { fold, coverCut, scrollToTarget } = window.P;
  async function finish(cfg) {
    cfg.after?.();
    window.PlixPages?.hydrate();
    window.P.untile?.();
    await document.fonts.ready;
    await (window.P.artReady || Promise.resolve());
    await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)));
    // a state whose point is further down opens scrolled to it (a block start, so nothing is cut at the top)
    if (cfg.scrollTo) scrollToTarget(cfg.scrollTo);
    fold(!!cfg.noFold); // S40: the next field runs under the sticky footer as a scroll cue (inspector #21)
    await coverCut();
    // a line on the footer / header only when content really runs under it
    document.querySelectorAll('[data-fold]').forEach((sc) => {
      const over = sc.scrollHeight > sc.clientHeight + 1;
      sc.parentElement.querySelector(':scope > .s1-foot, :scope > .s1-sheet__foot')?.classList.toggle('is-over', over);
      sc.parentElement.parentElement.querySelector('.s1-sheet__foot')?.classList.toggle('is-over', over);
    });
    // content leaves through a soft edge, never a hard cut across glyphs: top once scrolled, bottom while more is below
    document.querySelectorAll('.s1-scroll').forEach((sc) => {
      const edge = () => {
        sc.style.setProperty('--s1-fade-top', sc.scrollTop > 1 ? 'var(--plix-space-6)' : '0px');
        sc.style.setProperty('--s1-fade-bot', sc.scrollTop + sc.clientHeight < sc.scrollHeight - 1 ? 'var(--plix-space-6)' : '0px');
      };
      sc.addEventListener('scroll', edge, { passive: true }); edge();
    });
    await cfg.done?.();
    window.__s1Ready = true;
    // a board frame that asks for a fit (?fit=&fid=) gets one, like every core frame: the fold above already keeps every line whole at this height
    if (q.get('fit') && q.get('fid')) {
      const sc = document.querySelector('[data-fold]');
      window.__plixFit = { h: innerHeight, s: sc ? sc.scrollTop : 0, fold: true };
      parent.postMessage({ plixFit: window.__plixFit, id: q.get('fid') }, '*');
    }
  }


  window.S1 = { v, theme, worst, ME, ROOT, q, btn, ib, chip, field, dropdown, check, seg, progress, tagSticker, art, note, card, screen, sheet, tabScreen, statusBar, fold };
})();

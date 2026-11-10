/* Plix Phase 06 · Slice 4 shell on top of P (_shared/app.js) and S3 (slice-3/s3.js). Never edits core files.
   - S4.admin(): an admin screen, pushed from Me (Me tab lit, Back), with an overlay and a held snackbar for review frames.
   - Builders for the dense admin list: items, chips, the takedown timer, grey fact boxes, warning lines, sheets and dialogs.
   - The ways in: system-UI grounds (labelled, never Google's own chrome) and notifications as Plix fills them.
   URL: the core params (theme, state, data, fit, fid) plus v=<variant>, tab=<tab> and k=<push type>. Demo data only. */
(function () {
  'use strict';
  const { esc, icon, num, pl } = P;
  const D = window.PlixS4Data;
  const q = S3.q, v = S3.v, set = S3.setKey;
  const tab = q.get('tab') || '';
  const offline = P.offline, loading = P.loading, failed = P.failed, empty = P.params.state === 'empty';

  // ---------- mount ----------
  function admin(cfg) {
    S3.mount({
      screen: cfg.screen, nav: 'me', pushed: true, back: cfg.back || '../A00-review/index.html', overlay: cfg.overlay, render: cfg.render,
      after: () => {
        cfg.after?.();
        if (cfg.snack) P.snackbar(cfg.snack[0], (cfg.snack[1] || []).map((label) => ({ label })), { ms: 600000 });
        const tidy = () => { focus(); trim(); orphans(); if (cfg.overlay && /px-sheet/.test(cfg.overlay)) cover(); };
        if (P.params.fit || q.get('fit') || q.get('focus')) { [400, 1000, 1800].forEach((ms) => setTimeout(tidy, ms)); addEventListener('resize', () => setTimeout(tidy, 80)); }
      }
    });
  }
  // ?focus=<id>: the frame opens with that item's top edge just under the app bar and tabs (they stay put; the list scrolls under them)
  function focus() {
    const id = q.get('focus'), el = id && document.getElementById(id), sc = document.querySelector('.app-main .scroll'); if (!el || !sc) return;
    const heads = [...sc.querySelectorAll('.px-appbar, .app-tabs')].map((e) => e.getBoundingClientRect().bottom);
    sc.scrollTop += el.getBoundingClientRect().top - Math.max(sc.getBoundingClientRect().top, ...heads);
    sc.dispatchEvent(new Event('scroll'));
  }
  // Review frames show whole items only: an item that would run under the snackbar or past the frame's last row is left out
  // (visibility only, layout unchanged), the same rule as Slice 2's at-rest frames.
  function trim() {
    const sc = document.querySelector('.app-main .scroll'); if (!sc) return;
    const items = sc.querySelectorAll('.s4-item, .s4-alist > li, .s4-ledger > li, .s3-group > li, .s3-group > .px-set, .s4-foot');
    items.forEach((el) => { el.style.visibility = ''; });
    const snack = document.querySelector('.app-snack');
    const end = sc.getBoundingClientRect().bottom, limit = snack ? Math.min(end, snack.getBoundingClientRect().top - 8) : end;
    const head = Math.max(sc.getBoundingClientRect().top, ...[...sc.querySelectorAll('.px-appbar, .app-tabs')].map((e) => e.getBoundingClientRect().bottom));
    if (sc.scrollTop > 0) items.forEach((el) => { if ((el.firstElementChild || el).getBoundingClientRect().top < head - 0.5) el.style.visibility = 'hidden'; }); // scrolled: an item partly under the bars goes too
    items.forEach((el) => { const r = el.getBoundingClientRect(), ink = el.matches('.s4-item') ? el.lastElementChild.getBoundingClientRect().bottom : r.bottom - 4; if (ink > limit + 0.5 && r.top < end) el.style.visibility = 'hidden'; });
  }
  // a section heading never stands alone: if its first row is left out, so is the heading
  function orphans() {
    document.querySelectorAll('.app-main .scroll .s3-sec').forEach((h) => {
      h.style.visibility = '';
      const first = h.nextElementSibling && h.nextElementSibling.querySelector('li, .px-set');
      if (first && first.style.visibility === 'hidden') h.style.visibility = 'hidden';
    });
  }
  // A sheet's top edge never slices a button, chip, thumbnail or line of the screen behind it: the sheet grows up to the next gap.
  function cover() {
    const sh = document.querySelector('.app-overlay .px-sheet'); if (!sh) return;
    sh.style.minHeight = '';
    const SEL = '.px-btn, .px-status, .px-tag, .px-tab, .px-seg, .s3-thumb, .px-avatar, .px-iconbtn, .s4-box, p, h1, h2, .px-row__title, .px-row__meta, .s4-item__meta, .px-set';
    const els = [...document.querySelectorAll('.app-main .scroll')].flatMap((sc) => [...sc.querySelectorAll(SEL)]);
    for (let k = 0; k < 8; k++) {
      const top = sh.getBoundingClientRect().top;
      const cut = els.map((e) => e.getBoundingClientRect()).filter((r) => r.height > 0 && r.height < 160 && r.top < top - 1 && r.bottom > top + 1);
      if (!cut.length) break;
      const want = sh.getBoundingClientRect().bottom - (Math.min(...cut.map((r) => r.top)) - 8), room = sh.parentElement.getBoundingClientRect().height - 8;
      sh.style.minHeight = `${Math.min(want, room)}px`;
      if (want > room) break;
    }
  }
  // what is waiting, for A00 and the Review row on Me. Counts are items (resources, handles, names), so A00 adds up to the A02 tabs.
  // v=soon puts the open takedown at 5 h (the warning step) for review.
  const waiting = (s = set) => {
    const open = D.resources[s].filter((g) => g.kind === 'takedown' && g.status !== 'hidden');
    const due = (v === 'soon' || q.get('due') === 'soon') && open.length ? 5 : open.length ? Math.min(...open.map((g) => g.due)) : null;
    const n = { queue: D.queueTotal[s], reports: D.resources[s].length + D.people[s].length, flagged: D.audit[s].filter((a) => a.flag).length, names: D.notListed[s].length, due };
    n.total = n.queue + n.reports + n.flagged + n.names;
    return n;
  };
  // a settings row whose helper can carry a status chip (S3.setRow escapes its helper)
  const setRow = (o) => S3.setRow(Object.assign({}, o, { helper: o.helper || (o.urgent ? '\u2063' : '') })).replace('<span class="px-set__helper">\u2063</span>', `<span class="s4-set-urgent">${o.urgent || ''}</span>`)
    .replace(/(<span class="px-set__helper">[^<]*<\/span>)/, `$1${o.helper && o.urgent ? `<span class="s4-set-urgent">${o.urgent}</span>` : ''}`);
  // on a borrowed screen (S60) scrolled by the core fit: a row or line the app bar slices to a sliver is left out (visibility only), so the frame starts on whole rows
  function clipTop() {
    const run = () => {
      const sc = document.querySelector('.app-main .scroll'), b = document.querySelector('.px-appbar'); if (!sc || !b) return;
      const top = b.getBoundingClientRect().bottom;
      sc.querySelectorAll('.s3-group > li, .s3-group > .px-set, .px-stats, .s3-sec, .px-profile > *').forEach((el) => {
        el.style.visibility = ''; const r = el.getBoundingClientRect();
        if (sc.scrollTop > 0 && r.top < top - 0.5 && r.bottom > top + 0.5 && r.bottom - top < r.height / 2) el.style.visibility = 'hidden'; // a sliver goes; a row that's mostly in view stays
      });
    };
    [400, 1000, 1800].forEach((ms) => setTimeout(run, ms)); addEventListener('resize', () => setTimeout(run, 80));
  }
  const bar = (title, back = 'Back to Review', actions = '') => S3.appbar({ back, title, actions });

  // ---------- builders ----------
  const chip = (cls, ic, words) => `<span class="px-status ${cls}">${icon(ic)}${esc(words)}</span>`;
  // the 48 h takedown timer: neutral with time to spare, warning at 6 h or less, error once it's late. Icon + words always.
  const due = (h) => h < 0 ? chip('px-status--removed', 'timer', `Overdue by ${h === -1 ? '1 hour' : `${-h} hours`}`)
    : h <= 6 ? chip('px-status--review', 'timer', `Hide within ${h} h`) : chip('', 'timer', `Hide within ${h} h`);
  // review waiting time: past the 24 h promise ("Usually within 24 h") it turns to warning
  // the takedown clock as one line, for A00 and the Review row on Me: plain words with time to spare, a warning chip at 6 h or less, an error chip once late
  const dueWords = (h) => h < 0 ? `A takedown is overdue by ${h === -1 ? '1 hour' : `${-h} hours`}` : `A takedown is due in ${h} h`;
  const urgent = (h) => h > 6 ? '' : chip(h < 0 ? 'px-status--removed' : 'px-status--review', 'timer', dueWords(h));
  const waited = (w) => /day/.test(w) ? chip('px-status--review', 'clock', `Waiting ${w}`) : chip('', 'clock', `Waiting ${w}`);
  const flag = (words) => `<p class="s4-flag">${icon('sealWarn')}<span>${esc(words).replace(/(@[^\s’']+)/g, '<bdi>$1</bdi>')}</span></p>`; // a handle is isolated, so an RTL handle never flips the line
  const ord = (n) => ['', '1st', '2nd', '3rd'][n] || `${n}th`;
  const btn = (kind, label, o = {}) => S3.btn(kind, label, Object.assign({ disabled: offline }, o));

  // o.quoted: a typed name in curly quotes; the name is isolated so an RTL name never mirrors the quotes. o.audit: who did what, when.
  const item = (o) => `<li class="s4-item"${o.id ? ` id="${esc(o.id)}"` : ''}${o.label ? ` aria-label="${esc(o.label)}"` : ''}>
      <div class="s4-item__top">${o.lead || '<span></span>'}<div class="s4-item__body">${o.chips ? `<div class="s4-chips">${o.chips}</div>` : ''}
        ${o.quoted ? `<p class="s4-item__title">“<bdi>${esc(o.title)}</bdi>”</p>` : `<p class="s4-item__title" dir="auto">${esc(o.title)}</p>`}${(o.meta || []).map((m) => `<p class="s4-item__meta" dir="auto">${m}</p>`).join('')}${o.by || ''}${o.flag || ''}${o.audit || ''}</div>
        ${o.more ? S3.iconBtn('more', `More for ${o.title}`, ' data-more') : '<span></span>'}</div>
      ${o.extra ? `<div class="s4-indent">${o.extra}</div>` : ''}
      ${o.acts ? `<div class="s4-indent s4-acts app-ink-acts">${o.acts}</div>` : ''}</li>`;
  // the audit trail on anything an admin changed: who (the admin's handle), when (relative, then the date). The demo's "now" is Thu 5 Nov, 9:42.
  const NOW = 'Thu 5 Nov, 9:42';
  const auditWords = (what, o = {}) => `${what} by ${S3.meTag.h} · ${o.rel || 'just now'} · ${o.at || NOW}${o.tail ? ` · ${o.tail}` : ''}`;
  const audit = (what, o = {}) => `<p class="s4-audit" dir="auto">${icon('userCheck')}<span>${esc(auditWords(what, o))}</span></p>`;
  const by = (t, words) => `<div class="s4-by">${P.tag(t)}${words ? `<span>${esc(words)}</span>` : ''}</div>`;
  const kv = (rows) => `<dl class="s4-kv">${rows.map(([k, val]) => `<dt>${esc(k)}</dt><dd dir="auto">${val}</dd>`).join('')}</dl>`;

  const banner = (msg) => `<div class="px-banner px-banner--offline app-banner" role="status">${icon('offline')}<span class="px-banner__msg">${esc(msg)}</span></div>`;
  const skel = (n = 3) => `<div aria-hidden="true">${`<div class="s4-skel-row"><span class="px-skel app-skel-page"></span><span class="px-skel-stack"><span class="px-skel px-skel--title app-skel-w80"></span><span class="px-skel px-skel--line app-skel-w40"></span><span class="s4-skel-btns"><span class="px-skel"></span><span class="px-skel"></span></span></span></div>`.repeat(n)}</div><p class="px-vh" role="status">Loading</p>`;

  // ---------- overlays ----------
  const sheet = (o) => `<div class="app-overlay app-overlay--scrim app-overlay--bottom"><div class="px-sheet s4-sheet" role="dialog" aria-modal="true" aria-labelledby="sh-t">
      <div class="px-sheet__handle" aria-hidden="true"></div><p class="px-sheet__title" id="sh-t" dir="auto">${esc(o.title)}</p>${o.text ? `<p class="px-sheet__text" dir="auto">${o.text}</p>` : ''}
      ${o.body || ''}<div class="s4-sheet-acts">${o.acts}</div></div></div>`;
  const dialog = (o) => `<div class="app-overlay app-overlay--scrim app-overlay--center"><div class="px-dialog-scrim"><div class="px-dialog" role="alertdialog" aria-modal="true" aria-labelledby="dlg-t" aria-describedby="dlg-b">
      <p class="px-dialog__title" id="dlg-t" dir="auto">${esc(o.title)}</p><p class="px-dialog__body" id="dlg-b" dir="auto">${esc(o.body)}</p>${o.field || ''}
      <div class="px-dialog__actions">${S3.btn('text', 'Cancel', { attrs: ' data-dismiss-overlay data-autofocus' })}${o.act}</div></div></div></div>`;
  const conseq = (rows) => `<ul class="s4-conseq">${rows.map(([ic, words, warn]) => `<li${warn ? ' class="is-warn"' : ''}>${icon(ic)}<span dir="auto">${esc(words)}</span></li>`).join('')}</ul>`;
  // the message the publisher reads, as an editable field: the admin can make it specific before sending
  const sees = (words) => `<div class="px-field s4-sees-field"><span class="px-field__label" id="sees-l">What they see</span><div class="px-field__box s4-area" role="textbox" aria-multiline="true" aria-labelledby="sees-l" tabindex="0" dir="auto">${esc(words)}</div></div>`;
  const dropdown = (label, value) => `<div class="px-field"><span class="px-field__label">${esc(label)}</span><button type="button" class="px-field__box px-focusable" aria-haspopup="listbox"><span class="px-field__value" dir="auto">${esc(value)}</span>${icon('down')}</button></div>`;

  // ---------- ways in ----------
  const { sysLabel, notif } = P; // system UI ground and the notification card are core since merge pass 2
  const ART = '../../../05b_Illustration/app-icons/v3-tag/svg/';

  window.S4 = { D, q, v, set, tab, waiting, setRow, clipTop, offline, loading, failed, empty, admin, bar, chip, due, dueWords, urgent, waited, NOW, audit, auditWords, flag, ord, btn, item, by, kv, banner, skel, sheet, dialog, conseq, sees, dropdown, sysLabel, notif, ART };
})();

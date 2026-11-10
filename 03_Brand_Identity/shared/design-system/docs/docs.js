/* Plix design-system docs: runtime. Router, search, theme, shared component markup and the page building blocks.
   Data comes only from docs-data.js (generated from tokens.json by build-docs.mjs). Component markup uses only
   the .px-* classes from css/components.css; nothing here restyles a component. */
(function () {
  'use strict';
  const D = window.PLIX_DOCS;
  if (!D) { document.getElementById('doc').innerHTML = '<p class="lede">docs-data.js is missing. Run <code>node docs/build-docs.mjs</code>.</p>'; return; }
  const T = D.tokens, R = D.resolved;
  const CSSV = new Set(D.cssVars);
  const ART = '../../../../05b_Illustration/svg/';
  const ILL = new Set(D.illustrations);

  // ---------- small helpers ----------
  // counts: grouped digits + real plural rules (craft pass: never "1 students" or "99999")
  const NF = new Intl.NumberFormat('en'), PR = new Intl.PluralRules('en');
  const fmt = (n) => (typeof n === 'number' ? NF.format(n) : String(n));
  const pl = (n, one, other) => (PR.select(Number(n)) === 'one' ? one : other);
  const cn = (n, one, other) => `${fmt(n)} ${pl(n, one, other)}`;
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
  const svg = (set, name) => {
    const s = D.icons[set] && D.icons[set][name];
    if (!s) { console.warn('missing icon', set, name); return ''; }
    return s.replace('<svg ', '<svg aria-hidden="true" focusable="false" ');
  };
  // v0.2.2: the app icon library is Phosphor (icons.md §4). ph(key) draws a Phosphor key (key + 'Fill' for the Fill weight).
  // hz() keeps its Hugeicons names for the existing pages but draws the Phosphor equivalent wherever icons.md §4 has one;
  // the few with no §4 key yet fall back to the retired Hugeicons glyph (listed in HANDOFF). nv() / cu() are history.
  const ph = (k) => svg('ph', k);
  const HZ2PH = { Tick02: 'tick', ArrowDown01: 'down', Cancel01: 'close', Search01: 'search', AlertCircle: 'alert', Alert02: 'alert', MoreVertical: 'more',
    Download04: 'download', Bookmark02: 'bookmark', Share08: 'share', ArrowRight01: 'chev', Globe02: 'globe', Clock01: 'clock', Upload04: 'publish',
    InformationCircle: 'info', FileImport: 'fileImport', Folder01: 'folder', FileQuestionMark: 'pq', Note01: 'note', Files02: 'files', University: 'uni',
    CloudUpload: 'cloud', ArrowLeft02: 'back', Refresh: 'refresh', FolderAdd: 'folderAdd', ArrowUpDown: 'sort', PencilEdit02: 'rename', Delete02: 'del',
    Book02: 'book', BookOpen01: 'subject', WifiOff01: 'offline', FileExport: 'export', FolderMoveTo: 'move', Mortarboard02: 'uni',
    Scan: 'scan', Send: 'send', ViewOff: 'hidden', File01: 'file', Flag02: 'flag', HardDrive: 'storage', Lock: 'lock', Logout01: 'signOut', Palette: 'palette',
    TextFont: 'textSize', UserBlock01: 'block', UserMultiple: 'users', Wifi01: 'wifi' };
  const hz = (n) => (HZ2PH[n] && D.icons.ph && D.icons.ph[HZ2PH[n]] ? ph(HZ2PH[n]) : svg('huge', n)), nv = (n) => svg('nav', n), cu = (n) => svg('custom', n);
  const withAnat = (svgStr, n) => (n ? svgStr.replace('<svg ', `<svg data-anat="${n}" `) : svgStr);
  const kebab = (s) => s.replace(/([a-z0-9])([A-Z])/g, '$1-$2').toLowerCase();
  const art = (id, alt = '', attrs = '') => {
    if (!ILL.has(id)) console.warn('missing illustration', id);
    return `<img data-art="${id}" src="${ART + id}.svg" alt="${esc(alt)}" ${attrs}>`;
  };
  const themeOf = (el) => { const t = el.closest('[data-theme]'); return t ? t.getAttribute('data-theme') : 'light'; };
  function syncArt(root = document) {
    root.querySelectorAll('img[data-art]').forEach((img) => {
      const want = ART + img.dataset.art + (themeOf(img) === 'dark' ? '-dark' : '') + '.svg';
      if (img.getAttribute('src') !== want) img.setAttribute('src', want);
    });
  }

  // ---------- shared component markup (css/components.css classes only) ----------
  const ui = {};
  ui.btn = (variant, label, o = {}) => {
    const cls = ['px-btn', 'px-btn--' + variant, 'px-sl', 'px-focusable', o.block ? 'px-btn--block' : '', o.cls || ''].join(' ').trim();
    const icon = o.loading ? '<span class="px-spin" aria-hidden="true"></span>' : (o.icon ? (D.icons.huge[o.icon] ? hz(o.icon) : D.icons.ph && D.icons.ph[o.icon] ? ph(o.icon) : cu(o.icon)) : '');
    const attrs = (o.disabled || (o.cls || '').includes('is-disabled') ? ' disabled' : '') + (o.loading ? ` aria-busy="true" aria-label="${esc(label)}, loading"` : '') + (o.anat ? ` data-anat="${o.anat}"` : '') + (o.attrs || '');
    return `<button type="button" class="${cls}"${attrs}>${icon}${o.labelAnat ? `<span data-anat="${o.labelAnat}">${esc(label)}</span>` : esc(label)}</button>`;
  };
  ui.tag = (t, e, h, cls = '', attrs = '') => `<span class="px-tag ${cls}" data-tag="${t}" ${attrs}><span class="px-tag__emoji" aria-hidden="true">${e}</span><span class="px-tag__h">${esc(h)}</span></span>`;
  ui.tagBtn = (t, e, h, cls = '') => `<button type="button" class="px-tag px-sl ${cls}" data-tag="${t}" aria-label="${esc(h)}, ${t[0].toUpperCase() + t.slice(1)} Tag"><span class="px-tag__emoji" aria-hidden="true">${e}</span><span class="px-tag__h">${esc(h)}</span></button>`;
  ui.avatar = (t, e, size, cls = '') => `<span class="px-avatar ${cls}" data-tag="${t}" style="--size:${size}px" aria-hidden="true">${e}</span>`;
  const pageLines = () => '<i></i><i></i><i></i><i></i><i></i><i></i>';
  ui.card = (title, meta, o = {}) => `<div${o.button ? ` role="button" tabindex="0" aria-label="${esc(title)}, ${esc(String(meta).replace(/<[^>]+>/g, ''))}"` : ''} class="px-card ${o.button ? 'px-sl px-focusable' : ''} ${o.cls || ''}"${o.anat ? ' data-anat="1"' : ''}>
      <div class="px-card__thumb"${o.anat ? ' data-anat="2"' : ''}>${o.cls && o.cls.includes('is-loading') ? '' : pageLines()}</div>
      <div class="px-card__body">${o.cls && o.cls.includes('is-loading') ? '<span class="px-skel" style="height:16px;width:80%"></span><span class="px-skel" style="height:12px;width:50%"></span>' :
        `<p class="px-card__title"${o.anat ? ' data-anat="3"' : ''}>${esc(title)}</p><p class="px-card__meta"${o.anat ? ' data-anat="4"' : ''}>${meta}</p>${o.tag ? `<span${o.anat ? ' data-anat="5"' : ''} style="display:flex">${o.tag}</span>` : ''}`}</div>
      <span class="px-card__tick">${hz('Tick02')}</span></div>`;
  // v0.2.6 nav (component.nav-capsule + nav-lens): the Liquid Glass capsule, labels under the glyphs, the Orchid glass lens. Markup only; wireNav() adds behaviour.
  //   o.badge: Library count · o.dot: Me status dot · o.force: { key: 'is-focus|is-pressed|is-tip' } · o.anat: anatomy markers
  const NAVT = [['library', 'Library', 'navLibrary'], ['explore', 'Explore', 'navExplore'], ['leaderboard', 'Leaderboard', 'navRank'], ['me', 'Me', 'navMe']];
  ui.navbar = (sel, me = null, o = {}) => {
    const A = (k) => (o.anat && k ? ` data-anat="${k}"` : '');
    return `<nav class="px-nav${o.cls ? ' ' + o.cls : ''}" role="tablist" aria-label="Main"${A(o.anat ? 1 : 0)}${o.anat ? ' data-ax="0.5"' : ''}><span class="px-nav__lens" aria-hidden="true"${A(o.anat ? 2 : 0)}></span>` + NAVT.map(([k, l, g], i) => {
      const on = k === sel, tagMe = k === 'me' && me;
      let name = l, badge = '';
      if (k === 'library' && o.badge) { name += `, ${fmt(o.badge)} new`; badge = `<span class="px-badge px-nav__badge plix-num" aria-hidden="true"${A(o.anat ? 5 : 0)}>${o.badge > R.component.badge.max ? R.component.badge.max + '+' : fmt(o.badge)}</span>`; }
      if (k === 'me' && o.dot) { name += ', new'; badge = '<span class="px-badge px-badge--dot px-nav__badge" aria-hidden="true"></span>'; }
      if (tagMe) name += `, @${me.h}`;
      const icon = tagMe ? `<span class="px-nav__me" data-tag="${me.t}"${A(o.anat ? 6 : 0)}>${me.e}</span>`
        : `<span class="px-nav__glyph"${i === 1 ? A(o.anat ? 4 : 0) : ''}>${ph(g)}</span><span class="px-nav__glyph px-nav__glyph--on"${on ? A(o.anat ? 3 : 0) : ''}>${ph(g + 'Fill')}</span>`;
      const forced = (o.force && o.force[k]) || '';
      return `<button type="button" class="px-nav__tab${forced ? ' ' + forced : ''}" role="tab" aria-selected="${on}" tabindex="${on ? 0 : -1}" data-tab="${k}" aria-label="${esc(name)}">` +
        `<span class="px-nav__icon" aria-hidden="true">${icon}${badge}</span><span class="px-nav__label" aria-hidden="true"${k === 'leaderboard' ? A(o.anat ? 8 : 0) : ''}>${l}</span><span class="px-nav__tip" aria-hidden="true">${l}</span></button>`;
    }).join('') + '</nav>';
  };
  // The glass Scan circle (component.nav-capsule.scan). gone = hidden on Leaderboard and Me (keeps its place).
  ui.fab = (gone = false, addPages = false, cls = '', anat = false) => `<button type="button" class="px-fab${gone ? ' is-gone' : ''}${cls ? ' ' + cls : ''}" aria-label="${addPages ? 'Add pages' : 'Scan'}"${anat ? ' data-anat="7"' : ''}${gone ? ' aria-hidden="true" tabindex="-1"' : ''}>${ph(addPages ? 'stack' : 'scan')}</button>`;
  // The row: the full-width capsule with Scan 12 dp above its right end, 16 dp margins. o.float pins it above the gesture band inside a phone.
  ui.navrow = (sel, me = null, o = {}) => `<div class="px-navrow${o.float ? ' px-navrow--float' : ''}">${ui.navbar(sel, me, o)}${ui.fab(!(sel === 'library' || sel === 'explore'), !!o.addPages, '', !!o.anat)}</div>`;

  // Behaviour for every .px-nav capsule under root (the web reference; Flutter: PlixNavBar). Tap selects and slides the lens;
  // a 500 ms long-press shows the name and never switches; arrow keys move between tabs; Scan hides on Leaderboard and Me.
  function wireNav(root, onSelect) {
    const HOLD = R.component['nav-capsule'].tooltip['hold-duration'], HIDE = R.component['nav-capsule'].tooltip['hide-duration'];
    let tipT = 0, hideT = 0, long = false;
    const hideTips = () => root.querySelectorAll('.px-nav__tab.is-tip').forEach((x) => x.classList.remove('is-tip'));
    const select = (cap, key) => {
      cap.querySelectorAll('.px-nav__tab').forEach((t) => { const on = t.dataset.tab === key; t.setAttribute('aria-selected', String(on)); t.tabIndex = on ? 0 : -1; });
      const row = cap.closest('.px-navrow'), scan = row && row.querySelector('.px-fab');
      if (scan) { const show = key === 'library' || key === 'explore'; scan.classList.toggle('is-gone', !show); if (show) { scan.removeAttribute('aria-hidden'); scan.tabIndex = 0; } else { scan.setAttribute('aria-hidden', 'true'); scan.tabIndex = -1; } }
      if (onSelect) onSelect(key, cap);
    };
    root.querySelectorAll('.px-nav').forEach((cap) => {
      if (!cap.querySelector(':scope > .px-nav__lens') || cap.dataset.wired) return;
      cap.dataset.wired = '1';
      cap.addEventListener('pointerdown', (e) => { const t = e.target.closest('.px-nav__tab'); if (!t) return; clearTimeout(tipT); clearTimeout(hideT); long = false; tipT = setTimeout(() => { hideTips(); t.classList.add('is-tip'); long = true; }, HOLD); });
      ['pointerup', 'pointercancel', 'pointerleave'].forEach((ev) => cap.addEventListener(ev, () => { clearTimeout(tipT); clearTimeout(hideT); hideT = setTimeout(hideTips, HIDE); }));
      cap.addEventListener('contextmenu', (e) => { if (e.target.closest('.px-nav__tab')) e.preventDefault(); });
      cap.addEventListener('click', (e) => { const t = e.target.closest('.px-nav__tab'); if (!t) return; if (long) { long = false; e.preventDefault(); return; } select(cap, t.dataset.tab); });
      cap.addEventListener('keydown', (e) => {
        const t = e.target.closest('.px-nav__tab'); const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0; if (!t || !d) return;
        e.preventDefault(); const tabs = [...cap.querySelectorAll('.px-nav__tab')]; const n = tabs[(tabs.indexOf(t) + d + tabs.length) % tabs.length];
        select(cap, n.dataset.tab); n.focus();
      });
    });
  }
  ui.navbarRetired = (sel, me = null, o = {}) => `<div class="px-nav" role="tablist" aria-label="Main"${o.anat ? ' data-anat="1" data-ax="0.62"' : ''}>` + NAVT.map(([k, l], i) => {
    const on = k === sel;
    const icon = (k === 'me' && me) ? `<span class="px-nav__me" data-tag="${me.t}" aria-hidden="true">${me.e}</span>` : `<span class="off">${nv(k)}</span><span class="on">${nv(k + '-filled')}</span>`;
    const forced = (o.force && o.force[k]) || '';
    const a = o.anat && i === 0 ? ['2', '3'] : (o.anat && k === 'me' ? ['4', ''] : ['', '']);
    return `<button type="button" class="px-nav__tab ${forced}" role="tab" aria-selected="${on}" data-tab="${k}"${k === 'me' && me ? ` aria-label="Me, @${me.h}"` : ''}><span class="px-nav__icon"${a[0] ? ` data-anat="${a[0]}"` : ''}>${icon}</span><span${a[1] ? ` data-anat="${a[1]}"` : ''}>${l}</span></button>`;
  }).join('') + '</div>';

  ui.rank = (n, t, e, h, meta, pts, cls = '', anat = false) => {
    const you = cls.includes('is-you'), top = cls.includes('is-top3');
    const A = (k) => (anat ? ` data-anat="${k}"` : '');
    const P = cn(pts, 'pt', 'pts'), N = fmt(n);
    return `<button type="button" class="px-rank px-sl px-focusable ${cls}" aria-label="${you ? `You, rank ${N}, ${cn(pts, 'point', 'points')}` : `Rank ${N}, ${esc(h)}, ${cn(pts, 'point', 'points')}`}"${A(1)}>
      <span class="px-rank__n plix-num"${A(2)}>${you ? '' : '#' + N}</span><span${A(3)} style="display:grid">${ui.avatar(t, e, top ? 48 : 40, top ? 'px-avatar--cut' : '')}</span>
      <span class="px-rank__who"><span class="px-rank__title"${A(4)}>${you ? `You · #${N} · ${P} <span aria-hidden="true">🎉</span>` : 'Thank you, ' + esc(h)}</span><span class="px-rank__meta"${A(5)}>${esc(meta)}</span></span>
      <span class="px-rank__pts plix-num"${A(6)}>${you ? '' : P}</span></button>`;
  };
  ui.field = (label, o = {}) => {
    const cls = o.cls || '';
    const A = (k) => (o.anat ? ` data-anat="${k}"` : '');
    const helper = o.helper ? `<span class="px-field__helper"${A(5)}>${o.helperIcon ? hz(o.helperIcon) : ''}<span>${esc(o.helper)}</span></span>` : '';
    return `<label class="px-field ${cls}" style="width:100%;max-width:${o.w || 320}px"><span class="px-field__label"${A(1)}>${esc(label)}</span>
      <span class="px-field__box"${A(2)}>${o.icon ? hz(o.icon) : ''}${o.prefix ? `<span class="px-field__prefix"${A(3)}>${esc(o.prefix)}</span>` : ''}<input${A(4)} value="${esc(o.value || '')}" placeholder="${esc(o.ph || '')}"${cls.includes('is-disabled') ? ' disabled' : ''}${cls.includes('is-error') ? ' aria-invalid="true"' : ''}></span>${helper}</label>`;
  };
  ui.chip = (label, o = {}) => {
    const sel = !!o.selected;
    const lead = sel && !o.noTick ? hz('Tick02') : (o.lead ? o.lead : '');
    const trail = o.trailing ? hz(o.trailing) : '';
    const A = (k) => (o.anat ? ` data-anat="${k}"` : '');
    return `<button type="button" class="px-chip px-sl px-focusable ${o.input ? 'px-chip--input' : ''} ${o.cls || ''}" aria-pressed="${sel}"${(o.cls || '').includes('is-disabled') ? ' disabled' : ''}${A(1)}>` +
      `${withAnat(lead, o.anat ? 2 : 0)}<span${A(3)}>${esc(label)}</span>${withAnat(trail, o.anat ? 4 : 0)}</button>`;
  };
  ui.status = (kind, label) => `<span class="px-status px-status--${kind}">${hz(kind === 'live' ? 'Tick02' : 'Clock01')}${esc(label)}</span>`;
  ui.snackbar = (msg, actions = [], artId = '', anat = false) => {
    const A = (k) => (anat ? ` data-anat="${k}"` : '');
    return `<div class="px-snackbar" role="status"${A(1)}>${artId ? art(artId, '', anat ? 'data-anat="2"' : '') : ''}<span class="px-snackbar__msg"${A(3)}>${esc(msg)}</span>` +
      (actions.length > 1 ? '<span class="px-snackbar__acts">' : '') + actions.map((a, i) => `<button type="button" class="px-snackbar__act px-sl px-focusable"${i === 0 ? A(4) : ''}>${esc(a)}</button>`).join('') + (actions.length > 1 ? '</span>' : '') + '</div>';
  };
  ui.toast = (msg, artId, action = '', anat = false) => {
    const A = (k) => (anat ? ` data-anat="${k}"` : '');
    return `<div class="px-toast" role="status"${A(1)}>${art(artId, '', anat ? 'data-anat="2"' : '')}<span class="px-toast__msg"${A(3)}>${esc(msg)}</span>${action ? `<button type="button" class="px-toast__act px-sl px-focusable"${A(4)}>${esc(action)}</button>` : ''}</div>`;
  };

  // ---------- page building blocks ----------
  const b = {};
  b.stage = (html, o = {}) => `<div class="stage px-surface ${o.cls || ''}"${o.theme ? ` data-theme="${o.theme}"` : ''}${o.style ? ` style="${o.style}"` : ''}>${o.label ? `<span class="stage__label">${esc(o.label)}</span>` : ''}${html}</div>`;
  b.split = (fn, o = {}) => `<div class="split">${['light', 'dark'].map((th) => b.stage(fn(th), { theme: th, label: th === 'light' ? 'Light' : 'Dark', cls: o.cls, style: o.style })).join('')}</div>`;
  b.states = (list, o = {}) => `<div class="states ${o.wide ? 'states--wide' : ''} px-surface">${list.map(([html, label]) => `<div class="state ${o.stretch ? 'state--stretch' : ''}"><div style="display:flex;justify-content:center;width:100%">${html}</div><span>${esc(label)}</span></div>`).join('')}</div>`;
  // Big demos (sheets, moments, cards, rows, art) get the wide demo column.
  const BIG_DEMO = /px-sheet|px-moment|px-card|px-toast|px-snackbar|px-rank|px-nav"|role="dialog"|data-art/;
  b.variants = (list, o = {}) => `<div class="variants${o.wide || list.some((v) => BIG_DEMO.test(v.demo)) ? ' variants--wide' : ''}">${list.map((v) => `<div class="variant"><div class="variant__demo px-surface">${v.demo}</div><div class="variant__text"><b>${esc(v.name)}</b><p>${v.desc}</p></div></div>`).join('')}</div>`;
  b.anatomy = (html, parts, o = {}) => `<div class="stage px-surface anat ${o.cls || ''}"><div class="anat__fig"${o.w ? ` style="width:${o.w}px;max-width:100%"` : ''}>${html}</div></div>` +
    `<ol class="parts">${parts.map((p) => `<li><span><b>${esc(p[0])}</b>${p[1] ? ` <span>${p[1]}</span>` : ''}</span></li>`).join('')}</ol>`;
  b.usage = (when, not) => `<div class="usage"><div><h3>When to use</h3><ul>${when.map((x) => `<li>${x}</li>`).join('')}</ul></div><div><h3>When not to use</h3><ul>${not.map((x) => `<li>${x}</li>`).join('')}</ul></div></div>`;
  b.dodont = (pairs) => pairs.map(([yes, no]) => `<div class="dd">` +
    `<figure class="yes">${b.stage(yes[0])}<figcaption><b>${hz('Tick02')}Do</b>${yes[1]}</figcaption></figure>` +
    `<figure class="no">${b.stage(no[0])}<figcaption><b>${hz('Cancel01')}Don't</b>${no[1]}</figcaption></figure></div>`).join('');
  b.table = (head, rows, o = {}) => `<div class="tbl"><table${o.cls ? ` class="${o.cls}"` : ''}><thead><tr>${head.map((h) => `<th${h.startsWith('#') ? ' class="num"' : ''}>${esc(h.replace(/^#/, ''))}</th>`).join('')}</tr></thead><tbody>${rows.map((r) => `<tr>${r.map((c, i) => `<td${head[i] && head[i].startsWith('#') ? ' class="num"' : ''}>${c}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
  b.sw = (hex) => `<span class="sw"><i style="background:${hex}"></i>${hex}</span>`;
  b.code = (tabs, file = '') => {
    const id = 'c' + Math.random().toString(36).slice(2, 8);
    return `<div class="code" data-code="${id}"><div class="code__bar" role="tablist">${tabs.map((t, i) => `<button type="button" class="code__tab" role="tab" aria-selected="${i === 0}" data-i="${i}">${esc(t[0])}</button>`).join('')}` +
      `<button type="button" class="code__copy">Copy</button></div>${tabs.map((t, i) => `<pre${i ? ' hidden' : ''} data-i="${i}"><code>${esc(t[1].trim())}</code></pre>`).join('')}${file ? `<p class="code__file">${file}</p>` : ''}</div>`;
  };
  b.note = (html) => `<p class="note">${html}</p>`;
  b.pending = (title, html) => `<div class="pending"><b>${esc(title)}</b>${html}</div>`;
  b.contrast = (pairs) => {
    const rows = pairs.map(([fg, bg]) => {
      const l = D.contrast.themes.light.find((r) => r.fg === fg && r.bg === bg);
      const d = D.contrast.themes.dark.find((r) => r.fg === fg && r.bg === bg);
      if (!l || !d) { console.warn('contrast pair missing', fg, bg); return null; }
      const aa = (r) => `<span class="aa" style="background:${r.bgHex};color:${r.fgHex}">Aa</span>`;
      return [`<code>${fg}</code> on <code>${bg}</code>`, esc(l.use), `${l.min}:1`, `${aa(l)} <span class="pass">${l.ratio.toFixed(2)}</span>`, `${aa(d)} <span class="pass">${d.ratio.toFixed(2)}</span>`];
    }).filter(Boolean);
    return b.table(['Pair', 'Use', 'Minimum', 'Light', 'Dark'], rows);
  };

  // Token table for one component: component token -> semantic token -> value (light / dark).
  const TYPE_ROLES = Object.keys(T.semantic.type).filter((k) => !k.startsWith('$'));
  const MOTION = Object.keys(T.semantic.motion).filter((k) => !k.startsWith('$'));
  const ELEV = Object.keys(T.semantic.elevation).filter((k) => !k.startsWith('$'));
  const COLORS = new Set(Object.keys(T.semantic.color.light).filter((k) => !k.startsWith('$')));
  const flat = (o, pre = []) => Object.entries(o).flatMap(([k, v]) => k.startsWith('$') ? [] : (v && typeof v === 'object' && !Array.isArray(v)) ? flat(v, [...pre, k]) : [[[...pre, k], v]]);
  const unit = (key, v) => (typeof v !== 'number' ? v : /(^|\.)(light|dark)\./.test(key) && v <= 1 ? `${Math.round(v * 100)} %` : /scale|count/.test(key) ? String(v) : /duration/.test(key) ? `${v} ms` : /ratio|opacity/.test(key) ? String(v) : /tilt/.test(key) ? `${v}°` : `${v} dp`);
  function describe(key, raw, resolved) {
    if (typeof raw === 'string' && COLORS.has(raw)) {
      return { ref: `semantic.color.${raw}`, chain: String(T.semantic.color.light[raw]).replace(/[{}]/g, ''), light: b.sw(R.semantic.color.light[raw]), dark: b.sw(R.semantic.color.dark[raw]) };
    }
    if (typeof raw === 'string' && /^tag\.<colour>\./.test(raw)) return { ref: `semantic.${raw}`, chain: 'one of the 10 Tag colours', same: 'Set by <code>data-tag</code>' };
    if (typeof raw === 'string' && raw.startsWith('{')) {
      const ref = raw.replace(/[{}]/g, '');
      const hop = ref.split('.').reduce((o, k) => o && o[k], T);
      return { ref, chain: typeof hop === 'string' && hop.startsWith('{') ? hop.replace(/[{}]/g, '') : '', same: esc(unit(key, resolved)) };
    }
    if (typeof raw === 'string' && TYPE_ROLES.includes(raw)) { const t = R.semantic.type[raw]; return { ref: `semantic.type.${raw}`, chain: '', same: `${t.size}/${t.line} · ${t.weight}` }; }
    if (typeof raw === 'string' && MOTION.includes(raw)) { const m = R.semantic.motion[raw]; return { ref: `semantic.motion.${raw}`, chain: '', same: `${m.duration} ms · ${easeName(m.easing)}` }; }
    if (typeof raw === 'string' && ELEV.includes(raw)) { const e = R.semantic.elevation[raw]; return { ref: `semantic.elevation.${raw}`, chain: '', same: typeof e.shadow === 'object' ? `flat (${e.shadow.x}, ${e.shadow.y}) in sticker-shadow` : esc(e.use) }; }
    if (Array.isArray(raw)) return { ref: '', chain: '', same: esc(raw.join(' · ')) };
    return { ref: '', chain: '', same: esc(unit(key, raw)) };
  }
  const easeName = (arr) => (Object.entries(R.primitive.easing).find(([, v]) => v.join() === arr.join()) || ['custom'])[0];
  b.tokens = (comp, o = {}) => {
    const rows = flat(T.component[comp]).filter(([p]) => !o.only || o.only.some((x) => p.join('.').startsWith(x)));
    const body = rows.map(([p, raw]) => {
      const key = p.join('.');
      const resolved = p.reduce((x, k) => x && x[k], R.component[comp]);
      const d = describe(key, raw, resolved);
      const v = `--plix-${comp}-${p.join('-')}`;
      const cssv = CSSV.has(v) ? `<span class="var">${v}</span>` : '';
      const ref = d.ref ? `<code>${d.ref}</code>${d.chain ? `<br><span class="mute">→ ${esc(d.chain)}</span>` : ''}` : '<span class="mute">literal</span>';
      const vals = d.same !== undefined ? `<td colspan="2">${d.same}</td>` : `<td>${d.light}</td><td>${d.dark}</td>`;
      return `<tr><td><code>${key}</code>${cssv}</td><td>${ref}</td>${vals}</tr>`;
    }).join('');
    return `<div class="tbl"><table><thead><tr><th>component.${comp} · CSS variable</th><th>Semantic token</th><th>Light</th><th>Dark</th></tr></thead><tbody>${body}</tbody></table></div>` +
      (T.component[comp].$note ? `<p class="note">${esc(T.component[comp].$note)}</p>` : '') + (T.component[comp].$states ? `<p class="note"><b>States:</b> ${esc(T.component[comp].$states)}</p>` : '');
  };

  // ---------- tiny markdown renderer (CHANGELOG.md, celebration.md) ----------
  const inline = (s) => esc(s)
    .replace(/`([^`]+)`/g, '<code>$1</code>')
    .replace(/\*\*([^*]+)\*\*/g, '<b>$1</b>')
    .replace(/(^|[\s(])\*([^*\s][^*]*)\*/g, '$1<i>$2</i>')
    .replace(/\[([^\]]+)\]\(([^)]+)\)/g, (m, t, u) => `<a href="${/^(https?:|#|\/)/.test(u) ? u : '../' + u}">${t}</a>`);
  b.md = (src, o = {}) => {
    const lines = src.replace(/\r/g, '').split('\n');
    let html = '', i = 0;
    const heads = [];
    while (i < lines.length) {
      const l = lines[i];
      if (!l.trim()) { i++; continue; }
      let m;
      if ((m = l.match(/^(#{1,6})\s+(.*)$/))) {
        const lvl = m[1].length;
        if (lvl === 1 && o.skipH1) { i++; continue; }
        const id = (o.prefix || '') + m[2].toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
        if (lvl === 2) heads.push({ id, text: m[2] });
        html += `<h${lvl} id="${id}">${inline(m[2])}</h${lvl}>`; i++; continue;
      }
      if (l.trim().startsWith('```')) { const buf = []; i++; while (i < lines.length && !lines[i].trim().startsWith('```')) buf.push(lines[i++]); i++; html += `<div class="code"><pre><code>${esc(buf.join('\n'))}</code></pre></div>`; continue; }
      if (l.trim().startsWith('|')) {
        const rows = []; while (i < lines.length && lines[i].trim().startsWith('|')) rows.push(lines[i++].trim().replace(/^\||\|$/g, '').split('|').map((c) => c.trim()));
        const head = rows[0], body = rows.slice(2);
        html += `<div class="tbl"><table><thead><tr>${head.map((h) => `<th>${inline(h)}</th>`).join('')}</tr></thead><tbody>${body.map((r) => `<tr>${r.map((c) => `<td>${inline(c)}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;
        continue;
      }
      if (/^\s*([-*]|\d+\.)\s+/.test(l)) {
        const ordered = /^\s*\d+\./.test(l);
        let out = '', depth = 0; const stack = [];
        while (i < lines.length && /^\s*([-*]|\d+\.)\s+/.test(lines[i])) {
          const ind = lines[i].match(/^\s*/)[0].length >= 2 ? 1 : 0;
          if (ind > depth) { out += ordered ? '<ol>' : '<ul>'; stack.push(ordered ? 'ol' : 'ul'); depth = ind; }
          else if (ind < depth) { out += `</li></${stack.pop()}>`; depth = ind; }
          else if (out) out += '</li>';
          out += `<li>${inline(lines[i].replace(/^\s*([-*]|\d+\.)\s+/, ''))}`; i++;
        }
        while (stack.length) out += `</li></${stack.pop()}>`;
        html += `<${ordered ? 'ol' : 'ul'}>${out}</li></${ordered ? 'ol' : 'ul'}>`; continue;
      }
      if (l.startsWith('>')) { const buf = []; while (i < lines.length && lines[i].startsWith('>')) buf.push(lines[i++].replace(/^>\s?/, '')); html += `<blockquote>${inline(buf.join(' '))}</blockquote>`; continue; }
      const buf = []; while (i < lines.length && lines[i].trim() && !/^(#|\||```|>|\s*([-*]|\d+\.)\s)/.test(lines[i])) buf.push(lines[i++]);
      html += `<p>${inline(buf.join(' '))}</p>`;
    }
    return { html, heads };
  };
  b.inline = inline;

  // ---------- pages ----------
  const PAGES = [];
  const GROUPS = ['Getting started', 'Foundations', 'Components', 'Patterns'];
  const page = (p) => PAGES.push(p);

  // ---------- anatomy pins ----------
  function layoutAnatomy(root = document) {
    root.querySelectorAll('.anat__fig').forEach((fig) => {
      fig.querySelectorAll('.anat__pin, .anat__svg').forEach((n) => n.remove());
      const fr = fig.getBoundingClientRect();
      if (!fr.width) return;
      const parts = [...fig.querySelectorAll('[data-anat]')].sort((a, c) => a.dataset.anat - c.dataset.anat);
      const pins = parts.map((el) => {
        const r = el.getBoundingClientRect();
        const n = +el.dataset.anat;
        const ax = el.dataset.ax ? +el.dataset.ax : (r.width > 120 ? 0.12 : 0.5);
        return { n, x: r.left - fr.left + r.width * ax, y: r.top - fr.top + r.height / 2, above: n % 2 === 1 };
      });
      for (const side of [true, false]) {
        const row = pins.filter((p) => p.above === side).sort((a, c) => a.x - c.x);
        row.forEach((p, i) => { p.px = Math.max(p.x, i ? row[i - 1].px + 28 : -6); });
        const over = row.length ? row[row.length - 1].px - (fr.width + 6) : 0;
        if (over > 0) row.forEach((p) => { p.px -= over; });
      }
      const ns = 'http://www.w3.org/2000/svg';
      const s = document.createElementNS(ns, 'svg'); s.setAttribute('class', 'anat__svg'); s.setAttribute('aria-hidden', 'true');
      pins.forEach((p) => {
        const py = p.above ? -34 : fr.height + 34;
        const ln = document.createElementNS(ns, 'line');
        ln.setAttribute('x1', p.px); ln.setAttribute('y1', py + (p.above ? 11 : -11)); ln.setAttribute('x2', p.x); ln.setAttribute('y2', p.y);
        const dot = document.createElementNS(ns, 'circle'); dot.setAttribute('class', 'dot'); dot.setAttribute('cx', p.x); dot.setAttribute('cy', p.y); dot.setAttribute('r', 2.5);
        s.append(ln, dot);
        const pin = document.createElement('span'); pin.className = 'anat__pin'; pin.textContent = p.n; pin.setAttribute('aria-hidden', 'true');
        pin.style.left = p.px + 'px'; pin.style.top = py + 'px';
        fig.appendChild(pin);
      });
      fig.prepend(s);
    });
  }

  // ---------- code blocks ----------
  function wireCode(root) {
    root.querySelectorAll('.code[data-code]').forEach((box) => {
      const tabs = box.querySelectorAll('.code__tab'), pres = box.querySelectorAll('pre');
      tabs.forEach((t) => t.addEventListener('click', () => {
        tabs.forEach((x) => x.setAttribute('aria-selected', String(x === t)));
        pres.forEach((p) => { p.hidden = p.dataset.i !== t.dataset.i; });
      }));
      const copy = box.querySelector('.code__copy');
      copy.addEventListener('click', async () => {
        const text = [...pres].find((p) => !p.hidden).textContent;
        try { await navigator.clipboard.writeText(text); }
        catch (e) { const ta = document.createElement('textarea'); ta.value = text; document.body.appendChild(ta); ta.select(); try { document.execCommand('copy'); } catch (x) {} ta.remove(); }
        copy.textContent = 'Copied'; setTimeout(() => { copy.textContent = 'Copy'; }, 1500);
      });
    });
  }

  // ---------- nav + search ----------
  const $ = (id) => document.getElementById(id);
  function renderNav(q = '') {
    const terms = q.toLowerCase().split(/\s+/).filter(Boolean);
    const cur = currentId();
    let any = false;
    const html = GROUPS.map((g) => {
      const items = PAGES.filter((p) => p.group === g && (!terms.length || terms.every((t) => (p.title + ' ' + (p.keywords || '') + ' ' + g).toLowerCase().includes(t))));
      if (g === 'Components') items.sort((x, y) => x.title.localeCompare(y.title)); // ~40 components: alphabetical, like Material and Polaris
      if (!items.length) return '';
      any = true;
      return `<details open><summary>${g}<svg viewBox="0 0 24 24" fill="none" aria-hidden="true"><path d="m6 9 6 6 6-6" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/></svg></summary><ul>` +
        items.map((p) => `<li><a href="#/${p.id}"${p.id === cur ? ' aria-current="page"' : ''}>${terms.length ? markTitle(p.title, terms) : esc(p.title)}${p.badge ? `<small>${esc(p.badge)}</small>` : ''}</a></li>`).join('') + '</ul></details>';
    }).join('');
    $('navlist').innerHTML = any ? html : `<p class="sb__empty">No pages match "${esc(q)}".</p>`;
  }
  const markTitle = (title, terms) => { let s = esc(title); terms.forEach((t) => { s = s.replace(new RegExp(`(${t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')})`, 'ig'), '<mark>$1</mark>'); }); return s; };
  function wireSearch(input) {
    input.addEventListener('input', () => { const v = input.value; ['q', 'q2'].forEach((id) => { if ($(id) !== input) $(id).value = v; }); renderNav(v); });
    input.addEventListener('keydown', (e) => {
      if (e.key === 'Enter') { const a = $('navlist').querySelector('a'); if (a) { location.hash = a.getAttribute('href'); input.blur(); } }
      if (e.key === 'Escape') { input.value = ''; renderNav(''); input.blur(); }
    });
  }

  // ---------- theme ----------
  function setTheme(t) {
    document.documentElement.setAttribute('data-theme', t);
    try { localStorage.setItem('plix-docs-theme', t); } catch (e) {}
    const btn = $('theme');
    btn.querySelector('span').textContent = t === 'dark' ? 'Light' : 'Dark';
    btn.setAttribute('aria-label', t === 'dark' ? 'Switch previews to light' : 'Switch previews to dark');
    syncArt();
  }

  // ---------- router ----------
  const currentId = () => (location.hash.replace(/^#\/?/, '').split('/')[0] || 'overview');
  let tocObs = null;
  function render() {
    const [id, sec] = location.hash.replace(/^#\/?/, '').split('/');
    const p = PAGES.find((x) => x.id === (id || 'overview')) || PAGES[0];
    const sections = typeof p.sections === 'function' ? p.sections() : p.sections;
    const doc = $('doc');
    doc.innerHTML = `<p class="crumb">${esc(p.group)}</p><h1>${esc(p.title)}</h1>${p.lede ? `<p class="lede">${p.lede}</p>` : ''}${p.meta ? `<p class="meta">${p.meta}</p>` : ''}` +
      sections.map((s) => `<section aria-labelledby="${p.id}-${s.id}"><h2 id="${p.id}-${s.id}">${esc(s.title)}</h2>${s.html}</section>`).join('');
    document.title = `${p.title} · Plix design system`;
    $('toc').innerHTML = sections.length > 1 ? `<p>On this page</p><ul>${sections.map((s) => `<li><a href="#/${p.id}/${s.id}" data-s="${p.id}-${s.id}">${esc(s.toc || s.title)}</a></li>`).join('')}</ul>` : '';
    renderNav($('q').value);
    syncArt(doc);
    wireCode(doc);
    if (p.after) p.after(doc);
    requestAnimationFrame(() => layoutAnatomy(doc));
    document.fonts && document.fonts.ready.then(() => layoutAnatomy(doc));
    closeDrawer();
    const target = sec && document.getElementById(`${p.id}-${sec}`);
    if (target) target.scrollIntoView(); else window.scrollTo(0, 0);
    if (tocObs) tocObs.disconnect();
    const links = [...$('toc').querySelectorAll('a')];
    if (links.length && 'IntersectionObserver' in window) {
      const vis = new Map();
      tocObs = new IntersectionObserver((ents) => {
        ents.forEach((e) => vis.set(e.target.id, e.isIntersecting));
        const first = links.find((a) => vis.get(a.dataset.s));
        if (first) links.forEach((a) => a.classList.toggle('is-active', a === first));
      }, { rootMargin: '-70px 0px -55% 0px' });
      doc.querySelectorAll('h2[id]').forEach((h) => tocObs.observe(h));
    }
  }

  // ---------- drawer (mobile) ----------
  function openDrawer() { document.body.classList.add('nav-open'); $('scrim').hidden = false; $('menu').setAttribute('aria-expanded', 'true'); $('menu').setAttribute('aria-label', 'Close navigation'); }
  function closeDrawer() { if (!document.body.classList.contains('nav-open')) return; document.body.classList.remove('nav-open'); $('scrim').hidden = true; $('menu').setAttribute('aria-expanded', 'false'); $('menu').setAttribute('aria-label', 'Open navigation'); }

  function start() {
    $('ver').textContent = 'v' + D.version;
    setTheme(document.documentElement.getAttribute('data-theme') || 'light');
    $('theme').addEventListener('click', () => setTheme(document.documentElement.getAttribute('data-theme') === 'dark' ? 'light' : 'dark'));
    wireSearch($('q')); wireSearch($('q2'));
    $('menu').addEventListener('click', () => (document.body.classList.contains('nav-open') ? closeDrawer() : openDrawer()));
    $('scrim').addEventListener('click', closeDrawer);
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') closeDrawer();
      if (e.key === '/' && !/input|textarea/i.test(document.activeElement.tagName)) { e.preventDefault(); (getComputedStyle($('q').parentNode).display === 'none' ? (openDrawer(), $('q2')) : $('q')).focus(); }
    });
    window.addEventListener('hashchange', render);
    let rt; window.addEventListener('resize', () => { clearTimeout(rt); rt = setTimeout(() => layoutAnatomy($('doc')), 120); });
    render();
  }

  const reduceMotion = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  window.DOCS = { fmt, pl, cn, withAnat, D, T, R, esc, hz, nv, cu, ph, wireNav, art, syncArt, ui, b, page, start, kebab, reduceMotion, easeName, layoutAnatomy };
})();

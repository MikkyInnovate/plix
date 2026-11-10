/* Library bookshelf: three treatments of one screen. A book's width comes from its real page count; every book opens with the same pull. */
(function () {
  'use strict';
  const q = new URLSearchParams(location.search);
  const V = (q.get('v') || 'a').toLowerCase();
  const { data, icon, esc, num, pl, params } = P;
  const EMPTY = params.state === 'empty';
  const S = S2.D, PG = window.PlixPages;
  const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const cssNum = (n) => parseFloat(getComputedStyle(document.documentElement).getPropertyValue(n));

  /* ---------- the books ---------- */
  const SUBJ = { mth: ['coral', 'mathematics'], chm: ['teal', 'chemistry'], phy: ['butter', 'physics'], gst: ['cocoa', 'english'], bio: ['aqua', 'microbiology'], csc: ['sky', 'computer-science'], eco: ['sand', 'economics'], sma: ['apricot', 'statistics'] };
  const STK = 'assets/stickers/';
  const codeOf = (x) => x.code || (x.spec && x.spec.code) || (String(x.title).match(/^[A-Z]{2,4} \d{3}/) || [])[0] || '';
  function labelOf(x) {
    if (x.id === 'form') return 'Hostel form';
    const c = codeOf(x), kind = x.spec && x.spec.kind;
    if (c && kind === 'exam') return `${c} past Qs`;
    return c || String(x.title).split(/\s+/).slice(0, 2).join(' ');
  }
  function base(x, shelf) {
    const sj = SUBJ[x.spec && x.spec.subj] || ['sand', 'study-materials'];
    return { key: `${shelf}:${x.id}`, id: x.id, shelf, title: x.title, pages: x.pages, mb: x.mb, code: codeOf(x), label: labelOf(x), col: sj[0], stk: sj[1], kind: (x.spec && x.spec.kind) || 'notes', raw: x };
  }
  const mine = data.docs.map((d) => Object.assign(base(d, 'mine'), { updated: d.updated, at: d.updatedAt, sync: d.sync, status: d.status, helped: d.helped, isDoc: true }));
  const shared = S.shared.map((it) => Object.assign(base(it.r, 'shared'), { by: it.by, note: it.note, when: it.when, isNew: it.isNew, gone: it.removed, bookmarked: it.saved, ref: it.kind === 'ref' }));
  const marks = S.saved.map((r) => Object.assign(base(r, 'marks'), { gone: r.removed, offline: r.downloaded }));
  const dls = S.downloads.map((r) => Object.assign(base(r, 'dls'), { when: r.when, offline: true }));
  const folders = data.folders.map((f) => ({ id: f.id, name: f.name, n: f.n }));
  const inFolder = (S.folder.docs || []).filter((d) => !mine.find((m) => m.id === d.id)).map((d) => { PG.register(d.id, Object.assign({}, d.spec, { date: '14/10/26', seed: d.id })); return Object.assign(base(d, 'folder'), { updated: d.updated, sync: d.sync, isDoc: false }); });
  const all = () => [...mine, ...shared, ...marks, ...dls, ...inFolder];
  const find = (k) => all().find((b) => b.key === k);

  // Thickness: one floor (space-8, wide enough for 14 dp type) plus a fixed width per page. The per-page width is the new value flagged in HANDOFF.md.
  const PER_PAGE = 1.2;
  const floorW = () => cssNum('--plix-space-8');
  const wOf = (p) => Math.round(Math.min(floorW() + p * PER_PAGE, floorW() * 4));
  const edgeOf = (p) => Math.round(Math.min(4 + p * 0.4, 32));
  const CAP = 356; // shelf width at 402 minus room for a book to grow
  const covWord = (p) => `${num(p)} ${p === 1 ? 'page' : 'pages'}`;

  const flagIcon = (b) => (b.sync === 'failed' ? 'alert' : b.sync === 'waiting' ? 'clock' : b.status === 'live' ? 'globe' : '');
  function words(b) {
    const out = [];
    if (b.status === 'live') out.push('Live');
    if (b.sync === 'waiting') out.push('Waiting to back up');
    if (b.sync === 'failed') out.push('Backup failed');
    if (b.isNew) out.push('New');
    if (b.gone) out.push('No longer available');
    if (b.offline) out.push('Ready offline');
    return out;
  }
  const aria = (b) => [b.title, covWord(b.pages), ...words(b)].join(', ');
  const stKids = (b) => `style="--c:var(--plix-tag-${b.col});--on:var(--plix-tag-${b.col}-on)"`;
  const heightCls = (b) => { if (b.kind === 'form' || b.kind === 'handout') return ' bk--low'; if (b.kind === 'exam') return ' bk--mid'; if (wOf(b.pages) >= 72) return ''; let h = 0; for (const ch of b.id) h += ch.charCodeAt(0); return h % 2 ? ' bk--mid' : ''; };
  const sizeCls = (w) => (w >= 72 ? ' bk--fat' : w >= 44 ? ' bk--m' : '');

  function spineInner(b, w) {
    const f = flagIcon(b);
    return `${w >= (b.kind === 'exam' ? 64 : 40) && !b.gone ? `<img class="bk__art" src="${STK}${b.stk}.svg" alt="">` : ''}${f ? `<span class="bk__flag">${icon(f)}</span>` : ''}<span class="bk__code" dir="auto">${esc(b.label)}</span><span class="bk__n plix-num" data-n>${num(b.pages)}</span>${b.isNew ? '<i class="bk__new"></i>' : ''}`;
  }
  const spine = (b, lean) => {
    const w = wOf(b.pages);
    return `<button type="button" class="bk${heightCls(b)}${sizeCls(w)}${b.gone ? ' bk--gone' : ''} px-focusable" data-k="${esc(b.key)}" aria-label="${esc(aria(b))}" ${lean ? `data-lean="${lean}"` : ''} style="--w:${w}px;--c:var(--plix-tag-${b.col});--on:var(--plix-tag-${b.col}-on);${lean ? `--lean:${lean}deg;margin-left:${LEAN_GAP}px` : ''}">${spineInner(b, w)}</button>`;
  };
  const LEAN = -5, LEAN_GAP = 15;
  const stripes = (e) => Array.from({ length: Math.max(1, Math.floor(e / 4)) }, () => '<i></i>').join('');
  function coverInner(b, cls) {
    const f = flagIcon(b);
    const e = edgeOf(b.pages);
    return `<span class="cv__face"><img class="cv__art" src="${STK}${b.stk}.svg" alt=""><span><span class="cv__code" dir="auto">${esc(b.label)}</span><span class="cv__n plix-num" data-n>${covWord(b.pages)}</span></span>${f ? `<span class="cv__flag">${icon(f)}</span>` : ''}${b.isNew ? '<i class="cv__new"></i>' : ''}</span><span class="cv__edge" style="--edge:${e}px" data-edge>${stripes(e)}</span><span class="cv__back"></span>`;
  }
  const cover = (b, cls = '') => `<button type="button" class="cv ${cls} px-focusable" data-k="${esc(b.key)}" aria-label="${esc(aria(b))}" style="--c:var(--plix-tag-${b.col});--on:var(--plix-tag-${b.col}-on)">${coverInner(b)}</button>`;
  const box = (f) => `<button type="button" class="box px-focusable" data-folder="${f.id}" aria-label="${esc(`Folder, ${f.name}, ${pl(f.n, 'document', 'documents')}`)}"><span class="box__hole"></span><span class="box__name">${esc(f.name)}</span><span class="box__n plix-num">${num(f.n)}</span></button>`;

  const bookend = '<span class="bookend" aria-hidden="true"></span>';

  /* ---------- shelves: pack items in order; a new row starts when the next item doesn't fit ---------- */
  function pack(items, gap) {
    const rows = []; let cur = [], used = 0;
    items.forEach((it) => { const add = it.w + (cur.length ? gap : 0); if (used + add > CAP && cur.length) { rows.push(cur); cur = []; used = 0; } if (!cur.length && it.lean) it.w -= LEAN_GAP; cur.push(it); used += it.w + (cur.length > 1 ? gap : 0); });
    if (cur.length) rows.push(cur);
    return rows;
  }
  const rowLeft = (row, gap) => CAP - row.reduce((a, it, i) => a + it.w + (i ? gap : 0), 0);

  let sortBy = 'Last updated', query = '';
  const matches = (b) => { const w = query.trim().toLowerCase().split(/\s+/).filter(Boolean); const hay = `${b.title} ${b.label}`.toLowerCase(); return w.every((x) => hay.includes(x)); };
  function sorted() {
    const list = mine.filter(matches);
    if (sortBy === 'Name') list.sort((a, b) => a.title.localeCompare(b.title));
    else if (sortBy === 'Size') list.sort((a, b) => b.mb - a.mb);
    else list.sort((a, b) => b.at - a.at);
    return list;
  }

  const strip = (list) => {
    const out = list.filter((b) => b.sync === 'failed' || b.sync === 'waiting').map((b) => b.sync === 'failed'
      ? `<div class="strip__row strip__row--err">${icon('alert')}<span dir="auto">${esc(b.title)}: backup failed</span><button type="button" class="link px-focusable" data-retry="${esc(b.key)}">Retry</button></div>`
      : `<div class="strip__row strip__row--wait">${icon('clock')}<span dir="auto">${esc(b.title)}: waiting to back up</span></div>`).join('');
    return out ? `<div class="strip">${out}</div>` : '';
  };
  const reqs = S.requests;
  const reqRow = () => (reqs.length ? `<button type="button" class="row px-focusable" data-n="Requests (S17)" aria-label="${esc(`Requests, ${pl(reqs.length, 'person wants', 'people want')} to send you a file`)}"><span class="row__b"><span class="row__t">Requests (${num(reqs.length)})</span><span class="row__m" dir="auto">${reqs.length === 1 ? `${esc(reqs[0].by.h)} wants to send you a file` : `${esc(reqs[0].by.h)} and ${pl(reqs.length - 1, 'other', 'others')} want to send you files`}</span></span>${icon('chev')}</button>` : '');
  const phone = S.phone, pct = Math.round((phone.used / phone.total) * 100);
  const store = () => { const total = S.downloads.reduce((a, r) => a + r.mb, 0); return `<div class="px-progress px-progress--meter"><div class="px-progress__label"><span>Phone storage</span><span class="px-progress__value">${phone.used.toFixed(1)} GB of ${num(phone.total)} GB used</span></div><div class="px-progress__bar" role="progressbar" aria-label="Phone storage" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${pct}"><i style="--value:${pct}%"></i></div></div><p class="row__m">${pl(S.downloads.length, 'download', 'downloads')} use ${P.mb(total)}</p>`; };

  function newChip() { const n = shared.filter((b) => b.isNew).length; return n ? `<span class="ledge__new" aria-label="${num(n)} new"><i></i>${num(n)} new</span>` : ''; }
  const sectionsOthers = [
    { k: 'shared', title: 'Shared with me', list: shared, right: newChip, foot: reqRow },
    { k: 'marks', title: 'Bookmarks', list: marks, right: () => '' },
    { k: 'dls', title: 'Downloads', list: dls, right: () => '', foot: store }
  ];
  const secOpen = (k, hidden) => `<section class="sec" data-sec="${k}"${hidden ? ' hidden' : ''}>`;

  /* ---------- A · Spines ---------- */
  function drawA() {
    const row = (items, gap, ledge) => `<div class="shelf"><div class="shelf__row">${items.map((it) => it.html).join('')}${rowLeft(items, gap) >= 24 ? bookend : ''}</div>${ledge}</div>`;
    const spineIt = (b) => ({ w: wOf(b.pages), html: spine(b) });
    const boxIt = (f) => ({ w: cssNum('--box-w') || 40, html: box(f) });
    const ledge = (t, right) => `<div class="ledge ledge--label"><h2 class="ledge__t">${esc(t)}</h2>${right}</div>`;
    const slim = '<div class="ledge"></div>';
    const docs = sorted(), folds = query ? [] : folders.map(boxIt);
    const rows = pack([...docs.map(spineIt), ...folds], 2);
    let html = secOpen('mine', !rows.length);
    html += `<div class="sec__rows">${rows.map((r, i) => row(r, 2, i === 0 ? ledge('My courses', `<span class="ledge__n plix-num">${pl(docs.length, 'book', 'books')}</span>`) : slim)).join('')}</div>${strip(docs)}</section>`;
    sectionsOthers.forEach((s) => {
      const list = s.list.filter(matches); const its = pack(list.map(spineIt), 2);
      html += `${secOpen(s.k, !its.length)}<div class="sec__rows">${its.map((r, i) => row(r, 2, i === 0 ? ledge(s.title, s.right()) : slim)).join('')}</div>${s.foot ? s.foot() : ''}</section>`;
    });
    return html;
  }

  /* ---------- B · Covers ---------- */
  function drawB() {
    const coverIt = (b) => (b.pages <= 9 ? { w: wOf(b.pages), html: spine(b) } : { w: 88 + edgeOf(b.pages) + 2, html: cover(b) });
    const boxIt = (f) => ({ w: 40, html: box(f) });
    const row = (items) => `<div class="shelf"><div class="shelf__row shelf__row--cv">${items.map((it) => it.html).join('')}${rowLeft(items, 12) >= 24 ? bookend : ''}</div><div class="ledge"></div></div>`;
    const head = (t, right) => `<div class="sh"><h2>${esc(t)}</h2>${right}</div>`;
    const docs = sorted(), folds = query ? [] : folders.map(boxIt);
    const rows = pack([...docs.map(coverIt), ...folds], 12);
    let html = `${secOpen('mine', !rows.length)}${head('My courses', `<span class="ledge__n plix-num">${pl(docs.length, 'book', 'books')}</span>`)}<div class="sec__rows">${rows.map(row).join('')}</div>${strip(docs)}</section>`;
    sectionsOthers.forEach((s) => {
      const list = s.list.filter(matches), its = pack(list.map(coverIt), 12);
      html += `${secOpen(s.k, !its.length)}${head(s.title, s.right())}<div class="sec__rows">${its.map(row).join('')}</div>${s.foot ? s.foot() : ''}</section>`;
    });
    return html;
  }

  /* ---------- C · Pulled forward ---------- */
  function drawC() {
    const stack = (list, sw = 116) => ({ w: sw, stack: true, html: `<div class="stk" style="--stk-w:${sw}px">${list.map((b) => { const h = Math.max(24, Math.round(floorW() + b.pages * 0.3)); return `<button type="button" class="bk bk--flat px-focusable" data-k="${esc(b.key)}" aria-label="${esc(aria(b))}" style="--w:${h}px;--c:var(--plix-tag-${b.col});--on:var(--plix-tag-${b.col}-on)"><span class="bk__code" dir="auto">${esc(b.label)}</span>${flagIcon(b) ? `<span class="bk__flag">${icon(flagIcon(b))}</span>` : ''}<span class="bk__n plix-num" data-n>${num(b.pages)}</span></button>`; }).join('')}</div>` });
    const docs = sorted();
    const thin = docs.filter((b) => b.pages <= 12), upright = docs.filter((b) => b.pages > 12);
    const first = upright[0];
    const rest = upright.slice(1);
    const heroIt = first ? { w: 120 + edgeOf(first.pages) + 2 - 12, html: cover(first, 'cv--hero') } : null;
    const uprightIt = (b, i) => ({ w: wOf(b.pages) + (i % 2 ? LEAN_GAP : 0), lean: i % 2 ? LEAN : 0, b });
    const stackIt = thin.length ? stack(thin) : null;
    const folds = query ? [] : folders.map((f) => ({ w: 40, html: box(f) }));
    const rows = pack([...(heroIt ? [heroIt] : []), ...rest.map(uprightIt), ...(stackIt ? [stackIt] : []), ...folds], 2);
    const paintRow = (items) => `<div class="shelf"><div class="shelf__row">${items.map((it, i) => (it.html ? it.html : spine(it.b, i > 0 && it.lean ? it.lean : 0))).join('')}${rowLeft(items, 2) >= 24 ? bookend : ''}</div><div class="ledge"></div></div>`;
    let html = secOpen('mine', !rows.length);
    if (first) {
      const last = first.raw.sessions[first.raw.sessions.length - 1];
      html += `<div class="sec__rows">${rows.map(paintRow).join('')}</div><div class="hero__cap"><span class="hero__t"><b dir="auto">${esc(first.title)}</b><span class="plix-num" data-hero-n>${covWord(first.pages)}, ${esc(pl(last.n, 'page', 'pages'))} added ${esc(first.updated)}</span></span><button type="button" class="btn-ink px-focusable" data-n="Add pages (S12)">${icon('plus')}Add pages</button></div>`;
    } else html += `<div class="sec__rows">${rows.map(paintRow).join('')}</div>`;
    html += `${strip(docs)}</section>`;
    sectionsOthers.forEach((s) => {
      const list = s.list.filter(matches);
      const up = list.filter((b) => b.pages > 12), flat = list.filter((b) => b.pages <= 12);
      const its = pack([...up.map(uprightIt), ...(flat.length ? [stack(flat, 104)] : [])], 2);
      html += `${secOpen(s.k, !its.length)}<div class="sh"><h2>${esc(s.title)}</h2>${s.right()}</div><div class="sec__rows">${its.map(paintRow).join('')}</div>${s.foot ? s.foot() : ''}</section>`;
    });
    return html;
  }

  /* ---------- D · Folders: a course is a colour folder with its real latest page sticking out ---------- */
  const fhOf = (p) => Math.round(Math.min(cssNum('--plix-space-14') + cssNum('--plix-space-10') + p * 0.7, cssNum('--plix-space-14') * 2));
  const pageOf = (b) => (b.noPaper ? '' : b.isDoc ? P.docPaper(b.raw, Math.max(0, b.pages - 1), 'paper--m', `${b.title}, latest page`) : P.paper(b.id, Math.max(0, b.pages - 1), 'paper--m', `${b.title}, latest page`));
  const fdSheets = (p) => Array.from({ length: Math.min(2, Math.floor(p / 16)) }, (_, i) => `<i class="fd__sheet" style="--i:${i}"></i>`).join('');
  function fdInner(b) {
    const f = flagIcon(b);
    return `<span class="fd__tab"></span>${fdSheets(b.pages)}<span class="fd__page">${pageOf(b)}</span><span class="fd__front"><span class="fd__txt"><span class="fd__code" dir="auto">${esc(b.label)}</span><span class="fd__n plix-num"><span data-n>${covWord(b.pages)}</span>${f ? icon(f) : ''}${b.isNew ? '<i class="fd__new"></i>' : ''}</span></span><img class="fd__art" src="${STK}${b.stk}.svg" alt=""></span>`;
  }
  const fdCard = (b, cls = '') => `<button type="button" class="fd ${cls}${b.gone ? ' fd--gone' : ''} px-focusable" data-k="${esc(b.key)}" aria-label="${esc(aria(b))}" style="--c:var(--plix-tag-${b.col});--on:var(--plix-tag-${b.col}-on);--fh:${fhOf(b.pages)}px">${fdInner(b)}</button>`;
  const fdGrey = (f) => `<button type="button" class="fd fd--mini fd--grey px-focusable" data-folder="${f.id}" aria-label="${esc(`Folder, ${f.name}, ${pl(f.n, 'document', 'documents')}`)}"><span class="fd__tab"></span><span class="fd__front"><span class="fd__txt"><span class="fd__code" dir="auto">${esc(f.name)}</span><span class="fd__n plix-num">${esc(pl(f.n, 'document', 'documents'))}</span></span></span></button>`;
  const fdStack = (list) => `<div class="fds">${list.map((b) => fdCard(b)).join('')}</div>`;
  function drawD() {
    const head = (t, right) => `<div class="sh"><h2>${esc(t)}</h2>${right}</div>`;
    const docs = sorted();
    let html = `${secOpen('mine', !docs.length && !folders.length)}${head('My courses', `<span class="ledge__n plix-num">${pl(docs.length, 'course', 'courses')}</span>`)}${fdStack(docs)}${strip(docs)}${query ? '' : `<div class="fgrid">${folders.map(fdGrey).join('')}</div>`}</section>`;
    sectionsOthers.forEach((s) => {
      const list = s.list.filter(matches);
      html += `${secOpen(s.k, !list.length)}${head(s.title, s.right())}<div class="fhs">${list.map((b) => fdCard(b, 'fd--mini')).join('')}</div>${s.foot ? s.foot() : ''}</section>`;
    });
    return html;
  }

  /* ---------- empty: a shelf waiting for its first book ---------- */
  function drawEmptyD() {
    const other = (t, line) => `<section class="sec"><div class="sh"><h2>${esc(t)}</h2></div><p class="mt__line">${esc(line)}</p></section>`;
    return `<section class="sec mt"><div class="sh"><h2>My courses</h2></div>
      <div class="fd-empty"><span class="fd-empty__tab"></span><img class="fd-empty__art" src="${STK}s10-empty-library.svg" alt=""><div class="fd-empty__front"><h2 class="mt__h">Scan your first class.</h2><p class="mt__b">Each subject stays one document.</p><div class="mt__acts"><button type="button" class="btn-ink px-focusable" data-n="Scanner (S20)">${icon('scan')}Scan</button><button type="button" class="btn-line px-focusable" data-n="Import (S22)">${icon('fileImport')}Import PDF</button></div></div></div></section>
      ${other('Shared with me', 'Files your friends send you land here.')}${other('Bookmarks', 'Save resources from Explore.')}${other('Downloads', 'Downloads you make show up here, ready offline.')}`;
  }
  function drawEmpty() {
    if (V === 'd') return drawEmptyD();
    const head = (t) => (V === 'a' ? `<div class="ledge ledge--label"><h2 class="ledge__t">${esc(t)}</h2></div>` : `<div class="ledge"></div>`);
    const other = (t, line) => `<section class="sec">${V === 'a' ? '' : `<div class="sh"><h2>${esc(t)}</h2></div>`}${head(t)}<p class="mt__line">${esc(line)}</p></section>`;
    return `<section class="sec mt">
      ${V === 'a' ? '' : '<div class="sh"><h2>My courses</h2></div>'}
      <div class="shelf"><div class="mt__stage">${bookend}<img class="mt__art" src="${STK}s10-empty-library.svg" alt="">${bookend.replace('class="bookend"', 'class="bookend" style="transform:scaleX(-1)"')}</div>${V === 'a' ? head('My courses') : '<div class="ledge"></div>'}</div>
      <div class="mt__copy"><h2 class="mt__h">Scan your first class.</h2><p class="mt__b">Each subject stays one document.</p></div>
      <div class="mt__acts"><button type="button" class="btn-ink px-focusable" data-n="Scanner (S20)">${icon('scan')}Scan</button><button type="button" class="btn-line px-focusable" data-n="Import (S22)">${icon('fileImport')}Import PDF</button></div>
    </section>
    ${other('Shared with me', 'Files your friends send you land here.')}
    ${other('Bookmarks', 'Save resources from Explore.')}
    ${other('Downloads', 'Downloads you make show up here, ready offline.')}`;
  }

  /* ---------- screen ---------- */
  const renderLib = () => (EMPTY ? drawEmpty() : `${V === 'a' ? drawA() : V === 'b' ? drawB() : V === 'c' ? drawC() : drawD()}<p class="none" data-none hidden>Nothing here matches that.</p>`);
  function draw() { const root = document.querySelector('[data-lib]'); root.innerHTML = renderLib(); const anyShown = root.querySelector('.sec:not([hidden])'); const n = root.querySelector('[data-none]'); if (n) n.hidden = !!anyShown; PG.hydrate(root); }


  /* ---------- peek: full name, pages, status, actions ---------- */
  function statusLines(b) {
    const out = [];
    if (b.status === 'live') out.push(`<div class="peek__st">${icon('globe')}Live${b.helped ? `, helped ${esc(pl(b.helped, 'student', 'students'))}` : ''}</div>`);
    if (b.sync === 'waiting') out.push(`<div class="peek__st">${icon('clock')}Waiting to back up</div>`);
    if (b.sync === 'failed') out.push(`<div class="peek__st">${icon('alert')}Backup failed</div>`);
    if (b.gone) out.push(`<div class="peek__st">${icon('alert')}No longer available</div>`);
    if (b.offline) out.push(`<div class="peek__st">${icon('download')}Ready offline</div>`);
    return out.join('');
  }
  function peekActions(b) {
    if (b.gone) return `<button type="button" class="btn-line px-focusable" data-close-peek>Remove</button>`;
    const open = `<button type="button" class="btn-ink px-focusable" data-peek-open="${esc(b.key)}">Open</button>`;
    if (b.shelf === 'mine') return `${open}${b.sync === 'failed' ? `<button type="button" class="btn-line px-focusable" data-retry="${esc(b.key)}">Retry</button>` : ''}<button type="button" class="btn-line px-focusable" data-n="Add pages (S12)">Add pages</button>`;
    if (b.shelf === 'shared') return `${open}<button type="button" class="btn-line px-focusable" data-n="Bookmark">Bookmark</button>`;
    if (b.shelf === 'marks') return `${open}<button type="button" class="btn-line px-focusable" data-n="Remove bookmark">Remove bookmark</button>`;
    return `${open}<button type="button" class="btn-line px-focusable" data-n="Delete download">Delete</button>`;
  }
  function peek(b) {
    closePeek();
    const m = `${P.mb(b.mb)}, ${covWord(b.pages)}${b.updated ? `, updated ${esc(b.updated)}` : b.when ? `, ${esc(b.when)}` : ''}`;
    const el = document.createElement('div');
    el.className = 'peek px-scrim'; el.dataset.peek = '';
    el.innerHTML = `<div class="px-sheet" role="dialog" aria-modal="true" aria-label="${esc(b.title)}"><div class="px-sheet__handle"></div><div class="peek__top"><img class="peek__art" src="${STK}${b.stk}.svg" alt=""><div><h3 class="px-sheet__title" dir="auto">${esc(b.title)}</h3><p class="peek__meta plix-num">${m}</p></div></div>${b.by ? `<p class="peek__from" dir="auto">From ${esc(b.by.h)}${b.note ? `: ${esc(b.note)}` : ''}</p>` : ''}${statusLines(b)}<div class="peek__acts">${peekActions(b)}</div></div>`;
    document.body.appendChild(el);
    const first = el.querySelector('button'); if (first) first.focus();
  }
  const closePeek = () => { const p = document.querySelector('[data-peek]'); if (p) p.remove(); };
  function retry(k) {
    const b = find(k); if (!b) return; b.sync = 'waiting'; draw();
    setTimeout(() => { b.sync = 'synced'; draw(); }, 1400);
  }

  /* ---------- the document ---------- */
  let docEl = null;
  function buildDoc(b) {
    if (docEl) docEl.remove();
    docEl = document.createElement('section');
    docEl.className = 'doc'; docEl.dataset.doc = '';
    const n = Math.min(10, b.pages);
    const papers = Array.from({ length: n }, (_, i) => (b.isDoc ? P.docPaper(b.raw, i, 'paper--m', `${b.title}, page ${i + 1}`) : P.paper(b.id, i, 'paper--m', `${b.title}, page ${i + 1}`))).join('');
    const m = `${P.mb(b.mb)}, ${covWord(b.pages)}${b.updated ? `, updated ${esc(b.updated)}` : ''}`;
    docEl.innerHTML = `<div class="doc__bar"><button class="px-iconbtn px-sl px-focusable" aria-label="Back to Library" data-doc-back>${icon('back')}</button></div><div class="doc__sc"><h1 class="doc__t" dir="auto">${esc(b.title)}</h1><p class="doc__m plix-num">${m}</p>${statusLines(b).replace(/peek__st/g, 'doc__st')}<div class="doc__grid">${papers}</div>${b.pages > n ? `<p class="doc__more">${esc(`${pl(b.pages - n, 'more page', 'more pages')}`)}</p>` : ''}</div>`;
    document.querySelector('.app-main').appendChild(docEl);
    PG.hydrate(docEl);
    return docEl;
  }
  let folderEl = null;
  const closeFolder = () => { if (folderEl) { folderEl.remove(); folderEl = null; } };
  function buildFolder(f) {
    closeFolder();
    folderEl = document.createElement('section');
    folderEl.className = 'doc is-open'; folderEl.style.opacity = 1; folderEl.style.visibility = 'visible';
    const list = f.id === 'pq' ? S.folder.docs : data.docs.filter((d) => d.folder === f.id);
    if (V === 'd') {
      const books = list.map((d) => mine.find((m) => m.id === d.id) || inFolder.find((m) => m.id === d.id)).filter(Boolean);
      folderEl.innerHTML = `<div class="doc__bar"><button class="px-iconbtn px-sl px-focusable" aria-label="Back to Library" data-folder-back>${icon('back')}</button><span class="doc__sp"></span><button class="px-iconbtn px-sl px-focusable" aria-label="Folder actions" aria-haspopup="menu" data-folder-more>${icon('more')}</button></div><div class="doc__sc"><div class="fd-head"><span class="fd__tab"></span><div class="fd__front"><h1 class="doc__t" dir="auto">${esc(f.name)}</h1><p class="doc__m plix-num">${esc(pl(list.length, 'document', 'documents'))}</p></div></div>${fdStack(books)}</div>`;
      document.querySelector('.app-main').appendChild(folderEl);
      PG.hydrate(folderEl);
      return;
    }
    folderEl.innerHTML = `<div class="doc__bar"><button class="px-iconbtn px-sl px-focusable" aria-label="Back to Library" data-folder-back>${icon('back')}</button><span class="doc__sp"></span><button class="px-iconbtn px-sl px-focusable" aria-label="Folder actions" aria-haspopup="menu" data-folder-more>${icon('more')}</button></div><div class="doc__sc"><h1 class="doc__t" dir="auto">${esc(f.name)}</h1><p class="doc__m plix-num">${esc(pl(list.length, 'document', 'documents'))}</p><div class="doc__rows">${list.map((d) => `<button type="button" class="row px-focusable" data-fade="${esc((mine.find((m) => m.id === d.id) || inFolder.find((m) => m.id === d.id) || {}).key || '')}"><span class="row__b"><span class="row__t" dir="auto">${esc(d.title)}</span><span class="row__m plix-num">${esc(`${P.mb(d.mb)}, ${covWord(d.pages)}`)}</span></span>${icon('chev')}</button>`).join('')}</div></div>`;
    document.querySelector('.app-main').appendChild(folderEl);
  }

  /* ---------- the pull: two springs (DS nav springs, see HANDOFF.md), one stand-in book ---------- */
  let R = null;
  const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
  const seg = (x, a, b) => clamp((x - a) / (b - a));
  const ss = (t) => t * t * (3 - 2 * t);
  const lerp = (a, b, t) => a + (b - a) * t;
  const springOf = (name) => ({ r: cssNum(`--plix-spring-${name}-response`) / 1000, z: cssNum(`--plix-spring-${name}-damping`) });
  function step(o, x, v, target, sp, dt) {
    const k = (2 * Math.PI / sp.r) ** 2, c = 4 * Math.PI * sp.z / sp.r;
    const n = Math.max(1, Math.ceil(dt * 240)); const h = dt / n;
    for (let i = 0; i < n; i++) { const a = -k * (o[x] - target) - c * o[v]; o[v] += a * h; o[x] += o[v] * h; }
  }
  const unrotated = (el) => { const t = el.style.transform; el.style.transform = 'none'; const r = el.getBoundingClientRect(); el.style.transform = t; return r; };

  function openBook(b, el) {
    if (R) return;
    if (b.gone) { peek(b); return; }
    const main = document.querySelector('.app-main');
    buildDoc(b);
    if (reduced() || !el) {
      docEl.style.transition = `opacity var(--plix-duration-fast) linear`; docEl.style.visibility = 'visible';
      requestAnimationFrame(() => { docEl.style.opacity = 1; docEl.classList.add('is-open'); });
      R = { b, el, fade: true };
      return;
    }
    if (el.classList.contains('fd')) { openFolderCard(b, el, main); return; }
    const m = main.getBoundingClientRect(), r0 = unrotated(el);
    const isCover = el.classList.contains('cv'), flat = el.classList.contains('bk--flat');
    const lean = parseFloat(el.dataset.lean || 0);
    const H = flat ? Math.round(r0.width) : Math.round(r0.height), spineW = flat ? Math.round(r0.height) : Math.round(r0.width);
    const W = isCover ? 12 : spineW;
    const coverH = H, coverW = isCover ? Math.round(r0.width) : Math.round(H * 0.72);
    const startX = isCover ? r0.left - m.left - W : flat ? r0.left - m.left : r0.left - m.left;
    const startY = flat ? r0.top - m.top - H : r0.top - m.top;
    const startZ = flat ? 90 : lean;
    const s1 = Math.min(200 / coverW, (m.height * 0.5) / coverH);
    const endX = (m.width - coverW * s1) / 2 - W, endY = m.height * 0.42 - coverH / 2;
    const pull = document.createElement('div');
    pull.className = 'pull'; pull.setAttribute('aria-hidden', 'true');
    const colorStyle = `--c:var(--plix-tag-${b.col});--on:var(--plix-tag-${b.col}-on)`;
    const page = b.isDoc ? P.docPaper(b.raw, 0, 'paper--m', 'First page') : P.paper(b.id, 0, 'paper--m', 'First page');
    pull.innerHTML = `<div class="p-page">${page}</div><div class="p-z" style="width:${W}px;height:${H}px"><div class="p-book" style="transform-origin:${W}px 50%">
      ${isCover ? '' : `<div class="p-spine"><div class="bk ${sizeCls(spineW)} ${b.gone ? 'bk--gone' : ''}" style="${colorStyle};--w:${spineW}px">${spineInner(b, spineW)}</div></div>`}
      <div class="p-cover" style="left:${W}px;width:${coverW}px"><div class="cv cv--edge" style="${colorStyle}">${coverInner(b)}</div></div></div></div>`;
    main.appendChild(pull);
    PG.hydrate(pull);
    el.style.visibility = 'hidden';
    const zEl = pull.querySelector('.p-z'), bookEl = pull.querySelector('.p-book'), coverEl = pull.querySelector('.p-cover'), pageEl = pull.querySelector('.p-page');

    // neighbours close the gap
    const gap = parseFloat(getComputedStyle(el.parentElement).columnGap) || 0;
    const shift = el.getBoundingClientRect().width + gap;
    const hood = []; for (let n = el.nextElementSibling, i = 0; n; n = n.nextElementSibling, i++) hood.push({ el: n, p: 0, v: 0, delay: i * 14 });

    R = { b, el, pull, zEl, bookEl, coverEl, pageEl, hood, shift, dir: 1, x: 0, vx: 0, y: 0, vy: 0, last: performance.now(), startX, startY, startZ, endX, endY, s1, coverW, coverH, W, H, isCover, mw: m.width, mh: m.height, sX: springOf('nav-lens-trail'), sY: springOf('nav-scan-fall'), sN: springOf('nav-lens-lead'), since: performance.now() };
    pull.addEventListener('click', reverse);
    paint();
    requestAnimationFrame(tick);
  }
  function openFolderCard(b, el, main) {
    const m = main.getBoundingClientRect(), r0 = el.getBoundingClientRect();
    const pull = document.createElement('div');
    pull.className = 'pull'; pull.setAttribute('aria-hidden', 'true');
    const clone = el.cloneNode(true); clone.removeAttribute('data-k'); clone.classList.remove('px-focusable'); clone.tabIndex = -1; clone.style.margin = '0';
    const papers = pageOf(b) || '';
    pull.innerHTML = `<div class="p-page">${papers}</div><div class="p-fd" style="width:${r0.width}px;height:${r0.height}px"></div>`;
    const fdEl = pull.querySelector('.p-fd'); fdEl.appendChild(clone);
    main.appendChild(pull);
    PG.hydrate(pull);
    el.style.visibility = 'hidden';
    const hood = [];
    if (el.parentElement.classList.contains('fds')) {
      const overlap = parseFloat(getComputedStyle(el.nextElementSibling || el).marginTop) || 0;
      const sh = el.getBoundingClientRect().height + overlap;
      for (let n = el.nextElementSibling, i = 0; n; n = n.nextElementSibling, i++) hood.push({ el: n, p: 0, v: 0, delay: i * 14 });
      pull.dataset.sh = sh;
    }
    const shift = parseFloat(pull.dataset.sh || 0);
    R = { b, el, pull, fd: true, fdEl, frontEl: clone.querySelector('.fd__front'), pageEl: pull.querySelector('.p-page'), hood, shift, dir: 1, x: 0, vx: 0, y: 0, vy: 0, last: performance.now(), startX: r0.left - m.left, startY: r0.top - m.top, endX: (m.width - r0.width) / 2, endY: m.height * 0.34 - r0.height / 2, w: r0.width, h: r0.height, mw: m.width, mh: m.height, sX: springOf('nav-lens-trail'), sY: springOf('nav-scan-fall'), sN: springOf('nav-lens-lead'), since: performance.now() };
    pull.addEventListener('click', reverse);
    paint();
    requestAnimationFrame(tick);
  }
  function reverse() { if (!R || R.fade) return; R.dir = -R.dir; R.since = performance.now(); if (R.pull.hidden) { R.pull.hidden = false; docEl.classList.remove('is-open'); R.last = performance.now(); requestAnimationFrame(tick); } }
  function reveal(l, t, w, h, ex, y) {
    const L = lerp(l, 0, ex), T = lerp(t, 0, ex), Ri = lerp(R.mw - l - w, 0, ex), B = lerp(R.mh - t - h, 0, ex);
    R.pageEl.style.opacity = y > 0.02 ? 1 : 0;
    R.pageEl.style.clipPath = `inset(${T.toFixed(1)}px ${Ri.toFixed(1)}px ${B.toFixed(1)}px ${L.toFixed(1)}px round ${lerp(cssNum('--plix-radius-sm'), 0, ex).toFixed(1)}px)`;
  }
  function paint() {
    if (R.fd) { paintFolder(); return; }
    const { x, y, W, H, coverW, coverH, s1 } = R;
    const go = ss(seg(x, 0.22, 1));
    const lift = Math.sin(seg(x, 0, 0.7) * Math.PI) * cssNum('--plix-space-8');
    const px = lerp(R.startX, R.endX, go), py = lerp(R.startY, R.endY, go) - lift;
    const z = R.startZ * (1 - ss(seg(x, 0, 0.4)));
    const turn = R.isCover ? -90 : -90 * ss(seg(x, 0.25, 0.9));
    const s = lerp(1, s1, go);
    R.zEl.style.transform = `translate3d(${px.toFixed(2)}px, ${py.toFixed(2)}px, 0) rotate(${z.toFixed(2)}deg)`;
    R.bookEl.style.transform = `rotateY(${turn.toFixed(2)}deg) scale(${s.toFixed(4)})`;
    const open = ss(seg(y, 0, 0.75));
    R.coverEl.style.transform = `rotateY(${(90 - 118 * open).toFixed(2)}deg)`;
    const ex = ss(seg(y, 0.3, 1));
    const cL = (R.mw - coverW * s1) / 2, cT = R.mh * 0.42 - coverH * s1 / 2, cW = coverW * s1, cH = coverH * s1;
    reveal(cL, cT, cW, cH, ex, y);
    const docO = seg(y, 0.72, 1);
    docEl.style.opacity = docO; docEl.style.visibility = docO > 0 ? 'visible' : 'hidden';
  }
  function paintFolder() {
    const { x, y, w, h } = R;
    const go = ss(x);
    const px = lerp(R.startX, R.endX, go), py = lerp(R.startY, R.endY, go);
    R.fdEl.style.transform = `translate3d(${px.toFixed(2)}px, ${py.toFixed(2)}px, 0)`;
    const open = ss(seg(y, 0, 0.7));
    R.frontEl.style.transform = `rotateX(${(-108 * open).toFixed(2)}deg)`;
    const ex = ss(seg(y, 0.28, 1));
    const inset = cssNum('--plix-space-5');
    reveal(R.endX + inset, R.endY + inset, w - inset * 2, h - inset, ex, y);
    R.fdEl.style.opacity = 1 - seg(y, 0.55, 0.85);
    const docO = seg(y, 0.72, 1);
    docEl.style.opacity = docO; docEl.style.visibility = docO > 0 ? 'visible' : 'hidden';
  }
  function tick(now) {
    if (!R || R.fade || R.pull.hidden) return;
    const dt = Math.min(0.034, (now - R.last) / 1000); R.last = now;
    if (R.dir > 0) { if (R.x > 0.82) R.tY = 1; else R.tY = R.tY || 0; R.tX = 1; }
    else { R.tY = 0; R.tX = R.y < 0.22 ? 0 : R.tX; }
    step(R, 'x', 'vx', R.tX, R.sX, dt); step(R, 'y', 'vy', R.tY, R.sY, dt);
    const nTarget = R.dir > 0 && R.x > 0.2 ? -R.shift : 0;
    R.hood.forEach((n) => { if (now - R.since >= n.delay) { n.t = nTarget; } step(n, 'p', 'v', n.t || 0, R.sN, dt); n.el.style.setProperty(R.fd ? '--ny' : '--nx', `${n.p.toFixed(2)}px`); });
    paint();
    const settledN = R.hood.every((n) => Math.abs(n.p - (n.t || 0)) < 0.2 && Math.abs(n.v) < 1);
    if (R.dir > 0 && R.y > 0.995 && Math.abs(R.vy) < 0.05 && settledN) { R.pull.hidden = true; docEl.style.opacity = 1; docEl.classList.add('is-open'); return; }
    if (R.dir < 0 && R.x < 0.004 && R.y < 0.004 && Math.abs(R.vx) < 0.05 && settledN) { endPull(); return; }
    requestAnimationFrame(tick);
  }
  function endPull() {
    if (!R) return;
    if (R.el) R.el.style.visibility = '';
    if (R.pull) R.pull.remove();
    R.hood && R.hood.forEach((n) => { n.el.style.removeProperty('--nx'); n.el.style.removeProperty('--ny'); });
    if (docEl) { docEl.remove(); docEl = null; }
    R = null;
  }
  function closeDoc() {
    if (!R) return;
    if (R.fade) { docEl.style.opacity = 0; docEl.classList.remove('is-open'); setTimeout(endPull, 170); return; }
    R.dir = -1; R.since = performance.now();
    R.pull.hidden = false; docEl.classList.remove('is-open'); R.last = performance.now(); requestAnimationFrame(tick);
  }

  /* ---------- add pages: the book visibly gets fatter ---------- */
  const ADD = 12; // the demo adds a few classes' worth so the change is easy to see in one press
  let growing = false, added = 0;
  function addPages() {
    if (EMPTY || R || growing || added >= 1) return;
    const b = mine.find((x) => x.id === 'mth101'); if (!b) return;
    const el = document.querySelector('[data-k="mine:mth101"]'); if (!el) return;
    const sc = document.querySelector('.scroll'); sc.scrollTop = 0; sc.dispatchEvent(new Event('scroll'));
    const from = b.pages, to = from + ADD;
    b.pages = to; added++;
    const isCover = el.classList.contains('cv'), isFd = el.classList.contains('fd');
    const prop = isFd ? '--fh' : '--w';
    const wFrom = isFd ? fhOf(from) : isCover ? edgeOf(from) : wOf(from), wTo = isFd ? fhOf(to) : isCover ? edgeOf(to) : wOf(to);
    const edge = el.querySelector('[data-edge]'), nEl = el.querySelector('[data-n]');
    const heroN = document.querySelector('[data-hero-n]');
    const label = (p) => (el.classList.contains('bk') ? num(p) : covWord(p));
    const sp = springOf('nav-lens-lead');
    const finish = () => { growing = false; if (isCover && edge) { edge.style.setProperty('--edge', `${wTo}px`); edge.innerHTML = stripes(wTo); } else el.style.setProperty(prop, `${wTo}px`); if (nEl) nEl.textContent = label(to); if (heroN) heroN.textContent = heroN.textContent.replace(/^[^,]*/, covWord(to)); };
    P.snackbar(`Added ${ADD} pages to ${b.title}`);
    window.parent !== window && window.parent.postMessage({ type: 'lib-added', added }, '*');
    if (reduced()) { finish(); return; }
    growing = true;
    const o = { p: 0, v: 0 }; let last = performance.now();
    const fr = (now) => {
      const dt = Math.min(0.034, (now - last) / 1000); last = now;
      step(o, 'p', 'v', 1, sp, dt);
      const t = clamp(o.p, 0, 1.2);
      if (isCover && edge) edge.style.setProperty('--edge', `${(wFrom + (wTo - wFrom) * t).toFixed(2)}px`);
      else el.style.setProperty(prop, `${(wFrom + (wTo - wFrom) * t).toFixed(2)}px`);
      if (nEl) nEl.textContent = label(Math.round(from + (to - from) * clamp(t)));
      if (Math.abs(o.p - 1) > 0.002 || Math.abs(o.v) > 0.02) requestAnimationFrame(fr); else finish();
    };
    requestAnimationFrame(fr);
  }

  /* ---------- wiring ---------- */
  function sortMenu(btn) {
    P.menu(btn, [...['Last updated', 'Name', 'Size'].map((label) => ({ label, radio: true, checked: label === sortBy, run: () => { sortBy = label; draw(); } })), '-', { label: 'New folder', icon: 'folderAdd', run: () => P.note('New folder (S10-folder)') }], 'app-menu--top');
  }
  function toggleFind() {
    const box = document.querySelector('[data-find]'); box.hidden = !box.hidden;
    if (!box.hidden) box.querySelector('input').focus();
    else { box.querySelector('input').value = ''; query = ''; draw(); }
  }
  function wire() {
    let timer = null, longed = false, downAt = null;
    const main = document.querySelector('.app-main');
    addEventListener('pointerdown', (e) => {
      const el = e.target.closest('[data-k]'); if (!el || e.button) return;
      longed = false; downAt = [e.clientX, e.clientY];
      timer = setTimeout(() => { longed = true; timer = null; const b = find(el.dataset.k); if (b) peek(b); }, 420);
    });
    addEventListener('pointermove', (e) => { if (timer && downAt && Math.hypot(e.clientX - downAt[0], e.clientY - downAt[1]) > 10) { clearTimeout(timer); timer = null; } });
    const stop = () => { if (timer) { clearTimeout(timer); timer = null; } };
    addEventListener('pointerup', stop); addEventListener('pointercancel', stop);
    main.addEventListener('contextmenu', (e) => { const el = e.target.closest('[data-k]'); if (!el) return; e.preventDefault(); stop(); const b = find(el.dataset.k); if (b) peek(b); });
    document.addEventListener('click', (e) => {
      const nav = e.target.closest('[data-nav], [data-fab]');
      if (nav) { e.stopPropagation(); if (nav.dataset.fab !== undefined) P.note(R ? 'Add pages (S12)' : 'Scanner (S20)'); else if (nav.dataset.nav !== 'library') P.note(nav.textContent.trim()); else if (R) closeDoc(); else closeFolder(); return; }
      const n = e.target.closest('[data-n]'); if (n) { closePeek(); P.note(n.dataset.n); return; }
      const r = e.target.closest('[data-retry]'); if (r) { closePeek(); retry(r.dataset.retry); return; }
      if (e.target.closest('[data-close-peek]')) { closePeek(); return; }
      const po = e.target.closest('[data-peek-open]');
      if (po) { const b = find(po.dataset.peekOpen); closePeek(); const el = document.querySelector(`[data-k="${po.dataset.peekOpen}"]`); if (b && el) openBook(b, el); return; }
      if (e.target.closest('[data-peek]') && !e.target.closest('.px-sheet')) { closePeek(); return; }
      if (e.target.closest('[data-doc-back]')) { closeDoc(); return; }
      if (e.target.closest('[data-folder-back]')) { closeFolder(); return; }
      const fm = e.target.closest('[data-folder-more]'); if (fm) { P.menu(fm, [{ label: 'Rename folder', icon: 'rename', run: () => P.note('Rename folder (S11)') }, '-', { label: 'Delete folder', icon: 'del', danger: true, run: () => P.note('Delete folder (S11)') }], 'app-menu--top'); return; }
      const fa = e.target.closest('[data-fade]'); if (fa) { const b = find(fa.dataset.fade); if (b) openBook(b, null); else P.note('Open document (S12)'); return; }
      const f = e.target.closest('[data-folder]'); if (f) { buildFolder(folders.find((x) => x.id === f.dataset.folder)); return; }
      if (e.target.closest('[data-find-btn]')) { toggleFind(); return; }
      const so = e.target.closest('[data-sort]'); if (so) { sortMenu(so); return; }
      const bk = e.target.closest('[data-k]');
      if (bk) { if (longed) { longed = false; return; } const b = find(bk.dataset.k); if (b) openBook(b, bk); }
    }, true);
    document.addEventListener('keydown', (e) => { if (e.key === 'Escape') { if (document.querySelector('[data-peek]')) closePeek(); else if (R) closeDoc(); else closeFolder(); } });
    document.addEventListener('input', (e) => { if (e.target.matches('[data-q]')) { query = e.target.value; draw(); } });
    addEventListener('message', (e) => { if (e.data && e.data.type === 'lib-add-pages') addPages(); });
    
  }

  P.mount({
    screen: 'S10', dir: 'a', nav: 'library',
    render: () => `
      <div class="app-bar"><div class="px-appbar"><h2 class="px-appbar__title t-fade" aria-hidden="true">Library</h2>
        <div class="px-appbar__actions"><button class="px-iconbtn px-sl px-focusable" aria-label="Search your documents" data-find-btn>${icon('search')}</button>
        <button class="px-iconbtn px-sl px-focusable" aria-label="Sort and new folder" aria-haspopup="menu" data-sort>${icon('sort')}</button></div></div></div>
      <h1 class="app-largetitle">Library</h1>
      <div class="find" data-find hidden><div class="px-search">${icon('search')}<input class="px-search__input" type="search" placeholder="Search your documents" aria-label="Search your documents" data-q></div></div>
      <div class="lib" data-lib>${renderLib()}</div>
      <div class="app-pad"></div>`,
    fab: () => P.fab('Scan', 'scanFilled', 'Scan'),
    after: () => { wire(); PG.hydrate(document.querySelector('[data-lib]')); }
  });
})();

/* n036 Library, three versions. ?v=a course wall, ?v=b grouped list, ?v=c pick up; ?s=docs|saved|empty. Real demo data (_shared/data.js, slice-2/s2-data.js). */
(function () {
  'use strict';
  const { data, icon, esc } = P;
  const D = S2.D, PG = window.PlixPages;
  const Q = new URLSearchParams(location.search);
  const V = ['a', 'b', 'c'].includes(Q.get('v')) ? Q.get('v') : 'a';
  const START = ['docs', 'saved', 'empty'].includes(Q.get('s')) ? Q.get('s') : 'docs';
  const EMPTY = START === 'empty';
  document.documentElement.dataset.v = V;

  const SVG = '../../../../05b_Illustration/svg/';
  const art = (name, cls = '') => `<img class="art ${cls}" data-untile src="${SVG}${name}.svg" alt="">`;
  const SUBJ = { mth: 'mathematics', chm: 'chemistry', phy: 'physics', gst: 'english', bio: 'microbiology', csc: 'computer-science', sma: 'statistics', eco: 'economics' };
  const subjArt = (s) => art(`subjects/${SUBJ[s.subj] || 'mathematics'}`);

  const docs = data.docs;
  const subjects = docs.filter((d) => d.spec.code);
  const others = docs.filter((d) => !d.spec.code);
  const flags = (d) => { const f = [P.status(d), P.syncState(d)].filter(Boolean).join(''); return f ? `<span class="flags">${f}</span>` : ''; };
  const docQ = (d) => esc(`${d.title} ${d.spec.code || ''}`.toLowerCase());
  const resQ = (r) => esc(`${r.title} ${r.code || ''} ${r.type || ''} ${r.by ? r.by.h : ''}`.toLowerCase());
  const docLabel = (d) => esc(`${d.title}, ${P.sizePages(d)}, updated ${d.updated}${P.flagWords(d)}`);
  const lastAdded = (d) => (d.sessions && d.sessions.length ? d.sessions[d.sessions.length - 1].n : 0);
  const resources = [...D.saved, ...D.downloads, ...D.shared.map((s) => s.r)];
  const findRes = (id) => resources.find((r) => r.id === id);

  // ---------- shared pieces ----------
  const roundBtn = (ic, label, attrs) => `<button type="button" class="ic px-focusable" aria-label="${esc(label)}" ${attrs}>${icon(ic)}</button>`;
  const head = (actions = true) => `<div class="app-bar"><div class="px-appbar"><h2 class="px-appbar__title t-fade" aria-hidden="true">Library</h2>
      <div class="px-appbar__actions">${actions ? `${V === 'b' ? '' : roundBtn('search', 'Search your documents', 'data-find')}${roundBtn('sort', 'Sort and new folder', 'aria-haspopup="menu" data-sort')}` : ''}</div></div></div>
    <h1 class="app-largetitle">Library</h1>`;
  const field = (open) => `<div class="find" data-find-box ${open ? '' : 'hidden'}><label class="find__in"><span class="vh">Search your documents</span>${icon('search')}<input type="search" placeholder="Search your documents" data-q-input></label></div>`;
  const none = `<p class="none" data-none hidden>Nothing here matches that.</p>`;
  const rowArrow = `<span class="arr" aria-hidden="true">${icon('arrowRight')}</span>`;

  // one row, used by every list in the three versions. data-press + data-go are read by the press and the router below.
  function row(o) {
    return `<div class="row ${o.cls || ''} px-focusable" role="button" tabindex="0" data-press data-go="${esc(o.go)}" ${o.q ? `data-q="${o.q}"` : ''} aria-label="${o.label}">
      <span class="row__lead ${o.leadCls || ''}" data-art>${o.lead}</span>
      <span class="row__body"><span class="row__t" dir="auto">${esc(o.t)}</span>${o.m ? `<span class="row__m">${o.m}</span>` : ''}${o.m2 ? `<span class="row__m">${o.m2}</span>` : ''}${o.extra || ''}</span>
      ${o.trail === undefined ? rowArrow : o.trail}</div>`;
  }
  const page = (d) => `<span class="thumb">${P.docPaper(d, 0, 'paper--s', `${d.title}, first page`)}</span>`;
  const docRow = (d) => row({ go: `doc:${d.id}`, q: docQ(d), label: docLabel(d), lead: page(d), t: d.title, m: P.sizePages(d), m2: `Updated ${esc(d.updated)}`, extra: flags(d), leadCls: 'row__lead--page' });
  const folderRow = (f) => row({ go: `folder:${f.id}`, q: esc(f.name.toLowerCase()), label: esc(`${f.name}, ${P.pl(f.n, 'document', 'documents')}`), lead: icon('folder'), leadCls: 'row__lead--icon', t: f.name, m: P.pl(f.n, 'document', 'documents') });

  const resLead = (r) => `<span class="thumb">${P.paper(r.id, 0, 'paper--s', `${r.title}, first page`)}</span>`;
  const offlineFlag = `<span class="flag">${icon('download')}Ready offline</span>`;
  function savedRow(r) {
    if (r.removed) return row({ cls: 'is-gone', go: 'note:Remove from Saved', q: resQ(r), label: esc(`${r.title}. No longer available`), lead: art('s14-removed-row'), leadCls: 'row__lead--art', t: r.title, m: 'No longer available', trail: '' });
    return row({ go: `res:${r.id}`, q: resQ(r), label: esc(`${r.title}, ${r.type}, ${P.sizePages(r)}, shared by ${r.by.h}${r.downloaded ? ', ready offline' : ''}`), lead: resLead(r), leadCls: 'row__lead--page', t: r.title, m: `${esc(r.type)}`, m2: P.sizePages(r), extra: `<span class="row__tag">${P.tag(r.by)}${r.downloaded ? offlineFlag : ''}</span>` });
  }
  const trash = (r) => `<button type="button" class="ic ic--plain px-focusable" aria-label="${esc(`Delete download, ${r.title}`)}" data-n="Delete download">${icon('del')}</button>`;
  const downloadRow = (r) => row({ go: `res:${r.id}`, q: resQ(r), label: esc(`Open ${r.title}, ${P.sizePages(r)}, ready offline`), lead: resLead(r), leadCls: 'row__lead--page', t: r.title, m: P.sizePages(r), m2: `Downloaded ${esc(r.when)}`, trail: trash(r) });
  const requestsRow = () => D.requests.length ? row({ go: 'note:Requests (S17)', label: esc(`Requests, ${P.pl(D.requests.length, 'person wants', 'people want')} to send you a file`), lead: art('s16-requests-row'), leadCls: 'row__lead--art', t: `Requests (${P.num(D.requests.length)})`, m: `${esc(D.requests[0].by.h)} and ${P.pl(D.requests.length - 1, 'other', 'others')} want to send you files` }) : '';
  function sharedCard(it) {
    const r = it.r;
    return `<div class="sh" ${''}data-q="${resQ(r)} ${esc(it.by.h)}">
      <div class="sh__who">${P.tag(it.by)}<span class="sh__when">${esc(it.when)}</span>${it.isNew ? '<span class="sh__new">New</span>' : ''}</div>
      ${it.note ? `<p class="sh__note" dir="auto">${esc(it.note)}</p>` : ''}
      ${it.removed
        ? `<div class="row is-gone row--flat"><span class="row__lead row__lead--art">${art('s14-removed-row')}</span><span class="row__body"><span class="row__t" dir="auto">${esc(r.title)}</span><span class="row__m">No longer available</span></span></div>`
        : row({ cls: 'row--flat', go: `res:${r.id}`, label: esc(`${r.title}, ${P.sizePages(r)}`), lead: resLead(r), leadCls: 'row__lead--page', t: r.title, m: P.sizePages(r), trail: '' })}
      ${it.removed ? '' : `<div class="sh__acts"><span class="flag">${icon(it.kind === 'ref' ? 'globe' : 'lock')}${it.kind === 'ref' ? 'Public resource' : 'Private copy'}</span>${it.saved ? `<span class="flag flag--ink">${icon('tick')}Saved</span>` : `<button type="button" class="pill pill--grey pill--sm px-focusable" data-n="Save to Library">Save</button>`}</div>`}
    </div>`;
  }
  const storage = () => { const { used, total } = D.phone, pct = Math.round((used / total) * 100), mb = D.downloads.reduce((a, r) => a + r.mb, 0);
    return `<div class="store"><div class="px-progress px-progress--meter"><div class="px-progress__label"><span>Phone storage</span><span class="px-progress__value">${used.toFixed(1)} GB of ${P.num(total)} GB used</span></div>
      <div class="px-progress__bar" role="progressbar" aria-label="Phone storage" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${pct}"><i style="--value:${pct}%"></i></div></div>
      <p class="store__n">${P.pl(D.downloads.length, 'download', 'downloads')} use ${P.mb(mb)}</p></div>`; };

  // empty states: the copy deck's own lines, in every version
  const EMPTIES = {
    docs: { art: 's10-empty-library', head: 'Scan your first class.', body: 'Each subject stays one document.' },
    saved: { art: 's14-empty-saved', head: 'Save resources from Explore.', explore: true },
    shared: { art: 's16-empty-shared', head: 'Files your friends send you land here.' },
    downloads: { art: 's15-empty-downloads', head: 'Downloads you make show up here, ready offline.' }
  };
  const emptyActions = (cls = '') => `<div class="acts ${cls}"><button type="button" class="pill pill--ink px-focusable" data-n="Scanner (S20)">${icon('scan')}Scan</button><button type="button" class="pill pill--grey px-focusable" data-n="Import (S22)">${icon('fileImport')}Import PDF</button></div>`;
  const exploreBtn = `<button type="button" class="pill pill--ink px-focusable" data-n="Explore">${icon('navExplore')}Explore</button>`;

  // ---------- A · Course wall ----------
  const A = {
    tile(d, i) {
      const cls = i === 0 ? 'tile--tall' : d.id === 'csc101' ? 'tile--wide' : '';
      const paperBit = i === 0 ? `<span class="tile__page">${P.docPaper(d, d.pages - 1, 'paper--m', `${d.title}, latest page`)}</span>` : '';
      const addBit = i === 0 ? `<button type="button" class="add px-focusable" data-n="Add pages (S12)" aria-label="Add pages to ${esc(d.title)}">${icon('plus')}</button>` : '';
      return `<div class="tile ${cls} px-focusable" role="button" tabindex="0" data-press data-go="doc:${d.id}" data-q="${docQ(d)}" aria-label="${docLabel(d)}">
        <span class="tile__art" data-art>${subjArt(d.spec)}</span>
        <span class="tile__text"><span class="tile__code">${esc(d.spec.code)}</span><span class="tile__sub">${P.pages(d.pages)}</span>${i === 0 ? `<span class="tile__sub">Updated ${esc(d.updated)}</span>` : ''}${flags(d)}</span>
        ${paperBit}${addBit}</div>`;
    },
    savedTile(r) {
      if (r.removed) return `<div class="tile tile--res is-gone px-focusable" role="button" tabindex="0" data-press data-go="note:Remove from Saved" data-q="${resQ(r)}" aria-label="${esc(`${r.title}. No longer available`)}"><span class="tile__art" data-art>${art('s14-removed-row')}</span><span class="tile__text"><span class="tile__title" dir="auto">${esc(r.title)}</span><span class="tile__sub">No longer available</span></span></div>`;
      return `<div class="tile tile--res px-focusable" role="button" tabindex="0" data-press data-go="res:${r.id}" data-q="${resQ(r)}" aria-label="${esc(`${r.title}, ${r.type}, ${P.sizePages(r)}, shared by ${r.by.h}${r.downloaded ? ', ready offline' : ''}`)}">
        <span class="tile__art" data-art>${subjArt(r.spec)}</span>
        <span class="tile__text"><span class="tile__code">${esc(r.code || '')}</span><span class="tile__title" dir="auto">${esc(r.type)}</span><span class="tile__sub">${P.pages(r.pages)}</span>${r.downloaded ? offlineFlag : ''}</span></div>`;
    },
    folderTile: (f) => `<div class="tile tile--fol px-focusable" role="button" tabindex="0" data-press data-go="folder:${f.id}" data-q="${esc(f.name.toLowerCase())}" aria-label="${esc(`${f.name}, ${P.pl(f.n, 'document', 'documents')}`)}"><span class="tile__ico" data-art>${icon('folder')}</span><span class="tile__text"><span class="tile__name">${esc(f.name)}</span><span class="tile__sub">${P.pl(f.n, 'document', 'documents')}</span></span></div>`,
    emptyTile(k) {
      const e = EMPTIES[k];
      return `<div class="tile tile--wide tile--empty"><span class="tile__art" data-art>${art(e.art)}</span><span class="tile__text"><span class="tile__head">${esc(e.head)}</span>${e.body ? `<span class="tile__sub">${esc(e.body)}</span>` : ''}</span>${k === 'saved' ? `<span class="acts">${exploreBtn}</span>` : ''}</div>`;
    },
    panel(tab) {
      if (EMPTY) {
        if (tab === 'docs') return `<div class="wall">${A.emptyTile('docs')}<div class="tile tile--act tile--ink" role="button" tabindex="0" data-n="Scanner (S20)" aria-label="Scan"><span class="tile__ico">${icon('scan')}</span><span class="tile__name">Scan</span></div><div class="tile tile--act" role="button" tabindex="0" data-n="Import (S22)" aria-label="Import PDF"><span class="tile__ico">${icon('fileImport')}</span><span class="tile__name">Import PDF</span></div></div>`;
        return `<div class="wall">${A.emptyTile(tab)}</div>`;
      }
      if (tab === 'saved') return `<div class="wall wall--res">${D.saved.map(A.savedTile).join('')}</div>`;
      if (tab === 'shared') return `<div class="stack">${requestsRow()}${D.shared.map(sharedCard).join('')}</div>`;
      if (tab === 'downloads') return `<div class="stack">${storage()}<div class="rows">${D.downloads.map(downloadRow).join('')}</div></div>`;
      return `<div class="wall">${subjects.map(A.tile).join('')}</div>
        <section class="sec" data-sec><h2 class="sec__h">Folders</h2><div class="fols">${data.folders.map(A.folderTile).join('')}</div></section>
        <section class="sec" data-sec><h2 class="sec__h">Other documents</h2><div class="rows">${others.map(docRow).join('')}</div></section>`;
    },
    render(tab) {
      const tabs = [['docs', 'Documents'], ['shared', 'Shared'], ['saved', 'Saved'], ['downloads', 'Downloads']];
      return `${head()}${field()}<div class="app-tabs seg-band"><div class="px-seg px-seg--block lib-seg" role="radiogroup" aria-label="Library">${tabs.map(([k, l]) => `<button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="${k === tab}" data-tab="${k}"${k === 'shared' && !EMPTY ? ` aria-label="Shared with me, ${P.num(data.shared)} new"` : ''}>${l}${k === 'shared' && !EMPTY ? `<span class="seg-n">${P.badge(data.shared)}</span>` : ''}</button>`).join('')}</div></div>
        <section class="panel" data-panel>${A.panel(tab)}${none}</section><div class="app-pad"></div>`;
    }
  };

  // ---------- B · Grouped list ----------
  const B = {
    dirRow: (k, t, a, n) => row({ go: `list:${k}`, label: esc(`${t}${n ? `, ${n}` : ''}`), lead: art(a), leadCls: 'row__lead--art', t, trail: `<span class="trail">${n ? `<span class="trail__n">${esc(n)}</span>` : ''}${rowArrow}</span>` }),
    dir: () => `<div class="card">${B.dirRow('shared', 'Shared with me', 's16-empty-shared', EMPTY ? '' : `${P.num(data.shared)} new`)}${B.dirRow('saved', 'Saved', 's14-empty-saved', EMPTY ? '' : P.num(D.saved.length))}${B.dirRow('downloads', 'Downloads', 's15-empty-downloads', EMPTY ? '' : P.num(D.downloads.length))}</div>`,
    grp: (t, rows) => rows ? `<section class="grp" data-sec><h2 class="grp__h">${esc(t)}</h2><div class="card">${rows}</div></section>` : '',
    render() {
      const search = `<div class="find find--open">${`<label class="find__in"><span class="vh">Search your documents</span>${icon('search')}<input type="search" placeholder="Search your documents" data-q-input></label>`}</div>`;
      if (EMPTY) return `${head()}${search}
        <section class="grp"><div class="card card--hero"><span class="hero__art">${art(EMPTIES.docs.art)}</span><h2 class="hero__h">${esc(EMPTIES.docs.head)}</h2><p class="hero__p">${esc(EMPTIES.docs.body)}</p>${emptyActions('acts--center')}</div></section>
        <section class="grp">${B.dir()}</section><div class="app-pad"></div>`;
      const week = subjects.filter((d) => d.thisWeek).concat(others.filter((d) => d.thisWeek));
      const earlier = docs.filter((d) => !week.includes(d));
      return `${head()}${search}<section class="grp">${B.dir()}</section>
        ${B.grp('This week', week.map(docRow).join(''))}
        ${B.grp('Earlier', earlier.map(docRow).join(''))}
        ${B.grp('Folders', data.folders.map(folderRow).join(''))}
        ${none}<div class="app-pad"></div>`;
    }
  };

  // ---------- C · Pick up ----------
  const C = {
    hero(d) {
      const n = Math.min(4, d.pages), last = Array.from({ length: n }, (_, i) => d.pages - n + i);
      return `<div class="pick px-focusable" role="button" tabindex="0" data-press data-go="doc:${d.id}" data-q="${docQ(d)}" aria-label="${docLabel(d)}">
        <span class="pick__art" data-art>${subjArt(d.spec)}</span>
        <div class="pick__top"><span class="pick__code">${esc(d.spec.code)}</span><span class="pick__m">${P.pages(d.pages)}, ${P.num(lastAdded(d))} added ${esc(d.updated)}</span></div>
        <div class="pick__strip">${last.map((i) => P.docPaper(d, i, 'paper--s', `${d.title}, page ${i + 1}`)).join('')}</div>
        <div class="pick__acts"><button type="button" class="pill pill--ink px-focusable" data-n="Add pages (S12)">${icon('plus')}Add pages</button></div></div>`;
    },
    card: (d) => `<div class="sheet px-focusable" role="button" tabindex="0" data-press data-go="doc:${d.id}" data-q="${docQ(d)}" aria-label="${docLabel(d)}">
      <span class="sheet__crop" data-art>${P.docPaper(d, 0, 'paper--m', `${d.title}, first page`)}</span>
      <span class="sheet__body"><span class="sheet__code" dir="auto">${esc(d.spec.code || d.title)}</span><span class="sheet__m">${P.pages(d.pages)}</span><span class="sheet__m">Updated ${esc(d.updated)}</span>${flags(d)}</span></div>`,
    othersBlock(k, t, inner, n) {
      const see = n > 3 ? `<button type="button" class="ic px-focusable" data-go="list:${k}" aria-label="See all: ${esc(t)}">${icon('arrowRight')}</button>` : '';
      return `<section class="sec" data-sec="${k}"><div class="sec__row"><h2 class="sec__h">${esc(t)}</h2>${see}</div>${inner}</section>`;
    },
    emptyOther(k) {
      const e = EMPTIES[k], titles = { shared: 'Shared with me', saved: 'Saved', downloads: 'Downloads' };
      return `<div class="row row--static"><span class="row__lead row__lead--art">${art(e.art)}</span><span class="row__body"><span class="row__t">${titles[k]}</span><span class="row__m">${esc(e.head)}</span></span>${k === 'saved' ? `<span class="trail">${exploreBtn}</span>` : ''}</div>`;
    },
    panel(tab) {
      if (EMPTY) {
        if (tab === 'docs') return `<div class="stack"><div class="pick pick--empty"><span class="hero__art">${art(EMPTIES.docs.art)}</span><h2 class="hero__h">${esc(EMPTIES.docs.head)}</h2><p class="hero__p">${esc(EMPTIES.docs.body)}</p>${emptyActions('acts--center')}</div></div>`;
        return `<div class="stack"><div class="rows">${['shared', 'saved', 'downloads'].map(C.emptyOther).join('')}</div></div>`;
      }
      if (tab === 'others') {
        return C.othersBlock('shared', 'Shared with me', `<div class="rows">${requestsRow()}${D.shared.slice(0, 3).map((it) => row({ go: `res:${it.r.id}`, q: resQ(it.r), label: esc(`${it.r.title}, from ${it.by.h}`), lead: resLead(it.r), leadCls: 'row__lead--page', t: it.r.title, m: `From ${esc(it.by.h)}`, m2: esc(it.when), extra: it.isNew ? '<span class="sh__new">New</span>' : '' })).join('')}</div>`, D.shared.length)
          + C.othersBlock('saved', 'Saved', `<div class="rows">${D.saved.slice(0, 3).map(savedRow).join('')}</div>`, D.saved.length)
          + C.othersBlock('downloads', 'Downloads', `<div class="rows">${D.downloads.slice(0, 3).map(downloadRow).join('')}</div>`, D.downloads.length);
      }
      const [lead, ...rest] = docs;
      return `<div class="stack">${C.hero(lead)}</div>
        <section class="sec" data-sec><h2 class="sec__h">Your subjects</h2><div class="sheets">${rest.map(C.card).join('')}</div></section>
        <section class="sec" data-sec><h2 class="sec__h">Folders</h2><div class="rows">${data.folders.map(folderRow).join('')}</div></section>`;
    },
    render(tab) {
      const tabs = [['docs', 'My notes'], ['others', 'From others']];
      return `${head()}${field()}<div class="app-tabs seg-band"><div class="px-seg px-seg--block" role="radiogroup" aria-label="Library">${tabs.map(([k, l]) => `<button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="${k === tab}" data-tab="${k}">${l}</button>`).join('')}</div></div>
        <section class="panel" data-panel>${C.panel(tab)}${none}</section><div class="app-pad"></div>`;
    }
  };

  // ---------- pushed pages (Shared, Saved, Downloads in B and C's See all; a folder; a document) ----------
  const pushTop = (title) => `<div class="app-bar"><div class="px-appbar push-top">${roundBtn('back', 'Back', 'data-back')}<h2 class="push-title" dir="auto">${esc(title)}</h2></div></div>`;
  function listPage(k) {
    const cardWrap = (inner) => `<section class="grp grp--push"><div class="card">${inner}</div></section>`;
    if (k === 'saved') return EMPTY ? pushEmpty('Saved', 'saved') : `${pushTop('Saved')}${cardWrap(D.saved.map(savedRow).join(''))}<div class="app-pad"></div>`;
    if (k === 'downloads') return EMPTY ? pushEmpty('Downloads', 'downloads') : `${pushTop('Downloads')}<section class="grp grp--push">${storage()}<div class="card">${D.downloads.map(downloadRow).join('')}</div></section><div class="app-pad"></div>`;
    if (EMPTY) return pushEmpty('Shared with me', 'shared');
    return `${pushTop('Shared with me')}<section class="grp grp--push">${D.requests.length ? `<div class="card">${requestsRow()}</div>` : ''}${D.shared.map((it) => `<div class="card card--pad">${sharedCard(it)}</div>`).join('')}</section><div class="app-pad"></div>`;
  }
  function pushEmpty(title, k) {
    const e = EMPTIES[k];
    return `${pushTop(title)}<section class="grp grp--push"><div class="card card--hero"><span class="hero__art">${art(e.art)}</span><h2 class="hero__h">${esc(e.head)}</h2>${e.explore ? `<div class="acts acts--center">${exploreBtn}</div>` : ''}</div></section><div class="app-pad"></div>`;
  }
  function folderPage(id) {
    const f = data.folders.find((x) => x.id === id);
    const rows = id === 'pq' ? D.folder.docs : docs.filter((d) => d.folder === id);
    return `${pushTop(f.name)}<section class="grp grp--push"><div class="card">${rows.map(docRow).join('')}</div></section><div class="app-pad"></div>`;
  }
  function docPage(kind, id) {
    const d = kind === 'doc' ? (docs.find((x) => x.id === id) || D.folder.docs.find((x) => x.id === id)) : findRes(id);
    const n = Math.min(12, d.pages), papers = Array.from({ length: n }, (_, i) => (kind === 'doc' && d.sessions ? P.docPaper(d, i, 'paper--m', `${d.title}, page ${i + 1}`) : P.paper(d.id, i, 'paper--m', `${d.title}, page ${i + 1}`))).join('');
    return `${pushTop(d.title)}<div class="doc"><div class="doc__top"><span class="doc__m">${P.sizePages(d)}${d.updated ? `, updated ${esc(d.updated)}` : ''}</span>${kind === 'doc' ? `<button type="button" class="pill pill--ink px-focusable" data-n="Add pages (S12)">${icon('plus')}Add pages</button>` : ''}</div><div class="doc__grid">${papers}</div>${d.pages > n ? `<p class="doc__more">${P.pages(d.pages - n)} more</p>` : ''}</div><div class="app-pad"></div>`;
  }

  // ---------- router + press ----------
  let sc = null;
  const stack = [];
  const clearInk = () => sc.querySelectorAll('.ink').forEach((n) => n.remove());
  function push(html) { clearInk(); stack.push({ html: sc.innerHTML, top: sc.scrollTop }); sc.innerHTML = html; sc.scrollTop = 0; sc.dispatchEvent(new Event('scroll')); PG.hydrate(sc); P.untile(); }
  function back() { const s = stack.pop(); if (!s) return; clearInk(); sc.innerHTML = s.html; sc.scrollTop = s.top; sc.dispatchEvent(new Event('scroll')); PG.hydrate(sc); }
  function runGo(go) {
    const [kind, ...rest] = go.split(':'); const id = rest.join(':');
    if (kind === 'note') { P.note(id); return; }
    if (kind === 'list') { push(listPage(id)); return; }
    if (kind === 'folder') { push(folderPage(id)); return; }
    push(docPage(kind, id));
  }

  // the press: scale down, near-black spreads from the sticker (or page) of a dark-theme copy of the row, the sticker gives a small pop
  const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const HOLD = 240;
  let active = null;
  function pressStart(el, e) {
    const a = el.querySelector('[data-art]') || el;
    const r = el.getBoundingClientRect(), ar = a.getBoundingClientRect();
    const scale = r.width / el.offsetWidth || 1;
    const x = (ar.left + ar.width / 2 - r.left) / scale, y = (ar.top + ar.height / 2 - r.top) / scale;
    const w = el.offsetWidth, h = el.offsetHeight;
    const ink = el.cloneNode(true);
    ink.removeAttribute('data-press'); ink.removeAttribute('data-go'); ink.removeAttribute('data-q'); ink.removeAttribute('role'); ink.removeAttribute('tabindex');
    ink.setAttribute('aria-hidden', 'true'); ink.setAttribute('data-theme', 'dark'); ink.classList.add('ink');
    ink.querySelectorAll('[id]').forEach((n) => n.removeAttribute('id'));
    ink.style.setProperty('--x', `${x}px`); ink.style.setProperty('--y', `${y}px`); ink.style.setProperty('--r', `${Math.ceil(Math.hypot(Math.max(x, w - x), Math.max(y, h - y)))}px`);
    el.appendChild(ink); el.classList.add('is-down');
    ink.getBoundingClientRect();
    ink.classList.add('is-on');
    active = { el, ink, at: performance.now(), sx: e.clientX, sy: e.clientY };
  }
  function pressFade() {
    if (!active) return;
    const { el, ink } = active; active = null;
    el.classList.remove('is-down');
    ink.classList.add('is-out');
    const gone = () => ink.remove();
    ink.addEventListener('transitionend', gone, { once: true }); setTimeout(gone, 350);
  }
  function commit(el, fn) {
    if (!active || active.el !== el) { fn(); return; }
    const wait = Math.max(0, (reduced() ? 150 : HOLD) - (performance.now() - active.at));
    setTimeout(() => { el.classList.remove('is-down'); active = null; fn(); }, wait);
  }

  function wire() {
    sc = document.querySelector('.scroll');
    addEventListener('pointerdown', (e) => {
      const el = e.target.closest('[data-press]'); if (!el || e.button) return;
      const inner = e.target.closest('button, a, input, label');
      if (inner && inner !== el && el.contains(inner)) return;
      pressStart(el, e);
    }, true);
    addEventListener('pointermove', (e) => { if (active && Math.hypot(e.clientX - active.sx, e.clientY - active.sy) > 10) pressFade(); });
    addEventListener('pointerup', (e) => { if (active && !active.el.contains(e.target)) pressFade(); setTimeout(() => { if (active) pressFade(); }, 500); });
    addEventListener('pointercancel', pressFade);

    document.addEventListener('keydown', (e) => { if ((e.key === 'Enter' || e.key === ' ') && e.target.matches('[role="button"][tabindex="0"]')) { e.preventDefault(); e.target.click(); } });
    // the review page never leaves this comparison: nav tabs and Scan stay put
    document.addEventListener('click', (e) => {
      const nav = e.target.closest('[data-nav], [data-fab]');
      if (nav) { e.stopPropagation(); if (nav.dataset.fab !== undefined) P.note('Scanner (S20)'); else if (nav.dataset.nav !== 'library') P.note(nav.textContent.trim()); return; }
      const n = e.target.closest('[data-n]'); if (n) { const pr = e.target.closest('[data-press]'); if (pr && pr !== n) pr.classList.remove('is-down'); P.note(n.dataset.n); return; }
      const tab = e.target.closest('[data-tab]'); if (tab) { setTab(tab); return; }
      const back_ = e.target.closest('[data-back]'); if (back_) { back(); return; }
      const sort = e.target.closest('[data-sort]'); if (sort) { sortMenu(sort); return; }
      const find = e.target.closest('[data-find]'); if (find) { toggleFind(); return; }
      const go = e.target.closest('[data-go]');
      if (go) {
        const inner = e.target.closest('button, a'); if (inner && inner !== go && go.contains(inner) && !inner.dataset.go) return;
        commit(go, () => runGo(go.dataset.go));
      }
    }, true);
    document.addEventListener('input', (e) => { if (e.target.matches('[data-q-input]')) applyFilter(e.target.value); });
    if (START === 'saved' && V === 'b') push(listPage('saved'));
    if (START === 'saved' && V === 'c') setTimeout(() => { const s = sc.querySelector('[data-sec="saved"]'); if (s) { sc.scrollTop = s.offsetTop - 132; sc.dispatchEvent(new Event('scroll')); } }, 80);
  }

  // Sort is the same choice of one as today, with the one action
  let sortBy = 'Last updated';
  function sortMenu(btn) {
    P.menu(btn, [...['Last updated', 'Name', 'Size'].map((label) => ({ label, radio: true, checked: label === sortBy, run: () => { sortBy = label; } })), '-', { label: 'New folder', icon: 'folderAdd', run: () => P.note('New folder (S10-folder)') }], 'app-menu--top');
  }

  function setTab(btn) {
    if (btn.getAttribute('aria-checked') === 'true') return;
    btn.parentElement.querySelectorAll('[data-tab]').forEach((x) => x.setAttribute('aria-checked', String(x === btn)));
    const panel = sc.querySelector('[data-panel]');
    panel.innerHTML = (V === 'a' ? A : C).panel(btn.dataset.tab) + none;
    PG.hydrate(panel); P.untile();
    sc.scrollTop = 0; sc.dispatchEvent(new Event('scroll'));
    const box = sc.querySelector('[data-find-box]'); if (box) { box.hidden = true; const i = box.querySelector('input'); if (i) i.value = ''; }
  }
  function toggleFind() {
    const box = sc.querySelector('[data-find-box]'); if (!box) return;
    box.hidden = !box.hidden;
    if (!box.hidden) box.querySelector('input').focus();
    else { box.querySelector('input').value = ''; applyFilter(''); }
  }
  function applyFilter(raw) {
    const words = raw.trim().toLowerCase().split(/\s+/).filter(Boolean);
    let shown = 0, any = false;
    sc.querySelectorAll('[data-q]').forEach((el) => { any = true; const ok = words.every((w) => el.dataset.q.includes(w)); el.hidden = !ok; if (ok) shown++; });
    sc.querySelectorAll('[data-sec]').forEach((s) => { const has = s.querySelector('[data-q]'); if (has) s.hidden = !s.querySelector('[data-q]:not([hidden])'); });
    sc.querySelectorAll('[data-none]').forEach((n) => { n.hidden = !(any && words.length && !shown); });
  }

  const first = V === 'a' ? (START === 'saved' ? 'saved' : 'docs') : (START === 'saved' ? 'others' : 'docs');
  P.mount({
    screen: 'S10', dir: 'a', nav: 'library',
    render: () => (V === 'a' ? A.render(first) : V === 'b' ? B.render() : C.render(first)),
    fab: () => P.fab('Scan', 'scanFilled', 'Scan'),
    after: wire
  });
})();

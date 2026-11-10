/* S12 header, two ideas, one set of data and behaviour (read from UI_Screens/S12-document/a-pile.html). RC.set() redraws in place so the scroll stays; RC.add() runs the real Added-pages bar. */
(function () {
  'use strict';
  const { icon, esc, guest, offline, loading, failed, params } = P;
  const PD = window.PlixData, PG = window.PlixPages;
  const q = new URLSearchParams(location.search);
  let v = q.get('v') === 'b' ? 'b' : 'a';
  let mode = ['short', 'long', 'worst'].includes(q.get('mode')) ? q.get('mode') : 'short';
  const first = params.state === 'empty';
  const cssN = (n) => parseFloat(getComputedStyle(document.documentElement).getPropertyValue(n));
  const copySessions = (d) => d.sessions.map((s) => ({ date: s.date, n: s.n }));
  const worst = (id) => PD.sets.worst.docs.find((d) => d.id === id);

  // Short is the first-run document the brief shows; Long keeps ordinary numbers so only the title stretches; Worst is the worst-case set (300 pages, 99,999 helped, backup failed)
  const MAKE = {
    short: () => ({ id: 'h-short', title: 'MTH 101 notes', pages: 4, mb: 0.7, sessions: [{ date: new Date(2026, 10, 5, 12, 0), n: 4 }], spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' }, sync: 'synced' }),
    long: () => ({ id: 'h-long', title: worst('long').title, pages: 46, mb: 8.2, sessions: copySessions(PD.sets.demo.docs[0]), spec: { kind: 'handout', subj: 'chm' }, sync: 'synced' }),
    worst: () => { const w = worst('yor'); return Object.assign({}, w, { id: 'h-worst', sessions: copySessions(w) }); }
  };
  const docs = {};
  function doc() {
    if (docs[mode]) return docs[mode];
    const d = MAKE[mode]();
    const st = q.get('status');
    if (st === 'live') { d.status = 'live'; d.helped = d.helped || 5; }
    if (st === 'review') { d.status = 'review'; }
    if (failed) d.sync = 'failed';
    if (offline) d.sync = 'waiting';
    return (docs[mode] = P.regDoc(d));
  }

  // ---------- shared pieces ----------
  const SUBJ = { mth: ['coral', 'mathematics'], chm: ['teal', 'chemistry'], phy: ['butter', 'physics'], gst: ['cocoa', 'english'], bio: ['aqua', 'microbiology'], csc: ['sky', 'computer-science'], eco: ['sand', 'economics'], sma: ['apricot', 'statistics'] };
  // the Library cover, smaller: same face colour, same sticker, same page edge from the real page count (shelf.js edgeW). No words on it; the title sits beside it.
  const edgeW = (p) => Math.round(Math.min(cssN('--plix-space-2') + p * 0.4, cssN('--plix-space-9')));
  const book = (d) => {
    const sj = SUBJ[d.spec && d.spec.subj] || ['sand', 'study-materials'], e = edgeW(d.pages);
    const stripes = Array.from({ length: Math.max(1, Math.floor(e / 4)) }, () => '<i></i>').join('');
    return `<span class="book" aria-hidden="true"><span class="sb-cv" style="--c:var(--plix-tag-${sj[0]});--on:var(--plix-tag-${sj[0]}-on);--e:${e}px"><span class="sb-cv__face"><img class="sb-cv__art" src="../../../UI_Screens/_shared/covers/${sj[1]}.svg" alt=""></span><span class="sb-cv__edge">${stripes}</span><span class="sb-cv__back"></span></span></span>`;
  };
  const title = (d) => `<h1 class="hero__title" dir="auto">${esc(d.title)}</h1>`;
  const fact = (html) => `<span class="fact">${html}</span>`;
  const facts = (d) => `<p class="facts">${fact(`<span class="hero__count" aria-label="${esc(P.pages(d.pages))}"><span data-count>${P.num(d.pages)}</span> ${d.pages === 1 ? 'page' : 'pages'}</span>`)}${fact(P.mb(d.mb))}${fact(esc(P.pl(d.sessions.length, 'class', 'classes')))}</p>`;
  const flags = (d) => { const inner = `${P.status(d)}${d.status === 'live' && d.helped ? `<span>${esc(P.helped(d.helped))}</span>` : ''}${guest ? '' : P.syncState(d)}`; return inner ? `<div class="flags">${inner}</div>` : ''; };
  const publish = (cls) => `<button type="button" class="btn btn--ink px-focusable ${cls}" aria-label="Publish to community" data-publish>${icon('publish')}Publish</button>`;
  const edit = (cls) => `<button type="button" class="btn btn--pale px-focusable ${cls}" data-edit>${icon('edit')}Edit pages</button>`;

  // ---------- the two headers ----------
  const HEAD = {
    a: (d) => `<div class="head-a">${book(d)}<div class="head-a__text">${title(d)}${facts(d)}${flags(d)}</div></div>
      <div class="acts">${d.status === 'live' ? '' : publish('')}${edit('')}</div>`,
    b: (d) => `<div class="head-b">${title(d)}<div class="head-b__row">${facts(d)}${edit('btn--small px-hit')}</div>${flags(d)}</div>`
  };
  const SKEL = {
    a: () => `<div class="head-a" aria-hidden="true"><span class="px-skel skel-a"></span><div class="head-a__text"><span class="px-skel px-skel--title"></span><span class="px-skel px-skel--line app-skel-w80"></span></div></div>
      <div class="acts" aria-hidden="true"><span class="px-skel skel-btn"></span><span class="px-skel skel-btn"></span></div>`,
    b: () => `<div class="head-b" aria-hidden="true"><span class="px-skel px-skel--title app-skel-w60"></span><div class="head-b__row"><span class="px-skel px-skel--line app-skel-w60"></span><span class="px-skel skel-pill"></span></div></div>`
  };

  // newest class first, pages keep their numbers (as on the live page)
  const grid = (d) => {
    let h = '';
    d.sessions.slice().reverse().forEach((s) => {
      h += `<div class="px-session" role="separator">${esc(s.label)}</div>`;
      for (let i = s.from; i <= s.to; i++) h += `<button class="px-page px-focusable" data-page ${s.fresh ? 'data-fresh' : ''} aria-label="Page ${i + 1} of ${d.pages}">${P.docPaper(d, i, 'paper--m', '')}<span class="px-page__n">${P.num(i + 1)}</span></button>`;
    });
    return `<div class="px-pages grid">${h}</div>`;
  };
  const prompt = () => (first ? `<div class="px-prompt app-prompt">${P.art('t1-pages-added').replace('../../../05b', '../../../../05b')}<div class="px-prompt__body"><p class="px-prompt__title">Add pages after every class</p><p class="px-prompt__text">This stays one document all semester. Tap Add pages to scan the next class into it.</p><div class="px-prompt__actions"><button class="px-btn px-btn--text px-sl px-focusable" data-prompt-add>Add pages</button></div></div><button class="px-iconbtn px-sl px-focusable" aria-label="Dismiss" data-dismiss>${icon('close')}</button></div>` : '');

  function draw() {
    const d = doc();
    document.querySelector('[data-head]').innerHTML = loading ? SKEL[v]() : HEAD[v](d);
    document.querySelector('[data-grid]').innerHTML = loading ? `<div class="px-pages grid skel-grid" role="status" aria-label="Loading pages">${'<span class="px-skel app-skel-page"></span>'.repeat(9)}</div>` : grid(d);
    const t = document.querySelector('.px-appbar__title'); if (t) t.textContent = loading ? '' : d.title;
    document.querySelector('[data-float]')?.remove();
    if (v === 'b' && !loading && d.status !== 'live') document.querySelector('.app-main').insertAdjacentHTML('beforeend', publish('float-pub').replace('<button', '<button data-float'));
    PG.hydrate();
  }

  function addMenu(btn) {
    const d = doc();
    P.menu(btn, [
      { label: 'Scan', icon: 'scan', run: () => add(4) },
      { label: 'Import', icon: 'fileImport', run: () => add(2) }
    ], 'app-menu--fab px-menu--from-above');
    function add(n) { window.PlixAdded.addPages(d, n, draw, () => P.note('Move the new pages (S12-move)')); }
  }

  window.RC = {
    set(nv, nm) { const same = nm === mode; v = nv; mode = nm; const sc = document.querySelector('.scroll'), top = sc.scrollTop; draw(); sc.scrollTop = same ? top : 0; sc.dispatchEvent(new Event('scroll')); },
    add(n) { const d = doc(); window.PlixAdded.addPages(d, n, draw, () => P.note('Move the new pages (S12-move)')); }
  };

  P.mount({
    screen: 'S12', dir: 'a',
    render: () => `<div class="app-bar"><div class="px-appbar"><button class="px-iconbtn px-sl px-focusable" aria-label="Back to Library" data-back>${icon('back')}</button>
        <h2 class="px-appbar__title t-fade" aria-hidden="true" dir="auto"></h2>
        ${loading ? '' : `<div class="px-appbar__actions"><button class="px-iconbtn px-sl px-focusable" ${offline ? 'disabled aria-label="Send to a handle. Sending needs a connection."' : 'aria-label="Send to a handle"'} data-send>${icon('send')}</button>
        <button class="px-iconbtn px-sl px-focusable" aria-label="More options" aria-haspopup="menu" data-more>${icon('more')}</button></div>`}</div></div>
      ${offline ? P.offlineBanner() : ''}
      ${failed ? P.errorBanner('Backup failed. Your pages are safe on this phone.') : ''}
      <div data-head></div>
      ${prompt()}
      <div data-grid></div>
      <div class="app-pad"></div>`,
    fab: () => P.fab('Add pages', 'stack', 'Add pages'),
    after: () => {
      draw();
      const main = document.querySelector('.app-main'), fab = document.querySelector('[data-fab]');
      fab?.setAttribute('aria-haspopup', 'menu');
      fab?.addEventListener('click', () => { if (!loading) addMenu(fab); });
      main.addEventListener('click', (e) => {
        const on = (s) => e.target.closest(s);
        if (on('[data-back]')) P.note('Back to Library (S10)');
        else if (on('[data-more]')) P.moreMenu(on('[data-more]'), doc());
        else if (on('[data-send]')) P.note(guest ? 'Sign-in to send (S05)' : 'Send to a handle (S42)');
        else if (on('[data-publish]')) P.note(guest ? 'Sign-in to publish (S05)' : 'Publish to community (S40)');
        else if (on('[data-edit]')) P.note('Edit pages (S13)');
        else if (on('[data-page]')) P.note('Viewer (S33)');
        else if (on('[data-prompt-add]')) addMenu(fab);
        else if (on('[data-dismiss]')) on('[data-dismiss]').closest('.px-prompt').remove();
      });
    }
  });
})();

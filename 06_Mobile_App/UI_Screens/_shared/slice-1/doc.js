/* Plix Phase 06 · Slice 1 · the fresher's first document, so the journey reads as ONE student with ONE document (PM 2026-11-06).
   MTH 101 notes: 4 pages from the first class (Thu 5 Nov 12:00), 5 after Add pages. Used by T1 and S12-first-document (the backdrop for S05, S41 and T2).
   S1.firstDoc(sessions) · S1.docScreen({ doc, guest, snack }) renders S12 the way the live page does (B Album header, pages newest class first). New file. */
(function () {
  'use strict';
  const { esc, icon } = window.P;
  // sessions: [[n, fresh], …] after the first class. The first class is always 4 pages.
  const DATES = [new Date(2026, 10, 5, 12, 0), new Date(2026, 10, 6, 9, 0), new Date(2026, 10, 6, 14, 0)];
  function firstDoc(more = [], firstFresh = false) {
    const all = [[4, firstFresh], ...more];
    const d = { id: 'first1', title: 'MTH 101 notes', spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' }, sessions: all.map(([n, fresh], i) => ({ date: DATES[i], n, fresh })) };
    d.pages = all.reduce((a, [n]) => a + n, 0);
    d.mb = Math.round(d.pages * 0.18 * 10) / 10;
    return window.P.regDoc(d);
  }
  function docScreen(o) {
    const doc = o.doc;
    const grid = () => {
      let h = '';
      doc.sessions.slice().reverse().forEach((s) => {
        h += `<div class="px-session" role="separator">${esc(s.label)}</div>`;
        for (let i = s.from; i <= s.to; i++) h += `<button class="px-page px-focusable ${s.fresh && o.tint ? 'is-fresh' : ''}" aria-label="Page ${i + 1} of ${doc.pages}${s.fresh && o.tint ? ', new' : ''}">${window.P.docPaper(doc, i, 'paper--m', '')}<span class="px-page__n">${window.P.num(i + 1)}</span></button>`;
      });
      return `<div class="px-pages grid">${h}</div>`;
    };
    const fact = (h) => `<span class="fact">${h}</span>`;
    const facts = `<p class="facts">${fact(`<span class="hero__count" aria-label="${esc(window.P.pages(doc.pages))}"><span data-count>${window.P.num(doc.pages)}</span> ${doc.pages === 1 ? 'page' : 'pages'}</span>`)}${fact(window.P.mb(doc.mb))}${fact(esc(window.P.pl(doc.sessions.length, 'class', 'classes')))}</p>`;
    const publish = o.live ? '' : `<button type="button" class="btn btn--ink float-pub px-focusable" aria-label="Publish to community">${icon('publish')}Publish</button>`;
    const body = `<div class="s1-doc">
      <div class="app-bar"><div class="px-appbar"><button class="px-iconbtn px-sl px-focusable" aria-label="Back to Library">${icon('back')}</button>
        <h2 class="px-appbar__title t-fade" aria-hidden="true" dir="auto">${esc(doc.title)}</h2>
        <div class="px-appbar__actions"><button class="px-iconbtn px-sl px-focusable" aria-label="Send to a handle">${icon('send')}</button><button class="px-iconbtn px-sl px-focusable" aria-label="More options">${icon('more')}</button></div></div></div>
      <div class="head-b"><h1 class="hero__title" dir="auto">${esc(doc.title)}</h1><div class="head-b__row">${facts}<button type="button" class="btn btn--pale btn--small px-hit px-focusable">${icon('edit')}Edit pages</button></div></div>
      ${grid()}<div class="app-pad"></div></div>`;
    if (o.snack) document.body.classList.add('has-snack');
    window.S1.tabScreen({ screen: o.screen || 'S12', guest: o.guest, me: window.S1.ME, body, over: `${publish}${o.snack || ''}`, fab: ['Add pages', 'stack', 'Add pages'], active: 'library', scrollTo: o.scrollTo });
  }
  Object.assign(window.S1, { firstDoc, docScreen });
})();

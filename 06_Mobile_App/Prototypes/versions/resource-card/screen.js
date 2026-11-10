/* Resource card, three arrangements of the same data. ?v=a|b|c&mode=normal|worst; RC.set() switches without a reload so the scroll position stays. */
(function () {
  'use strict';
  const { icon, esc } = P;
  const q = new URLSearchParams(location.search);
  const D = window.PlixData.sets, PG = window.PlixPages;
  const N = D.demo.explore, W = D.worst.explore;
  [N, W].forEach((set) => Object.values(set).flat().forEach((r) => PG.register(r.id, Object.assign({ code: r.code }, r.spec))));
  const byId = (id) => Object.values(W).flat().find((r) => r.id === id);
  // the worst list gathers the longest title, longest university and biggest numbers from the worst-case set
  const LISTS = {
    normal: { foryou: N.foryou, popular: N.popular, newest: N.newest },
    worst: { foryou: ['w5', 'w2', 'w6'].map(byId), popular: ['w1', 'w7', 'w3', 'w8', 'w4'].map(byId), newest: W.newest }
  };
  const TITLES = [['foryou', 'For you'], ['popular', 'Popular this week'], ['newest', 'New']];
  let v = q.get('v') || 'a', mode = q.get('mode') === 'worst' ? 'worst' : 'normal';

  const extraOf = (id, r) => (id === 'popular' && r.helped ? P.helped(r.helped) : id === 'newest' && r.ago ? r.ago : '');
  const fact = (html, cls = '') => `<span class="fact ${cls}">${html}</span>`;
  const facts = (...items) => `<span class="facts">${items.filter(Boolean).join('')}</span>`;
  const page = (r) => `<span class="res__page" aria-hidden="true">${P.paper(r.id, 0, 'paper--s', `${r.title}, first page`)}</span>`;
  // a year range never breaks at its dash (word joiners, the same rule as slice 2's titles)
  const title = (r) => `<span class="res__title" dir="auto">${esc(r.title).replace(/(\d)–(\d)/g, '$1\u2060–\u2060$2')}</span>`;
  const details = (r) => facts(fact(`${icon(P.typeIcon(r.type))}${esc(r.type)}`, 'fact--keep'), fact(P.mb(r.mb), 'fact--keep'), fact(P.pages(r.pages), 'fact--keep'));
  const where = (r, extra) => [fact(esc(r.uni)), extra ? fact(esc(extra)) : ''];

  const CARD = {
    // A Byline, trimmed (Mikky: "less info, why the spacing"): title, type and pages, who shared it. Size, university and helped count live on the resource page.
    a: (r) => `${page(r)}<span class="res__body">${title(r)}${facts(fact(`${icon(P.typeIcon(r.type))}${esc(r.type)}`, 'fact--keep'), fact(P.pages(r.pages), 'fact--keep'))}
      <span class="res__by">${P.avatar(r.by, 24)}${facts(fact(esc(r.by.h), 'fact--name'))}</span></span>`,
    // B Foot row: the paper above, the person below on one full-width row
    b: (r, extra) => `<span class="res__top">${page(r)}<span class="res__body">${title(r)}${details(r)}</span></span>
      <span class="res__foot">${P.tag(r.by)}${facts(...where(r, extra))}</span>`,
    // C Headline: the title gets the whole width, page and details sit under it
    c: (r, extra) => `${title(r)}<span class="res__row">${page(r)}<span class="res__body">${details(r)}
      <span class="res__person">${P.avatar(r.by, 32)}<span class="res__who"><span class="res__name">${esc(r.by.h)}</span>${facts(...where(r, extra))}</span></span></span></span>`
  };
  const label = (r, extra) => esc(`${r.title}, ${r.type}, ${P.sizePages(r)}, shared by ${r.by.h}, ${r.uni}${extra ? `, ${extra}` : ''}`);
  const row = (id, r) => { const extra = extraOf(id, r); return `<li><button class="res res--${v} px-focusable" data-res="${esc(r.id)}" aria-label="${label(r, extra)}">${CARD[v](r, extra)}</button></li>`; };
  const section = ([id, name]) => `<section class="ex-sec" aria-label="${esc(name)}"><div class="px-shelf__head"><h2 class="px-shelf__title">${esc(name)}</h2><button class="px-btn px-btn--text px-focusable" data-all aria-label="See all: ${esc(name)}">See all</button></div>
    <ul class="ex-list">${LISTS[mode][id].map((r) => row(id, r)).join('')}</ul></section>`;

  function draw() {
    const box = document.querySelector('[data-lists]');
    box.innerHTML = TITLES.map(section).join('');
    PG.hydrate(box);
  }
  window.RC = { set(nv, nm) { const sameList = nm === mode; v = nv; mode = nm; const sc = document.querySelector('.scroll'), top = sc.scrollTop; draw(); sc.scrollTop = sameList ? top : 0; sc.dispatchEvent(new Event('scroll')); } };

  P.mount({
    screen: 'S30', dir: 'a',
    render: () => `<div class="app-bar"><div class="px-appbar"><h2 class="px-appbar__title t-fade" aria-hidden="true">Explore</h2></div></div>
      <h1 class="app-largetitle">Explore</h1><div class="ex-search">${P.exploreSearch()}</div><div class="ex-secs" data-lists></div><div class="app-pad"></div>`,
    fab: () => P.fab('Scan', 'scanFilled', 'Scan'),
    after: () => {
      draw();
      document.querySelector('.scroll').addEventListener('click', (e) => {
        if (e.target.closest('[data-res]')) P.note('Resource (S32)');
        else if (e.target.closest('[data-all]')) P.note('Results (S31)');
      });
    }
  });
})();

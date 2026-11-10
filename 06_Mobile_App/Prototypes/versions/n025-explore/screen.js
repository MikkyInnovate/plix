/* n025 Explore, three versions of how a student finds notes. ?v=a course wall, ?v=b one list, ?v=c need first. Real demo data (_shared/data.js). */
(function () {
  'use strict';
  const { data, icon, esc, params } = P;
  const PG = window.PlixPages;
  const X = data.explore;
  const v = new URLSearchParams(location.search).get('v') || 'a';
  const dark = params.theme === 'dark';
  const SVG = '../../../../05b_Illustration/svg/';
  const art = (name, untile) => `<img class="app-art" ${untile ? 'data-untile' : ''} src="${SVG}${name}${dark ? '-dark' : ''}.svg" alt="">`;
  const COURSES = { 'MTH 101': ['mathematics', 'Mathematics'], 'CHM 101': ['chemistry', 'Chemistry'], 'GST 111': ['english', 'Use of English'], 'PHY 101': ['physics', 'Physics'], 'BIO 101': ['microbiology', 'Biology'] };
  const SECTIONS = [['fresher', 'Fresher shelf', 'Fresher'], ['foryou', 'For you', 'For you'], ['popular', 'Popular this week', 'Popular'], ['newest', 'New', 'New']];
  const extraOf = (id, r) => (id === 'popular' && r.helped ? P.helped(r.helped) : id === 'newest' && r.ago ? esc(r.ago) : '');
  const all = SECTIONS.flatMap(([id]) => X[id].map((r) => ({ r, id })));
  const seen = new Set();
  const unique = all.filter(({ r }) => (seen.has(r.id) ? false : seen.add(r.id)));
  const label = (r) => esc(`${r.title}, ${r.type}, ${P.sizePages(r)}, ${r.uni}, shared by ${r.by.h}`);
  const lead = `<div class="ex-lead">${art('s30-fresher-shelf', true)}<div><h2 class="px-shelf__title">Fresher shelf</h2><p class="ex-sub">100-level courses, shared by students</p></div></div>`;
  const head = (title, inner) => `<div class="px-shelf__head">${inner || `<h2 class="px-shelf__title">${esc(title)}</h2>`}<button class="px-btn px-btn--text px-sl px-focusable" data-all aria-label="See all: ${esc(title)}">See all</button></div>`;
  const top = () => `<div class="app-bar"><div class="px-appbar"><h2 class="px-appbar__title t-fade" aria-hidden="true">Explore</h2></div></div><h1 class="app-largetitle">Explore</h1>`;

  const inner = (r, extra) => `<span class="res__thumb">${P.pile(r, '', { paper: 'paper--s', hidden: true })}</span>
      <span class="res__body">
        <span class="res__meta">${icon(P.typeIcon(r.type))}${esc(r.type)}</span>
        <span class="res__title" dir="auto">${esc(r.title)}</span>
        <span class="res__meta">${P.sizePages(r)}</span>
        <span class="res__foot">${P.tag(r.by)}<span class="res__uni">${esc(r.uni)}${extra ? ` · ${extra}` : ''}</span></span>
      </span>`;
  const row = (r, extra) => `<li><button class="res px-focusable" data-res aria-label="${label(r)}">${inner(r, extra)}</button></li>`;

  // the dark spread starts at the sticker (or page) centre and is sized to reach the farthest corner of the final shape
  function setOn(el, on, fullHeight) {
    const a = el.querySelector('[data-art]').getBoundingClientRect(), r = el.getBoundingClientRect();
    const cx = a.left + a.width / 2 - r.left, cy = a.top + a.height / 2 - r.top, h = fullHeight || r.height;
    const d = 2 * Math.ceil(Math.max(Math.hypot(cx, cy), Math.hypot(r.width - cx, cy), Math.hypot(cx, h - cy), Math.hypot(r.width - cx, h - cy)) + 2);
    Object.assign(el.querySelector(':scope > .spread').style, { width: `${d}px`, height: `${d}px`, left: `${cx - d / 2}px`, top: `${cy - d / 2}px` });
    el.classList.toggle('is-on', on);
  }

  // ---------- A · Course wall ----------
  const A = {
    render: () => {
      const count = (code) => unique.filter(({ r }) => r.code === code).length;
      const tile = (r, i) => `<button class="tile px-focusable ${i === 0 ? 'tile--tall' : ''}" data-course="${esc(r.code)}" aria-pressed="false" aria-label="${esc(`${r.code}, ${COURSES[r.code][1]}, ${P.pl(count(r.code), 'resource', 'resources')}`)}"><span class="spread"></span><span class="tile__art" data-art>${art(`subjects/${COURSES[r.code][0]}`)}</span><span class="tile__text"><span class="tile__code">${esc(r.code)}</span><span class="tile__sub">${esc(COURSES[r.code][1])}</span><span class="tile__sub">${P.pl(count(r.code), 'resource', 'resources')}</span></span></button>`;
      return `${top()}<div class="ex-search">${P.exploreSearch()}</div>
      <div class="ex-secs">
        <section class="ex-sec" aria-label="Fresher shelf">${head('Fresher shelf', lead)}
          <div class="wall">${X.fresher.map(tile).join('')}</div>
          <div class="wall-open" data-open><div class="wall-open__in"><div class="wall-open__box" data-open-box></div></div></div>
        </section>
        ${SECTIONS.slice(1).map(([id, title]) => `<section class="ex-sec" aria-label="${esc(title)}">${head(title)}<ul class="ex-list">${X[id].map((r) => row(r, extraOf(id, r))).join('')}</ul></section>`).join('')}
      </div><div class="app-pad"></div>`;
    },
    after: () => {
      const open = document.querySelector('[data-open]'), box = document.querySelector('[data-open-box]');
      const tiles = [...document.querySelectorAll('[data-course]')];
      tiles.forEach((t) => t.addEventListener('click', () => {
        const wasOn = t.classList.contains('is-on');
        tiles.forEach((o) => { if (o !== t && o.classList.contains('is-on')) { setOn(o, false); o.setAttribute('aria-pressed', 'false'); } });
        setOn(t, !wasOn); t.setAttribute('aria-pressed', String(!wasOn));
        if (wasOn) { open.classList.remove('is-on'); return; }
        const code = t.dataset.course, hits = unique.filter(({ r }) => r.code === code);
        box.innerHTML = `<div class="wall-open__head"><h3>${esc(code)}</h3><span class="ex-sub">${P.pl(hits.length, 'resource', 'resources')}</span></div><ul class="ex-list">${hits.map(({ r, id }) => row(r, extraOf(id, r))).join('')}</ul>`;
        PG.hydrate(box);
        box.querySelectorAll('[data-res]').forEach((b) => b.addEventListener('click', () => P.note('Resource (S32)')));
        open.classList.add('is-on');
      }));
    }
  };

  // ---------- B · One list ----------
  const B = {
    item: (r, id) => { const pid = `more-${r.id}`, n = Math.min(3, r.pages), rest = r.pages - n;
      return `<li class="r"><span class="spread"></span><button class="res px-focusable" data-row aria-expanded="false" aria-controls="${pid}" aria-label="${label(r)}">${inner(r, extraOf(id, r)).replace('class="res__thumb"', 'class="res__thumb" data-art')}</button>
      <div class="r__more" id="${pid}"><div class="r__in"><div class="r__box">
        <div class="r__pages">${Array.from({ length: n }, (_, i) => P.paper(r.id, i, 'paper--s', `${r.title}, page ${i + 1}`)).join('')}${rest > 0 ? `<span class="r__more-n">+${P.pages(rest)}</span>` : ''}</div>
        <div class="r__act"><button class="px-btn px-btn--text px-sl px-focusable" data-act="Save">Save</button><button class="px-btn px-btn--filled px-sl px-focusable" data-act="Resource (S32)">Open</button></div>
      </div></div></div></li>`; },
    body: (id) => { const [, title] = SECTIONS.find(([k]) => k === id);
      return `<div class="b-body"><div class="b-head">${id === 'fresher' ? lead : `<h2 class="px-shelf__title">${esc(title)}</h2>`}<button class="px-btn px-btn--text px-sl px-focusable" data-all-b aria-label="See all: ${esc(title)}">See all</button></div><ul class="ex-list">${X[id].map((r) => B.item(r, id)).join('')}</ul></div>`; },
    render: () => `${top()}<div class="ex-search">${P.exploreSearch()}</div>
      <div class="app-tabs sw-wrap"><div class="sw" role="tablist" aria-label="Explore sections"><span class="sw__ind" aria-hidden="true"></span>${SECTIONS.map(([id, , short], i) => `<button class="sw__opt px-focusable" role="tab" aria-selected="${i === 0}" data-sec="${id}">${esc(short)}</button>`).join('')}</div></div>
      <div data-b-list>${B.body('fresher')}</div><div class="app-pad"></div>`,
    after: () => {
      const list = document.querySelector('[data-b-list]'), ind = document.querySelector('.sw__ind');
      const opts = [...document.querySelectorAll('[data-sec]')];
      opts.forEach((o, i) => o.addEventListener('click', () => {
        if (o.getAttribute('aria-selected') === 'true') return;
        opts.forEach((x) => x.setAttribute('aria-selected', String(x === o)));
        ind.style.setProperty('--at', i);
        list.innerHTML = B.body(o.dataset.sec);
        PG.hydrate(list); P.untile?.();
      }));
      list.addEventListener('click', (e) => {
        const act = e.target.closest('[data-act]');
        if (act) { P.note(act.dataset.act); return; }
        if (e.target.closest('[data-all-b]')) { P.note('Results (S31)'); return; }
        const btn = e.target.closest('[data-row]'); if (!btn) return;
        const li = btn.closest('.r'), wasOn = li.classList.contains('is-on');
        list.querySelectorAll('.r.is-on').forEach((o) => { if (o !== li) { setOn(o, false); o.querySelector('[data-row]').setAttribute('aria-expanded', 'false'); } });
        setOn(li, !wasOn, btn.offsetHeight + li.querySelector('.r__box').offsetHeight);
        btn.setAttribute('aria-expanded', String(!wasOn));
      });
    }
  };

  // ---------- C · Need first ----------
  const TYPES = [['Past questions', 'past-questions'], ['Lecture notes', 'lecture-notes'], ['Study materials', 'study-materials']];
  const C = {
    card: (r, id) => `<button class="card px-focusable" data-res data-card data-type="${esc(r.type)}" data-text="${esc(`${r.title} ${r.code || ''} ${r.type} ${r.uni} ${r.by.h}`.toLowerCase())}" aria-label="${label(r)}">
      <span class="card__crop">${P.paper(r.id, 0, 'paper--m', `${r.title}, first page`)}</span>
      <span class="card__body"><span class="res__meta">${icon(P.typeIcon(r.type))}${esc(r.type)}</span><span class="card__title" dir="auto">${esc(r.title)}</span><span class="res__meta">${P.sizePages(r)}</span><span class="res__uni">${esc(r.uni)}${extraOf(id, r) ? ` · ${extraOf(id, r)}` : ''}</span><span class="card__foot">${P.tag(r.by)}</span></span></button>`,
    render: () => {
      const n = (t) => unique.filter(({ r }) => r.type === t).length;
      return `${top()}<div class="ex-search">${P.exploreSearch()}</div>
      <div class="types">${TYPES.map(([t, f]) => `<button class="tile tile--type px-focusable" data-need="${esc(t)}" aria-pressed="false" aria-label="${esc(`${t}, ${P.pl(n(t), 'resource', 'resources')}`)}"><span class="spread"></span><span class="tile__art" data-art>${art(`looking-for/${f}`)}</span><span class="tile__label">${esc(t)}</span><span class="tile__sub">${P.pl(n(t), 'resource', 'resources')}</span></button>`).join('')}</div>
      <div class="ex-secs" data-groups>${SECTIONS.map(([id, title]) => `<section class="ex-sec" data-group aria-label="${esc(title)}">${head(title, id === 'fresher' ? lead : '')}<div class="grid">${X[id].map((r) => C.card(r, id)).join('')}</div></section>`).join('')}</div>
      <div class="none px-empty px-empty--compact" data-none hidden>${art('s31-no-results', true)}<p class="px-empty__head">Nobody has shared this yet. Be the first.</p><div class="px-empty__actions"><button class="px-btn px-btn--outlined px-sl px-focusable" data-note="Scanner (S20)">${icon('scan')}Scan</button><button class="px-btn px-btn--outlined px-sl px-focusable" data-note="Import (S22)">${icon('fileImport')}Import</button></div></div>
      <div class="app-pad"></div>`;
    },
    after: () => {
      const input = document.querySelector('[data-xsearch]'), clear = document.querySelector('[data-xclear]');
      const cards = [...document.querySelectorAll('[data-card]')], groups = [...document.querySelectorAll('[data-group]')], tiles = [...document.querySelectorAll('[data-need]')], none = document.querySelector('[data-none]');
      let need = null;
      const apply = () => {
        const words = input.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
        cards.forEach((c) => { c.hidden = !((!need || c.dataset.type === need) && words.every((w) => c.dataset.text.includes(w))); c.classList.remove('is-wide'); });
        let shown = 0;
        groups.forEach((g) => { const vis = [...g.querySelectorAll('[data-card]')].filter((c) => !c.hidden); g.hidden = !vis.length; shown += vis.length; if (vis.length % 2) vis[0].classList.add('is-wide'); });
        none.hidden = shown > 0;
      };
      input.addEventListener('input', apply);
      clear?.addEventListener('click', () => { requestAnimationFrame(apply); });
      tiles.forEach((t) => t.addEventListener('click', () => {
        const wasOn = t.classList.contains('is-on');
        tiles.forEach((o) => { if (o !== t && o.classList.contains('is-on')) { setOn(o, false); o.setAttribute('aria-pressed', 'false'); } });
        setOn(t, !wasOn); t.setAttribute('aria-pressed', String(!wasOn));
        need = wasOn ? null : t.dataset.need;
        apply();
      }));
      apply();
    }
  };

  const V = { a: A, b: B, c: C }[v] || A;
  P.mount({
    screen: 'S30', dir: 'a', nav: 'explore',
    render: V.render,
    fab: () => P.fab('Scan', 'scanFilled', 'Scan'),
    after: () => {
      P.wireExplore();
      V.after();
      // the review page never leaves this comparison: other tabs and Scan stay put
      document.addEventListener('click', (e) => { const b = e.target.closest('[data-nav], [data-fab]'); if (!b) return; e.stopPropagation(); if (b.dataset.nav !== 'explore') P.note(b.dataset.nav ? `${b.textContent.trim()}` : 'Scanner (S20)'); }, true);
    }
  });
})();

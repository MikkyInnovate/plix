/* Resource page, three layouts of the same data. ?v=a|b|c&d=short|long|worst&st=ready|bookmarked|downloading|failed|downloaded|offline|loading|unavailable|textbook.
   RS.set() switches without a reload. Demo data from _shared/data.js and slice-2/s2-data.js; every number is an example. Nothing here is live. */
(function () {
  'use strict';
  const { icon, esc } = P;
  const q = new URLSearchParams(location.search);
  const PD = window.PlixData.sets, S2 = window.S2D.sets, PG = window.PlixPages;
  const reduce = matchMedia('(prefers-reduced-motion: reduce)');
  const find = (set, id) => Object.values(PD[set].explore).flat().find((r) => r.id === id);
  const copy = (r, extra) => Object.assign({}, r, extra);
  const DATA = {
    // the live page's own demo resources, with the detail fields the prototype derives for them
    short: copy(find('demo', 'r11'), { subject: 'Physics', level: '100 level', year: '2024', date: '2 Oct 2026', downloads: 473 }),
    long: copy(find('demo', 'r2'), { subject: 'Chemistry', level: '100 level', year: '2025', date: '14 Oct 2026', downloads: 428 }),
    worst: S2.worst.resource,
    textbook: S2.demo.textbook
  };
  Object.values(DATA).forEach((r) => PG.register(r.id, Object.assign({ code: r.code, pages: r.pages }, r.spec)));

  let v = q.get('v') || 'a', d = q.get('d') || 'short', st = q.get('st') || 'ready';
  let prog = 40, timer = 0, bookmarked = false;
  const live = () => (st === 'textbook' ? DATA.textbook : DATA[d]);
  const noBreak = (s) => esc(s).replace(/(\d)–(\d)/g, '$1⁠–⁠$2');
  const art = (name) => `<img class="app-art" src="../../../../05b_Illustration/svg/${name}.svg" alt="">`;
  const page = (r, i, cls = 'paper--m') => P.paper(r.id, i, cls, `${r.title}, page ${i + 1}`);

  const tagBtn = (r) => `<button class="px-tag px-focusable" data-tag="${r.by.t}" aria-label="${esc(`Shared by ${r.by.h}. Open profile`)}" data-act="profile"><span class="px-tag__emoji" aria-hidden="true">${r.by.e}</span><span class="px-tag__h" aria-hidden="true">${esc(r.by.h)}</span></button>`;
  const typeLine = (r) => `<p class="type">${icon(P.typeIcon(r.type))}${esc(r.type)}</p>`;
  const helped = (r) => (r.helped ? `<span class="by__helped">${esc(P.helped(r.helped))}</span>` : '');
  const by = (r) => `<div class="by">${tagBtn(r)}${helped(r)}</div>`;
  const srcLink = (r) => (r.source ? `<a href="#" data-act="source">${esc(r.source)}${icon('external')}</a>` : '');

  // A and C: the value leads, its name sits under it; a pale card instead of a table
  const spec = (k, val) => (val ? `<div><dt>${k}</dt><dd dir="auto">${val}</dd></div>` : '');
  const specs = (r) => `<dl class="specs">
    ${spec('Licence', esc(r.licence || ''))}${r.source ? spec('Source', srcLink(r)) : ''}
    ${spec('Course code', esc(r.code || ''))}${spec('Subject', esc(r.subject || ''))}
    ${spec('University', esc(r.uni))}${spec('Level', esc(r.level || ''))}
    ${spec('Year', noBreak(r.year || ''))}${spec('Pages', P.num(r.pages))}
    ${spec('Size', P.mb(r.mb))}${spec('Downloads', P.num(r.downloads || 0))}
    ${spec('Shared', esc(r.date || ''))}</dl>`;

  // B: the same details written as one sentence, the facts in ink
  function sentence(r) {
    const b = (s) => `<b dir="auto">${s}</b>`;
    const out = [`${esc(r.type)} for ${[r.code, r.subject, r.level].filter(Boolean).map((x) => b(esc(x))).join(', ')} at ${b(esc(r.uni))}.`];
    if (r.year) out.push(` Covers ${b(noBreak(r.year))}.`);
    out.push(` ${b(P.pages(r.pages))}, ${b(P.mb(r.mb))}.`);
    out.push(` Shared ${b(esc(r.date || ''))}, downloaded ${b(P.pl(r.downloads || 0, 'time', 'times'))}.`);
    if (r.licence) out.push(` Licence ${b(esc(r.licence))}${r.source ? `, from ${srcLink(r)}` : ''}.`);
    return `<p class="sent ground">${out.join('')}</p>`;
  }

  const VIEW = {
    a: (r) => `<div class="va">
      <div class="va-stage ground" data-viewer><div class="va-rail" tabindex="0" role="group" aria-label="${esc(`Pages of ${r.title}`)}">${Array.from({ length: r.pages }, (_, i) => `<button class="va-slide px-focusable" data-slide="${i}" aria-label="Page ${i + 1} of ${r.pages}. Open">${page(r, i)}</button>`).join('')}</div>
        <div class="va-foot"><div class="dots${r.pages <= 7 ? ' dots--few' : ''}" aria-hidden="true"><div class="dots__track">${Array.from({ length: r.pages }, () => '<i></i>').join('')}</div></div><span class="va-count" data-count>1 / ${P.num(r.pages)}</span></div></div>
      <div class="va-info">${typeLine(r)}<h1 class="hero__title" dir="auto">${noBreak(r.title)}</h1>${by(r)}</div>
      <div class="card">${specs(r)}</div></div>`,
    b: (r) => `<div class="vb">
      <div class="vb-head">${typeLine(r)}<h1 class="hero__title" dir="auto">${noBreak(r.title)}</h1></div>
      <div class="vb-stage ground deck"><div class="deck__stack${r.pages < 2 ? ' is-solo' : ''}" tabindex="0" role="group" aria-roledescription="deck of pages" aria-label="${esc(`Pages of ${r.title}`)}" data-deck></div>
        <div class="deck__nav"><button class="deck__btn deck__btn--prev px-focusable" data-deck-prev aria-label="Previous page">${icon('chev')}</button><span class="deck__count" data-count>Page 1 of ${P.num(r.pages)}</span><button class="deck__btn px-focusable" data-deck-next aria-label="Next page">${icon('chev')}</button></div></div>
      <div class="vb-by">${by(r)}</div>${sentence(r)}</div>`,
    c: (r) => `<div class="vc">
      <div class="vc-head">${typeLine(r)}<h1 class="hero__title" dir="auto">${noBreak(r.title)}</h1>${by(r)}
        <div class="fold ground"><button class="fold__head px-focusable" aria-expanded="false" data-fold><span>Details</span><span class="fold__sum">${esc(`${P.mb(r.mb)}, ${P.pages(r.pages)}`)}</span><span class="fold__chev">${icon('chev')}</span></button><div class="fold__wrap" data-fold-wrap><div class="fold__inner"><div class="fold__body">${specs(r)}</div></div></div></div></div>
      <div class="desk ground" data-desk>${Array.from({ length: r.pages }, (_, i) => `<button class="desk__page px-focusable" data-page="${i}" aria-label="Page ${i + 1} of ${r.pages}. Open">${page(r, i)}</button>`).join('')}</div></div>`
  };
  const skeletons = {
    a: () => `<div class="va-stage ground"><span class="px-skel skel-page" aria-hidden="true"></span></div>
      <div class="skel-lines" aria-hidden="true"><span class="px-skel px-skel--title"></span><span class="px-skel px-skel--title app-skel-w80"></span><span class="px-skel px-skel--line app-skel-w60"></span></div>`,
    b: () => `<div class="skel-lines" aria-hidden="true"><span class="px-skel px-skel--title"></span><span class="px-skel px-skel--line app-skel-w60"></span></div><div class="vb-stage ground"><span class="px-skel skel-page" aria-hidden="true"></span></div>`,
    c: () => `<div class="skel-lines" aria-hidden="true"><span class="px-skel px-skel--title"></span><span class="px-skel px-skel--line app-skel-w60"></span></div><div class="desk ground"><span class="px-skel skel-page" aria-hidden="true"></span></div>`
  };

  // ---------- the pinned actions ----------
  const mark = (busy) => `<button class="btn btn--pale px-focusable${busy ? ' btn--icon' : ''}" aria-pressed="${bookmarked}" data-act="bookmark" aria-label="${bookmarked ? 'Bookmarked' : 'Bookmark'}">${icon(bookmarked ? 'bookmarkFill' : 'bookmark')}${busy ? '' : `<span>${bookmarked ? 'Bookmarked' : 'Bookmark'}</span>`}</button>`;
  function dockHTML(r) {
    if (st === 'downloading') return `<div class="dock__row">${mark(true)}<div class="prog" role="progressbar" aria-label="Downloading" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${Math.round(prog)}" style="--p:${prog}%"><span class="prog__label"><span>Downloading</span><span data-pct>${Math.round(prog)}%</span></span><span class="prog__label prog__label--fill" aria-hidden="true"><span>Downloading</span><span data-pct>${Math.round(prog)}%</span></span></div><button class="btn btn--pale btn--icon px-focusable" data-act="cancel" aria-label="Cancel download">${icon('close')}</button></div>`;
    if (st === 'failed') return `<p class="dock__note" role="alert">${art('s32-download-failed')}<span>Download stopped at 40%.</span></p><div class="dock__row">${mark(false)}<button class="btn btn--ink btn--main px-focusable" data-act="download">${icon('download')}Retry</button></div>`;
    if (st === 'downloaded') return `<p class="dock__note">${icon('download')}<span>Ready offline, ${P.mb(r.mb)}</span></p><div class="dock__row">${mark(false)}<button class="btn btn--ink btn--main px-focusable" data-act="open">${icon('navLibrary')}Open</button></div>`;
    if (st === 'offline') return `<p class="dock__note" id="dl-why">Downloads need a connection.</p><div class="dock__row">${mark(false)}<button class="btn btn--main px-focusable" disabled aria-describedby="dl-why">${icon('download')}Download · ${P.mb(r.mb)}</button></div>`;
    if (st === 'loading') return `<div class="dock__row" role="status" aria-label="Loading"><span class="px-skel skel-btn"></span></div>`;
    return `<div class="dock__row">${mark(false)}<button class="btn btn--ink btn--main px-focusable" data-act="download">${icon('download')}Download · ${P.mb(r.mb)}</button></div>`;
  }
  function drawDock() {
    const dock = document.querySelector('.dock');
    dock.hidden = st === 'unavailable';
    if (!dock.hidden) dock.innerHTML = dockHTML(live());
  }

  // ---------- page interactions ----------
  const smooth = () => (reduce.matches ? 'auto' : 'smooth');
  function initViewer(r) {
    const rail = document.querySelector('.va-rail'); if (!rail) return;
    const slides = [...rail.children], track = document.querySelector('.dots__track'), dots = [...track.children], count = document.querySelector('[data-count]');
    const few = r.pages <= 7; let cur = -1, raf = 0, drag = null, moved = 0;
    const pitch = () => Math.max(1, slides[1] ? slides[1].offsetLeft - slides[0].offsetLeft : 1);
    const fillNear = (i) => { for (let k = Math.max(0, i - 2); k <= Math.min(r.pages - 1, i + 2); k++) PG.fill(slides[k].querySelector('[data-pg]')); };
    function setCur(i) {
      if (i === cur) return; cur = i;
      count.textContent = `${P.num(i + 1)} / ${P.num(r.pages)}`;
      dots.forEach((el, k) => el.classList.toggle('is-on', k === i));
      if (!few) {
        const off = Math.max(0, Math.min(r.pages - 7, i - 3));
        track.style.transform = `translateX(calc(var(--d) * ${off * -2}))`;
        dots.forEach((el, k) => el.classList.toggle('is-edge', (k === off && off > 0) || (k === off + 6 && off + 7 < r.pages)));
      }
      fillNear(i);
    }
    let applied = [];
    function update() {
      raf = 0;
      const p = pitch(), idx = Math.max(0, Math.min(r.pages - 1, Math.round(rail.scrollLeft / p)));
      setCur(idx);
      if (reduce.matches) return;
      const mid = rail.scrollLeft + rail.clientWidth / 2, lo = Math.max(0, idx - 2), hi = Math.min(r.pages - 1, idx + 2);
      applied.filter((k) => k < lo || k > hi).forEach((k) => { const pg = slides[k].querySelector('.paper'); pg.style.transform = ''; pg.style.opacity = ''; });
      applied = [];
      for (let k = lo; k <= hi; k++) {
        const s = slides[k], t = Math.min(1, Math.abs(s.offsetLeft + s.offsetWidth / 2 - mid) / p), pg = s.querySelector('.paper');
        pg.style.transform = `scale(${1 - 0.1 * t})`; pg.style.opacity = String(1 - 0.35 * t); applied.push(k);
      }
    }
    const schedule = () => { if (!raf) raf = requestAnimationFrame(update); };
    rail.addEventListener('scroll', schedule, { passive: true });
    const go = (i) => rail.scrollTo({ left: slides[i].offsetLeft - (rail.clientWidth - slides[i].offsetWidth) / 2, behavior: smooth() });
    rail.addEventListener('keydown', (e) => { if (e.key === 'ArrowRight') { e.preventDefault(); go(Math.min(r.pages - 1, cur + 1)); } if (e.key === 'ArrowLeft') { e.preventDefault(); go(Math.max(0, cur - 1)); } });
    rail.addEventListener('click', (e) => {
      if (moved > 6) return;
      const s = e.target.closest('[data-slide]'); if (!s) return;
      const i = Number(s.dataset.slide);
      if (i === cur) P.snackbar('Opens the full-screen pages'); else go(i);
    });
    // a mouse can drag the rail too; touch uses the native scroll
    rail.addEventListener('pointerdown', (e) => { moved = 0; if (e.pointerType !== 'mouse') return; drag = { x: e.clientX, left: rail.scrollLeft, id: e.pointerId }; });
    rail.addEventListener('pointermove', (e) => { if (!drag) return; moved = Math.max(moved, Math.abs(e.clientX - drag.x)); if (moved > 6) { if (!rail.classList.contains('is-drag')) { rail.classList.add('is-drag'); rail.setPointerCapture(drag.id); } rail.scrollLeft = drag.left - (e.clientX - drag.x); } });
    const end = () => { if (!drag) return; drag = null; rail.classList.remove('is-drag'); if (moved > 6) go(Math.max(0, Math.min(r.pages - 1, Math.round(rail.scrollLeft / pitch())))); };
    rail.addEventListener('pointerup', end); rail.addEventListener('pointercancel', end);
    new ResizeObserver(schedule).observe(rail);
    update();
  }

  function initDeck(r) {
    const stack = document.querySelector('[data-deck]'); if (!stack) return;
    const n = r.pages, els = new Map(), count = document.querySelector('[data-count]'), prev = document.querySelector('[data-deck-prev]'), next = document.querySelector('[data-deck-next]');
    let cur = 0;
    function sync() {
      for (let i = Math.max(0, cur - 1); i <= Math.min(n - 1, cur + 4); i++) {
        if (els.has(i)) continue;
        const s = document.createElement('div'); s.className = 'sheet'; s.innerHTML = page(r, i); s.style.setProperty('--i', String(Math.max(-1, Math.min(i - cur, 4)))); stack.appendChild(s); els.set(i, s); PG.fill(s.querySelector('[data-pg]'));
      }
      els.forEach((s, i) => {
        if (i < cur - 1 || i > cur + 4) { s.remove(); els.delete(i); return; }
        const k = Math.max(-1, Math.min(i - cur, 4));
        s.style.setProperty('--i', String(k)); s.style.zIndex = String(10 - k); s.style.transform = '';
        s.classList.toggle('is-top', k === 0); s.classList.toggle('is-past', k < 0); s.classList.toggle('is-hidden', k >= 4); s.setAttribute('aria-hidden', String(k !== 0));
      });
      count.textContent = `Page ${P.num(cur + 1)} of ${P.num(n)}`;
      prev.disabled = cur === 0; next.disabled = cur >= n - 1;
    }
    const step = (dir) => { const t = cur + dir; if (t < 0 || t >= n) return; cur = t; sync(); };
    prev.addEventListener('click', () => step(-1)); next.addEventListener('click', () => step(1));
    stack.addEventListener('keydown', (e) => { if (e.key === 'ArrowRight') { e.preventDefault(); step(1); } if (e.key === 'ArrowLeft') { e.preventDefault(); step(-1); } });
    let drag = null;
    stack.addEventListener('pointerdown', (e) => { if (e.button) return; drag = { x: e.clientX, t: e.timeStamp, dx: 0 }; stack.setPointerCapture(e.pointerId); });
    stack.addEventListener('pointermove', (e) => {
      if (!drag) return; const dx = e.clientX - drag.x; drag.dx = dx;
      if (Math.abs(dx) < 4 || reduce.matches) return;
      stack.classList.add('is-drag');
      const top = els.get(cur), back = els.get(cur - 1);
      if (dx > 0 && back) { top.style.transform = ''; back.style.transform = `translate(calc(-100% - var(--plix-space-10) + ${dx}px), 0)`; }
      else { if (back) back.style.transform = ''; const pull = dx < 0 && cur < n - 1 ? dx : dx * 0.2; top.style.transform = `translate(${pull}px, 0)`; }
    });
    const end = (e, cancelled) => {
      if (!drag) return; const { dx, t } = drag; drag = null;
      const vel = Math.abs(dx) / Math.max(1, e.timeStamp - t), far = Math.abs(dx) > 70 || vel > 0.5;
      stack.classList.remove('is-drag');
      if (cancelled) { sync(); return; }
      if (Math.abs(dx) < 6) { sync(); P.snackbar('Opens the full-screen pages'); return; }
      if (far && dx < 0 && cur < n - 1) cur += 1; else if (far && dx > 0 && cur > 0) cur -= 1;
      sync();
    };
    stack.addEventListener('pointerup', (e) => end(e, false)); stack.addEventListener('pointercancel', (e) => end(e, true));
    sync();
  }

  // the bar over the page says which page you've reached
  function initReader(r) {
    const desk = document.querySelector('[data-desk]'); if (!desk) return;
    const sc = document.querySelector('.scroll'), title = document.querySelector('.px-appbar__title'), pages = [...desk.children];
    const gap = () => Math.max(1, pages[1] ? pages[1].offsetTop - pages[0].offsetTop : pages[0].offsetHeight);
    readerUpdate = () => {
      const top = pages[0].getBoundingClientRect().top - sc.getBoundingClientRect().top, g = gap();
      const i = Math.max(0, Math.min(r.pages - 1, Math.round((sc.clientHeight * 0.4 - top) / g)));
      title.textContent = `Page ${P.num(i + 1)} of ${P.num(r.pages)}`;
      for (let k = Math.max(0, i - 1); k <= Math.min(r.pages - 1, i + 2); k++) PG.fill(pages[k].querySelector('[data-pg]'));
    };
    readerUpdate();
    document.querySelector('[data-fold]').addEventListener('click', (e) => {
      const b = e.currentTarget, open = b.getAttribute('aria-expanded') !== 'true';
      b.setAttribute('aria-expanded', String(open)); document.querySelector('[data-fold-wrap]').classList.toggle('is-open', open);
    });
    desk.addEventListener('click', (e) => { if (e.target.closest('[data-page]')) P.snackbar('Opens the full-screen pages'); });
  }
  let readerUpdate = null;

  function appbar(r, gone) {
    const back = `<button class="px-iconbtn px-focusable" aria-label="Back" data-act="back">${icon('back')}</button>`;
    if (gone) return `<div class="app-bar"><div class="px-appbar">${back}</div></div>`;
    return `<div class="app-bar"><div class="px-appbar">${back}
      <h2 class="px-appbar__title t-fade" aria-hidden="true" dir="auto">${st === 'loading' ? '' : noBreak(r.title)}</h2>
      <div class="px-appbar__actions"><button class="px-iconbtn px-focusable" aria-label="Share" aria-haspopup="menu" data-act="share">${icon('share')}</button>
      <button class="px-iconbtn px-focusable" aria-label="More options" aria-haspopup="menu" data-act="more">${icon('more')}</button></div></div></div>`;
  }

  function draw() {
    clearTimeout(timer); timer = 0;
    bookmarked = st === 'bookmarked'; prog = 40;
    const r = live(), gone = st === 'unavailable', sc = document.querySelector('.scroll');
    readerUpdate = null;
    sc.innerHTML = appbar(r, gone) + (gone
      ? `<div class="px-empty px-empty--compact state-gone">${art('s32-unavailable')}<p class="px-empty__head">This resource is no longer available.</p><div class="px-empty__actions"><button class="px-btn px-focusable" data-act="explore">${icon('navExplore')}Explore</button></div></div>`
      : `${st === 'offline' ? P.offlineBanner() : ''}${st === 'loading' ? skeletons[v]() : VIEW[v](r)}<div class="app-pad"></div>`);
    drawDock();
    PG.hydrate(sc);
    if (st !== 'loading' && !gone) { if (v === 'a') initViewer(r); if (v === 'b') initDeck(r); if (v === 'c') initReader(r); }
    sc.scrollTop = 0; sc.dispatchEvent(new Event('scroll'));
    requestAnimationFrame(() => sc.dispatchEvent(new Event('scroll')));
  }
  window.RS = { set(nv, nd, nst) { v = nv; d = nd; st = nst; closeSnack(); P.closeMenu(); draw(); } };
  const closeSnack = () => P.closeSnack();

  // ---------- download, simulated ----------
  function startDownload() {
    const t0 = performance.now(), dur = 2600;
    st = 'downloading'; prog = 0; drawDock();
    const stepD = () => {
      const pct = Math.min(100, ((performance.now() - t0) / dur) * 100);
      prog = pct; const bar = document.querySelector('.prog');
      if (bar) { bar.style.setProperty('--p', `${pct}%`); bar.setAttribute('aria-valuenow', String(Math.round(pct))); document.querySelectorAll('[data-pct]').forEach((el) => { el.textContent = `${Math.round(pct)}%`; }); }
      if (pct < 100) timer = setTimeout(stepD, 60);
      else { timer = 0; st = 'downloaded'; drawDock(); P.snackbar('Downloaded. It’s ready offline.'); }
    };
    stepD();
  }

  // ---------- every tap on the screen ----------
  const ACTIONS = {
    back: () => P.snackbar('Goes back to the list'),
    share: () => P.snackbar('Opens the share options'),
    more: (b) => P.menu(b, [{ label: 'Report', icon: 'flag', run: () => P.snackbar('Opens Report (S34)') }], 'app-menu--top'),
    profile: () => P.snackbar(`Opens ${live().by.h}’s profile`),
    source: () => P.snackbar(`Opens ${live().source} in the browser`),
    explore: () => P.snackbar('Goes to Explore'),
    open: () => P.snackbar('Opens the pages'),
    download: startDownload,
    cancel: () => { clearTimeout(timer); timer = 0; st = 'ready'; drawDock(); },
    bookmark: () => { bookmarked = !bookmarked; drawDock(); if (bookmarked) P.snackbar('Bookmarked. Find it in Library.', [{ label: 'View', run: () => P.snackbar('Opens Saved in Library') }]); }
  };
  document.addEventListener('click', (e) => {
    const b = e.target.closest('[data-act]'); if (!b) return;
    if (b.tagName === 'A') e.preventDefault();
    ACTIONS[b.dataset.act]?.(b);
  });

  P.mount({
    screen: 'S32', dir: 'a', nav: false,
    render: () => '',
    after: () => {
      const dock = document.createElement('div'); dock.className = 'dock'; document.body.appendChild(dock);
      document.querySelector('.scroll').addEventListener('scroll', () => { if (readerUpdate) readerUpdate(); }, { passive: true });
      draw();
    }
  });
})();

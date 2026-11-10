/* n027: S50 in three versions. Same data, same voice, same nav; the podium and the list change. */
(function () {
  'use strict';
  const qs = new URLSearchParams(location.search);
  const V = ['A', 'B', 'C'].includes(qs.get('v')) ? qs.get('v') : 'A';
  const share = qs.get('you') === 'share';
  const { esc, icon, num, pl } = P;
  const { D, setKey, me, meTag, avatar, pts, ptsWords } = S3;
  let period = 'month';

  const thanks = (r, n) => `Rank ${n}, ${esc(r.p.h)}, ${ptsWords(r.pts)}, ${esc(r.uni)}, helped ${pl(r.helped, 'student', 'students')}. Thank you, ${esc(r.p.h)}`;
  const seg = () => `<div class="ld-seg"><div class="px-seg px-seg--block" role="radiogroup" aria-label="Period">
    <button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="${period === 'month'}" data-period="month"><span>This month</span></button>
    <button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="${period === 'all'}" data-period="all"><span>All time</span></button></div></div>`;
  const bar = () => `<div class="ld-bar"><h1 class="ld-title">Top contributors</h1><button type="button" class="px-iconbtn ld-info px-focusable" aria-label="How points work">${icon('info')}</button></div>`;

  // reading and focus order is 1, 2, 3 in the DOM; CSS places 2 left, 1 centre, 3 right
  const who = (r, n) => `<span class="ld-who">${avatar(r.p, n === 1 ? 72 : 56, 'px-avatar--cut')}<span class="ld-who__t">Thank you,</span><span class="ld-who__h" dir="auto">${esc(r.p.h)}</span><span class="ld-who__p plix-num">${pts(r.pts)}</span></span>`;

  const colA = (r, n) => `<li class="ld-col ld-col--${n}"><button type="button" class="ld-pod px-focusable" aria-label="${thanks(r, n)}">
    ${who(r, n)}
    <span class="ld-block" aria-hidden="true"><i class="ld-block__top"></i><span class="ld-block__face"><b class="ld-num plix-num">${n}</b><span class="ld-meta" dir="auto">${esc(r.uni)}</span><span class="ld-meta">${P.helped(r.helped)}</span></span></span></button></li>`;

  const colB = (r, n) => `<li class="ld-col ld-col--${n}"><button type="button" class="ld-pod px-focusable" aria-label="${thanks(r, n)}">
    <span class="ld-stand" aria-hidden="true">${avatar(r.p, n === 1 ? 80 : 60, 'px-avatar--cut')}</span>
    <span class="ld-block" aria-hidden="true"><i class="ld-block__top"></i><span class="ld-block__face"><b class="ld-num plix-num">${n}</b>
      <span class="ld-who__t">Thank you,</span><span class="ld-who__h" dir="auto">${esc(r.p.h)}</span><span class="ld-who__p plix-num">${pts(r.pts)}</span><span class="ld-meta" dir="auto">${esc(r.uni)}</span><span class="ld-meta">${P.helped(r.helped)}</span></span></span></button></li>`;

  // C: the pile's height is the person's real points. Thickness of one sheet needs a token (see HANDOFF).
  const PITCH = 5, TALLEST = 150;
  const colC = (r, n, top) => {
    const sheets = Math.max(6, Math.round((TALLEST * r.pts) / top / PITCH));
    const stack = Array.from({ length: sheets }, (_, k) => `<i class="ld-sh" style="--k:${sheets - 1 - k};--dx:${((k * 7) % 5) - 2}px"></i>`).join('');
    return `<li class="ld-col ld-col--${n}" data-tag="${r.p.t}" style="--sheets:${sheets}"><button type="button" class="ld-pod px-focusable" aria-label="${thanks(r, n)}">
      <span class="ld-stand" aria-hidden="true">${avatar(r.p, n === 1 ? 72 : 56, 'px-avatar--cut')}</span>
      <span class="ld-pile" aria-hidden="true"><i class="ld-pile__top"></i>${stack}<b class="ld-band plix-num">${n}</b></span>
      <span class="ld-cap" aria-hidden="true"><span class="ld-who__t">Thank you,</span><span class="ld-who__h" dir="auto">${esc(r.p.h)}</span><span class="ld-who__p plix-num">${pts(r.pts)}</span><span class="ld-meta" dir="auto">${esc(r.uni)}</span><span class="ld-meta">${P.helped(r.helped)}</span></span></button></li>`;
  };

  const row = (r, n) => `<li><button type="button" class="ld-row px-focusable" aria-label="${thanks(r, n)}">
    <span class="ld-row__n plix-num" aria-hidden="true">${V === 'B' ? '' : num(n)}</span>${avatar(r.p, 40)}
    <span class="ld-row__who" aria-hidden="true"><span class="ld-row__t" dir="auto"><span class="ld-row__ty">Thank you,</span> ${esc(r.p.h)}</span><span class="ld-row__m" dir="auto">${esc(r.uni)} · ${P.helped(r.helped)}</span></span>
    <span class="ld-row__end" aria-hidden="true"><span class="ld-row__p plix-num">${pts(r.pts)}</span>${V === 'B' ? `<span class="ld-row__r plix-num">#${num(n)}</span>` : ''}</span></button></li>`;

  const render = () => {
    const list = period === 'all' ? D.board[setKey].allTime : D.board[setKey].month;
    const top = list.slice(0, 3);
    const cols = top.map((r, i) => (V === 'A' ? colA : V === 'B' ? colB : colC)(r, i + 1, top[0].pts)).join('');
    return `<div class="ld ld--${V}" id="ld">
      <div class="ld-stage">${V === 'A' ? '<i class="ld-beam" aria-hidden="true"></i>' : ''}<i class="ld-floor" aria-hidden="true"></i>
        ${bar()}${seg()}
        <ol class="ld-podium" aria-label="Top 3">${cols}</ol>
      </div>
      <section class="ld-sheet" aria-label="Ranks 4 and down">
        ${V === 'A' ? '<i class="ld-handle" aria-hidden="true"></i>' : ''}
        <ol class="ld-rows">${list.slice(3).map((r, i) => row(r, i + 4)).join('')}</ol>
        <div class="app-pad"></div>
      </section>
    </div>`;
  };

  const pinned = () => share
    ? `<div class="s3-pinned ld-pinned"><button type="button" class="px-rank is-you px-focusable" aria-label="Share your notes to join the thank-you wall. Go to Library">${avatar(meTag, 32)}<span class="px-rank__who"><span class="px-rank__title">Share your notes to join the thank-you wall.</span></span>${icon('chev')}</button></div>`
    : `<div class="s3-pinned ld-pinned"><button type="button" class="px-rank is-you px-focusable" aria-label="You, rank ${num(me.rank)}, ${ptsWords(me.pts)}. Helped ${pl(me.helped, 'student', 'students')}. Open Me">${avatar(meTag, 32)}<span class="px-rank__who" aria-hidden="true"><span class="px-rank__title"><span class="s3-you">You</span> · #${num(me.rank)} · ${pts(me.pts)} <span aria-hidden="true">🎉</span></span></span>${icon('chev')}</button></div>`;

  P.mount({ screen: 'S50', nav: 'rank', me: meTag, render, dock: pinned() });
  document.body.dataset.v = V;

  const sc = document.querySelector('.scroll');
  const status = document.querySelector('.app-status');
  const play = () => { const r = document.documentElement; r.classList.remove('ld-play'); void r.offsetWidth; r.classList.add('ld-play'); };
  // at rest the list ends on a whole row above the dock: the stage takes the few px a cut row would have shown
  const settle = () => {
    const ld = document.getElementById('ld'); ld.style.setProperty('--nudge', '0px');
    const dockTop = document.querySelector('.app-dock').getBoundingClientRect().top;
    const cut = [...document.querySelectorAll('.ld-row')].find((r) => { const b = r.getBoundingClientRect(); return b.top < dockTop && b.bottom > dockTop; });
    if (cut) ld.style.setProperty('--nudge', `${Math.ceil(dockTop - cut.getBoundingClientRect().top)}px`);
  };
  const syncStatus = () => { const s = document.querySelector('.ld-sheet'); status.classList.toggle('is-stuck', sc.scrollTop > s.offsetTop - status.offsetHeight); };
  sc.addEventListener('scroll', syncStatus, { passive: true });

  // the review stays in this frame: tabs and rows don't route away (capture, so the app's own tab handlers never run)
  document.addEventListener('click', (e) => {
    if (e.target.closest('[data-nav]')) { e.stopPropagation(); e.preventDefault(); return; }
    const opt = e.target.closest('[data-period]');
    if (!opt || opt.dataset.period === period) return;
    period = opt.dataset.period;
    const y = sc.scrollTop;
    document.documentElement.classList.remove('ld-play'); // the entrance is for arriving; a period change is an instant swap
    document.getElementById('ld').outerHTML = render();
    settle(); sc.scrollTop = y; syncStatus();
    document.querySelector(`[data-period="${period}"]`)?.focus({ preventScroll: true });
  }, true);

  window.addEventListener('message', (e) => {
    if (e.origin !== location.origin) return;
    if (e.data === 'replay') { sc.scrollTop = 0; syncStatus(); play(); }
  });
  settle(); play();
  if (document.fonts?.ready) document.fonts.ready.then(() => { if (sc.scrollTop === 0) settle(); });
})();

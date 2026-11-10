/* n027 bench: A/B/C switcher, Replay, the Pick buttons. Picks go to the PM through /api/feedback; nothing changes in the app. */
(function () {
  const OPTIONS = [
    { k: 'A', name: 'The stage', d: 'A full Orchid stage with three engraved blocks, first place in the centre, and the list on a white sheet with a handle sliding over it. Big thin rank numbers on the rows.',
      range: 'Closest to your references: brand colour, spent on this one screen only.', keeps: 'This is the one version that keeps colour.' },
    { k: 'B', name: 'The plinth', d: 'Pale grey plinths on white. Names and points are engraved on the block faces, so the Tag is the only colour left. Ranks sit on the right, like your second reference.',
      range: 'The podium translated fully into the white app: white and true greys, no tint.' },
    { k: 'C', name: 'The pile', d: 'The podium is the notes people shared: a pile of pages in each person’s Tag colour, its height set by their real points, with their Tag stuck on top. Pages drop in one by one.',
      range: 'In between: white app, and the only colour is each person’s own Tag colour.' },
  ];
  const TOP = { k: 'C', why: 'My pick: it could only be Plix, the podium is literally the notes people gave, and it celebrates them without a game look.' };
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n027-leaderboard/index.html';
  const $ = (id) => document.getElementById(id);
  const frame = $('screen');
  let cur = 'A', you = 'ranked';

  $('seg').innerHTML = OPTIONS.map((o) => `<button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="${o.k === cur}" data-v="${o.k}"><span>${o.k}</span></button>`).join('');
  $('vers').innerHTML = OPTIONS.map((o) => `<li class="n27-ver${o.k === cur ? ' is-current' : ''}" id="ver-${o.k}">
    <h2>${o.k}: ${o.name}</h2><p>${o.d}</p><p class="n27-range">${o.range}</p>${o.keeps ? `<p class="n27-range n27-keeps">${o.keeps}</p>` : ''}${TOP.k === o.k ? `<p class="n27-mine">${TOP.why}</p>` : ''}
    <div class="n27-ver__pick"><button type="button" class="px-btn px-btn--tonal n27-pick px-focusable" data-pick="${o.k}">Pick ${o.k}</button><span class="n27-ver__status" role="status" id="status-${o.k}"></span></div></li>`).join('');

  const src = () => `screen.html?v=${cur}&you=${you}`;
  function show() {
    frame.src = src();
    document.querySelectorAll('[data-v]').forEach((b) => b.setAttribute('aria-checked', b.dataset.v === cur));
    document.querySelectorAll('.n27-ver').forEach((el) => el.classList.toggle('is-current', el.id === `ver-${cur}`));
  }
  $('seg').addEventListener('click', (e) => { const b = e.target.closest('[data-v]'); if (b && b.dataset.v !== cur) { cur = b.dataset.v; show(); } });
  document.querySelectorAll('[data-you]').forEach((b) => b.addEventListener('click', () => {
    if (b.dataset.you === you) return; you = b.dataset.you;
    document.querySelectorAll('[data-you]').forEach((x) => x.setAttribute('aria-checked', x.dataset.you === you)); show();
  }));
  $('replay').addEventListener('click', () => frame.contentWindow?.postMessage('replay', location.origin));

  $('vers').addEventListener('click', async (e) => {
    const b = e.target.closest('[data-pick]'); if (!b) return;
    const o = OPTIONS.find((x) => x.k === b.dataset.pick); const st = $(`status-${o.k}`);
    b.disabled = true; st.textContent = 'Sending your pick';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `leaderboard: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Leaderboard redesign' }) });
      if (!r.ok) throw new Error(String(r.status));
      st.textContent = 'Picked. The PM has it.';
    } catch (err) { b.disabled = false; st.textContent = 'Your pick did not send. Press it again.'; }
  });

  const PHONE = 402 + 2 * parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--plix-space-5'));
  const PHONE_H = 874 + (PHONE - 402);
  function fit() {
    const col = document.querySelector('.n27-stagecol'), cs = getComputedStyle(col);
    const availW = col.clientWidth - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight);
    const availH = (matchMedia('(max-width: 860px)').matches ? PHONE_H : innerHeight - parseFloat(cs.paddingTop) - parseFloat(cs.paddingBottom));
    const s = Math.min(1, availW / PHONE, availH / PHONE_H);
    $('phone').style.transform = `scale(${s})`;
    $('fit').style.width = `${PHONE * s}px`; $('fit').style.height = `${PHONE_H * s}px`;
  }
  addEventListener('resize', fit); fit();
})();

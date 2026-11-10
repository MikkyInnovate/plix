/* Review shell: version and state switches, the phone, and picks to the PM through /api/feedback. Never remembers the last version: it always opens on the top pick. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n036-library/index.html';
  const OPTIONS = [
    { k: 'A', name: 'Course wall', diff: 'Your courses are tiles with big codes, the one you added to last is the biggest, and Add pages sits right on it.',
      why: 'Today you hunt through lookalike page thumbnails for a course you already know by code; here the code is the tile.',
      top: 'My top pick: a student thinks in course codes, and this gets from the code to the notes in one tap, the same way the Explore wall you liked does.' },
    { k: 'B', name: 'Grouped list', diff: 'A plain iOS list on a pale page. Your subjects sit in grouped cards, and Shared, Saved and Downloads are rows that open their own pages.',
      why: 'Today four tabs give Downloads the same weight as your notes; here the notes own the page and the rest is one row away.' },
    { k: 'C', name: 'Pick up', diff: 'It opens on the class you were on, with its last pages and Add pages. Everything other people gave you sits under one switch.',
      why: 'Today you have to find the document before you can add to it, even though most visits are to add today’s class; here that class is already waiting at the top.' }
  ];
  const STATES = [['docs', 'Documents'], ['saved', 'Saved'], ['empty', 'Empty']];
  const vSeg = document.querySelector('[data-versions]'), sSeg = document.querySelector('[data-states]'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  vSeg.innerHTML = OPTIONS.map((o) => `<button type="button" class="px-seg__opt" role="radio" data-k="${o.k}" aria-checked="false">${o.k}</button>`).join('');
  sSeg.innerHTML = STATES.map(([k, l]) => `<button type="button" class="px-seg__opt" role="radio" data-s="${k}" aria-checked="false">${l}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.diff}</p>
    <p class="why">${o.why}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let ver = 'A', state = 'docs';
  function render() {
    vSeg.querySelectorAll('button').forEach((b) => b.setAttribute('aria-checked', String(b.dataset.k === ver)));
    sSeg.querySelectorAll('button').forEach((b) => b.setAttribute('aria-checked', String(b.dataset.s === state)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === ver));
    phone.src = `screen.html?v=${ver.toLowerCase()}&s=${state}`;
  }
  vSeg.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b && b.dataset.k !== ver) { ver = b.dataset.k; render(); } });
  sSeg.addEventListener('click', (e) => { const b = e.target.closest('[data-s]'); if (b && b.dataset.s !== state) { state = b.dataset.s; render(); } });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v && v.dataset.v !== ver) { ver = v.dataset.v; render(); } return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `library: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Library redesign' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  render();
})();

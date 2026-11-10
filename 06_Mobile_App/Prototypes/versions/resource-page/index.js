/* Review shell: A/B/C, Short/Long/Worst case, states, the phone, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/resource-page/index.html';
  const TOP = 'A';
  const OPTIONS = [
    { k: 'A', name: 'Viewer', line: 'Big pages you swipe at the top, then the title, who shared it and a tidy set of details.',
      top: 'My top pick: you can check the paper the moment the screen opens, and everything else is still one short scroll below it.' },
    { k: 'B', name: 'Deck', line: 'Title first, then a stack of pages you flick through, with the details written as one sentence.' },
    { k: 'C', name: 'Reader', line: 'A small title above full-width pages you read down, with the details folded away.' }
  ];
  const STATES = [['ready', 'Ready'], ['bookmarked', 'Bookmarked'], ['downloading', 'Downloading'], ['failed', 'Stopped'], ['downloaded', 'Downloaded'], ['offline', 'Offline'], ['loading', 'Loading'], ['unavailable', 'Unavailable'], ['textbook', 'Textbook']];
  const tabs = document.querySelector('.switch--v'), modes = document.querySelector('.switch--m'), sts = document.querySelector('.switch--st'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  tabs.innerHTML = OPTIONS.map((o) => `<button type="button" role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  sts.innerHTML = STATES.map(([id, label]) => `<button type="button" data-st="${id}" aria-pressed="false">${label}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = TOP, d = 'short', st = 'ready';
  const apply = () => {
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === current)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === current));
    modes.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.d === d)));
    sts.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.st === st)));
    try { phone.contentWindow.RS?.set(current.toLowerCase(), d, st); } catch (e) { /* the phone is still loading */ }
  };
  phone.src = `screen.html?v=${TOP.toLowerCase()}&d=short&st=ready`;
  phone.addEventListener('load', apply);
  const show = (k) => { if (k !== current) { current = k; apply(); } };
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k); });
  modes.addEventListener('click', (e) => { const b = e.target.closest('[data-d]'); if (b && b.dataset.d !== d) { d = b.dataset.d; apply(); } });
  sts.addEventListener('click', (e) => { const b = e.target.closest('[data-st]'); if (b && b.dataset.st !== st) { st = b.dataset.st; apply(); } });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `resource-page: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Resource page' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  apply();
})();

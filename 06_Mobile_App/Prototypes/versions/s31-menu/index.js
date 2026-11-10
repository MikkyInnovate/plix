/* Review shell: A/B/C, Normal / Long names, Light / Dark, the phone, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/s31-menu/index.html';
  const TOP = 'A';
  const OPTIONS = [
    { k: 'A', name: 'Unfold', line: 'The menu unfolds from under the chip you tapped. Even rows, a near-black tick, the results stay in view.',
      top: 'My top pick: it opens where your finger already is, and it is the quickest to read and dismiss.' },
    { k: 'B', name: 'Thumb sheet', line: 'A short sheet rises from the bottom, within thumb reach. Drag it down or tap away to close.' },
    { k: 'C', name: 'In place', line: 'No layer at all. The chip row opens into the options and pushes the results down.' }
  ];
  const q = new URLSearchParams(location.search);
  const tabs = document.querySelector('.switch--v'), modes = document.querySelector('.switch--m'), themes = document.querySelector('.switch--t'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  tabs.innerHTML = OPTIONS.map((o) => `<button type="button" role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = TOP, mode = 'normal', theme = q.get('theme') === 'dark' ? 'dark' : 'light';
  const src = () => `screen.html?ver=${current.toLowerCase()}&theme=${theme}&mode=${mode}${mode === 'long' ? '&data=worst' : ''}`;
  const apply = () => {
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === current)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === current));
    modes.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.mode === mode)));
    themes.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.themeTo === theme)));
    document.documentElement.dataset.theme = theme;
    try { const w = phone.contentWindow; if (w && w.SM) { w.SM.set(current.toLowerCase()); w.document.documentElement.dataset.theme = theme; } } catch (e) { /* the phone is still loading */ }
  };
  phone.src = src();
  phone.addEventListener('load', apply);
  const show = (k) => { if (k !== current) { current = k; apply(); } };
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k); });
  modes.addEventListener('click', (e) => { const b = e.target.closest('[data-mode]'); if (b && b.dataset.mode !== mode) { mode = b.dataset.mode; apply(); phone.src = src(); } });
  themes.addEventListener('click', (e) => { const b = e.target.closest('[data-theme-to]'); if (b && b.dataset.themeTo !== theme) { theme = b.dataset.themeTo; apply(); } });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `s31-menu: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Filter menu' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  apply();
})();

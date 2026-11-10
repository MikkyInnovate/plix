/* Review shell: A/B/C, Normal / Worst case, the phone, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/resource-card/index.html';
  const TOP = 'A';
  const OPTIONS = [
    { k: 'A', name: 'Byline', line: 'Page on the left, then just the title, type and pages, and who shared it.',
      top: 'My top pick: three short lines held together, so the title leads and the small Tag says who shared it.' },
    { k: 'B', name: 'Foot row', line: 'Title and details beside the page, then one full-width row with the full Tag on the left and the university on the right.' },
    { k: 'C', name: 'Headline', line: 'The title gets the whole card width, with the page, its details and the person underneath.' }
  ];
  const tabs = document.querySelector('.switch--v'), modes = document.querySelector('.switch--m'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  tabs.innerHTML = OPTIONS.map((o) => `<button type="button" role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = TOP, mode = 'normal';
  const apply = () => {
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === current)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === current));
    modes.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.mode === mode)));
    try { phone.contentWindow.RC?.set(current.toLowerCase(), mode); } catch (e) { /* the phone is still loading */ }
  };
  phone.src = `screen.html?v=${TOP.toLowerCase()}&mode=normal`;
  phone.addEventListener('load', apply);
  const show = (k) => { if (k !== current) { current = k; apply(); } };
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k); });
  modes.addEventListener('click', (e) => { const b = e.target.closest('[data-mode]'); if (b && b.dataset.mode !== mode) { mode = b.dataset.mode; apply(); } });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `resource-card: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Resource card' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  apply();
})();

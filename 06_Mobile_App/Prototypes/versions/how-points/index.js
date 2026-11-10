/* Review shell: A/B/C switcher, Replay, the phone, and picks to the PM through /api/feedback. The choice is not persisted. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/how-points/index.html';
  const TOP = 'A';
  const OPTIONS = [
    { k: 'A', name: 'One stage', line: 'A single scene plays out: your note goes live, five real Tags open it one at a time, and the meter pays out one point.',
      top: 'My top pick: it is the only one that shows the fair-play rule happening, when a Tag opens the note twice and the count does not move.' },
    { k: 'B', name: 'Story cards', line: 'Four cards you swipe through, one stage each, ending on the filled meter and the point.' },
    { k: 'C', name: 'Board', line: 'The whole rule as one big five-slot equation at the top, with every other rule set out as a neat tile.' }
  ];
  const tabs = document.querySelector('.tabs'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  tabs.innerHTML = OPTIONS.map((o) => `<button type="button" role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = null;
  phone.style.width = '402px';
  function show(k) {
    if (k === current) return;
    current = k;
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === k)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === k));
    phone.src = `screen.html?v=${k.toLowerCase()}`;
  }
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k); });
  document.getElementById('replay').addEventListener('click', () => {
    try { const w = phone.contentWindow; w.document.querySelector('.scroll').scrollTop = 0; w.HP.replay(); } catch (e) { phone.src = phone.src; }
  });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `how-points: ${o.k} · ${o.name}`, screen: SCREEN, text: 'How points work' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  show(TOP);
})();

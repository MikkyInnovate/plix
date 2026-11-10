/* Review shell: A/B/C switcher, the phone frame, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n025-explore/index.html';
  const OPTIONS = [
    { k: 'A', name: 'Course wall', diff: 'Your courses are big sticker tiles. Tap one and its notes open right under it.',
      why: 'The shelf makes you hunt by paper thumbnail, but a student already knows the course code, so the course should be what you tap.',
      top: 'My top pick: students arrive thinking in course codes, and this is the shortest path from a code to its notes.' },
    { k: 'B', name: 'One list', diff: 'Everything is one neat list with a switch for Fresher, For you, Popular and New. Tap a row to open it in place.',
      why: 'Every item is shown large, so you see two or three things per screen and scroll sideways four times to compare them.' },
    { k: 'C', name: 'Need first', diff: 'Search leads and the page narrows as you type, or tap the kind of thing you need.',
      why: 'The page opens on a shelf when most students arrive with one need, and search is just a small field on the way past.' }
  ];
  const tabs = document.querySelector('.tabs'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  tabs.innerHTML = OPTIONS.map((o) => `<button role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.diff}</p>
    <p class="why">${o.why}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = null;
  function show(k, push) {
    if (k === current) return;
    current = k;
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === k)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === k));
    phone.src = `screen.html?v=${k.toLowerCase()}`;
    if (push) history.replaceState(null, '', `#${k.toLowerCase()}`);
  }
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k, true); });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v, true); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `explore: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Explore redesign' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  const initial = (location.hash.slice(1) || 'a').toUpperCase();
  show(OPTIONS.some((o) => o.k === initial) ? initial : 'A');
})();

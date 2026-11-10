/* Review shell: A/B/C switcher, the phone, the study speed, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n044-course-open/index.html';
  const TOP = 'C';
  const OPTIONS = [
    { k: 'A', name: 'Unfold', line: 'The notes open right under the tile and the wall moves down to make room.' },
    { k: 'B', name: 'Sheet', line: 'The tile grows into a full sheet that carries its sticker, with a row of stickers to change course.' },
    { k: 'C', name: 'Glide', line: 'The wall stays, the page glides up, and the notes travel out of the tile to their places below it.',
      top: 'My top pick: the notes visibly leave the tile you touched and land in view, so it is obvious what opened and where, and the wall stays exactly as it is.' }
  ];
  const tabs = document.querySelector('.tabs'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  tabs.innerHTML = OPTIONS.map((o) => `<button role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = null, speed = 1;
  const applySpeed = () => { try { phone.contentWindow.N044?.setSpeed(speed); } catch (e) { /* the phone is still loading */ } };
  phone.addEventListener('load', () => { applySpeed(); setTimeout(applySpeed, 400); });
  document.querySelector('.speed').addEventListener('click', (e) => { const b = e.target.closest('[data-speed]'); if (!b) return; speed = Number(b.dataset.speed); document.querySelectorAll('.speed button').forEach((x) => x.setAttribute('aria-pressed', String(x === b))); applySpeed(); });
  function show(k) {
    if (k === current) return;
    current = k;
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === k)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === k));
    phone.src = `screen.html?v=${k.toLowerCase()}`;
  }
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k); });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `course-open: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Course wall opening' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  show(TOP);
})();

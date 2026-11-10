/* Review shell: A/B/C switcher, width and text size, the phone, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n050-library-filter/index.html';
  const TOP = 'D';
  const OPTIONS = [
    { k: 'D', name: 'Fit capsule', line: 'One capsule: the chosen option always shows its icon and name on the white thumb, the others show their names when there is room and fold to icons when there is not. Tap, or drag the thumb.',
      top: 'My top pick: it gives you every name the phone has room for and never truncates one, so it stays clean at any width and text size.' },
    { k: 'A', name: 'Icon capsule', line: 'One capsule where only the chosen option shows its name; the other three stay as icons and the capsule resizes as you switch.' },
    { k: 'C', name: 'Sliding capsule', line: 'One capsule with all four names that you can drag sideways; the edge fades where more is waiting.' }
  ];
  const tabs = document.querySelector('.tabs'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  tabs.innerHTML = OPTIONS.map((o) => `<button type="button" role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = null, big = 0, width = 402;
  phone.style.width = `${width}px`;
  const tabNow = () => { try { return phone.contentWindow.N050?.cur ?? 0; } catch (e) { return 0; } };
  const src = (k, tab) => `screen.html?v=${k.toLowerCase()}&tab=${tab}&big=${big}`;
  function show(k) {
    if (k === current) return;
    const tab = current ? tabNow() : 0;
    current = k;
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === k)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === k));
    phone.src = src(k, tab);
  }
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k); });
  document.querySelector('[data-widths]').addEventListener('click', (e) => {
    const b = e.target.closest('[data-w]'); if (!b) return;
    width = Number(b.dataset.w); phone.style.width = `${width}px`;
    b.parentElement.querySelectorAll('[data-w]').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
  });
  document.querySelector('[data-text]').addEventListener('click', (e) => {
    const b = e.target.closest('[data-big]'); if (!b || Number(b.dataset.big) === big) return;
    big = Number(b.dataset.big);
    b.parentElement.querySelectorAll('[data-big]').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
    phone.src = src(current, tabNow());
  });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `library-filter: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Library filter' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  show(TOP);
})();

/* Review shell: A/B, Short / Long title / Worst case, state, width, theme, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/s12-head/index.html';
  const TOP = 'A';
  const OPTIONS = [
    { k: 'A', name: 'Book', line: 'The cover you tapped on the shelf stands beside the title, its page edge from the real page count. Publish and Edit pages share one row under it.', top: 'My top pick: the book ties this page to the Library you came from, and Publish, which you do once, stays in the header instead of sitting over your pages on every visit.' },
    { k: 'B', name: 'Album', line: 'No picture: the grid is the picture. Title, one quiet line and Edit pages, so the pages start higher. Publish floats near-black on the Add pages line, and steps aside for the Added pages bar.' }
  ];
  const STATES = [['', 'Private'], ['status=live', 'Live'], ['status=review', 'In review'], ['state=guest', 'Guest'], ['state=empty', 'First run'], ['state=offline', 'Offline'], ['state=error', 'Backup failed'], ['state=loading', 'Loading']];
  const $ = (s) => document.querySelector(s);
  const tabs = $('.switch--v'), list = $('.versions'), phone = $('#phone'), states = $('.switch--s');
  tabs.innerHTML = OPTIONS.map((o) => `<button type="button" role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  states.innerHTML = STATES.map(([q, n]) => `<button type="button" data-q="${q}" aria-pressed="${q === ''}">${n}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = TOP, mode = 'short', st = '', theme = 'light', width = 402;
  const url = () => `screen.html?v=${current.toLowerCase()}&mode=${mode}${st ? `&${st}` : ''}${theme === 'dark' ? '&theme=dark' : ''}`;
  const load = () => { phone.src = url(); };
  const pressed = (root, attr, val) => root.querySelectorAll(`button[${attr}]`).forEach((b) => b.setAttribute('aria-pressed', String(b.getAttribute(attr) === String(val))));
  const apply = () => {
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === current)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === current));
    pressed(document, 'data-mode', mode); pressed(document, 'data-q', st); pressed(document, 'data-w', width); pressed(document, 'data-t', theme);
    phone.width = width; phone.style.width = `${width}px`; phone.style.height = '874px';
    try { phone.contentWindow.RC?.set(current.toLowerCase(), mode); } catch (e) { /* the phone is still loading */ }
  };
  load();
  phone.addEventListener('load', apply);
  const show = (k) => { if (k !== current) { current = k; apply(); } };
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k); });
  document.addEventListener('click', (e) => {
    const m = e.target.closest('[data-mode]'); if (m && m.dataset.mode !== mode) { mode = m.dataset.mode; apply(); }
    const s = e.target.closest('[data-q]'); if (s && s.dataset.q !== st) { st = s.dataset.q; apply(); load(); }
    const w = e.target.closest('[data-w]'); if (w) { width = +w.dataset.w; apply(); }
    const t = e.target.closest('[data-t]'); if (t && t.dataset.t !== theme) { theme = t.dataset.t; apply(); load(); }
    if (e.target.closest('[data-add]')) { try { phone.contentWindow.RC?.add(4); } catch (err) { /* still loading */ } }
  });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `s12-head: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Document page header' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  apply();
})();

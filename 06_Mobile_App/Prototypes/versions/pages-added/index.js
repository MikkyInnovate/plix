/* Review shell: A/B/C, theme, long title, Replay, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/pages-added/index.html';
  const TOP = 'C';
  const OPTIONS = [
    { k: 'A', name: 'Make room', line: 'The grid opens and the four pages land in their slots, one after another. A small bar beside Add pages holds the count and the actions.' },
    { k: 'B', name: 'Counted in', line: 'The pages are already in the grid, waiting. A little stack in the bar gains them one by one as the count ticks up, and each page comes up to full as it’s counted. The bar slips away; swipe it down to dismiss.' },
    { k: 'C', name: 'Marked in place', line: 'No bar. The new pages arrive with their numbers marked, and Undo and Move… sit in the session row above them, for as long as you stay on the screen.',
      top: 'My top pick: nothing floats and nothing times out. The confirmation lives on the pages it’s about, and Undo lifts those exact pages back out.' }
  ];
  const tabs = document.querySelector('.switch--v'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  const themes = document.querySelector('.switch--t'), titles = document.querySelector('.switch--m');
  const note = document.querySelector('.note');
  tabs.innerHTML = OPTIONS.map((o) => `<button type="button" role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = TOP, theme = 'light', title = 'normal';
  const paint = () => {
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === current)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === current));
    themes.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.themeTo === theme)));
    titles.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.title === title)));
    document.documentElement.dataset.theme = theme;
  };
  const PA = () => { try { return phone.contentWindow.PA; } catch (e) { return null; } };
  const apply = (run = true) => { paint(); note.textContent = ''; if (run) PA()?.set({ v: current.toLowerCase(), theme, title }); };
  window.PA_note = (t) => { note.textContent = t; };
  phone.src = `screen.html?v=${TOP.toLowerCase()}&theme=${theme}&title=${title}`;
  paint();
  const show = (k) => { if (k !== current) { current = k; apply(); } };
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k); });
  themes.addEventListener('click', (e) => { const b = e.target.closest('[data-theme-to]'); if (b && b.dataset.themeTo !== theme) { theme = b.dataset.themeTo; apply(); } });
  titles.addEventListener('click', (e) => { const b = e.target.closest('[data-title]'); if (b && b.dataset.title !== title) { title = b.dataset.title; apply(); } });
  document.querySelector('[data-replay]').addEventListener('click', () => { note.textContent = ''; PA()?.replay(); });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `pages-added: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Pages added' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
})();

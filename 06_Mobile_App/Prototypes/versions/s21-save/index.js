/* Review shell: A/B/C, state, phone width, theme, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/s21-save/index.html';
  const TOP = 'A';
  const OPTIONS = [
    { k: 'A', name: 'The pile', line: 'The scanned pages sit as a fan you can flick through. The title is set large and edited where it stands; everything else is a quiet grouped row.',
      top: 'My top pick: the pages get the room, and it stays the most familiar and calm to use when you are saving between classes.' },
    { k: 'B', name: 'One sentence', line: 'A floating card. The pages run as a reel, and the whole form is one line you can read, with each choice a word you tap.' },
    { k: 'C', name: 'The folder', line: 'The pages stand in an open folder that carries the title. Choose where they go on the shelf below and Save drops them in.' }
  ];
  const STATES = [['first', 'First scan'], ['add', 'Add to document'], ['new', 'New document'], ['fixed', 'From a document'], ['import', 'Import'], ['textmode', 'Text mode'], ['storage', 'Phone full'], ['over300', 'Over 300 pages'], ['worst', 'Worst case']];
  const WIDTHS = [[360, 740], [402, 874], [440, 956]];
  const THEMES = ['light', 'dark'];
  const $ = (s) => document.querySelector(s);
  const tabs = $('.switch--v'), states = $('.switch--s'), widths = $('.switch--w'), themes = $('.switch--t'), list = $('.versions'), phone = $('#phone');
  tabs.innerHTML = OPTIONS.map((o) => `<button type="button" role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  states.innerHTML = STATES.map(([id, l]) => `<button type="button" data-s="${id}" aria-pressed="false">${l}</button>`).join('');
  widths.innerHTML = WIDTHS.map(([w]) => `<button type="button" data-w="${w}" aria-pressed="false">${w}</button>`).join('');
  themes.innerHTML = THEMES.map((t) => `<button type="button" data-t="${t}" aria-pressed="false">${t[0].toUpperCase()}${t.slice(1)}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  let current = TOP, state = 'first', width = 402, theme = 'light';
  const sync = () => {
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === current)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === current));
    states.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.s === state)));
    widths.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(+b.dataset.w === width)));
    themes.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.t === theme)));
    document.documentElement.dataset.theme = theme;
  };
  const size = () => { const h = WIDTHS.find(([w]) => w === width)[1]; phone.style.width = `${width}px`; phone.style.height = `${h}px`; phone.width = width; phone.height = h; };
  const apply = () => { sync(); try { phone.contentWindow.SAVE?.set(current.toLowerCase(), state, theme); } catch (e) { /* the phone is still loading */ } };
  size(); sync();
  phone.src = `screen.html?v=${TOP.toLowerCase()}&state=first&theme=light`;
  phone.addEventListener('load', apply);
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b && b.dataset.k !== current) { current = b.dataset.k; apply(); } });
  states.addEventListener('click', (e) => { const b = e.target.closest('[data-s]'); if (b && b.dataset.s !== state) { state = b.dataset.s; apply(); } });
  widths.addEventListener('click', (e) => { const b = e.target.closest('[data-w]'); if (b) { width = +b.dataset.w; size(); sync(); } });
  themes.addEventListener('click', (e) => { const b = e.target.closest('[data-t]'); if (b && b.dataset.t !== theme) { theme = b.dataset.t; apply(); } });
  $('.replay').addEventListener('click', () => { try { phone.contentWindow.SAVE?.replay(); } catch (e) { /* the phone is still loading */ } });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v && v.dataset.v !== current) { current = v.dataset.v; apply(); } return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `s21-save: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Save sheet' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
})();

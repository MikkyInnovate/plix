/* Review shell. Loads on the top pick every time; never remembers a choice. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/library-shelf/index.html';
  const OPTIONS = [
    { k: 'A', name: 'Spines', line: 'Every course stands upright with its code running up the spine, packed like a real library shelf.', top: 'My top pick: it is the shelf you described, and every course code reads at a glance.' },
    { k: 'B', name: 'Covers', line: 'Each course faces out with its sticker on the cover and a page edge that gets fatter as your notes grow.' },
    { k: 'C', name: 'Pulled forward', line: 'The course you touched last stands in front, the rest lean behind it, and the thinnest notes lie flat.' },
    { k: 'D', name: 'Folders', line: 'Each course is a colour folder with its real latest page rising out of it, stacked like a filing drawer, and it gets deeper as your notes grow.' }
  ];
  const TOP = 'A';
  const STATES = [['docs', 'Populated'], ['empty', 'Empty']];
  const vSeg = document.querySelector('[data-versions]'), sSeg = document.querySelector('[data-states]'), list = document.querySelector('.versions'), phone = document.getElementById('phone'), addBtn = document.querySelector('[data-add]'), addNote = document.querySelector('[data-add-note]');
  vSeg.innerHTML = OPTIONS.map((o) => `<button type="button" class="px-seg__opt" role="radio" data-k="${o.k}" aria-checked="false">${o.k}</button>`).join('');
  sSeg.innerHTML = STATES.map(([k, l]) => `<button type="button" class="px-seg__opt" role="radio" data-s="${k}" aria-checked="false">${l}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}"><h2>${o.k}, ${o.name}</h2><p>${o.line}</p>${o.top ? `<p class="top">${o.top}</p>` : ''}<div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div></article>`).join('');
  let ver = TOP, state = 'docs';
  function render() {
    vSeg.querySelectorAll('button').forEach((b) => b.setAttribute('aria-checked', String(b.dataset.k === ver)));
    sSeg.querySelectorAll('button').forEach((b) => b.setAttribute('aria-checked', String(b.dataset.s === state)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === ver));
    phone.src = `screen.html?v=${ver.toLowerCase()}${state === 'empty' ? '&state=empty' : ''}`;
    addBtn.disabled = state === 'empty'; addNote.textContent = state === 'empty' ? 'Needs a book on the shelf.' : '';
  }
  vSeg.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b && b.dataset.k !== ver) { ver = b.dataset.k; render(); } });
  sSeg.addEventListener('click', (e) => { const b = e.target.closest('[data-s]'); if (b && b.dataset.s !== state) { state = b.dataset.s; render(); } });
  addBtn.addEventListener('click', () => { phone.contentWindow.postMessage({ type: 'lib-add-pages' }, '*'); });
  addEventListener('message', (e) => { if (e.data && e.data.type === 'lib-added') { addNote.textContent = 'MTH 101 notes got 12 pages thicker. Switch version to see it again.'; addBtn.disabled = true; } });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v && v.dataset.v !== ver) { ver = v.dataset.v; render(); } return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick), status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `library-shelf: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Library bookshelf' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  render();
})();

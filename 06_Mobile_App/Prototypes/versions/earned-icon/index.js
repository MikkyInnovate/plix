/* Review shell: A/B, icon, theme, width, motion, Replay, the phone, and picks to the PM through /api/feedback. */
(function () {
  'use strict';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/earned-icon/index.html';
  const TOP = 'B';
  const OPTIONS = [
    { k: 'A', name: 'Peel', line: 'The icon is a sticker on its liner. Drag it and the corner follows your finger; pull far enough and it comes free and flies to its slot on your home row. Let go early and it lays back down.',
      how: 'Drag the sticker, or Use it.' },
    { k: 'B', name: 'The page', line: 'The whole screen is the sticker. It peels back from the corner, the way the Plix logo does, and your home screen is underneath with the new icon already on it. Use it finishes the peel, then the page lays back down.',
      how: 'Drag anywhere, or Use it.', top: 'My top pick: the idea only Plix can have, the app itself behaving like its logo. One gesture, no card.' }
  ];
  const ICONS = [['peek', 'Peek'], ['blep', 'Blep'], ['wink', 'Wink'], ['dogear', 'Dog-ear'], ['chill', 'Chill'], ['aww', 'Aww']];
  const HEIGHTS = { 360: 780, 402: 874, 440: 956 };
  const tabs = document.querySelector('.switch--v'), iconsEl = document.querySelector('.switch--icon'), list = document.querySelector('.versions'), phone = document.getElementById('phone');
  tabs.innerHTML = OPTIONS.map((o) => `<button type="button" role="tab" data-k="${o.k}" aria-selected="false">${o.k}</button>`).join('');
  iconsEl.innerHTML = ICONS.map(([k, n]) => `<button type="button" data-i="${k}" aria-pressed="false">${n}</button>`).join('');
  list.innerHTML = OPTIONS.map((o) => `<article class="v" data-v="${o.k}">
    <h2>${o.k}, ${o.name}</h2>
    <p>${o.line}</p>
    <p>${o.how}</p>
    ${o.top ? `<p class="top">${o.top}</p>` : ''}
    <div class="pick"><button type="button" data-pick="${o.k}">Pick ${o.k}</button><span aria-live="polite"></span></div>
  </article>`).join('');
  const state = { k: TOP, icon: 'peek', theme: 'light', w: 402, m: 'full' };
  const src = () => `screen.html?v=${state.k.toLowerCase()}&icon=${state.icon}&theme=${state.theme}&motion=${state.m}`;
  const size = () => { phone.width = state.w; phone.height = HEIGHTS[state.w]; phone.style.width = state.w + 'px'; phone.style.height = HEIGHTS[state.w] + 'px'; };
  const reload = () => { size(); phone.src = src(); };
  const ui = () => {
    tabs.querySelectorAll('button').forEach((b) => b.setAttribute('aria-selected', String(b.dataset.k === state.k)));
    list.querySelectorAll('.v').forEach((v) => v.classList.toggle('is-active', v.dataset.v === state.k));
    iconsEl.querySelectorAll('button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.i === state.icon)));
    document.querySelectorAll('[data-t]').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.t === state.theme)));
    document.querySelectorAll('[data-w]').forEach((b) => b.setAttribute('aria-pressed', String(Number(b.dataset.w) === state.w)));
    document.querySelectorAll('[data-m]').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.m === state.m)));
  };
  const replay = () => { try { phone.contentWindow.EI.play({ v: state.k.toLowerCase(), icon: state.icon, reduced: state.m === 'reduced' }); } catch (e) { phone.src = src(); } };
  document.querySelector('[data-replay]').addEventListener('click', replay);
  const show = (k) => { if (k !== state.k) { state.k = k; ui(); replay(); } };
  tabs.addEventListener('click', (e) => { const b = e.target.closest('[data-k]'); if (b) show(b.dataset.k); });
  iconsEl.addEventListener('click', (e) => { const b = e.target.closest('[data-i]'); if (b && b.dataset.i !== state.icon) { state.icon = b.dataset.i; ui(); replay(); } });
  document.querySelector('.ctrls').addEventListener('click', (e) => {
    const b = e.target.closest('button'); if (!b) return;
    if (b.dataset.t && b.dataset.t !== state.theme) { state.theme = b.dataset.t; ui(); reload(); }
    else if (b.dataset.w && Number(b.dataset.w) !== state.w) { state.w = Number(b.dataset.w); ui(); reload(); }
    else if (b.dataset.m && b.dataset.m !== state.m) { state.m = b.dataset.m; ui(); replay(); }
  });
  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-pick]');
    if (!btn) { const v = e.target.closest('.v'); if (v) show(v.dataset.v); return; }
    const o = OPTIONS.find((x) => x.k === btn.dataset.pick);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', id: 'earned-icon', note: `earned-icon: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Earned icon' }) });
      if (!r.ok) throw new Error(String(r.status));
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });
  ui(); reload();
})();

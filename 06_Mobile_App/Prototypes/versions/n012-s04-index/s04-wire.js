/* n012 bench only: the bits of Prototypes/wire.js SETUP.S04 the live S04 needs outside the prototype (typing narrows, a tap picks in place).
   Back, Skip and Continue do nothing here (no shell to go to). Not part of the index: the PM's prototype already has this wiring. */
(() => {
  'use strict';
  const V = window.S04, d = document;
  if (!V || window.N12WIRED) return;
  window.N12WIRED = true;
  const inp = d.querySelector('.s04-stick input'), field = d.querySelector('.s04-stick .px-search');
  const st = { q: V.q, picked: V.picked, offline: V.offline };
  const focus = () => field?.classList.toggle('is-focus', d.activeElement === inp);
  inp.addEventListener('input', () => { st.q = inp.value; V.update(st, { flip: true }); });
  inp.addEventListener('focus', focus); inp.addEventListener('blur', focus);
  inp.addEventListener('keydown', (ev) => { if (ev.key === 'Enter') inp.blur(); if (ev.key === 'Escape' && inp.value) { inp.value = ''; st.q = ''; V.update(st, { flip: true }); } });
  d.querySelector('.s04-stick .px-search__clear')?.addEventListener('click', () => { inp.value = ''; st.q = ''; inp.focus(); V.update(st, { flip: true }); });
  d.addEventListener('click', (ev) => {
    if (ev.target.closest('.s1-backrow button, .s1-foot button')) { ev.preventDefault(); ev.stopImmediatePropagation(); return; }
    const r = ev.target.closest('#s04-list [data-id], #s04-list [data-custom]');
    if (!r) return;
    const item = r.dataset.id ? { id: r.dataset.id } : { custom: r.dataset.custom };
    if (V.same(st.picked, item)) return;
    if (d.activeElement === inp) inp.blur();
    st.picked = item; V.rise(st, r);
  }, true);
  window.N12SetQuery = (q) => { inp.value = q; st.q = q; V.update(st, { flip: false }); };
})();

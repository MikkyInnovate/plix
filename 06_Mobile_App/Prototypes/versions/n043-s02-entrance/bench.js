/* n043 bench: plays one of the three entrances on the real S02 page, starting from the splash's white end frame, the way the prototype does it:
   the page fades in over the bare ground (proto.js fadeIn, tab-switch token) while REVEAL.S02 runs on it. A tap on a card works during the run. */
(function () {
  const VERSIONS = {
    A: { name: 'Stickers land', d: 'The grey cards are already there. The stickers settle into them, top to bottom.', mine: 'My pick: the page is readable and tappable from its first frame, and only the stickers move, so it feels like one small moment and not a loading effect.' },
    B: { name: 'Bloom', d: 'The cards open out softly from the middle of the grid, in a wave.' },
    C: { name: 'Folders', d: 'The top row stays still and the rest fan out from under it, like opening a stack of folders.' },
  };
  const TOP = 'A';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n043-s02-entrance/index.html';
  const $ = (s) => document.querySelector(s);
  const f = $('#page');
  let cur = TOP, rate = 1, runId = 0, ready = false;
  const st = { picks: [], query: '' };
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const raf2 = (w) => new Promise((r) => w.requestAnimationFrame(() => w.requestAnimationFrame(r)));
  const reduced = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const css = getComputedStyle(document.documentElement);
  const tok = (n) => css.getPropertyValue(`--plix-${n}`).trim();

  const seg = (id, items, get, set) => {
    const el = $(id);
    const draw = () => el.querySelectorAll('.px-seg__opt').forEach((b) => b.setAttribute('aria-checked', b.dataset.v === String(get())));
    el.innerHTML = items.map(([v, l]) => `<button type="button" role="radio" class="px-seg__opt px-focusable" data-v="${v}" aria-checked="false">${l}</button>`).join('');
    el.addEventListener('click', (e) => { const b = e.target.closest('.px-seg__opt'); if (!b) return; set(b.dataset.v); draw(); });
    draw();
    return draw;
  };
  const drawVs = seg('#vs', Object.keys(VERSIONS).map((k) => [k, `${k} · ${VERSIONS[k].name}`]), () => cur, (v) => { cur = v; play(); });
  seg('#speed', [['1', '1×'], ['0.25', '0.25×']], () => String(rate), (v) => { rate = Number(v); play(); });
  $('#replay').addEventListener('click', () => play());

  $('#vers').innerHTML = Object.entries(VERSIONS).map(([k, v]) => `<li class="n43-ver"><h2>${k} · ${v.name}</h2><p>${v.d}</p>${v.mine ? `<p class="n43-mine">${v.mine}</p>` : ''}` +
    `<div class="n43-ver__act"><button type="button" class="px-btn px-btn--tonal px-focusable" data-send="${k}">Pick ${k}</button><span class="n43-ver__status" role="status"></span></div></li>`).join('');
  $('#vers').addEventListener('click', async (e) => {
    const btn = e.target.closest('[data-send]'); if (!btn) return;
    const k = btn.dataset.send, status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `s02-entrance: ${k} · ${VERSIONS[k].name}`, screen: SCREEN, text: 'S02 entrance' }) });
      if (!r.ok) throw new Error(r.status);
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) { status.textContent = 'That did not send. Try again.'; btn.disabled = false; }
  });

  const fit = () => {
    const box = $('#fit'), s = Math.min(1, (window.innerWidth - 24) / 434);
    box.style.width = `${434 * s}px`; box.style.height = `${906 * s}px`; $('#phone').style.transform = s < 1 ? `scale(${s})` : '';
  };
  addEventListener('resize', fit); fit();

  // reset to the state the page has on arrival, cancel everything still running, then start from white
  async function play() {
    if (!ready) return;
    const id = ++runId, d = f.contentDocument, w = f.contentWindow;
    f.getAnimations().forEach((a) => a.cancel());
    d.getAnimations().forEach((a) => a.cancel());
    f.style.opacity = '0';
    st.picks = []; st.query = '';
    const inp = d.querySelector('.s02-search input'); if (inp) inp.value = '';
    w.S02.update(st);
    const sc = d.querySelector('[data-fold]'); if (sc) { sc.scrollTop = 0; sc.dispatchEvent(new w.Event('scroll')); }
    await wait(reduced() ? 80 : 260); // the white end frame of the splash, held for a moment so the start reads
    if (id !== runId) return;
    await raf2(w);
    if (id !== runId) return;
    const dur = reduced() ? parseFloat(tok('motion-reduced-duration')) : parseFloat(tok('motion-tab-switch-duration'));
    const fadeIn = f.animate([{ opacity: 0 }, { opacity: 1 }], { duration: dur, easing: tok('motion-tab-switch-easing'), fill: 'forwards' });
    window.N043_REVEAL[cur]({ p: {} }, d, w);
    [fadeIn, ...d.getAnimations()].forEach((a) => { a.playbackRate = rate; });
    fadeIn.finished.then(() => { if (id === runId) { f.style.opacity = '1'; fadeIn.cancel(); } }).catch(() => {});
  }

  // the page is real, so its own script draws it; the prototype's classes and safe-area padding make it sit in the phone as it does in the app
  async function boot() {
    const d = f.contentDocument, w = f.contentWindow;
    for (let i = 0; i < 200 && !(w.S02 && d.querySelector('.s02-grid > li')); i++) await wait(25);
    const html = d.documentElement; html.classList.add('proto', 'proto-dev');
    const link = d.createElement('link'); link.rel = 'stylesheet'; link.href = new URL('../../frame.css', location.href).href; d.head.appendChild(link);
    await new Promise((r) => { link.onload = link.onerror = r; });
    const style = d.createElement('style'); style.textContent = 'html.proto-dev body{box-sizing:border-box;padding-top:calc(59px - var(--plix-space-8));padding-bottom:calc(34px - var(--plix-space-6))}'; d.head.appendChild(style);
    await Promise.race([Promise.all([d.fonts.ready, ...[...d.querySelectorAll('.s02-tile__art')].map((i) => i.decode().catch(() => {}))]), wait(1500)]);
    // taps work on the bench too: the same picks and redraw as SETUP.S02 (Skip and Continue stay here)
    d.addEventListener('click', (ev) => {
      if (ev.target.closest('.s1-foot button')) { ev.preventDefault(); ev.stopPropagation(); return; }
      const t = ev.target.closest('[data-pick]'); if (!t) return;
      const s = t.dataset.pick;
      if (st.picks.includes(s)) st.picks = st.picks.filter((p) => p !== s);
      else if (st.picks.length < w.S02.MAX) st.picks = [...st.picks, s];
      w.S02.update(st);
    }, true);
    d.querySelector('.s02-search input')?.addEventListener('input', (ev) => { st.query = ev.target.value; w.S02.update(st); });
    $('#reduced').hidden = !reduced();
    ready = true;
    play();
  }
  if (f.contentDocument?.readyState === 'complete' && f.contentWindow.S02) boot(); else f.addEventListener('load', boot, { once: true });
  void drawVs;
})();

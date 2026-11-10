/* S08 level dial. Idea inspired by Pinterest pin 112097478221225231, sent by Mikky (creator not confirmed): a curved list with one value in the middle of the arc and a handle that spins it.
   Rebuilt from that one description, in the Plix tile language. A pale band on the right edge, the values just inside it, a round near-black handle riding the band.
   Dragging spins the list 1:1 with the thumb; on release it carries its momentum and springs onto the nearest value. Every part can be grabbed mid-spin. Pointer events; the spring numbers are the DS tokens.
   Remove animations: nothing spins, the value changes with the 150 ms cross-fade. Writes transform and opacity only, from one rAF loop that sleeps when settled.
   window.S08Dial(host, { labels, valueText, onPick, onTick }) → { seat, setLabels, relayout } */
window.S08Dial = function (host, opts) {
  const css = getComputedStyle(document.documentElement);
  const num = (n) => parseFloat(css.getPropertyValue(`--plix-${n}`));
  const spring = (name) => { const r = num(`spring-${name}-response`) / 1000; return { w: (2 * Math.PI) / r, z: num(`spring-${name}-damping`) }; };
  const SNAP = 'nav-lens-trail', HOME = 'nav-lens-lead';
  const reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const clamp = (x, a, b) => Math.min(b, Math.max(a, x));
  const vals = [...host.querySelectorAll('.s08-val')], N = vals.length, wrap = host.querySelector('.s08-vals');
  const handle = host.querySelector('.s08-handle'), arcPath = host.querySelector('.s08-band path');
  const P = { x: 2, v: 0, g: 2, c: spring(SNAP) }; // the list: x is the value index sitting at the middle of the arc
  const H = { x: 0, v: 0, g: 0, c: spring(HOME) }; // the handle's angle along the band; 0 is home, level with the current value
  const G = { R: 1, cx: 0, cy: 0, step: 0.3, r: 1, half: 1 };
  let curI = 2, shownI = -1, touched = false, drag = null, raf = 0, last = 0;

  function layout() {
    const box = host.getBoundingClientRect(); if (!box.width || !box.height) return;
    const band = num('space-13'), apexX = box.width - num('inset-screen') - band / 2, h = box.height / 2 - band / 2;
    const bow = Math.min(box.width * 0.38, num('space-14') * 2); // how far the band curves in at its ends
    const R = (h * h + bow * bow) / (2 * bow);
    Object.assign(G, { R, cx: apexX - R, cy: box.height / 2, r: R - band / 2 - num('space-5'), half: Math.asin(clamp(h / R, 0, 1)), step: Math.min(num('space-14') * 1.1, box.height / 5.4) / R });
    const at = (a) => `${(G.cx + R * Math.cos(a)).toFixed(2)} ${(G.cy + R * Math.sin(a)).toFixed(2)}`;
    arcPath.setAttribute('d', `M ${at(-G.half)} A ${R.toFixed(2)} ${R.toFixed(2)} 0 0 1 ${at(G.half)}`);
    render();
  }
  function render() {
    vals.forEach((el, i) => {
      const d = i - P.x, a = d * G.step, ad = Math.abs(d);
      const x = G.cx + G.r * Math.cos(a), y = G.cy + G.r * Math.sin(a);
      const s = 0.52 + 0.48 * Math.exp(-1.6 * d * d), o = clamp(1 - 0.27 * ad, 0, 1);
      el.style.transform = `translate3d(${x.toFixed(2)}px, ${y.toFixed(2)}px, 0) translate(-100%, -50%) scale(${s.toFixed(4)})`;
      el.style.opacity = o.toFixed(3);
      el.style.pointerEvents = o < 0.2 ? 'none' : 'auto';
    });
    const hr = handle.offsetWidth / 2, hx = G.cx + G.R * Math.cos(H.x), hy = G.cy + G.R * Math.sin(H.x);
    handle.style.transform = `translate3d(${(hx - hr).toFixed(2)}px, ${(hy - hr).toFixed(2)}px, 0)`;
    const r = clamp(Math.round(P.x), 0, N - 1);
    if (r !== shownI) {
      if (shownI !== -1 && (drag || Math.abs(P.v) > 0.01)) opts.onTick && opts.onTick();
      shownI = r;
      vals.forEach((el, i) => el.classList.toggle('is-cur', i === r));
    }
  }
  const settled = (s) => Math.abs(s.x - s.g) < 0.001 && Math.abs(s.v) < 0.02;
  function frame(t) {
    let dt = Math.min((t - last) / 1000, 1 / 20); last = t;
    const stepS = (s, h) => { s.v += (-s.c.w * s.c.w * (s.x - s.g) - 2 * s.c.z * s.c.w * s.v) * h; s.x += s.v * h; };
    while (dt > 0) { const h = Math.min(dt, 1 / 240); dt -= h; if (!drag) stepS(P, h); if (!(drag && drag.onHandle)) stepS(H, h); }
    if (!drag && settled(P)) { P.x = P.g; P.v = 0; }
    if (!(drag && drag.onHandle) && settled(H)) { H.x = H.g; H.v = 0; }
    render();
    raf = drag || !settled(P) || !settled(H) ? requestAnimationFrame(frame) : 0;
  }
  const run = () => { if (!raf) { last = performance.now(); raf = requestAnimationFrame(frame); } };
  function setI(i) {
    if (i !== curI) curI = i;
    handle.setAttribute('aria-valuenow', String(curI));
    handle.setAttribute('aria-valuetext', opts.valueText(curI));
    if (touched && opts.onPick) opts.onPick(curI);
  }
  function touch() { if (touched) return; touched = true; host.classList.add('is-touched'); if (opts.onPick) opts.onPick(curI); }
  const fade = () => { wrap.animate([{ opacity: 0.25 }, { opacity: 1 }], { duration: num('motion-reduced-duration'), easing: 'linear' }); };
  function spinTo(i, v) {
    i = clamp(i, 0, N - 1);
    if (reduced()) { const changed = i !== Math.round(P.x); P.x = P.g = i; P.v = 0; H.x = H.g = 0; H.v = 0; if (changed) { fade(); opts.onTick && opts.onTick(); } render(); setI(i); return; }
    P.g = i; P.c = spring(SNAP); if (v !== undefined) P.v = v;
    setI(i); run();
  }
  const rubber = (x) => (x < 0 ? x * 0.35 : x > N - 1 ? N - 1 + (x - (N - 1)) * 0.35 : x);
  // the thumb's height picks the spot on the arc: 1:1 down the arc, even for a thumb moving straight up and down
  const rimAngle = (ev) => { const b = host.getBoundingClientRect(); return Math.asin(clamp((ev.clientY - (b.top + G.cy)) / G.R, -1, 1)); };

  host.addEventListener('pointerdown', (ev) => {
    if (drag || ev.button) return;
    const spinning = !settled(P) || !settled(H);
    drag = { id: ev.pointerId, x0: ev.clientX, y0: ev.clientY, pos0: P.x, hOff: 0, moved: false, spinning, onHandle: !!ev.target.closest('.s08-handle'), val: ev.target.closest('.s08-val'), t0: performance.now(), samples: [] };
    try { host.setPointerCapture(ev.pointerId); } catch (e) { /* fine */ }
    P.v = 0; // a grab mid-spin holds the list where it is
    if (drag.onHandle) H.v = 0;
    host.classList.add('is-grabbed');
    run();
  });
  host.addEventListener('pointermove', (ev) => {
    if (!drag || ev.pointerId !== drag.id) return;
    if (!drag.moved) {
      if (Math.hypot(ev.clientX - drag.x0, ev.clientY - drag.y0) < 6) return;
      drag.moved = true; touch();
      drag.y1 = ev.clientY; drag.pos0 = P.x; drag.hOff = H.x - rimAngle(ev); // the list starts from here, so it never jumps
    }
    const raw = drag.pos0 - (ev.clientY - drag.y1) / (G.step * G.R); // the list moves as far as the thumb does
    if (reduced()) { // no spin: the value just steps, with the cross-fade
      const r = clamp(Math.round(raw), 0, N - 1);
      if (r !== Math.round(P.x)) { P.x = P.g = r; fade(); opts.onTick && opts.onTick(); setI(r); render(); }
      return;
    }
    P.x = rubber(raw); P.g = P.x;
    if (drag.onHandle) { H.x = clamp(rimAngle(ev) + drag.hOff, -G.half, G.half); H.g = H.x; }
    const now = performance.now();
    drag.samples.push([now, raw]); while (drag.samples.length > 2 && now - drag.samples[0][0] > 100) drag.samples.shift();
    const r = clamp(Math.round(P.x), 0, N - 1); if (r !== curI) setI(r);
    run();
  });
  function up(ev) {
    if (!drag || ev.pointerId !== drag.id) return;
    const g = drag; drag = null;
    host.classList.remove('is-grabbed');
    try { host.releasePointerCapture(ev.pointerId); } catch (e) { /* fine */ }
    H.g = 0; H.c = spring(HOME);
    if (ev.type === 'pointerup' && !g.moved && !g.spinning && !reduced()) { // a tap: on a value spins to it; on the current value or the handle, it says "this one"
      touch();
      if (g.val) spinTo(Number(g.val.dataset.i));
      else run();
      return;
    }
    if (ev.type === 'pointerup' && !g.moved && reduced()) { touch(); if (g.val) spinTo(Number(g.val.dataset.i)); return; }
    if (reduced()) return;
    touch();
    const s = g.samples, a = s[0], b = s[s.length - 1];
    let v = a && b && b[0] > a[0] ? ((b[1] - a[1]) / (b[0] - a[0])) * 1000 : 0;
    v = clamp(v, -24, 24);
    spinTo(Math.round(clamp(P.x + v * 0.16, 0, N - 1)), v);
  }
  host.addEventListener('pointerup', up);
  host.addEventListener('pointercancel', up);

  handle.addEventListener('keydown', (ev) => {
    const go = { ArrowUp: 1, ArrowRight: 1, ArrowDown: -1, ArrowLeft: -1 }[ev.key]; // up spins the list up, so the next value arrives: the same as dragging up
    if (go !== undefined) { ev.preventDefault(); touch(); spinTo(P.g + go); return; }
    if (ev.key === 'Home') { ev.preventDefault(); touch(); spinTo(0); return; }
    if (ev.key === 'End') { ev.preventDefault(); touch(); spinTo(N - 1); return; }
    if (ev.key === 'Enter' || ev.key === ' ') { ev.preventDefault(); touch(); }
  });

  // puts a value in the middle with no motion: the first draw, or a saved answer coming back
  function seat(i, isTouched) {
    P.x = P.g = i; P.v = 0; H.x = H.g = 0; H.v = 0; curI = i; shownI = i; touched = !!isTouched;
    host.classList.toggle('is-touched', touched);
    vals.forEach((el, n) => el.classList.toggle('is-cur', n === i));
    handle.setAttribute('aria-valuemin', '0'); handle.setAttribute('aria-valuemax', String(N - 1));
    handle.setAttribute('aria-valuenow', String(i)); handle.setAttribute('aria-valuetext', opts.valueText(i));
    render();
  }
  // Level / Part: the same position under new names. The numbers cross-fade while the dial gives one small turn and settles back.
  function setLabels(labels, animate) {
    const write = () => { vals.forEach((el, i) => { el.textContent = labels[i]; }); handle.setAttribute('aria-valuetext', opts.valueText(curI)); };
    if (!animate) { write(); return; }
    if (reduced()) { write(); fade(); return; }
    const out = wrap.animate([{ opacity: 1 }, { opacity: 0 }], { duration: num('duration-fast'), easing: 'linear', fill: 'forwards' });
    out.onfinish = () => {
      write();
      out.cancel();
      wrap.animate([{ opacity: 0 }, { opacity: 1 }], { duration: num('motion-state-change-duration'), easing: 'linear' });
      P.v += P.x < N - 1 ? 2.4 : -2.4; P.c = spring(SNAP); run();
    };
  }
  new ResizeObserver(layout).observe(host);
  layout();
  return { seat, setLabels, relayout: layout, get touched() { return touched; } };
};

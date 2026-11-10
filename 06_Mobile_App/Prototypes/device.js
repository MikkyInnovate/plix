/* plix-fresh-start: device.html?fresh=1 wipes the prototype's saved state, so the app starts at the splash (first run). */
if (new URLSearchParams(location.search).has('fresh')) { try { localStorage.removeItem('plix-proto-v1'); sessionStorage.removeItem('plix-bench-route'); } catch (e) { /* no storage: it starts fresh anyway */ } history.replaceState(null, '', location.pathname); }
/* Plix · iPhone test bench (device.html). Not part of Plix.
   - Draws the prototype (index.html) in an iPhone 18 Pro / Pro Max frame, scaled to fit the window (never up), or at 1:1.
   - Point mode (P, Esc leaves): hover highlights the element under the cursor inside the app, recursing through the prototype's
     same-origin frames; a click opens a note → POST /api/feedback { mode, note, screen, selector, text, rect, state }.
   - Pins mark each note on its screen; the Notes panel polls every 3 s. "done" → shows the reply and reloads the app on the same
     route; "versions-ready" → "Open the 3 versions".
   - ≤ 500 px wide (a real phone): no frame, the prototype full screen, a floating Point button and bottom sheets. */
(function () {
  'use strict';
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const I = window.PlixIcons || {};
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const store = { get(k, d) { try { const v = localStorage.getItem('plix-bench-' + k); return v === null ? d : JSON.parse(v); } catch (e) { return d; } },
    set(k, v) { try { localStorage.setItem('plix-bench-' + k, JSON.stringify(v)); } catch (e) { /* not kept */ } } };
  $$('[data-ic]').forEach((el) => { el.innerHTML = I[el.dataset.ic] || ''; el.setAttribute('aria-hidden', 'true'); });

  // Apple's published screen sizes (pt at 3x). Display radius is our approximation.
  const DEVICES = { pro: { name: 'iPhone 18 Pro', param: 'iphone18pro', w: 402, h: 874, r: 62 }, promax: { name: 'iPhone 18 Pro Max', param: 'iphone18promax', w: 440, h: 956, r: 66 } };
  const PHONE = matchMedia('(max-width: 500px)');
  const app = $('[data-app]'), devEl = $('[data-dev]'), glass = $('[data-glass]'), layer = $('[data-layer]'), hl = $('[data-hl]'), hlTag = $('[data-hl-tag]'),
    pinsEl = $('[data-pins]'), catcher = $('[data-catch]'), cap = $('[data-cap]'), pop = $('[data-pop]'), popNote = $('[data-pop-note]'), popWhat = $('[data-pop-what]'),
    notesEl = $('[data-notes]'), list = $('[data-notes-list]'), fab = $('[data-fab]'), toasts = $('[data-toasts]'), sheetScrim = $('[data-sheet-scrim]'), notesScrim = $('[data-notes-scrim]');
  let device = store.get('device', 'pro'); if (!DEVICES[device]) device = 'pro';
  let actual = store.get('actual', false);
  let scale = 1;

  // ---------- the app frame ----------
  const BASE = new URL('index.html', location.href);
  function appSrc() { const u = new URL(BASE); if (!PHONE.matches) u.searchParams.set('device', DEVICES[device].param); return u.href; }
  const appWin = () => { try { return app.contentWindow; } catch (e) { return null; } };
  const api = () => { try { return app.contentWindow.PlixProto && app.contentWindow.PlixProto.api; } catch (e) { return null; } };
  // the screen pages hand their navigations to window.top.PlixProto (_shared/app.js, slice-2/s2.js); here top is the bench, so pass it through
  Object.defineProperty(window, 'PlixProto', { configurable: true, get() { try { return app.contentWindow.PlixProto; } catch (e) { return undefined; } } });
  let loading = null;
  function loadApp(restore) {
    loading = new Promise((res) => app.addEventListener('load', async () => {
      try { if (restore) await restoreRoute(restore); } catch (e) { console.warn('bench: route not restored', e); }
      hookKeys(appWin()); themeSync(); res();
    }, { once: true }));
    app.src = appSrc();
    return loading;
  }

  // the prototype's route: each tab's stack and any full-screen task (sheets are transient and close)
  function snapshot() {
    const A = api(); if (!A) return null;
    const pick = (e) => (e.id === 'T1' ? ['S12f', {}] : [e.id, Object.fromEntries(Object.entries(e.p || {}).filter(([k]) => k !== 'added'))]);
    return { tab: A.tab, tabs: Object.fromEntries(Object.entries(A.tabs).map(([k, st]) => [k, st.map(pick)])),
      layers: A.layers.filter((L) => L.kind === 'stack').map((L) => ({ modal: !!L.modal, pages: L.pages.map(pick) })) };
  }
  async function restoreRoute(snap) {
    let A = null;
    for (let i = 0; i < 300; i++) { A = api(); const c = A && A.current(); if (c && c.revealed) break; await wait(30); } // boot has painted
    if (!A) return;
    const old = new Set([...Object.values(A.tabs).flat(), ...A.layers.flatMap((L) => L.pages)]);
    const keep = new Set();
    // a page boot already made at the same URL is kept (no second load); the tab on screen and any task load now (a preloaded page is
    // taken), the other tabs lazily in idle time (PERF.md)
    const make = (lazy) => ([id, p]) => {
      const u = A.url(id, p), had = [...old].find((x) => x.url === u && !keep.has(x));
      if (had) { keep.add(had); return had; }
      return lazy && A.idleLoad ? A.create(id, p, 'page', true) : A.take(id, p, 'page');
    };
    Object.keys(A.tabs).forEach((k) => { if (snap.tabs[k] && snap.tabs[k].length) A.tabs[k] = snap.tabs[k].map(make(k !== snap.tab)); });
    A.layers.splice(0);
    snap.layers.forEach((L) => A.layers.push({ kind: 'stack', modal: L.modal, pages: L.pages.map(make(false)) }));
    await Promise.all([...(A.tabs[snap.tab] || []), ...A.layers.flatMap((L) => L.pages)].map((e) => e.ready));
    await A.switchTab(snap.tab);
    A.paint();
    old.forEach((e) => { if (!keep.has(e)) A.destroy(e); });
    A.paint(); A.sync(); A.idleLoad && A.idleLoad();
  }
  async function reloadApp(msg) {
    closePop(); setPoint(false);
    const snap = snapshot();
    try { sessionStorage.setItem('plix-bench-route', JSON.stringify(snap)); } catch (e) { /* in memory only */ }
    await loadApp(snap);
    if (msg) toast(msg);
  }

  // ---------- sizing ----------
  function layout() {
    const D = DEVICES[device];
    devEl.style.setProperty('--w', D.w + 'px'); devEl.style.setProperty('--h', D.h + 'px'); devEl.style.setProperty('--r', D.r + 'px');
    if (PHONE.matches) { scale = 1; devEl.style.setProperty('--s', 1); return; }
    const edge = 18, notesW = document.body.classList.contains('is-notes') && innerWidth > 1100 ? 360 : 0;
    const fitH = (innerHeight - 56 - 28) / (D.h + edge), fitW = (innerWidth - notesW - 56 - 52 - 40) / (D.w + edge);
    scale = actual ? 1 : Math.max(0.3, Math.min(1, fitH, fitW));
    devEl.style.setProperty('--s', scale.toFixed(4));
    document.body.classList.toggle('is-actual', actual && fitH < 1);
    $$('.rail__seg [data-device]').forEach((b) => b.setAttribute('aria-checked', b.dataset.device === device));
    const sb = $('[data-act="scale"]'); sb.textContent = actual ? '1:1' : 'Fit'; sb.setAttribute('aria-label', actual ? 'Actual size (1:1). Switch to fit the window' : 'Fit to window. Switch to actual size');
    caption();
  }
  function caption() {
    if (point) { cap.innerHTML = 'Click anything that looks off · <b>Esc</b> to stop'; return; }
    const D = DEVICES[device];
    cap.innerHTML = `<b>${D.name}</b> · ${D.w} × ${D.h} pt · ${Math.round(scale * 100)}%`;
  }
  addEventListener('resize', () => { layout(); place(); });
  PHONE.addEventListener('change', () => { layout(); setPoint(false); closePop(); fab.hidden = !PHONE.matches; reloadApp(); });

  // ---------- frames: hit testing and geometry ----------
  // walk from the bench's point (in glass/phone px) down through every same-origin frame to the deepest element
  function deepHit(x, y) {
    let win = appWin(), doc, el = null;
    for (let i = 0; i < 8; i++) {
      try { doc = win.document; } catch (e) { return el; }
      const hit = doc.elementFromPoint(x, y);
      if (!hit) return el;
      if (hit.tagName === 'IFRAME') {
        const r = hit.getBoundingClientRect(), s = r.width / (hit.clientWidth || r.width || 1);
        let cw; try { cw = hit.contentWindow; cw.document; } catch (e) { return hit; }
        x = (x - r.left - hit.clientLeft * s) / s; y = (y - r.top - hit.clientTop * s) / s; win = cw; el = hit; continue;
      }
      return refine(hit);
    }
    return el;
  }
  // svg internals → the svg; inline bits inside a control → the control
  function refine(el) {
    const svg = el.closest && el.closest('svg'); if (svg) el = svg;
    if (/^(SPAN|I|B|EM|STRONG|SMALL|svg)$/i.test(el.tagName || '')) { const c = el.parentElement && el.parentElement.closest('button, a, [role="button"], [role="tab"], label'); if (c) return c; }
    return el;
  }
  // an element's box in the app frame's coordinates (unscaled phone px), through any nested frames; null if a frame is gone
  function boxInApp(el) {
    try {
      let r = el.getBoundingClientRect(), x = r.left, y = r.top, w = r.width, h = r.height, win = el.ownerDocument.defaultView;
      const top = appWin();
      while (win && win !== top) {
        const fe = win.frameElement; if (!fe) return null;
        const fr = fe.getBoundingClientRect(), s = fr.width / (fe.clientWidth || fr.width || 1);
        x = fr.left + fe.clientLeft * s + x * s; y = fr.top + fe.clientTop * s + y * s; w *= s; h *= s;
        win = fe.ownerDocument.defaultView;
      }
      return win === top ? { x, y, w, h } : null;
    } catch (e) { return null; }
  }
  // the bench's window coordinates of a phone-px point
  function toPage(b) { const g = app.getBoundingClientRect(); return { x: g.left + b.x * scale, y: g.top + b.y * scale, w: b.w * scale, h: b.h * scale }; }
  // every visible same-origin document inside the app (the prototype's pages and anything they nest)
  function visibleDocs() {
    const out = [];
    const walk = (doc, depth) => {
      if (depth > 6) return;
      doc.querySelectorAll('iframe').forEach((f) => {
        let d; try { d = f.contentDocument; } catch (e) { return; }
        if (!d || !d.documentElement) return;
        const vis = f.checkVisibility ? f.checkVisibility({ visibilityProperty: true, opacityProperty: true }) : f.offsetParent !== null;
        if (!vis) return;
        out.push(d); walk(d, depth + 1);
      });
    };
    try { walk(appWin().document, 0); } catch (e) { /* app still loading */ }
    return out;
  }
  // the innermost screen page that holds an element: its path + query
  const screenOf = (el) => { const l = el.ownerDocument.defaultView.location; return l.pathname + l.search; };
  const shortScreen = (s) => { try { const p = decodeURIComponent(s.split('?')[0]).split('/'); return p[p.length - 2] || p[p.length - 1]; } catch (e) { return s; } };

  // a stable, unique CSS path
  const STATE_CLASS = /^(is-|has-|proto|px-sl$|px-focusable$|js-)/;
  function selectorFor(el) {
    const doc = el.ownerDocument, esc = (s) => CSS.escape(s);
    const uniq = (sel) => { try { const m = doc.querySelectorAll(sel); return m.length === 1 && m[0] === el; } catch (e) { return false; } };
    const part = (n) => {
      if (n.id && !/^\d|[:.]/.test(n.id) && doc.querySelectorAll('#' + esc(n.id)).length === 1) return { s: '#' + esc(n.id), anchor: true };
      let s = n.tagName.toLowerCase();
      const attrs = ['data-nav', 'data-id', 'data-act', 'data-tab', 'role', 'aria-label', 'name'].map((a) => n.getAttribute(a) && a !== 'aria-label' ? `[${a}="${esc(n.getAttribute(a))}"]` : '').join('');
      const cls = [...n.classList].filter((c) => !STATE_CLASS.test(c)).slice(0, 2).map((c) => '.' + esc(c)).join('');
      s += cls + attrs;
      const p = n.parentElement;
      if (p) { const same = [...p.children].filter((c) => c.tagName === n.tagName); if (same.length > 1) s += `:nth-of-type(${same.indexOf(n) + 1})`; }
      return { s, anchor: false };
    };
    const parts = [];
    for (let n = el; n && n.nodeType === 1 && n !== doc.documentElement; n = n.parentElement) {
      const p = part(n); parts.unshift(p.s);
      if (p.anchor) break;
      if (n === doc.body) break;
    }
    // shorten from the left while it stays unique
    for (let i = parts.length - 1; i >= 0; i--) { const s = parts.slice(i).join(' > '); if (uniq(s)) return s; }
    return parts.join(' > ');
  }
  const textOf = (el) => (el.innerText || el.getAttribute('aria-label') || el.getAttribute('alt') || el.getAttribute('title') || el.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 300);
  function describe(el) {
    const t = textOf(el), tag = el.tagName.toLowerCase(), cls = [...el.classList].filter((c) => !STATE_CLASS.test(c))[0];
    return { tag: tag + (cls ? '.' + cls : ''), text: t.length > 40 ? t.slice(0, 39) + '…' : t };
  }
  function protoState() {
    let S = {}; try { S = JSON.parse(appWin().localStorage.getItem('plix-proto-v1') || '{}') || {}; } catch (e) { /* none saved */ }
    return { theme: S.theme || 'light', account: S.signedIn ? 'member' : 'guest', network: S.online === false ? 'offline' : 'online',
      persona: S.persona === 'member' ? 'a week later' : 'first run', device: PHONE.matches ? 'real phone' : DEVICES[device].param };
  }

  // ---------- point mode ----------
  let point = false, hover = null, picked = null;
  function setPoint(on) {
    point = !!on;
    document.body.classList.toggle('is-pointing', point);
    catcher.hidden = !point;
    $$('[data-act="point"]').forEach((b) => b.setAttribute('aria-pressed', point));
    fab.classList.toggle('is-pointing', point);
    if (!point) { hover = null; if (!picked) hl.hidden = true; }
    caption();
  }
  function catcherPoint(ev) { const r = app.getBoundingClientRect(); return { x: (ev.clientX - r.left) / scale, y: (ev.clientY - r.top) / scale }; }
  catcher.addEventListener('pointermove', (ev) => {
    if (picked || ev.pointerType === 'touch') return;
    const p = catcherPoint(ev); hover = deepHit(p.x, p.y); drawHl();
  });
  catcher.addEventListener('pointerleave', () => { if (!picked) { hover = null; hl.hidden = true; } });
  catcher.addEventListener('click', (ev) => {
    ev.preventDefault();
    if (picked) { closePop(); return; } // a click outside the popover while one is open just closes it
    const p = catcherPoint(ev); const el = deepHit(p.x, p.y);
    if (!el || el.tagName === 'HTML') return;
    openPop(el);
  });
  // scroll the app under the catcher (the wheel would otherwise stop at the catcher)
  catcher.addEventListener('wheel', (ev) => {
    ev.preventDefault();
    const p = catcherPoint(ev); let el = deepHit(p.x, p.y);
    for (; el; el = el.parentElement) {
      const cs = el.ownerDocument.defaultView.getComputedStyle(el);
      if (/(auto|scroll)/.test(cs.overflowY) && el.scrollHeight > el.clientHeight + 1) { el.scrollTop += ev.deltaY; break; }
      if (/(auto|scroll)/.test(cs.overflowX) && el.scrollWidth > el.clientWidth + 1 && Math.abs(ev.deltaX) > Math.abs(ev.deltaY)) { el.scrollLeft += ev.deltaX; break; }
    }
    if (!picked) { hover = deepHit(p.x, p.y); drawHl(); }
  }, { passive: false });

  function drawHl() {
    wake();
    const el = picked || hover;
    const b = el && el.isConnected ? boxInApp(el) : null;
    if (!b) { hl.hidden = true; return; }
    hl.hidden = false;
    hl.classList.toggle('is-locked', !!picked);
    hl.style.transform = `translate(${b.x}px, ${b.y}px)`; hl.style.width = Math.max(4, b.w) + 'px'; hl.style.height = Math.max(4, b.h) + 'px';
    hl.classList.toggle('is-low', b.y < 28);
    const d = describe(el); hlTag.textContent = d.text ? `${d.tag} · ${d.text}` : d.tag;
  }

  // ---------- the note popover / sheet ----------
  // what was pointed at, captured at pick time: the page can move on (the splash advances by itself) before Send
  let pickedInfo = null;
  function snapshotOf(el) {
    let rect = null; try { const r = el.getBoundingClientRect(); rect = { x: Math.round(r.left), y: Math.round(r.top), w: Math.round(r.width), h: Math.round(r.height) }; } catch (e) { /* gone */ }
    return { screen: screenOf(el), selector: selectorFor(el), text: textOf(el), rect };
  }
  function openPop(el) {
    picked = el; hover = null; drawHl();
    try { pickedInfo = snapshotOf(el); } catch (e) { pickedInfo = null; }
    const d = describe(el);
    popWhat.innerHTML = '';
    const b = document.createElement('b'); b.textContent = d.text ? `“${d.text}”` : d.tag;
    popWhat.append(b, document.createTextNode(` · ${shortScreen(screenOf(el))}`));
    popWhat.title = `${d.tag} on ${screenOf(el)}`;
    const fresh = pop.hidden;
    pop.hidden = false;
    sheetScrim.hidden = !PHONE.matches;
    if (fresh) popNote.value = '';
    canSend();
    place();
    popNote.focus({ preventScroll: true });
  }
  function closePop() {
    if (pop.hidden && !picked) return;
    if (pop.contains(document.activeElement)) document.activeElement.blur();
    pop.hidden = true; sheetScrim.hidden = true; picked = null; hl.hidden = true; pop.style.removeProperty('--kb');
    if (PHONE.matches) setPoint(false);
    if (pendingReload) { pendingReload = false; setTimeout(() => reloadApp(), 0); }
  }
  // desktop: under the element (or over it), clamped to the window, scaling in from the element's side
  function place() {
    if (pop.hidden || PHONE.matches || !picked) return;
    const b = boxInApp(picked); if (!b) return;
    const r = toPage(b), W = 320, H = pop.offsetHeight || 190, M = 12;
    let x = Math.min(Math.max(M, r.x), innerWidth - W - M - (document.body.classList.contains('is-notes') && innerWidth > 1100 ? 360 : 0));
    let y = r.y + r.h + 10, below = true;
    if (y + H > innerHeight - M) { y = r.y - H - 10; below = false; }
    if (y < M) { y = Math.min(innerHeight - H - M, Math.max(M, r.y + 10)); }
    pop.style.left = Math.round(x) + 'px'; pop.style.top = Math.round(y) + 'px';
    pop.style.setProperty('--origin', `${Math.round(Math.min(Math.max(0, r.x - x + 12), W))}px ${below ? '0' : '100%'}`);
  }
  $('[data-act="parent"]').addEventListener('click', () => {
    if (!picked) return;
    let p = picked.parentElement;
    if (!p || p === picked.ownerDocument.documentElement) return;
    openPop(p);
  });
  sheetScrim.addEventListener('click', closePop);
  popNote.addEventListener('keydown', (ev) => {
    if (ev.key === 'Enter' && (ev.metaKey || ev.ctrlKey)) { ev.preventDefault(); send('fix'); }
    if (ev.key === 'Escape') { ev.preventDefault(); ev.stopPropagation(); closePop(); }
  });
  $$('[data-send]').forEach((b) => b.addEventListener('click', () => send(b.dataset.send)));
  const canSend = () => { const ok = !!popNote.value.trim(); $$('[data-send]').forEach((x) => { x.disabled = !ok; }); };
  popNote.addEventListener('input', canSend);
  // the phone keyboard: lift the sheet above it
  if (window.visualViewport) visualViewport.addEventListener('resize', () => {
    if (!PHONE.matches || pop.hidden) return;
    const kb = Math.max(0, innerHeight - visualViewport.height - visualViewport.offsetTop);
    pop.style.setProperty('--kb', kb + 'px');
  });

  async function send(mode) {
    const el = picked; if (!el && !pickedInfo) return;
    const note = popNote.value.trim();
    if (!note) { popNote.focus(); popNote.setAttribute('aria-invalid', 'true'); toast('Write what’s off first'); return; }
    popNote.removeAttribute('aria-invalid');
    let info = pickedInfo; try { if (el && el.isConnected && el.ownerDocument.defaultView) info = snapshotOf(el); } catch (e) { /* page moved on: keep what was captured at pick time */ }
    if (!info) { toast('That screen moved on. Point at it again', 'warnCircle'); return; }
    let state = {}; try { state = protoState(); } catch (e) { /* none */ }
    const body = { mode, note, ...info, state };
    $$('[data-send]').forEach((x) => { x.disabled = true; });
    try {
      const res = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
      if (!res.ok) throw new Error(res.status);
      const n = await res.json();
      notes.push(n); known.set(n.id, n.status);
      popNote.value = '';
      closePop();
      drawNotes(); drawPins();
      toast(mode === 'fix' ? `Note ${num(n.id)} sent to the fixer` : `Note ${num(n.id)} · 3 versions asked for`, 'checkCircle');
    } catch (e) {
      $$('[data-send]').forEach((x) => { x.disabled = false; });
      toast('Couldn’t send. Is the hub running?', 'warnCircle');
    }
  }

  // ---------- notes: poll, list, pins ----------
  let notes = [];
  const flash = new Set();
  const known = new Map();
  const num = (id) => String(parseInt(String(id).replace(/\D/g, ''), 10) || id);
  const STATUS = { new: ['Sent', 'clock'], fixing: ['Fixing', null], done: ['Fixed', 'checkCircle'], 'versions-ready': ['3 versions ready', 'stack'], 'needs-mikky': ['Needs you', 'warnCircle'] };
  let fbTag = null; // the notes' ETag: unchanged notes come back as a body-less 304 and skip the redraw (PERF.md)
  async function poll(first) {
    if (document.hidden && !first) return;
    let data; try { const r = await fetch('/api/feedback', { cache: 'no-cache' }); const tag = r.headers.get('etag'); if (!first && tag && tag === fbTag) return; fbTag = tag; data = await r.json(); } catch (e) { return; }
    if (!Array.isArray(data)) return;
    let reload = false;
    data.forEach((n) => {
      const was = known.get(n.id);
      if (!first && was && was !== n.status) {
        if (n.status === 'done') { reload = true; toast(`Note ${num(n.id)} fixed${n.reply ? ': ' + n.reply : ''}`, 'checkCircle'); }
        const quiet = !notesEl.hidden && !PHONE.matches;
        if (n.status === 'versions-ready' && !quiet) toast(`Note ${num(n.id)}: 3 versions ready`, 'stack', n.link);
        if (n.status === 'needs-mikky' && !quiet) toast(`Note ${num(n.id)} needs you`, 'warnCircle');
        flash.add(n.id);
      }
      known.set(n.id, n.status);
    });
    notes = data;
    drawNotes(); drawPins();
    flash.forEach((id) => { const li = list.querySelector(`[data-id="${CSS.escape(id)}"]`); if (li) { li.classList.add('is-flash'); setTimeout(() => li.classList.remove('is-flash'), 1500); } });
    flash.clear();
    if (reload) { if (pop.hidden) reloadApp(); else pendingReload = true; } // never under a note being written
  }
  let pendingReload = false;
  const ago = (ts) => {
    const s = Math.max(0, (Date.now() - new Date(ts).getTime()) / 1000);
    if (s < 60) return 'just now'; if (s < 3600) return `${Math.floor(s / 60)} min ago`; if (s < 86400) return `${Math.floor(s / 3600)} h ago`;
    return new Date(ts).toLocaleDateString(undefined, { day: 'numeric', month: 'short' });
  };
  function drawNotes() {
    const n = notes.length;
    $$('[data-count]').forEach((c) => { const open = notes.filter((x) => x.status !== 'done').length; c.hidden = !open; c.textContent = open > 99 ? '99+' : open; });
    $('[data-notes-n]').textContent = n ? n : '';
    $('[data-notes-empty]').hidden = !!n; list.hidden = !n;
    const safe = (s) => String(s || '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
    list.innerHTML = notes.slice().reverse().map((x) => {
      const [label, ic] = STATUS[x.status] || [x.status, 'info'];
      const link = x.status === 'versions-ready' && x.link ? `<a class="note__link" href="${safe(x.link)}" target="_blank" rel="noopener">Open the 3 versions ${I.openOut || I.external || ''}</a>` : '';
      return `<li class="note" data-id="${safe(x.id)}">
        <span class="pin" data-s="${safe(x.status)}" aria-hidden="true">${num(x.id)}</span>
        <div><p class="note__text">${safe(x.note)}</p>
          <p class="note__meta">${safe(shortScreen(x.screen))} · ${x.mode === 'versions' ? '3 versions' : 'Fix'} · ${ago(x.ts)}</p>
          <span class="note__status" data-s="${safe(x.status)}">${ic ? I[ic] || '' : '<i class="spin" aria-hidden="true"></i>'}${label}</span>
          ${x.reply && x.status !== 'new' ? `<p class="note__reply">${safe(x.reply)}</p>` : ''}${link}</div></li>`;
    }).join('');
  }
  // pins: one per note whose element is on the screen right now
  function drawPins() {
    const docs = visibleDocs();
    const have = new Map($$('.pin', pinsEl).map((p) => [p.dataset.id, p]));
    const seen = new Set();
    notes.forEach((n) => {
      const path = String(n.screen || '').split('?')[0], q = String(n.screen || '').split('?')[1] || '';
      const cands = docs.filter((d) => { try { return d.defaultView.location.pathname === path; } catch (e) { return false; } });
      cands.sort((a, b) => (b.defaultView.location.search.slice(1) === q) - (a.defaultView.location.search.slice(1) === q));
      let el = null;
      for (const d of cands) { try { el = d.querySelector(n.selector); } catch (e) { el = null; } if (el) break; }
      if (!el) return;
      seen.add(n.id);
      let p = have.get(n.id);
      if (!p) {
        p = document.createElement('button'); p.type = 'button'; p.className = 'pin'; p.dataset.id = n.id;
        p.addEventListener('click', () => openNotes(n.id));
        pinsEl.appendChild(p);
      }
      p.textContent = num(n.id); p.dataset.s = n.status; p.setAttribute('aria-label', `Note ${num(n.id)}: ${n.note}`); p.title = n.note;
      p.__el = el;
    });
    have.forEach((p, id) => { if (!seen.has(id)) p.remove(); });
    tick(); wake();
  }
  // per frame: keep pins and the highlight on their elements (scrolling, pushes, sheets)
  let lastVis = 0;
  function tick() {
    const now = performance.now(), checkVis = now - lastVis > 200;
    if (checkVis) lastVis = now;
    $$('.pin', pinsEl).forEach((p) => {
      const el = p.__el, b = el && el.isConnected ? boxInApp(el) : null;
      if (!b || b.w + b.h === 0) { p.classList.add('is-off'); return; }
      // the pin's point sits on the element's top-left corner (where its content starts), kept on the glass
      const W = app.clientWidth;
      p.style.transform = `translate(${Math.round(Math.min(W - 26, Math.max(2, b.x - 4)))}px, ${Math.round(Math.max(2, b.y - 18))}px)`;
      if (checkVis) {
        // hidden if it's scrolled away or covered (a sheet, another page): the element's own centre must be the top thing there
        let on = false;
        try {
          const r = el.getBoundingClientRect(), d = el.ownerDocument, x = r.left + r.width / 2, y = r.top + Math.min(r.height / 2, 12);
          const top = d.elementFromPoint(x, y);
          on = !!top && (el === top || el.contains(top) || top.contains(el)) && b.y + b.h > 0 && b.y < DEVICES[device].h && boxVisibleInApp(b);
          on = on && frameShowing(d.defaultView, x, y);
        } catch (e) { on = false; }
        p.classList.toggle('is-off', !on);
      }
    });
    if (picked || hover) drawHl();
  }
  const boxVisibleInApp = (b) => { const W = app.clientWidth, H = app.clientHeight; return b.x + b.w > 0 && b.y + b.h > 0 && b.x < W && b.y < H; };
  // is this frame itself the top thing at that point in each parent (not under another page or a sheet)?
  function frameShowing(win, x, y) {
    const top = appWin();
    while (win && win !== top) {
      const fe = win.frameElement; if (!fe) return false;
      const fr = fe.getBoundingClientRect(), s = fr.width / (fe.clientWidth || 1);
      x = fr.left + x * s; y = fr.top + y * s;
      const pd = fe.ownerDocument, at = pd.elementFromPoint(x, y);
      if (at !== fe) {
        // a see-through sheet page over it still lets the page show; only its scrim hides it, which the sheet's own pins handle
        if (!(at && at.tagName === 'IFRAME' && at.closest('.pg.is-clear') && !sheetCovers(at, x, y))) return false;
      }
      win = pd.defaultView;
    }
    return true;
  }
  // a sheet page covers a point if its own content (not just transparent body) is there
  function sheetCovers(frame, x, y) {
    try { const r = frame.getBoundingClientRect(), d = frame.contentDocument, at = d.elementFromPoint(x - r.left, y - r.top); return !!at && at !== d.body && at !== d.documentElement; } catch (e) { return true; }
  }
  // per frame only while there's something to keep in place (a pin on screen, a highlight); otherwise the loop sleeps until wake() (PERF.md)
  var looping = false;
  function wake() { if (!looping) { looping = true; requestAnimationFrame(loop); } }
  function loop() { if (pinsEl.childElementCount || picked || hover) { tick(); requestAnimationFrame(loop); } else looping = false; }
  wake();
  setInterval(drawPins, 1000); // new pages, pushes and swaps
  setInterval(() => poll(false), 3000);

  // ---------- notes panel ----------
  function openNotes(id) {
    closePop();
    notesEl.hidden = false; document.body.classList.add('is-notes');
    notesScrim.hidden = !(innerWidth <= 1100 && !PHONE.matches);
    if (PHONE.matches) sheetScrim.hidden = false;
    $$('[data-act="notes"]').forEach((b) => b.setAttribute('aria-pressed', 'true'));
    store.set('notes', true); layout();
    if (id) { const li = list.querySelector(`[data-id="${CSS.escape(id)}"]`); if (li) { li.scrollIntoView({ block: 'nearest' }); li.classList.add('is-flash'); setTimeout(() => li.classList.remove('is-flash'), 1200); } }
  }
  function closeNotes() {
    notesEl.hidden = true; document.body.classList.remove('is-notes'); notesScrim.hidden = true;
    if (PHONE.matches && pop.hidden) sheetScrim.hidden = true;
    $$('[data-act="notes"]').forEach((b) => b.setAttribute('aria-pressed', 'false'));
    store.set('notes', false); layout(); place();
  }
  notesScrim.addEventListener('click', closeNotes);
  sheetScrim.addEventListener('click', () => { if (!notesEl.hidden && PHONE.matches) closeNotes(); });
  // hovering a note lights its element when it's on screen
  list.addEventListener('pointerover', (ev) => {
    if (picked) return;
    const li = ev.target.closest('.note'); const p = li && pinsEl.querySelector(`.pin[data-id="${CSS.escape(li.dataset.id)}"]`);
    hover = p && !p.classList.contains('is-off') ? p.__el : null; if (hover) drawHl(); else if (!point) hl.hidden = true;
  });
  list.addEventListener('pointerleave', () => { if (!picked) { hover = null; hl.hidden = true; } });

  // ---------- toasts ----------
  function toast(msg, ic, link) {
    const t = document.createElement('div'); t.className = 'toast'; t.setAttribute('role', 'status');
    if (ic && I[ic]) t.insertAdjacentHTML('beforeend', I[ic]);
    const s = document.createElement('span'); s.textContent = msg.length > 140 ? msg.slice(0, 139) + '…' : msg; t.appendChild(s);
    if (link) { const a = document.createElement('a'); a.href = link; a.target = '_blank'; a.rel = 'noopener'; a.textContent = 'Open'; t.appendChild(a); }
    toasts.appendChild(t);
    while (toasts.children.length > 2) toasts.firstElementChild.remove();
    setTimeout(() => { t.classList.add('is-out'); setTimeout(() => t.remove(), 160); }, link ? 8000 : 4200);
  }

  // ---------- controls ----------
  document.addEventListener('click', (ev) => {
    const b = ev.target.closest('[data-act], [data-device]'); if (!b) return;
    if (fabMoved) { fabMoved = false; return; }
    if (b.dataset.device) { device = b.dataset.device; store.set('device', device); layout(); place(); return; }
    const a = b.dataset.act;
    if (a === 'point') { closePop(); if (!notesEl.hidden && PHONE.matches) closeNotes(); setPoint(!point); }
    if (a === 'notes') { if (notesEl.hidden) openNotes(); else closeNotes(); }
    if (a === 'notes-close') closeNotes();
    if (a === 'scale') { actual = !actual; store.set('actual', actual); layout(); place(); }
    if (a === 'reload') location.href = location.pathname + '?fresh=1'; // the rail's button starts over from onboarding (Mikky, 2026-11-09); notes still reload on the same screen
    if (a === 'settings') { try { const d = appWin().document; (d.querySelector('.dbg-dot') || d.querySelector('[data-dbg-open]')).click(); } catch (e) { /* not ready */ } }
  });
  // keys: P toggles Point, Esc closes the note, then leaves Point. Listened for in every frame too (focus is often inside the app).
  function onKey(ev) {
    const t = ev.target, typing = t && (t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName));
    if (ev.key === 'Escape') {
      if (!pop.hidden) { ev.preventDefault(); closePop(); return; }
      if (point) { ev.preventDefault(); setPoint(false); return; }
      if (!notesEl.hidden && innerWidth <= 1100) closeNotes();
      return;
    }
    if (typing || ev.metaKey || ev.ctrlKey || ev.altKey) return;
    if (ev.key === 'p' || ev.key === 'P') { ev.preventDefault(); closePop(); setPoint(!point); }
  }
  addEventListener('keydown', onKey);
  function hookKeys(win) { try { if (win && !win.__benchKeys) { win.__benchKeys = true; win.addEventListener('keydown', onKey, true); } } catch (e) { /* cross-origin */ } }
  setInterval(() => { hookKeys(appWin()); visibleDocs().forEach((d) => hookKeys(d.defaultView)); }, 1000);

  // the phone's page colour follows the prototype's theme (the bands above and below the app)
  function themeSync() {
    try {
      const S = JSON.parse(appWin().localStorage.getItem('plix-proto-v1') || '{}') || {};
      const dark = S.theme === 'dark';
      document.body.style.setProperty('--app-bg', dark ? 'var(--plix-grey-950)' : 'var(--plix-grey-0)');
      const tok = (n) => getComputedStyle(document.documentElement).getPropertyValue(n).trim();
      const m = $('[data-theme-color]'); if (m) m.content = tok(PHONE.matches ? (dark ? '--plix-grey-950' : '--plix-grey-0') : '--plix-grey-50');
    } catch (e) { /* not ready */ }
  }
  setInterval(themeSync, 1500);

  // ---------- the floating Point button (phone): drag it anywhere, it remembers where ----------
  let fabMoved = false;
  (function fabDrag() {
    let pos = store.get('fab', null), start = null;
    const put = () => {
      const w = fab.offsetWidth || 50, h = fab.offsetHeight || 98;
      const x = pos ? pos.x : innerWidth - w - 12, y = pos ? pos.y : innerHeight * 0.42;
      const cx = Math.min(Math.max(8, x), innerWidth - w - 8), cy = Math.min(Math.max(60, y), innerHeight - h - 100);
      fab.style.transform = `translate(${Math.round(cx)}px, ${Math.round(cy)}px)`; return { x: cx, y: cy };
    };
    fab.addEventListener('pointerdown', (ev) => { const c = put(); start = { x: ev.clientX, y: ev.clientY, ox: c.x, oy: c.y, id: ev.pointerId, moved: false }; });
    fab.addEventListener('pointermove', (ev) => {
      if (!start || ev.pointerId !== start.id) return;
      const dx = ev.clientX - start.x, dy = ev.clientY - start.y;
      if (!start.moved && Math.hypot(dx, dy) < 6) return;
      if (!start.moved) { start.moved = true; try { fab.setPointerCapture(ev.pointerId); } catch (e) { /* fine */ } }
      pos = { x: start.ox + dx, y: start.oy + dy }; put();
    });
    const end = () => { if (start && start.moved) { fabMoved = true; setTimeout(() => { fabMoved = false; }, 50); pos = put(); store.set('fab', pos); } start = null; };
    fab.addEventListener('pointerup', end); fab.addEventListener('pointercancel', end);
    addEventListener('resize', put);
    requestAnimationFrame(put);
  })();
  // on a phone, a tap picks (no hover): show what was picked straight away
  catcher.addEventListener('pointerdown', (ev) => { if (ev.pointerType === 'touch' && !picked) { const p = catcherPoint(ev); hover = deepHit(p.x, p.y); drawHl(); } });

  // ---------- start ----------
  fab.hidden = !PHONE.matches;
  layout();
  if (store.get('notes', !PHONE.matches && innerWidth > 1100) && !PHONE.matches) openNotes();
  let first = null; try { first = JSON.parse(sessionStorage.getItem('plix-bench-route') || 'null'); } catch (e) { /* none */ }
  loadApp(first);
  poll(true);
})();

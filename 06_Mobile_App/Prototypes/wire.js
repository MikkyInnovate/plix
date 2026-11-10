/* Plix prototype · screen behaviour (Phase 06 Step 3). The approved pages are static frames; this file makes them act:
   live chips, fields and pickers, the scan → save → tier 1 path, sign-in → Tag → publish, the slice-2 dialogs and sheets (drawn into the live
   screen by their own review host pages, then wired here), drag-to-dismiss, and the notes the pages leave for screens that come later.
   Nothing here changes how a frame looks: it only toggles the states each page already draws. All data is made up for the demo. */
(function () {
  'use strict';
  let A; // the router's API (proto.js)
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  const norm = (s) => (s || '').replace(/\s+/g, ' ').trim();
  const label = (b) => norm(b.getAttribute('aria-label') || b.textContent);
  const byText = (root, sel, t) => [...root.querySelectorAll(sel)].find((b) => norm(b.textContent) === t || b.getAttribute('aria-label') === t);
  const reduce = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const icon = (e, n) => (e.win.PlixIcons || window.PlixIcons)[n] || '';
  const stub = (e, what) => snack(e, `${what.replace(/\s*\(.*\)$/, '')}: not in the prototype yet`);
  // a snackbar on the page under everything (sheet pages have no snackbar slot)
  function snack(e, msg, actions = [], opt = {}) {
    let t = e;
    if (!t || !t.doc || !t.doc.querySelector('.app-main') || !t.win.P || !t.win.P.snackbar) t = A.tabTop();
    if (!t || !t.win.P) return;
    t.win.P.snackbar(msg, actions, opt);
  }
  const closeSnackLater = (e, ms, then) => setTimeout(() => { if (!e.doc || !e.wrap.isConnected) return; if (e.doc.querySelector('.app-snack')) e.win.P.closeSnack(); then && then(); }, ms);

  // ---------- onboarding state (kept in memory for the session) ----------
  const ob = { subjects: [], looking: [], uni: null, uniPick: null, level: null, levelPick: null };
  let pending = null; // what the student was doing when sign-in was asked: 'publish' | 'send' | 'report' | 'backup'
  let scanCtx = null; // { kind: 'new' | 'add', from }

  // ---------- generic: sheet drag-to-dismiss (handle or sheet top), fling or drag past a third ----------
  function drag(e, sheetSel, grabSel, onDismiss, scrimSel) {
    const d = e.doc;
    d.addEventListener('pointerdown', (ev) => {
      const grab = ev.target.closest && ev.target.closest(grabSel); if (!grab) return;
      if (ev.target.closest('button, input, a, label, [role="radio"], [role="checkbox"]')) return;
      const sh = grab.closest(sheetSel); if (!sh) return;
      ev.preventDefault();
      const y0 = ev.clientY, t0 = performance.now(), H = sh.getBoundingClientRect().height, scrim = scrimSel ? d.querySelector(scrimSel) : null;
      let dy = 0, last = [t0, y0];
      try { grab.setPointerCapture(ev.pointerId); } catch (err) { /* fine */ }
      d.documentElement.classList.add('proto-drag');
      sh.style.transition = 'none';
      const move = (m) => {
        if (m.pointerId !== ev.pointerId) return; // one finger
        dy = m.clientY - y0; last = [performance.now(), m.clientY];
        const y = dy < 0 ? -Math.sqrt(-dy) * 2 : dy; // friction past the top
        sh.style.transform = `translateY(${y}px)`;
        if (scrim) scrim.style.opacity = String(Math.max(0, 1 - Math.max(0, y) / H));
      };
      const up = (u) => {
        if (u.pointerId !== ev.pointerId) return;
        d.removeEventListener('pointermove', move); d.removeEventListener('pointerup', up); d.removeEventListener('pointercancel', up);
        d.documentElement.classList.remove('proto-drag');
        const v = dy / Math.max(1, performance.now() - t0), go = dy > H * 0.3 || (v > 0.11 && dy > 12);
        sh.style.transition = '';
        if (scrim) scrim.style.opacity = '';
        sh.style.transform = '';
        if (go) onDismiss(); else void last;
      };
      d.addEventListener('pointermove', move); d.addEventListener('pointerup', up); d.addEventListener('pointercancel', up);
    });
  }

  // ---------- generic: a pick list for dropdown fields (DS menu, radio items, tick trailing) ----------
  const OPTIONS = {
    Folder: () => ['None', 'Practicals', 'Year 1 notes', 'Forms'],
    Subject: () => ['Mathematics', 'Chemistry', 'Physics', 'Biology', 'Computer Science', 'Economics', 'Use of English'],
    // every university from onboarding, the student's own first
    University: () => { const mine = (A.S.myUni || '').split('|')[0], all = window.PLIX_UNIS.map((u) => u[0]); return all.includes(mine) ? [mine, ...all.filter((n) => n !== mine)] : all; },
    Level: () => ['100 level', '200 level', '300 level', '400 level', '500 level'],
    Year: () => ['2026', '2025', '2024', '2023', '2022']
  };
  function pickList(e, box) {
    const d = e.doc, field = box.closest('.px-field'), name = norm(field.querySelector('.px-field__label')?.childNodes[0]?.textContent || '');
    const opts = (OPTIONS[name] || (() => []))(); if (!opts.length) return;
    const val = box.querySelector('.px-field__value'), cur = val.classList.contains('is-placeholder') ? '' : norm(val.textContent);
    d.querySelector('.proto-pick')?.remove();
    const m = d.createElement('div');
    const long = opts.length > 8; // a long list gets a search field that stays put at the top
    const fold = (t) => t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
    const words = (o) => { const u = name === 'University' && window.PLIX_UNIS.find((x) => x[0] === o); return fold(u ? [u[0], u[1], u[2], u[3], ...(u[4] || [])].join(' ') : o); };
    m.className = 'px-menu app-menu proto-pick is-entering px-menu--from-start'; m.setAttribute('role', long ? 'group' : 'menu'); if (long) m.setAttribute('aria-label', name);
    m.innerHTML = (long ? `<div class="proto-pick__find"><input type="search" enterkeyhint="search" autocomplete="off" placeholder="Search" aria-label="Search ${esc(name)}"></div>` : '') + opts.map((o, i) => `<button type="button" class="px-menu__item px-sl px-focusable" role="menuitemradio" aria-checked="${o === cur}" data-i="${i}">${esc(o)}${o === cur ? icon(e, 'tick') : ''}</button>`).join('') + (long ? '<p class="proto-pick__none" role="status" hidden>No match</p>' : '');
    const r = box.getBoundingClientRect();
    Object.assign(m.style, { position: 'fixed', left: `${r.left}px`, minWidth: `${r.width}px`, zIndex: 60, maxHeight: '45vh', overflowY: 'auto' });
    if (long) m.style.maxWidth = `${r.width}px`;
    d.body.appendChild(m);
    let h = m.getBoundingClientRect().height;
    const fitsBelow = r.bottom + 4 + h < e.win.innerHeight;
    if (!fitsBelow) { // opening upward stops under the sheet's close button instead of covering it
      const floor = (box.closest('.px-sheet')?.querySelector('[aria-label="Close"]')?.getBoundingClientRect().bottom ?? 4) + 4;
      if (h > r.top - 4 - floor) { h = r.top - 4 - floor; m.style.maxHeight = `${h}px`; }
    }
    m.style.top = `${fitsBelow ? r.bottom + 4 : r.top - 4 - h}px`;
    const find = m.querySelector('.proto-pick__find input');
    if (find) {
      m.style.height = `${h}px`; // searching doesn't move or shrink the panel
      const items = [...m.querySelectorAll('[data-i]')], keys = items.map((b) => words(opts[b.dataset.i])), none = m.querySelector('.proto-pick__none');
      find.addEventListener('input', () => {
        const q = fold(find.value.trim()); let any = false;
        items.forEach((b, i) => { const hit = !q || keys[i].includes(q); b.style.display = hit ? '' : 'none'; any = any || hit; });
        none.hidden = any; m.scrollTop = 0;
      });
      find.addEventListener('keydown', (ev) => { if (ev.key === 'Escape') { ev.stopPropagation(); close(); box.focus(); } });
    }
    box.setAttribute('aria-expanded', 'true'); box.classList.add('is-open');
    const close = () => { m.remove(); box.setAttribute('aria-expanded', 'false'); box.classList.remove('is-open'); d.removeEventListener('pointerdown', out, true); e.closeOverlay = null; };
    const out = (ev) => { if (!m.contains(ev.target)) close(); };
    setTimeout(() => d.addEventListener('pointerdown', out, true), 0);
    m.addEventListener('click', (ev) => { const b = ev.target.closest('[data-i]'); if (!b) return; val.textContent = opts[b.dataset.i]; val.classList.remove('is-placeholder'); close(); box.focus(); });
    if (!find) m.querySelector('[aria-checked="true"], button')?.focus({ preventScroll: true }); // the search field waits for a tap, so the keyboard doesn't cover the list
    e.closeOverlay = close;
  }

  // ---------- hosted overlays (slice-2 review hosts drawn into the live screen) ----------
  function closeHosted(e, res, now) {
    if (!res) return;
    const els = res.els || [];
    e.closeOverlay = null; e.hosted = null;
    els.forEach((el) => { if (el.classList.contains('s2-layer')) el.classList.add('is-leaving'); else el.remove(); });
    e.doc.querySelector('[data-share]')?.setAttribute('aria-expanded', 'false');
    setTimeout(() => { els.forEach((el) => el.remove()); res.frame && res.frame.remove(); }, now ? 0 : A.ms('--plix-motion-sheet-exit-duration') + 30);
  }
  // swap a span "textbox" (review frames draw values as text) for a real input
  function realInput(e, layer, o = {}) {
    const span = layer.querySelector('.px-field__value[role="textbox"]'); if (!span) return null;
    const inp = e.doc.createElement('input');
    inp.setAttribute('dir', 'auto');
    inp.value = span.classList.contains('is-placeholder') ? '' : span.textContent;
    inp.placeholder = span.getAttribute('aria-placeholder') || '';
    inp.setAttribute('aria-labelledby', span.getAttribute('aria-labelledby') || '');
    if (o.max) inp.maxLength = o.max;
    span.replaceWith(inp);
    layer.querySelector('.px-field')?.classList.add('is-focus');
    setTimeout(() => { inp.focus(); const n = inp.value.length; try { inp.setSelectionRange(n, n); } catch (err) { /* fine */ } }, 60);
    return inp;
  }
  async function host(id, p, e, wireIt) {
    if (e.hosted) closeHosted(e, e.hosted, true);
    const res = await A.runHost(id, p, e);
    e.hosted = res;
    const close = () => closeHosted(e, res);
    e.closeOverlay = close;
    const layer = res.els.find((x) => x.classList.contains('s2-layer'));
    if (layer) {
      layer.addEventListener('click', (ev) => { if (ev.target.classList.contains('px-dialog-scrim') || ev.target.classList.contains('px-scrim')) close(); });
      layer.addEventListener('keydown', (ev) => { if (ev.key === 'Escape') close(); });
      if (layer.querySelector('.s2-sheet')) drag(e, '.s2-sheet', '.s2-sheet .px-sheet__handle, .s2-sheet .px-sheet__title', close);
    }
    wireIt && wireIt(res, layer, close);
    return res;
  }
  const acts = (layer) => [...layer.querySelectorAll('.px-dialog__actions .px-btn')];
  function dialogActions(layer, map, close) {
    acts(layer).forEach((b) => b.addEventListener('click', () => { const f = map[norm(b.textContent)]; if (f) f(); else close(); }));
  }

  // ---------- sign-in, Tag, publish ----------
  async function signInFor(reason) {
    pending = reason;
    await A.sheet('S05', { v: reason });
  }
  async function afterSignIn() {
    A.set({ signedIn: true });
    if (A.fresher() && !A.S.tag) {
      await A.task('S06', {});
      await A.refreshAll({ keepLayers: true });
      return;
    }
    await A.refreshAll();
    resume();
  }
  async function resume() {
    const r = pending; pending = null;
    const e = A.current();
    if (r === 'publish') return publishStart(e, true);
    if (r === 'send') return sendStart(e, true);
    if (r === 'report') return reportStart(e, true);
  }
  function publishStart(e, signedNow) {
    if (A.guest() && !signedNow) return signInFor('publish');
    return A.sheet('S40', A.S.online ? {} : { v: 'offline' });
  }
  function sendStart(e, signedNow, pub) {
    if (A.guest() && !signedNow) return signInFor('send');
    return sendSheet(e, pub || e.id === 'S32');
  }
  function reportStart(e, signedNow, p = {}) {
    if (A.guest() && !signedNow) return signInFor('report');
    return host('S34', p, e, wireReport);
  }

  // ---------- scanning ----------
  async function scanStart(from, kind) {
    const v = kind === 'add' ? 'fixed' : A.fresher() && !A.S.hasDoc ? 'first' : '';
    A.preload('S21', v ? { v } : {}); // rendered while the scanner stand-in is up, so Capture opens the sheet at once (PERF.md)
    const ok = await A.scanner(4); if (!ok) return;
    scanCtx = { kind, from };
    await A.sheet('S21', v ? { v } : {});
  }
  // Import (S22, DOC-04): the system file picker (a stand-in here), then Plix checks the file: a good one goes on to the same Save sheet as a scan (?imp=1 shows it as imported), a bad one gets S22's refusal.
  let importCtx = null;
  async function importStart(from, kind) {
    const v = kind === 'add' ? 'fixed' : A.fresher() && !A.S.hasDoc ? 'first' : '';
    const s21 = Object.assign(v ? { v } : {}, { imp: '1' });
    A.preload('S21', s21);
    const file = await A.filePicker(); if (!file) return;
    importCtx = { from, kind, s21 };
    await A.sheet('S22', { v: file });
  }
  async function saveScan(sheetE) {
    const ctx = scanCtx || { kind: 'new', from: A.tabTop() }; scanCtx = null;
    const v = sheetE.p.v || '';
    const intoLibrary = async (id, p) => {
      const t = A.take(id, p, 'page'); await t.ready;
      if (A.tab !== 'library') await A.popToRoot('library');
      A.tabs.library.push(t);
      await A.switchTab('library');
      await A.closeSheet();
      A.sync();
    };
    if (v === 'first') {
      A.set({ hasDoc: true, stage: A.S.stage === 'new' ? 'started' : A.S.stage });
      await A.swap(A.tabs.library[0], 'S10', {});
      return intoLibrary('T1', { v: 'first' });
    }
    if (v === 'fixed') {
      const f = ctx.from && ctx.from.wrap.isConnected ? ctx.from : A.tabTop();
      if (f.id === 'S12') await A.swap(f, 'S12', { doc: f.p.doc || 'one', added: 4 });
      else await A.swap(f, 'T1', { v: 'existing' });
      return A.closeSheet();
    }
    // from Library or Explore: the document picked in the sheet (or a new one)
    const isNew = sheetE.doc.querySelector('.s1-radio:nth-child(2) .px-check__input')?.checked;
    if (A.fresher()) return intoLibrary('T1', { v: 'existing' });
    if (isNew) return intoLibrary('S12', { state: 'empty' });
    const title = norm(sheetE.doc.querySelector('.s1-target__title')?.textContent);
    const doc = (sheetE.win.P.data.docs || []).find((x) => x.title === title) || sheetE.win.P.data.docs[0];
    return intoLibrary('S12', { doc: doc.id, added: 4 });
  }

  // ---------- S42 send to a handle (live; the markup is the review host's) ----------
  async function sendSheet(e, pub) {
    if (!A.S.online) return host('S42', pub ? { v: 'public' } : {}, e);
    const res = await host('S42', pub ? { v: 'public' } : {}, e);
    const layer = res.els.find((x) => x.classList.contains('s2-layer')); if (!layer) return;
    const P = e.win.P, D = window.S2D.sets.demo, sh = layer.querySelector('.s2-sheet');
    const st = { picked: [], typed: '', note: '' };
    const searchEl = sh.querySelector('.px-search'), inp = searchEl.querySelector('input');
    const av = (t, s) => P.avatar(t, s);
    const ic = (n) => icon(e, n);
    const uni = (t) => (window.S2D.uniOf || {})[t.h] || '';
    const chip = (t) => `<button class="px-chip px-chip--input px-sl px-focusable" data-rm="${esc(t.h)}" aria-label="${esc(`Remove ${t.h}`)}">${av(t, 20)}<span class="chip__name" dir="auto">${esc(t.h)}</span>${ic('close')}</button>`;
    const person = (t) => `<button class="sd-person px-focusable" data-add="${esc(t.h)}" aria-label="${esc(`Add ${t.h}`)}">${av(t, 48)}<span dir="auto">${esc(t.h)}</span></button>`;
    const row = (t) => { const closed = D.closed.includes(t.h), on = st.picked.includes(t);
      return `<div class="sd-row ${closed ? 'is-off' : ''} ${on ? 'is-on' : ''}" role="checkbox" aria-checked="${on}" ${closed ? 'aria-disabled="true"' : `data-tog="${esc(t.h)}"`} tabindex="0">${av(t, 40)}
        <span class="s2-row__body"><span class="s2-row__title" dir="auto">${esc(t.h)}</span><span class="s2-row__meta" dir="auto">${closed ? `${esc(t.h)} isn’t accepting files` : esc(uni(t))}</span></span><span class="px-check__box">${ic('tick')}</span></div>`; };
    const everyone = [...new Map([...D.recents, ...D.matches, ...D.picked].map((t) => [t.h, t])).values()];
    const find = (h) => everyone.find((t) => t.h === h);
    const head = [...sh.children].filter((c) => c.matches('.px-sheet__handle, .px-sheet__title, .sd-file'));
    const body = e.doc.createElement('div'); body.style.display = 'contents';
    let noteInp = null;
    const draw = () => {
      const q = st.typed.replace(/^@/, '').toLowerCase();
      const matches = q ? everyone.filter((t) => t.h.slice(1).toLowerCase().includes(q)) : [];
      const msg = `<div class="sd-msg" role="status">${P.art('s42-no-match')}<p>No one with that handle</p></div>`;
      body.innerHTML = `<span data-slot-search></span>
        ${st.picked.length ? `<div class="sd-chips" aria-label="Sending to">${st.picked.map(chip).join('')}</div>${st.picked.length >= 10 ? '<p class="sd-help">That’s the most for one send: 10 people.</p>' : ''}` : ''}
        ${q ? (matches.length ? `<div class="sd-results" role="group" aria-label="Matching handles">${matches.map(row).join('')}</div>` : msg)
          : st.picked.length >= 10 ? '' : `<p class="sd-label">Recent</p><div class="sd-recent">${D.recents.filter((t) => !st.picked.includes(t)).slice(0, 4).map(person).join('')}</div>`}
        ${q ? '' : '<span data-slot-note></span>'}
        <div class="sd-send"><button class="px-btn px-btn--filled px-btn--block px-sl px-focusable" data-send ${st.picked.length ? '' : 'disabled'}>${ic('send')}Send</button></div>`;
      body.querySelector('[data-slot-search]').replaceWith(searchEl);
      const ns = body.querySelector('[data-slot-note]');
      if (ns) {
        if (!noteInp) {
          const wrap = e.doc.createElement('div'); wrap.className = 'sd-note';
          wrap.innerHTML = A.S2field({ label: 'Note', value: '', placeholder: 'Add a note · 140 characters', helper: '0 / 140' });
          noteInp = realInput(e, wrap, { max: 140 }); wrap.querySelector('.px-field').classList.remove('is-focus');
          noteInp.addEventListener('focus', () => wrap.querySelector('.px-field').classList.add('is-focus'));
          noteInp.addEventListener('blur', () => wrap.querySelector('.px-field').classList.remove('is-focus'));
          noteInp.addEventListener('input', () => { st.note = noteInp.value; wrap.querySelector('.px-field__helper span').textContent = `${P.num(noteInp.value.length)} / 140`; });
          noteInp.__wrap = wrap;
        }
        ns.replaceWith(noteInp.__wrap);
      }
      P.untile && P.untile();
    };
    sh.querySelectorAll(':scope > :not(.px-sheet__handle):not(.px-sheet__title):not(.sd-file)').forEach((c) => c.remove());
    void head;
    sh.appendChild(body);
    searchEl.classList.add('is-focus');
    draw();
    setTimeout(() => inp.focus(), 80);
    inp.addEventListener('input', () => { st.typed = inp.value; draw(); inp.focus(); });
    searchEl.querySelector('.px-search__clear')?.addEventListener('click', () => { inp.value = ''; st.typed = ''; draw(); inp.focus(); });
    sh.addEventListener('click', (ev) => {
      const a = ev.target.closest('[data-add]'), r = ev.target.closest('[data-rm]'), t = ev.target.closest('[data-tog]'), s = ev.target.closest('[data-send]');
      if (a && st.picked.length < 10) { st.picked.push(find(a.dataset.add)); draw(); }
      if (r) { st.picked = st.picked.filter((x) => x.h !== r.dataset.rm); draw(); }
      if (t) { const p = find(t.dataset.tog); st.picked = st.picked.includes(p) ? st.picked.filter((x) => x !== p) : st.picked.length < 10 ? [...st.picked, p] : st.picked; st.typed = ''; inp.value = ''; draw(); }
      if (s && !s.disabled) {
        const who = `${st.picked[0].h}${st.picked.length > 1 ? ` and ${st.picked.length - 1} ${st.picked.length === 2 ? 'other' : 'others'}` : ''}`;
        const many = st.picked.length > 1, first = st.picked[0].h;
        closeHosted(e, res);
        setTimeout(() => snack(e, `Sent to ${who}`, [{ label: 'Unsend', run: () => setTimeout(() => snack(e, `Unsent. ${many ? 'They' : first} won’t see it.`), 200) }]), 220);
      }
    });
  }

  // ---------- S34 report (live radios, note, sent state) ----------
  function wireReport(res, layer, close) {
    if (!layer) return;
    const e = A.findEntry(res.win);
    const sh = layer.querySelector('.s2-sheet'), send = byText(sh, '.px-btn', 'Send report');
    if (!send) { const done = byText(sh, '.px-btn', 'Done'); done && done.addEventListener('click', close); return; }
    const note = realInput(e, sh.querySelector('.rs-note') || sh); if (note) { note.blur(); sh.querySelector('.rs-note .px-field')?.classList.remove('is-focus'); }
    sh.addEventListener('change', () => { send.disabled = !sh.querySelector('.px-check__input:checked') || !A.S.online; });
    send.addEventListener('click', () => {
      [...sh.children].forEach((c) => { if (!c.classList.contains('px-sheet__handle')) c.remove(); });
      sh.insertAdjacentHTML('beforeend', `<div class="rs-done" role="status">${res.P.art('s34-report-sent')}<h2 class="px-sheet__title">Thanks. We’ll take a look.</h2>
        <button class="px-btn px-btn--tonal px-sl px-focusable">Done</button></div>`);
      res.P.untile && res.P.untile();
      sh.querySelector('.rs-done .px-btn').addEventListener('click', close);
    });
  }

  // ---------- S12 more menu actions ----------
  function docOf(e) { try { return e.win.P.currentDoc ? e.win.P.currentDoc() : null; } catch (err) { return null; } }
  // S12 after the password: the page's own private state and its Undo snackbar
  function markPrivate(e, p) {
      return host('S12-more', Object.assign({ v: 'private' }, p), e, (res) => {
        A.set({ published: A.fresher() ? false : A.S.published });
        const sb = e.doc.querySelector('.app-snack');
        sb && byText(sb, '.px-snackbar__act', 'Undo')?.addEventListener('click', () => { A.set({ published: A.fresher() ? true : A.S.published, privatePass: null, privateDoc: null }); A.swap(e, e.id, e.p); });
        closeSnackLater(e, 6000, () => res.frame.remove());
      });
  }
  async function moreAction(e, what) {
    const d = docOf(e) || { id: 'first1', title: 'MTH 101 notes', status: A.S.published ? 'live' : null };
    const p = e.id === 'S12' ? { doc: e.p.doc || d.id } : {};
    if (what === 'Rename' || what === 'Subject') {
      return host('S12-more', Object.assign({ v: what.toLowerCase() }, p), e, (res, layer, close) => {
        const inp = realInput(e, layer), save = byText(layer, '.px-btn', 'Save'), was = inp ? inp.value : '';
        inp && inp.addEventListener('input', () => { save.disabled = !inp.value.trim() || inp.value === was; });
        inp && inp.addEventListener('keydown', (ev) => { if (ev.key === 'Enter' && !save.disabled) save.click(); });
        dialogActions(layer, { Save: () => {
          if (what === 'Rename') { const t = inp.value.trim(); d.title = t; e.doc.querySelectorAll('.hero__title, .px-appbar__title').forEach((x) => { x.textContent = t; }); }
          close();
        } }, close);
      });
    }
    if (what === 'Move to folder') {
      return host('S12-more', Object.assign({ v: 'move' }, p), e, (res, layer, close) => {
        const mv = byText(layer, '.px-btn', 'Move');
        layer.addEventListener('change', () => { mv.disabled = !!layer.querySelector('.px-check__input:checked') && layer.querySelector('.px-check__input') === layer.querySelector('.px-check__input:checked'); });
        layer.querySelector('.s2-newfolder')?.addEventListener('click', () => { close(); setTimeout(() => newFolder(e), 220); });
        dialogActions(layer, { Move: () => {
          const name = norm(layer.querySelector('.px-check__input:checked')?.closest('.px-check').querySelector('.px-check__text > span')?.textContent);
          close(); setTimeout(() => snack(e, `Moved to ${name}`), 220);
        } }, close);
      });
    }
    if (what === 'Export' || what === 'Share file') return A.shareSheet('file');
    if (what === 'Make private' || what === 'Change password') {
      // the student sets a password first (Mikky 2026-11-09, option B): the resource leaves Explore and its link asks for this password (W01 ?state=locked)
      const change = what === 'Change password', action = change ? 'Save' : 'Make private';
      return host('S12-more', Object.assign({ v: change ? 'password-change' : 'password' }, p), e, (res, layer, close) => {
        const inp = realInput(e, layer), go = byText(layer, '.px-btn', action);
        if (inp) { inp.type = 'password'; inp.autocomplete = 'new-password'; inp.addEventListener('input', () => { go.disabled = inp.value.length < 4; }); }
        dialogActions(layer, { [action]: async () => {
          const pass = inp ? inp.value : ''; close();
          await A.wait(220);
          if (change) { A.set({ privatePass: pass }); e.win.P.snackbar('Password changed. The old one no longer works.'); return; }
          A.set({ privatePass: pass, privateDoc: e.id === 'S12' ? d.id : 'row' });
          if (e.id === 'S12') { markPrivate(e, p); return; }
          const n = await A.swap(e, e.id, e.p);
          n.win.P.snackbar("It's private now. The people it helped still count.", [{ label: 'Undo', run: () => { A.set({ privatePass: null, privateDoc: null }); A.swap(n, n.id, n.p); } }]);
        } }, close);
      });
    }
    if (what === 'Make public') {
      A.set({ privatePass: null, privateDoc: null });
      const n = await A.swap(e, e.id, e.p);
      n.win.P.snackbar("It's public again.");
      return;
    }
    if (what === 'Share link') {
      return host('S12-more', Object.assign({ v: 'share-private' }, p), e, (res, layer, close) => {
        dialogActions(layer, { 'Share link': () => { close(); A.shareSheet('link'); } }, close);
      });
    }
    if (what === 'Delete') {
      const live = d.status === 'live';
      return host('S12-more', Object.assign({ v: live ? 'delete-live' : 'delete' }, p), e, (res, layer, close) => {
        dialogActions(layer, { Delete: async () => {
          close();
          await A.wait(220);
          if (A.fresher()) { A.set({ hasDoc: false, published: false }); await A.back(); await A.wait(450); const root = A.tabs.library[0]; if (root) await A.swap(root, 'S10', {}); return; }
          await A.back(); await A.wait(450);
          const root = A.tabs.library[0]; root && root.doc.querySelector(`[data-open-doc="${d.id}"]`)?.remove();
        } }, close);
      });
    }
    return stub(e, what);
  }
  function newFolder(e) {
    return host('S10-folder', {}, e, (res, layer, close) => {
      const inp = realInput(e, layer), create = byText(layer, '.px-btn', 'Create');
      const taken = (e.win.P.data.folders || []).map((f) => f.name.toLowerCase());
      const check = () => {
        const v = inp.value.trim(), bad = taken.includes(v.toLowerCase());
        create.disabled = !v || bad;
        const f = layer.querySelector('.px-field'); f.classList.toggle('is-error', bad);
        let h = f.querySelector('.px-field__helper');
        if (bad) { if (!h) { f.insertAdjacentHTML('beforeend', '<span class="px-field__helper"></span>'); h = f.querySelector('.px-field__helper'); } h.innerHTML = `${icon(e, 'alert')}<span>You already have a ${esc(v)} folder. Try another name.</span>`; }
        else if (h) h.remove();
      };
      inp.addEventListener('input', check);
      inp.addEventListener('keydown', (ev) => { if (ev.key === 'Enter' && !create.disabled) create.click(); });
      dialogActions(layer, { Create: async () => { close(); await A.wait(200); A.route('S11', { state: 'empty' }, e); } }, close);
    });
  }
  function folderDialog(e, v) {
    return host('S11-dialogs', { v }, e, (res, layer, close) => {
      if (v === 'rename') {
        const inp = realInput(e, layer), save = byText(layer, '.px-btn', 'Save'), was = inp.value;
        inp.addEventListener('input', () => { save.disabled = !inp.value.trim() || inp.value === was; });
        return dialogActions(layer, { Save: () => { const t = inp.value.trim(); e.doc.querySelectorAll('.app-largetitle, .px-appbar__title').forEach((x) => { x.textContent = t; }); close(); } }, close);
      }
      dialogActions(layer, { 'Delete folder': async () => {
        close(); await A.wait(220); await A.back(); await A.wait(450);
        const root = A.tabs.library[0]; if (!root) return;
        const r2 = await A.runHost('S11-dialogs', { v: 'deleted' }, root);
        const sb = root.doc.querySelector('.app-snack');
        sb && byText(sb, '.px-snackbar__act', 'Undo')?.addEventListener('click', () => A.swap(root, 'S10', root.p));
        closeSnackLater(root, 6000, () => r2.frame.remove());
      } }, close);
    });
  }

  // S06 create: Back returns to where the action started, still a guest, nothing lost (the Tag is offered again next time)
  const creatingTag = (e) => e.id === 'S06' && !e.p.v;
  async function cancelTag() {
    pending = null;
    A.set({ signedIn: false });
    await A.closeTask();
    await A.refreshAll();
  }

  // ---------- page setup ----------
  const W = {};
  W.page = function (e, api) {
    A = api;
    const d = e.doc, w = e.win, html = d.documentElement;
    if (e.kind === 'sheet') drag(e, '.s1-sheetwrap > .px-sheet', '.px-sheet__handle, .s1-sheet__top, .s1-fullhead', () => A.closeSheet(), '.s1-scrim');
    // capture: these run before the page's own listeners
    d.addEventListener('click', (ev) => {
      const t = ev.target;
      if (!t.closest) return;
      const navB = t.closest('[data-nav]');
      if (navB && navB.closest('.pn-cap')) { if (ev.defaultPrevented) return; ev.stopPropagation(); A.tapTab(navB.dataset.nav, e); return; }
      // a resource opens its own S32 (title and details), not the one demo resource
      const resB = ['S30', 'S31', 'S14'].includes(e.id) && t.closest('[data-res]');
      if (resB) {
        const all = Object.values(w.PlixData.sets.demo.explore).flat().concat((w.S2D && w.S2D.sets.demo.results) || []);
        const label = resB.getAttribute('aria-label') || '';
        const r = resB.dataset.res ? all.find((x) => x.id === resB.dataset.res) : all.find((x) => label.startsWith(`${x.title}, `));
        if (r) { ev.stopPropagation(); A.route('S32', { res: r.id }, e); return; }
      }
      const fab = t.closest('[data-fab]');
      if (fab) {
        if (['S12', 'S12f', 'T1'].includes(e.id)) { if (e.id !== 'S12') { ev.stopPropagation(); w.P.addMenu(fab, docOf(e) || {}, () => {}); } return; }
        ev.stopPropagation(); scanStart(e, 'new'); return;
      }
      const item = t.closest('.app-menu--fab .px-menu__item');
      if (item) { ev.stopPropagation(); w.P.closeMenu(); if (norm(item.textContent) === 'Scan') scanStart(e, 'add'); else importStart(e, 'add'); return; }
      const a = t.closest('a[href^="#"]');
      if (a) { ev.preventDefault(); if (a.getAttribute('href') === '#points') { A.closeAll().then(() => A.route('S51', {}, A.current())); } else stub(e, norm(a.textContent)); return; }
      const dis = t.closest('[data-dismiss-overlay]');
      if (dis) { ev.stopPropagation(); if (ev.target === dis || dis.tagName === 'BUTTON') dismissOverlay(e); return; }
      const pub = t.closest('[data-publish]');
      if (pub && e.id === 'S12') { ev.stopPropagation(); publishStart(e); return; }
      // slice-1 frames have no handlers of their own: back arrows and Close go back
      if (d.body.classList.contains('s1-static')) {
        const ib = t.closest('.px-iconbtn');
        if (ib && /^(Back|Close)/.test(ib.getAttribute('aria-label') || '')) { ev.stopPropagation(); if (creatingTag(e)) cancelTag(); else A.back(); return; }
        const dd = t.closest('button.px-field__box[aria-haspopup="listbox"]');
        if (dd) { ev.stopPropagation(); pickList(e, dd); return; }
      }
    }, true);
    (SETUP[e.id] || (() => {}))(e, d, w);
    void html;
  };
  function dismissOverlay(e) {
    const o = e.doc.querySelector('.app-overlay'); if (!o) return;
    o.classList.add('is-leaving');
    setTimeout(() => o.remove(), A.ms('--plix-motion-sheet-exit-duration') + 30);
  }
  W.revealed = function (e) { (REVEAL[e.id] || (() => {}))(e, e.doc, e.win); };
  // Back: a page's own overlay (pick list, menu, dialog, sheet, moment) closes first
  W.back = function (e) {
    if (!e || !e.doc) return false;
    if (creatingTag(e)) { cancelTag(); return true; }
    if (e.closeOverlay) { e.closeOverlay(); return true; }
    if (e.doc.querySelector('.app-menu') && e.win.P && e.win.P.closeMenu) { e.win.P.closeMenu(); return true; }
    if (e.doc.querySelector('.app-overlay')) {
      if (e.id === 'S41') { e.doc.querySelector('.app-overlay [data-no]')?.click(); return true; }
      dismissOverlay(e); return true;
    }
    return false;
  };
  const HOSTS = new Set(['S10-folder', 'S11-dialogs', 'S12-add', 'S12-more', 'S12-move', 'S32-share', 'S34', 'S42', 'S43']);
  W.route = function (id, p, from) {
    if (HOSTS.has(id)) {
      if (id === 'S11-dialogs') folderDialog(from, p.v || 'delete');
      else if (id === 'S10-folder') newFolder(from);
      else if (id === 'S12-more') moreAction(from, 'Rename');
      else if (id === 'S12-move') moveNew(from);
      else if (id === 'S32-share') shareMenu(from);
      else if (id === 'S34') reportStart(from, false, p.v ? { v: p.v } : {});
      else if (id === 'S42') sendStart(from, false);
      return true;
    }
    if (id === 'S20') { scanStart(from, 'new'); return true; }
    if (id === 'S22') { importStart(from, 'new'); return true; }
    if (id === 'S30' && from && from.id === 'S63') { accountDeleted(); return true; }
    if (id === 'S62i' && p.v === 'changed') A.set({ appIcon: (from && from.p && from.p.icon) || 'blep' });
    if (id === 'T3' && p.v === 'share') return false;
    return false;
  };
  function moveNew(e) {
    return host('S12-move', e.id === 'S12' ? { doc: e.p.doc || 'one' } : {}, e, (res, layer, close) => {
      const mv = byText(layer, '.px-btn', 'Move');
      layer.addEventListener('change', () => { mv.disabled = !layer.querySelector('.px-check__input:checked'); });
      dialogActions(layer, { Move: async () => {
        close(); await A.wait(220);
        const r2 = await A.runHost('S12-move', Object.assign({ v: 'moved' }, e.id === 'S12' ? { doc: e.p.doc || 'one' } : {}), e);
        const sb = e.doc.querySelector('.app-snack');
        sb && byText(sb, '.px-snackbar__act', 'Undo')?.addEventListener('click', () => A.swap(e, e.id, Object.fromEntries(Object.entries(e.p).filter(([k]) => k !== 'added'))));
        closeSnackLater(e, 6000, () => r2.frame.remove());
      } }, close);
    });
  }
  function shareMenu(e) {
    return host('S32-share', {}, e, (res, layer, close) => {
      const m = res.els.find((x) => x.classList.contains('s2-menu')); if (!m) return;
      const out = (ev) => { if (!m.contains(ev.target)) { e.doc.removeEventListener('pointerdown', out, true); close(); } };
      setTimeout(() => e.doc.addEventListener('pointerdown', out, true), 0);
      m.addEventListener('click', (ev) => {
        const b = ev.target.closest('.px-menu__item'); if (!b || b.getAttribute('aria-disabled') === 'true') return;
        e.doc.removeEventListener('pointerdown', out, true); close();
        if (norm(b.textContent).startsWith('Share link')) A.shareSheet('link'); else setTimeout(() => sendStart(e, false, true), 120);
      });
      m.querySelector('.px-menu__item')?.focus({ preventScroll: true });
    });
  }
  async function accountDeleted() {
    A.set({ signedIn: false, tag: null, hasDoc: false, published: false, persona: 'fresher', stage: 'started' });
    await A.refreshAll({ roots: true, tab: 'explore' });
  }

  // Sign out (UX_Flow_Audit M15, look n035): a floating white sheet anchored at the bottom: scalloped badge, title, one grey line, Keep (near-black),
  // Remove (danger text on grey), Cancel. Keep is the default. Rises on the nav-scan-fall spring, drops on sheet-exit. Styles: frame.css (.so-*).
  function signOutAsk(e) {
    const d = e.doc; if (d.querySelector('.so-ask')) return;
    const scal = 'M' + Array.from({ length: 240 }, (_, i) => { const th = 2 * Math.PI * i / 240, r = 100 * (1 + 0.06 * Math.cos(10 * th)); return `${(128 + r * Math.cos(th)).toFixed(1)},${(128 + r * Math.sin(th)).toFixed(1)}`; }).join(' L') + 'Z';
    const ov = d.createElement('div');
    ov.className = 'so-ask';
    ov.innerHTML = `<div class="so-scrim"></div><div class="so-sheet" role="dialog" aria-modal="true" aria-labelledby="so-t">
      <div class="so-badge" aria-hidden="true"><svg viewBox="0 0 256 256"><path d="${scal}" fill="var(--plix-surface-container-low)"/></svg><span>${icon(e, 'signOut')}</span></div>
      <h2 class="so-title" id="so-t">Sign out of Plix?</h2>
      <p class="so-body">Your documents can stay on this phone.</p>
      <div class="so-actions"><button type="button" class="px-btn so-btn so-btn--keep px-focusable" data-so="keep">Keep documents</button><button type="button" class="px-btn so-btn so-btn--remove px-focusable" data-so="remove">Remove them</button><button type="button" class="px-btn px-btn--text so-btn so-btn--cancel px-focusable" data-so="cancel">Cancel</button></div></div>`;
    d.body.appendChild(ov);
    let gone = false;
    const close = (now) => {
      if (gone) return; gone = true; e.closeOverlay = null;
      if (now === true) return ov.remove();
      ov.classList.add('is-leaving'); setTimeout(() => ov.remove(), A.ms('--plix-motion-sheet-exit-duration') + 30);
    };
    e.closeOverlay = close;
    ov.querySelector('.so-scrim').addEventListener('click', () => close());
    ov.addEventListener('keydown', (ev) => { if (ev.key === 'Escape') close(); });
    if (!d.__soDrag) { d.__soDrag = true; drag(e, '.so-sheet', '.so-sheet', () => { const o = d.querySelector('.so-ask'); if (o) { o.classList.add('is-leaving'); setTimeout(() => o.remove(), 230); e.closeOverlay = null; } }, '.so-scrim'); }
    ov.querySelectorAll('[data-so]').forEach((b) => b.addEventListener('click', async () => {
      const k = b.dataset.so; if (k === 'cancel') return close();
      close(true);
      A.set(k === 'remove' ? { signedIn: false, hasDoc: false } : { signedIn: false });
      await A.refreshAll({ roots: true, tab: 'me' });
    }));
    setTimeout(() => ov.querySelector('[data-so="keep"]')?.focus({ preventScroll: true }), 60);
  }

  // notes: what each page asks for that it doesn't draw itself
  // Retry on error banners, failed backups and error states: a short wait, then the error clears (offline, it says so instead)
  async function retry(e) {
    const P = e.win.P;
    if (!A.S.online) { P.snackbar('You’re offline. Try again when you’re back.'); return; }
    P.snackbar('Trying again…');
    await A.wait(800);
    const bad = [...e.doc.querySelectorAll('.px-banner--error, li.is-failed')];
    bad.forEach((x) => (x.closest('.app-banner-wrap') || x).remove());
    if (!bad.length && e.p && (e.p.state || e.p.v)) { const p = Object.assign({}, e.p); delete p.state; delete p.v; const n = await A.swap(e, e.id, p); n.win.P.snackbar('That worked.'); return; }
    P.snackbar('That worked.');
  }
  W.note = function (what, e) {
    const m = what.match(/^(.*) \((S\d+[a-z]?(?:-[a-z]+)?|SYS-[a-z]+|A\d+)(?:, reason: ([a-z ]+))?\)$/);
    const id = m ? m[2] : null, name = m ? m[1] : what;
    if (/\(S12-more\)$/.test(what)) { moreAction(e, name); return true; }
    if (what === 'Retry') { retry(e); return true; }
    if (what === 'Blocked handles') { A.route('S62b', {}, e); return true; }
    switch (id) {
      case 'S22': importStart(e, 'new'); return true;
      case 'S31': A.route('S31', {}, e); return true;
      case 'S32': A.route('S32', {}, e); return true;
      case 'S33': A.route('S33', {}, e); return true;
      case 'S11': A.route('S11', {}, e); return true;
      case 'S61': A.route('S61', {}, e); return true;
      case 'S13': A.route('S13', { doc: e.id === 'S12' ? (e.p.doc || 'one') : 'first' }, e); return true;
      case 'S02': if (name === 'Edit interests') A.route('S02', { v: 'edit' }, e); else A.task('S02', {}); return true;
      case 'S04': A.route('S04', { v: 'edit' }, e); return true;
      case 'S08': A.route('S08', { v: 'edit' }, e); return true;
      case 'S06': A.route('S06', { v: 'edit' }, e); return true;
      case 'S40': A.sheet('S40', { v: 'missing' }); return true;
      case 'S10-folder': newFolder(e); return true;
      case 'S12-move': moveNew(e); return true;
      case 'S32-share': shareMenu(e); return true;
      case 'S20': scanStart(e, 'new'); return true;
      case 'S42': sendStart(e, false); return true;
      case 'S05': {
        if (/send/i.test(name)) signInFor('send');
        else if (/publish/i.test(name)) signInFor('publish');
        else signInFor('backup');
        return true;
      }
      case 'SYS-share': A.shareSheet('card'); return true;
      default: break;
    }
    if (name === 'Publish to community') { publishStart(e); return true; }
    if (name === 'Send to a handle') { sendStart(e); return true; }
    if (/^Android share sheet/.test(what)) { A.shareSheet('card'); return true; }
    if (what === 'Android notification permission') { A.androidDialog('Allow Plix to send you notifications?', '').then(() => {}); return true; }
    if (what === 'Sign out') { signOutAsk(e); return true; }
    if (what === 'Export (S12-export)') { A.shareSheet('file'); return true; }
    stub(e, what);
    return true;
  };

  // ---------- per-screen setup (before the page shows) ----------
  const SETUP = {};
  const REVEAL = {};
  const foot = (d) => d.querySelector('.s1-foot .px-btn--filled, .s1-foot .px-btn');

  // S01 splash, C "Resolve" (n001): the system-splash frame resolves into the lockup, the lockup leaves (700 → 850 ms), then the first question
  // fades in over the bare ground (done by about 1.15 s), so logo and content are never on screen together. A tap skips: the lockup leaves from
  // wherever it is, then S02 fades in. Reduced motion: the page's own 150 ms fades, the lockup leaves at 400 ms.
  REVEAL.S01 = (e) => {
    let gone = false;
    const go = () => {
      if (gone || !e.wrap.isConnected) return; gone = true;
      const sp = e.win.S01Splash;
      (sp ? sp.leave() : Promise.resolve()).then(() => { if (e.wrap.isConnected) A.swap(e, 'S01b', {}, { fade: true }); });
    };
    e.doc.addEventListener('pointerdown', go);
    if (e.win.S01Splash) e.win.S01Splash.play({ reduce: A.reduce() }).then(go); else setTimeout(go, 900);
  };

  // S62b Blocked handles: the count is kept, so Settings shows the same number
  SETUP.S62b = (e, d, w) => {
    const rows = () => [...d.querySelectorAll('[data-blocked]')];
    const paint = () => { d.querySelector('[data-none]').hidden = rows().length > 0; };
    rows().slice(A.S.blocked ?? 2).forEach((r) => r.remove());
    paint();
    d.addEventListener('click', (ev) => {
      const b = ev.target.closest('[data-unblock]'); if (!b) return;
      b.closest('[data-blocked]').remove(); paint();
      A.set({ blocked: rows().length }); A.refreshHidden();
      w.P.snackbar(`Unblocked ${b.dataset.unblock}.`);
    });
  };

  // S22 Import: see importStart
  SETUP.S22 = (e, d) => {
    const ctx = importCtx; if (!ctx) return;
    const on = (el, fn) => el?.addEventListener('click', (ev) => { ev.stopPropagation(); fn(); });
    if (e.p.v === 'checking') {
      const t = setTimeout(() => { if (!e.wrap.isConnected) return; scanCtx = { kind: ctx.kind, from: ctx.from }; A.swap(e, 'S21', ctx.s21); }, 900);
      on(d.querySelector('[aria-label="Cancel import"]'), () => { clearTimeout(t); A.closeSheet(); });
      return;
    }
    if (e.p.v === 'password') { // Mikky 2026-11-10: ask once instead of refusing. Demo password: plix101 (shown in the stand-in picker)
      const pw = d.querySelector('[data-pw]'), f = d.querySelector('[data-f]'), err = d.querySelector('[data-e]');
      on(d.querySelector('.s1-sheet__foot .px-btn--filled'), () => { if (pw.value === 'plix101') { A.swap(e, 'S22', { v: 'checking' }); return; } f.classList.add('is-error'); err.hidden = false; });
      on(d.querySelector('.s1-sheet__foot .px-btn--text'), () => A.closeSheet());
      return;
    }
    on(d.querySelector('.s1-sheet__foot .px-btn--filled'), async () => { await A.closeSheet(); importStart(ctx.from, ctx.kind); });
    on(d.querySelector('.s1-sheet__foot .px-btn--text'), () => A.closeSheet());
  };

  // S01b intro (Mikky 2026-11-09): the page of notes bounces in and the stickers burst out of it; the text and button are there from the first frame. Get started rises S02 like the other onboarding steps.
  REVEAL.S01b = (e) => { if (e.win.S01b) e.win.S01b.play({ reduce: A.reduce() }); };
  SETUP.S01b = (e, d) => {
    let going = false;
    d.querySelector('.s1-foot .px-btn--filled')?.addEventListener('click', async () => { if (going) return; going = true; try { await A.push('S02', {}, { inLayer: true }); } finally { going = false; } });
  };

  // S02's entrance after the splash: A · Stickers land (n043, picked n046; built in Prototypes/versions/n043-s02-entrance). Plays once, on this page's first show (Back from S03 doesn't replay it; Settings' Interests doesn't play it).
  // The text and the grey cards are there from the first frame; only the stickers settle in, row by row. It uses the separate `scale`/`rotate` properties because tileKit owns the sticker's `transform`; fill backwards leaves nothing behind; taps work throughout.
  REVEAL.S02 = (e, d, w) => {
    if (e.p.v === 'edit' || A.reduce()) return;
    const css = w.getComputedStyle(d.documentElement), tok = (n) => css.getPropertyValue(`--plix-${n}`).trim(), num = (n) => parseFloat(tok(n));
    const settle = num('motion-sticker-settle-duration'), curve = tok('motion-sticker-settle-easing'), fade = num('motion-state-change-duration');
    const edge = d.querySelector('[data-fold]')?.getBoundingClientRect().bottom ?? Infinity;
    d.querySelectorAll('.s02-grid > li').forEach((li, i) => {
      if (li.getBoundingClientRect().top >= edge) return;
      const art = li.querySelector('.s02-tile__art'); if (!art) return;
      const delay = 100 + Math.floor(i / 2) * 40 + (i % 2) * 20; // no stagger token exists
      art.animate([{ scale: 1.22, rotate: '-6deg' }, { scale: 1, rotate: '0deg' }], { duration: settle, delay, easing: curve, fill: 'backwards' });
      art.animate([{ opacity: 0 }, { opacity: 1 }], { duration: fade, delay, easing: 'linear', fill: 'backwards' });
    });
  };

  // the tile's press, spread and pop springs, shared by the S02 tiles and the S03 rows
  function tileKit(e, d, artSel, inkSel) {
    return (() => {
      const css = e.win.getComputedStyle(d.documentElement), num = (n) => parseFloat(css.getPropertyValue(`--plix-${n}`));
      const cfg = (name) => { const r = num(`spring-${name}-response`) / 1000, z = num(`spring-${name}-damping`); return { w: (2 * Math.PI) / r, z }; };
      const live = new Set(); let raf = 0, last = 0;
      const frame = (t) => {
        let dt = Math.min((t - last) / 1000, 1 / 20); last = t;
        while (dt > 0) { const h = Math.min(dt, 1 / 240); dt -= h; live.forEach((s) => { s.v += (-s.c.w * s.c.w * (s.x - s.goal) - 2 * s.c.z * s.c.w * s.v) * h; s.x += s.v * h; }); }
        live.forEach((s) => { if (Math.abs(s.x - s.goal) < s.eps && Math.abs(s.v) < s.eps * 10) { s.x = s.goal; s.v = 0; live.delete(s); s.el.style.transform = ''; } else s.el.style.transform = s.fmt(s.x); });
        raf = live.size ? e.win.requestAnimationFrame(frame) : 0;
      };
      const spring = (el, x, eps, fmt) => {
        const s = { el, x, v: 0, goal: x, eps, fmt, c: cfg('nav-lens-lead') };
        const run = () => { live.add(s); if (!raf) { last = e.win.performance.now(); raf = e.win.requestAnimationFrame(frame); } };
        s.to = (goal, name) => { s.goal = goal; s.c = cfg(name); run(); };
        s.kick = (peak, name) => { s.c = cfg(name); s.goal = 0; const { w, z } = s.c, q = Math.sqrt(1 - z * z); s.v = peak * w * Math.exp(z * w * Math.atan2(q, z) / (w * q)); run(); };
        return s;
      };
      const reduced = () => e.win.matchMedia('(prefers-reduced-motion: reduce)').matches;
      const PRESS = num('nav-capsule-press-scale'), HOLD = num('duration-instant'), POP = num('page-grid-drag-scale') - 1;
      const parts = new WeakMap();
      const of = (t, startOn) => {
        if (!parts.has(t)) parts.set(t, {
          card: spring(t, 1, 0.0005, (x) => `scale(${x})`),
          art: spring(t.querySelector(artSel), 0, 0.0005, (x) => `scale(${1 + x})`),
          ink: spring(t.querySelector(inkSel), (startOn !== undefined ? startOn : t.getAttribute('aria-pressed') === 'true') ? 1 : 0, 0.001, (x) => `scale(${x})`),
          downAt: 0, timer: 0,
        });
        return parts.get(t);
      };
      const press = (t) => { if (reduced() || t.getAttribute('aria-disabled') === 'true') return; const m = of(t); clearTimeout(m.timer); m.downAt = e.win.performance.now(); m.card.to(PRESS, 'nav-lens-lead'); };
      const release = (t) => { if (reduced()) return; const m = of(t); if (!m.downAt) return; const wait = Math.max(0, HOLD - (e.win.performance.now() - m.downAt)); m.downAt = 0; clearTimeout(m.timer); m.timer = setTimeout(() => m.card.to(1, 'nav-bar-bob'), wait); };
      const play = (t, chosen) => { if (reduced()) return; const m = of(t); m.ink.to(chosen ? 1 : 0, 'nav-scan-fall'); m.art.kick(chosen ? POP : -POP, 'nav-scan-squash'); };
      return { of, press, release, play };
    })();
  }

  // S02 what are you studying (B+ "Grid with art", n002-s02): tap tiles to pick up to 3, search filters the tiles live (art kept), Skip or Continue
  // The page draws; this keeps { picks, query } and asks the page to redraw (S02.update moves the same tiles, so no sticker repaints).
  SETUP.S02 = (e, d) => {
    const edit = e.p.v === 'edit', V = e.win.S02; if (!V) return;
    const st = { picks: [...V.picks], query: V.query };
    const btn = d.querySelector('.s1-foot .px-btn--filled'), inp = d.querySelector('.s02-search input'), field = d.querySelector('.s02-search .px-search');
    const draw = () => { V.update(st); field?.classList.toggle('is-focus', d.activeElement === inp); };
    // every sticker file, fetched once up front (hundreds of programmes share 48 files), so search results never arrive without their art
    V.artSrcs.forEach((src) => { const i = new e.win.Image(); i.decoding = 'async'; i.src = src; });
    // The tile's tap (C · Warm cards, n016 + n018, picked n019; built in Prototypes/versions/n016-s02-selected). Press gives, the near-black spreads out of the sticker and the sticker pops; deselect runs back.
    // Interruptible springs from the DS response / damping tokens. Transform only (opacity is in s1.css); each spring clears its inline transform on settle, so s1.css holds the end states. Remove animations: none of this runs.
    const tileMotion = tileKit(e, d, '.s02-tile__art', '.s02-tile__ink');
    d.addEventListener('pointerdown', (ev) => {
      const t = ev.target.closest('[data-pick]'); if (!t) return;
      tileMotion.press(t);
      const up = () => { tileMotion.release(t); ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.removeEventListener(n, up)); };
      ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.addEventListener(n, up));
    });
    d.addEventListener('click', (ev) => {
      // no match: "Add ..." makes what they typed one of the 3 picks, then the search clears so the new tile shows, selected
      const add = ev.target.closest('[data-add]');
      if (add) {
        st.picks = [add.dataset.add];
        inp.value = ''; st.query = ''; draw();
        return;
      }
      const t = ev.target.closest('[data-pick]'); if (!t) return;
      const s = t.dataset.pick;
      tileMotion.of(t); // read the tile's state before the redraw changes it
      if (ev.detail === 0) { tileMotion.press(t); tileMotion.release(t); } // keyboard: there was no pointer press
      const was = st.picks.includes(s);
      // one course only (Mikky 2026-11-09): a new tap moves the pick, the old tile runs back
      const prev = !was && st.picks[0] ? d.querySelector(`[data-pick="${CSS.escape(st.picks[0])}"]`) : null;
      if (prev) tileMotion.of(prev);
      st.picks = was ? [] : [s];
      draw();
      tileMotion.play(t, !was);
      if (prev) tileMotion.play(prev, false);
    });
    if (inp) {
      inp.addEventListener('input', () => { st.query = inp.value; draw(); });
      inp.addEventListener('focus', draw); inp.addEventListener('blur', draw);
      inp.addEventListener('keydown', (ev) => { if (ev.key === 'Escape' && inp.value) { inp.value = ''; st.query = ''; draw(); } });
      d.querySelector('.s02-search .px-search__clear')?.addEventListener('click', () => { inp.value = ''; st.query = ''; inp.focus(); draw(); });
    }
    let going = false; // one push, however fast the second tap
    const next = async () => { if (going) return; going = true; ob.subjects = [...st.picks]; try { await A.push('S03', {}, { inLayer: true }); } finally { going = false; } };
    d.querySelector('.s02-skip')?.addEventListener('click', next);
    btn.addEventListener('click', () => { if (!st.picks.length) return; if (edit) { ob.subjects = [...st.picks]; A.back(); } else next(); });
    draw();
  };

  // S03 what are you looking for (bento, n023): tiles toggle, Continue when one is picked. Same press, spreading dark and sticker pop as S02 (tileKit). Back (top-left) is the generic s1-static back; Skip and Continue sit in the footer
  SETUP.S03 = (e, d) => {
    const edit = e.p.v === 'edit';
    const btn = d.querySelector('.s1-foot .px-btn--filled'); // Continue (Skip is the footer's first button now)
    const tiles = () => [...d.querySelectorAll('.s03-tile')];
    const chosen = () => tiles().filter((t) => t.getAttribute('aria-pressed') === 'true');
    const paint = () => { btn.disabled = !chosen().length; };
    const motion = tileKit(e, d, '.s03-tile__art', '.s03-tile__ink');
    d.addEventListener('pointerdown', (ev) => {
      const t = ev.target.closest('.s03-tile'); if (!t) return;
      motion.press(t);
      const up = () => { motion.release(t); ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.removeEventListener(n, up)); };
      ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => t.addEventListener(n, up));
    });
    d.addEventListener('click', (ev) => {
      const t = ev.target.closest('.s03-tile'); if (!t) return;
      const on = t.getAttribute('aria-pressed') !== 'true';
      motion.of(t); // read the tile's state before it changes
      if (ev.detail === 0) { motion.press(t); motion.release(t); } // keyboard: there was no pointer press
      t.setAttribute('aria-pressed', on);
      motion.play(t, on);
      paint();
    });
    const next = async () => { ob.looking = chosen().map((t) => t.dataset.look); await A.push('S04', {}, { inLayer: true }); };
    d.querySelector('.s1-foot .s1-skip')?.addEventListener('click', next); // Skip bottom-left, as S02 (PM 2026-11-08)
    btn.addEventListener('click', () => { if (edit) A.back(); else next(); });
    paint();
  };

  // S04 which university, C "Search first" (n006-s04): the whole list under the search, typing narrows it in place (short names and cities match),
  // a pick stays selected in place (no confirm row, PM 2026-11-08). The page draws and animates (window.S04); this keeps { q, picked }.
  // The A–Z rail (B "Magnifier", n012) is the page's own: every V.update re-syncs it, so it hides while results show and comes back when the search is
  // cleared; scrubbing only scrolls, so the pick stays. Here a scrub also puts the keyboard away.
  // Continue ends onboarding; Skip ends it unanswered. The pick is kept for the session (ob.uni), so coming back to S04 shows it.
  SETUP.S04 = (e, d) => {
    const edit = e.p.v === 'edit', V = e.win.S04; if (!V) return;
    const btn = d.querySelector('.s1-foot .px-btn--filled'), inp = d.querySelector('.s04-stick input'), field = d.querySelector('.s04-stick .px-search');
    const st = { q: V.q, picked: V.picked, offline: V.offline };
    const rowMotion = tileKit(e, d, '.s04-mono', '.s04-ink');
    d.addEventListener('pointerdown', (ev) => {
      const r = ev.target.closest('#s04-list .s04-row'); if (!r || r.classList.contains('is-selected')) return;
      rowMotion.press(r);
      const up = () => { rowMotion.release(r); ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => r.removeEventListener(n, up)); };
      ['pointerup', 'pointercancel', 'pointerleave'].forEach((n) => r.addEventListener(n, up));
    });
    if (ob.uniPick) { st.picked = ob.uniPick; V.update(st); }
    const save = () => { ob.uniPick = st.picked; ob.uni = !st.picked ? null : st.picked.custom || V.uById(st.picked.id).name; };
    const focus = () => field?.classList.toggle('is-focus', d.activeElement === inp);
    if (inp) {
      inp.addEventListener('input', () => { st.q = inp.value; V.update(st, { flip: true }); });
      inp.addEventListener('focus', focus); inp.addEventListener('blur', focus);
      inp.addEventListener('keydown', (ev) => { if (ev.key === 'Enter') inp.blur(); if (ev.key === 'Escape' && inp.value) { inp.value = ''; st.q = ''; V.update(st, { flip: true }); } });
      d.querySelector('.s04-stick .px-search__clear')?.addEventListener('click', () => { inp.value = ''; st.q = ''; inp.focus(); V.update(st, { flip: true }); });
      focus();
    }
    d.addEventListener('click', (ev) => {
      const r = ev.target.closest('#s04-list [data-id], #s04-list [data-custom]');
      if (r) {
        const item = r.dataset.id ? { id: r.dataset.id } : { custom: r.dataset.custom };
        if (V.same(st.picked, item)) return; // already the pick: nothing moves
        if (d.activeElement === inp) inp.blur(); // picking puts the keyboard away
        const prev = d.querySelector('#s04-list .s04-row.is-selected'), prevId = prev && (prev.dataset.id || prev.dataset.custom);
        st.picked = item; save(); V.rise(st, r);
        // the shared tile motion: the new pick's dark spreads from its crest, the old pick's collapses back into it (rows re-draw, so each is found again by its id)
        const rowOf = (el) => el && (el.dataset.id ? d.querySelector(`#s04-list [data-id="${el.dataset.id}"]`) : d.querySelector('#s04-list [data-custom]'));
        const nr = rowOf(r);
        if (nr) rowMotion.of(nr, false); // starts from nothing, so the spread is seen
        if (nr) rowMotion.play(nr, true);
        const pr = prev && prevId !== (r.dataset.id || r.dataset.custom) ? rowOf(prev) : null;
        if (pr) { pr.classList.add('is-selected'); rowMotion.of(pr, true); pr.classList.remove('is-selected'); rowMotion.play(pr, false); }
        return;
      }
      if (ev.target.closest('.s04-clear')) { st.picked = null; save(); V.unpick(st); }
    });
    // scrolling the list puts the keyboard away (Android and iOS keyboard dismiss on drag)
    const sc = d.querySelector('.s1-scroll');
    const dismiss = () => { if (d.activeElement === inp) inp.blur(); };
    sc?.addEventListener('touchmove', dismiss, { passive: true });
    V.rail?.el.addEventListener('pointerdown', dismiss); // the rail prevents the press's default (no focus change), so blur the field here
    let going = false; // one finish, however fast the second tap
    // myUni is 'full name|short name', because results carry either form; only an answered university takes its filter chip away (S31)
    const remember = () => A.set({ myUni: ob.uni ? `${ob.uni}|${st.picked && st.picked.id ? V.uById(st.picked.id).s : ''}` : null });
    const finish = async (answered) => {
      if (going) return; going = true;
      try {
        if (edit) { save(); remember(); return A.back(); }
        if (answered) { save(); remember(); } else A.set({ myUni: null });
        ob.uniAnswered = answered;
        if (ob.levelSync) ob.levelSync(); // a page preloaded before the pick still opens on the right capsule
        await A.push('S08', {}, { inLayer: true }); // S08 what level, on Continue and on Skip; it ends onboarding
      } finally { going = false; }
    };
    d.querySelector('.s1-foot .s1-skip')?.addEventListener('click', () => finish(false));
    btn.addEventListener('click', () => { if (st.picked) finish(true); });
    if (!edit && A.S.stage === 'new' && !A.S.welcomeSeen) setTimeout(() => A.preload('S08'), 600); // ready before Continue, so the rise isn't held up
  };

  // the end of onboarding, from S08's Continue or Skip: the unboxing on a first run, otherwise straight to Explore
  let obGoing = false;
  async function obFinish(answered) {
    if (obGoing) return; obGoing = true;
    try {
      if (answered) A.set({ answered: true });
      if (A.S.stage === 'new') { A.set({ stage: 'started' }); ob.firstRun = true; } // first run only (Back from the unboxing and Continue plays it again)
      if (ob.firstRun && !A.S.welcomeSeen) { // S07: the unboxing, then Explore (SETUP.S07 does what the lines below do)
        if (A.S.answered) A.preload('S30'); // Explore with the answers, ready behind the unboxing
        await A.push('S07', {}, { inLayer: true });
        return;
      }
      const ex = A.tabs.explore[0];
      if (ex && answered) await A.swap(ex, 'S30', {});
      await A.closeTask({ fade: true });
      if (A.tab !== 'explore' && A.layers.length === 0 && ob.fromCard !== true) await A.switchTab('explore');
    } finally { obGoing = false; }
  }

  // the Level tile in Me shows the saved answer: on the page's first load, and on the live page after onboarding or an edit (no reload, so nothing flickers)
  const paintLevel = (d) => { const w = d && (d.ownerDocument || d).defaultView; if (w && w.S60Level) w.S60Level(A.S.myLevel && A.S.myLevel.label); };
  SETUP.S60 = (e, d) => paintLevel(d);

  // S08 what level (Mikky 2026-11-09): a drag dial (inspired by Pinterest pin 112097478221225231, sent by Mikky, creator not confirmed; see S08-level/dial.js), or a typed answer under Mine's different. The page draws; this keeps { scheme, i, custom, other } and saves it in ob, so Back shows it.
  // i stays null until the dial is touched, which keeps Continue off. From Settings (v=edit) it saves and goes back, with no unboxing.
  SETUP.S08 = (e, d) => {
    const edit = e.p.v === 'edit', V = e.win.S08; if (!V || !V.dial) return;
    const btn = d.querySelector('.s1-foot .px-btn--filled'), inp = d.querySelector('.s08-typed input');
    const uniName = () => (A.S.myUni || '').split('|')[0];
    const saved = ob.levelPick || (A.S.myLevel && A.S.myLevel.pick);
    const st = saved ? { ...saved } : { ...V.st0, scheme: V.schemeFor(uniName()) };
    const name = () => (st.other ? st.custom.trim() : st.i === null ? '' : V.label(st));
    const apply = (o) => { V.paint(st, o); ob.level = name() || null; ob.levelPick = { ...st }; };
    V.dial.seat(st.i === null ? V.MIDDLE : st.i, st.i !== null);
    V.paint(st);
    // semantic haptic reorder-slot (tick; Flutter selectionClick). The web has no tick, so the prototype uses the shortest vibrate Android honours; iOS Safari has no vibrate at all.
    const tick = () => { try { if (e.win.navigator.vibrate) e.win.navigator.vibrate(8); } catch (err) { /* no haptics here */ } };
    V.dial.onTickHook = tick;
    if (!edit) ob.levelSync = () => { if (!ob.levelPick || (ob.levelPick.i === null && !ob.levelPick.custom)) { st.scheme = V.schemeFor(uniName()); V.paint(st); } };
    V.onPick = (i) => { st.i = i; apply(); };
    d.addEventListener('click', (ev) => {
      const seg = ev.target.closest('.s08-seg .px-seg__opt');
      if (seg) { if (seg.dataset.scheme !== st.scheme) { st.scheme = seg.dataset.scheme; apply(); } return; } // the dial stays on the same position: 300 is Part 3
      if (ev.target.closest('.s08-alt')) { st.other = !st.other; apply({ focus: st.other }); if (!st.other && d.activeElement === inp) inp.blur(); }
    });
    inp.addEventListener('input', () => { st.custom = inp.value; apply(); });
    inp.addEventListener('keydown', (ev) => { if (ev.key === 'Enter') inp.blur(); });
    let going = false;
    const finish = async (answered) => {
      if (going) return; going = true;
      try {
        A.set({ myLevel: answered ? { label: name(), pick: { ...st } } : null });
        Object.values(A.tabs).flat().forEach((x) => { if (x.id === 'S30' && x.doc) paintWall(x.doc); });
        paintLevel(A.tabs.me[0] && A.tabs.me[0].doc);
        if (edit) { await A.back(); return; }
        await obFinish(!!ob.uniAnswered || answered);
      } finally { going = false; }
    };
    d.querySelector('.s1-foot .s1-skip')?.addEventListener('click', () => finish(false));
    btn.addEventListener('click', () => { if (name()) finish(true); });
    if (!edit && A.S.stage === 'new' && !A.S.welcomeSeen) setTimeout(() => A.preload('S07'), 600); // ready before Continue, so the rise isn't held up
  };

  // S07 Welcome to Plix (n031): the first-run unboxing between S04 and Explore. The page plays itself; Skip and Start exploring land here. Seen is saved in plix-proto-v1, so Start over wipes it.
  SETUP.S07 = (e) => {
    const page = e.win.__welcome; if (!page) return;
    let going = false;
    page.onDone = async () => {
      if (going) return; going = true;
      try {
        A.set({ welcomeSeen: true });
        try { sessionStorage.removeItem('plix-bench-route'); } catch (err) { /* no storage */ } // a route the bench saved while this was up must not bring it back
        const ex = A.tabs.explore[0];
        if (ex && ex.url !== A.url('S30', {})) await A.swap(ex, 'S30', {}); // the answers show on Explore (also after a bench reload on this screen)
        await A.closeTask({ fade: true });
        if (A.tab !== 'explore' && A.layers.length === 0 && ob.fromCard !== true) await A.switchTab('explore');
      } finally { going = false; }
    };
  };
  REVEAL.S07 = (e) => { e.win.__welcome?.start(); }; // the tab's idle tug starts once it's on screen, not while it's preloading

  // S05 sign-in sheet
  SETUP.S05 = (e, d, w) => {
    const $ = (s) => d.querySelector(s);
    byText(d, '.px-btn', 'Not now')?.addEventListener('click', () => { pending = null; A.closeSheet(); });
    const through = async (ask) => {
      await A.closeSheet();
      const ok = await ask();
      if (ok) afterSignIn(); else pending = null;
    };
    byText(d, '.px-btn', 'Continue with Google')?.addEventListener('click', () => through(A.google));
    byText(d, '.px-btn', 'Continue with Apple')?.addEventListener('click', () => through(A.apple));

    // email and password: the same sheet changes step and resizes, it doesn't open another one. Stand-in: any valid email and password goes through, nothing is sent or kept.
    const form = $('.s05-email'); if (!form) return;
    const sheet = $('.px-sheet'), ways = $('.s05-ways'), eh = $('.s05-eh');
    const wayHead = [...d.querySelectorAll('.s1-sheet__top > :not(.px-sheet__handle, .s05-eh)')];
    const mail = $('[data-mail]'), pass = $('[data-pass]'), show = $('[data-show]'), go = $('[data-go]'), help = $('[data-pass-help]'), note = $('[data-note]'), forgot = $('[data-forgot]'), mode = $('[data-mode]'), title = $('[data-email-title]');
    let creating = false, moving = null;
    const emailOk = () => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(mail.value.trim());
    const check = () => { go.disabled = !(emailOk() && pass.value.length >= (creating ? 8 : 1)); };
    const say = (t) => { note.textContent = t; note.hidden = !t; };
    // resize from the old height to the new one while the new step fades in
    const change = (apply, fresh) => {
      const css = w.getComputedStyle(d.documentElement);
      const from = sheet.getBoundingClientRect().height;
      moving?.cancel();
      apply();
      if (A.reduce()) return;
      const to = sheet.getBoundingClientRect().height;
      sheet.style.overflow = 'hidden';
      moving = sheet.animate([{ height: `${from}px` }, { height: `${to}px` }], { duration: parseFloat(css.getPropertyValue('--plix-motion-tab-switch-duration')), easing: css.getPropertyValue('--plix-ease-standard').trim() });
      moving.onfinish = () => { sheet.style.overflow = ''; moving = null; };
      moving.oncancel = () => { sheet.style.overflow = ''; };
      fresh.forEach((el) => el.animate([{ opacity: 0 }, { opacity: 1 }], { duration: parseFloat(css.getPropertyValue('--plix-motion-state-change-duration')), easing: 'linear' }));
    };
    const step = (email) => change(() => {
      ways.hidden = email; wayHead.forEach((n) => { n.hidden = email; });
      form.hidden = !email; eh.hidden = !email;
    }, email ? [form, eh] : [ways, ...wayHead]);
    $('.s05-mailbtn')?.addEventListener('click', () => { step(true); mail.focus({ preventScroll: true }); });
    $('.s05-back')?.addEventListener('click', () => { step(false); $('.s05-mailbtn')?.focus({ preventScroll: true }); });
    const setMode = (c) => change(() => {
      creating = c; say('');
      title.textContent = c ? 'Create your account' : 'Sign in with email';
      go.textContent = c ? 'Create account' : 'Sign in';
      mode.textContent = c ? 'I already have an account' : 'Create account';
      forgot.hidden = c; help.hidden = !c;
      pass.autocomplete = c ? 'new-password' : 'current-password';
      pass.placeholder = c ? 'Choose a password' : 'Your password';
      check();
    }, [help]);
    mode.addEventListener('click', () => setMode(!creating));
    forgot.addEventListener('click', () => {
      if (emailOk()) { say(`We sent a reset link to ${mail.value.trim()}.`); return; }
      say('Enter your email first.'); mail.focus({ preventScroll: true });
    });
    show.addEventListener('click', () => {
      const on = pass.type === 'password';
      pass.type = on ? 'text' : 'password'; show.textContent = on ? 'Hide' : 'Show'; show.setAttribute('aria-pressed', String(on));
    });
    [mail, pass].forEach((i) => i.addEventListener('input', () => { say(''); check(); }));
    form.addEventListener('submit', async (ev) => {
      ev.preventDefault();
      if (go.disabled) return;
      go.disabled = true; go.innerHTML = '<span class="px-spin" aria-hidden="true"></span>'; go.setAttribute('aria-label', 'Signing in');
      await new Promise((r) => w.setTimeout(r, 700));
      await A.closeSheet();
      afterSignIn();
    });
  };

  // S06 create (or edit) your Tag: the preview follows the handle, colour and emoji
  const TAKEN = ['tolu', 'ade', 'kemi', 'plix'];
  SETUP.S06 = (e, d, w) => {
    if (e.p.v === 'moment') return;
    const edit = e.p.v === 'edit';
    const inp = d.querySelector('.px-field__box input'), field = inp.closest('.px-field'), helper = d.getElementById('handle-h');
    const btn = foot(d), prev = d.querySelector('.s1-tagpreview .px-tag');
    let checkT = 0, ok = true;
    const tagNow = () => ({ h: `@${inp.value}`, t: d.querySelector('.px-swatch[aria-checked="true"]').dataset.tag, e: norm(d.querySelector('.px-emoji[aria-checked="true"]').textContent) });
    const preview = () => {
      const t = tagNow();
      prev.dataset.tag = t.t;
      prev.querySelector('.px-tag__emoji').textContent = t.e;
      prev.querySelector('.px-tag__h').textContent = t.h;
      prev.setAttribute('aria-label', `${t.h}, ${t.t[0].toUpperCase() + t.t.slice(1)} Tag`);
    };
    const setHelper = (cls, ic, html, spin) => {
      field.classList.remove('is-success', 'is-error'); if (cls) field.classList.add(cls);
      helper.innerHTML = `${spin ? '<span class="px-spinner" aria-hidden="true"></span>' : ic ? icon(e, ic) : ''}<span>${html}</span>`;
    };
    const sugs = (h) => {
      d.querySelector('.s1-sugs')?.remove();
      if (!h) return;
      const box = d.createElement('div'); box.className = 's1-sugs'; box.setAttribute('role', 'group'); box.setAttribute('aria-label', 'Suggested handles');
      box.innerHTML = [`${h}_b`, `${h}2`, `${h}_a`].map((x) => `<button type="button" class="px-chip px-sl px-focusable" aria-pressed="false"><span dir="auto">@${esc(x)}</span></button>`).join('');
      field.after(box);
    };
    const check = () => {
      const h = inp.value; ok = false; btn.disabled = true; clearTimeout(checkT); sugs(null);
      if (h.length < 3) { setHelper('', '', 'Your handle. People find you by it.'); preview(); return; }
      if (edit && h === (A.S.tag ? A.S.tag.h.slice(1) : 'tolu')) { setHelper('', '', 'Your handle. People find you by it.'); ok = true; btn.disabled = false; preview(); return; }
      setHelper('', '', `Checking @${esc(h)}…`, true);
      checkT = setTimeout(() => {
        if (TAKEN.includes(h)) { setHelper('is-error', 'warnCircle', `@${esc(h)} is taken. Try @${esc(h)}_b or @${esc(h)}2.`); sugs(h); return; }
        setHelper('is-success', 'checkCircle', `<span class="s1-ok">@${esc(h)} is yours.</span>`); ok = true; btn.disabled = false;
      }, 450);
      preview();
    };
    if (!edit) inp.value = '';
    inp.setAttribute('autocapitalize', 'none'); inp.setAttribute('autocorrect', 'off'); inp.setAttribute('spellcheck', 'false'); inp.setAttribute('enterkeyhint', 'done'); inp.maxLength = 24;
    inp.addEventListener('input', () => { const v = inp.value.toLowerCase().replace(/[^a-z0-9_]/g, ''); if (v !== inp.value) inp.value = v; check(); });
    d.addEventListener('click', (ev) => {
      const sw = ev.target.closest('.px-swatch'), em = ev.target.closest('.px-emoji'), sg = ev.target.closest('.s1-sugs .px-chip');
      if (sw) { d.querySelectorAll('.px-swatch').forEach((x) => x.setAttribute('aria-checked', x === sw)); preview(); }
      if (em) { d.querySelectorAll('.px-emoji').forEach((x) => x.setAttribute('aria-checked', x === em)); preview(); }
      if (sg) { inp.value = norm(sg.textContent).slice(1); check(); }
    });
    if (!edit) { setHelper('', '', 'Your handle. People find you by it.'); btn.disabled = true; preview(); }
    btn.addEventListener('click', async () => {
      if (!ok) return;
      A.set({ tag: tagNow(), signedIn: true });
      if (edit) { await A.back(); await A.refreshAll(); return; }
      await A.refreshAll({ keepLayers: true });
      await A.swap(e, 'S06', { v: 'moment' }, { fade: true });
    });
    void w;
  };
  REVEAL.S06 = (e, d) => {
    if (e.p.v !== 'moment') return;
    let done = false;
    const go = async () => { if (done || !e.wrap.isConnected) return; done = true; await A.closeTask({ fade: true }); resume(); };
    d.addEventListener('click', go);
    setTimeout(go, 1600 + A.ms('--plix-motion-sticker-settle-duration'));
  };

  // S12 (slice 0) and the first document (slice 1)
  const docButtons = (e, d) => {
    d.addEventListener('click', (ev) => {
      const b = ev.target.closest('button'); if (!b) return;
      const l = b.getAttribute('aria-label') || norm(b.textContent);
      if (l === 'Publish to community') { ev.stopPropagation(); publishStart(e); }
      else if (l === 'Send to a handle') { ev.stopPropagation(); sendStart(e); }
      else if (l === 'More options') { ev.stopPropagation(); e.win.P.moreMenu(b, docOf(e) || { title: 'MTH 101 notes', status: A.S.published ? 'live' : null }); }
      else if (l === 'Edit pages') { ev.stopPropagation(); A.route('S13', { doc: 'first' }, e); }
      else if (b.classList.contains('px-page')) { ev.stopPropagation(); A.route('S33', {}, e); }
      else if (b.classList.contains('px-snackbar__act')) {
        ev.stopPropagation();
        if (l === 'Undo') undoFirst(e);
        else if (l === 'Move…') { e.win.P.closeSnack(); moveNew(e); }
        else e.win.P.closeSnack();
      }
    }, true);
  };
  SETUP.S12f = docButtons;
  // T1 (the first scan, and "Add pages" on the first document): the static "Added N pages" snackbar becomes B "Counted in" (pages-added, Mikky's pick), run by S12-document/added.js.
  // The pages are the frame's own tiles; Undo and Move… do what the snackbar's did (undoFirst, moveNew).
  SETUP.T1 = (e, d, w) => {
    docButtons(e, d);
    const snack = d.querySelector('.app-snack'); if (!snack) return;
    const labels = [...snack.querySelectorAll('.px-snackbar__act')].map((b) => norm(b.textContent));
    const tiles = [...d.querySelectorAll('.px-page.is-fresh')];
    snack.remove(); d.body.classList.remove('has-snack');
    const base = new URL('../UI_Screens/S12-document/', location.href);
    const css = d.createElement('link'); css.rel = 'stylesheet'; css.href = new URL('added.css', base).href; d.head.appendChild(css);
    const js = d.createElement('script'); js.src = new URL('added.js', base).href;
    js.onload = () => w.PlixAdded.show({ tiles, move: labels.includes('Move…'), onUndo: () => undoFirst(e), onMove: () => moveNew(e) });
    d.head.appendChild(js);
  };
  async function undoFirst(e) {
    e.win.P.closeSnack();
    if (e.p.v === 'first') {
      A.set({ hasDoc: false });
      const root = A.tabs.library[0];
      await A.swap(root, 'S10', {});
      await A.pop();
      await A.switchTab('explore');
      return;
    }
    await A.swap(e, 'S12f', {});
  }
  REVEAL.T1 = (e, d) => {
    setTimeout(() => d.querySelectorAll('.is-fresh').forEach((x) => x.classList.add('is-fading')), 1500);
    closeSnackLater(e, 6400, () => { if (e.p.v === 'first' && e.wrap.isConnected) A.swap(e, 'S12f', {}); }); // after the bar's 6 s hold and exit
  };
  REVEAL.S12f = (e) => { if (e.doc.querySelector('.app-snack')) closeSnackLater(e, 6000); };

  // S13 edit pages: select, rotate, delete (with Undo)
  SETUP.S13 = (e, d, w) => {
    const tools = () => d.querySelector('.tools');
    const sel = () => [...d.querySelectorAll('.px-page.is-selected')];
    const paint = () => {
      const n = sel().length, t = tools(); if (!t) return;
      const c = t.querySelector('.tools__n'); c.textContent = n ? `${w.P.num(n)} selected` : 'Nothing selected'; c.classList.toggle('muted', !n);
      t.querySelectorAll('.px-btn').forEach((b) => { b.disabled = !n; });
    };
    const renum = () => d.querySelectorAll('.px-page').forEach((p, i) => { const n = p.querySelector('.px-page__n'); if (n) n.textContent = w.P.num(i + 1); });
    d.addEventListener('click', (ev) => {
      if (ev.target.closest('.px-page')) setTimeout(paint, 0);
      const b = ev.target.closest('.tools .px-btn'); if (!b) return;
      const pages = sel();
      if (b.hasAttribute('data-del')) {
        const marks = pages.map((p) => ({ p, next: p.nextSibling, parent: p.parentNode }));
        pages.forEach((p) => p.remove()); renum(); paint();
        w.P.snackbar(`Deleted ${w.P.pages(pages.length)}`, [{ label: 'Undo', run: () => { marks.reverse().forEach((m) => m.parent.insertBefore(m.p, m.next)); renum(); paint(); } }]);
      } else pages.forEach((p) => p.classList.toggle('is-rot'));
    });
    setTimeout(paint, 0);
  };

  // S21 save sheet (A · The pile): the page plays the finish (the fan squares up, the tick lands), then says so; the save is exactly the old one.
  // Folder and Subject are the live pick lists (pickList, above); Save to and Quality are the page's own.
  SETUP.S21 = (e, d) => {
    d.addEventListener('plix-s21-save', () => saveScan(e), { once: true });
  };

  // S40 publish: type chips, the rights tick enables Publish
  SETUP.S40 = (e, d) => {
    { // starts on the university they told us in onboarding
      const mine = (A.S.myUni || '').split('|')[0];
      const v = [...d.querySelectorAll('.px-field')].find((f) => norm(f.querySelector('.px-field__label')?.childNodes[0]?.textContent || '') === 'University')?.querySelector('.px-field__value');
      if (mine && v) { v.textContent = mine; v.classList.remove('is-placeholder'); }
    }
    const pub = byText(d, '.s1-sheet__foot .px-btn', 'Publish'), tick = d.querySelector('.s1-sheet__foot .px-check__input');
    d.addEventListener('click', (ev) => {
      const c = ev.target.closest('[data-at="type"] .px-chip');
      if (c) d.querySelectorAll('[data-at="type"] .px-chip').forEach((x) => { const on = x === c, n = norm(x.textContent); x.setAttribute('aria-pressed', on); x.innerHTML = `${on ? icon(e, 'tick') : ''}<span dir="auto">${esc(n)}</span>`; });
    });
    tick && tick.addEventListener('change', () => { if (pub) pub.disabled = !tick.checked; });
    ['Done', 'View it'].forEach((t) => byText(d, '.s1-sheet__foot .px-btn', t)?.addEventListener('click', () => A.closeSheet()));
    pub && pub.addEventListener('click', async () => {
      const first = !A.S.published, online = A.S.online;
      pub.disabled = true; pub.innerHTML = '<span class="px-spin" aria-hidden="true"></span><span>Publishing…</span>';
      await A.wait(900);
      A.set({ published: true, privatePass: null, privateDoc: null }); // publishing again restores it (AC-PUB-01b)
      const top = A.tabTop();
      if (top && (top.id === 'S12f' || top.id === 'T1')) await A.swap(top, 'S12f', online ? {} : { v: 'waiting' });
      else if (top && top.id === 'S12') await A.swap(top, 'S12', top.p);
      A.refreshHidden();
      await A.closeSheet();
      await A.sheet(online ? (first ? 'S41' : 'T2') : 'S41', { v: online ? (first ? 'peek' : 'live') : 'queued' });
    });
  };

  // S41 published (+ the Peek moment) and T2
  const published = (e, d) => {
    d.addEventListener('plix-earned-done', (ev) => { if (ev.detail.used) A.set({ appIcon: 'peek' }); }); // A Peel: landing on the home row is the confirmation, then back to the published sheet
    byText(d, '.s1-sheet__foot .px-btn', 'Share')?.addEventListener('click', () => A.shareSheet('link'));
    byText(d, '.s1-sheet__foot .px-btn', 'My publications')?.addEventListener('click', async () => { await A.closeSheet(); A.route('S60', {}, A.current()); });
    ['Done', 'Not now', 'Fix'].forEach((t) => byText(d, '.s1-sheet__foot .px-btn', t)?.addEventListener('click', async () => {
      if (t === 'Done' && A.S.signedIn && !A.S.permAsked && A.S.online) { await A.swap(e, 'PERM', { v: 'live' }, { fade: true, instantSheet: true }); return; }
      A.closeSheet();
    }));
  };
  // S50 The stage (n027 A): the shell's status bar is white over the Orchid stage and back to ink once the white sheet is under it
  SETUP.S50 = (e, d) => {
    const bar = document.querySelector('.sbar'), status = d.querySelector('.app-status'), pages = document.querySelector('[data-pages]');
    const paint = () => {
      if (!A.all.has(e)) { watch.disconnect(); return; }
      if (A.current() === e) bar.classList.toggle('is-on-dark', A.S.theme === 'dark' || !status.classList.contains('is-stuck'));
    };
    const watch = new MutationObserver(paint);
    watch.observe(bar, { attributes: true, attributeFilter: ['class'] });
    watch.observe(status, { attributes: true, attributeFilter: ['class'] });
    watch.observe(pages, { childList: true, subtree: true, attributes: true, attributeFilter: ['class'] });
    paint();
  };
  SETUP.S41 = published;
  SETUP.T2 = published;
  SETUP.PERM = (e, d) => {
    byText(d, '.px-btn', 'Allow')?.addEventListener('click', async () => {
      A.set({ permAsked: true });
      await A.closeSheet();
      await A.androidDialog('Allow Plix to send you notifications?', '');
      A.set({ stage: 'done' });
    });
    byText(d, '.px-btn', 'Not now')?.addEventListener('click', () => { A.set({ permAsked: true, stage: 'done' }); A.closeSheet(); });
  };

  // S30 Explore: search goes to results
  // The Explore course wall follows the student's level: "Fresher shelf" for first-years and anyone who skipped, "Your courses" for the rest (n083). S30 draws it in place through S30Wall.
  const paintWall = (d) => { const w = d && (d.ownerDocument || d).defaultView; if (w && w.S30Wall) w.S30Wall(A.S.myLevel && A.S.myLevel.label); };
  SETUP.S30 = (e, d) => {
    paintWall(d);
    d.querySelector('[data-xsearch]')?.setAttribute('enterkeyhint', 'search');
  };
  // S32 resource: the download runs (the pinned row's .prog pill: fill clip, % label, aria-valuenow), Cancel and Retry swap the page
  SETUP.S32 = (e, d) => {
    d.querySelector('[data-cancel]')?.addEventListener('click', () => A.swap(e, 'S32', { res: e.p.res }));
    d.querySelector('[data-retry]')?.addEventListener('click', () => A.swap(e, 'S32', { v: 'downloading', res: e.p.res }));
  };
  REVEAL.S32 = (e, d, w) => {
    if (e.p.v === 'downloading') {
      const pill = d.querySelector('.prog');
      const t0 = w.performance.now(), D = reduce() ? 1 : 1400;
      // never swap the page out from under an open menu, sheet or dialog
      const finish = () => { if (!e.wrap.isConnected) return; if (e.hosted || e.closeOverlay || e.doc.querySelector('.app-menu, .s2-layer') || A.current() !== e) return setTimeout(finish, 400); A.swap(e, 'S32', { v: 'downloaded', res: e.p.res }); };
      const step = (t) => {
        if (!e.wrap.isConnected) return;
        const k = Math.min(1, (t - t0) / D), pct = Math.round(40 + 60 * k);
        if (pill) { pill.style.setProperty('--p', `${pct}%`); pill.setAttribute('aria-valuenow', String(pct)); pill.querySelectorAll('[data-pct]').forEach((el) => { el.textContent = `${pct}%`; }); }
        if (k < 1) w.requestAnimationFrame(step); else setTimeout(finish, 250);
      };
      w.requestAnimationFrame(step);
    }
    if (d.querySelector('.app-snack')) closeSnackLater(e, 4000);
  };
  REVEAL.S62i = (e) => { if (e.doc.querySelector('.app-snack')) closeSnackLater(e, 4000); };
  REVEAL.S33 = (e) => { if (e.doc.querySelector('.app-snack')) closeSnackLater(e, 4000); };

  // S63 delete account: pick an option, type DELETE, then the deleting state
  SETUP.S63 = (e, d) => {
    if (e.p.v === 'deleted' || e.p.v === 'deleting') return;
    const inp = d.querySelector('.px-field input'), btn = d.querySelector('.px-btn--danger');
    if (!inp || !btn) return;
    inp.setAttribute('autocapitalize', 'characters'); inp.setAttribute('autocorrect', 'off');
    const paint = () => { btn.disabled = !(d.querySelector('input[name="pub"]:checked') && inp.value === 'DELETE' && A.S.online); };
    d.addEventListener('change', paint); inp.addEventListener('input', paint);
    btn.addEventListener('click', async (ev) => {
      ev.stopImmediatePropagation(); ev.preventDefault();
      const n = await A.swap(e, 'S63', { v: 'deleting' });
      await A.wait(1200);
      await A.swap(n, 'S63', { v: 'deleted' });
    }, true);
    paint();
  };

  // S62 Settings: the Light / System / Dark capsule really themes the prototype. The mode is saved in plix-proto-v1 as themeMode; S.theme stays light|dark
  // (what every page URL carries), and System follows the OS, also while the app is open.
  const osDark = () => matchMedia('(prefers-color-scheme: dark)').matches;
  function setThemeMode(mode, d) {
    const theme = mode === 'system' ? (osDark() ? 'dark' : 'light') : mode;
    const same = theme === A.S.theme;
    A.set({ themeMode: mode, theme });
    if (same) return;
    document.documentElement.dataset.theme = theme;
    if (d && d.documentElement) d.documentElement.dataset.theme = theme;
    A.themeChrome();
    // rebuild every page (and the preloaded ones) in the new theme once the capsule has settled; the capsule's radio gets focus back
    clearTimeout(themeTimer);
    themeTimer = setTimeout(async () => { keepCapFocus = !!(d && d.querySelector && d.querySelector('.s62-cap__opt:focus-visible')); await A.refreshAll({ keepLayers: true }); }, 650);
  }
  let themeTimer = 0, keepCapFocus = false;
  let osWatch = false;
  SETUP.S62 = (e, d, w) => {
    const mode = A.S.themeMode || A.S.theme;
    w.S62Cap?.set(mode, false);
    if (keepCapFocus) { keepCapFocus = false; d.querySelector('.s62-cap__opt.is-on')?.focus({ preventScroll: true }); }
    if (mode === 'system') setThemeMode('system', d);
    d.addEventListener('plix-theme-mode', (ev) => setThemeMode(ev.detail.mode, d));
    if (!osWatch) { osWatch = true; matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => { if (A.S.themeMode === 'system') { const t = A.current(); setThemeMode('system', t && t.doc); } }); }
  };

  window.PlixWire = W;
})();

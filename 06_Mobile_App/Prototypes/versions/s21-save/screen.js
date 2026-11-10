/* S21 Save sheet, three versions over the scanner. ?v=a|b|c&state=…&theme=…; SAVE.set() switches in place.
   A The pile · B One sentence · C The folder. All live S21 states are kept (first, add, new, fixed, import, textmode, storage, over300, worst).
   Demo data; the pages stand in for camera scans. Nothing here is live. */
(function () {
  'use strict';
  const { esc, icon } = P;
  const q = new URLSearchParams(location.search);
  const html = document.documentElement, body = document.body;
  const PG = window.PlixPages, W = window.PlixData.sets.worst;
  const rm = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
  const css = (n) => parseFloat(getComputedStyle(html).getPropertyValue(n));
  const wait = (t) => new Promise((r) => setTimeout(r, t));
  const raf2 = (f) => requestAnimationFrame(() => requestAnimationFrame(f));

  W.docs.forEach((d) => { if (!d.sessions[0].key) P.regDoc(d); });
  const NORMAL = P.data.docs, WORST = [W.docs[1], W.docs[0], W.docs[2], W.docs[3]];
  const FOLDERS = ['None', 'Practicals', 'Year 1 notes', 'Forms'];
  const FOLDERS_W = ['None', ...W.folders.map((f) => f.name)];
  const SUBJECTS = ['Mathematics', 'Chemistry', 'Physics', 'Biology', 'Computer Science', 'Economics', 'Use of English'];
  const QUALITY = ['Standard', 'Text mode'];

  const SC = {
    first: () => ({ title: 'MTH 101 notes', subject: 'Mathematics' }),
    add: () => ({ mode: 'add', canSwitch: true }),
    new: () => ({ canSwitch: true }),
    fixed: () => ({ mode: 'add', fixed: true }),
    import: () => ({ mode: 'add', canSwitch: true, n: 18, imported: true, noQuality: true, file: 'MTH 101 past questions.pdf · 2.1 MB' }),
    textmode: () => ({ mode: 'add', canSwitch: true, quality: 1 }),
    storage: () => ({ storage: true }),
    over300: () => ({ canSwitch: true, over: true, title: 'MTH 101 notes, part 2', subject: 'Mathematics' }),
    worst: () => ({ canSwitch: true, n: 34, title: WORST[0].title, folder: W.folders[0].name, subject: 'Computer Science', docs: WORST, folders: FOLDERS_W })
  };
  let v = 'a', scenario = 'first', st = null, idx = 0, busy = false, menu = null, openTok = null;

  function reset() {
    st = Object.assign({ mode: 'new', n: 4, quality: 0, title: 'Notes, Thu 5 Nov', folder: 'None', subject: '', docs: NORMAL, folders: FOLDERS }, SC[scenario]());
    st.target = st.docs[0];
    if (st.over) st.target = Object.assign(Object.create(st.docs[0]), { pages: 298, mb: 49.1 });
    idx = 0;
  }

  // ---------- words ----------
  const pagesWord = () => P.pages(st.n);
  const folderWord = (f = st.folder) => (f === 'None' ? 'Library' : f);
  const targetMeta = () => `${st.fixed ? 'Adding to' : 'Add to'} · ${P.pages(st.target.pages)} · Updated ${st.target.updated}`;
  const docTitle = () => (st.mode === 'add' ? st.target.title : st.title);
  const helperText = 'Smaller, high-contrast pages.';
  const paper = (i, cls = 'paper--s') => (st.imported
    ? P.paper('r1', i, cls, `Imported page ${i + 1}`)
    : P.docPaper(NORMAL[0], 40 + i, cls, `Scanned page ${i + 1}`));
  const artSrc = (name) => `../../../../05b_Illustration/svg/${name}${html.dataset.theme === 'dark' ? '-dark' : ''}.svg`;

  // 05b art drawn without its Orchid backing sheet (the same strip as _shared/common.js: the file itself stays untouched)
  const BACKING = /<g><rect x="8" y="8"[^>]*rx="22"[^>]*\/><\/g>/;
  async function untile() {
    for (const img of document.querySelectorAll('img[data-untile]')) {
      img.removeAttribute('data-untile');
      try { const svg = (await (await fetch(img.src)).text()).replace(BACKING, ''); img.src = URL.createObjectURL(new Blob([svg], { type: 'image/svg+xml' })); } catch (e) { /* keep the file as it is */ }
    }
  }

  // ---------- shared parts ----------
  const save = () => (st.storage
    ? '<button type="button" class="sv-save px-focusable" data-retry><span class="sv-save__l">Retry</span></button>'
    : `<button type="button" class="sv-save px-focusable" data-save><span class="sv-save__l">${st.over ? 'Save as a new document' : 'Save'}</span><span class="sv-save__d" aria-hidden="true">${icon('tick')}<span>Saved</span></span></button>`);
  const foot = () => `<div class="sv-foot">${save()}</div>`;
  const grab = '<div class="sv-grab" aria-hidden="true"></div>';
  const full = () => `<div class="sv-full" role="alert"><img data-untile src="${artSrc('s21-storage-full')}" alt=""><div><p class="sv-full__t">Your phone is full.</p><p class="sv-full__s">Free up space and try again. Nothing was lost.</p></div></div>`;
  const overErr = () => (st.over ? `<p class="sv-err" role="alert">${icon('alert')}<span dir="auto">${esc(st.target.title)} has 298 of 300 pages. Save these as a new document.</span></p>` : '');
  const fileLine = () => (st.file ? `<p class="sv-file" dir="auto">${esc(st.file)}</p>` : '');
  const helper = () => `<p class="sv-help" data-helper ${st.quality ? '' : 'hidden'}>${helperText}</p>`;
  const titleArea = (cls) => `<textarea class="${cls} sv-title px-focusable" data-title rows="1" dir="auto" aria-label="Title" spellcheck="false" enterkeyhint="done">${esc(st.title)}</textarea>`;

  // options behind each choice
  function options(name) {
    if (name === 'folder') return st.folders.map((f) => ({ value: f, label: f, on: f === st.folder }));
    if (name === 'subject') return SUBJECTS.map((s) => ({ value: s, label: s, on: s === st.subject }));
    if (name === 'quality') return QUALITY.map((l, i) => ({ value: String(i), label: l, on: i === st.quality }));
    return [{ value: '__new', label: 'New document', on: st.mode === 'new', lead: 'plus' },
      ...st.docs.slice(0, 3).map((d, i) => ({ value: String(i), label: d.title, on: st.mode === 'add' && d === (st.docs.includes(st.target) ? st.target : st.docs[0]), disabled: st.over && i === 0, lead: 'note' })),
      { value: '__all', label: 'All documents', lead: 'folder' }];
  }
  function choose(name, val) {
    if (name === 'folder') st.folder = val;
    else if (name === 'subject') st.subject = val;
    else if (name === 'quality') st.quality = +val;
    else if (val === '__new') { setMode('new'); return; }
    else if (val === '__all') { snack('All documents opens here.'); return; }
    else { st.target = st.docs[+val]; setMode('add'); return; }
    paint();
  }
  function setMode(m) { if (m === st.mode) { paint(); return; } st.mode = m; openTok = null; draw(false); }

  // ---------- A · The pile ----------
  const SLOTS = 4;
  const A = {
    html: () => {
      const count = Math.min(SLOTS, st.n);
      const cards = Array.from({ length: count }, (_, s) => `<span class="a-card" data-slot="${s}">${paper((idx + s) % st.n, 'paper--m')}</span>`).join('');
      const head = st.mode === 'add'
        ? `<h2 class="a-title a-title--ro" dir="auto">${esc(st.target.title)}</h2><p class="a-sub" dir="auto" data-val="metaA">${esc(targetMeta())}</p>`
        : `<div class="a-edit">${titleArea('a-title')}${icon('edit')}</div><p class="a-sub plix-num">${pagesWord()}</p>`;
      const rows = [];
      if ((st.canSwitch || st.over) && !st.fixed) rows.push(A.row('target', 'Save to', st.mode === 'add' ? st.target.title : 'New document'));
      if (st.mode === 'new') { rows.push(A.row('folder', 'Folder', st.folder)); rows.push(A.row('subject', 'Subject', st.subject, 'Choose')); }
      const quality = st.noQuality ? '' : `<div class="a-row a-row--q"><span class="a-row__l">Quality</span><div class="a-seg" role="radiogroup" aria-label="Quality">${QUALITY.map((l, i) => `<button type="button" class="px-focusable" role="radio" data-qual="${i}" aria-checked="${i === st.quality}">${l}</button>`).join('')}</div></div>`;
      const list = rows.length || quality ? `<div class="a-rows">${rows.join('')}${quality}</div>` : '';
      return `${grab}<div class="sv-body"><div class="a-pile" tabindex="0" role="group" aria-roledescription="page stack" aria-label="${esc(`Scanned pages. Page ${idx + 1} of ${st.n}. Press the arrow keys to look through them.`)}">${cards}${st.n > 1 ? `<span class="px-counter a-count plix-num" aria-hidden="true">${idx + 1} / ${st.n}</span>` : ''}<span class="a-check" aria-hidden="true">${icon('tick')}</span></div>
        <div class="a-head">${head}${fileLine()}</div>${st.storage ? full() : `${overErr()}${list}${helper()}`}</div>${foot()}`;
    },
    row: (name, label, val, ph) => `<button type="button" class="a-row px-focusable" data-open="${name}" aria-haspopup="menu"><span class="a-row__l">${label}</span><span class="a-row__v ${val ? '' : 'is-ph'}" dir="auto" data-val="${name}">${esc(val || ph)}</span>${icon('chev')}</button>`,
    after: () => { const p = document.querySelector('.a-pile'); if (p) bindPile(p); PG.hydrate(document.querySelector('.sv-sheet')); }
  };

  function bindPile(pile) {
    let start = null, dx = 0;
    const top = () => pile.querySelector('.a-card[data-slot="0"]');
    pile.addEventListener('pointerdown', (e) => { if (busy || st.n < 2) return; start = e.clientX; dx = 0; pile.setPointerCapture(e.pointerId); });
    pile.addEventListener('pointermove', (e) => { if (start == null) return; dx = e.clientX - start; const c = top(); if (c && Math.abs(dx) > 4 && !rm()) { c.classList.add('is-drag'); c.style.setProperty('--dx', `${dx}px`); c.style.setProperty('--dr', `${dx * 0.03}deg`); } });
    const clearDrag = () => { const c = top(); if (c) { c.classList.remove('is-drag'); c.style.removeProperty('--dx'); c.style.removeProperty('--dr'); } };
    const end = () => { if (start == null) return; start = null; clearDrag(); if (Math.abs(dx) > 32) peek(dx < 0 ? 1 : -1); else if (Math.abs(dx) <= 6) peek(1); };
    pile.addEventListener('pointerup', end); pile.addEventListener('pointercancel', () => { start = null; clearDrag(); });
    pile.addEventListener('keydown', (e) => { if (e.key === 'ArrowRight' || e.key === 'ArrowDown') { e.preventDefault(); peek(1); } else if (e.key === 'ArrowLeft' || e.key === 'ArrowUp') { e.preventDefault(); peek(-1); } else if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); peek(1); } });
  }
  let flipping = false;
  function setPage(card, i) { card.innerHTML = paper(i, 'paper--m'); PG.hydrate(card); }
  function peek(dir) {
    if (flipping || busy || st.n < 2) return;
    const pile = document.querySelector('.a-pile'); if (!pile) return;
    const cards = [...pile.querySelectorAll('.a-card')].sort((a, b) => a.dataset.slot - b.dataset.slot);
    const n = st.n, count = cards.length, D = rm() ? css('--plix-motion-reduced-duration') : css('--plix-motion-state-change-duration');
    flipping = true;
    const done = () => { flipping = false; const c = pile.querySelector('.a-count'); if (c) c.textContent = `${idx + 1} / ${n}`; pile.setAttribute('aria-label', `Scanned pages. Page ${idx + 1} of ${n}. Press the arrow keys to look through them.`); };
    if (dir > 0) {
      const top = cards[0];
      top.classList.add('is-flung');
      cards.slice(1).forEach((c) => { c.dataset.slot = +c.dataset.slot - 1; });
      setTimeout(() => {
        idx = (idx + 1) % n;
        top.classList.add('no-t'); top.classList.remove('is-flung'); top.dataset.slot = count - 1; setPage(top, (idx + count - 1) % n);
        raf2(() => { top.classList.remove('no-t'); done(); });
      }, D);
    } else {
      const last = cards[count - 1];
      idx = (idx - 1 + n) % n;
      last.classList.add('no-t', 'is-flung'); last.dataset.slot = 0; setPage(last, idx);
      cards.slice(0, -1).forEach((c) => { c.dataset.slot = +c.dataset.slot + 1; });
      raf2(() => { last.classList.remove('no-t'); raf2(() => { last.classList.remove('is-flung'); setTimeout(done, D); }); });
    }
  }

  // ---------- B · One sentence ----------
  const tok = (name, val, ph) => `<span class="b-tok px-focusable ${val ? '' : 'is-ph'}" role="button" tabindex="0" data-tok="${name}" dir="auto" aria-expanded="false"><span data-val="${name}">${esc(val || ph)}</span></span>`;
  const sentence = () => {
    const pagesTok = `<span class="b-tok px-focusable plix-num" role="button" tabindex="0" data-tok="pages" aria-expanded="false">${pagesWord()}</span>`;
    const q2 = st.noQuality ? '.' : st.quality ? `, in ${tok('quality', QUALITY[1])}.` : `, ${tok('quality', QUALITY[0])} quality.`;
    if (st.mode === 'add') return `<span data-verb>Add</span> ${pagesTok} to ${st.fixed ? `<span class="b-tok b-tok--ro" dir="auto">${esc(st.target.title)}</span>` : tok('target', st.target.title)}${q2}`;
    return `<span data-verb>Save</span> ${pagesTok} as <span class="b-tok b-tok--t px-focusable" contenteditable="plaintext-only" role="textbox" aria-label="Title" dir="auto" spellcheck="false" data-ce>${esc(st.title)}</span> in ${tok('folder', folderWord())} under ${tok('subject', st.subject, 'Choose')}${q2}`;
  };
  const B = {
    html: () => {
      const reel = Array.from({ length: st.n }, (_, i) => `<span class="b-page" role="listitem">${paper(i)}</span>`).join('');
      const link = st.canSwitch && !st.over ? `<button type="button" class="sv-link px-focusable" data-mode="${st.mode === 'add' ? 'new' : 'add'}">${st.mode === 'add' ? 'New document' : 'Add to a document'}</button>` : '';
      return `<div class="b-card">${grab}<div class="b-stage" data-show="reel"><div class="b-reel" role="list" tabindex="0" aria-label="${pagesWord()}">${reel}</div><div class="b-tray" role="radiogroup" aria-label="Options"></div></div>
        <div class="b-scroll">${st.storage ? full() : `<p class="b-sentence" dir="auto">${sentence()}</p>${fileLine()}${st.quality && !st.noQuality ? `<p class="sv-help" data-helper>${helperText}</p>` : '<p class="sv-help" data-helper hidden>' + helperText + '</p>'}${overErr()}${link ? `<div class="b-link">${link}</div>` : ''}`}</div>${foot()}</div>`;
    },
    after: () => PG.hydrate(document.querySelector('.sv-sheet')),
    tray: (name) => {
      const stage = document.querySelector('.b-stage'), t = stage.querySelector('.b-tray');
      document.querySelectorAll('.b-tok').forEach((x) => { x.classList.toggle('is-open', x.dataset.tok === name); if (x.hasAttribute('aria-expanded')) x.setAttribute('aria-expanded', x.dataset.tok === name); });
      if (!name || name === 'pages') { stage.dataset.show = 'reel'; openTok = null; return; }
      openTok = name;
      t.innerHTML = options(name).map((o) => `<button type="button" class="b-opt px-focusable ${o.on ? 'is-on' : ''}" role="radio" aria-checked="${!!o.on}" ${o.disabled ? 'aria-disabled="true"' : ''} data-opt="${name}" data-value="${esc(o.value)}" dir="auto"><span>${esc(o.label)}</span></button>`).join('');
      stage.dataset.show = 'tray'; t.scrollTop = 0;
      const first = t.querySelector('.is-on') || t.querySelector('.b-opt:not([aria-disabled])'); if (first && kbd) first.focus();
    }
  };

  // ---------- C · The folder ----------
  const C = {
    html: () => {
      const fan = Array.from({ length: Math.min(4, st.n) }, (_, i) => `<span class="c-page" data-fan="${i}">${paper(i)}</span>`).reverse().join('');
      const name = st.mode === 'add'
        ? `<h2 class="c-name c-name--ro" dir="auto">${esc(st.target.title)}</h2><p class="c-sub" dir="auto"><span data-val="frontSub">${esc(C.sub())}</span></p>`
        : `${titleArea('c-name')}<p class="c-sub" dir="auto"><span data-val="frontSub">${esc(C.sub())}</span></p>`;
      const shelf = st.storage ? full() : C.shelf();
      const cells = [];
      if (st.mode === 'new' && !st.storage) cells.push(C.cell('subject', 'Subject', st.subject, 'Choose'));
      if (!st.noQuality && !st.storage) cells.push(C.cell('quality', 'Quality', QUALITY[st.quality]));
      return `${grab}<div class="sv-body"><div class="c-stage"><span class="c-tab" aria-hidden="true"></span><span class="c-back" aria-hidden="true"></span><div class="c-pages">${fan}</div><div class="c-front">${name}${fileLine()}</div><span class="c-tick" aria-hidden="true">${icon('tick')}</span></div>
        ${overErr()}${shelf}${cells.length ? `<div class="c-cells ${cells.length === 1 ? 'is-one' : ''}">${cells.join('')}</div>` : ''}${st.storage ? '' : helper()}</div>${foot()}`;
    },
    sub: () => (st.mode === 'add' ? targetMeta() : `${pagesWord()} · ${folderWord()}`),
    cell: (name, label, val, ph) => `<button type="button" class="c-cell px-focusable" data-open="${name}" aria-haspopup="menu"><span class="c-cell__l">${label}</span><span class="c-cell__v ${val ? '' : 'is-ph'}" dir="auto" data-val="${name}">${esc(val || ph)}</span></button>`,
    shelf: () => {
      if (st.fixed) return '';
      const label = st.mode === 'add' ? 'Add to' : 'Folder';
      const sw = st.canSwitch && !st.over ? `<button type="button" class="sv-link px-focusable" data-mode="${st.mode === 'add' ? 'new' : 'add'}">${st.mode === 'add' ? 'New document' : 'Add to a document'}</button>` : '';
      const tiles = st.mode === 'add'
        ? [...st.docs.slice(0, 3).map((d, i) => C.tile('target', String(i), d.title, 'note', d === st.target || (!st.docs.includes(st.target) && i === 0))), C.tile('target', '__all', 'All documents', 'folder', false)]
        : st.folders.map((f) => C.tile('folder', f, f, f === 'None' ? 'tray' : 'folder', f === st.folder));
      return `<div class="c-shelfhead"><span>${label}</span>${sw}</div><div class="c-shelf" role="radiogroup" aria-label="${label}">${tiles.join('')}</div>`;
    },
    tile: (name, value, label, ic, on) => `<button type="button" class="c-tile px-focusable ${on ? 'is-on' : ''}" role="radio" aria-checked="${on}" data-opt="${name}" data-value="${esc(value)}">${icon(ic)}<span dir="auto">${esc(label)}</span></button>`,
    after: () => PG.hydrate(document.querySelector('.sv-sheet'))
  };
  const R = { a: A, b: B, c: C };

  // ---------- draw & paint ----------
  const scrim = () => document.querySelector('.sv-scrim');
  function ensureBackdrop() {
    if (!document.querySelector('.sv-bg--scan')) {
      body.insertAdjacentHTML('afterbegin', `<iframe class="sv-bg sv-bg--lib" tabindex="-1" aria-hidden="true" title="" src=""></iframe><iframe class="sv-bg sv-bg--scan" tabindex="-1" aria-hidden="true" title="" src="../../../UI_Screens/S20-scanner/index.html?v=camera"></iframe><div class="sv-scrim px-scrim" aria-hidden="true"></div>`);
    }
    const lib = document.querySelector('.sv-bg--lib'), want = `../../../UI_Screens/S10-library/a-pile.html?state=populated&theme=${html.dataset.theme}`;
    if (lib.dataset.want !== want) { lib.dataset.want = want; lib.src = want; }
  }
  function draw(rise) {
    closeMenu(); openTok = null; flipping = false;
    let sheet = document.querySelector('.sv-sheet');
    document.querySelector('.sv-snack')?.remove();
    if (!sheet) { body.insertAdjacentHTML('beforeend', '<section class="sv-sheet" role="dialog" aria-modal="true"></section>'); sheet = document.querySelector('.sv-sheet'); }
    sheet.className = `sv-sheet sv-sheet--${v}`;
    sheet.setAttribute('aria-label', st.storage ? 'Your phone is full.' : `Save ${pagesWord()}`);
    sheet.innerHTML = R[v].html();
    R[v].after();
    untile();
    sizeTitles();
    paint();
    body.classList.remove('is-away');
    if (rise) {
      sheet.classList.add('no-t');
      raf2(() => { sheet.classList.remove('no-t'); sheet.classList.add('is-in'); });
    } else sheet.classList.add('is-in');
  }
  function paint() {
    const map = { folder: st.folder, subject: st.subject || 'Choose', quality: QUALITY[st.quality], target: st.mode === 'add' ? st.target.title : 'New document', frontSub: C.sub() };
    if (v === 'b') map.folder = folderWord();
    document.querySelectorAll('[data-val]').forEach((el) => {
      const k = el.dataset.val; if (!(k in map)) return;
      el.textContent = map[k];
      if (k === 'subject') el.closest('.is-ph, .a-row__v, .c-cell__v, .b-tok')?.classList.toggle('is-ph', !st.subject);
    });
    if (v === 'b') { const line = document.querySelector('.b-sentence'); if (line && !line.contains(document.activeElement)) { line.innerHTML = sentence(); } }
    const h = document.querySelector('[data-helper]'); if (h) h.hidden = !(st.quality === 1 && !st.noQuality);
    document.querySelectorAll('[data-qual]').forEach((b) => b.setAttribute('aria-checked', String(+b.dataset.qual === st.quality)));
    document.querySelectorAll('.c-tile[data-opt="folder"]').forEach((t) => { const on = t.dataset.value === st.folder; t.classList.toggle('is-on', on); t.setAttribute('aria-checked', on); });
    document.querySelectorAll('.c-tile[data-opt="target"]').forEach((t) => { const on = t.dataset.value !== '__all' && st.mode === 'add' && st.docs[+t.dataset.value] === st.target; t.classList.toggle('is-on', on); t.setAttribute('aria-checked', on); });
  }
  function sizeTitles() { document.querySelectorAll('textarea[data-title]').forEach(autosize); }
  function autosize(t) { t.style.height = 'auto'; t.style.height = `${t.scrollHeight}px`; }

  // ---------- menus (A rows, C cells) ----------
  function closeMenu(restore) { if (!menu) return; const { el, anchor } = menu; el.remove(); anchor.setAttribute('aria-expanded', 'false'); menu = null; if (restore) anchor.focus({ preventScroll: true }); }
  function openMenu(anchor, name) {
    closeMenu();
    const items = options(name);
    const el = document.createElement('div');
    el.className = 'sv-menu'; el.setAttribute('role', 'menu'); el.setAttribute('aria-label', name);
    el.innerHTML = items.map((o) => `<button type="button" class="sv-menu__i px-focusable" role="menuitemradio" aria-checked="${!!o.on}" ${o.disabled ? 'aria-disabled="true"' : ''} data-opt="${name}" data-value="${esc(o.value)}" dir="auto"><span>${esc(o.label)}</span>${o.on ? icon('tick') : ''}</button>`).join('');
    body.appendChild(el);
    const r = anchor.getBoundingClientRect(), mh = el.offsetHeight, m = css('--plix-space-4');
    const belowRoom = innerHeight - r.bottom - m, aboveRoom = r.top - m;
    const w = Math.min(r.width, innerWidth - m * 2);
    el.style.width = `${w}px`; el.style.left = `${Math.max(m, Math.min(r.left, innerWidth - w - m))}px`;
    if (mh <= belowRoom || belowRoom >= aboveRoom) { el.style.top = `${r.bottom + 4}px`; el.style.maxHeight = `${Math.max(belowRoom, 160)}px`; el.style.setProperty('--org', 'top'); }
    else { el.style.bottom = `${innerHeight - r.top + 4}px`; el.style.maxHeight = `${aboveRoom}px`; el.style.setProperty('--org', 'bottom'); }
    anchor.setAttribute('aria-expanded', 'true');
    menu = { el, anchor };
    const first = el.querySelector('[aria-checked="true"]') || el.querySelector('.sv-menu__i:not([aria-disabled])');
    if (first) first.focus({ preventScroll: true });
  }

  // ---------- snackbar ----------
  function snack(msg, undo) {
    document.querySelector('.sv-snack')?.remove();
    const s = document.createElement('div');
    s.className = 'sv-snack px-snackbar'; s.setAttribute('role', 'status');
    s.innerHTML = `<span class="px-snackbar__msg" dir="auto">${esc(msg)}</span>${undo ? '<button type="button" class="px-snackbar__act px-focusable" data-undo>Undo</button>' : ''}`;
    body.appendChild(s);
    raf2(() => s.classList.add('is-in'));
    if (!undo) setTimeout(() => s.remove(), css('--plix-duration-snackbar'));
  }

  // ---------- spring (DS spring tokens; analytic, one number per element) ----------
  function spring(from, to, name, step) {
    if (rm()) { step(to); return Promise.resolve(); }
    const resp = css(`--plix-spring-${name}-response`) / 1000, zeta = css(`--plix-spring-${name}-damping`);
    const om = 2 * Math.PI / resp, d = to - from, t0 = performance.now();
    return new Promise((res) => {
      const f = (t) => {
        const e = (t - t0) / 1000;
        let x;
        if (zeta < 1) { const wd = om * Math.sqrt(1 - zeta * zeta); x = to - d * Math.exp(-zeta * om * e) * (Math.cos(wd * e) + (zeta * om / wd) * Math.sin(wd * e)); }
        else x = to - d * Math.exp(-om * e) * (1 + om * e);
        step(x);
        if (e > resp * 1.8 && Math.abs(x - to) < Math.abs(d) * 0.004) { step(to); res(); } else requestAnimationFrame(f);
      };
      requestAnimationFrame(f);
    });
  }

  // ---------- Save, each version's finish ----------
  const FIN = {
    a: async () => {
      const pile = document.querySelector('.a-pile'), btn = document.querySelector('[data-save]');
      pile?.classList.add('is-closing');
      await spring(1, 0, 'nav-scan-rise', (k) => pile?.style.setProperty('--k', k));
      btn.classList.add('is-done');
      pile?.classList.add('is-saved');
      await wait(css('--plix-duration-long'));
    },
    b: async () => {
      const reel = document.querySelector('.b-reel'), btn = document.querySelector('[data-save]');
      document.querySelector('.b-stage').dataset.show = 'reel';
      const pages = reel ? [...reel.querySelectorAll('.b-page')] : [];
      const visible = pages.filter((p) => { const r = p.getBoundingClientRect(); return r.right > 0 && r.left < innerWidth; });
      const reelRect = reel.getBoundingClientRect(), w = visible[0]?.offsetWidth ?? 0, centre = reelRect.left + (reelRect.width - w) / 2;
      const offs = visible.map((p) => centre - p.getBoundingClientRect().left);
      await spring(0, 1, 'nav-scan-fall', (k) => visible.forEach((p, i) => { p.style.transform = `translateX(${offs[i] * k}px) rotate(${(i - (visible.length - 1) / 2) * 3 * k}deg)`; p.style.zIndex = visible.length - i; }));
      const verb = document.querySelector('[data-verb]');
      if (verb) verb.textContent = verb.textContent === 'Add' ? 'Added' : 'Saved';
      document.querySelector('.b-sentence')?.classList.add('is-settled');
      btn.classList.add('is-done');
      await wait(css('--plix-duration-long'));
    },
    c: async () => {
      const pages = [...document.querySelectorAll('.c-page')], front = document.querySelector('.c-front'), stage = document.querySelector('.c-stage'), btn = document.querySelector('[data-save]');
      stage.classList.add('is-saving');
      await Promise.all(pages.reverse().map((p, i) => wait(i * css('--plix-duration-instant') * 0.5).then(() => spring(0, 1, 'nav-scan-fall', (k) => p.style.setProperty('--drop', k)))));
      btn.classList.add('is-done');
      stage.classList.add('is-saved');
      const sub = front.querySelector('[data-val="frontSub"]'); if (sub) sub.textContent = `Saved · ${pagesWord()}`;
      front.classList.add('is-gulp');
      await wait(css('--plix-duration-long'));
    }
  };

  async function doSave() {
    if (busy) return; busy = true; closeMenu(); commitTitle();
    const sheet = document.querySelector('.sv-sheet');
    sheet.setAttribute('aria-busy', 'true');
    await FIN[v]();
    body.classList.add('is-away');
    sheet.classList.remove('is-in');
    await wait(css('--plix-motion-sheet-exit-duration'));
    snack(`Added ${pagesWord()} to ${docTitle()}`, true);
    busy = false;
  }
  function commitTitle() { const c = document.querySelector('[data-ce]'); if (c) st.title = c.textContent.trim() || st.title; }

  // ---------- events ----------
  let kbd = false;
  addEventListener('keydown', (e) => { if (e.key === 'Tab') { kbd = true; body.classList.add('kbd'); } }, true);
  addEventListener('pointerdown', () => { kbd = false; body.classList.remove('kbd'); }, true);
  document.addEventListener('click', (e) => {
    if (e.target.closest('[data-undo]')) { replay(); return; }
    if (menu && !e.target.closest('.sv-menu')) closeMenu();
    if (busy) return;
    const opt = e.target.closest('[data-opt]');
    if (opt) {
      if (opt.getAttribute('aria-disabled') === 'true') return;
      const name = opt.dataset.opt, val = opt.dataset.value;
      closeMenu(true); choose(name, val);
      if (v === 'b') B.tray(null);
      return;
    }
    const open = e.target.closest('[data-open]');
    if (open) { const was = menu && menu.anchor === open; closeMenu(); if (!was) openMenu(open, open.dataset.open); return; }
    const q2 = e.target.closest('[data-qual]');
    if (q2) { st.quality = +q2.dataset.qual; paint(); return; }
    const m = e.target.closest('[data-mode]'); if (m) { setMode(m.dataset.mode); return; }
    if (e.target.closest('[data-save]')) { doSave(); return; }
    const r = e.target.closest('[data-retry]');
    if (r) { r.disabled = true; r.querySelector('.sv-save__l').textContent = 'Trying'; setTimeout(() => { r.disabled = false; r.querySelector('.sv-save__l').textContent = 'Retry'; }, css('--plix-duration-settle')); return; }
    const t = e.target.closest('.b-tok[data-tok]');
    if (t) { B.tray(openTok === t.dataset.tok ? null : t.dataset.tok); return; }
    if (v === 'b' && openTok && !e.target.closest('.b-tray')) B.tray(null);
  });
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') { if (menu) closeMenu(true); else if (openTok) { const n = openTok; B.tray(null); document.querySelector(`.b-tok[data-tok="${n}"]`)?.focus(); } return; }
    const t = e.target.closest?.('.b-tok[role="button"]');
    if (t && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); t.click(); return; }
    if (menu && (e.key === 'ArrowDown' || e.key === 'ArrowUp')) {
      e.preventDefault();
      const all = [...menu.el.querySelectorAll('.sv-menu__i:not([aria-disabled])')], i = all.indexOf(document.activeElement);
      all[(i + (e.key === 'ArrowDown' ? 1 : -1) + all.length) % all.length]?.focus();
    }
    if (e.key === 'Enter' && e.target.matches?.('[data-ce], textarea[data-title]')) { e.preventDefault(); e.target.blur(); }
  });
  document.addEventListener('input', (e) => {
    const ta = e.target.closest?.('textarea[data-title]');
    if (ta) { st.title = ta.value.replace(/\n/g, ' '); ta.value = st.title; autosize(ta); }
    const ce = e.target.closest?.('[data-ce]');
    if (ce) st.title = ce.textContent;
  });
  document.addEventListener('focusout', (e) => {
    const ta = e.target.closest?.('textarea[data-title]');
    if (ta && !ta.value.trim()) { ta.value = st.title = 'Notes, Thu 5 Nov'; autosize(ta); }
    const ce = e.target.closest?.('[data-ce]');
    if (ce && !ce.textContent.trim()) { ce.textContent = st.title = 'Notes, Thu 5 Nov'; }
  });

  function replay() { document.querySelector('.sv-snack')?.remove(); busy = false; reset(); const sh = document.querySelector('.sv-sheet'); sh.classList.remove('is-in'); draw(true); focusSheet(); }
  function focusSheet() { setTimeout(() => { if (!busy && kbd) document.querySelector('.sv-sheet [tabindex], .sv-sheet button, .sv-sheet textarea')?.focus(); }, 0); }

  window.SAVE = {
    set(nv, ns, theme) {
      if (theme) html.dataset.theme = theme;
      ensureBackdrop();
      const changed = nv !== v || ns !== scenario;
      v = nv; scenario = ns;
      if (changed || !st) { busy = false; reset(); }
      document.querySelector('.sv-sheet')?.classList.remove('is-in');
      draw(true);
    },
    replay
  };

  // boot
  v = q.get('v') || 'a'; scenario = q.get('state') || 'first';
  window.SAVE.set(v, scenario, q.get('theme') === 'dark' ? 'dark' : 'light');
  window.addEventListener('resize', () => { closeMenu(); sizeTitles(); });
})();

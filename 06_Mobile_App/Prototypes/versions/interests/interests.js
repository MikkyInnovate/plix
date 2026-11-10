/* Interests, 3 versions, inside the n029 B guest Me page (what Mikky was looking at). Demo data. */
(function () {
  'use strict';
  const P = window.P, { esc, icon } = P;
  const ROOT = '../../../../';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/interests/index.html';
  const me = window.PlixS3Data.me.demo;
  const q = new URLSearchParams(location.search);

  const sub = (n, id) => ({ n, id });
  const DATA = {
    filled: { subjects: [sub('Mathematics', 'mathematics'), sub('Chemistry', 'chemistry')], uni: 'University of Lagos', level: '200 Level' },
    notset: { subjects: [sub('Mathematics', 'mathematics')], uni: null, level: null },
    long: { subjects: [sub('Electrical and Electronics Engineering', 'electrical-and-electronics-engineering'), sub('Medical Laboratory Science', 'medical-laboratory-science'), sub('Agricultural Economics and Extension Services', 'agricultural-economics-and-extension-services')], uni: 'Obafemi Awolowo University, Ile-Ife', level: 'Part 2' },
    empty: { subjects: [], uni: null, level: null } /* not on the switch: nothing answered at all, kept reachable with ?s=empty for the check */
  };
  const VER = {
    A: { name: 'Tiles', d: 'Three compact tiles, the answer as the big text, and a recessed tile with a small black plus where one is missing.' },
    B: { name: 'Sentence', d: 'One card that reads as a sentence. Tap any answer to change it; a missing answer is a blank to fill.' },
    C: { name: 'Grouped list', d: 'A tidy settings-style card, answer first, round arrow on the right, a black plus where one is missing.' }
  };
  const TOP = 'A';
  const WHY = 'My pick: a missing answer looks like a missing tile, so it asks to be filled without a loud prompt.';
  const STATES = [['filled', 'Filled'], ['notset', 'Not set'], ['long', 'Long names']];
  const S = { v: VER[q.get('v')] ? q.get('v') : TOP, s: DATA[q.get('s')] ? q.get('s') : 'filled' };

  /* ---------- small builders ---------- */
  const art = (id, cls = '') => `<img class="art ${cls}" src="${ROOT}05b_Illustration/svg/${id}.svg" alt="" decoding="async">`;
  const NOTE = { subjects: 'Edit interests (S02)', uni: 'Edit university (S04)', level: 'Edit level' };
  /* micro stickers with no pink ground (s02-studying and s04-university carry a full pale-pink card behind the art). University borrows the columned building, Level the book with a flag marking how far along you are; neither has its own micro sticker yet. */
  const ART = { uni: 'subjects/public-administration', level: 's30-finish-picks', none: 'looking-for/textbooks' };
  const NAME = { subjects: 'Subjects', uni: 'University', level: 'Level' };
  const plus = (cls = '') => `<span class="plus ${cls}" aria-hidden="true">${icon('plus')}</span>`;
  const arrow = () => `<span class="ra" aria-hidden="true">${icon('arrowRight')}</span>`;
  const list = (a) => (a.length < 2 ? a.join('') : `${a.slice(0, -1).join(', ')} and ${a[a.length - 1]}`);
  const answers = (d) => ({ subjects: d.subjects.length ? d.subjects.map((x) => x.n).join(', ') : null, uni: d.uni, level: d.level });
  const first = (d) => (d.subjects.length ? `subjects/${d.subjects[0].id}` : ART.none);
  const say = (k, v) => (v ? `${NAME[k]}: ${v}. Edit` : `${NAME[k]}, not set. Add`);

  /* ---------- A · Tiles ---------- */
  const A = (d) => {
    const a = answers(d);
    const tile = (k, stickers) => `<button type="button" class="tl tl--${k} ${a[k] ? '' : 'tl--gap'} press px-focusable" data-note="${esc(NOTE[k])}" aria-label="${esc(say(k, a[k]))}">
      <span class="tl__top"><span class="tl__l">${NAME[k]}</span><span class="tl__art">${stickers}</span></span>
      <span class="tl__a">${a[k] ? esc(a[k]) : `<span>Not set</span>${plus()}`}</span></button>`;
    const subjArt = d.subjects.length ? d.subjects.map((x) => art(`subjects/${x.id}`)).join('') : art(ART.none);
    return `<div class="tiles">${tile('subjects', subjArt)}${tile('uni', art(ART.uni))}${tile('level', art(ART.level))}</div>`;
  };

  /* ---------- B · Sentence ---------- */
  const B = (d) => {
    const ans = (k, text) => `<a class="ans press px-focusable" href="#" role="button" data-note="${esc(NOTE[k])}" aria-label="${esc(say(k, text))}">${esc(text)}</a>`;
    const gap = (k, text) => `<a class="ans ans--gap px-focusable" href="#" role="button" data-note="${esc(NOTE[k])}" aria-label="${esc(say(k, null))}"><span class="fill press">${icon('plus')}${esc(text)}</span></a>`;
    const subj = d.subjects.length ? ans('subjects', list(d.subjects.map((x) => x.n))) : gap('subjects', 'your subjects');
    const uni = d.uni ? ans('uni', d.uni) : gap('uni', 'your university');
    const lvl = d.level ? ans('level', d.level) : gap('level', 'your level');
    /* a blank carries no comma or full stop after it; punctuation only follows real words */
    const sep = d.uni && d.level ? ', ' : ' ';
    return `<div class="g st">${art(first(d), 'st__art')}<p class="st__p">Studying ${subj} at ${uni}${sep}${lvl}${d.level ? '.' : ''}</p><p class="st__foot">Plix shows you this first.</p></div>`;
  };

  /* ---------- C · Grouped list ---------- */
  const C = (d) => {
    const a = answers(d);
    const row = (k, id) => `<button type="button" class="r press px-focusable" data-note="${esc(NOTE[k])}" aria-label="${esc(say(k, a[k]))}">${art(id, 'r__art')}<span class="r__b"><span class="r__l">${a[k] ? esc(a[k]) : NAME[k]}</span><span class="r__h">${a[k] ? NAME[k] : 'Not set'}</span></span><span class="r__end">${a[k] ? arrow() : plus('ra')}</span></button>`;
    return `<div class="g lst">${row('subjects', first(d))}${row('uni', ART.uni)}${row('level', ART.level)}</div><p class="int__foot">Plix shows you notes for these first.</p>`;
  };
  const VIEW = { A, B, C };
  const section = () => `<h2 class="gsec">Interests</h2>${VIEW[S.v](DATA[S.s])}`;

  /* ---------- the phone: n029 B, guest Me ---------- */
  const row = (ic, label, note) => `<button type="button" class="r press px-focusable" data-note="${esc(note)}"><span class="r__ic">${icon(ic)}</span><span class="r__b"><span class="r__l">${esc(label)}</span></span><span class="r__end">${arrow()}</span></button>`;
  const page = () => `<div class="bhead"><h1 class="bhead__t">Me</h1><div class="px-seg px-seg--block" role="radiogroup" aria-label="You and Settings"><button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="true" data-note="Only Interests changes on this page">You</button><button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="false" data-note="Only Interests changes on this page">Settings</button></div></div>
    <div class="col">
      <section class="you" aria-label="Guest">${art('s60-guest-card', 'you__art')}<h2 class="you__h">You're exploring as a guest</h2><p class="you__m">You never need an account to explore or download.</p></section>
      <div class="bn">${art('s05-reason-backup', 'bn__a')}${art('prf-milestone-10', 'bn__b')}<div class="bn__txt"><h2 class="bn__t">Back up your notes</h2><p class="bn__d">Keep a copy if you change phones.</p></div><button type="button" class="px-btn bn__btn px-focusable" data-note="Sign-in sheet (S05, reason: back up)">${icon('google')}Sign in with Google</button></div>
      <div class="g">${row('publish', 'Publish your notes', 'Sign-in sheet (S05, reason: publish)')}${row('send', 'Send to a classmate', 'Sign-in sheet (S05, reason: send)')}</div>
      <section class="int" id="int" aria-label="Interests">${section()}</section>
    </div><div class="pad"></div>`;

  const screenEl = document.getElementById('screen');
  const device = document.getElementById('device');
  /* keep the whole section in view above the nav */
  function reveal() {
    const scroll = document.getElementById('scroll'), sec = document.getElementById('int'), cap = screenEl.querySelector('.pn-cap');
    if (!scroll || !sec || !cap) return;
    const z = parseFloat(device.style.zoom) || 1;
    const gap = (sec.getBoundingClientRect().bottom - cap.getBoundingClientRect().top) / z + 16; // lint-ok: the 16 dp clear of the nav, as list-bottom-pad
    scroll.scrollTop = Math.max(0, scroll.scrollTop + gap);
    /* never rest with the top sticker half cut by the app bar */
    const fix = () => { const art = scroll.querySelector('.you__art'), head = scroll.querySelector('.bhead'); if (!art || !head) return; const e = head.getBoundingClientRect().bottom, r = art.getBoundingClientRect(); art.style.visibility = r.top < e && r.bottom > e ? 'hidden' : ''; };
    scroll.onscroll = fix; fix(); requestAnimationFrame(fix);
  }
  function renderPhone() {
    const nav = window.PlixNav.bottom('me', { guest: true, libraryBadge: 0, me: me.tag, icon: P.icon, num: P.num, badge: P.badge });
    screenEl.innerHTML = `<div class="phone-root"><div class="phone-status num">9:41</div><div class="scroll" id="scroll">${page()}</div>${nav}<div class="toast" id="toast"><div class="px-snackbar"><span class="px-snackbar__msg"></span></div></div></div>`;
    window.PlixNav.reset('me');
    reveal();
  }
  function renderSection() { document.getElementById('int').innerHTML = section(); reveal(); }

  /* ---------- taps ---------- */
  let toastT = 0;
  function toast(msg) {
    const t = document.getElementById('toast'); if (!t) return;
    t.querySelector('.px-snackbar__msg').textContent = msg; t.classList.add('is-on');
    clearTimeout(toastT); toastT = setTimeout(() => t.classList.remove('is-on'), 2200);
  }
  screenEl.addEventListener('click', (e) => {
    const n = e.target.closest('[data-note]');
    if (n) { e.preventDefault(); toast(n.dataset.note); }
  });
  addEventListener('click', (e) => { if (e.target.closest && e.target.closest('.pn-tab')) { e.stopImmediatePropagation(); e.preventDefault(); toast('Tabs stay on Me on this page'); } }, true);
  /* touch browsers only show :active when a touch listener exists */
  document.addEventListener('touchstart', () => {}, { passive: true });

  /* ---------- switches and picks ---------- */
  const sv = document.getElementById('sv'), ss = document.getElementById('ss');
  sv.innerHTML = Object.keys(VER).map((k) => `<button type="button" class="px-seg__opt px-focusable" role="radio" data-v="${k}">${k} · ${esc(VER[k].name)}</button>`).join('');
  ss.innerHTML = STATES.map(([k, l]) => `<button type="button" class="px-seg__opt px-focusable" role="radio" data-s="${k}">${l}</button>`).join('');
  function sync() {
    sv.querySelectorAll('button').forEach((b) => b.setAttribute('aria-checked', b.dataset.v === S.v));
    ss.querySelectorAll('button').forEach((b) => b.setAttribute('aria-checked', b.dataset.s === S.s));
  }
  sv.addEventListener('click', (e) => { const b = e.target.closest('[data-v]'); if (!b) return; S.v = b.dataset.v; sync(); renderSection(); });
  ss.addEventListener('click', (e) => { const b = e.target.closest('[data-s]'); if (!b) return; S.s = b.dataset.s; sync(); renderSection(); });

  document.getElementById('vers').innerHTML = Object.keys(VER).map((k) => `<section class="ver"><h3 class="ver__t">${k} · ${esc(VER[k].name)}</h3><p class="ver__d">${esc(VER[k].d)}</p>${k === TOP ? `<p class="ver__top">${esc(WHY)}</p>` : ''}<div class="ver__act"><button type="button" class="px-btn pick px-focusable" data-pick="${k}">Pick ${k}</button><span class="ver__st" role="status"></span></div></section>`).join('');
  document.getElementById('vers').addEventListener('click', async (e) => {
    const b = e.target.closest('[data-pick]'); if (!b) return;
    const k = b.dataset.pick, st = b.parentNode.querySelector('.ver__st');
    b.disabled = true; st.textContent = 'Sending…';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `interests: ${k} · ${VER[k].name}`, screen: SCREEN, text: 'Interests section' }) });
      if (!r.ok) throw new Error(r.status);
      st.textContent = 'Sent. Thanks.';
    } catch (err) { b.disabled = false; st.textContent = 'That didn’t send. Try again.'; }
  });

  /* the phone fits narrow screens */
  const fit = () => { const w = innerWidth; device.style.zoom = w < 450 ? String(Math.min(1, (w - 16) / 402)) : ''; }; // lint-ok: layout maths
  addEventListener('resize', () => { fit(); reveal(); });
  fit();
  sync();
  renderPhone();
  /* art and fonts can shift the section a little after first paint */
  addEventListener('load', reveal);
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(reveal);
})();

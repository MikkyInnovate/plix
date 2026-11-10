/* How points work, three versions. Every rule string below is the live S51 copy; only the layout changes. Demo Tags from PlixData.people. */
(function () {
  'use strict';
  const { esc, icon } = P;
  const q = new URLSearchParams(location.search);
  const V = ['a', 'b', 'c'].includes(q.get('v')) ? q.get('v') : 'a';
  const FINAL = q.get('final') === '1' || matchMedia('(prefers-reduced-motion: reduce)').matches;
  const PPL = PlixData.people;
  const OPENERS = [PPL.tolu, PPL.ade, PPL.kemi, PPL.chidi, PPL.wanjiru];

  const STEPS = [
    ['Publish something that helped you', 'Notes, past questions or a handout, from your Library.'],
    ['It goes live', 'After review, or after 7 days live with no upheld report.'],
    ['5 different people open it', "That's 1 point. Each resource earns 1 point."]
  ];
  const FAIR = [
    { ic: 'users', t: 'Each person counts once', b: 'Opening it again, or on two phones, still counts as one.' },
    { ic: 'prohibit', t: "New phones that only open one person's work don't count", b: 'This keeps the wall fair for everyone.' },
    { ic: 'files', art: 'copies', t: "Copies don't earn points", b: 'If someone already shared it, the first one keeps the point.' },
    { ic: 'shield', art: 'removed', t: 'Removed resources lose their point', b: 'If moderators remove something, its point goes too.' },
    { ic: 'globe', t: 'Making it private keeps the point', b: 'The people it already helped still count.' }
  ];
  const FIX = [
    { ic: 'edit', t: 'Details are missing or wrong', b: 'Like the course code, subject or university. Fix them, then publish again.' },
    { ic: 'scan', t: 'Pages are hard to read', b: 'Scan blurry or dark pages again, then publish again.' }
  ];
  const REMOVED = [
    { ic: 'copyright', t: "Copyright, or it's being sold", b: "If it's sold, it can't be shared here." },
    { ic: 'user', t: 'Personal information', b: "Someone's phone number, address or ID." },
    { ic: 'prohibit', t: 'Unsafe or offensive', b: '' },
    { ic: 'files', t: 'Duplicate or spam', b: 'If it is already on Plix, the first one stays.' }
  ];

  // ---------- shared pieces ----------
  const art = (name, cls = '') => `<img class="hp-art ${cls}" src="art/${name}.svg" alt="">`;
  const rule = (r, lead) => `<li class="hp-rule"><span class="hp-rule__lead">${lead}</span><span class="hp-rule__text"><span class="hp-rule__t">${esc(r.t)}</span>${r.b ? `<span class="hp-rule__b">${esc(r.b)}</span>` : ''}</span></li>`;
  const iconLead = (r) => `<span class="hp-disc">${icon(r.ic)}</span>`;
  const rules = (list, cls = '', lead = iconLead) => `<ul class="hp-rules ${cls}">${list.map((r) => rule(r, lead(r))).join('')}</ul>`;
  const slots = (filled = 0) => OPENERS.map((t, i) => `<span class="hp-slot${i < filled ? ' is-in' : ''}" data-i="${i}">${P.avatar(t, 40)}</span>`).join('');
  const meter = (id, filled, token) => `<div class="hp-meter" data-meter="${id}" role="img" aria-label="${filled} of 5 people opened it${token ? ', 1 point' : ''}"><span class="hp-slots">${slots(filled)}</span>${token !== undefined ? `<span class="hp-eq" aria-hidden="true">=</span><span class="hp-token${token ? ' is-paid' : ''}" aria-hidden="true">1</span>` : ''}</div>`;
  const stepsList = () => STEPS.map(([t, b], i) => `<li class="hp-step" data-step="${i}"><span class="hp-step__n" aria-hidden="true">${i + 1}</span><span class="hp-rule__text"><span class="hp-rule__t"><span class="px-vh">Step ${i + 1}. </span>${esc(t)}</span><span class="hp-rule__b">${esc(b)}</span></span></li>`).join('');
  const month = () => `${S3.sec('This month and all time')}<p class="s3-para">This month counts points earned since the 1st. All time counts every point you've earned.</p>`;
  const reasons = () => `<section id="reasons" aria-labelledby="reasons-h">
    <h2 class="s3-sec" id="reasons-h">Why something needs a fix or is removed</h2>
    <p class="s3-para">We always tell you which reason applies, and what to change when it can be fixed.</p>
    <h3 class="s3-sub">Needs a fix</h3>${rules(FIX, 'hp-rules--plain')}
    <h3 class="s3-sub">Removed</h3>${rules(REMOVED, 'hp-rules--plain')}
    <p class="s3-note">A removed resource loses its point.</p></section>`;
  const appbar = () => `<div class="app-bar"><div class="px-appbar"><button class="px-iconbtn px-sl px-focusable" type="button" aria-label="Back to Top contributors">${icon('back')}</button><h2 class="px-appbar__title">How points work</h2></div></div>`;
  const head = () => `<h1 class="hp-head">You earn a point when 5 people open something you shared.</h1>`;

  // ---------- A, one stage: the note, the five slots and the point in a single scene ----------
  const renderA = () => `${appbar()}${head()}
    <section class="hp-stage" aria-label="A note earning its point">
      <div class="hp-note">${art('note', 'hp-note__art')}<div class="hp-note__text"><span class="hp-note__title">MTH 101 notes</span><span id="hp-status">${S3.statusChip(FINAL ? 'live' : 'review')}</span></div></div>
      ${meter('stage', FINAL ? 5 : 0, FINAL)}
      <div class="hp-cap"><p id="hp-cap" aria-live="polite"></p><span class="hp-count plix-num" id="hp-count">${FINAL ? 5 : 0} of 5</span></div>
    </section>
    ${S3.sec('How a point is earned')}<ol class="hp-steps">${stepsList()}</ol>
    ${S3.sec('Fair play')}${rules(FAIR, 'hp-rules--card')}
    ${month()}${reasons()}<div class="app-pad"></div>`;

  // ---------- B, a horizontal story: one stage per card, Fair play follows as plain rows ----------
  const cards = [
    { art: `<span class="hp-pair">${art('note', 'hp-pair__note')}${art('plane', 'hp-pair__plane')}</span>`, n: 1, t: STEPS[0][0], b: STEPS[0][1] },
    { art: `<span class="hp-live">${art('note', 'hp-live__note')}${S3.statusChip('live')}</span>`, n: 2, t: STEPS[1][0], b: STEPS[1][1] },
    { art: meter('story', 0), n: 3, t: STEPS[2][0], b: "That's 1 point." },
    { art: meter('paid', 5, true), t: '1 point', b: 'Each resource earns 1 point.' }
  ];
  const leadB = (r) => (r.art ? art(r.art, 'hp-rule__art') : r.ic === 'users' ? P.avatar(PPL.tolu, 40) : `<span class="hp-disc hp-disc--soft">${icon(r.ic)}</span>`);
  const renderB = () => `${appbar()}${head()}${S3.sec('How a point is earned', true)}
    <div class="hp-rail" tabindex="0" aria-label="How a point is earned, 4 cards">
      ${cards.map((c, i) => `<article class="hp-card" data-card="${i}" aria-label="Card ${i + 1} of 4"><div class="hp-card__art">${c.art}</div><div class="hp-card__text">${c.n ? `<span class="hp-step__n is-on" aria-hidden="true">${c.n}</span>` : ''}<h2 class="hp-card__t">${esc(c.t)}</h2><p class="hp-rule__b">${esc(c.b)}</p></div></article>`).join('')}
    </div>
    <div class="hp-dots" role="group" aria-label="Choose a card">${cards.map((c, i) => `<button type="button" class="hp-dot px-hit px-focusable" data-dot="${i}" aria-label="Card ${i + 1}"></button>`).join('')}</div>
    ${S3.sec('Fair play')}${rules(FAIR, 'hp-rules--plain', leadB)}
    ${month()}${reasons()}<div class="app-pad"></div>`;

  // ---------- C, a board: the equation as the hero, every rule a tile ----------
  const tile = (cls, inner) => `<div class="hp-tile ${cls}">${inner}</div>`;
  const stepTile = (i, extra = '') => tile(extra, `<span class="hp-step__n is-on" aria-hidden="true">${i + 1}</span><span class="hp-rule__t"><span class="px-vh">Step ${i + 1}. </span>${esc(STEPS[i][0])}</span><span class="hp-rule__b">${esc(STEPS[i][1])}</span>`);
  const onceFig = () => `<span class="hp-once" aria-hidden="true">${P.avatar(PPL.tolu, 32)}${P.avatar(PPL.tolu, 32)}<span class="hp-once__to">${icon('arrowRight')}</span><span class="hp-slots hp-slots--mini"><span class="hp-slot is-in">${P.avatar(PPL.tolu, 32)}</span>${'<span class="hp-slot"></span>'.repeat(4)}</span></span>`;
  const ruleTile = (r, fig, cls = '') => tile(cls, `${fig}<span class="hp-rule__t">${esc(r.t)}</span><span class="hp-rule__b">${esc(r.b)}</span>`);
  const renderC = () => `${appbar()}
    <div class="hp-board">
      <section class="hp-tile hp-tile--hero hp-wide" aria-label="5 people equals 1 point">
        ${meter('hero', FINAL ? 5 : 0, FINAL)}
        <p class="hp-eqline plix-num">5 people = 1 point</p>
        <h1 class="hp-sent">You earn a point when 5 people open something you shared.</h1>
      </section>
      <h2 class="hp-boardhead hp-wide">How a point is earned</h2>
      ${tile('hp-wide hp-tile--row', `${art('plane', 'hp-tile__art')}<div class="hp-tile__col"><span class="hp-step__n is-on" aria-hidden="true">1</span><span class="hp-rule__t"><span class="px-vh">Step 1. </span>${esc(STEPS[0][0])}</span><span class="hp-rule__b">${esc(STEPS[0][1])}</span></div>`)}
      ${stepTile(1)}${stepTile(2)}
      <h2 class="hp-boardhead hp-wide">Fair play</h2>
      ${ruleTile(FAIR[0], onceFig(), 'hp-wide')}
      ${ruleTile(FAIR[1], `<span class="hp-disc">${icon(FAIR[1].ic)}</span>`, 'hp-wide')}
      ${ruleTile(FAIR[2], art('copies', 'hp-tile__art'))}${ruleTile(FAIR[3], art('removed', 'hp-tile__art'))}
      ${ruleTile(FAIR[4], `<span class="hp-disc">${icon(FAIR[4].ic)}</span>`, 'hp-wide')}
      <h2 class="hp-boardhead hp-wide">This month and all time</h2>
      ${tile('', `<span class="hp-rule__t">This month</span><span class="hp-rule__b">Counts points earned since the 1st.</span>`)}
      ${tile('', `<span class="hp-rule__t">All time</span><span class="hp-rule__b">Counts every point you've earned.</span>`)}
    </div>
    ${reasons()}<div class="app-pad"></div>`;

  // ---------- mount (the back arrow and nav are real but stay on this page) ----------
  S3.mount({ screen: 'S51', nav: 'rank', pushed: true, render: { a: renderA, b: renderB, c: renderC }[V], after: () => {
    document.addEventListener('click', (e) => { if (e.target.closest('[data-nav]')) { e.stopImmediatePropagation(); e.preventDefault(); } }, true);
  } });

  // ---------- timelines ----------
  let timers = [];
  const later = (fn, ms) => timers.push(setTimeout(fn, ms));
  const clear = () => { timers.forEach(clearTimeout); timers = []; };
  const $ = (s) => document.querySelector(s);
  const fill = (m, n) => m.querySelectorAll('.hp-slot').forEach((s, i) => s.classList.toggle('is-in', i < n));
  const setMeter = (m, n, paid) => { fill(m, n); m.querySelector('.hp-token')?.classList.toggle('is-paid', paid); m.setAttribute('aria-label', `${n} of 5 people opened it${paid ? ', 1 point' : ''}`); };

  // A
  function runA() {
    const m = $('[data-meter=stage]'), cap = $('#hp-cap'), count = $('#hp-count'), status = $('#hp-status');
    const steps = [...document.querySelectorAll('.hp-step')];
    const step = (n) => steps.forEach((s, i) => s.classList.toggle('is-on', i <= n));
    const say = (html, n) => { cap.innerHTML = html; if (n !== undefined) count.textContent = `${n} of 5`; };
    const end = () => { step(2); setMeter(m, 5, true); status.innerHTML = S3.statusChip('live'); count.textContent = '5 of 5'; cap.innerHTML = "<b>That's 1 point.</b> Each resource earns 1 point."; };
    if (FINAL) { end(); return; }
    setMeter(m, 0, false); status.innerHTML = S3.statusChip('review'); step(-1); say('', 0);
    const opened = (i) => `${P.tag(OPENERS[i])}<span>opened it</span>`;
    let t = 300; const at = (d, fn) => { t += d; later(fn, t); };
    at(0, () => { step(0); say('<b>You publish it.</b>'); });
    at(1300, () => { step(1); status.innerHTML = S3.statusChip('live'); say('<b>It goes live.</b>'); });
    at(1300, () => { step(2); setMeter(m, 1, false); say(opened(0), 1); });
    at(900, () => { setMeter(m, 2, false); say(opened(1), 2); });
    at(900, () => { say(`${P.tag(OPENERS[0])}<span>opened it again. Still counts as one.</span>`, 2); });
    at(1500, () => { setMeter(m, 3, false); say(opened(2), 3); });
    at(800, () => { setMeter(m, 4, false); say(opened(3), 4); });
    at(800, () => { setMeter(m, 5, false); say(opened(4), 5); });
    at(1000, end);
  }

  // B
  let autoOn = false;
  function runB() {
    const rail = $('.hp-rail'), cardsEl = [...document.querySelectorAll('.hp-card')], dots = [...document.querySelectorAll('.hp-dot')];
    const story = $('[data-meter=story]');
    let storyFilled = false;
    const go = (i, smooth = true) => rail.scrollTo({ left: cardsEl[i].offsetLeft - cardsEl[0].offsetLeft, behavior: smooth ? 'smooth' : 'auto' });
    const fillStory = () => { if (storyFilled) return; storyFilled = true; OPENERS.forEach((_, i) => later(() => fill(story, i + 1), 150 + i * 240)); };
    const setDot = (i) => { dots.forEach((d, k) => d.classList.toggle('is-on', k === i)); if (i >= 2) fillStory(); };
    if (!rail.dataset.wired) {
      rail.dataset.wired = '1';
      const io = new IntersectionObserver((es) => es.forEach((e) => { if (e.isIntersecting) setDot(cardsEl.indexOf(e.target)); }), { root: rail, threshold: 0.6 });
      cardsEl.forEach((c) => io.observe(c));
      dots.forEach((d, i) => d.addEventListener('click', () => { clear(); autoOn = false; go(i); }));
      ['pointerdown', 'wheel', 'touchstart'].forEach((ev) => rail.addEventListener(ev, () => { if (autoOn) { clear(); autoOn = false; } }, { passive: true }));
    }
    storyFilled = false; fill(story, 0);
    if (FINAL) { fill(story, 5); storyFilled = true; go(3, false); setDot(3); return; }
    go(0, false); setDot(0); autoOn = true;
    [1, 2, 3].forEach((i, k) => later(() => go(i), 1700 * (k + 1)));
    later(() => { autoOn = false; }, 1700 * 3 + 400);
  }

  // C
  function runC() {
    const m = $('[data-meter=hero]');
    if (FINAL) { setMeter(m, 5, true); return; }
    setMeter(m, 0, false);
    OPENERS.forEach((_, i) => later(() => setMeter(m, i + 1, false), 450 + i * 420));
    later(() => setMeter(m, 5, true), 450 + 5 * 420 + 250);
  }

  const run = { a: runA, b: runB, c: runC }[V];
  window.HP = { replay() { clear(); run(); } };
  run();
})();

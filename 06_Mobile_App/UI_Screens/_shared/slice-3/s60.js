/* Plix Phase 06 · Slice 3 · S60 Me, shared by S60-me and the moments drawn over it (T3, ICON). Demo data only. */
window.S60 = function (o = {}) {
  const { esc, icon, num, pl, params, offline, loading, failed, guest } = P;
  const { v, me, meTag, statusChip, statusWords } = S3;
  const admin = v === 'admin', dot = v === 'dot', priv = v === 'private', menu = v === 'menu';
  const emptyPubs = params.state === 'empty';
  let pubs = me.pubs.map((p) => Object.assign({}, p));
  if (offline) pubs[0].status = 'waiting';
  if (dot) { pubs[1].status = 'needs-fix'; pubs[1].dot = true; pubs.unshift(pubs.splice(1, 1)[0]); }
  if (priv) pubs[0].status = 'private';
  const pv = S3.q.get('priv'); // the prototype: this student's private resource
  if (pv && pubs.length) (pubs.find((p) => p.id === pv) || pubs[0]).status = 'private';
  if (emptyPubs) pubs = [];
  const ranked = !emptyPubs && me.pts > 0;

  const stat = (val, label) => `<div class="px-stat"><dt class="px-stat__l">${esc(label)}</dt><dd class="px-stat__v">${val}</dd></div>`;
  const header = () => `<section class="px-profile s3-profile" aria-label="Your Tag">
      ${P.avatar(meTag, 128, 'px-avatar--hero')}
      <h1 class="px-profile__handle head__title" dir="auto">${esc(meTag.h)}</h1>
      <div class="s3-profile__meta"><p class="px-profile__meta" dir="auto">${esc(me.uni)}</p>${ranked ? `<span class="s3-mark">${P.art('prf-contributor-mark')}Contributor</span>` : ''}</div>
      ${S3.btn('text', 'Edit Tag', { icon: 'edit', note: 'Edit Tag (S06)' })}
      <dl class="px-stats">${ranked ? stat(`#${num(me.rank)}`, 'Rank') : ''}${stat(num(emptyPubs ? 0 : me.pts), emptyPubs ? 'Points' : me.pts === 1 ? 'Point' : 'Points')}${stat(num(emptyPubs ? 0 : me.helped), (emptyPubs ? 0 : me.helped) === 1 ? 'Student helped' : 'Students helped')}</dl></section>`;

  const why = (p) => `<a class="s3-why px-focusable" href="../S51-how-points-work/index.html?at=reasons" data-go="../S51-how-points-work/index.html?at=reasons" aria-label="See why: ${esc(p.title)}">See why</a>`;
  const reason = (p) => p.status === 'needs-fix' ? `<span class="s3-reason">Add the course code, then publish again. ${why(p)}</span>`
    : p.status === 'removed' ? `<span class="s3-reason">It didn't meet our rules. ${why(p)}</span>`
    : p.status === 'private' ? `<span class="s3-reason s3-muted">Out of Explore. The people it helped still count.</span>`
    : p.status === 'hidden' ? `<span class="s3-reason s3-muted">Hidden until we review the reports.</span>`
    : p.status === 'review' ? `<span class="s3-reason s3-muted">Usually within 24 h.</span>`
    : p.status === 'waiting' ? `<span class="s3-reason s3-muted">Publishes when you're back online.</span>` : '';
  const pubRow = (p) => `<li><div class="px-row px-row--two s3-pub" role="group" aria-label="${esc(`${p.title}, ${statusWords[p.status]}${p.dot ? ', changed' : ''}`)}">
      <span class="px-row__lead s3-lead">${S3.thumb(p)}${p.dot ? '<span class="px-badge px-badge--dot s3-thumbdot" aria-hidden="true"></span>' : ''}</span>
      <span class="px-row__body"><span class="px-row__title" dir="auto">${esc(p.title)}</span>
        <span class="px-row__meta">${P.sizePages(p)}</span>
        <span class="s3-rowline">${statusChip(p.status)}${p.status === 'live' && p.helped ? `<span class="px-row__meta">${P.helped(p.helped)}</span>` : ''}</span>${reason(p)}</span>
      <span class="px-row__trail">${p.status === 'needs-fix' ? S3.btn('text', 'Fix', { note: 'Fix (S40)' }) : `<button class="px-iconbtn px-sl px-focusable" aria-label="More for ${esc(p.title)}" data-more>${icon('more')}</button>`}</span></div></li>`;
  const pubsBlock = () => loading ? `<div aria-hidden="true">${'<div class="s3-skel-row"><span class="px-skel app-skel-page"></span><span class="px-skel-stack"><span class="px-skel px-skel--title app-skel-w80"></span><span class="px-skel px-skel--line app-skel-w40"></span></span></div>'.repeat(3)}</div>`
    : failed ? P.errorBanner("Your publications didn't load.")
    : pubs.length ? `<ul class="s3-group s3-group--row">${pubs.map(pubRow).join('')}</ul>`
    : S3.empty(S3.slotArt('s60-empty-publications-slot', meTag, 'app-art'), 'Nothing published yet. Share what helped you.', '', S3.btn('outlined', 'Open Library', { icon: 'navLibrary', go: '../S10-library/a-pile.html' }));

  // Interests as tiles (review version A, Mikky picked 2026-11-09): the answer is the big text; a missing answer is a recessed tile with a small plus. Same edit routes as the rows they replace.
  // Level is the S08 answer: wire.js paints it through S60Level, on load and after an edit, without reloading the page.
  const SUBJECT_ART = new Set(['accounting','agricultural-and-bioresources-engineering','agricultural-economics','agricultural-economics-and-extension-services','anatomy','architecture','banking-and-finance','biochemistry','botany','business-administration','chemical-engineering','chemistry','civil-engineering','computer-engineering','computer-science','dentistry','ecology','economics','economics-education','electrical-and-electronics-engineering','electrical-engineering','english','estate-management','geography','geology','history-and-international-studies','home-economics','industrial-chemistry','law','mass-communication','mathematics','mechanical-engineering','medical-laboratory-science','medicine-and-surgery','microbiology','nursing','pharmacy','philosophy','physics','physiology','political-science','psychology','public-administration','science-laboratory-technology','sociology','statistics','theatre-arts','zoology']);
  const subjects = (me.subjects || '').split(', ').filter(Boolean);
  const subjectArt = () => { const ids = subjects.map((n) => n.toLowerCase().replace(/\s+/g, '-')).filter((id) => SUBJECT_ART.has(id)).slice(0, 3); return ids.length ? ids.map((id) => P.art(`subjects/${id}`)).join('') : P.art('looking-for/textbooks'); };
  const tileAnswer = (value) => (value ? esc(value) : `<span>Not set</span><span class="s60-plus" aria-hidden="true">${icon('plus')}</span>`);
  const tileAria = (label, value) => (value ? `${label}: ${value}. Edit` : `${label}, not set. Add`);
  const tile = (k, label, value, art, note) => `<button type="button" class="s60-tl s60-tl--${k}${value ? '' : ' s60-tl--gap'} px-focusable" data-note="${esc(note)}" aria-label="${esc(tileAria(label, value))}">
      <span class="s60-tl__top"><span class="s60-tl__l">${label}</span><span class="s60-tl__art">${art}</span></span>
      <span class="s60-tl__a">${tileAnswer(value)}</span></button>`;
  let level = null;
  window.S60Level = (label) => {
    level = label || null;
    const t = document.querySelector('.s60-tl--level'); if (!t) return;
    t.classList.toggle('s60-tl--gap', !level);
    t.setAttribute('aria-label', tileAria('Level', level));
    t.querySelector('.s60-tl__a').innerHTML = tileAnswer(level);
  };
  document.addEventListener('touchstart', () => {}, { passive: true }); // iOS only shows :active once a touch listener exists
  const interests = () => `${S3.sec('Interests')}<div class="s60-tiles">
      ${tile('subjects', 'Course', subjects.join(', '), subjectArt(), 'Edit interests (S02)')}
      ${tile('uni', 'University', guest ? null : me.uni, P.art('subjects/public-administration'), 'Edit university (S04)')}
      ${tile('level', 'Level', level, P.art('s30-finish-picks'), 'Edit level (S08)')}</div>`;
  // Settings lives in the app bar (gear). Admins get one more row: Review, which opens A00. Its value is everything waiting (the sum of A00), and the
  // 48 h takedown clock shows as a status chip under the label at 6 h or less (Slice 4, merge pass 2). Needs slice-4/data-s4.js + s4.js on the page.
  const reviewRow = () => {
    if (!window.S4) return S3.setRow({ icon: 'review', label: 'Review', value: '4 waiting', chev: true, note: 'Review queue (A00)', aria: 'Review, 4 waiting' });
    const W = S4.waiting(), urgent = W.due !== null && W.due <= 6 ? S4.urgent(W.due) : '';
    return S4.setRow({ icon: 'review', label: 'Review', value: num(W.total), urgent, chev: true, go: '../A00-review/index.html', aria: `Review, ${num(W.total)} waiting${urgent ? `. ${S4.dueWords(W.due)}` : ''}` }).replace('class="px-set', 'class="s4-review px-set');
  };
  const more = () => admin && !guest ? `${S3.sec('Admin')}<div class="s3-group s3-group--set">${reviewRow()}</div>` : '';
  // ?land=<publication id>: a push opened Me on this publication. Its row is tinted (highlight-new) and marked current; ?s3focus=.is-landed scrolls to it.
  const land = S3.q.get('land');
  // a landing, or the admin page opened at the end (?scroll=end), starts on whole rows: a row the app bar slices is left out (Slice 4's clip, visibility only)
  if (window.S4 && (land || (admin && S3.q.get('scroll') === 'end'))) S4.clipTop();

  // compact (n055: "too big"): one row, small art, the one action in near-black at the end
  const guestCard = () => `<div class="px-prompt app-prompt" style="--plix-prompt-card-art-size:var(--plix-space-11);align-items:center">${P.art('s60-guest-card')}<div class="px-prompt__body"><p class="px-prompt__title">Back up your notes</p>
      <p class="px-prompt__text">You never need an account to explore or download.</p></div>
      ${S3.btn('filled', 'Sign in', { note: 'Sign-in sheet (S05, reason: back up)' }).replace('<button ', '<button style="background:var(--plix-inverse-surface);color:var(--plix-on-inverse-surface);box-shadow:none" ')}</div>`;

  const skelHead = () => `<div class="s3-skel-stack" role="status" aria-label="Loading your profile"><span class="px-skel s3-skel-hero"></span><span class="px-skel px-skel--title app-skel-w40"></span><span class="px-skel px-skel--line app-skel-w60"></span></div>`;

  S3.mount({
    screen: o.screen || 'S60', nav: 'me', medot: dot, overlay: o.overlay, push: o.push,
    render: () => guest ? `
      ${S3.appbar({ title: 'Me', fade: true, actions: S3.iconBtn('gear', 'Settings', ' data-go="../S62-settings/index.html"') })}
      <h1 class="app-largetitle">Me</h1>
      ${guestCard()}
      ${interests()}${more()}
      <div class="app-pad"></div>` : `
      ${S3.appbar({ title: meTag.h, fade: true, actions: S3.iconBtn('gear', 'Settings', ' data-go="../S62-settings/index.html"') })}
      ${offline ? P.offlineBanner() : ''}
      ${loading ? skelHead() : header()}
      ${!loading && !pubs.length ? interests() : ''}
      ${S3.sec('My publications')}
      ${pubsBlock()}
      ${loading || pubs.length ? interests() : ''}${more()}
      <div class="app-pad"></div>`,
    after: () => {
      const items = [{ label: 'Make private', icon: 'lock', run: () => P.note('Make private (S12-more)') }, { label: 'Share link', icon: 'share', run: () => P.note('Share (S32-share)') }];
      const privItems = [{ label: 'Change password', icon: 'lock', run: () => P.note('Change password (S12-more)') }, { label: 'Make public', icon: 'globe', run: () => P.note('Make public (S12-more)') }, { label: 'Share link', icon: 'share', run: () => P.note('Share link (S12-more)') }];
      // the menu opens from its row's ⋯, right-aligned under the button
      // opens below the button, or above it when there isn't room (the review frame opens it above, so the row stays in view)
      const open = (b, up) => { P.menu(b, (b.closest('.s3-pub')?.getAttribute('aria-label') || '').includes(`, ${statusWords.private}`) ? privItems : items, 's3-rowmenu'); const m = document.querySelector('.app-menu'), mr = document.querySelector('.app-main').getBoundingClientRect(), br = b.getBoundingClientRect();
        m.style.right = `${mr.right - br.right}px`;
        up = up || br.bottom + m.offsetHeight > mr.bottom - 16;
        m.style.top = `${up ? br.top - mr.top - m.offsetHeight : br.bottom - mr.top}px`; };
      document.querySelectorAll('[data-more]').forEach((b) => b.addEventListener('click', () => open(b)));
      if (priv) P.snackbar("It's private now. The people it helped still count.", [{ label: 'Undo' }], { ms: 600000 });
      if (menu) { const b = document.querySelector('[data-more]'); if (b) open(b, true); }
      const landed = land && pubs.find((p) => p.id === land);
      if (landed) {
        const row = [...document.querySelectorAll('.s3-pub')].find((r) => (r.getAttribute('aria-label') || '').startsWith(`${landed.title},`));
        if (row) { row.classList.add('px-highlight', 'is-landed'); row.setAttribute('aria-current', 'true'); }
      }
      o.after?.();
    }
  });
};

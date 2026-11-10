/* n029 bench: two versions of Me and Settings in one real phone. Demo data from the shared S3 data; every function of today's S60 and S62 is kept. */
(function () {
  'use strict';
  const P = window.P, { esc, icon, num } = P;
  const ROOT = '../../../../';
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/n029-me-settings/index.html';
  const me = window.PlixS3Data.me.demo, tag = me.tag, totals = window.PlixS3Data.totals.demo;
  const q = new URLSearchParams(location.search);
  const S = { v: q.get('v') === 'A' ? 'A' : 'B', view: ['guest', 'member', 'settings'].includes(q.get('view')) ? q.get('view') : 'guest', asGuest: false, icon: 'plix', send: 0, open: null };
  const VER = {
    A: { name: 'Tile board', d: "Today Me is one grey card and two rows over an empty page, and Settings is one long list: A turns both into a compact board of sticker tiles, so the screen is full of things you can do and Settings' switches flip right where you see them." },
    B: { name: 'One page', d: "You and Settings on one page behind one switch, with the long groups folded away. Restyled from your two references: pale page, white rounded groups, a centred Tag, one near-black banner with stickers peeking in, and small round arrows." }
  };
  const ICONS = [
    { k: 'plix', name: 'Plix', src: `${ROOT}03_Brand_Identity/shared/brand/logo/app-icon/play-store-icon-512.png` },
    { k: 'peek', name: 'Peek', src: `${ROOT}05b_Illustration/app-icons/v3-tag/svg/01-peek-composite.svg`, total: 'published', need: 1, of: (a, b) => `${num(a)} of ${num(b)} published` },
    { k: 'blep', name: 'Blep', src: `${ROOT}05b_Illustration/app-icons/v3-tag/svg/02-blep-composite.svg`, total: 'helped', need: 5, of: (a, b) => `${num(a)} of ${num(b)} students` },
    { k: 'wink', name: 'Wink', src: `${ROOT}05b_Illustration/app-icons/v1-flat/svg/03-wink-composite.svg`, total: 'sent', need: 5, of: (a, b) => `${num(a)} of ${num(b)} files` },
    { k: 'dogear', name: 'Dog-ear', src: `${ROOT}05b_Illustration/app-icons/v3-tag/svg/04-dogear-composite.svg`, total: 'published', need: 10, of: (a, b) => `${num(a)} of ${num(b)} published` },
    { k: 'chill', name: 'Chill', src: `${ROOT}05b_Illustration/app-icons/v3-tag/svg/05-chill-composite.svg`, total: 'pages', need: 100, of: (a, b) => `${num(a)} of ${num(b)} pages` },
    { k: 'aww', name: 'Aww', src: `${ROOT}05b_Illustration/app-icons/v3-tag/svg/06-aww-composite.svg`, total: 'helped', need: 100, of: (a, b) => `${num(a)} of ${num(b)} students` }
  ];
  const earned = (ic) => ic.k === 'plix' || (!S.asGuest && totals[ic.total] >= ic.need);

  /* ---------- small builders ---------- */
  const art = (id, cls = '') => `<img class="art ${cls}" src="${ROOT}05b_Illustration/svg/${id}.svg" alt="" decoding="async">`;
  const statusChip = (s) => (s === 'live' ? `<span class="px-status px-status--live">${icon('globe')}Live</span>` : `<span class="px-status px-status--review">${icon('clock')}In review</span>`);
  const btnFilled = (label, note) => `<button type="button" class="px-btn px-btn--filled px-btn--block px-focusable" data-note="${esc(note)}">${icon('google')}${esc(label)}</button>`;
  const sw = (on, label) => `<span class="px-switch"><input type="checkbox" role="switch" class="px-switch__input"${on ? ' checked' : ''} aria-label="${esc(label)}"><span class="px-switch__track"></span><span class="px-switch__thumb">${icon('tick')}</span></span>`;
  const seg = (name, opts, cur) => `<div class="px-seg px-seg--block" role="radiogroup" aria-label="${esc(name)}">${opts.map((o, i) => `<button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="${i === cur}" data-seg="${name}" data-i="${i}">${esc(o)}</button>`).join('')}</div>`;
  const thumb = (p) => { window.PlixPages.register(p.id, Object.assign({ code: p.spec.code }, p.spec)); return `<span class="thumb" aria-hidden="true">${P.paper(p.id, 0, 'paper--s')}</span>`; };

  const REASONS = [['s05-reason-backup', 'Back up', 'back up'], ['s05-reason-publish', 'Publish', 'publish'], ['s05-reason-send', 'Send', 'send']];
  const SEND_HELP = ['First-time senders go to Requests.', "Only people you've accepted can send you files.", 'Nobody can send you files.'];
  const SEND_OPT = ['Anyone', 'Accepted', 'No one'];
  const NOTIFS = [['Files sent to you'], ['Send requests'], ['Publication updates', 'Live, needs a fix or removed'], ['Your notes helped people'], ['Top 10 this month'], ['Earned icons']];

  /* the icon tiles, shared; a chosen tile is near-black */
  const iconTile = (ic) => {
    if (earned(ic)) {
      const cur = ic.k === S.icon;
      return `<button type="button" class="t ic px-focusable" ${cur ? 'data-theme="dark" aria-current="true"' : ''} data-press data-choose="${ic.k}" aria-label="${esc(ic.name)} icon, ${cur ? 'current' : 'earned'}"><img class="ic__img" src="${ic.src}" alt=""><span class="t__name">${esc(ic.name)}</span><span class="ic__state">${cur ? `${icon('tick')}Current` : 'Earned'}</span></button>`;
    }
    const have = Math.min(totals[ic.total] || 0, ic.need);
    return `<button type="button" class="t ic px-focusable" data-press data-note="How to earn ${esc(ic.name)} (S62 earn sheet)" aria-label="${esc(ic.name)} icon, not earned yet${S.asGuest ? '' : `, ${ic.of(have, ic.need)}`}"><img class="ic__img art--grey" src="${ROOT}05b_Illustration/svg/s62-icon-slot.svg" alt=""><span class="t__name">${esc(ic.name)}</span>${S.asGuest ? '<span class="ic__state">How to earn</span>' : `<span class="px-progress px-progress--earn"><span class="px-progress__bar" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${Math.round(have / ic.need * 100)}" aria-label="${esc(ic.of(have, ic.need))}"><i style="--value:${have / ic.need * 100}%"></i></span><span class="px-progress__label"><span>${esc(ic.of(have, ic.need))}</span></span></span>`}</button>`;
  };
  const defaultIconRow = (cls) => { const ic = ICONS[0], cur = S.icon === 'plix';
    return `<button type="button" class="t def ${cls} px-focusable" ${cur ? 'data-theme="dark" aria-current="true"' : ''} data-press data-choose="plix" aria-label="Plix icon, the default${cur ? ', current' : ''}"><img class="ic__img" src="${ic.src}" alt=""><span class="r__b"><span class="t__name">Plix</span><span class="t__val">The default icon</span></span><span class="ic__state">${cur ? `${icon('tick')}Current` : ''}</span></button>`; };

  /* ---------- A · Tile board ---------- */
  const A = {
    bar: (gear) => `<div class="bar"><h2 class="bar__t" aria-hidden="true">Me</h2><div class="bar__end">${gear ? `<button type="button" class="px-iconbtn px-focusable" aria-label="Settings" data-to="settings">${icon('gear')}</button>` : ''}</div></div>`,
    guest: () => `${A.bar(true)}<h1 class="large">Me</h1>
      <div class="board">
        <div class="t hero s3">${art('s60-guest-card', 'hero__art')}<p class="hero__t">You never need an account to explore or download.</p><p class="hero__d">Sign in to back up your documents and share your notes.</p>${btnFilled('Sign in with Google', 'Sign-in sheet (S05, reason: back up)')}</div>
        <h2 class="sec">Sign in when you want to</h2>
        ${REASONS.map(([a, n, r]) => `<button type="button" class="t door reason s1 px-focusable" data-press data-note="Sign-in sheet (S05, reason: ${esc(r)})">${art(a)}<span class="t__name">${esc(n)}</span></button>`).join('')}
        <h2 class="sec">Interests</h2>
        <button type="button" class="t door s2 px-focusable" data-press data-note="Edit interests (S02)">${art('s02-studying')}<span class="t__name">Subjects</span><span class="t__val">${esc(me.subjects)}</span></button>
        <button type="button" class="t door s2 px-focusable" data-press data-note="Edit university (S04)">${art('s04-university')}<span class="t__name">University</span><span class="t__val">Not set</span></button>
      </div>`,
    member: () => {
      const [p0, p1, p2] = me.pubs;
      const line = (p) => `<span class="pub__l">${statusChip(p.status)}${p.status === 'live' && p.helped ? `<span class="pub__m">${esc(P.helped(p.helped))}</span>` : ''}</span>`;
      const more = (p) => `<button type="button" class="more px-focusable" aria-label="More for ${esc(p.title)}" data-note="Make private, Share link">${icon('more')}</button>`;
      const half = (p) => `<div class="t pub-h s2" data-press data-note="Open ${esc(p.title)}" role="group" aria-label="${esc(p.title)}"><div class="pub-h__top">${thumb(p)}${more(p)}</div><span class="pub__t">${esc(p.title)}</span><span class="pub__m">${esc(P.sizePages(p))}</span>${line(p)}</div>`;
      return `${A.bar(true)}<h1 class="large">Me</h1>
      <div class="board">
        <section class="t tagt" aria-label="Your Tag">
          <div class="tagt__head">${P.avatar(tag, 64, 'px-avatar--cut')}<button type="button" class="edit-ic px-focusable" aria-label="Edit Tag" data-note="Edit Tag (S06)">${icon('edit')}</button></div>
          <div class="tagt__row">${P.tag(tag)}<span class="tagt__uni"><span>${esc(me.uni)}</span><span class="tagt__mark">${art('prf-contributor-mark', 'art--grey')}Contributor</span></span></div>
        </section>
        <div class="t stat"><span class="stat__v">#${num(me.rank)}</span><span class="stat__l">Rank</span></div>
        <div class="t stat"><span class="stat__v">${num(me.pts)}</span><span class="stat__l">Points</span></div>
        <div class="t stat"><span class="stat__v">${num(me.helped)}</span><span class="stat__l">Students helped</span></div>
        <h2 class="sec">My publications</h2>
        <div class="t pub-w s3" data-press data-note="Open ${esc(p0.title)}" role="group" aria-label="${esc(p0.title)}">${thumb(p0)}<div><span class="pub__t">${esc(p0.title)}</span><span class="pub__m">${esc(P.sizePages(p0))}</span>${line(p0)}</div>${more(p0)}</div>
        ${half(p1)}${half(p2)}
        <h2 class="sec">Interests</h2>
        <button type="button" class="t door s2 px-focusable" data-press data-note="Edit interests (S02)">${art('s02-studying')}<span class="t__name">Subjects</span><span class="t__val">${esc(me.subjects)}</span></button>
        <button type="button" class="t door s2 px-focusable" data-press data-note="Edit university (S04)">${art('s04-university')}<span class="t__name">University</span><span class="t__val">${esc(me.uni)}</span></button>
      </div>`;
    },
    settings: () => {
      const g = S.asGuest;
      return `<div class="bar bar--push"><button type="button" class="px-iconbtn px-focusable" aria-label="Back to Me" data-to="${g ? 'guest' : 'member'}">${icon('back')}</button><h2 class="bar__t">Settings</h2></div>
      <div class="board">
        <h2 class="sec sec--first">App icon</h2>
        ${defaultIconRow('s3')}
        ${ICONS.slice(1).map((ic) => `<div class="s1" style="display:grid">${iconTile(ic)}</div>`).join('')}
        <p class="note">${g ? 'Members earn icons by sharing, scanning and sending. Each one stays yours.' : 'Your launcher may take a moment to show the new icon.'}</p>
        <h2 class="sec">On this phone</h2>
        <label class="t sw s3"><span class="sw__txt"><span class="t__name">Text mode by default</span><span class="t__val">Black and white pages, smaller files</span></span>${sw(false, 'Text mode by default')}</label>
        ${g ? '' : `<label class="t sw s3"><span class="sw__txt"><span class="t__name">Back up on Wi-Fi only</span></span>${sw(true, 'Back up on Wi-Fi only')}</label>`}
        <div class="t s3"><div class="px-progress px-progress--meter"><div class="px-progress__bar" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="12" aria-label="Plix uses 412 MB on this phone"><i style="--value:12%"></i></div><span class="px-progress__label"><span>Plix uses 412 MB on this phone</span><span class="px-progress__value">3.1 GB free</span></span></div></div>
        ${g ? '' : `
        <h2 class="sec">Who can send me files</h2>
        <div class="t send s3">${seg('Who can send me files', SEND_OPT, S.send)}<p class="send__h" data-send-help>${SEND_HELP[S.send]}</p></div>
        <button type="button" class="t row-t s3 px-focusable" data-press data-note="Blocked handles" aria-label="Blocked handles, 2"><span class="row-t__l"><span class="row-t__ico">${icon('prohibit')}</span><span class="t__name">Blocked handles</span></span><span class="row-t__end"><span class="num">2</span>${icon('chev')}</span></button>
        <h2 class="sec">Notifications</h2>
        ${NOTIFS.map(([l, h]) => `<label class="t sw s2"><span class="sw__txt"><span class="t__name">${esc(l)}</span>${h ? `<span class="t__val">${esc(h)}</span>` : ''}</span>${sw(true, l)}</label>`).join('')}
        <p class="note">Plix never sends reminders.</p>`}
        <h2 class="sec">About</h2>
        <button type="button" class="t row-t s2 px-focusable" data-press data-note="Privacy (web)"><span class="row-t__l"><span class="row-t__ico">${icon('shield')}</span><span class="t__name">Privacy</span></span><span class="row-t__end">${icon('openOut')}</span></button>
        <button type="button" class="t row-t s2 px-focusable" data-press data-note="Terms (web)"><span class="row-t__l"><span class="row-t__ico">${icon('fileText')}</span><span class="t__name">Terms</span></span><span class="row-t__end">${icon('openOut')}</span></button>
        ${g ? '' : `
        <h2 class="sec">Account</h2>
        <div class="t acct s3" role="group" aria-label="Signed in as ${esc(tag.h)}"><span class="acct__l">Signed in as</span>${P.tag(tag)}</div>
        <button type="button" class="t row-t s2 px-focusable" data-press data-note="Sign out"><span class="row-t__l"><span class="row-t__ico">${icon('signOut')}</span><span class="t__name">Sign out</span></span></button>
        <button type="button" class="t row-t danger s2 px-focusable" data-press data-note="Delete account (S63)"><span class="row-t__l"><span class="row-t__ico">${icon('del')}</span><span class="t__name">Delete account</span></span></button>`}
      </div>`;
    }
  };

  /* ---------- B · One page, restyled from Mikky's two references (reference supplied by Mikky, source unverified): pale page, white groups, centred Tag, one banner, round arrows ---------- */
  const ra = (name) => `<span class="ra" aria-hidden="true">${icon(name)}</span>`;
  const row = (o) => `<${o.sw !== undefined ? 'label' : 'button'} ${o.sw !== undefined ? '' : 'type="button"'} class="r ${!o.lead && !o.icon ? 'r--plain' : ''} ${o.sw !== undefined ? 'r--sw' : ''} ${o.danger ? 'r--danger' : ''} px-focusable" ${o.sw === undefined ? 'data-press' : ''} ${o.note ? `data-note="${esc(o.note)}"` : ''}>${o.lead || (o.icon ? `<span class="r__ic">${icon(o.icon)}</span>` : '')}<span class="r__b"><span class="r__l">${esc(o.label)}</span>${o.helper ? `<span class="r__h">${esc(o.helper)}</span>` : ''}</span><span class="r__end">${o.value ? `<span class="num">${esc(o.value)}</span>` : ''}${o.sw !== undefined ? sw(o.sw, o.label) : ''}${o.out ? ra('openOut') : ''}${o.chev ? ra('arrowRight') : ''}</span></${o.sw !== undefined ? 'label' : 'button'}>`;
  const bhead = () => `<div class="bhead"><h1 class="bhead__t">Me</h1>${seg('You and Settings', ['You', 'Settings'], S.view === 'settings' ? 1 : 0)}</div>`;
  const banner = (guest) => guest
    ? `<div class="bn">${art('s05-reason-backup', 'bn__a')}${art('prf-milestone-10', 'bn__b')}<div class="bn__txt"><h2 class="bn__t">Back up your notes</h2><p class="bn__d">Keep a copy if you change phones.</p></div><button type="button" class="px-btn bn__btn px-focusable" data-note="Sign-in sheet (S05, reason: back up)">${icon('google')}Sign in with Google</button></div>`
    : `<div class="bn">${art('prf-milestone-50', 'bn__a')}${art('s05-reason-send', 'bn__b')}<div class="bn__txt"><h2 class="bn__t">You've helped ${esc(P.pl(me.helped, 'student', 'students'))}</h2><p class="bn__d">Thanks to the notes you've shared.</p></div><button type="button" class="px-btn bn__btn px-focusable" data-note="Share card">${icon('share')}Share</button></div>`;
  const interests = (uni) => `<div class="g">${row({ icon: 'interests', label: 'Subjects', helper: me.subjects, chev: true, note: 'Edit interests (S02)' })}${row({ icon: 'uni', label: 'University', helper: uni, chev: true, note: 'Edit university (S04)' })}</div>`;
  const fold = (k, label, value, ico, body, flush) => `<div class="fold ${S.open === k ? 'is-open' : ''}" data-fold="${k}"><button type="button" class="r fold__head px-focusable" data-press aria-expanded="${S.open === k}"><span class="r__ic">${icon(ico)}</span><span class="r__b"><span class="r__l">${esc(label)}</span></span><span class="r__end"><span data-v="${k}">${esc(value)}</span><span class="fold__chev">${ra('arrowRight')}</span></span></button><div class="fold__body"><div class="fold__in"><div class="fold__wrap ${flush ? 'fold__wrap--flush' : ''}">${body}</div></div></div></div>`;
  const B = {
    guest: () => `${bhead()}<div class="col">
      <section class="you" aria-label="Guest">${art('s60-guest-card', 'you__art')}<h2 class="you__h">You're exploring as a guest</h2><p class="you__m">You never need an account to explore or download.</p></section>
      ${banner(true)}
      <div class="g">${row({ icon: 'publish', label: 'Publish your notes', chev: true, note: 'Sign-in sheet (S05, reason: publish)' })}${row({ icon: 'send', label: 'Send to a classmate', chev: true, note: 'Sign-in sheet (S05, reason: send)' })}</div>
      ${interests('Not set')}</div>`,
    member: () => `${bhead()}<div class="col">
      <section class="you" aria-label="Your Tag">${P.avatar(tag, 96, 'px-avatar--cut')}<h2 class="you__h">${esc(tag.h)}</h2><p class="you__m"><span>${esc(me.uni)}</span><span class="tagt__mark">${art('prf-contributor-mark', 'art--grey')}Contributor</span></p><button type="button" class="px-btn px-btn--text px-focusable" data-note="Edit Tag (S06)">${icon('edit')}Edit Tag</button></section>
      ${banner(false)}
      <div class="g">${row({ icon: 'ranking', label: 'Rank', value: `#${num(me.rank)}`, chev: true, note: 'Leaderboard (S50)' })}${row({ icon: 'chartBar', label: 'Points', value: num(me.pts), chev: true, note: 'How points work (S51)' })}</div>
      <h2 class="gsec">My publications</h2>
      <div class="g">${me.pubs.map((p) => `<div class="pr" data-press data-note="Open ${esc(p.title)}">${thumb(p)}<div><span class="pub__t">${esc(p.title)}</span><span class="pub__m">${esc(P.sizePages(p))}</span><span class="pub__l">${statusChip(p.status)}${p.status === 'live' && p.helped ? `<span class="pub__m">${esc(P.helped(p.helped))}</span>` : ''}</span></div><button type="button" class="more px-focusable" aria-label="More for ${esc(p.title)}" data-note="Make private, Share link">${icon('more')}</button></div>`).join('')}</div>
      ${interests(me.uni)}</div>`,
    settings: () => {
      const g = S.asGuest;
      const curIcon = ICONS.find((ic) => ic.k === S.icon);
      const tagRow = g
        ? `<div class="g">${row({ lead: `<span class="r__round">${icon('user')}</span>`, label: 'Sign in', helper: 'You never need an account to explore or download.', chev: true, note: 'Sign-in sheet (S05, reason: back up)' })}</div>`
        : `<div class="g">${row({ lead: P.avatar(tag, 48), label: tag.h, helper: me.uni, chev: true, note: 'Edit Tag (S06)' })}</div>`;
      const icons = `${defaultIconRow('')}<div class="iconrow">${ICONS.slice(1).map(iconTile).join('')}</div><p class="note">${g ? 'Members earn icons by sharing, scanning and sending. Each one stays yours.' : 'Your launcher may take a moment to show the new icon.'}</p>`;
      const send = ['Anyone', "Only people I've accepted", 'No one'].map((l, i) => `<label class="px-check fold__radio"><input type="radio" class="px-check__input" name="send"${i === S.send ? ' checked' : ''} data-sendr="${i}"><span class="px-check__box px-check__box--radio"></span><span class="px-check__text"><span>${esc(l)}</span>${i === 0 ? '<span class="px-check__helper">First-time senders go to Requests.</span>' : ''}</span></label>`).join('');
      const notifs = NOTIFS.map(([l, h]) => row({ label: l, helper: h, sw: true })).join('');
      return `${bhead()}<div class="col">
        ${tagRow}
        ${banner(g)}
        <div class="g">
          ${fold('icon', 'App icon', curIcon.name, 'appIcon', icons)}
          ${g ? '' : fold('send', 'Who can send me files', ['Anyone', 'Accepted', 'No one'][S.send], 'send', `${send}${row({ icon: 'prohibit', label: 'Blocked handles', value: '2', chev: true, note: 'Blocked handles' })}`, true)}
          ${g ? '' : fold('notif', 'Notifications', 'All on', 'bell', `${notifs}<p class="note">Plix never sends reminders.</p>`, true)}
        </div>
        <div class="g">
          ${row({ icon: 'textMode', label: 'Text mode by default', helper: 'Black and white pages, smaller files', sw: false })}
          ${g ? '' : row({ icon: 'wifi', label: 'Back up on Wi-Fi only', sw: true })}
          ${row({ icon: 'storage', label: 'Storage', helper: 'Plix uses 412 MB on this phone', value: '3.1 GB free' })}
        </div>
        <div class="g">${row({ icon: 'shield', label: 'Privacy', out: true, note: 'Privacy (web)' })}${row({ icon: 'fileText', label: 'Terms', out: true, note: 'Terms (web)' })}</div>
        ${g ? '' : `<div class="g">${row({ icon: 'signOut', label: 'Sign out', note: 'Sign out' })}${row({ icon: 'del', label: 'Delete account', danger: true, chev: true, note: 'Delete account (S63)' })}</div>`}
      </div>`;
    }
  };

  /* ---------- phone render ---------- */
  const screenEl = document.getElementById('screen');
  function render() {
    const isGuest = S.view === 'guest' || (S.view === 'settings' && S.asGuest);
    const view = S.view;
    const html = (S.v === 'A' ? A : B)[view]();
    const nav = window.PlixNav.bottom('me', { guest: isGuest, libraryBadge: 0, me: tag, icon: P.icon, num, badge: P.badge });
    screenEl.innerHTML = `<div class="phone-root ${S.v === 'B' ? 'vb' : ''}" style="position:absolute;inset:0"><div class="phone-status num">9:41</div><div class="scroll" id="scroll">${html}<div class="pad"></div></div>${nav}<div class="toast" id="toast"><div class="px-snackbar"><span class="px-snackbar__msg"></span></div></div></div>`;
    window.PlixPages.hydrate(screenEl);
    window.PlixNav.reset('me');
    const scroll = document.getElementById('scroll');
    const bar = screenEl.querySelector('.bar:not(.bar--push), .bhead');
    if (bar) { const set = () => bar.classList.toggle('is-scrolled', scroll.scrollTop > 4); scroll.addEventListener('scroll', set, { passive: true }); set(); }
    if (S.v === 'B') screenEl.querySelectorAll('.fold__head').forEach((h) => h.addEventListener('click', () => toggleFold(h.closest('.fold').dataset.fold)));
  }
  function toggleFold(k) {
    const was = S.open === k; S.open = was ? null : k;
    screenEl.querySelectorAll('.fold').forEach((f) => { const on = f.dataset.fold === S.open; f.classList.toggle('is-open', on); f.querySelector('.fold__head').setAttribute('aria-expanded', on); });
  }

  /* ---------- the press ---------- */
  let active = null;
  function pressStart(el, e) {
    const inner = e.target.closest('button, a, label, input');
    if (inner && inner !== el && el.contains(inner)) return;
    const r = el.getBoundingClientRect();
    const scale = r.width / el.offsetWidth || 1;
    const x = (e.clientX - r.left) / scale, y = (e.clientY - r.top) / scale;
    const w = el.offsetWidth, h = el.offsetHeight;
    const ink = el.cloneNode(true);
    ink.removeAttribute('id'); ink.removeAttribute('data-press'); ink.setAttribute('aria-hidden', 'true'); ink.setAttribute('tabindex', '-1');
    ink.classList.add('ink'); ink.setAttribute('data-theme', 'dark');
    ink.style.setProperty('--x', `${x}px`); ink.style.setProperty('--y', `${y}px`); ink.style.setProperty('--r', `${Math.ceil(Math.hypot(Math.max(x, w - x), Math.max(y, h - y)))}px`);
    ink.querySelectorAll('[id]').forEach((n) => n.removeAttribute('id'));
    ink.querySelectorAll('input').forEach((n) => n.remove());
    window.PlixPages.hydrate(ink);
    el.appendChild(ink);
    ink.getBoundingClientRect();
    ink.classList.add('is-on');
    active = { el, ink, at: performance.now() };
  }
  const HOLD = parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--plix-duration-instant')) || 100;
  function pressEnd(commit) {
    if (!active) return;
    const { el, ink, at } = active; active = null;
    if (commit && el.dataset.choose) { choose(el.dataset.choose); return; }
    setTimeout(() => {
      ink.classList.add('is-out');
      const gone = () => ink.remove();
      ink.addEventListener('transitionend', gone, { once: true }); setTimeout(gone, 350);
    }, Math.max(0, HOLD - (performance.now() - at)));
  }
  function choose(k) {
    S.icon = k;
    screenEl.querySelectorAll('[data-choose]').forEach((n) => {
      const on = n.dataset.choose === k;
      n.querySelectorAll('.ink').forEach((i) => i.remove());
      if (on) { n.setAttribute('data-theme', 'dark'); n.setAttribute('aria-current', 'true'); } else { n.removeAttribute('data-theme'); n.removeAttribute('aria-current'); }
      const st = n.querySelector('.ic__state');
      if (st) st.innerHTML = on ? `${icon('tick')}Current` : (n.dataset.choose === 'plix' ? '' : 'Earned');
    });
    const v = screenEl.querySelector('[data-v="icon"]');
    if (v) v.textContent = ICONS.find((ic) => ic.k === k).name;
    toast(`App icon changed to ${ICONS.find((ic) => ic.k === k).name}`);
  }
  screenEl.addEventListener('pointerdown', (e) => {
    const el = e.target.closest('[data-press]'); if (!el || e.button) return;
    if (el.getAttribute('data-theme') === 'dark') return; // already chosen
    pressStart(el, e);
  });
  addEventListener('pointerup', () => pressEnd(true));
  addEventListener('pointercancel', () => pressEnd(false));

  /* ---------- taps ---------- */
  let toastT = 0;
  function toast(msg) {
    const t = document.getElementById('toast'); if (!t) return;
    t.querySelector('.px-snackbar__msg').textContent = msg; t.classList.add('is-on');
    clearTimeout(toastT); toastT = setTimeout(() => t.classList.remove('is-on'), 2200);
  }
  screenEl.addEventListener('click', (e) => {
    if (e.target.closest('.pn-tab')) return;
    const to = e.target.closest('[data-to]');
    if (to) { go(to.dataset.to, to.dataset.to === 'settings' && S.view === 'guest'); return; }
    const segOpt = e.target.closest('[data-seg]');
    if (segOpt) {
      if (segOpt.dataset.seg === 'You and Settings') { const i = +segOpt.dataset.i, g = S.view === 'guest' || (S.view === 'settings' && S.asGuest); if (i === 1) { if (S.view !== 'settings') go('settings', g); } else go(g ? 'guest' : 'member'); return; }
      segOpt.parentNode.querySelectorAll('[data-seg]').forEach((o) => o.setAttribute('aria-checked', o === segOpt));
      S.send = +segOpt.dataset.i;
      const h = screenEl.querySelector('[data-send-help]'); if (h) h.textContent = SEND_HELP[S.send];
      return;
    }
    const n = e.target.closest('[data-note]');
    if (n) toast(n.dataset.note);
  });
  screenEl.addEventListener('change', (e) => {
    if (e.target.dataset.sendr !== undefined) { S.send = +e.target.dataset.sendr; const v = screenEl.querySelector('[data-v="send"]'); if (v) v.textContent = ['Anyone', 'Accepted', 'No one'][S.send]; }
  });
  addEventListener('click', (e) => { if (e.target.closest && e.target.closest('.pn-tab')) { e.stopImmediatePropagation(); e.preventDefault(); toast('Tabs stay on Me on this page'); } }, true);

  /* ---------- switches on the page ---------- */
  /* asGuest: Settings opened from the guest Me (gear or segment) shows the guest rows; the page's three-way switch always shows Settings as a member */
  function go(view, asGuest) {
    S.asGuest = view === 'guest' ? true : view === 'member' ? false : !!asGuest;
    S.view = view; if (view !== 'settings') S.open = null;
    sync();
    render();
  }
  const sv = document.getElementById('sv'), ss = document.getElementById('ss');
  const VERS = ['A', 'B'], VIEWS = [['guest', 'Guest Me'], ['member', 'Member Me'], ['settings', 'Settings']];
  sv.innerHTML = VERS.map((k) => `<button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="${S.v === k}" data-v="${k}">${k} · ${esc(VER[k].name)}</button>`).join('');
  ss.innerHTML = VIEWS.map(([k, l]) => `<button type="button" class="px-seg__opt px-focusable" role="radio" aria-checked="${S.view === k}" data-view="${k}">${l}</button>`).join('');
  sv.addEventListener('click', (e) => { const b = e.target.closest('[data-v]'); if (!b) return; S.v = b.dataset.v; S.open = null; sync(); render(); });
  ss.addEventListener('click', (e) => { const b = e.target.closest('[data-view]'); if (!b) return; S.open = null; go(b.dataset.view, false); });
  function sync() {
    sv.querySelectorAll('button').forEach((b) => b.setAttribute('aria-checked', b.dataset.v === S.v));
    ss.querySelectorAll('button').forEach((b) => b.setAttribute('aria-checked', b.dataset.view === S.view));
    document.querySelectorAll('[data-ver]').forEach((el) => el.style.opacity = el.dataset.ver === S.v ? 1 : .55); // lint-ok: opacity
    try { const u = new URL(location.href); u.searchParams.set('v', S.v); u.searchParams.set('view', S.view); history.replaceState(null, '', u); } catch (e) { /* preview */ }
  }

  /* ---------- version notes + the one button ---------- */
  document.getElementById('vers').innerHTML = `<p class="ver__mine">You picked B. This is B restyled from your references.</p>` +
    `<div class="ver__pick"><button type="button" class="px-btn px-btn--filled px-focusable" id="go">Looks good, put it in</button><span class="ver__status" role="status" id="go-st"></span></div>` +
    VERS.slice().reverse().map((k) => `<section data-ver="${k}"><h3 class="ver__t">${k} · ${esc(VER[k].name)}</h3><p class="ver__d">${esc(VER[k].d)}</p></section>`).join('') +
    `<p class="ver__credit">B's look draws on two references supplied by Mikky, source unverified.</p>`;
  document.getElementById('go').addEventListener('click', async (e) => {
    const b = e.currentTarget, st = document.getElementById('go-st');
    b.disabled = true; st.textContent = 'Sending…';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: 'me-settings: B restyled, go', screen: SCREEN, text: 'Me and Settings' }) });
      if (!r.ok) throw new Error(r.status);
      st.textContent = 'Sent. Thanks.';
    } catch (err) { b.disabled = false; st.textContent = 'That didn’t send. Try again.'; }
  });

  /* the phone fits narrow screens */
  const device = document.getElementById('device');
  const fit = () => { const w = innerWidth; device.style.zoom = w < 450 ? String(Math.min(1, (w - 16) / 402)) : ''; };
  addEventListener('resize', fit); fit();

  sync();
  render();
})();

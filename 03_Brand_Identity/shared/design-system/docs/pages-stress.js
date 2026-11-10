/* Stress test (break-ui craft pass, v0.2.0). One phone-width specimen of the components that render user data,
   fed from five fixtures at the data boundary: Demo · Worst case · One · Empty · 300 pages. The toggle is docs
   chrome, not a Plix component, and the choice lives in the URL (#/stress-test/worst) so a reload keeps it.
   Worst-case values are plausible, or the real limit from the PRD (300 pages, 50 MB). Handles have no limit in
   the PRD yet, so 40 characters is the test value (logged in TOKEN-REQUESTS.md). */
(function () {
  const { esc, hz, nv, art, ui, b, page, fmt, pl, cn } = window.DOCS; // nav: ui.navrow (v0.2.2 capsule)

  const DEMO = {
    label: 'Demo', me: { t: 'butter', e: '🦊', h: '@ade' }, other: { t: 'aqua', e: '🐢', h: '@tolu' },
    uni: 'UNILAG', title: 'MTH 101 notes', size: '2.1 MB', pages: 18, docs: [
      { title: 'MTH 101 notes', size: '2.1 MB', pages: 18, sync: 'synced' },
      { title: 'CHM 102 past questions', size: '4.6 MB', pages: 32, sync: 'waiting' },
      { title: 'PHY 103 lab manual', size: '1.2 MB', pages: 9, sync: 'failed' }],
    rank: 142, points: 7, helped: 35, downloads: 210, badge: 2, tabs: [12, 3, 8, 4], earn: [62, 100], added: 4,
    rows: [[1, 'iris', '🦉', '@bisi', 'UNILAG · helped 120 students', 41], [2, 'teal', '🐙', '@kemi', 'OAU · helped 96 students', 33], [14, 'aqua', '🐢', '@tolu', 'UI · helped 22 students', 9]],
  };
  const WORST = {
    label: 'Worst case', me: { t: 'night', e: '🦁', h: '@oluwaseun_adebayo_okonkwo_ifeanyichukwu' }, other: { t: 'coral', e: '🐝', h: '@jo' },
    uni: 'Obafemi Awolowo University, Ile-Ife (Faculty of Environmental Design and Management)',
    title: 'Ìṣirò Ọ̀rọ̀-Ajé 101: àkọsílẹ̀ ìdánwò àti ìdáhùn', size: '49.9 MB', pages: 300, docs: [
      { title: 'MTH 101 Calculus and Analytic Geometry past questions 2019–2025 (with worked solutions)', size: '49.9 MB', pages: 300, sync: 'failed' },
      { title: '高等数学（上）期末复习笔记与历年真题', size: '12.4 MB', pages: 1, sync: 'waiting' },
      { title: 'ملاحظات الكيمياء العضوية للفصل الثاني', size: '880 KB', pages: 41, sync: 'synced' }],
    rank: 12480, points: 99999, helped: 99999, downloads: 99999, badge: 99999, tabs: [99999, 1, 0, 300], earn: [99999, 100000], added: 300,
    rows: [[1, 'night', '🦁', '@oluwaseun_adebayo_okonkwo_ifeanyichukwu', 'Obafemi Awolowo University, Ile-Ife · helped 99,999 students', 99999], [2, 'coral', '🐝', '@jo', 'भौतिकी विभाग · helped 1 student', 1], [10432, 'sand', '🌵', '@ngozi.chukwuemeka-obi', 'UNN · helped 0 students', 0]],
  };
  const ONE = {
    label: 'One', me: { t: 'sky', e: '🐳', h: '@a' }, other: { t: 'apricot', e: '🦒', h: '@b' }, uni: 'UI', title: 'GST 111', size: '120 KB', pages: 1,
    docs: [{ title: 'GST 111', size: '120 KB', pages: 1, sync: 'synced' }], rank: 1, points: 1, helped: 1, downloads: 1, badge: 1, tabs: [1, 1, 1, 1], earn: [0, 1], added: 1,
    rows: [[1, 'sky', '🐳', '@a', 'UI · helped 1 student', 1]],
  };
  const EMPTY = { ...ONE, label: 'Empty', docs: [], rank: 0, points: 0, helped: 0, downloads: 0, badge: 0, tabs: [0, 0, 0, 0], earn: [0, 100], added: 0, rows: [], pages: 0 };
  const MAX = { ...DEMO, label: '300 pages', title: 'MTH 101 notes', pages: 300, size: '49.9 MB', added: 300, docs: [{ title: 'MTH 101 notes', size: '49.9 MB', pages: 300, sync: 'synced' }] };
  const SETS = { demo: DEMO, worst: WORST, one: ONE, empty: EMPTY, max: MAX };

  const thumb = '<span class="px-row__thumb" aria-hidden="true"><i></i><i></i><i></i><i></i></span>';
  const sync = (k) => ({ synced: `<span class="px-sync">${hz('Tick02')}Backed up</span>`, waiting: `<span class="px-sync px-sync--waiting">${hz('Clock01')}Waiting for Wi-Fi</span>`,
    failed: `<span class="px-sync px-sync--failed">${hz('AlertCircle')}Couldn't back up</span>` })[k];
  const meta = (d) => `${esc(d.size)} · ${cn(d.pages, 'page', 'pages')}`;
  const h3 = (t) => `<h3 class="stress__h">${esc(t)}</h3>`;
  const tabsHtml = (c) => `<div class="px-tabs" role="tablist" aria-label="Library">${['Documents', 'Shared with me', 'Saved', 'Downloads'].map((l, i) =>
    `<button type="button" class="px-tab px-sl" role="tab" aria-selected="${i === 0}">${l}${c[i] > 0 ? `<span class="px-tab__count" aria-label="${cn(c[i], 'item', 'items')}">${fmt(c[i])}</span>` : ''}</button>`).join('')}</div>`;
  const badgeTxt = (n) => (n > 99 ? '99+' : fmt(n));

  function specimen(d) {
    const docs = d.docs.length ? `<div class="px-list px-list--divided">${d.docs.map((x) => `<button type="button" class="px-row px-row--two px-sl"><span class="px-row__lead">${thumb}</span>` +
      `<span class="px-row__body"><span class="px-row__title" dir="auto">${esc(x.title)}</span><span class="px-row__meta">${meta(x)}</span></span><span class="px-row__trail">${sync(x.sync)}</span></button>`).join('')}</div>`
      : `<div class="px-empty px-empty--compact">${art('s10-empty-library', '')}<p class="px-empty__head">Scan your first class.</p><p class="px-empty__body">Each subject stays one document.</p></div>`;
    const nav = `<div class="stress__nav">${ui.navrow('library', { ...d.me, h: d.me.h.replace(/^@/, '') }, { badge: d.badge > 0 ? d.badge : 0 })}</div>`;
    const ranks = d.rows.length ? d.rows.map(([n, t, e, h, m, p]) => ui.rank(n, t, e, h, m, p, n <= 3 ? 'is-top3' : '')).join('') + (d.rank ? ui.rank(d.rank, d.me.t, d.me.e, d.me.h, '', d.points, 'is-you') : '')
      : `<div class="px-empty px-empty--compact">${art('s50-empty-month', '')}<p class="px-empty__head">Be first this month.</p></div>`;
    const stats = [d.rank ? ['#' + fmt(d.rank), 'Rank'] : null, [fmt(d.points), pl(d.points, 'Point', 'Points')], [fmt(d.helped), 'Helped'], [fmt(d.downloads), pl(d.downloads, 'Download', 'Downloads')]].filter(Boolean);
    const strip = d.pages ? `<div class="px-strip" aria-label="Preview, first ${Math.min(3, d.pages)} of ${cn(d.pages, 'page', 'pages')}">${'<span class="px-strip__page"><i></i><i></i><i></i><i></i><i></i></span>'.repeat(Math.min(3, d.pages))}` +
      `${d.pages > 3 ? `<span class="px-strip__more plix-num">+${cn(d.pages - 3, 'page', 'pages')}</span>` : ''}</div>` : '';
    const counter = d.pages ? `<span class="px-counter plix-num" style="justify-self:start">${fmt(Math.min(3, d.pages))} / ${fmt(d.pages)}</span>` : '';
    const grid = d.pages ? `<div class="px-pages">${'<div class="px-session" role="separator" aria-label="Class on Tue 9:00">Tue 9:00</div>'}${Array.from({ length: d.pages }, (_, i) =>
      `<button type="button" class="px-page${i >= d.pages - Math.min(d.added, 3) ? ' is-new' : ''}" aria-label="Page ${fmt(i + 1)}"><span class="px-page__paper"><i></i><i></i><i></i></span><span class="px-page__n plix-num">${fmt(i + 1)}</span></button>`).join('')}</div>` : '';
    const earnPct = d.earn[1] ? Math.round((d.earn[0] / d.earn[1]) * 1000) / 10 : 0;
    return `<div class="stress__phone px-surface">` +
      `<div class="px-appbar"><button type="button" class="px-iconbtn px-sl px-focusable" aria-label="Back">${hz('ArrowLeft02')}</button><p class="px-appbar__title" dir="auto" title="${esc(d.title)}">${esc(d.title)}</p>` +
      `<div class="px-appbar__actions"><button type="button" class="px-iconbtn px-sl px-focusable" aria-label="More options">${hz('MoreVertical')}</button></div></div>` +
      tabsHtml(d.tabs) + docs +
      h3('Resource card and Tag chip') + `<div class="stress__pad">${d.docs.length ? ui.card(d.docs[0].title, `${meta(d.docs[0])}`, { tag: ui.tag(d.me.t, d.me.e, d.me.h), button: true }) : ui.card('Removed resource', 'No longer available', { cls: 'is-removed' })}</div>` +
      h3('Shelf') + `<div class="px-shelf"><div class="px-shelf__head"><p class="px-shelf__title">For you</p>${ui.btn('text', 'See all')}</div><ul class="px-shelf__list">${(d.docs.length ? d.docs : DEMO.docs.slice(0, 1)).map((x) =>
        `<li><button type="button" class="px-shelf-card"><span class="px-shelf-card__thumb" aria-hidden="true"><i></i><i></i><i></i><i></i></span><span class="px-shelf-card__title" dir="auto">${esc(x.title)}</span><span class="px-shelf-card__meta">${meta(x)}</span></button></li>`).join('')}</ul></div>` +
      h3('Rank rows') + `<div>${ranks}</div>` +
      h3('Profile header') + `<div class="px-profile">${ui.avatar(d.me.t, d.me.e, 128, 'px-avatar--hero')}<p class="px-profile__handle">${esc(d.me.h)}</p><p class="px-profile__meta">${esc(d.uni)}</p>` +
        `<dl class="px-stats">${stats.map(([v, l]) => `<div class="px-stat"><dt class="px-stat__l">${l}</dt><dd class="px-stat__v plix-num" style="order:-1">${v}</dd></div>`).join('')}</dl></div>` +
      h3('Request card') + `<div class="stress__pad"><article class="px-request" aria-label="Request from ${esc(d.other.h)}"><div class="px-request__who">${ui.tag(d.other.t, d.other.e, d.other.h)}<span>wants to send you a file</span>` +
        `<button type="button" class="px-iconbtn px-sl px-focusable" aria-label="More options">${hz('MoreVertical')}</button></div><div class="px-card__thumb"><i></i><i></i><i></i><i></i></div>` +
        `<div class="px-request__body"><p class="px-request__title" dir="auto">${esc(d.title)}</p><p class="px-request__meta">${esc(d.size)} · ${cn(Math.max(d.pages, 1), 'page', 'pages')}</p></div>` +
        `<div class="px-request__actions"><div class="px-request__buttons">${ui.btn('tonal', 'Accept')}${ui.btn('text', 'Decline')}</div><p class="px-request__helper">They won't know if you decline.</p></div></article></div>` +
      h3('Page preview and counter') + `<div class="stress__pad" style="display:grid;gap:var(--plix-space-5)">${strip || '<p class="plix-body-small" style="color:var(--plix-ink-muted)">No pages yet.</p>'}${counter}</div>` +
      h3('Earn progress and status') + `<div class="stress__pad" style="display:grid;gap:var(--plix-space-5)"><div class="px-progress px-progress--earn"><div class="px-progress__label"><span>Earn this icon by helping ${cn(d.earn[1], 'student', 'students')}.</span><span class="px-progress__value">${fmt(d.earn[0])} of ${fmt(d.earn[1])}</span></div>` +
        `<div class="px-progress__bar" role="progressbar" aria-label="Earn progress" aria-valuenow="${earnPct}" aria-valuemin="0" aria-valuemax="100"><i style="--value:${earnPct}%"></i></div></div>` +
        `<div style="display:flex;flex-wrap:wrap;gap:var(--plix-space-4);align-items:center"><span class="px-status px-status--waiting">${hz('CloudUpload')}Waiting to publish</span><span class="px-status px-status--needs-fix">${hz('Alert02')}Needs a fix</span>${ui.tag(d.other.t, d.other.e, d.other.h)}</div></div>` +
      h3('Snackbar (tier 1)') + `<div class="stress__pad">${d.added ? ui.snackbar(`Added ${cn(d.added, 'page', 'pages')} to ${d.title}`, ['Undo', 'Move…'], 't1-pages-added') : '<p class="plix-body-small" style="color:var(--plix-ink-muted)">No snackbar: nothing was added.</p>'}</div>` +
      h3(`Page grid (${cn(d.pages, 'page', 'pages')})`) + `<div class="stress__pad">${grid || '<p class="plix-body-small" style="color:var(--plix-ink-muted)">No pages yet.</p>'}</div>` +
      nav + `</div>`;
  }

  const KEYS = ['demo', 'worst', 'one', 'empty', 'max'];
  const cur = () => { const s = location.hash.replace(/^#\/?/, '').split('/')[1]; return KEYS.includes(s) ? s : 'demo'; };
  page({
    id: 'stress-test', group: 'Patterns', title: 'Stress test', keywords: 'worst case break ui long handle plural count 99999 300 pages non-latin edge cases',
    lede: 'The components that show people’s data, fed real worst cases: a 40-character handle, counts of 0, 1 and 99,999, a 300-page document and titles in Yoruba, Chinese, Hindi and Arabic. Flip the data at the bottom of the screen.',
    sections: () => [{ id: 'specimen', title: 'Specimen', html:
      `<p>Each state swaps only the data, never the markup. Every count is grouped and pluralised (<code>Intl.PluralRules</code> here, <code>PlixFormat</code> in Flutter), so you never see "1 students" or "99999". The phone frame is 360 wide, the real container. Tick 1.3× to check Android font scale.</p>` +
      `<div class="stress" id="stress">${specimen(SETS[cur()])}</div>` +
      `<div class="stress__bar" role="radiogroup" aria-label="Data">${KEYS.map((k) => `<button type="button" role="radio" aria-checked="${k === cur()}" data-k="${k}">${SETS[k].label}</button>`).join('')}` +
      `<label><input type="checkbox" id="stress-130"> 1.3×</label></div>` }],
    after(doc) {
      doc.querySelectorAll('.stress__bar [data-k]').forEach((btn) => btn.addEventListener('click', () => { location.hash = '#/stress-test/' + btn.dataset.k; }));
      const box = doc.querySelector('#stress-130');
      const phone = doc.querySelector('.stress__phone');
      let on = false; try { on = sessionStorage.getItem('plix-stress-130') === '1'; } catch (e) {}
      box.checked = on; phone.classList.toggle('plix-font-scale-130', on);
      box.addEventListener('change', () => { phone.classList.toggle('plix-font-scale-130', box.checked); try { sessionStorage.setItem('plix-stress-130', box.checked ? '1' : '0'); } catch (e) {} });
    },
  });
})();

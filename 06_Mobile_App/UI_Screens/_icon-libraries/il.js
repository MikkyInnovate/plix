/* Icon libraries board (2026-11-06). Renders every library from libraries.js (facts) + icons-data.js (glyphs)
   through the real nav bar, NavR3.bottom() from ../_nav-round/r3.js, in its I1 Disc treatment (ic: 1, icon-only). */
(function () {
  'use strict';
  const LIBS = window.IL_LIBS, ICONS = window.IL_ICONS, bar = window.NavR3.bottom;
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  const BAN = 'breaks icons.md §6 ban';
  const KEYS = [['library', 'Library'], ['explore', 'Explore'], ['rank', 'Leaderboard'], ['scan', 'Scan'], ['me', 'Me (guest)']];
  const ROLE = { search: 'Search', sort: 'Sort', more: 'More', back: 'Back', folder: 'Folder', download: 'Download', share: 'Share', delete: 'Delete', settings: 'Settings', bell: 'Bell', plus: 'Plus', check: 'Check' };

  /* ranking: board order is the baseline, then this order */
  const REC = [
    { id: 'phosphor', why: 'MIT with no visible credit, an official Flutter package, and a free Fill twin for every icon, so the selected tab and the Scan button can use real filled glyphs instead of ones we draw. Its own podium (<code>ranking</code>) already sits inside the ban.',
      to: 'Trade-offs: 1,512 icons against Hugeicons’ 6,000+; the weight is fixed per style (Regular is about 1.5); the last release was in 2024.' },
    { id: 'mingcute', why: 'Apache 2.0, line and filled complete (2,263 each) and released this week. It has the softest, friendliest shapes on the board, which suits a student app without going gamey.',
      to: 'Trade-offs: a little heavier than our 1.5 line; no podium (<code>chart-bar</code> stands in); the Flutter package is third party, though it tracks the same version.' },
    { id: 'iconoir', why: 'The smallest change from today: the same 1.5 stroke and round ends, MIT, an official Flutter package released this week, and a plain podium (<code>leaderboard</code>).',
      to: 'Trade-offs: only 288 icons have a solid version (1 of our 5 nav glyphs), so we’d still draw filled states; there’s no document-scan glyph (<code>scanning</code> reads as a barcode).' }
  ];
  const TRADE = 'Credit: only Solar needs a visible credit (CC BY 4.0, and even that is unverified at its source). Remix’s is optional. Iconsax and Untitled UI use their own single-user licences. Everything else is MIT, ISC or Apache, which only needs the notice on the Licences page. ' +
    'Flutter: official packages exist for Hugeicons, Phosphor, Iconoir and Fluent. MingCute, Tabler, Lucide, Solar, Material Symbols, Remix, Iconsax and Heroicons rely on third-party packages; Myna and Untitled UI have none. ' +
    'Filled: free for every icon in Phosphor, MingCute, Solar, Fluent, Material, Remix, Myna, Heroicons and Iconsax; partial in Tabler and Iconoir; none in Hugeicons free, Lucide and Untitled UI. ' +
    'Look: Solar, Iconoir, Myna and Phosphor sit closest to Hugeicons; Material and Remix are the furthest.';
  const STAY = 'Staying on Hugeicons is still a fair choice. Its one gap is filled states, and we already draw those five ourselves (icons.md §4). Switch only if free filled twins across the whole app matter more than 6,000+ icons in one style. Solar is the prettiest match, but don’t ship it until 480 Design’s licence is confirmed.';

  const NOTES = [
    'Every library on the shortlist passed: each allows free commercial use in a shipped app. None was dropped, but three come with conditions you should know about: Remix Icon (custom licence since January 2026), Iconsax and Untitled UI (single-user, no-redistribution licences).',
    'Myna UI Icons is the extra find: a 1.5-stroke, round, MIT set with full solid twins, close to Hugeicons in feel.',
    'Unverified: Solar’s licence at the source (the official repo has no LICENSE file and the Figma Community page returned 403; Iconify lists CC BY 4.0), and whether Iconsax’s free npm set is the same drawing as the classic Iconsax.',
    'Contradictions we found: the npm package.json files for Untitled UI (“MIT”), Iconsax (“MIT”) and Remix 4.9.1 (“Apache-2.0”) disagree with the licence each project actually ships or publishes. We went by the licence text.',
    'Not shown: Lucide’s and Tabler’s sister sets (Feather, Tabler Filled on its own), Material Icons (the older set built into Flutter, superseded by Symbols), and paid tiers. Basil and Lets Icons were skipped because Iconify lists both as CC BY 4.0 (credit needed).',
    'Glyph picks: each library’s nearest match to Library, Explore, Leaderboard, Scan and Me, chosen by eye from its full name list, with no star, trophy, medal, crown or sparkle (icons.md §6). Where a library’s natural leaderboard glyph breaks the ban, it’s shown separately and tagged.',
    'Display only: each SVG keeps its paths exactly. On this page, width and height come from the nav (22 dp) or the sample grid (24 dp), and fixed colours become currentColor. Iconsax’s full-canvas clip paths are dropped so repeated copies don’t share ids. No optical scaling is applied, so every set is shown as its designer drew it.',
    'Files: vendor/<library>/ holds every SVG used here, as downloaded, with its LICENSE (and SOURCE.json listing where each file came from). Rebuild the page data with python3 -I tools/build-data.py.'
  ];

  const g = (lib) => Object.fromEntries(Object.entries(ICONS[lib].nav).map(([k, v]) => [k, { svg: v.svg, s: 1 }]));
  const nav = (lib) => bar({ t: 3, io: true, ic: 1, g: g(lib), active: 'library', guest: true, badge: 0, dot: false });
  const strip = (html, th) => `<div class="strip px-surface" data-theme="${th}"><div class="strip__screen">${html}</div></div>`;
  const tierWord = { official: 'Official', third: 'Third party', none: 'None' };
  const filledWord = (l) => (l.filled === true ? 'Yes' : l.filled === 'partial' ? 'Partly' : 'No');
  const rankOf = (id) => REC.findIndex((r) => r.id === id) + 1;

  /* recommendation */
  const byId = Object.fromEntries(LIBS.map((l) => [l.id, l]));
  document.getElementById('rec-list').innerHTML = REC.map((r) => `<li><strong><a href="#lib-${r.id}">${esc(byId[r.id].name)}</a></strong><p>${r.why}</p><p class="il-to">${r.to}</p></li>`).join('');
  document.getElementById('rec-trade').textContent = TRADE;
  document.getElementById('rec-stay').textContent = STAY;

  /* at a glance + jump list */
  document.getElementById('glance').innerHTML = LIBS.map((l) => `<tr><th scope="row"><a href="#lib-${l.id}">${esc(l.name)}</a></th><td>${esc(l.licence)}</td>
    <td>${/^Yes/.test(l.credit) ? '<span class="il-yes">Yes</span>' : '<span class="il-no">No</span>'}</td><td>${filledWord(l)}</td><td>${esc(l.count.split(' (')[0])}</td>
    <td>${tierWord[l.flutterTier]}</td><td>${esc(l.similar)}</td></tr>`).join('');
  document.getElementById('jump').innerHTML = LIBS.map((l) => `<li><a href="#lib-${l.id}">${esc(l.name)}</a></li>`).join('');

  /* one section per library */
  const ic = (svg, label, name) => `<li class="il-ic">${svg}<span><b>${esc(label)}</b><br>${esc(name)}</span></li>`;
  document.getElementById('libs').innerHTML = LIBS.map((l, i) => {
    const d = ICONS[l.id];
    const r = rankOf(l.id);
    const tags = [];
    if (l.baseline) tags.push('<span class="gp-tag">Baseline: the current set</span>');
    if (r) tags.push(`<span class="gp-tag gp-tag--pick">Pick ${r} of 3</span>`);
    if (l.extra) tags.push('<span class="gp-tag">Extra find</span>');
    if (/^Yes/.test(l.credit)) tags.push('<span class="gp-tag gp-tag--ban">Credit required</span>');
    if (l.flutterTier === 'official') tags.push('<span class="gp-tag">Official Flutter package</span>');
    if (l.filled === true) tags.push('<span class="gp-tag">Filled style free</span>');
    const facts = [
      ['Licence', `<b>${esc(l.licence)}</b>. ${esc(l.licenceNote)}`],
      ['Commercial use in a shipped app', esc(l.commercial)],
      ['Attribution', esc(l.credit)],
      ['Free styles', esc(l.free)],
      ['Line and filled both free', `<b>${filledWord(l)}</b>. ${esc(l.filledNote)}.`],
      ['Icons and latest version', `${esc(l.count)}. ${esc(l.version)}.`],
      ['Flutter', esc(l.flutter)],
      ['Stroke, corners and grid', esc(l.style)]
    ].map(([t, v]) => `<div><dt>${t}</dt><dd>${v}</dd></div>`).join('');
    const html = nav(l.id);
    const glyphs = KEYS.map(([k, t]) => `${t} <code>${esc(d.nav[k].name)}</code>`).join(' · ');
    /* the library's own leaderboard glyph */
    let nat = '';
    if (d.nat && (d.nat.ban || d.nat.name !== d.nav.rank.name)) {
      nat = `<div class="il-card"><h4>Its own leaderboard glyph <span>· ${esc(d.nat.name)}</span></h4><div class="il-nat"><div class="il-nat__g">${d.nat.svg}${d.nat.svg}</div>
        <p>${d.nat.ban ? `<span class="gp-tag gp-tag--ban">${BAN}</span><br>` : ''}The glyph most people would reach for in ${esc(l.name.replace(/ \(.*\)/, ''))}. ${d.nat.ban ? `The bar above uses <code>${esc(d.nav.rank.name)}</code> instead.` : ''}</p></div></div>`;
    } else if (d.nat) {
      nat = `<div class="il-card"><h4>Its own leaderboard glyph <span>· ${esc(d.nat.name)}</span></h4><div class="il-nat"><div class="il-nat__g">${d.nat.svg}${d.nat.svg}</div><p>Already the pick in the bar, and inside the ban: no star, trophy, medal or crown.</p></div></div>`;
    } else {
      nat = `<div class="il-card"><h4>Its own leaderboard glyph</h4><p class="il-src">${esc(l.name)} has no podium or trophy glyph. <code>${esc(d.nav.rank.name)}</code> stands in.</p></div>`;
    }
    const fills = `<div class="il-card"><h4>Filled twins <span>· line at rest, filled in the disc</span></h4><ul class="il-grid">${KEYS.map(([k, t]) => {
      const v = d.nav[k];
      const pair = v.fill ? `<span class="il-pair"><i>${v.svg}</i><i>${v.fill}</i></span>` : `<span class="il-pair"><i>${v.svg}</i><span class="il-none" role="img" aria-label="No free filled version">None</span></span>`;
      return `<li class="il-ic">${pair}<span><b>${t}</b></span></li>`;
    }).join('')}</ul></div>`;
    const samples = `<div class="il-card il-card--wide"><h4>12 everyday icons <span>· 24 dp, ink</span></h4><ul class="il-grid">${d.samples.map((s) => ic(s.svg, ROLE[s.role], s.name)).join('')}</ul></div>`;
    return `<section class="il-lib" id="lib-${l.id}" data-kind="${l.kind}" style="--sw:${l.sw || 1.5}" aria-labelledby="h-${l.id}">
      <div class="vhead"><h3 id="h-${l.id}">${i ? i + '. ' : ''}${esc(l.name)}</h3><div class="il-tags">${tags.join('')}</div><p class="b-p">${esc(l.verdict)}</p></div>
      <dl class="il-facts">${facts}</dl>
      <p class="il-src">Sources: ${l.src.map((u) => `<a href="${esc(u)}" target="_blank" rel="noopener">${esc(u.replace(/^https:\/\//, ''))}</a>`).join(' · ')}</p>
      <div class="vgrid gp-2">
        <div class="vcell"><p class="vcell__name">Light <span>1×, Library active, guest</span></p>${strip(html, 'light')}</div>
        <div class="vcell"><p class="vcell__name">Dark <span>1×, Library active, guest</span></p>${strip(html, 'dark')}</div>
      </div>
      <p class="il-glyphs">${glyphs}</p>
      <div class="il-zooms"><p class="vcell__name">3× <span>light, then dark</span></p>
        <div class="zoomwrap" tabindex="0" role="region" aria-label="${esc(l.name)} nav at 3x, light"><div class="zoom3">${strip(html, 'light')}</div></div>
        <div class="zoomwrap" tabindex="0" role="region" aria-label="${esc(l.name)} nav at 3x, dark"><div class="zoom3">${strip(html, 'dark')}</div></div>
      </div>
      <div class="il-rows">${samples}${fills}${nat}</div>
    </section>`;
  }).join('');
  document.getElementById('notes').innerHTML = NOTES.map((n) => `<li>${esc(n)}</li>`).join('');

  /* the bars are pictures here: no focus stops, no clicks */
  document.querySelectorAll('.strip').forEach((s) => s.setAttribute('inert', ''));

  /* stroke toggle */
  const seg = document.querySelectorAll('.il-seg button');
  seg.forEach((b) => b.addEventListener('click', () => {
    seg.forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
    document.body.classList.toggle('is-matched', b.dataset.sw === 'matched');
  }));
})();

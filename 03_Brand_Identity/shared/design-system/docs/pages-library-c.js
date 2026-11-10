/* Components v0.2.0 (part c): page grid, shelf, Tag maker, app icon tile, page preview, profile header, request card,
   web page shell, Tag sticker, file import. Same nine-section template as pages-components.js.
   Previews use only css/components.css classes and css/tokens.css variables. */
(function () {
  const { D, T, R, esc, hz, nv, cu, ph, art, ui, b, page, withAnat, reduceMotion } = window.DOCS;
  const G = 'Components';
  const S = ['', 'is-hover', 'is-focus', 'is-pressed'];
  const SL = ['Rest', 'Hover', 'Focus', 'Pressed'];
  const row = (html, gap = 12) => `<div style="display:flex;flex-wrap:wrap;gap:${gap}px;align-items:center;justify-content:center">${html}</div>`;
  const col = (html, max = 340) => `<div style="display:grid;gap:12px;width:100%;max-width:${max}px">${html}</div>`;
  const a11y = (items, pairs) => `<ul>${items.map((x) => `<li>${x}</li>`).join('')}</ul>` + (pairs && pairs.length ? '<h3>Contrast</h3><p>From <code>contrast-report.json</code>.</p>' + b.contrast(pairs) : '');
  const meta = (tok, web, fl) => `<span><b>Tokens</b> ${tok}</span><span><b>Web</b> ${web}</span><span><b>Flutter</b> ${fl}</span>`;

  function comp(o) {
    page({
      id: o.id, group: G, title: o.title, keywords: o.keywords, badge: o.badge, lede: o.lede, meta: o.meta,
      after: o.after,
      sections: () => [
        { id: 'preview', title: 'Preview', html: (o.notice || '') + o.preview },
        o.variants && { id: 'variants', title: 'Variants', html: o.variants },
        o.states && { id: 'states', title: 'States', html: o.states },
        o.anatomy && { id: 'anatomy', title: 'Anatomy', html: o.anatomy },
        o.usage && { id: 'usage', title: 'Usage', html: o.usage },
        o.dodont && { id: 'do-dont', title: "Do and don't", html: o.dodont },
        o.tokens && { id: 'tokens', title: 'Tokens', html: o.tokens },
        o.a11y && { id: 'accessibility', title: 'Accessibility', html: o.a11y },
        o.code && { id: 'code', title: 'Code', html: o.code },
      ].filter(Boolean),
    });
  }

  // ---------- shared bits ----------
  const lines = (n = 6) => '<i></i>'.repeat(n);
  const A = (k) => (k ? ` data-anat="${k}"` : '');
  const fit = (html, max = 360) => `<div style="width:100%;max-width:${max}px;min-width:0">${html}</div>`;
  const scale = (html) => `<div class="plix-font-scale-130" style="width:100%;min-width:0;display:flex;justify-content:center">${html}</div>`;
  const cap = (s) => s[0].toUpperCase() + s.slice(1);
  const progress = (pct, label, o = {}) => `<div class="px-progress ${o.cls || ''}"${A(o.anat)}><div class="px-progress__bar" role="progressbar" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${pct}" aria-label="${esc(label)}"><i style="--value:${pct}%"></i></div>` +
    (o.noLabel ? '' : `<span class="px-progress__label"><span>${esc(label)}</span>${o.value ? `<span class="px-progress__value">${esc(o.value)}</span>` : ''}</span>`) + '</div>';
  const ib = (icon, label, cls = '') => `<button type="button" class="px-iconbtn px-sl px-focusable ${cls}" aria-label="${esc(label)}">${hz(icon)}</button>`;
  const menu = (items, o = {}) => `<div class="px-menu" role="menu"${o.label ? ` aria-label="${esc(o.label)}"` : ''}${o.style ? ` style="${o.style}"` : ''}>` +
    items.map(([icon, label, cls]) => `<button type="button" class="px-menu__item px-sl ${cls || ''}" role="menuitem">${hz(icon)}<span>${esc(label)}</span></button>`).join('') + '</div>';

  // ===================== Page grid and session divider (CR-15) =====================
  const tile = (n, o = {}) => {
    const c = o.cls || '';
    const st = [c.includes('is-selected') ? 'selected' : '', c.includes('is-new') ? 'new' : '', c.includes('is-dragging') ? 'moving' : ''].filter(Boolean).join(', ');
    return `<button type="button" class="px-page ${c}" aria-label="Page ${n}${st ? ', ' + st : ''}"${c.includes('is-selected') ? ' aria-pressed="true"' : ''}${A(o.a)}>` +
      `<span class="px-page__paper"${A(o.ap)}>${lines()}<span class="px-page__tick"${A(o.at)}>${hz('Tick02')}</span></span><span class="px-page__n plix-num"${A(o.an)}>${n}</span></button>`;
  };
  const divider = (label, anat) => `<div class="px-session" role="separator" aria-label="Class on ${esc(label)}"${A(anat)}>${esc(label)}</div>`;
  const grid = (o = {}) => `<div class="px-pages" style="width:100%;max-width:${o.w || 328}px">` +
    divider('Mon 9:00', o.anat ? 1 : 0) + [1, 2, 3, 4].map((n) => tile(n, { cls: (o.sel || []).includes(n) ? 'is-selected' : '', ap: o.anat && n === 1 ? 2 : 0, an: o.anat && n === 1 ? 3 : 0 })).join('') +
    divider('Tue 9:00') + [5, 6, 7].map((n) => tile(n, { cls: o.fresh === false ? '' : 'is-new', a: o.anat && n === 5 ? 4 : 0 })).join('') + '</div>';
  const dragGrid = () => `<div class="px-pages" style="width:100%;max-width:328px">${tile(1)}${tile(3, { cls: 'is-dragging' })}${tile(2, { cls: 'is-slot' })}${tile(4)}${tile(5)}${tile(6)}</div>`;
  comp({
    id: 'page-grid', title: 'Page grid and session divider', keywords: 'page grid tile thumbnail pages reorder drag session divider notebook s12 s13 s21 s40 new page highlight',
    lede: 'A document is a notebook that grows one class at a time. The grid shows every page as paper, groups them by the class they came from, and tints the pages you just added.',
    meta: meta('<code>component.page-grid</code>, <code>component.session-divider</code>', '<code>.px-pages</code>, <code>.px-page</code>, <code>.px-session</code>', '<code>PlixPageTile</code>, <code>PlixSessionDivider</code>, <code>PlixDropSlot</code>'),
    preview: b.stage(grid()) + b.note('Example: S12 MTH 101 notes (ex.), with the four pages from Tuesday\'s class just added. The tint holds for 1.5 s, then fades over 300 ms.'),
    variants: b.variants([
      { demo: grid({ fresh: false }), name: 'Grid with session dividers', desc: 'S12 and S13. Three columns at phone width, four from 600 dp (<code>.px-pages--wide</code>). Each class starts with a quiet divider: "Tue 9:00".' },
      { demo: grid(), name: 'Just added', desc: 'Tier 1 (micro). New pages sit on <code>highlight-new</code>, with the snackbar "Added 4 pages to MTH 101 notes · Undo · Move…".' },
      { demo: grid({ sel: [2, 3], fresh: false }), name: 'Selecting', desc: 'S13 and S40. Selected = a 2 dp primary border + a tick. Never colour alone.' },
      { demo: dragGrid(), name: 'Reordering', desc: 'The lifted page grows to 104% and takes the flat sticker shadow (level 2). A 2 dp primary slot shows where it lands. A tick haptic fires on each new slot. No tilt: only the Tag tilts.' },
      { demo: `<div style="display:grid;gap:8px;justify-items:center">${tile(1, { cls: 'px-page--target' })}<span class="plix-body-small" style="color:var(--plix-ink-muted)">Add to MTH 101 notes (ex.)</span></div>`, name: 'Large target thumbnail', desc: 'S21. The document a new scan will join, shown at 96 dp next to its radio.' },
    ], { wide: true }),
    states: b.states([[`<div style="width:96px">${tile(1)}</div>`, 'Rest'], [`<div style="width:96px">${tile(1, { cls: 'is-focus' })}</div>`, 'Focus'], [`<div style="width:96px">${tile(1, { cls: 'is-new' })}</div>`, 'New (highlight)'], [`<div style="width:96px">${tile(1, { cls: 'is-selected' })}</div>`, 'Selected'], [`<div style="width:96px">${tile(1, { cls: 'is-dragging' })}</div>`, 'Dragging'], [`<div style="width:96px">${tile(2, { cls: 'is-slot' })}</div>`, 'Drop slot before'], [`<div style="width:96px"><span class="px-skel" style="aspect-ratio:1/1.414;width:100%"></span></div>`, 'Loading'], [divider('Tue 9:00'), 'Session divider']]) +
      `<h3>Light and dark</h3>` + b.split(() => grid({ w: 300 })) + b.note('Pages are paper in both themes, because a scan is paper. Only the ground around them changes.') +
      `<h3>1.3× text</h3>` + b.stage(scale(grid())) + b.note('Page numbers and dividers grow; the tiles keep their size so the grid never reflows into two columns.'),
    anatomy: b.anatomy(grid({ anat: true }), [['Session divider', '<code>labelMedium</code> in <code>ink-muted</code> between 1 dp lines. The time the class was scanned.'], ['Page', 'Paper, ratio 1 : 1.414, radius 6, 1 dp <code>line</code>.'], ['Page number', '<code>labelSmall</code>, tabular.'], ['New page', '<code>highlight-new</code> ground for 1.5 s, then a 300 ms fade.']], { w: 328 }),
    usage: b.usage(['Every page of one document: S12 document view, S13 select and reorder, S40 choose the pages to publish.', 'S21, to show which document a new scan joins.'], ['Lists of documents. Use the list row or resource card.', 'Showing someone else\'s resource before download. Use the page preview strip.']),
    dodont: b.dodont([
      [[fit(grid({ fresh: false }), 300), 'Group pages by the class they came from, so the notebook reads as one story.'], [fit(`<div class="px-pages">${[1, 2, 3, 4, 5, 6].map((n) => tile(n)).join('')}</div>`, 300), 'Don\'t pour every page into one undivided wall.']],
      [[fit(dragGrid(), 300), 'Lift the dragged page flat, with the sticker shadow.'], [fit(`<div class="px-pages">${tile(1)}<span style="transform:rotate(var(--plix-tag-tilt));display:grid">${tile(3, { cls: 'is-dragging' })}</span>${tile(2)}</div>`, 300), 'Don\'t tilt a page. Only the Tag leans.']],
    ]),
    tokens: b.tokens('page-grid') + b.tokens('session-divider'),
    a11y: a11y(['Each tile is a button labelled "Page 3", plus "selected" or "new" when it is.', 'Reorder also works without dragging: TalkBack actions "Move earlier" and "Move later" on each tile.', 'The new-page tint is never the only signal: the snackbar says how many pages were added.', 'Remove animations: the tint is static, the drag lift has no scale, only the shadow.', 'Tiles are at least 96 dp wide at phone width, well over the 48 dp target.'], [['ink', 'highlight-new'], ['ink-muted', 'background'], ['primary', 'background'], ['on-primary', 'primary']]),
    code: b.code([['Flutter', `GridView.count(
  crossAxisCount: PlixC.pageGridColumns, // 3; PlixC.pageGridColumnsWide (4) from 600 dp
  mainAxisSpacing: PlixC.pageGridGap,
  crossAxisSpacing: PlixC.pageGridGap,
  childAspectRatio: 1 / PlixC.pageGridTileRatio,
  children: [
    for (final p in pages)
      PlixPageTile(
        pageNumber: p.number,
        isNew: p.addedThisSession, // highlight-new for 1.5 s
        selected: selection.contains(p),
        dragging: p == dragged,
        onTap: () => open(p),
        onLongPress: () => startReorder(p),
        child: Image.file(p.thumbnail),
      ),
  ],
);
const PlixSessionDivider(label: 'Tue 9:00');
const PlixDropSlot(active: true);`], ['HTML', `<div class="px-pages">
  <div class="px-session" role="separator" aria-label="Class on Tue 9:00">Tue 9:00</div>
  <button type="button" class="px-page is-new" aria-label="Page 5, new">
    <span class="px-page__paper"><img src="page-5.jpg" alt=""><span class="px-page__tick">…Tick02…</span></span>
    <span class="px-page__n plix-num">5</span>
  </button>
</div>`]]),
  });

  // ===================== Shelf (CR-16) =====================
  const PEOPLE = [['coral', '🎧', '@tolu'], ['aqua', '🐢', '@ade'], ['iris', '🦊', '@kemi'], ['butter', '🌻', '@zara'], ['teal', '📚', '@obi']];
  const RES = [['MTH 101 past questions', '2.1 MB · 18 pages'], ['CHM 102 lecture notes', '4.6 MB · 32 pages'], ['GST 111 summary', '0.9 MB · 6 pages'], ['PHY 101 formula sheet', '0.4 MB · 2 pages'], ['ECO 101 week 1 to 6', '6.2 MB · 41 pages']];
  const shelfCard = (i, o = {}) => {
    const [t, e, h] = PEOPLE[i % PEOPLE.length], [title, m] = RES[i % RES.length];
    return `<li><button type="button" class="px-shelf-card ${o.cls || ''}" aria-label="${esc(title)}, ${esc(m)}, shared by ${h}"${A(o.a)}><span class="px-shelf-card__thumb" aria-hidden="true"${A(o.at)}>${lines()}</span>` +
      `<span class="px-shelf-card__title"${A(o.att)}>${esc(title)}</span><span class="px-shelf-card__meta plix-num"${A(o.am)}>${esc(m)}</span><span style="display:flex">${ui.tag(t, e, h)}</span></button></li>`;
  };
  const shelf = (o = {}) => `<section class="px-shelf" aria-label="${esc(o.title || 'For you')}" style="width:100%;max-width:${o.w || 360}px;min-width:0"${A(o.anat ? 1 : 0)}>` +
    `<div class="px-shelf__head"><p class="px-shelf__title" role="heading" aria-level="3"${A(o.anat ? 2 : 0)}>${esc(o.title || 'For you')}</p>${o.noSeeAll ? '' : ui.btn('text', 'See all', { anat: o.anat ? 3 : 0 })}</div>` +
    `<ul class="px-shelf__list">${(o.items || [0, 1, 2, 3, 4]).map((i, k) => shelfCard(i, { cls: (o.force && o.force[k]) || '', a: o.anat && k === 0 ? 4 : 0, at: o.anat && k === 0 ? 5 : 0 })).join('')}</ul></section>`;
  comp({
    id: 'shelf', title: 'Shelf', keywords: 'shelf carousel horizontal list explore for you popular new fresher see all s30 cards',
    lede: 'A titled row of resources on Explore. Two cards and a peek of the third fit at phone width, so the row reads as something to swipe. "See all" opens the full list.',
    meta: meta('<code>component.shelf</code>', '<code>.px-shelf</code>, <code>.px-shelf-card</code>', '<code>PlixShelf</code>, <code>PlixShelfCard</code>'),
    preview: b.stage(shelf(), { cls: 'stage--left' }) + b.note('Example data (ex.). Shelf names on S30: Fresher shelf, For you, Popular, New.'),
    variants: b.variants([
      { demo: shelf({ w: 340 }), name: 'With See all', desc: 'The default. "See all" is a text button in <code>primary</code>; it opens the filtered list.' },
      { demo: shelf({ w: 340, title: 'Fresher shelf', items: [2, 3, 0], noSeeAll: true }), name: 'Short shelf', desc: 'Three items or fewer: no "See all", nothing more to see.' },
      { demo: `<div style="display:grid;gap:12px;width:100%;max-width:340px;min-width:0">${art('res-card-fresher', '', 'style="width:100%;max-width:240px;height:auto;justify-self:center"')}${shelf({ w: 340, title: 'Fresher shelf', noSeeAll: true })}</div>`, name: 'Fresher shelf with art', desc: 'The 05b <code>res-card-fresher</code> piece can head the first-week shelf: "Somebody already shared it."' },
    ], { wide: true }),
    states: b.states([
      [`<ul class="px-shelf__list" style="padding:0">${shelfCard(0)}</ul>`, 'Rest'], [`<ul class="px-shelf__list" style="padding:0">${shelfCard(0, { cls: 'is-hover' })}</ul>`, 'Hover'],
      [`<ul class="px-shelf__list" style="padding:0">${shelfCard(0, { cls: 'is-focus' })}</ul>`, 'Focus'], [`<ul class="px-shelf__list" style="padding:0">${shelfCard(0, { cls: 'is-pressed' })}</ul>`, 'Pressed'],
      [`<div style="width:144px;display:grid;gap:8px"><span class="px-skel" style="aspect-ratio:1/1.414"></span><span class="px-skel px-skel--title" style="width:90%"></span><span class="px-skel px-skel--line" style="width:60%"></span></div>`, 'Loading'],
    ]) + `<h3>Light and dark</h3>` + b.split(() => shelf({ w: 300 })) + `<h3>1.3× text</h3>` + b.stage(scale(shelf())) + b.note('Titles wrap to three lines before they clip; the card height follows the tallest card in the row.'),
    anatomy: b.anatomy(shelf({ anat: true, w: 360 }), [['Shelf', 'Section with a heading. 16 dp inset, 8 dp below the header.'], ['Title', '<code>titleLarge</code> in <code>ink</code>.'], ['See all', 'Text button in <code>primary</code>.'], ['Card', '144 dp wide, snaps to the inset. 8 dp between cards.'], ['First page', 'The real first page, paper, ratio 1 : 1.414. Title <code>titleSmall</code>, meta <code>bodySmall</code>, the uploader\'s Tag.']], { w: 360 }),
    usage: b.usage(['Explore (S30): Fresher shelf, For you, Popular, New.', 'Any curated row where browsing beats searching.'], ['Search results. Use the resource card list.', 'A person\'s own documents. That is Library.', 'More than four shelves on one screen.']),
    dodont: b.dodont([
      [[fit(shelf({ w: 300 }), 300), 'Let the third card peek so the row reads as scrollable.'], [fit(`<section class="px-shelf"><div class="px-shelf__head"><p class="px-shelf__title">For you</p></div><ul class="px-shelf__list" style="overflow:hidden;flex-wrap:wrap">${shelfCard(0)}${shelfCard(1)}</ul></section>`, 300), 'Don\'t fit exactly two cards: nobody guesses there is more.']],
      [[fit(shelf({ w: 300, items: [0, 1, 2] }), 300), 'Name the shelf for what it holds.'], [fit(shelf({ w: 300, items: [0, 1, 2], title: 'Trending now 🔥' }), 300), 'No hype names or emoji in shelf titles.']],
    ]),
    tokens: b.tokens('shelf'),
    a11y: a11y(['The shelf is a section with a heading, so TalkBack users can jump between shelves.', 'Each card is one button: "MTH 101 past questions, 2.1 MB · 18 pages, shared by @tolu".', 'Swiping is never the only way: "See all" opens the same items as a list.', 'Cards are 144 dp wide, well over the 48 dp target.'], [['ink', 'background'], ['ink-muted', 'background'], ['primary', 'background']]),
    code: b.code([['Flutter', `PlixShelf(
  title: 'For you',
  onSeeAll: () => context.push('/explore/for-you'),
  children: [
    for (final r in forYou)
      PlixShelfCard(
        title: r.title,
        meta: '\${r.sizeLabel} · \${PlixFormat.countNoun(r.pages, \'page\', \'pages\')}', // "1 page", "300 pages"
        thumbnail: Image.network(r.firstPageUrl, fit: BoxFit.cover),
        tag: PlixTagChip(emoji: r.owner.emoji, handle: r.owner.handle, color: PlixTagColors.byId(r.owner.colour)),
        onTap: () => openResource(r),
      ),
  ],
);`], ['HTML', `<section class="px-shelf" aria-label="For you">
  <div class="px-shelf__head">
    <p class="px-shelf__title" role="heading" aria-level="3">For you</p>
    <button type="button" class="px-btn px-btn--text px-sl px-focusable">See all</button>
  </div>
  <ul class="px-shelf__list">
    <li><button type="button" class="px-shelf-card">…</button></li>
  </ul>
</section>`]]),
  });

  // ===================== Tag maker (CR-17) =====================
  const EMO = [['🦊', 'Fox'], ['🐢', 'Turtle'], ['🌻', 'Sunflower'], ['🎧', 'Headphones'], ['📚', 'Books'], ['🍉', 'Watermelon'], ['🚀', 'Rocket'], ['🌙', 'Moon'], ['🧃', 'Juice box'], ['🎨', 'Palette'], ['⚽', 'Football'], ['🦋', 'Butterfly']];
  const TAGS = ['butter', 'apricot', 'coral', 'aqua', 'sky', 'iris', 'sand', 'teal', 'night', 'cocoa'];
  const preview = (t, e, h, anat) => `<span data-maker-avatar style="display:grid"${A(anat ? 1 : 0)}>${ui.avatar(t, e, 128, 'px-avatar--hero')}</span><span data-maker-chip style="display:flex"${A(anat ? 2 : 0)}>${ui.tag(t, e, h)}</span>`;
  const maker = (o = {}) => {
    const e = o.e || '🦊', t = o.t || 'iris', h = o.h || '@tolu';
    const field = ui.field('Handle', { prefix: '@', value: h.slice(1), helper: o.taken ? '@tolu is taken. Try @tolu_b or @tolu2.' : '@tolu is yours.', helperIcon: o.taken ? 'AlertCircle' : 'Tick02', cls: o.taken ? 'is-error' : 'is-success', w: 328, anat: false });
    return `<div class="px-tagmaker" data-maker style="width:100%;max-width:${o.w || 328}px;min-width:0">` +
      (o.noPreview ? '' : `<div class="px-tagmaker__preview" aria-live="polite">${preview(t, e, h, o.anat)}</div>`) +
      (o.noField ? '' : `<div${A(o.anat ? 3 : 0)}>${field}</div>`) +
      `<div${A(o.anat ? 4 : 0)}><p class="px-tagmaker__label">Emoji</p><div class="px-emoji-grid" role="radiogroup" aria-label="Emoji">${EMO.map(([x, n], i) => `<button type="button" class="px-emoji px-sl ${o.focusEmoji && i === 1 ? 'is-focus' : ''}" role="radio" aria-checked="${x === e}" data-e="${x}" aria-label="${n}">${x}</button>`).join('')}</div></div>` +
      `<div${A(o.anat ? 5 : 0)}><p class="px-tagmaker__label">Colour</p><div class="px-swatches" role="radiogroup" aria-label="Tag colour">${TAGS.map((id, i) => `<button type="button" class="px-swatch ${o.focusSwatch && i === 0 ? 'is-focus' : ''}" role="radio" aria-checked="${id === t}" data-tag="${id}" aria-label="${cap(id)}"><span>${hz('Tick02')}</span></button>`).join('')}</div></div></div>`;
  };
  comp({
    id: 'tag-maker', title: 'Tag maker', keywords: 'tag maker create tag emoji colour swatch handle identity onboarding s06 avatar picker',
    lede: 'Your Tag is how people see you: a handle, an emoji and a colour. Never your real name. The maker builds it live, so the sticker you see is the sticker everyone else will see.',
    meta: meta('<code>component.tag-maker</code>', '<code>.px-tagmaker</code>, <code>.px-emoji</code>, <code>.px-swatch</code>', '<code>PlixTagMaker</code>'),
    preview: b.stage(`<div style="display:grid;gap:16px;width:100%;max-width:328px;min-width:0"><p class="plix-headline-small" style="margin:0">Create your Tag</p><p class="plix-body-medium" style="margin:0;color:var(--plix-ink-muted)">Your Tag is how people see you: a handle, an emoji and a colour. Never your real name.</p>${maker()}${ui.btn('filled', 'Done', { block: true })}</div>`) +
      b.note('Live: pick an emoji or a colour and the preview updates. Copy from voice-and-tone §4.1; the handle is an example (ex.).'),
    variants: b.variants([
      { demo: maker(), name: 'Create (S06)', desc: 'Preview, handle, emoji, colour, then "Done". Shown once after sign-in, right before the notification ask.' },
      { demo: maker({ noField: true, e: '🎧', t: 'teal' }), name: 'Edit (S06 from Me)', desc: 'The handle is set, so only emoji and colour change. The preview still leads.' },
    ], { wide: true }),
    states: b.states([
      [`<div class="px-emoji-grid" style="grid-template-columns:repeat(3,48px)"><button type="button" class="px-emoji px-sl" role="radio" aria-checked="false" aria-label="Fox">🦊</button><button type="button" class="px-emoji px-sl is-hover" role="radio" aria-checked="false" aria-label="Turtle">🐢</button><button type="button" class="px-emoji px-sl is-focus" role="radio" aria-checked="false" aria-label="Moon">🌙</button></div>`, 'Emoji: rest, hover, focus'],
      [`<div class="px-emoji-grid" style="grid-template-columns:repeat(2,48px)"><button type="button" class="px-emoji px-sl is-pressed" role="radio" aria-checked="false" aria-label="Rocket">🚀</button><button type="button" class="px-emoji px-sl" role="radio" aria-checked="true" aria-label="Fox">🦊</button></div>`, 'Emoji: pressed, selected'],
      [`<div class="px-swatches" style="grid-template-columns:repeat(3,48px)"><button type="button" class="px-swatch" role="radio" aria-checked="false" data-tag="sky" aria-label="Sky"><span>${hz('Tick02')}</span></button><button type="button" class="px-swatch is-focus" role="radio" aria-checked="false" data-tag="coral" aria-label="Coral"><span>${hz('Tick02')}</span></button><button type="button" class="px-swatch" role="radio" aria-checked="true" data-tag="night" aria-label="Night"><span>${hz('Tick02')}</span></button></div>`, 'Colour: rest, focus, selected'],
      [fit(ui.field('Handle', { prefix: '@', value: 'tolu', helper: '@tolu is yours.', helperIcon: 'Tick02', cls: 'is-success', w: 300 }), 300), 'Handle available'],
      [fit(ui.field('Handle', { prefix: '@', value: 'tolu', helper: '@tolu is taken. Try @tolu_b or @tolu2.', helperIcon: 'AlertCircle', cls: 'is-error', w: 300 }), 300), 'Handle taken'],
      [ui.btn('filled', 'Done', { loading: true }), 'Saving'],
    ], { wide: true }) + `<h3>Light and dark</h3>` + b.split(() => maker({ w: 300 })) + `<h3>1.3× text</h3>` + b.stage(scale(maker({ noPreview: true }))) +
      b.note('At 1.3× the labels and helper grow; emoji cells and swatches keep their 48 dp grid.'),
    anatomy: b.anatomy(maker({ anat: true }), [['Live preview', 'The hero Tag avatar, 128 dp, cut edge + sticker shadow, −8°.'], ['Tag chip', 'How the Tag reads in rows and on cards.'], ['Handle', 'Text field with the fixed "@" prefix and a live check.'], ['Emoji grid', 'Six 48 dp cells. Selected = <code>primary-container</code> fill + 2 dp <code>primary</code> border.'], ['Colours', 'The ten Tag colours, 40 dp in 48 dp targets. Selected = an ink ring with a surface gap + a tick in the Tag\'s text colour.']], { w: 328 }),
    usage: b.usage(['S06, creating and editing the Tag.', 'Nowhere else: the Tag is made once and edited from Me.'], ['Profile photos or real names. Plix never asks for either.', 'Picking colours for anything that isn\'t a Tag.']),
    dodont: b.dodont([
      [[`<div class="px-tagmaker__preview" style="padding:0">${preview('iris', '🦊', '@tolu')}</div>`, 'Lead with the live sticker, so people see what everyone else will see.'], [`<div style="display:grid;gap:8px;justify-items:center"><p class="plix-body-medium" style="margin:0;color:var(--plix-ink-muted)">Preview after saving</p>${ui.btn('outlined', 'Preview')}</div>`, 'Don\'t hide the result behind a save.']],
      [[`<div class="px-swatches" style="grid-template-columns:repeat(2,48px)"><button type="button" class="px-swatch" role="radio" aria-checked="true" data-tag="butter" aria-label="Butter"><span>${hz('Tick02')}</span></button><button type="button" class="px-swatch" role="radio" aria-checked="false" data-tag="sky" aria-label="Sky"><span>${hz('Tick02')}</span></button></div>`, 'Selected colour = ring + tick.'], [`<div class="px-swatches" style="grid-template-columns:repeat(2,48px)"><button type="button" class="px-swatch" data-tag="butter" aria-label="Butter" style="opacity:var(--plix-state-disabled-content)"><span></span></button><button type="button" class="px-swatch" data-tag="sky" aria-label="Sky"><span></span></button></div>`, 'Never fade the others to show the pick. That is colour alone.']],
    ]),
    tokens: b.tokens('tag-maker') + b.note('The avatar and chip read <code>component.tag-avatar</code> and <code>component.tag-chip</code>; see Tag chip and avatar.'),
    a11y: a11y(['Emoji and colours are radio groups. Each emoji has a name ("Fox"), each colour its name ("Butter, selected").', 'The preview is a polite live region: TalkBack reads "@tolu, Iris Tag" after each change.', 'The handle check speaks its result, and the taken state always offers alternatives.', 'Tag text colours are checked on every Tag colour (all ≥ 4.5:1, see Colour).', 'Every cell and swatch is a 48 dp target.'], [['on-primary-container', 'primary-container'], ['primary', 'primary-container'], ['ink', 'background'], ['success', 'surface'], ['error', 'surface']]),
    code: b.code([['Flutter', `PlixTagMaker(
  emojis: const ['🦊', '🐢', '🌻', '🎧', '📚', '🍉'],
  emoji: tag.emoji,
  color: PlixTagColors.byId(tag.colour),
  handle: '@\${tag.handle}',
  onEmojiChanged: (e) => setState(() => tag = tag.copyWith(emoji: e)),
  onColorChanged: (c) => setState(() => tag = tag.copyWith(colour: c.id)),
);`], ['HTML', `<div class="px-emoji-grid" role="radiogroup" aria-label="Emoji">
  <button type="button" class="px-emoji px-sl" role="radio" aria-checked="true" aria-label="Fox">🦊</button>
</div>
<div class="px-swatches" role="radiogroup" aria-label="Tag colour">
  <button type="button" class="px-swatch" role="radio" aria-checked="true" data-tag="iris" aria-label="Iris">
    <span>…Tick02…</span>
  </button>
</div>`]]),
    after(doc) {
      doc.addEventListener('click', (ev) => {
        const btn = ev.target.closest('[data-maker] .px-emoji, [data-maker] .px-swatch');
        if (!btn) return;
        const m = btn.closest('[data-maker]');
        const group = btn.parentElement;
        group.querySelectorAll('[role="radio"]').forEach((x) => x.setAttribute('aria-checked', String(x === btn)));
        const e = (m.querySelector('.px-emoji[aria-checked="true"]') || {}).dataset;
        const t = (m.querySelector('.px-swatch[aria-checked="true"]') || {}).dataset;
        const input = m.querySelector('input');
        const h = '@' + (input && input.value ? input.value : 'tolu');
        const av = m.querySelector('[data-maker-avatar]'), ch = m.querySelector('[data-maker-chip]');
        if (av && e && t) av.innerHTML = ui.avatar(t.tag, e.e, 128, 'px-avatar--hero');
        if (ch && e && t) ch.innerHTML = ui.tag(t.tag, e.e, h);
      });
      doc.querySelectorAll('[data-maker] input').forEach((input) => input.addEventListener('input', () => {
        const m = input.closest('[data-maker]');
        const chip = m.querySelector('[data-maker-chip] .px-tag');
        if (chip) chip.lastChild.textContent = '@' + input.value;
      }));
    },
  });

  // ===================== App icon tile (CR-18) =====================
  const APPI = '../../../../05b_Illustration/app-icons/v3-tag/svg/';
  const DEFAULT_ICON = '../../brand/logo/app-icon/play-store-icon-512.png';
  const iconTile = (kind, o = {}) => {
    const c = o.cls || '';
    if (kind === 'notyet') return `<div class="px-icontile ${c}" role="group" aria-disabled="true" aria-label="Aww icon, not earned yet, 62 of 100 students"${A(o.a)}>${art('s62-icon-slot', '')}<span class="px-icontile__name">Aww</span>${progress(62, '62 of 100 students', { cls: 'px-progress--earn' })}</div>`;
    const cur = kind === 'current';
    const name = o.name || (cur ? 'Plix' : 'Peek');
    const src = o.src || (cur ? DEFAULT_ICON : APPI + '01-peek-composite.svg');
    return `<button type="button" class="px-icontile px-sl px-focusable ${cur ? 'is-current' : ''} ${c}" aria-pressed="${cur}" aria-label="${name} icon, ${cur ? 'current' : 'earned'}"${A(o.a)}>` +
      `<img src="${src}" alt=""${A(o.ai)}><span class="px-icontile__name"${A(o.an)}>${name}</span><span class="px-icontile__state"${A(o.as)}>${cur ? hz('Tick02') + 'Current' : 'Earned'}</span></button>`;
  };
  const picker = (o = {}) => `<div style="display:grid;gap:12px;width:100%;max-width:${o.w || 328}px;min-width:0"><div class="px-icontiles">${iconTile('current')}${iconTile('earned')}${iconTile('earned', { name: 'Blep', src: APPI + '02-blep-composite.svg' })}${iconTile('notyet')}</div>` +
    `<p class="plix-body-small" style="margin:0;color:var(--plix-ink-muted)">Earn this icon by helping 100 students.</p><p class="plix-body-small" style="margin:0;color:var(--plix-ink-muted)">Your launcher may take a moment to show the new icon.</p></div>`;
  comp({
    id: 'app-icon-tile', title: 'App icon tile', keywords: 'app icon picker alternate icon earned current progress s62 settings ship six reward',
    lede: 'The S62 picker for the Ship Six earned icons. Every icon shows how it is earned and how close you are. There is never a lock: an icon you haven\'t earned yet is a promise, not a wall.',
    meta: meta('<code>component.app-icon-tile</code>', '<code>.px-icontile</code>', '<code>PlixAppIconTile</code>, <code>PlixAppIconState</code>'),
    preview: b.stage(`<div style="display:grid;gap:12px;width:100%;max-width:328px"><p class="plix-headline-small" style="margin:0">App icon</p>${picker()}</div>`) + b.note('Copy from voice-and-tone §4.12. "62 of 100 students" is an example (ex.); the icons are the 05b Ship Six files.'),
    variants: b.variants([
      { demo: iconTile('current'), name: 'Current', desc: 'The icon in use: stays white, 2 dp <code>selected-border</code> outline, an Orchid tick and "Current". Three cues.' },
      { demo: iconTile('earned'), name: 'Earned', desc: 'Tap to switch. The launcher note shows once after a switch.' },
      { demo: iconTile('notyet'), name: 'Not yet earned', desc: 'The 05b <code>s62-icon-slot</code> sheet with the kiss-cut waiting, the name and earn progress. Never a padlock, never "unlock".' },
    ]),
    states: b.states([[iconTile('earned'), 'Rest'], [iconTile('earned', { cls: 'is-hover' }), 'Hover'], [iconTile('earned', { cls: 'is-focus' }), 'Focus'], [iconTile('earned', { cls: 'is-pressed' }), 'Pressed'], [iconTile('current'), 'Selected (current)'], [iconTile('notyet'), 'Not yet (disabled)']]) +
      `<h3>Light and dark</h3>` + b.split(() => picker({ w: 300 })) + `<h3>1.3× text</h3>` + b.stage(scale(picker())) + b.note('Names and states wrap inside the tile; the grid drops a column before anything clips.'),
    anatomy: b.anatomy(`<div class="px-icontiles" style="grid-template-columns:repeat(2,96px)">${iconTile('current', { a: 1, ai: 2, an: 3, as: 4 })}${iconTile('notyet', { a: 5 })}</div>`, [['Tile', '96 dp, radius 12, 1 dp <code>line</code>, 8 dp padding.'], ['Icon', 'The real launcher icon at 64 dp.'], ['Name', '<code>labelMedium</code>.'], ['State', '"Current" with a tick, or "Earned". <code>bodySmall</code>.'], ['Not yet', 'Slot art + earn progress (<code>component.progress.earn</code>), 6 dp bar.']], { w: 220 }),
    usage: b.usage(['S62 App icon, the only place icons are chosen.', 'The earned-icon moment links here with "Use it".'], ['Showing achievements elsewhere. The profile shows the contributor mark instead.', 'Anything paid. Icons are only ever earned.']),
    dodont: b.dodont([
      [[iconTile('notyet'), 'Show the way to earn it, with real progress.'], [`<div class="px-icontile" aria-disabled="true">${hz('Lock')}<span class="px-icontile__name">Aww</span><span class="px-icontile__state">Locked</span></div>`, 'Never a padlock or "Locked". Plix doesn\'t gate.']],
      [[iconTile('current'), 'Mark the current icon with a ring, a tick and the word.'], [`<button type="button" class="px-icontile" style="box-shadow:inset 0 0 0 var(--plix-border-strong) var(--plix-primary)"><img src="${DEFAULT_ICON}" alt=""><span class="px-icontile__name">Plix</span></button>`, 'A ring alone is colour alone.']],
    ]),
    tokens: b.tokens('app-icon-tile') + b.note('<b>Selected state (2026-11-08, Mikky).</b> A selected chip, row, segment or tile stays white (<code>surface</code>) with ink text. A 1.5 dp (chips, segments) or 2 dp (rows, tiles) <code>selected-border</code> outline and an Orchid check carry the choice: Orchid 500 in light (4.64:1 on white), Orchid 400 in dark. The outline is an inset box-shadow, so nothing shifts on toggle. Press stays a neutral tint. The filled button, the active nav tab and badges keep their Orchid.') + b.tokens('progress', { only: ['earn', 'height', 'track', 'indicator', 'label'] }),
    a11y: a11y(['Each earned tile is a toggle button: "Peek icon, earned", and "Plix icon, current" with <code>aria-pressed</code>.', 'Not-yet tiles are a group, read in full: "Aww icon, not earned yet, 62 of 100 students".', 'Progress is a real progressbar with the numbers, never a bar alone.', 'Tiles are 96 dp, over the 48 dp target.'], [['on-primary-container', 'primary-container'], ['primary', 'primary-container'], ['ink', 'surface'], ['ink-muted', 'surface'], ['primary', 'surface-container-high']]),
    code: b.code([['Flutter', `GridView.count(crossAxisCount: 3, children: [
  PlixAppIconTile(name: 'Plix', state: PlixAppIconState.current, iconAsset: 'icons/app/plix.png', onTap: null),
  PlixAppIconTile(name: 'Peek', state: PlixAppIconState.earned, iconAsset: 'icons/app/01-peek.png', onTap: () => setIcon('peek')),
  const PlixAppIconTile(
    name: 'Aww',
    state: PlixAppIconState.notYet, // shows illustration/s62-icon-slot.svg, never a lock
    earnLine: 'Earn this icon by helping 100 students.',
    current: 62,
    target: 100,
  ),
]);`]]),
  });

  // ===================== Page preview strip and counter (CR-19) =====================
  const strip = (o = {}) => `<div style="width:100%;max-width:${o.w || 416}px;min-width:0"${A(o.anat ? 1 : 0)}><div class="px-strip" role="list" aria-label="First 3 of 18 pages">` +
    [1, 2, 3].map((n) => `<span class="px-strip__page" role="listitem" aria-label="Page ${n}"${A(o.anat && n === 1 ? 2 : 0)}>${lines()}</span>`).join('') +
    `<span class="px-strip__more plix-num" role="listitem"${A(o.anat ? 3 : 0)}>+15 pages</span></div></div>`;
  const counter = (txt = '3 / 18', anat) => `<span class="px-counter plix-num" aria-label="Page ${txt.split(' / ')[0]} of ${txt.split(' / ')[1]}"${A(anat)}>${txt}</span>`;
  const reader = (o = {}) => `<div style="position:relative;width:100%;max-width:${o.w || 260}px;display:grid">` +
    `<span class="px-strip__page" style="width:100%;aspect-ratio:1/1.414;padding:var(--plix-space-8) var(--plix-space-7);gap:var(--plix-space-4)">${lines(10)}</span>` +
    `<span style="position:absolute;left:0;right:0;bottom:var(--plix-space-5);display:flex;justify-content:center">${counter(o.txt, o.anat)}</span></div>`;
  comp({
    id: 'page-preview', title: 'Page preview and counter', keywords: 'page preview strip document preview reader viewer counter pages s32 s33 thumbnail first pages',
    lede: 'Before you download, S32 shows the first three real pages, so you know it\'s the right notes. While reading, S33 keeps a quiet counter of where you are.',
    meta: meta('<code>component.page-strip</code>, <code>component.page-counter</code>', '<code>.px-strip</code>, <code>.px-counter</code>', '<code>PlixPageStrip</code>, <code>PlixPageCounter</code>'),
    preview: b.stage(`<div style="display:grid;gap:24px;justify-items:center;width:100%;min-width:0">${strip()}${reader()}</div>`) + b.note('Example: an 18-page resource (ex.). Pages are paper in both themes.'),
    variants: b.variants([
      { demo: strip({ w: 330 }), name: 'Preview strip (S32)', desc: 'The first 3 pages at 96 dp, then a "+15 pages" tile. Scrolls sideways when it doesn\'t fit.' },
      { demo: `<div style="display:flex;gap:8px">${['', '', ''].map(() => `<span class="px-strip__page">${lines()}</span>`).join('')}</div>`, name: 'Short document', desc: 'Three pages or fewer: just the pages, no count tile.' },
      { demo: reader({ w: 220 }), name: 'Reader counter (S33)', desc: '"3 / 18" on <code>inverse-surface</code>, so it reads over any page. It hides while you scroll and returns when you stop.' },
    ], { wide: true }),
    states: b.states([
      [counter('1 / 18'), 'First page'], [counter('3 / 18'), 'Reading'], [counter('18 / 18'), 'Last page'],
      [`<div style="display:flex;gap:8px">${[1, 2].map(() => '<span class="px-skel" style="width:96px;aspect-ratio:1/1.414"></span>').join('')}</div>`, 'Loading pages'],
      [`<span class="px-strip__more" style="width:96px;aspect-ratio:1/1.414">${hz('Refresh')}</span>`, 'Page failed to load'],
    ], { wide: true }) + `<h3>Light and dark</h3>` + b.split(() => `<div style="display:grid;gap:16px;justify-items:center;width:100%;min-width:0">${strip({ w: 300 })}${counter()}</div>`) +
      `<h3>1.3× text</h3>` + b.stage(scale(`<div style="display:grid;gap:16px;justify-items:center;width:100%;min-width:0">${strip()}${counter()}</div>`)),
    anatomy: b.anatomy(`<div style="display:grid;gap:24px;justify-items:center">${strip({ anat: true, w: 416 })}${reader({ w: 200, anat: 4 })}</div>`, [['Strip', 'A horizontal list, 8 dp gaps.'], ['Page', 'The real page, 96 dp wide, paper, radius 6, 1 dp <code>line</code>.'], ['More tile', '<code>surface-container</code> with "+15 pages" in <code>titleSmall</code>, tabular.'], ['Counter', '28 dp, radius 10, <code>inverse-surface</code>, <code>labelMedium</code> tabular.']], { w: 416 }),
    usage: b.usage(['S32 resource detail: the first pages before Download.', 'S33 reader: where you are in the document.'], ['Your own document. S12 shows every page in the page grid.', 'More than three preview pages. The download is the full look.']),
    dodont: b.dodont([
      [[strip({ w: 300 }), 'Show the real first pages and say how many more.'], [`<div style="display:flex;gap:8px">${[1, 2, 3].map(() => '<span class="px-strip__page" style="filter:blur(2px)"><i></i><i></i><i></i></span>').join('')}</div>`, 'Never blur or tease the preview. It\'s free.']],
      [[counter('3 / 18'), 'Tabular figures, so the counter doesn\'t jitter as you turn pages.'], [`<span class="px-counter" style="font-variant-numeric:proportional-nums">Page 3 of 18 pages total</span>`, 'Keep it to "3 / 18".']],
    ]),
    tokens: b.tokens('page-strip') + b.tokens('page-counter'),
    a11y: a11y(['The strip is a list: "First 3 of 18 pages", each item "Page 1".', 'The counter reads "Page 3 of 18", not "3 slash 18".', 'The reader announces the page when it settles, not on every scroll frame.'], [['on-inverse-surface', 'inverse-surface'], ['ink', 'surface-container'], ['ink-muted', 'surface']]),
    code: b.code([['Flutter', `PlixPageStrip(
  pages: [for (final url in resource.previewUrls.take(3)) Image.network(url, fit: BoxFit.cover)],
  totalPages: resource.pageCount, // shows "+15 pages" when there are more
  onTap: openReader,
);

// S33 reader overlay
Positioned(
  bottom: PlixSpace.s5,
  left: 0,
  right: 0,
  child: Center(child: PlixPageCounter(current: page, total: resource.pageCount)),
);`]]),
  });

  // ===================== Profile header and stats (CR-20) =====================
  const STATS = [['#142', 'Rank'], ['7', 'Points'], ['35', 'Helped'], ['1,204', 'Downloads']];
  const profile = (o = {}) => `<div class="px-profile" style="width:100%;max-width:${o.w || 360}px;min-width:0"${A(o.anat ? 1 : 0)}>` +
    `<span style="display:grid"${A(o.anat ? 2 : 0)}>${ui.avatar(o.t || 'iris', o.e || '🦊', 128, 'px-avatar--hero')}</span>` +
    `<p class="px-profile__handle"${A(o.anat ? 3 : 0)}>${esc(o.h || '@tolu')}</p><p class="px-profile__meta"${A(o.anat ? 4 : 0)}>${esc(o.uni || 'University of Lagos')}</p>` +
    `<dl class="px-stats"${A(o.anat ? 5 : 0)}>${(o.stats || STATS).map(([v, l], i) => `<div class="px-stat"><dt class="px-stat__l">${l}</dt><dd class="px-stat__v plix-num" style="order:-1"${A(o.anat && i === 0 ? 6 : 0)}>${v}</dd></div>`).join('')}</dl></div>`;
  comp({
    id: 'profile-header', title: 'Profile header', keywords: 'profile header me stats rank points helped downloads tag avatar hero s60 s61 public profile',
    lede: 'The top of Me (S60) and of someone\'s public profile (S61). The Tag is the hero; the numbers underneath are real, and they only ever say what someone has given.',
    meta: meta('<code>component.profile-header</code>', '<code>.px-profile</code>, <code>.px-stats</code>', '<code>PlixProfileHeader</code>, <code>PlixStat</code>'),
    preview: b.stage(profile()) + b.note('Example data (ex.): @tolu, University of Lagos, #142 this month, 7 points, helped 35 students, 1,204 downloads.'),
    variants: b.variants([
      { demo: profile({ w: 320 }), name: 'You (S60)', desc: 'Rank, points, helped and downloads. Edit Tag and settings sit in the app bar.' },
      { demo: profile({ w: 320, t: 'coral', e: '🎧', h: '@ade', uni: 'University of Ibadan', stats: [['12', 'Points'], ['64', 'Helped'], ['2,310', 'Downloads']] }), name: 'Someone else (S61)', desc: 'Public numbers only. Their resources list follows.' },
      { demo: profile({ w: 320, t: 'butter', e: '🌻', h: '@zara', uni: 'University of Nairobi', stats: [['0', 'Points'], ['0', 'Helped']] }), name: 'Just started', desc: 'Zeros are shown honestly, never hidden or padded. "Nothing published yet." follows below.' },
    ], { wide: true }),
    states: b.split(() => profile({ w: 300 })) + `<h3>1.3× text</h3>` + b.stage(scale(profile({ h: '@oluwaseun_adebayo', uni: 'Obafemi Awolowo University' }))) +
      b.note('Long handles wrap; they never truncate. At 1.3× the four stats wrap to two rows of two.') +
      `<h3>Loading</h3>` + b.stage(`<div class="px-profile" style="width:100%;max-width:320px"><span class="px-skel" style="width:128px;height:128px;border-radius:var(--plix-radius-3xl)"></span><span class="px-skel px-skel--title" style="width:40%"></span><span class="px-skel px-skel--line" style="width:55%"></span></div>`),
    anatomy: b.anatomy(profile({ anat: true }), [['Header', 'Centred, 24 dp top padding.'], ['Tag avatar', '128 dp hero: cut edge, sticker shadow, −8°.'], ['Handle', '<code>headlineMedium</code>.'], ['University', '<code>bodyMedium</code> in <code>ink-muted</code>.'], ['Stats', 'Up to four, between 1 dp lines. Wraps at 1.3×.'], ['Value', '<code>titleLarge</code>, tabular; the label in <code>bodySmall</code> below.']], { w: 360 }),
    usage: b.usage(['S60 Me (signed in) and S61 public profile.'], ['Guests. S60 shows the guest prompt card instead.', 'Follower counts or likes. Plix has neither.', 'A rank change ("−3 places"). Never a delta.']),
    dodont: b.dodont([
      [[profile({ w: 280, stats: [['7', 'Points'], ['35', 'Helped']] }), 'Show what someone gave: points and people helped.'], [profile({ w: 280, stats: [['−3', 'Places'], ['12', 'Followers']] }), 'No rank drops, no follower counts.']],
    ]),
    tokens: b.tokens('profile-header') + b.note('The avatar reads <code>component.tag-avatar</code> at 128.'),
    a11y: a11y(['The handle is the screen heading. The avatar is decorative (the handle carries the name); TalkBack reads "@tolu, Iris Tag" once on the header.', 'Stats are a description list read value first: "142, Rank".', 'All numbers use tabular figures.'], [['ink', 'background'], ['ink-muted', 'background']]),
    code: b.code([['Flutter', `PlixProfileHeader(
  emoji: me.emoji,
  color: PlixTagColors.byId(me.colour),
  handle: '@\${me.handle}',
  university: me.university, // optional
  stats: [
    PlixStat(value: '#\${PlixFormat.count(me.rank)}', label: 'Rank'),
    PlixStat(value: PlixFormat.count(me.points), label: 'Points'),
    PlixStat(value: PlixFormat.count(me.helped), label: 'Helped'),
    PlixStat(value: PlixFormat.count(me.downloads), label: 'Downloads'),
  ],
);`]]),
  });

  // ===================== Request card (CR-22) =====================
  const request = (o = {}) => `<article class="px-request" aria-label="Request from @tolu" style="width:100%;max-width:${o.w || 360}px"${A(o.anat ? 1 : 0)}>` +
    `<div class="px-request__who"><span style="display:flex"${A(o.anat ? 2 : 0)}>${ui.tag('coral', '🎧', '@tolu')}</span><span>wants to send you a file</span>` +
    `<button type="button" class="px-iconbtn px-sl px-focusable" aria-label="More options for this request" aria-haspopup="menu"${A(o.anat ? 3 : 0)}>${hz('MoreVertical')}</button></div>` +
    `<div class="px-card__thumb" aria-hidden="true"${A(o.anat ? 4 : 0)}>${lines()}</div>` +
    `<div class="px-request__body"><p class="px-request__title"${A(o.anat ? 5 : 0)}>MTH 101 past questions</p><p class="px-request__meta plix-num">2.1 MB · 18 pages</p></div>` +
    `<div class="px-request__actions"><div class="px-request__buttons"${A(o.anat ? 6 : 0)}>${ui.btn('tonal', 'Accept', { loading: o.loading, cls: o.acc || '' })}${ui.btn('text', 'Decline', { cls: o.dec || '' })}</div>` +
    `<p class="px-request__helper">They won't know if you decline.</p></div></article>`;
  comp({
    id: 'request-card', title: 'Request card', keywords: 'request card send file incoming accept decline block report s17 requests inbox',
    lede: 'Someone you haven\'t accepted wants to send you a file. The card shows who, what and how big, and lets you answer in one tap. They won\'t know if you decline.',
    meta: meta('<code>component.request-card</code>', '<code>.px-request</code>', '<code>PlixRequestCard</code>'),
    preview: b.stage(request()) + b.note('Copy from voice-and-tone §4.9; the sender and file are examples (ex.).'),
    variants: b.variants([
      { demo: request({ w: 340 }), name: 'Incoming request', desc: 'Sender Tag, the first page, title and size, then Accept (tonal) and Decline (text). A list of requests never becomes a row of filled buttons.' },
      { demo: `<div style="display:grid;gap:8px;justify-items:end;width:100%;max-width:340px">${request({ w: 340 })}${menu([['UserBlock01', 'Block @tolu'], ['Flag02', 'Report']], { label: 'Request options'})}</div>`, name: 'Overflow open', desc: 'Block and Report live in the overflow menu, away from the everyday answer.' },
    ], { wide: true }),
    states: b.states([
      [request({ w: 300 }), 'Rest'], [request({ w: 300, acc: 'is-focus' }), 'Focus on Accept'], [request({ w: 300, dec: 'is-pressed' }), 'Decline pressed'],
      [request({ w: 300, loading: true }), 'Accepting'], [request({ w: 300, acc: 'is-disabled' }), 'Disabled (offline)'],
    ], { wide: true }) + `<h3>Light and dark</h3>` + b.split(() => request({ w: 300 })) + `<h3>1.3× text</h3>` + b.stage(scale(request())) +
      b.note('Accepting: the file joins Shared with me and a quiet toast confirms. Declining removes the card with no message to the sender.'),
    anatomy: b.anatomy(request({ anat: true }), [['Card', '<code>surface</code>, radius 12, 1 dp <code>line</code>, 16 dp padding.'], ['Sender', 'Their Tag chip + "wants to send you a file".'], ['Overflow', '48 dp: Block, Report.'], ['First page', 'The real first page, 72 dp (<code>card.thumbnail.width</code>).'], ['Title and size', '<code>titleMedium</code>; size and pages in <code>bodySmall</code>, tabular.'], ['Answer', 'Tonal Accept, text Decline, then the reassurance line.']], { w: 360 }),
    usage: b.usage(['S17 Requests: files from people you haven\'t accepted.'], ['Files from people you already accept. Those land straight in Shared with me.', 'Anything that needs a reason to decline. Declining is silent.']),
    dodont: b.dodont([
      [[request({ w: 280 }), 'Say who, what and how big, and reassure.'], [`<article class="px-request" style="max-width:280px"><div class="px-request__who"><span>New file from a user</span></div><div class="px-request__actions"><div class="px-request__buttons">${ui.btn('filled', 'OK')}</div></div></article>`, 'Don\'t hide the sender or the file behind "OK".']],
      [[`<div class="px-request__buttons">${ui.btn('tonal', 'Accept')}${ui.btn('text', 'Decline')}</div>`, 'Tonal Accept: a list of requests stays calm.'], [`<div class="px-request__buttons">${ui.btn('filled', 'Accept')}${ui.btn('danger', 'Decline')}</div>`, 'No filled or danger buttons per card. Declining isn\'t destructive.']],
    ]),
    tokens: b.tokens('request-card'),
    a11y: a11y(['The card is an article labelled "Request from @tolu"; the Tag reads "@tolu, Coral Tag".', 'Accept and Decline are full-size buttons; the overflow has its own label.', 'After Accept or Decline, focus moves to the next card, or to the empty state when none are left.'], [['ink', 'surface'], ['ink-muted', 'surface'], ['on-primary-container', 'primary-container'], ['primary', 'surface']]),
    code: b.code([['Flutter', `PlixRequestCard(
  senderEmoji: r.sender.emoji,
  senderHandle: '@\${r.sender.handle}',
  senderColor: PlixTagColors.byId(r.sender.colour),
  title: r.title,
  meta: '\${r.sizeLabel} · \${PlixFormat.countNoun(r.pages, \'page\', \'pages\')}',
  thumbnail: Image.network(r.firstPageUrl, fit: BoxFit.cover),
  onAccept: () => accept(r),
  onDecline: () => decline(r),
  onBlock: () => block(r.sender),
  onReport: () => report(r),
);`]]),
  });

  // ===================== Web page shell (CR-23) =====================
  const LOGO = { light: '../../brand/logo/lockup/plix-lockup-horizontal.svg', dark: '../../brand/logo/lockup/plix-lockup-horizontal-on-dark.svg' };
  const shell = (inner, o = {}) => `<div class="px-web" style="width:100%;max-width:${o.w || 375}px;border-radius:var(--plix-radius-lg);overflow:hidden;box-shadow:inset 0 0 0 var(--plix-border-hairline) var(--plix-line)"${A(o.anat ? 1 : 0)}>` +
    `<header class="px-web__header"><a class="px-web__logo" href="#/web-shell"${A(o.anat ? 2 : 0)}><img data-logo src="${LOGO[o.th || 'light']}" alt="Plix"></a></header>` +
    `<div class="px-web__main"${A(o.anat ? 3 : 0)}>${inner}</div>` +
    `<footer class="px-web__footer"${A(o.anat ? 4 : 0)}><ul class="px-web__links"><li><a href="#/web-shell">Terms</a></li><li><a href="#/web-shell">Privacy</a></li><li><a href="#/web-shell">Takedown</a></li></ul></footer></div>`;
  const play = (anat) => `<span class="px-play-slot"${A(anat)}>Official Google Play badge</span>`;
  const w01 = (o = {}) => `<div style="display:grid;gap:var(--plix-space-6)"><span class="px-strip__page" style="width:100%;max-width:200px;justify-self:center;aspect-ratio:1/1.414;padding:var(--plix-space-7) var(--plix-space-6);gap:var(--plix-space-4)">${lines(9)}</span>` +
    `<div style="display:grid;gap:var(--plix-space-2)"><p class="plix-headline-small" style="margin:0">MTH 101 past questions</p><p class="plix-body-small plix-num" style="margin:0;color:var(--plix-ink-muted)">Past questions · 2.1 MB · 18 pages</p>` +
    `<p class="plix-body-small" style="margin:0;color:var(--plix-ink-muted);display:flex;align-items:center;gap:var(--plix-space-3);flex-wrap:wrap">Shared by ${ui.tag('coral', '🎧', '@tolu')}</p></div>` +
    `<div style="display:grid;gap:var(--plix-space-4);justify-items:center">${ui.btn('filled', 'Open in Plix', { block: true })}${play(o.anat)}</div></div>`;
  const gone = (id, head) => `<div class="px-empty" style="padding-left:0;padding-right:0">${art(id, '')}<p class="px-empty__head">${esc(head)}</p><div class="px-empty__actions">${play()}</div></div>`;
  const w02 = () => `<div style="display:grid;gap:var(--plix-space-6)"><p class="plix-headline-small" style="margin:0">Takedown request</p>${['Name', 'Email', 'Your role', 'Link to the resource'].map((l) => ui.field(l, { w: 560 })).join('')}` +
    `${ui.field('Statement', { w: 560 })}<label class="px-check px-check--top"><input type="checkbox" class="px-check__input"><span class="px-check__box">${hz('Tick02')}</span><span class="px-check__text"><span>Declaration (legal wording pending)</span></span></label>${ui.btn('filled', 'Send', { block: true })}</div>`;
  const w03 = () => `<div style="display:grid;gap:var(--plix-space-6)"><p class="plix-headline-small" style="margin:0">Delete account</p><p class="plix-body-medium" style="margin:0;color:var(--plix-ink-muted)">This removes your Tag and your private documents from Plix. This can't be undone.</p>` +
    `<div role="radiogroup" aria-label="What should happen to your public resources?"><p class="plix-title-small" style="margin:0 0 var(--plix-space-2)">What should happen to your public resources?</p>` +
    `<label class="px-check"><input type="radio" name="w03" class="px-check__input" checked><span class="px-check__box px-check__box--radio"></span><span>Remove them</span></label><label class="px-check"><input type="radio" name="w03" class="px-check__input"><span class="px-check__box px-check__box--radio"></span><span>Keep them as "Deleted user"</span></label></div>` +
    `${ui.field('Type DELETE to confirm', { w: 560 })}${ui.btn('danger', 'Delete account', { block: true })}</div>`;
  comp({
    id: 'web-shell', title: 'Web page shell', badge: 'web only', keywords: 'web page shell w01 w02 w03 share link takedown account deletion 404 header footer play badge next.js landing',
    lede: 'The frame for Plix\'s three web pages: the share link (W01), the takedown form (W02) and account deletion (W03), plus the 404. Phone first, one column, the untouched logo, and a way into the app.',
    meta: meta('<code>component.web-shell</code>', '<code>.px-web</code>', 'web only (Next.js)'),
    preview: b.stage(shell(w01())) + b.note('W01 for a shared link (ex.). Meta matches the share text: "MTH 101 past questions · 2.1 MB · 18 pages. Shared by @tolu on Plix."'),
    variants: b.variants([
      { demo: shell(w01(), { w: 340 }), name: 'W01 share link', desc: 'The real first page, title, type and size, the uploader\'s Tag, "Open in Plix" and the Play badge slot. Under 100 KB.' },
      { demo: shell(gone('w01-unavailable', 'This resource is no longer available.'), { w: 340 }), name: 'W01 unavailable', desc: 'Hidden, removed or private resources. Calm, no reason given in public.' },
      { demo: shell(w02(), { w: 340 }), name: 'W02 takedown form', desc: 'Name, email, role, link, statement and the declaration tick. The declaration wording is with legal.' },
      { demo: shell(w03(), { w: 340 }), name: 'W03 account deletion', desc: 'After Google sign-in: what is lost, the public-resources choice, type DELETE, then the danger button. Copy from §4.14.' },
      { demo: shell(gone('w-404', 'We can\'t find that page.'), { w: 340 }), name: '404', desc: 'Unknown links. The headline is a draft (not in the copy deck yet).' },
    ], { wide: true }),
    states: `<h3>Light and dark</h3>` + b.split((th) => shell(w01(), { w: 340, th })) + `<h3>1.3× text</h3>` + b.stage(scale(shell(w01()))) +
      `<h3>Links and focus</h3>` + b.stage(`<div class="px-web" style="width:100%;max-width:340px"><footer class="px-web__footer"><ul class="px-web__links"><li><a href="#/web-shell">Terms</a></li><li><a href="#/web-shell" style="outline:var(--plix-state-focus-ring-width) solid var(--plix-focus);outline-offset:var(--plix-state-focus-ring-offset)">Privacy</a></li><li><a href="#/web-shell">Takedown</a></li></ul></footer></div>`) + b.note('Footer links: rest and keyboard focus. Every link is a 48 px target.'),
    anatomy: b.anatomy(shell(w01({ anat: 5 }), { anat: true }), [['Page', '<code>background</code>, three rows: header, content, footer.'], ['Logo', 'The untouched lockup at 28 px tall: <code>plix-lockup-horizontal.svg</code> on light, <code>-on-dark.svg</code> on dark.'], ['Content', 'One column up to 560 px, 16 px inset (32 from 768).'], ['Footer', '<code>surface-container-low</code>: Terms · Privacy · Takedown.'], ['Play badge slot', 'Holds Google\'s official badge artwork, 56 px tall. Never redrawn.']], { w: 375 }),
    usage: b.usage(['W01, W02, W03 and the 404, built in Next.js with <code>css/tokens.css</code> and <code>css/components.css</code>.'], ['A marketing site. The shell has no nav or hero.', 'Anything that needs an account. W01 works for everyone.']),
    dodont: b.dodont([
      [[`<div style="display:grid;gap:8px;justify-items:center;width:100%;max-width:280px">${ui.btn('filled', 'Open in Plix', { block: true })}${play()}</div>`, 'Leave room for the official badge, at its own size.'], [`<div style="display:grid;gap:8px;justify-items:center;width:100%;max-width:280px">${ui.btn('filled', 'Get it on Google Play', { icon: 'Download04', block: true })}</div>`, 'Don\'t redraw the Play badge as a Plix button.']],
    ]),
    tokens: b.tokens('web-shell'),
    a11y: a11y(['One <code>&lt;main&gt;</code>, a <code>&lt;header&gt;</code> and a <code>&lt;footer&gt;</code> landmark per page; the page title is the only h1.', 'The logo link is labelled "Plix" by its alt text.', 'Footer links are 48 px tall with a visible focus ring.', 'Respects the system dark setting through <code>prefers-color-scheme</code>.'], [['ink', 'background'], ['ink-muted', 'surface-container-low'], ['ink', 'surface-container-low'], ['on-primary', 'primary']]),
    code: b.code([['Next.js', `// app/r/[slug]/page.tsx (W01). Load fonts.css, tokens.css, components.css in app/layout.tsx.
export default function SharePage({ resource }) {
  return (
    <div className="px-web px-surface">
      <header className="px-web__header">
        <a className="px-web__logo" href="/"><img src="/logo/plix-lockup-horizontal.svg" alt="Plix" /></a>
      </header>
      <main className="px-web__main">
        <h1 className="plix-headline-small">{resource.title}</h1>
        <a className="px-btn px-btn--filled px-btn--block px-sl px-focusable" href={resource.appLink}>Open in Plix</a>
        <a className="px-play-slot" href={PLAY_URL}>{/* Google's official badge image */}</a>
      </main>
      <footer className="px-web__footer">
        <ul className="px-web__links"><li><a href="/terms">Terms</a></li><li><a href="/privacy">Privacy</a></li><li><a href="/takedown">Takedown</a></li></ul>
      </footer>
    </div>
  );
}`]]),
    after(doc) {
      const sync = () => doc.querySelectorAll('img[data-logo]').forEach((img) => {
        const t = img.closest('[data-theme]');
        const want = LOGO[t && t.getAttribute('data-theme') === 'dark' ? 'dark' : 'light'];
        if (img.getAttribute('src') !== want) img.setAttribute('src', want);
      });
      sync();
      const mo = new MutationObserver(sync);
      mo.observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
      window.addEventListener('hashchange', () => mo.disconnect(), { once: true });
    },
  });

  // ===================== Tag sticker =====================
  const sticker = (t = 'butter', e = '🦊', h = '@ade', o = {}) => `<span class="px-tag-sticker ${o.cls || ''}"${o.style ? ` style="${o.style}"` : ''} role="img" aria-label="${esc(h)}, ${cap(t)} Tag"${A(o.anat)}>${ui.tag(t, e, h, '', 'aria-hidden="true"')}</span>`;
  const backing = (html, o = {}) => `<div style="background:var(--plix-sticker-backing);border-radius:var(--plix-radius-moment);padding:var(--plix-space-9) var(--plix-space-8);display:grid;gap:var(--plix-space-7);justify-items:center;text-align:center;width:100%;max-width:${o.w || 320}px"${A(o.anat)}>${html}</div>`;
  comp({
    id: 'tag-sticker', title: 'Tag sticker', keywords: 'tag sticker share card banner poster celebration hero sticker cut edge s06 04.01 04.03 17.02',
    lede: 'The Tag chip turned into a sticker: scaled evenly, with the white cut edge and the flat sticker shadow, leaning −8°. It is how a person appears on share cards, banners and posters, where the Tag is the hero.',
    meta: meta('<code>component.tag-sticker</code>', '<code>.px-tag-sticker</code>', '<code>PlixTagSticker</code>'),
    preview: b.stage(backing(`${sticker()}<p class="plix-headline-small" style="margin:0;text-wrap:balance">Your MTH 101 notes just helped 5 students 🎉</p><p class="plix-body-medium" style="margin:0;color:var(--plix-ink-muted)">5 people opened them. That's a point.</p>`)) +
      b.note('A tier-3 share card (ex. course). Text on the sticker backing: <code>ink</code> 14.83 / 13.48, <code>ink-muted</code> 5.68 / 5.09.'),
    variants: b.variants([
      { demo: backing(sticker('iris', '🎧', '@tolu'), { w: 260 }), name: 'On the sticker backing', desc: 'Share cards (04.01, 04.03) and banners (17.02, 17.04, 17.05). The backing is <code>sticker-backing</code>, radius 22.' },
      { demo: sticker('teal', '📚', '@kemi'), name: 'On the page', desc: 'S06 after "Done", landing with <code>sticker-settle</code>, the one overshoot in Plix.' },
      { demo: `<div style="padding:var(--plix-space-6)">${sticker('coral', '🌻', '@zara', { style: '--s:3' })}</div>`, name: 'Poster scale', desc: 'Scale is a token (default 2×). Posters and the feature graphic use 3×. Always even: never stretch.' },
    ], { wide: true }),
    states: b.states([[sticker(), 'Rest'], [`<span data-replay>${sticker('sky', '🐢', '@obi', { cls: 'is-landing' })}</span>`, 'Landing (tap Replay)'], [ui.btn('text', 'Replay', { attrs: ' data-replay-btn' }), 'Replay the landing']]) +
      `<h3>Light and dark</h3>` + b.split(() => backing(sticker('night', '🚀', '@ade'), { w: 260 })) +
      b.note('Remove animations: the sticker appears at rest, no overshoot. The sticker is artwork, not UI text, so it doesn\'t follow the system font scale; the copy next to it does.'),
    anatomy: b.anatomy(`<div style="padding:var(--plix-space-6)">${sticker('butter', '🦊', '@ade', { anat: 1 })}</div>`, [['Sticker', 'The Tag chip at 2×, 3 dp <code>sticker-cut</code> edge, the (3, 4) flat <code>sticker-shadow</code>, rotated −8°.']], { w: 200 }),
    usage: b.usage(['Share cards, banners, posters, the store feature graphic and the S06 moment the Tag is made.', 'Wherever the person is the hero of a celebration.'], ['App chrome: rows, nav, cards. Use the level Tag chip.', 'Next to another sticker. One hero per surface.']),
    dodont: b.dodont([
      [[backing(sticker(), { w: 220 }), 'One sticker, the person as the hero.'], [backing(row(sticker() + sticker('teal', '📚', '@kemi') + sticker('coral', '🎧', '@tolu')), { w: 220 }), 'Don\'t scatter stickers like confetti.']],
      [[`<div style="display:flex">${ui.tag('butter', '🦊', '@ade')}</div>`, 'In lists and rows, the Tag chip stays level.'], [`<div class="px-row" style="max-width:260px"><span class="px-row__body"><span class="px-row__title">MTH 101 notes</span></span><span>${sticker()}</span></div>`, 'No tilted stickers in app chrome.']],
    ]),
    tokens: b.tokens('tag-sticker'),
    a11y: a11y(['A sticker is an image of a Tag: <code>role="img"</code> and "@ade, Butter Tag".', 'On exported share cards the Tag text is baked into the image; the share text repeats the handle.', 'The landing respects Remove animations.'], [['ink', 'sticker-backing'], ['primary', 'sticker-backing'], ['ink-muted', 'sticker-backing']]),
    code: b.code([['Flutter', `PlixTagSticker(
  emoji: tag.emoji,
  handle: '@\${tag.handle}',
  color: PlixTagColors.byId(tag.colour),
  scale: PlixC.tagStickerScale, // 2
);`], ['HTML', `<span class="px-tag-sticker" role="img" aria-label="@ade, Butter Tag">
  <span class="px-tag" data-tag="butter" aria-hidden="true"><span class="px-tag__emoji">🦊</span>@ade</span>
</span>`]]),
    after(doc) {
      doc.querySelectorAll('[data-replay-btn]').forEach((btn) => btn.addEventListener('click', () => {
        doc.querySelectorAll('[data-replay] .px-tag-sticker').forEach((s) => { s.classList.remove('is-landing'); void s.offsetWidth; s.classList.add('is-landing'); });
      }));
    },
  });

  // ===================== File import (import row + Add pages) =====================
  const imp = (st, o = {}) => {
    const failed = st === 'failed';
    const metaTxt = st === 'progress' ? 'Importing · 40%' : st === 'done' ? '2.1 MB · 18 pages' : o.reason;
    const trail = st === 'progress' ? ib('Cancel01', 'Cancel import') : st === 'done' ? `<span class="px-sync">${hz('Tick02')}Added</span>` : ui.btn('text', 'Retry');
    return `<div class="px-row px-row--import${failed ? ' is-failed' : ''}" role="group" aria-label="${esc(o.name || 'MTH 101 past questions.pdf')}, ${esc(metaTxt)}"${A(o.anat ? 1 : 0)}>` +
      `<span class="px-row__lead"${failed ? ' style="color:var(--plix-error)"' : ''}${A(o.anat ? 2 : 0)}>${hz(failed ? 'AlertCircle' : 'File01')}</span>` +
      `<span class="px-row__body"><span class="px-row__title"${A(o.anat ? 3 : 0)}>${esc(o.name || 'MTH 101 past questions.pdf')}</span><span class="px-row__meta"${A(o.anat ? 4 : 0)}>${esc(metaTxt)}</span>` +
      `${st === 'progress' ? progress(40, 'Importing MTH 101 past questions.pdf', { noLabel: true, anat: o.anat ? 5 : 0 }) : ''}</span><span class="px-row__trail"${A(o.anat ? 6 : 0)}>${trail}</span></div>`;
  };
  const addPages = (open = true) => `<div style="display:grid;gap:8px;justify-items:start">` +
    `<button type="button" class="px-btn px-btn--tonal px-sl px-focusable" aria-haspopup="menu" aria-expanded="${open}">${ph('stack')}Add pages${hz('ArrowDown01')}</button>` +
    (open ? menu([['Scan', 'Scan'], ['FileImport', 'Import']], { label: 'Add pages' }) : '') + '</div>';
  comp({
    id: 'file-import', title: 'File import', keywords: 'file import upload pdf import row progress add pages scan import menu s12 s20 s22 errors too big password',
    lede: 'How a PDF or a scan becomes pages in Plix: the "Add pages" menu (Scan · Import), a row that shows the import in progress, and a calm reason with Retry when it can\'t finish.',
    meta: meta('<code>component.import-row</code>, <code>component.progress</code>', '<code>.px-row--import</code>', '<code>PlixImportRow</code>'),
    preview: b.stage(col(`<div class="px-list px-list--divided" style="border-radius:var(--plix-radius-card);overflow:hidden">${imp('progress')}${imp('done', { name: 'CHM 102 week 3.pdf' })}${imp('failed', { name: 'Big textbook.pdf', reason: 'That file is over 50 MB. Try a smaller one.' })}</div>`, 360)) +
      b.note('Example files (ex.). S22 reasons from voice-and-tone §4.3. The visible word is always "Import", never the other one.'),
    variants: b.variants([
      { demo: addPages(), name: 'Add pages menu (S12)', desc: 'A tonal button menu: Scan · Import. Never "Stack" in the UI.' },
      { demo: col(imp('progress'), 340), name: 'Importing', desc: 'File name, "Importing · 40%" (ex.) and a 4 dp progress bar. Cancel stops it.' },
      { demo: col(imp('done', { name: 'CHM 102 week 3.pdf' }), 340), name: 'Added', desc: 'Size and pages. The tier-1 snackbar confirms on S12.' },
      { demo: col(imp('failed', { name: 'Locked notes.pdf', reason: 'This PDF is password-protected. Remove the password and try again.' }) + imp('failed', { name: 'Scan 4.pdf', reason: 'We can\'t open that file. Try another.' }), 340), name: 'Couldn\'t import', desc: 'The S22 reason in <code>error</code>, with an icon and Retry. Never blame.' },
      { demo: ui.snackbar('Added 4 pages to MTH 101 notes', ['Undo', 'Move…'], 't1-pages-added'), name: 'Pages added (tier 1)', desc: '"Added 4 pages to MTH 101 notes · Undo · Move…" on S12, plus the new-page tint in the page grid.' },
    ], { wide: true }),
    states: b.states([
      [col(imp('progress'), 300), 'In progress'], [col(`<div class="px-row px-row--import" role="group" aria-label="Preparing"><span class="px-row__lead">${hz('File01')}</span><span class="px-row__body"><span class="px-row__title">MTH 101 past questions.pdf</span><span class="px-row__meta">Preparing</span><div class="px-progress px-progress--indeterminate"><div class="px-progress__bar" role="progressbar" aria-label="Preparing"><i></i></div></div></span><span class="px-row__trail">${ib('Cancel01', 'Cancel import')}</span></div>`, 300), 'Indeterminate'],
      [col(imp('done'), 300), 'Done'], [col(imp('failed', { reason: 'Your phone is full. Free up space and try again. Nothing was lost.' }), 300), 'Error'],
      [addPages(false), 'Menu closed'], [`<div style="display:grid;gap:8px;justify-items:start"><button type="button" class="px-btn px-btn--tonal px-sl px-focusable is-focus" aria-haspopup="menu" aria-expanded="false">${ph('stack')}Add pages${hz('ArrowDown01')}</button></div>`, 'Menu button focus'],
    ], { wide: true }) + `<h3>Light and dark</h3>` + b.split(() => col(imp('progress') + imp('failed', { reason: 'That file is over 50 MB. Try a smaller one.' }), 300)) +
      `<h3>1.3× text</h3>` + b.stage(scale(col(imp('progress') + imp('failed', { reason: 'This PDF is password-protected. Remove the password and try again.' }), 360))),
    anatomy: b.anatomy(col(imp('progress', { anat: true }), 360), [['Row', 'The list row, 72 dp minimum, grows with text.'], ['File icon', '24 dp <code>File01</code> in <code>ink-muted</code>; <code>AlertCircle</code> in <code>error</code> on failure.'], ['File name', '<code>titleMedium</code>, wraps.'], ['Status', '<code>bodySmall</code>: progress, size, or the S22 reason.'], ['Progress', '<code>component.progress</code>, 4 dp.'], ['Action', 'Cancel while importing, Retry after a failure.']], { w: 360 }),
    usage: b.usage(['S12 "Add pages" and S20 Import: bringing a PDF in.', 'Saving a scan that takes more than a moment.'], ['Publishing. That has its own S41 state card and statuses.', 'Downloads from Explore. Those use the progress bar on S32.']),
    dodont: b.dodont([
      [[col(imp('failed', { reason: 'That file is over 50 MB. Try a smaller one.' }), 280), 'Say what happened and what to do next.'], [col(`<div class="px-row px-row--import is-failed"><span class="px-row__lead" style="color:var(--plix-error)">${hz('AlertCircle')}</span><span class="px-row__body"><span class="px-row__title">Big textbook.pdf</span><span class="px-row__meta">Error 413</span></span><span class="px-row__trail"></span></div>`, 280), 'No codes, no dead end.']],
      [[addPages(false), 'Name the outcome: "Add pages".'], [ui.btn('tonal', 'Stack', { icon: 'stack' }), 'Never "Stack" or the other u-word in the UI.']],
    ]),
    tokens: b.tokens('import-row') + b.tokens('progress', { only: ['height', 'radius', 'track', 'indicator', 'indeterminate'] }),
    a11y: a11y(['Each row is a group read in full: "MTH 101 past questions.pdf, Importing · 40%".', 'The progress bar is a progressbar with its value; TalkBack announces every 25%, not every frame.', 'Cancel has its own label, "Cancel import".', 'Failure pairs the error colour with an icon and words.', 'The Add pages menu is a menu button with <code>aria-expanded</code>.'], [['ink', 'surface'], ['ink-muted', 'surface'], ['error', 'surface'], ['primary', 'surface-container-high'], ['on-inverse-surface', 'inverse-surface']]),
    code: b.code([['Flutter', `// In progress
PlixImportRow(fileName: 'MTH 101 past questions.pdf', progress: 0.4, onCancel: cancelImport);
// Failed (S22 reason, verbatim)
PlixImportRow(
  fileName: 'Big textbook.pdf',
  failedReason: 'That file is over 50 MB. Try a smaller one.',
  onRetry: pickAgain,
);
// Add pages: Scan · Import
PlixOverflowMenu(items: [/* Scan, Import */]);`]]),
  });
})();

/* Components v0.2.0 (part a): App bar, Tabs, Segmented control, List row, Settings row, Search bar, Menu and dropdown.
   Same nine-section template as pages-components.js. Previews use only css/components.css classes and --plix-* variables. */
(function () {
  const { D, T, R, esc, hz, nv, cu, art, ui, b, page, withAnat, reduceMotion } = window.DOCS;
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
  const A = (on, k) => (on ? ` data-anat="${k}"` : '');
  const fs130 = (html) => `<div class="plix-font-scale-130" style="width:100%">${html}</div>`;
  // a 360 dp phone-width frame for bars and lists
  const frame = (html, o = {}) => `<div${o.id ? ` id="${o.id}"` : ''} style="width:100%;min-width:0;contain:inline-size;max-width:${o.w || 360}px;background:var(--plix-background);box-shadow:inset 0 0 0 1px var(--plix-line);border-radius:var(--plix-radius-lg);overflow:${o.scroll ? 'auto' : 'hidden'};${o.h ? `height:${o.h}px;` : ''}position:relative">${html}</div>`;
  const iconbtn = (icon, label, cls = '', attrs = '') => `<button type="button" class="px-iconbtn px-sl px-focusable ${cls}" aria-label="${esc(label)}"${attrs}>${hz(icon)}</button>`;
  const lines = (n = 5) => '<i></i>'.repeat(n);

  // ===================== App bar =====================
  const appbar = (o = {}) => {
    const an = !!o.anat;
    const back = o.back === false ? '' : `<span${A(an, 1)} style="display:inline-grid">${iconbtn('ArrowLeft02', 'Back', o.backCls || '')}</span>`;
    const acts = (o.actions || [['Share08', 'Share'], ['MoreVertical', 'More options']]).map(([ic, l], i) => `<span${A(an && i === 0, 3)} style="display:inline-grid">${iconbtn(ic, l, o.actCls || '')}</span>`).join('');
    return `<header class="px-appbar ${o.cls || ''}"${o.anat ? ' data-anat="4" data-ax="0.5"' : ''}>${back}<h3 class="px-appbar__title"${A(an, 2)}>${esc(o.title || 'MTH 101 notes')}</h3><div class="px-appbar__actions">${acts}</div></header>`;
  };
  const largeBar = (o = {}) => `<div class="px-appbar-large ${o.cls || ''}"${o.anat ? ' data-anat="1" data-ax="0.85"' : ''}>${appbar({ back: false, title: o.title || 'Library', actions: o.actions || [['Search01', 'Search'], ['MoreVertical', 'More options']] })}<h2 class="px-appbar-large__title"${A(o.anat, 2)}>${esc(o.title || 'Library')}</h2></div>`;
  const docRows = (n) => ['MTH 101 notes', 'CHM 102 past questions', 'PHY 101 lab manual', 'GST 111 summary', 'ECO 201 notes', 'BIO 101 diagrams', 'CSC 201 notes', 'MTH 102 notes'].slice(0, n)
    .map((t, i) => `<div class="px-row px-row--two"><span class="px-row__lead"><span class="px-row__thumb">${lines(4)}</span></span><span class="px-row__body"><span class="px-row__title">${t}</span><span class="px-row__meta">${(i % 3) + 1}.${i + 1} MB · ${8 + i * 3} pages</span></span><span class="px-row__trail"></span></div>`).join('');
  comp({
    id: 'app-bar', title: 'App bar', keywords: 'app bar top bar toolbar header back title large title actions overflow cr-01',
    lede: 'The top of every screen. Pushed screens use the small bar (back, title, up to two actions, overflow); the four tab roots use the large title. It is the page colour and only draws a hairline once content scrolls under it.',
    meta: meta('<code>component.app-bar</code>', '<code>.px-appbar</code>, <code>.px-appbar-large</code>', '<code>PlixAppBar</code>, <code>PlixLargeTitleAppBar</code>'),
    preview: b.stage(frame(appbar({ cls: 'js-scrollbar' }) + `<div class="js-scroller" style="height:220px;overflow:auto">${docRows(8)}</div>`, { id: 'ab-demo' })) + b.note('Scroll the list: the bar picks up its 1 dp <code>line</code> as soon as content passes under it, and drops it at the top. Example titles.'),
    variants: b.variants([
      { demo: frame(appbar()), name: 'Small', desc: 'Pushed screens (S12, S32, S62…). Back, a <code>headlineSmall</code> title, at most two actions, then overflow.' },
      { demo: frame(largeBar()), name: 'Large title', desc: 'Tab roots: Library, Explore, Leaderboard, Me. <code>headlineLarge</code> under the action row.' },
      { demo: frame(largeBar({ cls: 'is-scrolled' })), name: 'Large title, scrolled', desc: 'Once the large title scrolls away, the title moves into the bar and the hairline appears.' },
      { demo: frame(appbar({ back: false, title: 'Settings', actions: [] })), name: 'Title only', desc: 'A root sheet or a flow step with nothing to act on. The title keeps the 16 dp screen inset.' },
    ], { wide: true }),
    states: b.states([
      [frame(appbar()), 'Rest'],
      [frame(appbar({ cls: 'is-scrolled' })), 'Scrolled (1 dp line)'],
      [frame(appbar({ backCls: 'is-hover' })), 'Back hover'],
      [frame(appbar({ backCls: 'is-focus' })), 'Back focus'],
      [frame(appbar({ backCls: 'is-pressed' })), 'Back pressed'],
      [frame(appbar({ actCls: 'is-disabled', actions: [['Share08', 'Share']] }).replace('aria-label="Share"', 'aria-label="Share" disabled')), 'Action disabled (offline)'],
    ], { wide: true, stretch: true }) +
      `<h3>Light and dark</h3>` + b.split(() => frame(appbar({ cls: 'is-scrolled' }))) +
      `<h3>1.3× text</h3>` + b.states([[frame(fs130(appbar({ title: 'CHM 102 past questions, second semester' }))), '1.3× text: the title wraps, it never truncates']], { wide: true, stretch: true }),
    anatomy: b.anatomy(frame(appbar({ anat: true })), [['Back', '48 dp icon button, <code>ArrowLeft02</code> in <code>ink</code>.'], ['Title', '<code>headlineSmall</code>. Wraps at 1.3×.'], ['Actions', 'Up to two 48 dp icon buttons, then <code>MoreVertical</code> overflow.'], ['Bar', '64 dp, <code>background</code>. A 1 dp <code>line</code> only when scrolled.']], { w: 360 }),
    usage: b.usage(['Every screen: small on pushed screens, large title on the four tab roots.', 'Actions that act on the whole screen: Share, Search, overflow.', 'Hiding the hairline at rest so the bar reads as part of the page.'],
      ['More than two visible actions. The rest go in the overflow menu.', 'A shadow or a tinted surface. Depth is tone and one hairline.', 'The main action of the screen. That is a filled button or the Scan button.', 'Centred titles. Plix titles start at the 16 dp inset.']),
    dodont: b.dodont([
      [[frame(appbar()), 'Two actions, then overflow.'], [frame(appbar({ actions: [['Share08', 'Share'], ['Download04', 'Download'], ['PencilEdit02', 'Rename'], ['MoreVertical', 'More options']] })), 'Four icons crowd the title and none reads as the main one.']],
      [[frame(appbar({ cls: 'is-scrolled' })), 'Only a hairline once content passes under.'], [frame(appbar().replace('class="px-appbar ', 'style="box-shadow:var(--plix-elevation-lift-rest)" class="px-appbar ')), 'A blurred shadow. Lift belongs to the filled button and Scan only.']],
    ]),
    tokens: b.tokens('app-bar'),
    a11y: a11y(['The title is the screen heading (a heading role on web, <code>Semantics(header: true)</code> in Flutter).', 'Every icon button has a label: "Back", "Share", "More options".', 'Each action is a 48 dp target; the bar is 64 dp tall.', 'At 1.3× text the title wraps to a second line and the bar grows; it is never cut.', 'The scrolled hairline is decoration only; nothing depends on it.'],
      [['ink', 'background'], ['focus', 'background']]),
    code: b.code([['Flutter', `// Pushed screen: back, title, up to 2 actions, overflow.
Scaffold(
  appBar: PlixAppBar(
    title: 'MTH 101 notes',
    onBack: () => Navigator.maybePop(context),
    scrolled: _scrolled, // true once content scrolls under the bar
    actions: [PlixAppBarAction(icon: PlixIcons.share, label: 'Share', onPressed: share)],
    overflow: PlixOverflowMenu(items: [
      PlixMenuItem(label: 'Rename', icon: PlixIcons.rename, onSelected: rename),
      PlixMenuItem(label: 'Delete', icon: PlixIcons.del, destructive: true, onSelected: confirmDelete),
    ]),
  ),
);

// Tab root: a sliver that collapses to the small bar.
CustomScrollView(slivers: [
  PlixLargeTitleAppBar(title: 'Library', actions: [PlixAppBarAction(icon: PlixIcons.search, label: 'Search', onPressed: search)]),
  // ...
]);`], ['HTML', `<header class="px-appbar is-scrolled">
  <button class="px-iconbtn px-sl px-focusable" aria-label="Back"><svg>…ArrowLeft02…</svg></button>
  <h1 class="px-appbar__title">MTH 101 notes</h1>
  <div class="px-appbar__actions">
    <button class="px-iconbtn px-sl px-focusable" aria-label="Share"><svg>…Share08…</svg></button>
    <button class="px-iconbtn px-sl px-focusable" aria-label="More options"><svg>…MoreVertical…</svg></button>
  </div>
</header>

<div class="px-appbar-large"> <!-- add .is-scrolled once the large title has scrolled away -->
  <header class="px-appbar">…<h1 class="px-appbar__title">Library</h1>…</header>
  <h2 class="px-appbar-large__title">Library</h2>
</div>`]]),
    after: (root) => {
      const box = root.querySelector('#ab-demo');
      if (!box) return;
      const bar = box.querySelector('.px-appbar'), sc = box.querySelector('.js-scroller');
      sc.addEventListener('scroll', () => bar.classList.toggle('is-scrolled', sc.scrollTop > 0), { passive: true });
    },
  });

  // ===================== Tabs =====================
  const LIB = [['Documents', 12], ['Shared with me', 3], ['Saved', 0], ['Downloads', 5]];
  const tabs = (sel = 0, o = {}) => `<div class="px-tabs" role="tablist" aria-label="${esc(o.label || 'Library')}"${o.anat ? ' data-anat="1" data-ax="0.9"' : ''}>` +
    (o.items || LIB).map(([l, n], i) => {
      const on = i === sel;
      const cls = (o.force && o.force[i]) || '';
      return `<button type="button" class="px-tab px-sl ${cls}" role="tab" aria-selected="${on}"${cls.includes('is-disabled') ? ' disabled' : ''}${o.anat && i === 0 ? ' data-anat="2" data-ax="0.25"' : ''}>${esc(l)}${n ? `<span class="px-tab__count"${o.anat && i === 0 ? ' data-anat="3"' : ''} aria-label="${n} items">${n}</span>` : ''}</button>`;
    }).join('') + '</div>';
  comp({
    id: 'tabs', title: 'Tabs', keywords: 'tabs secondary tabs count library shared saved downloads scrollable cr-02',
    lede: 'Secondary tabs split one screen into views of the same thing: Library\'s Documents, Shared with me, Saved and Downloads. A count shows how many are in each. They scroll sideways when they don\'t fit.',
    meta: meta('<code>component.tabs</code>', '<code>.px-tabs</code>, <code>.px-tab</code>, <code>.px-tab__count</code>', '<code>TabBar</code> (theme) + <code>PlixTabLabel</code>'),
    preview: b.stage(frame(tabs(0) + `<div style="padding:var(--plix-space-6);color:var(--plix-ink-muted)" class="plix-body-medium js-tabpanel">Documents</div>`, { id: 'tabs-demo' })) + b.note('Tap a tab. Counts are examples; a tab with nothing in it shows no count, not "0".'),
    variants: b.variants([
      { demo: frame(tabs(0)), name: 'With counts', desc: 'S10 Library. The count is the real number of items, tabular, in a 20 dp container.' },
      { demo: frame(tabs(1, { items: [['Documents'], ['Shared with me'], ['Saved'], ['Downloads']] })), name: 'Labels only', desc: 'When counts would be noise, for example A04 queues that are always busy.' },
      { demo: frame(tabs(0, { items: [['Documents', 12], ['Shared with me', 3], ['Saved', 24], ['Downloads', 5], ['Requests', 2]] }), { w: 300 }), name: 'Scrollable', desc: 'More tabs than width: they scroll, start-aligned, and the next tab peeks.' },
    ], { wide: true }),
    states: b.states([
      [frame(tabs(0)), 'Rest (Documents selected)'],
      [frame(tabs(0, { force: { 1: 'is-hover' } })), 'Hover on "Shared with me"'],
      [frame(tabs(0, { force: { 1: 'is-focus' } })), 'Focus on "Shared with me"'],
      [frame(tabs(0, { force: { 1: 'is-pressed' } })), 'Pressed'],
      [frame(tabs(3)), 'Selected: Downloads'],
      [frame(tabs(0, { force: { 3: 'is-disabled' } })), 'Disabled tab'],
    ], { wide: true, stretch: true }) +
      `<h3>Light and dark</h3>` + b.split(() => frame(tabs(1))) +
      `<h3>1.3× text</h3>` + b.states([[frame(fs130(tabs(0))), '1.3× text: the row scrolls; labels never shrink or cut']], { wide: true, stretch: true }),
    anatomy: b.anatomy(frame(tabs(0, { anat: true })), [['Tab row', '48 dp, <code>background</code>, a 1 dp <code>line</code> underneath. Scrolls when it overflows.'], ['Label', '<code>titleSmall</code>. Rest: <code>ink-muted</code> at 600. Selected: <code>ink</code> at 700 + a 3 dp <code>primary</code> underline.'], ['Count', '20 dp, radius 6, <code>labelSmall</code> tabular. Fills with <code>primary-container</code> when its tab is selected.']], { w: 360 }),
    usage: b.usage(['Two to five views of the same collection on one screen.', 'Showing how much is in each view with a count.'],
      ['Moving between app areas. That is the nav bar.', 'Filtering a list by one attribute. Use chips.', 'Two options that switch a period, like "This month · All time". Use the segmented control.', 'A count of zero. Hide it.']),
    dodont: b.dodont([
      [[frame(tabs(0)), 'Selection is three cues: weight, ink and the underline.'], [frame(tabs(0).replace('px-tabs"', 'px-tabs" style="--plix-tabs-selected-indicator:transparent"').replace(/(aria-selected="true")/, '$1 style="font-weight:var(--plix-weight-semibold)"')), 'Colour alone: the selected tab is hard to find.']],
      [[frame(tabs(1, { items: [['Documents', 12], ['Shared with me', 3], ['Saved'], ['Downloads', 5]] })), 'No count when the view is empty.'], [frame(tabs(1, { items: [['Documents', 12], ['Shared with me', 3], ['Saved', '0'], ['Downloads', 5]] })), 'A "0" pill reads like a problem to fix.']],
    ]),
    tokens: b.tokens('tabs'),
    a11y: a11y(['<code>role="tablist"</code> with <code>role="tab"</code> and <code>aria-selected</code>; arrow keys move between tabs.', 'The count is read with the label: "Shared with me, 3".', 'Each tab is 48 dp tall; tab labels never truncate (the row scrolls instead).', 'Switching tabs uses the 300 ms <code>tab-switch</code> fade; with Remove animations it is a 150 ms cross-fade.'],
      [['ink-muted', 'background'], ['ink', 'background'], ['ink', 'surface-container'], ['on-primary-container', 'primary-container'], ['focus', 'background']]),
    code: b.code([['Flutter', `// tabBarTheme styles the bar (ink 700 label, 3 dp primary underline, start-aligned).
DefaultTabController(
  length: 4,
  child: Builder(builder: (context) {
    final i = DefaultTabController.of(context).index;
    return TabBar(isScrollable: true, tabs: [
      Tab(child: PlixTabLabel(label: 'Documents', count: docs.length, selected: i == 0)),
      Tab(child: PlixTabLabel(label: 'Shared with me', count: shared.length, selected: i == 1)),
      Tab(child: PlixTabLabel(label: 'Saved', count: saved.length, selected: i == 2)),
      Tab(child: PlixTabLabel(label: 'Downloads', count: downloads.length, selected: i == 3)),
    ]);
  }),
);`], ['HTML', `<div class="px-tabs" role="tablist" aria-label="Library">
  <button class="px-tab px-sl" role="tab" aria-selected="true">Documents<span class="px-tab__count">12</span></button>
  <button class="px-tab px-sl" role="tab" aria-selected="false">Shared with me<span class="px-tab__count">3</span></button>
  <button class="px-tab px-sl" role="tab" aria-selected="false">Saved</button>
</div>`]]),
    after: (root) => {
      const box = root.querySelector('#tabs-demo');
      if (!box) return;
      const ts = [...box.querySelectorAll('.px-tab')], panel = box.querySelector('.js-tabpanel');
      const pick = (t) => { ts.forEach((x) => x.setAttribute('aria-selected', String(x === t))); panel.textContent = t.firstChild.textContent; };
      ts.forEach((t, i) => {
        t.addEventListener('click', () => pick(t));
        t.addEventListener('keydown', (e) => { const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0; if (d) { const n = ts[(i + d + ts.length) % ts.length]; n.focus(); pick(n); } });
      });
    },
  });

  // ===================== Segmented control =====================
  const seg = (sel = 0, o = {}) => `<div class="px-seg ${o.block ? 'px-seg--block' : ''}" role="radiogroup" aria-label="${esc(o.label || 'Period')}"${o.anat ? ' data-anat="1" data-ax="0.95"' : ''}>` +
    (o.items || ['This month', 'All time']).map((l, i) => {
      const on = i === sel, cls = (o.force && o.force[i]) || '';
      return `<button type="button" class="px-seg__opt px-sl px-focusable ${cls}" role="radio" aria-checked="${on}"${cls.includes('is-disabled') ? ' disabled' : ''}${o.anat && i === 0 ? ' data-anat="2" data-ax="0.15"' : ''}>${withAnat(hz('Tick02'), o.anat && i === 0 ? 3 : 0)}<span${o.anat && i === 0 ? ' data-anat="4"' : ''}>${esc(l)}</span></button>`;
    }).join('') + '</div>';
  comp({
    id: 'segmented-control', title: 'Segmented control', keywords: 'segmented control toggle switch period this month all time radio s50 a03',
    lede: 'Two or three options, one always picked, that change what the screen below shows. Leaderboard\'s "This month · All time" is the main one.',
    meta: meta('<code>component.segmented</code>', '<code>.px-seg</code>, <code>.px-seg__opt</code>', '<code>PlixSegmented&lt;T&gt;</code> (theme <code>segmentedButtonTheme</code>)'),
    preview: b.stage(`<div id="seg-demo" style="display:grid;gap:var(--plix-space-5);justify-items:center">${seg(0)}<p class="plix-body-medium js-seg-out" style="margin:0;color:var(--plix-ink-muted)">Showing this month</p></div>`) + b.note('Tap an option. The tick, the fill and the border move together.'),
    variants: b.variants([
      { demo: seg(0), name: 'Two options', desc: 'S50 Top contributors: "This month · All time".' },
      { demo: seg(1, { items: ['Pending', 'Approved', 'Rejected'], label: 'Queue' }), name: 'Three options', desc: 'A03 moderation queues. Three is the maximum; more is a tab row.' },
      { demo: col(seg(0, { block: true }), 328), name: 'Full width', desc: 'Inside a 360 dp screen the control can fill the 16 dp inset so both halves are easy to hit.' },
    ]),
    states: b.states([
      [seg(0), 'Rest'],
      [seg(0, { force: { 1: 'is-hover' } }), 'Hover on "All time"'],
      [seg(0, { force: { 1: 'is-focus' } }), 'Focus'],
      [seg(0, { force: { 1: 'is-pressed' } }), 'Pressed'],
      [seg(1), 'Selected: All time'],
      [seg(0, { force: { 1: 'is-disabled' } }), 'Disabled option'],
    ]) + `<h3>Light and dark</h3>` + b.split(() => seg(1)) +
      `<h3>1.3× text</h3>` + b.states([[fs130(row(seg(0))), '1.3× text: segments grow; labels never truncate']], { wide: true }),
    anatomy: b.anatomy(seg(0, { anat: true }), [['Container', '40 dp, radius 16 (<code>radius.control</code>), <code>surface</code> with a 1 dp <code>line-strong</code> border, 2 dp padding.'], ['Selected segment', '<code>surface</code> (white), ink label, 1.5 dp <code>selected-border</code> outline, radius 10.'], ['Tick', '<code>Tick02</code>, 20 dp, <code>selected-border</code>, only on the selected segment.'], ['Label', '<code>labelLarge</code>. Rest in <code>ink-muted</code>.']], { w: 300 }),
    usage: b.usage(['Switching the period or view of the content just below it.', 'Two or three short, mutually exclusive options.'],
      ['Submitting or navigating. Those are buttons.', 'More than three options. Use tabs or a dropdown.', 'Settings that persist. Use radio rows or a switch.']),
    dodont: b.dodont([
      [[seg(0), 'Fill, border and tick: three cues.'], [seg(0).replace('px-seg"', 'px-seg" style="--plix-segmented-selected-border:transparent"').replace(/<svg[\s\S]*?<\/svg>/, ''), 'Fill alone. In grey light the picked half disappears.']],
      [[seg(0), 'Tag corners, so it doesn\'t read as two buttons.'], [seg(0).replace('px-seg"', 'px-seg" style="border-radius:var(--plix-radius-full);--plix-segmented-selected-radius:var(--plix-radius-full)"'), 'Pills. In Plix a pill is a button, and this isn\'t one.']],
    ]),
    tokens: b.tokens('segmented') + b.note('<b>Selected state (2026-11-08, Mikky).</b> A selected chip, row, segment or tile stays white (<code>surface</code>) with ink text. A 1.5 dp (chips, segments) or 2 dp (rows, tiles) <code>selected-border</code> outline and an Orchid check carry the choice: Orchid 500 in light (4.64:1 on white), Orchid 400 in dark. The outline is an inset box-shadow, so nothing shifts on toggle. Press stays a neutral tint. The filled button, the active nav tab and badges keep their Orchid.'),
    a11y: a11y(['<code>role="radiogroup"</code> with <code>role="radio"</code> and <code>aria-checked</code>; arrow keys move the selection.', 'Each segment has a 48 dp target (the hit area extends above and below the 36 dp segment).', 'Selection never relies on colour: the tick and border show it too.', 'At 1.3× text the control grows; labels wrap rather than truncate.'],
      [['ink', 'surface'], ['ink-muted', 'surface'], ['selected-border', 'surface'], ['focus', 'surface']]),
    code: b.code([['Flutter', `enum Period { month, allTime }

PlixSegmented<Period>(
  segments: const [
    PlixSegment(value: Period.month, label: 'This month'),
    PlixSegment(value: Period.allTime, label: 'All time'),
  ],
  selected: period,
  onChanged: (p) => setState(() => period = p),
);`], ['HTML', `<div class="px-seg" role="radiogroup" aria-label="Period">
  <button class="px-seg__opt px-sl px-focusable" role="radio" aria-checked="true"><svg>…Tick02…</svg><span>This month</span></button>
  <button class="px-seg__opt px-sl px-focusable" role="radio" aria-checked="false"><svg>…Tick02…</svg><span>All time</span></button>
</div>`]]),
    after: (root) => {
      const box = root.querySelector('#seg-demo');
      if (!box) return;
      const os = [...box.querySelectorAll('.px-seg__opt')], out = box.querySelector('.js-seg-out');
      const pick = (o) => { os.forEach((x) => x.setAttribute('aria-checked', String(x === o))); out.textContent = 'Showing ' + o.textContent.trim().replace(/^This/, 'this').replace(/^All/, 'all'); };
      os.forEach((o, i) => {
        o.addEventListener('click', () => pick(o));
        o.addEventListener('keydown', (e) => { const d = /Right|Down/.test(e.key) ? 1 : /Left|Up/.test(e.key) ? -1 : 0; if (d) { e.preventDefault(); const n = os[(i + d + os.length) % os.length]; n.focus(); pick(n); } });
      });
    },
  });

  // ===================== List row =====================
  const thumb = (an) => `<span class="px-row__lead"${A(an, 2)}><span class="px-row__thumb">${lines(4)}</span></span>`;
  const sync = (k) => ({ synced: `<span class="px-sync">${hz('Tick02')}Backed up</span>`, waiting: `<span class="px-sync px-sync--waiting">${hz('Clock01')}Waiting for Wi-Fi</span>`, failed: `<span class="px-sync px-sync--failed">${hz('AlertCircle')}Couldn't back up</span>` }[k]);
  const lrow = (o = {}) => {
    const an = !!o.anat;
    const lead = o.lead === 'none' ? '' : o.lead === 'avatar' ? `<span class="px-row__lead"${A(an, 2)}>${ui.avatar(o.t || 'aqua', o.e || '🦊', 40)}</span>` : o.lead === 'icon' ? `<span class="px-row__lead"${A(an, 2)}>${hz(o.icon || 'Folder01')}</span>` : thumb(an);
    let trail = '';
    if (o.trail === 'chevron') trail = hz('ArrowRight01');
    else if (o.trail === 'overflow') trail = iconbtn('MoreVertical', `More options for ${o.title || 'MTH 101 notes'}`);
    else if (o.trail === 'meta') trail = esc(o.trailText || 'Tue');
    else if (o.trail === 'check') trail = `<span class="px-row__check">${hz('Tick02')}</span>`;
    else if (o.trail) trail = sync(o.trail);
    const two = o.meta !== false;
    const tag = o.button === false ? 'div' : 'button';
    const role = o.trail === 'overflow' ? ` role="button" tabindex="0"` : '';
    const el = o.trail === 'overflow' ? 'div' : tag;
    return `<${el}${el === 'button' ? ' type="button"' : ''}${role} class="px-row ${two ? 'px-row--two' : ''} ${o.lead === 'none' ? 'px-row--no-lead' : ''} px-sl px-focusable ${o.cls || ''}"${o.cls && o.cls.includes('is-disabled') && el === 'button' ? ' disabled' : ''}${o.cls && o.cls.includes('is-selected') ? ' aria-pressed="true"' : ''}${an ? ' data-anat="1" data-ax="0.5"' : ''}>` +
      lead + `<span class="px-row__body"><span class="px-row__title"${A(an, 3)}>${esc(o.title || 'MTH 101 notes')}</span>${two ? `<span class="px-row__meta"${A(an, 4)}>${esc(o.meta || '2.1 MB · 18 pages')}</span>` : ''}</span>` +
      `<span class="px-row__trail"${A(an, 5)}>${trail}</span></${el}>`;
  };
  const list = (rows, o = {}) => frame(`<div class="px-list ${o.divided === false ? '' : 'px-list--divided'}">${rows.join('')}</div>`, o);
  comp({
    id: 'list-row', title: 'List row', keywords: 'list row item document thumbnail avatar icon chevron overflow sync backup waiting failed selected cr-04',
    lede: 'The row behind most lists in Plix: documents, folders, people, settings links. One line is 56 dp, two lines 72 dp, and both grow with the text. Leading is a page thumbnail, a Tag avatar or an icon; trailing is meta, a chevron, overflow or the backup state.',
    meta: meta('<code>component.list-row</code>', '<code>.px-row</code> (+ <code>--two</code>, <code>.is-selected</code>), <code>.px-sync</code>', '<code>PlixListRow</code>, <code>PlixRowThumb</code>, <code>PlixRowIcon</code>, <code>PlixSyncState</code>'),
    preview: b.stage(list([lrow({ trail: 'synced' }), lrow({ title: 'CHM 102 past questions', meta: '4.8 MB · 32 pages', trail: 'waiting' }), lrow({ lead: 'icon', icon: 'Folder01', title: 'Second semester', meta: '6 documents', trail: 'chevron' }), lrow({ lead: 'avatar', t: 'butter', e: '🐝', title: '@tolu', meta: 'UNILAG', trail: 'chevron' })])) + b.note('Example titles, sizes and handles.'),
    variants: b.variants([
      { demo: list([lrow({ trail: 'overflow' })]), name: 'Document', desc: 'S10, S11. The real first page as a 40 dp paper thumbnail, "2.1 MB · 18 pages", overflow for Rename, Move, Share and Delete.' },
      { demo: list([lrow({ lead: 'icon', icon: 'Folder01', title: 'Second semester', meta: '6 documents', trail: 'chevron' })]), name: 'Folder', desc: 'S10, S12-move. A 24 dp icon in a 40 dp box and a chevron.' },
      { demo: list([lrow({ lead: 'avatar', t: 'iris', e: '🦉', title: '@ade', meta: 'Sent MTH 101 past questions', trail: 'meta', trailText: '9:41' })]), name: 'Person', desc: 'S16 Shared with me, S42. The Tag avatar leads; the person is never just a name.' },
      { demo: list([lrow({ lead: 'none', meta: false, title: 'How points work', trail: 'chevron' })]), name: 'One line, no leading', desc: 'Links inside a screen (S50 "How points work").' },
      { demo: list([lrow({ trail: 'synced' }), lrow({ title: 'PHY 101 lab manual', meta: '3.3 MB · 12 pages', trail: 'waiting' }), lrow({ title: 'GST 111 summary', meta: '0.9 MB · 4 pages', trail: 'failed' })]), name: 'Backup state', desc: 'Signed-in backup (S10): synced, waiting and failed, always icon + words. Failed is the only red.' },
      { demo: list([lrow({ cls: 'is-selected', trail: 'check' }), lrow({ title: 'CHM 102 past questions', meta: '4.8 MB · 32 pages' })]), name: 'Selected (multi-select)', desc: 'Long-press to select. Stays white: a 2 dp Orchid outline and the check-circle carry it.' },
    ], { wide: true }),
    states: b.states([
      [list([lrow({ trail: 'chevron' })]), 'Rest'],
      [list([lrow({ trail: 'chevron', cls: 'is-hover' })]), 'Hover'],
      [list([lrow({ trail: 'chevron', cls: 'is-focus' })]), 'Focus'],
      [list([lrow({ trail: 'chevron', cls: 'is-pressed' })]), 'Pressed'],
      [list([lrow({ trail: 'check', cls: 'is-selected' })]), 'Selected'],
      [list([lrow({ trail: 'chevron', cls: 'is-disabled', meta: 'Sending needs a connection.' })]), 'Disabled, with the reason'],
      [list([`<div class="px-row px-row--two"><span class="px-row__lead"><span class="px-skel" style="width:var(--plix-list-row-thumb-width);aspect-ratio:1/1.414"></span></span><span class="px-row__body px-skel-stack"><span class="px-skel px-skel--title" style="width:70%"></span><span class="px-skel px-skel--line" style="width:45%"></span></span><span></span></div>`]), 'Loading (skeleton)'],
      [list([lrow({ trail: 'failed' })]), 'Error: backup failed'],
    ], { wide: true, stretch: true }) +
      `<h3>Light and dark</h3>` + b.split(() => list([lrow({ trail: 'synced' }), lrow({ lead: 'avatar', title: '@tolu', meta: 'UNILAG', trail: 'chevron' })])) +
      `<h3>1.3× text</h3>` + b.states([[list([fs130(lrow({ title: 'CHM 102 past questions, second semester', meta: '4.8 MB · 32 pages', trail: 'waiting' }))]), '1.3× text: the row grows, the title wraps, nothing truncates']], { wide: true, stretch: true }),
    anatomy: b.anatomy(list([lrow({ anat: true, trail: 'synced' })], { divided: false }), [['Row', 'Min 56 (one line) / 72 (two lines), 16 dp inset, 16 dp gap, <code>surface</code>.'], ['Leading', '40 dp: page thumbnail (radius 6, paper), Tag avatar or a 24 dp icon in <code>ink-muted</code>.'], ['Title', '<code>titleMedium</code>, wraps.'], ['Meta', '<code>bodySmall</code>, <code>ink-muted</code>, tabular.'], ['Trailing', 'Meta, chevron, a 48 dp overflow button or the sync state (16 dp icon + words).']], { w: 360 }),
    usage: b.usage(['Lists of documents, folders, people and links.', 'Showing the backup state of each document once signed in.', 'Multi-select with a long press (move, delete, send).'],
      ['Explore results with a real first page as the hero. Use the resource card.', 'Settings with switches and values. Use the settings row.', 'Leaderboard rows. Use the rank row: it always says thank you.']),
    dodont: b.dodont([
      [[list([lrow({ trail: 'failed' })]), 'Icon + words for the backup state.'], [list([lrow({ trail: 'meta', trailText: '' }).replace('<span class="px-row__trail">', '<span class="px-row__trail"><span class="px-badge px-badge--dot px-badge--inline" style="background:var(--plix-error)"></span>')]), 'A red dot alone: nobody knows what it means.']],
      [[list([fs130(lrow({ title: 'CHM 102 past questions, second semester' }))]), 'Let long titles wrap to two lines; the course code leads, so it always shows.'], [list([lrow({ title: 'CHM 102 past questions, second semester' }).replace('class="px-row__title"', 'class="px-row__title" style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis"')]), 'Truncating hides the course code people are scanning for.']],
    ]),
    tokens: b.tokens('list-row') + b.note('<b>Selected state (2026-11-08, Mikky).</b> A selected chip, row, segment or tile stays white (<code>surface</code>) with ink text. A 1.5 dp (chips, segments) or 2 dp (rows, tiles) <code>selected-border</code> outline and an Orchid check carry the choice: Orchid 500 in light (4.64:1 on white), Orchid 400 in dark. The outline is an inset box-shadow, so nothing shifts on toggle. Press stays a neutral tint. The filled button, the active nav tab and badges keep their Orchid.'),
    a11y: a11y(['The whole row is one target with one label: "MTH 101 notes, 2.1 MB, 18 pages, backed up".', 'An overflow button is its own 48 dp target with its own label ("More options for MTH 101 notes"); in Flutter it is a separate semantics node.', 'Min height, never a fixed height: rows grow at 1.3× text.', 'Selected rows announce "selected"; the tick and border show it without colour.', 'Sync words are assumed copy (not in the voice deck yet): "Backed up", "Waiting for Wi-Fi", "Couldn\'t back up".'],
      [['ink', 'surface'], ['ink-muted', 'surface'], ['error', 'surface'], ['selected-border', 'surface'], ['focus', 'surface']]),
    code: b.code([['Flutter', `PlixListRow(
  leading: PlixRowThumb(child: firstPage), // or PlixTagAvatar(size: 40) / PlixRowIcon(icon: PlixIcons.folder)
  title: 'MTH 101 notes',
  meta: '2.1 MB · 18 pages',
  sync: PlixSyncState.waiting, // synced · waiting · failed: icon + words
  overflow: PlixOverflowMenu(items: [
    PlixMenuItem(label: 'Rename', icon: PlixIcons.rename, onSelected: rename),
    PlixMenuItem(label: 'Delete', icon: PlixIcons.del, destructive: true, onSelected: confirmDelete),
  ]),
  selected: selection.contains(doc.id),
  onTap: open,
  onLongPress: startSelecting,
);`], ['HTML', `<div class="px-list px-list--divided">
  <button class="px-row px-row--two px-sl px-focusable">
    <span class="px-row__lead"><span class="px-row__thumb">…first page…</span></span>
    <span class="px-row__body"><span class="px-row__title">MTH 101 notes</span><span class="px-row__meta">2.1 MB · 18 pages</span></span>
    <span class="px-row__trail"><span class="px-sync px-sync--waiting"><svg>…Clock01…</svg>Waiting for Wi-Fi</span></span>
  </button>
</div>`]]),
  });

  // ===================== Settings row =====================
  const sw = (on, cls = '', label = '') => `<span class="px-switch ${cls}"><input type="checkbox" role="switch" class="px-switch__input"${on ? ' checked' : ''}${label ? ` aria-label="${esc(label)}"` : ''}${cls.includes('is-disabled') ? ' disabled' : ''}><span class="px-switch__track"></span><span class="px-switch__thumb">${hz('Tick02')}</span></span>`;
  const srow = (o = {}) => {
    const an = !!o.anat;
    const icon = o.icon ? withAnat(hz(o.icon), an ? 2 : 0) : '';
    let end = '';
    if (o.value) end += `<span${A(an, 5)}>${esc(o.value)}</span>`;
    if (o.chevron) end += hz('ArrowRight01');
    if (o.sw !== undefined) end += `<span${A(an, 5)} style="display:inline-grid">${sw(o.sw, o.swCls || '')}</span>`;
    const el = o.sw !== undefined ? 'label' : 'button';
    return `<${el}${el === 'button' ? ' type="button"' : ''} class="px-set ${o.icon ? 'px-set--lead' : ''} ${o.danger ? 'px-set--danger' : ''} px-sl ${el === 'button' ? 'px-focusable' : ''} ${o.cls || ''}"${o.cls && o.cls.includes('is-disabled') && el === 'button' ? ' disabled' : ''}${an ? ' data-anat="1" data-ax="0.5"' : ''}>` +
      `${icon}<span class="px-set__text"><span class="px-set__label"${A(an, 3)}>${esc(o.label)}</span>${o.helper ? `<span class="px-set__helper"${A(an, 4)}>${esc(o.helper)}</span>` : ''}</span><span class="px-set__end">${end}</span></${el}>`;
  };
  const sect = (l, an) => `<p class="px-set-section"${an ? ' data-anat="6" data-ax="0.1"' : ''}>${esc(l)}</p>`;
  const S62 = () => frame(sect('Sharing') + srow({ icon: 'UserMultiple', label: 'Who can send me files', value: 'Anyone with Requests', chevron: true }) + srow({ icon: 'UserBlock01', label: 'Blocked handles', value: '2', chevron: true }) +
    sect('Backup and storage') + srow({ icon: 'Wifi01', label: 'Wi-Fi-only backup', helper: 'Saves your mobile data.', sw: true }) + srow({ icon: 'TextFont', label: 'Text mode as default', helper: 'Smaller, high-contrast pages.', sw: false }) + srow({ icon: 'HardDrive', label: 'Storage', value: '1.2 GB', chevron: true }) +
    sect('Look') + srow({ icon: 'Palette', label: 'App icon', value: 'Plix', chevron: true }) +
    sect('Account') + srow({ icon: 'Logout01', label: 'Sign out' }) + srow({ icon: 'Delete02', label: 'Delete account', danger: true }), { id: 'set-demo' });
  comp({
    id: 'settings-row', title: 'Settings row', keywords: 'settings row preference switch value chevron destructive section label s60 s62 cr-05',
    lede: 'Rows for Me and Settings: a label, an optional helper line, and on the right a value with a chevron, a switch, or nothing. Section labels group them. A destructive row is red with an icon and words.',
    meta: meta('<code>component.settings-row</code>', '<code>.px-set-section</code>, <code>.px-set</code> (+ <code>--lead</code>, <code>--danger</code>)', '<code>PlixSettingsSection</code>, <code>PlixSettingsRow</code>'),
    preview: b.stage(S62()) + b.note('S62 Settings, from the FR-PRF spec. Values ("Anyone with Requests", "1.2 GB", "2") and the "Saves your mobile data." helper are examples. Tap the switches.'),
    variants: b.variants([
      { demo: frame(srow({ icon: 'UserMultiple', label: 'Who can send me files', value: 'Anyone with Requests', chevron: true })), name: 'Value + chevron', desc: 'Opens a choice (radio rows in a sheet). The current value is on the right, so nobody has to open it to know.' },
      { demo: frame(srow({ icon: 'Wifi01', label: 'Wi-Fi-only backup', sw: true })), name: 'Switch', desc: 'An instant on/off. The whole row toggles it, not just the switch.' },
      { demo: frame(srow({ icon: 'TextFont', label: 'Text mode as default', helper: 'Smaller, high-contrast pages.', sw: false })), name: 'With helper', desc: 'One line that says what the setting does. Helper copy from voice-and-tone §4.3.' },
      { demo: frame(srow({ icon: 'Delete02', label: 'Delete account', danger: true })), name: 'Destructive', desc: 'S62 → S63. Error colour with an icon and words; the confirmation happens on the next screen.' },
      { demo: frame(sect('Account') + srow({ label: 'Sign out' })), name: 'Section label', desc: '<code>titleSmall</code> in <code>ink-muted</code>, 24 dp above, 8 dp below. Sentence case.' },
    ], { wide: true }),
    states: b.states([
      [frame(srow({ icon: 'HardDrive', label: 'Storage', value: '1.2 GB', chevron: true })), 'Rest'],
      [frame(srow({ icon: 'HardDrive', label: 'Storage', value: '1.2 GB', chevron: true, cls: 'is-hover' })), 'Hover'],
      [frame(srow({ icon: 'HardDrive', label: 'Storage', value: '1.2 GB', chevron: true, cls: 'is-focus' })), 'Focus'],
      [frame(srow({ icon: 'HardDrive', label: 'Storage', value: '1.2 GB', chevron: true, cls: 'is-pressed' })), 'Pressed'],
      [frame(srow({ icon: 'Wifi01', label: 'Wi-Fi-only backup', sw: true })), 'Switch on'],
      [frame(srow({ icon: 'Wifi01', label: 'Wi-Fi-only backup', sw: false })), 'Switch off'],
      [frame(srow({ icon: 'Wifi01', label: 'Wi-Fi-only backup', helper: 'Sign in to back up. Your documents stay private.', sw: false, swCls: 'is-disabled', cls: 'is-disabled' })), 'Disabled, with the reason'],
      [frame(srow({ icon: 'Delete02', label: 'Delete account', danger: true, cls: 'is-pressed' })), 'Destructive pressed'],
    ], { wide: true, stretch: true }) +
      `<h3>Light and dark</h3>` + b.split(() => frame(srow({ icon: 'Wifi01', label: 'Wi-Fi-only backup', sw: true }) + srow({ icon: 'Delete02', label: 'Delete account', danger: true }))) +
      `<h3>1.3× text</h3>` + b.states([[frame(fs130(srow({ icon: 'UserMultiple', label: 'Who can send me files', value: 'Only people I\'ve accepted', chevron: true }))), '1.3× text: label and value wrap; the row grows']], { wide: true, stretch: true }),
    anatomy: b.anatomy(frame(sect('Backup and storage', true) + srow({ anat: true, icon: 'Wifi01', label: 'Wi-Fi-only backup', helper: 'Saves your mobile data.', sw: true })), [['Row', 'Min 56 dp, 16 dp inset, <code>surface</code>. The whole row is the target.'], ['Icon', 'Optional 24 dp, <code>ink-muted</code>.'], ['Label', '<code>bodyLarge</code>, <code>ink</code>.'], ['Helper', 'Optional <code>bodySmall</code>, <code>ink-muted</code>.'], ['End', 'A value (<code>bodyMedium</code>, <code>ink-muted</code>) + chevron, or a switch.'], ['Section label', '<code>titleSmall</code>, <code>ink-muted</code>.']], { w: 360 }),
    usage: b.usage(['S60 Me and S62 Settings.', 'A preference that is on or off (switch), or one choice from a short list (value + chevron).', 'Account actions: Sign out, Delete account.'],
      ['Lists of content. Use the list row.', 'A choice the person makes once in a flow. Use radio rows in the flow.', 'A destructive act that happens on tap. The row only opens the confirmation (S63).']),
    dodont: b.dodont([
      [[frame(srow({ icon: 'UserMultiple', label: 'Who can send me files', value: 'Anyone with Requests', chevron: true })), 'Show the current value.'], [frame(srow({ icon: 'UserMultiple', label: 'Who can send me files', chevron: true })), 'A bare chevron makes people open it just to check.']],
      [[frame(srow({ icon: 'Delete02', label: 'Delete account', danger: true })), 'Icon + words + error colour.'], [frame(srow({ label: 'Delete account' })), 'Styled like Sign out, the loss is invisible.']],
    ]),
    tokens: b.tokens('settings-row'),
    a11y: a11y(['A switch row is one control: <code>role="switch"</code> named by the row label ("Wi-Fi-only backup, on").', 'Value rows read label and value together: "Who can send me files, Anyone with Requests".', 'Section labels are headings.', 'Disabled rows say why in the helper line, never only by fading.', 'Min height 56 dp; rows grow at 1.3× text.'],
      [['ink', 'surface'], ['ink-muted', 'surface'], ['error', 'surface'], ['ink-muted', 'background'], ['focus', 'surface']]),
    code: b.code([['Flutter', `ListView(children: [
  const PlixSettingsSection(label: 'Backup and storage'),
  PlixSettingsRow(
    icon: PhosphorIconsRegular.wifiHigh,
    label: 'Wi-Fi-only backup',
    switchValue: wifiOnly,
    onSwitchChanged: (v) => setState(() => wifiOnly = v),
  ),
  PlixSettingsRow(icon: PhosphorIconsRegular.hardDrives, label: 'Storage', value: '1.2 GB', chevron: true, onTap: openStorage),
  const PlixSettingsSection(label: 'Account'),
  PlixSettingsRow(icon: PlixIcons.del, label: 'Delete account', destructive: true, onTap: openS63),
]);`], ['HTML', `<p class="px-set-section">Backup and storage</p>
<label class="px-set px-set--lead px-sl">
  <svg>…Wifi01…</svg>
  <span class="px-set__text"><span class="px-set__label">Wi-Fi-only backup</span></span>
  <span class="px-set__end"><span class="px-switch"><input type="checkbox" role="switch" class="px-switch__input" checked>
    <span class="px-switch__track"></span><span class="px-switch__thumb"><svg>…Tick02…</svg></span></span></span>
</label>
<button class="px-set px-set--lead px-set--danger px-sl px-focusable"><svg>…Delete02…</svg>
  <span class="px-set__text"><span class="px-set__label">Delete account</span></span><span class="px-set__end"></span></button>`]]),
  });

  // ===================== Search bar =====================
  const search = (o = {}) => {
    const an = !!o.anat;
    const dis = (o.cls || '').includes('is-disabled');
    const bar = `<div class="px-search ${o.cls || ''}" role="search"${an ? ' data-anat="1" data-ax="0.92"' : ''}>${o.handle ? '' : withAnat(hz('Search01'), an ? 2 : 0)}` +
      `${o.handle ? `<span class="px-search__prefix"${A(an, 2)}>@</span>` : ''}<input type="search" aria-label="${esc(o.label || o.ph || 'Search')}" placeholder="${esc(o.ph || 'Search by keyword or course code')}" value="${esc(o.value || '')}"${dis ? ' disabled' : ''}${A(an, 3)}>` +
      `<span${A(an, 4)} style="display:inline-grid">${iconbtn('Cancel01', 'Clear search', 'px-search__clear')}</span></div>`;
    return o.helper ? `<div class="px-search-wrap" style="width:100%">${bar}<span class="px-field__helper">${hz(o.helperIcon || 'InformationCircle')}<span>${esc(o.helper)}</span></span></div>` : bar;
  };
  const sbox = (html, w = 340) => `<div style="width:100%;max-width:${w}px">${html}</div>`;
  comp({
    id: 'search-bar', title: 'Search bar', keywords: 'search bar field find query course code handle clear offline s02 s04 s30 s31 s42 cr-06',
    lede: 'A pinned field for finding things: notes by keyword or course code in Explore, a university in onboarding, a handle when sending. Clean white with a 1 dp hairline at rest, a 2 dp Orchid outline when focused (2026-11-08, Mikky), and Clear appears once there is text.',
    meta: meta('<code>component.search</code>', '<code>.px-search</code> (+ <code>__prefix</code>, <code>__clear</code>)', '<code>PlixSearchField</code> (theme <code>searchBarTheme</code>)'),
    preview: b.stage(`<div id="search-demo" style="width:100%;max-width:340px;display:grid;gap:var(--plix-space-4)">${search()}<p class="plix-body-small js-search-out" style="margin:0;color:var(--plix-ink-muted)">Type, then clear.</p></div>`),
    variants: b.variants([
      { demo: sbox(search()), name: 'Explore', desc: 'S30, S31. Keyword or course code (FR-EXP-02); course codes are matched normalised, so "mth101" finds "MTH 101".' },
      { demo: sbox(search({ ph: 'Search your university' })), name: 'Picker', desc: 'S04 university, S02 field of study. The list filters as you type.' },
      { demo: sbox(search({ handle: true, ph: 'Search for a handle' })), name: 'Handle', desc: 'S42 Send. The "@" is fixed; people type the handle only.' },
      { demo: sbox(search({ helper: 'Connect to the internet to search Explore.', helperIcon: 'WifiOff01', cls: 'is-disabled' })), name: 'Offline', desc: 'Disabled with the reason underneath, never silently. Your own documents still search offline.' },
    ]),
    states: b.states([
      [sbox(search(), 300), 'Empty'],
      [sbox(search({ cls: 'is-focus' }), 300), 'Focus'],
      [sbox(search({ value: 'MTH 101', cls: 'is-focus' }), 300), 'Typing (Clear shows)'],
      [sbox(search({ value: 'MTH 101' }), 300), 'With text, not focused'],
      [sbox(search({ handle: true, ph: 'Search for a handle', value: 'tolu', cls: 'is-focus' }), 300), 'Handle typing'],
      [sbox(search({ helper: 'Connect to the internet to search Explore.', helperIcon: 'WifiOff01', cls: 'is-disabled' }), 300), 'Disabled (offline)'],
      [sbox(search({ value: 'MTH 101' }) + `<div style="margin-top:var(--plix-space-4)" class="px-progress px-progress--indeterminate"><div class="px-progress__bar"><i></i></div></div>`, 300), 'Loading results'],
      [sbox(search({ handle: true, ph: 'Search for a handle', value: 'tolu_x', helper: 'No one with that handle', helperIcon: 'AlertCircle' }).replace('px-field__helper"', 'px-field__helper" style="color:var(--plix-error)"'), 300), 'No match (S42)'],
    ], { wide: true }) + `<h3>Light and dark</h3>` + b.split(() => sbox(search({ value: 'MTH 101' }), 300)) +
      `<h3>1.3× text</h3>` + b.states([[sbox(fs130(search()), 340), '1.3× text: the field grows taller with the text']], { wide: true }),
    anatomy: b.anatomy(sbox(search({ anat: true, value: 'MTH 101' })), [['Field', '48 dp, radius 12 (Tag corner, never a pill), <code>surface</code> with a 1 dp <code>line-strong</code> hairline; focus is a 2 dp <code>selected-border</code> outline.'], ['Icon or prefix', '<code>Search01</code> 24 dp, or the fixed "@" for handles, in <code>ink-muted</code>.'], ['Input', '<code>bodyLarge</code>; placeholder in <code>ink-muted</code>.'], ['Clear', '48 dp <code>Cancel01</code>, only once there is text.']], { w: 340 }),
    usage: b.usage(['Explore search (keyword or course code).', 'Long pickers: university, field of study.', 'Finding a handle to send to.'],
      ['Short lists you can see at a glance. Show them.', 'Filtering by type, subject or university. Use dropdown chips beside the search.', 'Free-text entry in a form. Use the text field.']),
    dodont: b.dodont([
      [[sbox(search({ helper: 'Connect to the internet to search Explore.', helperIcon: 'WifiOff01', cls: 'is-disabled' }), 300), 'Disabled with the reason.'], [sbox(search({ cls: 'is-disabled' }), 300), 'Greyed out with no reason.']],
      [[sbox(search({ handle: true, ph: 'Search for a handle' }), 300), 'Fix the "@" so nobody types it twice.'], [sbox(search({ ph: 'Search for a handle', value: '@@tolu' }), 300), 'Letting people type "@" leads to "@@tolu".']],
    ]),
    tokens: b.tokens('search'),
    a11y: a11y(['<code>role="search"</code> around an input with its own label ("Search by keyword or course code").', 'Clear is a 48 dp button labelled "Clear search"; it returns focus to the input.', 'Focus shows a 2 dp <code>primary</code> border on top of the change to <code>surface</code>.', 'Results update politely: a live region announces "12 results" once typing pauses, not on every key.', 'Offline, the reason is text under the field and is read with it.'],
      [['ink', 'surface-container'], ['ink-muted', 'surface-container'], ['primary', 'surface-container'], ['ink-muted', 'background']]),
    code: b.code([['Flutter', `// Explore (S30)
PlixSearchField(
  hint: 'Search by keyword or course code',
  controller: query,
  onChanged: search,
  enabled: online, // offline: show "Connect to the internet to search Explore." under it
);

// Send (S42): the "@" is a fixed prefix
const PlixSearchField(hint: 'Search for a handle', handle: true);`], ['HTML', `<div class="px-search" role="search">
  <svg>…Search01…</svg>
  <input type="search" aria-label="Search by keyword or course code" placeholder="Search by keyword or course code">
  <button class="px-iconbtn px-search__clear px-sl px-focusable" aria-label="Clear search"><svg>…Cancel01…</svg></button>
</div>
<!-- handle variant: <span class="px-search__prefix">@</span> instead of the icon -->`]]),
    after: (root) => {
      const box = root.querySelector('#search-demo');
      if (!box) return;
      const input = box.querySelector('input'), clear = box.querySelector('.px-search__clear'), out = box.querySelector('.js-search-out');
      input.addEventListener('input', () => { out.textContent = input.value ? `Searching for "${input.value}" (example)` : 'Type, then clear.'; });
      clear.addEventListener('click', () => { input.value = ''; input.dispatchEvent(new Event('input')); input.focus(); });
    },
  });

  // ===================== Menu and dropdown =====================
  const mi = (label, o = {}) => `<button type="button" class="px-menu__item px-sl ${o.danger ? 'px-menu__item--danger' : ''} ${o.cls || ''}" role="${o.radio ? 'menuitemradio' : 'menuitem'}"${o.selected ? ' aria-checked="true"' : o.radio ? ' aria-checked="false"' : ''}${o.disabled ? ' aria-disabled="true"' : ''}${o.anat ? ` data-anat="${o.anat}" data-ax="0.2"` : ''}>${o.icon ? hz(o.icon) : ''}<span>${esc(label)}</span>${o.selected ? hz('Tick02') : ''}</button>`;
  const menu = (items, o = {}) => `<div class="px-menu ${o.cls || ''}" role="menu" aria-label="${esc(o.label || 'More options')}"${o.attrs || ''}${o.anat ? ' data-anat="1" data-ax="0.9"' : ''}>${items.join('')}</div>`;
  const docMenu = (o = {}) => menu([mi('Rename', { icon: 'PencilEdit02', anat: o.anat ? 2 : 0 }), mi('Move…', { icon: 'FolderMoveTo' }), mi('Share', { icon: 'Share08' }), mi('Send to a handle', { icon: 'Send', disabled: o.offline }), '<div class="px-menu__sep" role="separator"></div>', mi('Delete', { icon: 'Delete02', danger: true, anat: o.anat ? 3 : 0 })], o);
  const addPagesBtn = (cls = '') => ui.btn('tonal', 'Add pages', { icon: 'stack', cls, attrs: ' aria-haspopup="menu" aria-expanded="false"' }).replace('</button>', hz('ArrowDown01') + '</button>');
  const addMenu = () => menu([mi('Scan', { icon: 'Scan' }), mi('Import', { icon: 'FileImport' })], { label: 'Add pages' });
  const TYPES = ['Past questions', 'Lecture notes', 'Textbooks', 'Study materials'];
  const dropdown = (label, value, o = {}) => `<div class="px-field ${o.cls || ''}" style="width:100%;max-width:${o.w || 320}px"><span class="px-field__label">${esc(label)}</span>` +
    `<button type="button" class="px-field__box" aria-haspopup="listbox" aria-expanded="${(o.cls || '').includes('is-open')}"${(o.cls || '').includes('is-disabled') ? ' disabled' : ''}${o.anat ? ' data-anat="4" data-ax="0.9"' : ''}><span class="px-field__value ${value ? '' : 'is-placeholder'}">${esc(value || o.ph || 'Choose one')}</span>${hz('ArrowDown01')}</button>` +
    (o.helper ? `<span class="px-field__helper">${o.helperIcon ? hz(o.helperIcon) : ''}<span>${esc(o.helper)}</span></span>` : '') + '</div>';
  const typeMenu = (sel = 0) => menu(TYPES.map((t, i) => mi(t, { radio: true, selected: i === sel })), { label: 'Type' });
  comp({
    id: 'menu', title: 'Menu and dropdown', keywords: 'menu dropdown overflow more options popup select field add pages share folder subject type licence cr-08',
    lede: 'A short list of actions or choices that opens from something you tapped: the overflow ⋯ on a row or app bar, a button menu like "Add pages", or a dropdown field that always shows its value. Items are 48 dp; the menu is tone plus a hairline, never a shadow.',
    meta: meta('<code>component.menu</code>', '<code>.px-menu</code>, <code>.px-menu__item</code>, <code>button.px-field__box</code>', '<code>PlixOverflowMenu</code>, <code>PlixButtonMenu</code>, <code>PlixMenuItem</code>, <code>PlixDropdownField&lt;T&gt;</code>'),
    preview: b.stage(`<div id="menu-demo" style="position:relative;width:100%;max-width:360px">${frame(appbar({ actions: [['Share08', 'Share'], ['MoreVertical', 'More options']] }).replace('aria-label="More options"', 'aria-label="More options" aria-haspopup="menu" aria-expanded="false"') + `<div style="height:300px"></div>`)}` +
      `<div class="js-menu" hidden style="position:absolute;top:var(--plix-space-12);right:var(--plix-space-2);z-index:3">${docMenu({ cls: 'is-entering' })}</div></div>`) + b.note('Tap ⋯. Escape or a tap outside closes it. Labels are examples except "Move…" (voice-and-tone §4.3).'),
    variants: b.variants([
      { demo: docMenu(), name: 'Overflow menu', desc: 'S11, S12-more, S31. Everything that doesn\'t earn a place in the app bar. Destructive items go last, after a divider.' },
      { demo: `<div style="display:grid;gap:var(--plix-space-2);justify-items:start">${addPagesBtn()}${addMenu()}</div>`, name: 'Button menu', desc: 'S12 "Add pages ▾": Scan · Import (voice-and-tone §4.3). Also S32 Share ▾.' },
      { demo: col(dropdown('Type', 'Past questions') + dropdown('Folder', 'Second semester'), 300), name: 'Dropdown field', desc: 'S21, S40: folder, subject, type, licence. Looks like a text field and always shows its value.' },
      { demo: `<div style="display:grid;gap:var(--plix-space-2);width:100%;max-width:300px">${dropdown('Type', 'Lecture notes', { cls: 'is-open', w: 300 })}${typeMenu(1)}</div>`, name: 'Dropdown, open', desc: 'The current value is ticked on a <code>primary-container</code> ground. Picking closes the menu.' },
    ]),
    states: b.states([
      [menu([mi('Rename', { icon: 'PencilEdit02' })]), 'Item rest'],
      [menu([mi('Rename', { icon: 'PencilEdit02', cls: 'is-hover' })]), 'Item hover'],
      [menu([mi('Rename', { icon: 'PencilEdit02', cls: 'is-focus' })]).replace('px-menu__item px-sl', 'px-menu__item px-sl px-focusable'), 'Item focus'],
      [menu([mi('Rename', { icon: 'PencilEdit02', cls: 'is-pressed' })]), 'Item pressed'],
      [menu([mi('Lecture notes', { radio: true, selected: true })]), 'Item selected'],
      [menu([mi('Send to a handle', { icon: 'Send', disabled: true })]), 'Item disabled (offline)'],
      [menu([mi('Delete', { icon: 'Delete02', danger: true })]), 'Destructive item'],
      [sbox(dropdown('Type', '', { ph: 'Choose a type' }), 260), 'Dropdown empty'],
      [sbox(dropdown('Type', 'Past questions', { cls: 'is-focus' }), 260), 'Dropdown focus'],
      [sbox(dropdown('Type', 'Past questions', { cls: 'is-open' }), 260), 'Dropdown open'],
      [sbox(dropdown('Course code', '', { ph: 'Choose a course', cls: 'is-error', helper: 'Add a course code so people can find this.', helperIcon: 'AlertCircle' }), 260), 'Dropdown error'],
      [sbox(dropdown('Folder', 'Second semester', { cls: 'is-disabled' }), 260), 'Dropdown disabled'],
      [addPagesBtn('is-pressed'), 'Button menu pressed'],
    ], { wide: true }) + `<h3>Light and dark</h3>` + b.split(() => docMenu()) +
      `<h3>1.3× text</h3>` + b.states([[fs130(row(docMenu())), '1.3× text: items grow; the menu widens up to 320 dp, then wraps']], { wide: true }),
    anatomy: b.anatomy(`<div style="display:grid;gap:var(--plix-space-6);justify-items:center">${docMenu({ anat: true })}${sbox(dropdown('Type', 'Past questions', { anat: true }), 280)}</div>`, [['Menu', '<code>surface-container-low</code>, 1 dp <code>line-strong</code>, radius 12, 4 dp vertical padding, 200–320 dp wide. No shadow.'], ['Item', '48 dp, 16 dp inset, <code>bodyLarge</code>, optional 20 dp icon in <code>ink-muted</code>.'], ['Destructive item', '<code>error</code> text and icon, last, after a divider.'], ['Dropdown field', 'The 56 dp text field box; shows its value; <code>ArrowDown01</code> turns 180° when open.']], { w: 320 }),
    usage: b.usage(['Secondary actions on a row or screen (overflow).', 'One button with two or three ways to do it ("Add pages": Scan · Import).', 'Choosing one value from a known list in a form (dropdown field).'],
      ['The main action. Put it on screen as a button.', 'More than about seven items, or items that need explaining. Use a sheet.', 'Two or three options that change the view. Use a segmented control.', 'Choices that need search. Use a picker with the search bar.']),
    dodont: b.dodont([
      [[docMenu(), 'Destructive last, after a divider, in error colour.'], [menu([mi('Delete', { icon: 'Delete02' }), mi('Rename', { icon: 'PencilEdit02' }), mi('Share', { icon: 'Share08' })]), 'Delete first and in ink: one slip away.']],
      [[sbox(dropdown('Type', 'Past questions'), 260), 'The field shows the value.'], [sbox(dropdown('Type', '', { ph: 'Type' }), 260), 'Only the label: nobody can tell what is set.']],
    ]),
    tokens: b.tokens('menu'),
    a11y: a11y(['The trigger has <code>aria-haspopup</code> and <code>aria-expanded</code>; focus moves into the menu and arrow keys move between items.', 'Escape or Back closes the menu and returns focus to the trigger.', 'Dropdown choices are radio items: the current one is "selected", shown by the Orchid tick and the word in TalkBack, not colour alone (no fill since 2026-11-08).', 'Disabled items stay in place with <code>aria-disabled</code> and say why nearby (for example "Sending needs a connection.").', 'Every item is 48 dp tall.'],
      [['ink', 'surface-container-low'], ['ink-muted', 'surface-container-low'], ['error', 'surface-container-low'], ['selected-border', 'surface-container-low'], ['field-border', 'surface']]),
    code: b.code([['Flutter', `// Overflow on a row or the app bar
PlixOverflowMenu(items: [
  PlixMenuItem(label: 'Rename', icon: PlixIcons.rename, onSelected: rename),
  PlixMenuItem(label: 'Move…', icon: PlixIcons.move, onSelected: move),
  PlixMenuItem(label: 'Delete', icon: PlixIcons.del, destructive: true, onSelected: confirmDelete),
]);

// S12 "Add pages ▾"
PlixButtonMenu(label: 'Add pages', items: [
  PlixMenuItem(label: 'Scan', icon: PlixIcons.scan, onSelected: scan),
  PlixMenuItem(label: 'Import', icon: PlixIcons.fileImport, onSelected: importPdf),
]);

// S40 type field
PlixDropdownField<String>(
  label: 'Type',
  value: type,
  entries: const [
    PlixDropdownEntry(value: 'pq', label: 'Past questions'),
    PlixDropdownEntry(value: 'notes', label: 'Lecture notes'),
  ],
  onChanged: (v) => setState(() => type = v),
);`], ['HTML', `<button class="px-iconbtn px-sl px-focusable" aria-label="More options" aria-haspopup="menu" aria-expanded="true">…</button>
<div class="px-menu" role="menu" aria-label="More options">
  <button class="px-menu__item px-sl" role="menuitem"><svg>…PencilEdit02…</svg><span>Rename</span></button>
  <div class="px-menu__sep" role="separator"></div>
  <button class="px-menu__item px-menu__item--danger px-sl" role="menuitem"><svg>…Delete02…</svg><span>Delete</span></button>
</div>

<div class="px-field is-open">
  <span class="px-field__label">Type</span>
  <button class="px-field__box" aria-haspopup="listbox" aria-expanded="true"><span class="px-field__value">Past questions</span><svg>…ArrowDown01…</svg></button>
</div>`]]),
    after: (root) => {
      const box = root.querySelector('#menu-demo');
      if (!box) return;
      const btn = box.querySelector('[aria-label="More options"]'), pop = box.querySelector('.js-menu');
      const items = () => [...pop.querySelectorAll('.px-menu__item:not([aria-disabled="true"])')];
      const set = (open) => {
        pop.hidden = !open; btn.setAttribute('aria-expanded', String(open));
        if (open) { const m = pop.querySelector('.px-menu'); m.classList.remove('is-entering'); void m.offsetWidth; m.classList.add('is-entering'); items()[0].focus(); }
      };
      btn.addEventListener('click', (e) => { e.stopPropagation(); set(pop.hidden); });
      pop.addEventListener('click', (e) => { if (e.target.closest('.px-menu__item:not([aria-disabled="true"])')) { set(false); btn.focus(); } });
      pop.addEventListener('keydown', (e) => {
        const its = items(), i = its.indexOf(document.activeElement);
        if (e.key === 'ArrowDown') { e.preventDefault(); its[(i + 1) % its.length].focus(); }
        if (e.key === 'ArrowUp') { e.preventDefault(); its[(i - 1 + its.length) % its.length].focus(); }
      });
      const onDoc = (e) => { if (!document.body.contains(box)) { document.removeEventListener('click', onDoc); document.removeEventListener('keydown', onKey); return; } if (!pop.hidden && !pop.contains(e.target)) set(false); };
      const onKey = (e) => { if (e.key === 'Escape' && !pop.hidden) { set(false); btn.focus(); } };
      document.addEventListener('click', onDoc);
      document.addEventListener('keydown', onKey);
    },
  });
})();

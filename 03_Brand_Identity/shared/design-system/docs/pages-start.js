/* Getting started: Overview, How to use, Changelog. */
(function () {
  const { D, T, R, esc, ui, b, page } = window.DOCS;
  const compCount = Object.keys(T.component).length;
  const iconCount = Object.keys(D.icons.huge).length + Object.keys(D.icons.custom).length + Object.keys(D.icons.nav).length;
  const pairs = D.contrast.themes.light.length + D.contrast.themes.dark.length + D.contrast.tags.length;

  page({
    id: 'overview', group: 'Getting started', title: 'Overview', keywords: 'introduction principles about',
    lede: 'The tokens, components and patterns behind the Plix app (Flutter, Android first) and its web pages. Everything on this site is drawn from <code>tokens.json</code>, so what you see here is what ships.',
    meta: `<span><b>Version</b> ${D.version}</span><span><b>Updated</b> ${D.date}</span><span><b>Status</b> waiting on Mikky's approval</span>`,
    sections: () => [
      { id: 'principles', title: 'Principles', html: `<div class="principles">
        <div><b>Tokens only</b><p>Every colour, size, radius, duration and font comes from <code>tokens.json</code>. A value that's missing is a request in <code>shared/TOKEN-REQUESTS.md</code>, never a new hex.</p></div>
        <div><b>Quiet until it matters</b><p>Everyday screens are neutral with one main action. Orchid is kept for the one primary action, the active nav tab, selected states, the celebration toast, share cards and the app icon. Scan is a white circle.</p></div>
        <div><b>Never colour alone</b><p>Selection, status and errors always pair colour with a shape, an icon or words, so they read for everyone.</p></div>
        <div><b>Celebrate the person</b><p>The Tag is the hero. Moments scale with what someone did, never block them and never guilt them.</p></div></div>` },
      { id: 'at-a-glance', title: 'At a glance', toc: 'At a glance', html: `<p>A few real components in both themes. The theme switch in the top bar changes every preview on the site.</p>` +
        b.split(() => `<div style="display:grid;gap:12px;width:100%;max-width:340px">
          ${ui.toast("It's live. Share it.", 's41-live', 'Share')}
          <div style="display:flex;gap:8px;flex-wrap:wrap">${ui.tag('butter', '🌻', '@tolu')}${ui.tag('teal', '🧪', '@ade')}${ui.tag('iris', '🎧', '@zainab')}</div>
          ${ui.card('MTH 101 past questions', '<span class="plix-num">2.1 MB · 18 pages</span>', { tag: ui.tag('butter', '🌻', '@tolu') })}
          <div style="display:flex;justify-content:flex-end">${ui.fab()}</div></div>`, { cls: 'stage--left' }) +
        b.note('Example data (MTH 101, @tolu, @ade) is illustrative. Real screens fill these from app data.') },
      { id: 'contents', title: "What's in it", toc: "What's in it", html: `<div class="index">
        <section><h3>Foundations</h3><ul>${['colour:Colour', 'typography:Typography', 'spacing:Spacing', 'radius:Radius', 'elevation:Elevation', 'iconography:Iconography', 'illustration:Illustration', 'motion:Motion', 'haptics:Haptics'].map((x) => { const [id, t] = x.split(':'); return `<li><a href="#/${id}">${t}</a></li>`; }).join('')}</ul></section>
        <section><h3>Components</h3><ul>${['button:Button', 'scan-button:Scan button', 'text-field:Text field', 'chip:Chip', 'card:Resource card', 'bottom-sheet:Bottom sheet', 'navigation-bar:Navigation bar', 'tag:Tag chip and avatar', 'rank-row:Rank row', 'snackbar:Snackbar', 'celebration-toast:Celebration toast', 'celebration-moment:Celebration moment', 'empty-state:Empty state', 'dialog:Dialog', 'status-badge:Status badge'].map((x) => { const [id, t] = x.split(':'); return `<li><a href="#/${id}">${t}</a></li>`; }).join('')}</ul></section>
        <section><h3>Patterns</h3><ul><li><a href="#/celebration-tiers">Celebration tiers</a></li><li><a href="#/earned-icons">Earned app icons</a></li><li><a href="#/empty-states">Empty states</a></li></ul>
          <h3 style="margin-top:18px">By the numbers</h3><ul class="plix-num"><li>${compCount} components in the token tier</li><li>${D.cssVars.length} CSS variables</li><li>${iconCount} icons</li><li>${pairs} contrast pairs, all passing</li></ul></section></div>` },
      { id: 'sources', title: 'Source of truth', toc: 'Sources', html: `<p>One file drives everything. Edit <code>tokens.json</code>, run the build, and the CSS variables, the Flutter theme, the contrast report and this site all update together.</p>` +
        b.table(['File', 'What it is'], [
          ['<code>tokens.json</code>', 'Every value, in three tiers: primitive → semantic → component'],
          ['<code>build.mjs</code>', 'Writes the CSS, the Flutter package and the contrast report. Fails if a pair drops under 4.5:1 (text) or 3:1 (UI)'],
          ['<code>css/tokens.css</code>, <code>css/components.css</code>', 'Web variables (<code>--plix-*</code>) and the reference components (<code>.px-*</code>)'],
          ['<code>flutter/</code>', 'Package <code>plix_design_system</code>: <code>plixTheme()</code>, <code>PlixTheme</code>, <code>PlixType</code>, motion, haptics and five Plix widgets'],
          ['<code>celebration.md</code>', 'The four celebration tiers and the Ship Six earned icons'],
          ['<code>lint.mjs</code>', 'Checks a file for raw colours, other fonts, unknown variables and banned copy'],
        ]) + b.note('Agents building Plix screens load the <code>plix-design-system</code> skill, which holds the same rules as this site.') },
    ],
  });

  const blocks = D.flutter.readmeBlocks;
  const yaml = (blocks.find((x) => x.lang === 'yaml') || {}).code || '';
  const dart = (blocks.find((x) => x.lang === 'dart') || {}).code || '';
  const L = R.semantic.color.light;
  page({
    id: 'how-to-use', group: 'Getting started', title: 'How to use', keywords: 'install flutter css web setup pubspec import lint build',
    lede: 'Add the package or the stylesheets, then build only with roles and components. Never type a value.',
    sections: () => [
      { id: 'flutter', title: 'Flutter', html: `<p>The app uses the generated package in <code>shared/design-system/flutter</code>. It needs Flutter 3.27 or later.</p>` +
        b.code([['pubspec.yaml', yaml], ['main.dart', dart]], 'From <code>flutter/README.md</code>') +
        `<p>Read colours from the theme, type from <code>PlixType</code>, and motion through <code>PlixMotion.of</code> so Remove animations is respected.</p>` +
        b.code([['Dart', `final cs = Theme.of(context).colorScheme;
final px = PlixTheme.of(context);

Text('2.1 MB · 18 pages',
    style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular));

final spec = PlixMotion.of(PlixMotion.stateChange,
    reduce: MediaQuery.disableAnimationsOf(context));

plixHaptic(PlixHaptics.pageAdded); // light, follows the system setting`]]) +
        b.note('<b>Not compiled yet.</b> There was no Flutter SDK on the machine that generated the package. The first Phase 07 spike runs <code>flutter analyze</code> (see <code>flutter/README.md</code>).') },
      { id: 'web', title: 'Web and CSS', html: `<p>The web pages (W01–W03) and brand assets load three stylesheets. Fonts are self-hosted (Inter for the app and web pages since v0.2.5, Plix Sans for brand assets through <code>tokens-brand.css</code>), so there's no font service call.</p>` +
        b.code([['HTML', `<link rel="stylesheet" href="…/design-system/css/fonts.css">
<link rel="stylesheet" href="…/design-system/css/tokens.css">
<link rel="stylesheet" href="…/design-system/css/components.css">

<body class="px-surface">        <!-- data-theme="dark" on any element forces dark -->
  <button class="px-btn px-btn--filled px-sl px-focusable">Publish</button>
</body>`], ['CSS', `.my-row {
  color: var(--plix-ink);            /* ${L.ink} in light */
  background: var(--plix-surface);   /* ${L.surface} */
  padding: var(--plix-space-5) var(--plix-inset-screen);
  border-radius: var(--plix-radius-card);
  transition: background var(--plix-motion-state-change-duration) var(--plix-motion-state-change-easing);
}`]]) +
        `<p>Add <code>px-sl</code> for the state layer (hover, focus, pressed) and <code>px-focusable</code> for the focus ring. <code>.is-hover</code>, <code>.is-focus</code>, <code>.is-pressed</code> and <code>.is-disabled</code> force a state for specimens only.</p>` },
      { id: 'rebuild', title: 'Change a token', toc: 'Change a token', html: `<ol>
        <li>Edit <code>tokens.json</code> only. Never edit <code>css/tokens.css</code>, <code>*.g.dart</code> or <code>docs-data.js</code> by hand.</li>
        <li>Bump <code>$meta.version</code> (semver: rename or removal is major, a new token is minor, a value tweak is patch) and add a changelog entry.</li>
        <li>Run the two builds.</li></ol>` +
        b.code([['Shell', `node 03_Brand_Identity/shared/design-system/build.mjs
node 03_Brand_Identity/shared/design-system/docs/build-docs.mjs`]]) },
      { id: 'lint', title: 'Lint before done', toc: 'Lint', html: `<p>Every screen, component or asset must pass the lint. Fix the file, never the check.</p>` +
        b.code([['Shell', `node 03_Brand_Identity/shared/design-system/lint.mjs <your files>
# plix lint: 3 file(s) clean`]]) +
        `<p>It flags raw colours, other fonts, unknown <code>--plix-*</code> variables, Dart colour literals and banned words from the voice guide (for example "unlock", "premium", "streak"). A value you need that doesn't exist goes in <code>shared/TOKEN-REQUESTS.md</code>.</p>` },
    ],
  });

  page({
    id: 'changelog', group: 'Getting started', title: 'Changelog', keywords: 'versions release history semver',
    lede: 'Rendered from <code>CHANGELOG.md</code>. Versions follow semver on <code>tokens.json</code>.',
    sections: () => {
      const src = D.md.changelog.replace(/^# .*\n/, '');
      const parts = src.split(/\n(?=## )/);
      const intro = parts[0].startsWith('## ') ? '' : parts.shift();
      const out = parts.map((p) => {
        const head = p.match(/^## (.*)/)[1];
        const ver = head.split('·')[0].trim();
        return { id: 'v' + ver.replace(/\./g, '-'), title: head, toc: ver, html: `<div class="md">${b.md(p.replace(/^## .*\n/, '')).html}</div>` };
      });
      if (intro.trim()) out[0].html = `<div class="md">${b.md(intro).html}</div>` + out[0].html;
      return out;
    },
  });
})();

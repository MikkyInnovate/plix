/* Components. Every page uses the same template:
   Preview · Variants · States · Anatomy · Usage · Do and don't · Tokens · Accessibility · Code.
   Previews use only css/components.css classes and css/tokens.css variables. */
(function () {
  const { D, T, R, esc, hz, nv, cu, ph, wireNav, art, ui, b, page, withAnat, reduceMotion, syncArt } = window.DOCS;
  const G = 'Components';
  const W = D.flutter.widgets;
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

  // play an element in with a motion token (used by snackbar, toast, sheet, moment demos)
  function enter(el, motion, from, to = 'none') {
    const m = R.semantic.motion[reduceMotion() ? 'reduced' : motion];
    el.style.transition = 'none'; el.style.opacity = '0'; el.style.transform = reduceMotion() ? to : from;
    void el.offsetWidth;
    el.style.transition = `opacity ${m.duration}ms ${reduceMotion() ? 'linear' : `cubic-bezier(${m.easing.join(',')})`}, transform ${m.duration}ms cubic-bezier(${m.easing.join(',')})`;
    el.style.opacity = '1'; el.style.transform = to;
  }

  // ===================== Button =====================
  comp({
    id: 'button', title: 'Button', keywords: 'button cta filled tonal outlined text danger action loading',
    lede: 'Buttons start actions. They are 48 dp tall pills, and each label is a verb of two words at most. One filled button per screen, and it is the only one that lifts.',
    meta: meta('<code>component.button</code>', '<code>.px-btn</code>', '<code>FilledButton</code>, <code>OutlinedButton</code>, <code>TextButton</code>'),
    preview: b.stage(row(ui.btn('filled', 'Publish') + ui.btn('tonal', 'Save') + ui.btn('outlined', 'Import PDF', { icon: 'FileImport' }) + ui.btn('text', 'Not now'))),
    variants: b.variants([
      { demo: ui.btn('filled', 'Publish'), name: 'Filled', desc: 'The one main action on a screen: Publish, Send, Save.' },
      { demo: ui.btn('tonal', 'Save'), name: 'Tonal', desc: 'A second action that still matters, next to a filled one.' },
      { demo: ui.btn('outlined', 'Import PDF', { icon: 'FileImport' }), name: 'Outlined', desc: 'Lower emphasis, like the alternative to Scan. Can lead with an icon.' },
      { demo: ui.btn('text', 'Not now'), name: 'Text', desc: 'Dismiss, skip and inline actions. Also used in sheets and dialogs.' },
      { demo: ui.btn('danger', 'Delete account'), name: 'Danger', desc: 'Destructive acts only. The label names what is lost.' },
    ]),
    states: `<h3>Filled</h3>` + b.states([...S.map((c, i) => [ui.btn('filled', 'Download', { cls: c }), SL[i]]), [ui.btn('filled', 'Download', { cls: 'is-disabled' }), 'Disabled'], [ui.btn('filled', 'Download', { loading: true }), 'Loading']]) +
      `<h3>Outlined</h3>` + b.states([...S.map((c, i) => [ui.btn('outlined', 'Import PDF', { cls: c }), SL[i]]), [ui.btn('outlined', 'Import PDF', { cls: 'is-disabled' }), 'Disabled'], [ui.btn('outlined', 'Import PDF', { loading: true }), 'Loading']]) +
      `<h3>Tonal, text and danger</h3>` + b.states([[ui.btn('tonal', 'Save'), 'Tonal rest'], [ui.btn('tonal', 'Save', { cls: 'is-pressed' }), 'Tonal pressed'], [ui.btn('text', 'Not now', { cls: 'is-focus' }), 'Text focus'], [ui.btn('text', 'Not now', { cls: 'is-disabled' }), 'Text disabled'], [ui.btn('danger', 'Delete account', { cls: 'is-hover' }), 'Danger hover'], [ui.btn('danger', 'Delete account', { cls: 'is-disabled' }), 'Danger disabled']]) +
      b.note('Hover, focus and pressed are a state layer in the label colour at 8%, 10% and 10%. The filled button also lifts 1 dp on hover, and on press it drops 1 dp and squishes to 104% × 92% in 100 ms while the lift shadow shrinks, then springs back over 600 ms. Hover, tab to and press the buttons in the preview to see the real states.'),
    anatomy: b.anatomy(withAnat(ui.btn('filled', 'Download', { icon: 'Download04', anat: 1, labelAnat: 3 }), 2), [
      ['Container', '48 tall pill (<code>radius.button</code>), filled with <code>primary</code>, a 1.5 dp <code>rim</code> with <code>rim-highlight</code> catches, and the <code>lift</code> shadow. Tonal, outlined, text and danger are the same pill, flat.'], ['Icon', 'Optional, 20 dp, leads the label.'], ['Label', '<code>labelLarge</code>. A verb, two words at most.']]),
    usage: b.usage(['To finish the task on screen: Publish, Send, Save (filled).', 'For a second action that matters (tonal) or a lower-emphasis one (outlined).', 'To dismiss or skip (text): "Not now", "Skip".', 'For a destructive act, with the loss named: "Delete account" (danger).'],
      ['To move between screens. Use a list row or the nav bar.', 'To scan. That is the Scan button, the only Orchid 500 control.', 'For more than one main action. Only one filled button per screen.', 'With the lift on tonal, outlined, text or danger. Only the filled button and Scan float.']),
    dodont: b.dodont([
      [[row(ui.btn('filled', 'Publish') + ui.btn('text', 'Not now')), 'One filled action, with a quieter way out.'], [row(ui.btn('filled', 'Publish') + ui.btn('filled', 'Save')), 'Two filled buttons compete for the same tap.']],
      [[ui.btn('filled', 'Send'), 'Start with a verb that says what happens.'], [ui.btn('filled', 'Submit'), 'Avoid "OK", "Yes" and "Submit". They hide the outcome.']],
      [[row(ui.btn('filled', 'Publish') + ui.btn('tonal', 'Save')), 'Lift the one main action. The tonal button stays flat.'], [row(ui.btn('filled', 'Publish') + `<button type="button" class="px-btn px-btn--tonal px-sl px-focusable" style="box-shadow:var(--plix-elevation-lift-rest)">Save</button>`), 'Two lifted buttons and neither leads.']],
      [[ui.btn('danger', 'Delete account'), 'Use danger for destructive acts and name the loss.'], [ui.btn('filled', 'Delete account'), "Don't dress a destructive act as the everyday main action."]],
    ]),
    tokens: b.tokens('button') + b.note('The lift shadow is <code>semantic.elevation.lift</code>: <code>--plix-elevation-lift-rest</code>, <code>-hover</code> and <code>-press</code>, with light and dark values. See Elevation.'),
    a11y: a11y(['48 dp tall with a 64 dp minimum width, so every button meets the 48 dp target.', 'Focus shows a 2 dp ring in <code>focus</code> with a 2 dp offset, on top of the 10% state layer.',
      'Disabled is 38% content on a 12% container. Say why nearby, for example "Publish" stays disabled until the rights tick is set.', 'Loading keeps the label so the width never jumps, and sets <code>aria-busy</code>.',
      'Icon-only buttons need a label for TalkBack and screen readers.', 'With Remove animations on, the hover lift and press squish are off. The shadow still changes so the press is felt.'], [['on-primary', 'primary'], ['on-primary-container', 'primary-container'], ['primary', 'surface'], ['on-error', 'error']]),
    code: b.code([['Flutter', `// The theme (plixTheme) styles every Material button as a pill. Never set colours inline.
// PlixLift adds the conic rim, lift shadow, top light and press squish. Filled buttons only.
PlixLift(child: FilledButton(onPressed: publish, child: const Text('Publish')));
FilledButton.tonal(onPressed: save, child: const Text('Save'));
OutlinedButton.icon(
  onPressed: importPdf,
  icon: Icon(PlixIcons.fileImport, size: PlixIcon.md, color: cs.primary),
  label: const Text('Import PDF'),
);
TextButton(onPressed: close, child: const Text('Not now'));

// Danger: map the roles (the theme has no danger style yet).
FilledButton(
  style: FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError),
  onPressed: deleteAccount,
  child: const Text('Delete account'),
);`], ['HTML', `<button class="px-btn px-btn--filled px-sl px-focusable">Publish</button>
<button class="px-btn px-btn--tonal px-sl px-focusable">Save</button>
<button class="px-btn px-btn--outlined px-sl px-focusable"><svg>…</svg>Import PDF</button>
<button class="px-btn px-btn--text px-sl px-focusable">Not now</button>
<button class="px-btn px-btn--danger px-sl px-focusable">Delete account</button>

<!-- loading: the spinner replaces the icon, the label stays -->
<button class="px-btn px-btn--filled px-sl px-focusable" aria-busy="true">
  <span class="px-spin" aria-hidden="true"></span>Download
</button>`]], 'Theme: <code>flutter/lib/src/generated/plix_theme.g.dart</code> · CSS: <code>css/components.css</code>'),
  });

  // ===================== Phone demo shared by Scan button + Navigation bar (v0.2.2: the floating capsule) =====================
  const ME = { t: 'butter', e: '🌻', h: 'tolu' };
  const libCards = () => [['MTH 101 notes', '4.8 MB · 42 pages'], ['CHM 102 past questions', '2.1 MB · 18 pages'], ['PHY 101 lab manual', '1.2 MB · 9 pages'], ['GST 111 summary', '0.6 MB · 6 pages'], ['BIO 101 notes', '3.3 MB · 31 pages'], ['ECO 101 slides', '5.0 MB · 40 pages']]
    .map(([t, m]) => ui.card(t, `<span class="plix-num">${m}</span>`)).join('');
  const expCards = () => [['MTH 101 past questions', '2.1 MB · 18 pages', ['butter', '🌻', '@tolu']], ['CSC 201 lecture notes', '3.4 MB · 26 pages', ['teal', '🧪', '@ade']], ['ACC 101 summary', '0.9 MB · 8 pages', ['iris', '🎧', '@zainab']], ['LAW 101 cases', '2.7 MB · 22 pages', ['sky', '📘', '@chidi']], ['MTH 102 notes', '1.9 MB · 15 pages', ['coral', '🎨', '@amara']]]
    .map(([t, m, g]) => ui.card(t, `<span class="plix-num">${m}</span>`, { tag: ui.tag(...g) })).join('');
  const ldb = () => ui.rank(1, 'teal', '🧪', '@ade', 'CSC 201 notes · helped 64 students', 118, 'is-top3') + ui.rank(2, 'iris', '🎧', '@zainab', 'ACC 101 summary · helped 51 students', 96, 'is-top3') +
    ui.rank(3, 'sky', '📘', '@chidi', 'LAW 101 cases · helped 40 students', 74, 'is-top3') + ui.rank(4, 'coral', '🎨', '@amara', 'MTH 102 notes · helped 22 students', 41) + ui.rank(5, 'sand', '🌍', '@kemi', 'BIO 101 notes · helped 19 students', 35);
  const meScreen = (signed) => `<div style="display:grid;justify-items:center;gap:12px;padding:24px 0">${signed ? ui.avatar(ME.t, ME.e, 128, 'px-avatar--hero') : ''}<div class="plix-headline-small">${signed ? '@' + ME.h : 'You are exploring as a guest'}</div>${signed ? '' : ui.btn('filled', 'Continue with Google')}</div>`;
  const TITLES = { library: 'Library', explore: 'Explore', leaderboard: 'Top contributors', me: 'Me' };
  const phoneDemo = (id, o = {}) => `<div class="phone px-surface" id="${id}" style="${o.h ? `height:${o.h}px` : ''}">
      <div class="phone__body"><div class="phone__head"><div class="plix-headline-large" data-title>${TITLES[o.tab || 'library']}</div></div><div class="phone__list" data-list>${libCards()}</div></div>
      <div data-nav>${ui.navrow(o.tab || 'library', o.guest ? null : ME, { float: true, badge: 2 })}</div><div class="phone__gesture" aria-hidden="true"><i></i></div></div>`;
  function wirePhone(root, id, o = {}) {
    const ph = root.querySelector('#' + id); if (!ph) return;
    const body = ph.querySelector('.phone__body');
    let signed = !o.guest;
    const onSelect = (k) => {
      ph.querySelector('[data-title]').textContent = TITLES[k];
      ph.querySelector('[data-list]').innerHTML = k === 'library' ? libCards() : k === 'explore' ? expCards() : k === 'leaderboard' ? ldb() : meScreen(signed);
      body.scrollTop = 0;
    };
    wireNav(ph, onSelect);
    ph.setGuest = (g) => {
      signed = !g;
      const cur = (ph.querySelector('.px-nav__tab[aria-selected="true"]') || {}).dataset?.tab || 'library';
      ph.querySelector('[data-nav]').innerHTML = ui.navrow(cur, g ? null : ME, { float: true, badge: 2 });
      wireNav(ph, onSelect); onSelect(cur);
    };
  }
  const NC = R.component['nav-capsule'];
  const navW = (html, w = 360) => `<div style="width:100%;max-width:${w}px">${html}</div>`;
  const scanAnat = `<button type="button" class="px-fab" aria-label="Scan" data-anat="1">${withAnat(ph('scan'), 2)}</button>`;

  // ===================== Scan button =====================
  comp({
    id: 'scan-button', title: 'Scan button', keywords: 'fab floating action scan add pages circle glass liquid nav capsule hidden',
    lede: 'A 56 dp glass circle that starts a scan, floating 12 dp above the nav capsule\'s right end. It is the capsule\'s Liquid Glass material with an ink Phosphor glyph, and it lights from under your finger when pressed. It shows on Library and Explore and reads "Add pages" on a document.',
    badge: 'v0.2.6',
    meta: meta('<code>component.nav-capsule.scan</code>', '<code>.px-fab</code> (no label child)', '<code>PlixScanButton</code>'),
    notice: b.note('<b>Changed 2026-11-08 (Mikky, n009 S1):</b> Scan is glass and floats above the capsule\'s right end instead of sitting on its row. Since 2026-11-06 the labelled Orchid 500 pill that shrank on scroll is retired for the app; the glyph stays ink, so the Orchid on screen belongs to the active tab and the primary action. A <code>.px-fab</code> with a <code>&lt;span&gt;</code> label still draws the old pill, but only so the frozen brand outputs stay pixel-identical. Never use it in the app.'),
    preview: `<div class="split"><div class="stage stage--phone px-surface">${phoneDemo('scanphone', { h: 520 })}</div>` +
      b.split(() => `<div style="display:flex;gap:24px;justify-content:center;align-items:center">${ui.fab()}${ui.fab(false, true)}</div>`) + '</div>' +
      `<p class="cap">Switch tabs: Scan hides on Leaderboard and Me, and its place stays reserved, so the capsule never moves.</p>`,
    variants: b.variants([
      { demo: ui.fab(), name: 'Scan', desc: 'Library and Explore. Phosphor <code>scan</code> (Regular) in <code>nav-icon</code>. TalkBack name: "Scan".' },
      { demo: ui.fab(false, true), name: 'Add pages', desc: 'On a document (S12). Phosphor <code>file-plus</code>; TalkBack "Add pages". Opens Scan or Import.' },
      { demo: `<div style="display:flex;gap:8px;align-items:center"><span class="mute">(hidden)</span>${ui.fab(true)}</div>`, name: 'Hidden', desc: 'Leaderboard and Me, and while a snackbar shows. Fades and scales to 0.9, untappable and hidden from TalkBack. Its place is kept.' },
    ]),
    states: b.split(() => b.states([[ui.fab(), 'Rest'], [ui.fab(false, false, 'is-pressed'), 'Pressed (0.96)'], [ui.fab(false, false, 'is-focus'), 'Focus']])) +
      b.note('No ripple or state layer: the press is a 0.96 squeeze in 100 ms, the same as the nav tabs, and a soft glow from under the finger (<code>--px-press-x</code> / <code>--px-press-y</code>). It has no disabled state. If scanning isn\'t available, the sheet says so and offers Import.'),
    anatomy: b.anatomy(scanAnat, [['Container', `${NC.scan.size} dp glass circle: the capsule's material (<code>--plix-nav-glass-*</code>: tint over blur, the 1 dp rim, edge light and shade, a hairline, the soft shadow). Opaque <code>nav-surface</code> under Reduce Transparency and Increase Contrast.`], ['Icon', `Phosphor <code>scan</code> Regular, ${NC['icon-size']} dp, <code>nav-icon</code> (ink; dark white). S12: <code>file-plus</code>.`]], { w: 120 }),
    usage: b.usage([`On Library and Explore, ${NC.scan.lift} dp above the nav capsule, its right edge on the capsule's (16 dp from the screen edge).`, 'On a document (S12), as "Add pages".', `Lists under it end with <code>--plix-nav-capsule-list-bottom-pad-scan</code> (${NC['list-bottom-pad-scan']} dp), so the last row ends 24 dp above Scan.`],
      ['On Leaderboard or Me (hidden).', 'As a general "create" button for anything else.', 'In Orchid, with a label, or with the Lift. Those belong to the retired pill.']),
    dodont: b.dodont([
      [[navW(`<div class="px-navrow" style="padding:0">${ui.navbar('library', ME, { badge: 2 })}${ui.fab()}</div>`, 328), 'A glass circle with an ink glyph, floating above the capsule\'s right end.'],
        [`<div style="display:flex;justify-content:center"><span class="px-fab">${nv('scan-filled')}<span>Scan</span></span></div>`, 'The retired labelled Orchid pill. It made Scan compete with the active tab.']],
      [[ui.fab(false, true), 'Say "Add pages" (in TalkBack) on a document.'], [`<button type="button" class="px-fab" aria-label="Scan" style="background:var(--plix-brand);color:var(--plix-on-brand)">${ph('scan')}</button>`, 'An Orchid circle. The nav keeps Orchid on the active tab only.']],
    ]),
    tokens: b.tokens('nav-capsule', { only: ['scan', 'glass', 'shadow', 'icon-size', 'press-scale', 'press-duration'] }),
    a11y: a11y(['A 56 × 56 target, above the 48 dp minimum.', 'Icon-only, so the name lives in <code>aria-label</code> / Semantics: "Scan" or "Add pages". A long-press shows the same name in a tooltip.',
      'When hidden it\'s <code>aria-hidden</code>, out of the tab order and untappable.', 'Under Remove animations it appears and disappears instantly.', 'The ink glyph holds 9.77:1 on the glass at its worst (light tint over black) and 17.4:1 on the opaque fallback.'], [['nav-icon', 'nav-surface'], ['focus', 'surface']]),
    code: b.code([['Flutter', `${W.PlixScanButton ? W.PlixScanButton.ctor : ''}

// above the capsule's right end (see Navigation bar): its place is always reserved
PlixNavDock(
  bar: navBar,
  scan: PlixScanButton(onPressed: _scan, visible: tab == PlixNavTab.library || tab == PlixNavTab.explore),
);
// on a document (S12)
PlixScanButton(addPages: true, onPressed: _addPages);`], ['HTML', `<button class="px-fab" type="button" aria-label="Scan"><svg>…Phosphor scan…</svg></button>
<button class="px-fab" type="button" aria-label="Add pages"><svg>…Phosphor file-plus…</svg></button>
<button class="px-fab is-gone" type="button" aria-label="Scan" aria-hidden="true" tabindex="-1">…</button>  <!-- Leaderboard, Me -->
<!-- never a <span> label inside: that is the retired pill, kept only for frozen brand outputs -->`]], W.PlixScanButton ? `Widget: <code>${W.PlixScanButton.file}</code>` : ''),
    after: (root) => wirePhone(root, 'scanphone'),
  });

  // ===================== Text field =====================
  comp({
    id: 'text-field', title: 'Text field', keywords: 'input text field form handle search error helper',
    lede: 'For short typed input: a handle, a course code, a title or a search. 56 dp tall with a visible label above, and errors that say what to do.',
    meta: meta('<code>component.input</code>', '<code>.px-field</code>', '<code>TextField</code> (theme <code>InputDecoration</code>)'),
    preview: b.stage(col(ui.field('Handle', { prefix: '@', value: 'tolu', cls: 'is-success', helper: '@tolu is yours.', helperIcon: 'Tick02' }) + ui.field('Course code', { ph: 'e.g. MTH 101' }))),
    variants: b.variants([
      { demo: ui.field('Course code', { ph: 'e.g. MTH 101', w: 220 }), name: 'Text', desc: 'Plain typed input with a label above.' },
      { demo: ui.field('Handle', { prefix: '@', value: 'tolu', w: 220 }), name: 'Handle', desc: 'A fixed "@" prefix. People type only the handle.' },
      { demo: ui.field('Search', { icon: 'Search01', ph: 'Search for a handle', w: 220 }), name: 'Search', desc: 'A leading search icon and a placeholder that says what you can find.' },
    ]),
    states: b.states([
      [ui.field('Course code', { ph: 'e.g. MTH 101', w: 260 }), 'Rest'], [ui.field('Course code', { value: 'MTH 101', cls: 'is-focus', w: 260 }), 'Focus'],
      [ui.field('Course code', { value: 'MTH 101', w: 260 }), 'Filled'], [ui.field('Course code', { ph: 'e.g. MTH 101', cls: 'is-error', helper: 'Add a course code so people can find this.', helperIcon: 'AlertCircle', w: 260 }), 'Error'],
      [ui.field('Handle', { prefix: '@', value: 'tolu', cls: 'is-success', helper: '@tolu is yours.', helperIcon: 'Tick02', w: 260 }), 'Success'],
      [ui.field('Handle', { prefix: '@', value: 'tolu', cls: 'is-error', helper: '@tolu is taken. Try @tolu_b or @tolu2.', helperIcon: 'AlertCircle', w: 260 }), 'Taken'],
      [ui.field('Search', { icon: 'Search01', ph: 'Connect to the internet to search Explore.', cls: 'is-disabled', w: 260 }), 'Disabled (offline)'],
    ], { wide: true, stretch: true }),
    anatomy: b.anatomy(ui.field('Handle', { prefix: '@', value: 'tolu', cls: 'is-success', helper: '@tolu is yours.', helperIcon: 'Tick02', anat: true }), [
      ['Label', 'Always visible above the field.'], ['Container', '56 tall, radius 12, 1 dp <code>field-border</code> (2 dp primary on focus).'], ['Prefix', 'Optional fixed text, like "@".'], ['Input', '<code>bodyLarge</code> in <code>ink</code>.'], ['Helper', 'Icon + words. Turns <code>error</code> or <code>success</code>.']], { w: 320 }),
    usage: b.usage(['Short typed answers: a handle, a course code, a document title.', 'Search, with a leading icon.', 'At most four fields in one sheet.'],
      ['Picking from a fixed list. Use chips or a radio list.', 'Long notes. The only long text is the 140-character send note.', 'As the only label. The placeholder disappears as you type.']),
    dodont: b.dodont([
      [[col(ui.field('Course code', { cls: 'is-error', helper: 'Add a course code so people can find this.', helperIcon: 'AlertCircle', ph: 'e.g. MTH 101' }), 260), 'Say what to do and why.'],
        [col(ui.field('Course code', { cls: 'is-error', helper: 'Invalid input.', ph: 'e.g. MTH 101' }), 260), 'Vague, and colour alone carries the error.']],
      [[col(ui.field('Handle', { prefix: '@', value: 'tolu' }), 260), 'Keep "@" as a fixed prefix.'], [col(ui.field('Handle', { value: '', ph: '@yourhandle' }), 260), "Don't make people type the @ or rely on placeholder text."]],
    ]),
    tokens: b.tokens('input'),
    a11y: a11y(['The label is a real <code>&lt;label&gt;</code> (Flutter <code>labelText</code>) tied to the input.', 'The boundary is <code>field-border</code>, which passes 3:1 against both surfaces (WCAG 1.4.11).',
      'Errors pair colour with an icon and words, and set <code>aria-invalid</code>.', '56 dp tall, well above the 48 dp target.', 'Rows grow at 1.3× text; the helper wraps instead of truncating.'],
      [['ink', 'surface'], ['ink-muted', 'surface'], ['field-border', 'surface'], ['field-border', 'surface-container-low'], ['error', 'surface'], ['success', 'surface']]),
    code: b.code([['Flutter', `// InputDecoration comes from plixTheme. Only words go here.
TextField(
  decoration: const InputDecoration(
    labelText: 'Handle',
    prefixText: '@',
    helperText: '@tolu is yours.',
  ),
);
TextField(
  decoration: InputDecoration(
    labelText: 'Course code',
    hintText: 'e.g. MTH 101',
    errorText: missing ? 'Add a course code so people can find this.' : null,
  ),
);`], ['HTML', `<label class="px-field is-error">
  <span class="px-field__label">Course code</span>
  <span class="px-field__box"><input placeholder="e.g. MTH 101" aria-invalid="true"></span>
  <span class="px-field__helper"><svg>…AlertCircle…</svg>Add a course code so people can find this.</span>
</label>`]]),
  });

  // ===================== Chip =====================
  comp({
    id: 'chip', title: 'Chip', keywords: 'chip filter dropdown input selected tag pill',
    lede: 'Compact choices. Filter chips pick one or more options, dropdown chips show their value once set, and input chips hold what you added. Selected is always fill, border and tick.',
    meta: meta('<code>component.chip</code>', '<code>.px-chip</code>', '<code>FilterChip</code>, <code>InputChip</code>'),
    preview: b.stage(`<div class="px-chips" style="justify-content:center">${ui.chip('Past questions', { selected: true }) + ui.chip('Lecture notes', { selected: true }) + ui.chip('Textbooks') + ui.chip('Study materials')}</div>`),
    variants: b.variants([
      { demo: ui.chip('Past questions', { selected: true }) + ui.chip('Textbooks'), name: 'Filter', desc: 'Single or multi select. S03 "What are you looking for?"' },
      { demo: ui.chip('Type', { trailing: 'ArrowDown01' }) + ui.chip('Past questions', { selected: true, noTick: true, trailing: 'Cancel01' }), name: 'Dropdown', desc: 'Opens a sheet. Once set it shows the value and a clear icon.' },
      { demo: ui.chip('@tolu', { input: true, trailing: 'Cancel01' }), name: 'Input', desc: 'Something you added, like a handle in "Send to a handle". Up to 10.' },
    ]),
    states: b.states([...S.map((c, i) => [ui.chip('Textbooks', { cls: c }), SL[i]]), [ui.chip('Past questions', { selected: true }), 'Selected'], [ui.chip('Past questions', { selected: true, cls: 'is-focus' }), 'Selected, focus'], [ui.chip('Textbooks', { cls: 'is-disabled' }), 'Disabled']]),
    anatomy: b.anatomy(ui.chip('Past questions', { selected: true, anat: true }), [['Container', '32 tall in a 48 dp target, radius 10.'], ['Tick', 'Shown when selected, 18 dp.'], ['Label', '<code>labelMedium</code>, sentence case.']]),
    usage: b.usage(['Filtering Explore by type, course or year.', 'Onboarding picks (S02, S03), several at once.', 'Collected handles in Send.'], ['A single on/off setting. Use a switch.', 'Main actions. Use a button.', 'Choices that need a sentence to explain.']),
    dodont: b.dodont([
      [[row(ui.chip('Past questions', { selected: true }) + ui.chip('Textbooks')), 'Selected: white, an Orchid outline and the tick together.'], [row(ui.chip('Past questions', { selected: true, noTick: true }) + ui.chip('Textbooks')), 'Without the tick, selection leans on colour alone.']],
      [[ui.chip('Past questions', { selected: true, noTick: true, trailing: 'Cancel01' }), 'A set dropdown shows its value.'], [ui.chip('Type', { selected: true, noTick: true, trailing: 'ArrowDown01' }), 'A set dropdown that still says "Type" hides the choice.']],
    ]),
    tokens: b.tokens('chip') + b.note('<b>Selected state (2026-11-08, Mikky).</b> A selected chip, row, segment or tile stays white (<code>surface</code>) with ink text. A 1.5 dp (chips, segments) or 2 dp (rows, tiles) <code>selected-border</code> outline and an Orchid check carry the choice: Orchid 500 in light (4.64:1 on white), Orchid 400 in dark. The outline is an inset box-shadow, so nothing shifts on toggle. Press stays a neutral tint. The filled button, the active nav tab and badges keep their Orchid.'),
    a11y: a11y(['Filter chips are toggle buttons (<code>aria-pressed</code>), announced "selected" or "not selected".', '32 dp tall, with an invisible 48 × 48 minimum hit area centred on it (v0.2.3, <code>component.hit-area</code>). The web draws it with <code>::after</code>, so the layout doesn\'t change. Flutter gets it from <code>materialTapTargetSize: padded</code>, which reserves the 48 dp. Keep 8 dp between chips. Any other control drawn under 48 dp takes the <code>.px-hit</code> class (Flutter: <code>PlixHitArea</code>).', 'Selection never relies on colour: the tick and the 1.5 dp outline carry it too.'],
      [['ink', 'surface'], ['selected-border', 'surface'], ['ink', 'surface-container']]),
    code: b.code([['Flutter', `FilterChip(
  label: const Text('Past questions'),
  selected: picked.contains('past'),
  onSelected: (v) => toggle('past', v),
);
InputChip(label: const Text('@tolu'), onDeleted: () => remove('@tolu'));`], ['HTML', `<div class="px-chips">
  <button class="px-chip px-sl px-focusable is-selected" aria-pressed="true"><svg>…Tick02…</svg>Past questions</button>
  <button class="px-chip px-sl px-focusable" aria-pressed="false">Textbooks</button>
</div>`]]),
  });

  // ===================== Card =====================
  const cardTag = ui.tag('butter', '🌻', '@tolu');
  comp({
    id: 'card', title: 'Resource card', keywords: 'card resource document thumbnail list selected removed loading',
    lede: 'A resource or document in a list. It leads with the real first page and always says the size and page count, so people know what they will get before they tap.',
    meta: meta('<code>component.card</code>', '<code>.px-card</code>', '<code>Card</code> (theme)'),
    preview: b.stage(col(ui.card('MTH 101 past questions', '<span class="plix-num">2.1 MB · 18 pages</span>', { tag: cardTag, button: true }) + ui.card('CHM 102 notes', '<span class="plix-num">4.8 MB · 42 pages</span>', { button: true }))),
    variants: b.variants([
      { demo: col(ui.card('MTH 101 notes', '<span class="plix-num">4.8 MB · 42 pages</span>'), 260), name: 'Own document', desc: 'Library. Title, size and pages.' },
      { demo: col(ui.card('MTH 101 past questions', '<span class="plix-num">2.1 MB · 18 pages</span>', { tag: cardTag }), 260), name: 'Shared resource', desc: 'Explore and Saved. Adds the Tag of whoever shared it.' },
      { demo: col(ui.card('MTH 101 past questions', 'No longer available', { cls: 'is-removed' }), 260), name: 'Removed', desc: 'A saved item that was taken down. Muted, with the reason.' },
    ]),
    states: b.states([...S.map((c, i) => [col(ui.card('MTH 101 past questions', '<span class="plix-num">2.1 MB · 18 pages</span>', { button: true, cls: c }), 280), SL[i]]),
      [col(ui.card('MTH 101 past questions', '<span class="plix-num">2.1 MB · 18 pages</span>', { cls: 'is-selected' }), 280), 'Selected'], [col(ui.card('', '', { cls: 'is-loading' }), 280), 'Loading'],
      [col(ui.card('MTH 101 past questions', 'No longer available', { cls: 'is-removed' }), 280), 'Removed']], { wide: true }),
    anatomy: b.anatomy(ui.card('MTH 101 past questions', '<span class="plix-num">2.1 MB · 18 pages</span>', { tag: cardTag, anat: true }), [['Container', 'Radius 12, 1 dp <code>line</code>, no shadow.'], ['Thumbnail', 'The real first page, A-series ratio 1.414, radius 6. Paper in both themes.'], ['Title', '<code>titleMedium</code>. Never truncated to one line at 1.3× text.'], ['Meta', '<code>bodySmall</code>, tabular figures: size · pages.'], ['Shared by', 'The Tag of whoever shared it. Shared resources only.']], { w: 340 }),
    usage: b.usage(['Lists and grids of documents and resources.', 'Multi-select (Send, Move), with the tick badge.'], ['Settings or plain rows. Use a list row.', 'Without size and pages. People on data plans need them.']),
    dodont: b.dodont([
      [[col(ui.card('MTH 101 past questions', '<span class="plix-num">2.1 MB · 18 pages</span>'), 260), 'Show size and pages every time.'], [col(ui.card('MTH 101 past questions', 'Tap to open'), 260), 'Hiding the size makes people guess what a tap costs.']],
      [[col(ui.card('MTH 101 past questions', '<span class="plix-num">2.1 MB · 18 pages</span>', { cls: 'is-selected' }), 260), 'Selected: tick and Orchid outline, the card stays white.'], [col(`<div class="px-card" style="background:var(--plix-primary-container)"><div class="px-card__thumb"><i></i><i></i><i></i></div><div class="px-card__body"><p class="px-card__title">MTH 101 past questions</p><p class="px-card__meta plix-num">2.1 MB · 18 pages</p></div></div>`, 260), 'A tint alone is easy to miss.']],
    ]),
    tokens: b.tokens('card') + b.note('The 72 dp thumbnail column comes from <code>css/components.css</code> and has no token yet. Logged in <code>shared/TOKEN-REQUESTS.md</code>.'),
    a11y: a11y(['The whole card is one target, named by its title, then size and pages.', 'The thumbnail is decorative; the title carries the meaning.', 'Selected adds the tick badge and a 2 dp <code>selected-border</code> outline; the card stays white.'],
      [['ink', 'surface'], ['ink-muted', 'surface'], ['selected-border', 'surface']]),
    code: b.code([['Flutter', `Card( // shape, border and colour come from plixTheme
  child: InkWell(
    onTap: open,
    child: Padding(
      padding: const EdgeInsets.all(PlixSpace.s5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(borderRadius: BorderRadius.circular(PlixRadius.thumbnail), child: firstPage),
        const SizedBox(width: PlixSpace.gapMd),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('MTH 101 past questions', style: PlixType.titleMedium),
          Text('2.1 MB · 18 pages', style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontFeatures: PlixType.tabular)),
          PlixTagChip(emoji: '🌻', handle: '@tolu', color: PlixTagColors.butter),
        ])),
      ]),
    ),
  ),
);`], ['HTML', `<div class="px-card px-sl px-focusable" role="button" tabindex="0">
  <div class="px-card__thumb">…first page…</div>
  <div class="px-card__body">
    <p class="px-card__title">MTH 101 past questions</p>
    <p class="px-card__meta">2.1 MB · 18 pages</p>
    <span class="px-tag" data-tag="butter"><span class="px-tag__emoji" aria-hidden="true">🌻</span>@tolu</span>
  </div>
  <span class="px-card__tick">…</span>
</div>`]]),
  });

  // ===================== Bottom sheet =====================
  const signInSheet = (o = {}) => `<div class="px-sheet" role="dialog" aria-label="Sign in to publish"${o.anat ? ' data-anat="1" data-ax="0.94"' : ''}>
      <div class="px-sheet__handle"${o.anat ? ' data-anat="2"' : ''}></div>
      <p class="px-sheet__title"${o.anat ? ' data-anat="3"' : ''}>Sign in to publish</p>
      <p class="px-sheet__text"${o.anat ? ' data-anat="4"' : ''}>Your notes go live under your Tag.</p>
      ${o.error ? `<p class="px-field__helper" style="color:var(--plix-error);margin:0 0 var(--plix-space-5)">${hz('AlertCircle')}<span>Sign-in didn't finish. Try again.</span></p>` : ''}
      <div style="display:grid;gap:var(--plix-space-4)">${ui.btn('filled', 'Continue with Google', { block: true, loading: !!o.loading, anat: o.anat ? 5 : 0 })}${ui.btn('text', 'Not now', { block: true })}</div>
      <p class="px-sheet__small">You never need an account to explore or download.</p></div>`;
  const sheetPhone = (inner, id = '') => `<div class="phone px-surface" ${id ? `id="${id}"` : ''} style="height:560px"><div class="phone__body"><div class="phone__head"><div class="plix-headline-large">Explore</div></div><div class="phone__list">${expCards()}</div></div>
      <div class="phone__overlay"><div class="px-scrim" data-scrim style="position:absolute;inset:0"></div><div data-sheet style="position:relative">${inner}</div></div></div>`;
  comp({
    id: 'bottom-sheet', title: 'Bottom sheet', keywords: 'sheet modal bottom sign in action drawer scrim',
    lede: 'Every short task opens in a sheet: sign in, send, report, pick. It has a handle, a title that names the action, and four fields at most.',
    meta: meta('<code>component.sheet</code>', '<code>.px-sheet</code> + <code>.px-scrim</code>', '<code>showModalBottomSheet</code> (theme)'),
    preview: `<div class="stage stage--phone px-surface">${sheetPhone(signInSheet(), 'sheetphone')}</div><div class="toolbar"><button type="button" class="dbtn" id="sheet-play">Replay sheet-enter</button><span>${R.semantic.motion['sheet-enter'].duration} ms in, ${R.semantic.motion['sheet-exit'].duration} ms out</span></div>`,
    variants: b.variants([
      { demo: col(signInSheet(), 300), name: 'Sign in', desc: 'The reason line changes with what triggered it (publish, back up, report, send).' },
      { demo: col(`<div class="px-sheet"><div class="px-sheet__handle"></div><p class="px-sheet__title">Send to a handle</p><div style="display:grid;gap:var(--plix-space-5)">${ui.field('Handle', { icon: 'Search01', ph: 'Search for a handle', w: 400 })}<div class="px-chips">${ui.chip('@tolu', { input: true, trailing: 'Cancel01' })}</div>${ui.btn('filled', 'Send', { block: true })}</div></div>`, 300), name: 'Task', desc: 'A short form. The main action sits at the bottom, full width.' },
      { demo: col(`<div class="px-sheet"><div class="px-sheet__handle"></div><p class="px-sheet__title">Get told when someone sends you a file or your notes help people</p><div style="display:grid;gap:var(--plix-space-4);margin-top:var(--plix-space-6)">${ui.btn('filled', 'Allow', { block: true })}${ui.btn('text', 'Not now', { block: true })}</div><p class="px-sheet__small">Nothing else. No reminders.</p></div>`, 300), name: 'Ask', desc: 'A pre-permission ask, shown once after Tag creation.' },
    ]),
    states: b.states([[col(signInSheet(), 300), 'Rest'], [col(signInSheet({ loading: true }), 300), 'Loading'], [col(signInSheet({ error: true }), 300), 'Error']], { wide: true }),
    anatomy: b.anatomy(signInSheet({ anat: true }), [['Container', 'Top corners 22 (the sticker backing), <code>surface-container-low</code>, padding 24.'], ['Handle', '32 × 4, <code>line-strong</code>. Drag or tap the scrim to close.'], ['Title', '<code>headlineSmall</code>. Names the action.'], ['Reason', '<code>ink-muted</code>. Why this is asked, in one line.'], ['Main action', 'One filled button, full width.']], { w: 340 }),
    usage: b.usage(['Short tasks that keep the screen behind them: sign in, send, report, pick a type.', 'Pre-permission asks, with "Not now" always there.'], ['Long flows or more than four fields. Use a screen.', 'A destructive confirmation on its own. Use a dialog.', 'Showing information with no action.']),
    dodont: b.dodont([
      [[col('<div class="px-sheet"><div class="px-sheet__handle"></div><p class="px-sheet__title">Report this resource</p><p class="px-sheet__text">Wrong or misleading · Copyright, or it\'s being sold · Unsafe or offensive</p></div>', 300), 'Title the sheet with the action.'],
        [col('<div class="px-sheet"><div class="px-sheet__handle"></div><p class="px-sheet__title">Options</p><p class="px-sheet__text">Wrong or misleading · Copyright, or it\'s being sold · Unsafe or offensive</p></div>', 300), '"Options" tells people nothing about what happens next.']],
    ]),
    tokens: b.tokens('sheet'),
    a11y: a11y(['Opens as a modal: focus moves to the title, Back and the scrim close it, and focus returns to what opened it.', 'The handle is decorative; Back and the scrim are the accessible ways to close.',
      'Sheets use tone plus a 32% scrim, no shadow.', 'Text in sheets uses the <code>surface-container-low</code> pairs below.'], [['ink', 'surface-container-low'], ['ink-muted', 'surface-container-low'], ['primary', 'surface-container-low'], ['field-border', 'surface-container-low'], ['error', 'surface-container-low']]),
    code: b.code([['Flutter', `showModalBottomSheet(
  context: context,
  builder: (context) => Padding(
    padding: const EdgeInsets.fromLTRB(PlixSpace.insetSheet, 0, PlixSpace.insetSheet, PlixSpace.insetSheet),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Sign in to publish', style: PlixType.headlineSmall),
      const SizedBox(height: PlixSpace.gapXs),
      Text('Your notes go live under your Tag.', style: PlixType.bodyMedium.copyWith(color: px.inkMuted)),
      const SizedBox(height: PlixSpace.gapLg),
      FilledButton(onPressed: signIn, child: const Text('Continue with Google')),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Not now')),
    ]),
  ),
); // handle, colour, radius and scrim come from bottomSheetTheme`], ['HTML', `<div class="px-scrim"></div>
<div class="px-sheet" role="dialog" aria-labelledby="t">
  <div class="px-sheet__handle"></div>
  <p class="px-sheet__title" id="t">Sign in to publish</p>
  <p class="px-sheet__text">Your notes go live under your Tag.</p>
  <button class="px-btn px-btn--filled px-btn--block px-sl px-focusable">Continue with Google</button>
  <button class="px-btn px-btn--text px-btn--block px-sl px-focusable">Not now</button>
  <p class="px-sheet__small">You never need an account to explore or download.</p>
</div>`]]),
    after(root) {
      const ph = root.querySelector('#sheetphone'); if (!ph) return;
      root.querySelector('#sheet-play').addEventListener('click', () => {
        enter(ph.querySelector('[data-sheet]'), 'sheet-enter', 'translateY(100%)');
        enter(ph.querySelector('[data-scrim]'), 'sheet-enter', 'none');
      });
    },
  });

  // ===================== Navigation bar (v0.2.6 look: Liquid Glass capsule + labels + Orchid glass lens, Phosphor; v0.2.7 motion: L1 droplet stretch) =====================
  const NL = R.component['nav-lens'], NG = NC.glass;
  const greyLens = ui.navbar('library', ME).replace('<span class="px-nav__lens" aria-hidden="true">', '<span class="px-nav__lens" aria-hidden="true" style="background:var(--plix-surface-container);box-shadow:none">');
  comp({
    id: 'navigation-bar', title: 'Navigation bar', keywords: 'nav bar tabs bottom navigation capsule lens floating glass liquid labels me tag scan library explore leaderboard phosphor',
    badge: 'v0.2.7',
    lede: 'A floating glass capsule across the bottom with four tabs: Library, Explore, Leaderboard and Me, each a glyph with its label under it. The active tab sits on an Orchid glass lens that travels like a droplet when you switch; whatever it covers turns white. The glass Scan button floats just above the capsule\'s right end.',
    meta: meta('<code>component.nav-capsule</code> (+ <code>.glass</code>), <code>component.nav-lens</code>', '<code>.px-navrow</code> › <code>.px-nav</code> (with <code>.px-nav__lens</code>) + <code>.px-fab</code>', '<code>PlixNavBar</code>, <code>PlixNavDock</code>, <code>PlixNavGlass</code>'),
    notice: b.note('<b>Locked by Mikky, 2026-11-08 (n009 S1):</b> the iOS 26 Liquid Glass capsule, full width minus 16 dp gutters, labels under the glyphs, the Orchid 600 glass lens (the lens changes colour, not the icon), and the glass Scan button 12 dp above the capsule\'s right end. It replaces the 2026-11-06 E1 white capsule with the G1 lens, and reverses that nav\'s logged exceptions (opaque, no glass, icon-only, white Scan on the row). Recipe: <code>04_UI_Research/liquid-glass-spec.md</code>. Exploration: <code>06_Mobile_App/Prototypes/versions/n009-nav-ref/</code>.'),
    preview: `<div class="stage stage--phone px-surface"><iframe src="nav-motion.html${document.documentElement.dataset.theme === 'dark' ? '?theme=dark' : ''}" title="The live nav motion (L1 droplet stretch)" style="width:360px;max-width:100%;height:300px;border:0;border-radius:24px;display:block"></iframe></div>` +
      `<p class="mute" style="font-size:13px;margin:8px 0 24px">The real motion (v0.2.7), running the app's own <code>_shared/nav.js</code>. The phone below is the static specimen of the look.</p>` +
      `<div class="stage stage--phone px-surface">${phoneDemo('navphone')}</div>` +
      `<div class="toolbar"><button type="button" class="dbtn" id="nav-guest" aria-pressed="false">Show as a guest</button><span>Tap a tab to move the lens (the specimen slides; the live motion is above). Hold one for half a second to see its name. Arrow keys move between tabs. Scan hides on Leaderboard and Me.</span></div>` +
      b.split(() => navW(ui.navrow('library', ME, { badge: 2 }))),
    variants: b.variants([
      { demo: navW(ui.navrow('library', ME, { badge: 2 })), name: 'Signed in', desc: 'Me shows the person\'s own Tag as a round 24 dp avatar (emoji on the Tag colour, untilted in the nav). TalkBack: "Me, @tolu".' },
      { demo: navW(ui.navrow('library', null)), name: 'Guest', desc: 'Me shows Phosphor <code>user-circle</code>.' },
      { demo: navW(ui.navrow('explore', ME, { badge: 120 })), name: 'Badge, 99+', desc: `Library count: ${NC.badge.size} dp on the glyph, never the label (its left edge on the glyph's right edge, ${NC.badge['offset-top']} dp above its top), <code>nav-badge</code> ringed in <code>nav-surface</code>. On the lens it turns white with Orchid numerals. Caps at 99+.` },
      { demo: navW(ui.navrow('leaderboard', ME, { dot: true })), name: 'Leaderboard, Me dot', desc: 'Scan is hidden and its place is kept, so the capsule doesn\'t move. "Leaderboard" fits its lens at 360 dp. A status change on Me shows the 8 dp dot.' },
    ], { wide: true }),
    states: b.split(() => `<div style="display:grid;gap:28px;width:100%;max-width:328px;padding-top:28px">` +
      [['library', {}, 'Library selected'], ['me', {}, 'Me selected (white Tag ring)'], ['explore', { force: { explore: 'is-pressed' } }, 'Pressed (0.96)'], ['explore', { force: { explore: 'is-focus' } }, 'Focus ring (outside the lens)'], ['explore', { force: { leaderboard: 'is-tip' } }, 'Long-press: the name, no switch']]
        .map(([sel, o, l]) => `<div style="display:grid;gap:6px">${ui.navbar(sel, ME, { ...o, cls: 'px-nav--solo' })}<span class="mute" style="font-size:12px">${l}</span></div>`).join('') + '</div>') +
      b.note(`<b>Motion (v0.2.7, L1 droplet stretch, Mikky n010; replaces M1's 200 ms slide).</b> The lens is two edge springs: the edge on the side you tapped leads (<code>spring.nav-lens-lead</code>, response ${R.primitive.spring['nav-lens-lead'].response} s, damping ${R.primitive.spring['nav-lens-lead'].damping}), the other trails (<code>nav-lens-trail</code>, ${R.primitive.spring['nav-lens-trail'].response} / ${R.primitive.spring['nav-lens-trail'].damping}). It is drawn as a droplet: a full-radius head and a tail that thins to ${Math.round(NL.liquid['tail-min-ratio'] * 100)} % as it stretches, never past ${NL.liquid['stretch-max-ratio']} slots; its height follows its width (${Math.round((NL.liquid['height-min-ratio'] - 1) * 100)} % … +${Math.round((NL.liquid['height-max-ratio'] - 1) * 100)} %). The white glyphs and labels are a copy of the row clipped to the lens, so there is no colour cross-fade. Scan leaves by falling into the bar (<code>nav-scan-fall</code>, ${R.primitive.spring['nav-scan-fall'].response} / ${R.primitive.spring['nav-scan-fall'].damping}): it squashes on contact, sinks behind a mask at the capsule's edge, sends two rings through the glass and bobs the bar about ${NC.scan.liquid['bob-max']} dp. It comes back rising out of it (<code>nav-scan-rise</code>, ${R.primitive.spring['nav-scan-rise'].response} / ${R.primitive.spring['nav-scan-rise'].damping}) on an hourglass neck that pinches ${NC.scan.liquid['neck-pinch-duration']} ms after it surfaces, then wobbles round. The lens leads; Scan follows ${NC.scan.liquid['follow-out-duration']} ms behind going out and ${NC.scan.liquid['follow-back-duration']} ms coming back. Every tap mid-flight retargets from where things are, velocity included. A tab press squeezes to 0.96 in 100 ms; Scan also lights from under the finger. Under Remove animations the old and new lens and Scan cross-fade in 150 ms, nothing moves. No haptic on tab switches. Web: <code>06_Mobile_App/UI_Screens/_shared/nav.js</code>; Flutter: <code>PlixNavBar</code> (two <code>SpringSimulation</code>s into a <code>CustomPainter</code>).`),
    anatomy: b.anatomy(ui.navrow('library', ME, { anat: true, badge: 2 }), [
      ['Capsule (glass)', `${NC['width-at-360']} × ${NC.height} at 360 dp (screen − 16 − 16), radius full, ${NC.inset} dp inset. White ${Math.round(NG.light['tint-top'] * 100)} → ${Math.round(NG.light['tint-bottom'] * 100)} % over <code>blur(${NG.blur}px) saturate(${Math.round(NG['saturate-ratio'] * 100)}%) brightness(${NG.light.brightness})</code> (dark: grey-900 ${Math.round(NG.dark['tint-top'] * 100)} → ${Math.round(NG.dark['tint-bottom'] * 100)} %, brightness ${NG.dark.brightness}); a 1 dp rim brightest top-left, inner edge light and a bottom shade, a ${NG['hairline-width']} dp hairline, then the soft shadow.`],
      ['Lens', `One ${NC['slot-width-at-360']} × ${NC['slot-height']} slot, radius full (concentric, 34 − 6 = 28). <code>nav-lens</code> (Orchid 600) at ${Math.round(NL.light.alpha * 100)} %, a white sheen in its top ${Math.round(NL.light['sheen-stop'] * 100)} % only, a hairline rim and soft Orchid light under it. No blur: no glass on glass.`],
      ['Active glyph', 'Phosphor Fill, 24 dp, <code>nav-on-lens</code> (white, 5.07:1 on the lens at worst).'],
      ['Rest glyph', 'Phosphor Regular, 24 dp, <code>nav-icon</code> (ink; dark white).'],
      ['Badge', `${NC.badge.size} dp on the glyph, <code>nav-badge</code> (Orchid 600; dark Orchid 500), <code>on-brand</code> numerals, a ${NC.badge['ring-width']} dp ring in <code>nav-surface</code>. White with Orchid numerals on the lens.`],
      ['Me Tag', 'Signed in: a round 24 dp Tag. Active: a 2 dp white (<code>nav-on-lens</code>) ring with a 2 dp clear gap.'],
      ['Scan', `The 56 dp glass circle (see Scan button), ${NC.scan.lift} dp above the capsule, its right edge on the capsule's. Library, Explore and S12 only.`],
      ['Label', `12 / 16 medium, <code>nav-label</code> at rest (grey-700; dark grey-200: 4.5:1 or better over the glass at its worst), white on the lens. One line, fixed size; "Leaderboard" fits the ${NC['slot-width-at-360']} dp slot at 360.`],
    ], { w: 360 }),
    usage: b.usage(['The four top-level places, on every top-level screen, in this order.', `It floats ${NC['above-gesture']} dp above the ${NC['gesture-height']} dp gesture band. End lists with <code>--plix-nav-capsule-list-bottom-pad-scan</code> (${NC['list-bottom-pad-scan']} dp, 24 dp clear of Scan) where Scan shows, else <code>--plix-nav-capsule-list-bottom-pad</code> (${NC['list-bottom-pad']} dp), so nothing finishes under the bar or Scan.`, 'Hide it with the keyboard up, and inside full-screen flows.'],
      ['Inside a document, sheet or flow. Those use Back.', 'For more than four places, or for actions. Scan floats above it.', 'With an Orchid glyph on a neutral lens, a second accent, or glass on the lens itself.']),
    dodont: b.dodont([
      [[navW(ui.navrow('library', ME, { badge: 2 })), 'Glass across the bottom, a label under every glyph, the lens carries the Orchid.'], [navW(ui.navbarRetired('library', ME)), 'The docked bar was retired on 2026-11-06. It still renders only for frozen brand outputs.']],
      [[navW(ui.navbar('library', ME, { cls: 'px-nav--solo' }), 328), 'The lens changes colour; the glyph and label on it go white.'], [navW(greyLens.replace('class="px-nav"', 'class="px-nav px-nav--solo"'), 328), 'No neutral lens: white on grey loses the active tab.']],
    ]),
    tokens: b.tokens('nav-capsule', { only: ['height', 'inset', 'margin-x', 'above-gesture', 'gesture-height', 'slot-count', 'slot-height', 'width-at-360', 'slot-width-at-360', 'clear-height', 'list-bottom-pad', 'list-bottom-pad-scan', 'radius', 'icon-size', 'press', 'bg', 'icon', 'icon-active', 'label', 'motion', 'shadow', 'glass', 'tooltip', 'badge', 'me'] }) +
      b.tokens('nav-lens') + b.note('Per-theme paints are emitted by <code>build.mjs</code> as <code>--plix-nav-capsule-shadow</code>, <code>--plix-nav-glass-bg</code>, <code>-filter</code>, <code>-edge</code>, <code>-rim</code>, <code>-press</code> and <code>-fallback</code>, and <code>--plix-nav-lens-fill</code> / <code>-rim</code> (and <code>PlixNavPaint.light</code> / <code>.dark</code> in Flutter). Fallbacks: no backdrop-filter = the tint at 94 %; Reduce Transparency = <code>nav-surface</code>; Increase Contrast = <code>nav-surface</code> with a 1.5 dp ink ring, the solid <code>nav-lens-hc</code> lens and ink labels.'),
    a11y: a11y([
      'A tab list: <code>role="tablist"</code> named "Main"; each tab is <code>role="tab"</code> with <code>aria-selected</code> and a roving tabindex. Arrow keys move between tabs. In Flutter each tab is <code>Semantics</code> with <code>selected</code> and <code>inMutuallyExclusiveGroup</code>.',
      'Every tab carries its name: "Library, 2 new", "Explore", "Leaderboard", "Me, @tolu". The visible label, emoji and badge are decorative to TalkBack.',
      'The label is a fixed size, as on iOS. A 500 ms long-press shows the name larger in an <code>inverse-surface</code> tooltip, hides 1.5 s after release, and never switches the tab.',
      'Selection never relies on colour alone: the glyph changes from Regular to Fill and the lens moves behind it.',
      `Each slot is ${NC['slot-width-at-360']} × ${NC['slot-height']} at 360 dp. The focus ring is the 2 dp <code>focus</code> outline, 2 dp outside the lens, so it shows on the glass.`,
      'Contrast is checked at the worst case (the light tint over black, the dark tint over white, the lens over white): rest labels 5.47 / 4.66, rest glyphs 9.77 / 6.39, the white glyph and label on the lens 5.07.',
    ], [['nav-icon', 'nav-surface'], ['nav-label', 'nav-surface'], ['nav-on-lens', 'nav-lens'], ['on-brand', 'nav-badge'], ['nav-badge', 'nav-surface'], ['focus', 'surface']]),
    code: b.code([['Flutter', `${W.PlixNavBar ? W.PlixNavBar.ctor : ''}

// the page: content + the dock floating over it
Stack(children: [
  ListView(padding: const EdgeInsets.only(bottom: PlixC.navCapsuleListBottomPadScan), children: rows), // navCapsuleListBottomPad where Scan is hidden
  Positioned(left: 0, right: 0, bottom: 0, child: PlixNavDock(
    bar: PlixNavBar(
      selected: tab,
      onSelected: (t) => setState(() => tab = t),
      libraryBadge: 2,
      me: PlixNavMe(emoji: '🌻', color: PlixTagColors.butter, handle: '@tolu'), // null for a guest
    ),
    scan: PlixScanButton(onPressed: _scan, visible: tab == PlixNavTab.library || tab == PlixNavTab.explore),
  )),
]);`], ['HTML', `<div class="px-navrow px-navrow--float">
  <nav class="px-nav" role="tablist" aria-label="Main">
    <span class="px-nav__lens" aria-hidden="true"></span>   <!-- required: it makes .px-nav the capsule; follows aria-selected -->
    <button class="px-nav__tab" type="button" role="tab" aria-selected="true" tabindex="0" aria-label="Library, 2 new">
      <span class="px-nav__icon" aria-hidden="true">
        <span class="px-nav__glyph">…Phosphor book-open…</span>
        <span class="px-nav__glyph px-nav__glyph--on">…book-open-fill…</span>
        <span class="px-badge px-nav__badge">2</span>   <!-- on the glyph -->
      </span>
      <span class="px-nav__label" aria-hidden="true">Library</span>
      <span class="px-nav__tip" aria-hidden="true">Library</span>
    </button>
    <!-- explore (compass), leaderboard (ranking) -->
    <button class="px-nav__tab" type="button" role="tab" aria-selected="false" tabindex="-1" aria-label="Me, @tolu">
      <span class="px-nav__icon" aria-hidden="true"><span class="px-nav__me" data-tag="butter">🌻</span></span>
      <span class="px-nav__label" aria-hidden="true">Me</span>
      <span class="px-nav__tip" aria-hidden="true">Me</span>
    </button>
  </nav>
  <button class="px-fab" type="button" aria-label="Scan">…Phosphor scan…</button>   <!-- stacks 12 dp above the capsule's right end -->
</div>
<!-- behaviour: tap selects; 500 ms hold adds .is-tip (no switch); arrows move; Scan gets .is-gone on Leaderboard and Me.
     Reference: 06_Mobile_App/UI_Screens/_shared/nav.js -->`]], W.PlixNavBar ? `Widget: <code>${W.PlixNavBar.file}</code>` : ''),
    after(root) {
      wirePhone(root, 'navphone');
      wireNav(root);
      const btn = root.querySelector('#nav-guest'), ph = root.querySelector('#navphone');
      btn.addEventListener('click', () => { const g = btn.getAttribute('aria-pressed') !== 'true'; btn.setAttribute('aria-pressed', String(g)); ph.setGuest(g); });
    },
  });

  // ===================== Tag chip and avatar =====================
  const TAGS = [['butter', '🌻', '@tolu'], ['apricot', '🍊', '@femi'], ['coral', '🎨', '@amara'], ['aqua', '🐬', '@ngozi'], ['sky', '📘', '@chidi'], ['iris', '🎧', '@zainab'], ['sand', '🌍', '@kemi'], ['teal', '🧪', '@ade'], ['night', '🌙', '@musa'], ['cocoa', '☕', '@ifeoma']];
  comp({
    id: 'tag', title: 'Tag chip and avatar', keywords: 'tag avatar identity handle emoji person sticker profile',
    lede: 'A Tag is how people see you: a handle, an emoji and a colour, never a real name. The chip sits level in rows; the avatar is a sticker that leans −8° like the logo.',
    meta: meta('<code>component.tag-chip</code>, <code>component.tag-avatar</code>', '<code>.px-tag</code>, <code>.px-avatar</code>', '<code>PlixTagChip</code>, <code>PlixTagAvatar</code>'),
    preview: b.stage(`<div style="display:grid;gap:24px;justify-items:center">${row(TAGS.slice(0, 5).map((t) => ui.tagBtn(...t)).join(''), 8)}${row([22, 32, 40, 48, 64, 128].map((s) => ui.avatar('butter', '🌻', s, s >= 64 ? 'px-avatar--hero' : s >= 48 ? 'px-avatar--cut' : '')).join(''), 20)}</div>`),
    variants: b.variants([
      { demo: ui.tag('teal', '🧪', '@ade'), name: 'Tag chip', desc: 'Inline in rows and cards. 28 tall, level, emoji then handle.' },
      { demo: row(ui.avatar('iris', '🎧', 32) + ui.avatar('iris', '🎧', 40)), name: 'Avatar', desc: '22 to 40 dp, tilted −8°. No edge.' },
      { demo: ui.avatar('iris', '🎧', 48, 'px-avatar--cut'), name: 'Cut edge', desc: 'From 48 dp: a white die-cut edge, like the stickers.' },
      { demo: ui.avatar('iris', '🎧', 64, 'px-avatar--hero'), name: 'Hero', desc: 'From 64 dp: the flat sticker shadow too. Profile and celebrations.' },
    ]),
    states: b.states([[ui.tagBtn('butter', '🌻', '@tolu'), 'Rest'], [ui.tagBtn('butter', '🌻', '@tolu', 'is-pressed'), 'Pressed'], [ui.tagBtn('butter', '🌻', '@tolu', 'is-focus'), 'Focus'], [ui.tagBtn('night', '🌙', '@musa'), 'Dark Tag colour']]) +
      '<h3>All ten colours</h3>' + b.stage(row(TAGS.map((t) => ui.tag(...t)).join(''), 8)),
    anatomy: b.anatomy(`<span class="px-tag" data-tag="butter" data-anat="1" data-ax="0.04"><span class="px-tag__emoji" aria-hidden="true" data-anat="2">🌻</span><span data-anat="3">@tolu</span></span>`, [['Container', '28 tall, corner 0.32 × height, the Tag colour.'], ['Emoji', '16 dp, decorative.'], ['Handle', '<code>labelMedium</code> in the Tag\'s text colour.']]),
    usage: b.usage(['Wherever a person appears: who shared a resource, a sender, rank rows, the Me tab.', 'As the hero of celebration art and share cards.'], ['With a real name. Tags never show one.', 'Without the emoji or handle. Colour never carries identity alone.', 'Tilted inside a row. Only the avatar tilts.']),
    dodont: b.dodont([
      [[ui.tag('butter', '🌻', '@tolu'), 'Colour, emoji and handle, together.'], [`<span class="px-avatar" data-tag="butter" style="--size:28px" aria-hidden="true"></span>`, 'A colour dot alone tells people nothing about who it is.']],
      [[row(ui.avatar('teal', '🧪', 40) + ui.tag('teal', '🧪', '@ade')), 'Tilt the avatar; keep the chip level.'], [`<span class="px-tag" data-tag="teal" style="transform:rotate(var(--plix-tag-tilt))"><span class="px-tag__emoji" aria-hidden="true">🧪</span>@ade</span>`, 'A tilted chip in a row looks broken.']],
    ]),
    tokens: '<h3>Tag chip</h3>' + b.tokens('tag-chip') + '<h3>Tag avatar</h3>' + b.tokens('tag-avatar'),
    a11y: a11y(['TalkBack reads a Tag as "@ade, Teal Tag". The emoji is marked decorative.', 'The chip is 28 dp tall with a 48 × 48 minimum hit area centred on it (v0.2.3, <code>component.hit-area</code>): <code>::after</code> on the web, no layout change; <code>PlixTagChip</code> wraps itself in <code>PlixHitArea</code>, so taps just outside the chip count too.', 'Every Tag colour passes 4.5:1 with its text colour (table below).'], []) +
      b.table(['Tag', 'Background', 'Text', 'Contrast'], D.contrast.tags.map((t) => [`<code>${t.id}</code>`, b.sw(t.bg), b.sw(t.on), `<span class="pass">${t.ratio.toFixed(2)}:1</span>`])),
    code: b.code([['Flutter', `${W.PlixTagChip ? W.PlixTagChip.ctor : ''}
${W.PlixTagAvatar ? W.PlixTagAvatar.ctor : ''}

// usage
PlixTagChip(emoji: '🧪', handle: '@ade', color: PlixTagColors.byId('teal'));
PlixTagAvatar(emoji: '🧪', color: PlixTagColors.teal, handle: '@ade', size: 64); // cut edge + shadow`], ['HTML', `<span class="px-tag" data-tag="teal"><span class="px-tag__emoji" aria-hidden="true">🧪</span>@ade</span>
<span class="px-avatar px-avatar--hero" data-tag="teal" style="--size:64px" aria-hidden="true">🧪</span>`]], 'Widgets: <code>flutter/lib/src/components/plix_tag.dart</code>'),
  });

  // ===================== Rank row =====================
  comp({
    id: 'rank-row', title: 'Rank row', keywords: 'leaderboard rank row top contributors points you pinned thank you',
    lede: 'One row on Top contributors. Every row thanks someone by their Tag, the top three get a bigger sticker, and your pinned row never shows a drop.',
    meta: meta('<code>component.rank-row</code>', '<code>.px-rank</code>', '<code>PlixRankRow</code>'),
    preview: b.stage(`<div style="width:100%;max-width:380px;display:grid">${ui.rank(1, 'teal', '🧪', '@ade', 'CSC 201 notes · helped 64 students', 118, 'is-top3') + ui.rank(2, 'iris', '🎧', '@zainab', 'ACC 101 summary · helped 51 students', 96, 'is-top3') + ui.rank(11, 'coral', '🎨', '@amara', 'MTH 102 notes · helped 22 students', 41) + ui.rank(142, 'butter', '🌻', '@tolu', 'MTH 101 notes · helped 12 students', 7, 'is-you')}</div>`, { cls: 'stage--tight', style: 'padding:16px 0' }) +
      b.note('Example data. Real rows come from the points ledger.'),
    variants: b.variants([
      { demo: col(ui.rank(1, 'teal', '🧪', '@ade', 'helped 64 students', 118, 'is-top3'), 320), name: 'Top 3', desc: '48 dp avatar with the cut edge, rank in primary.' },
      { demo: col(ui.rank(11, 'coral', '🎨', '@amara', 'helped 22 students', 41), 320), name: 'Default', desc: '40 dp avatar, rank in ink-muted.' },
      { demo: col(ui.rank(142, 'butter', '🌻', '@tolu', 'helped 12 students', 7, 'is-you'), 320), name: 'You, pinned', desc: 'Pinned to the bottom on a neutral grey ground (<code>surface-container-low</code>, v0.2.1 Orchid budget). Rank and points in the title.' },
    ]),
    states: b.states(S.map((c, i) => [col(ui.rank(11, 'coral', '🎨', '@amara', 'helped 22 students', 41, c), 320), SL[i]]), { wide: true }),
    anatomy: b.anatomy(ui.rank(1, 'teal', '🧪', '@ade', 'CSC 201 notes · helped 64 students', 118, 'is-top3', true), [['Row', 'At least 64 tall, 16 dp side inset.'], ['Rank', '<code>titleMedium</code>, tabular, 36 dp wide.'], ['Avatar', 'The person\'s Tag: 40, or 48 with the cut edge in the top 3.'], ['Title', '"Thank you, @handle". Never truncated.'], ['Meta', 'What helped, and how many people.'], ['Points', '<code>titleSmall</code>, tabular, "pts".']], { w: 380 }),
    usage: b.usage(['S50 Top contributors, this month and all time.', 'The pinned You row, when you have points.'], ['Anywhere a person could feel ranked down. No deltas, no "places lost".', 'Showing private documents or real names.']),
    dodont: b.dodont([
      [[col(ui.rank(4, 'coral', '🎨', '@amara', 'helped 22 students', 41), 300), 'Every row says thank you.'], [col(ui.rank(4, 'coral', '🎨', '@amara', 'helped 22 students', 41).replace('Thank you, @amara', '@amara'), 300), 'A bare handle turns thanks into a scoreboard.']],
      [[col(ui.rank(142, 'butter', '🌻', '@tolu', 'helped 12 students', 7, 'is-you'), 300), 'Your row: where you are, warmly.'], [col(ui.rank(142, 'butter', '🌻', '@tolu', 'helped 12 students', 7, 'is-you').replace(/You · #142 · 7 pts <span aria-hidden="true">🎉<\/span>/, 'You · #142 · down 3 places'), 300), 'Never show a drop or a loss.']],
    ]),
    tokens: b.tokens('rank-row'),
    a11y: a11y(['Each row is one target, read as "Rank 11, @amara, 41 points".', 'The 🎉 in the You row is decorative: TalkBack reads "7 points".', 'Top 3 is marked by size and the cut edge as well as colour.', 'Rank and points use tabular figures so they line up.'], [['ink', 'surface'], ['ink-muted', 'surface'], ['primary', 'surface'], ['ink', 'primary-container'], ['on-primary-container', 'primary-container']]),
    code: b.code([['Flutter', `${W.PlixRankRow ? W.PlixRankRow.ctor : ''}

// usage
PlixRankRow(rank: 1, handle: '@ade', emoji: '🧪', color: PlixTagColors.teal, points: 118, meta: 'CSC 201 notes · helped 64 students');
PlixRankRow(rank: 142, handle: '@tolu', emoji: '🌻', color: PlixTagColors.butter, points: 7, isYou: true);`], ['HTML', `<button class="px-rank px-sl px-focusable is-top3">
  <span class="px-rank__n">#1</span>
  <span class="px-avatar px-avatar--cut" data-tag="teal" style="--size:48px" aria-hidden="true">🧪</span>
  <span class="px-rank__who"><span class="px-rank__title">Thank you, @ade</span><span class="px-rank__meta">…</span></span>
  <span class="px-rank__pts">118 pts</span>
</button>`]], W.PlixRankRow ? `Widget: <code>${W.PlixRankRow.file}</code>` : ''),
  });

  // ===================== Snackbar =====================
  comp({
    id: 'snackbar', title: 'Snackbar', keywords: 'snackbar toast message feedback undo tier 1 micro',
    lede: 'Brief feedback at the bottom of the screen, with at most two one-word actions. It is also celebration tier 1: pages added to a document.',
    meta: meta('<code>component.snackbar</code>', '<code>.px-snackbar</code>', '<code>SnackBar</code> (theme)'),
    preview: b.stage(`<div style="width:100%;max-width:360px" id="snack-demo">${ui.snackbar('Added 4 pages to MTH 101 notes', ['Undo', 'Move…'], 't1-pages-added')}</div>`) +
      `<div class="toolbar"><button type="button" class="dbtn" id="snack-play">Play snackbar-enter</button><span>${R.semantic.motion['snackbar-enter'].duration} ms in, ${R.semantic.motion['snackbar-exit'].duration} ms out, on screen ${R.primitive.duration['snackbar-action'] / 1000} s with actions</span></div>`,
    variants: b.variants([
      { demo: col(ui.snackbar("Saved. It's ready offline."), 300), name: 'Message', desc: `Plain feedback. Stays ${R.primitive.duration.snackbar / 1000} s.` },
      { demo: col(ui.snackbar('Sent to @tolu and 2 others', ['Unsend']), 300), name: 'With action', desc: `One or two one-word actions. Stays ${R.primitive.duration['snackbar-action'] / 1000} s.` },
      { demo: col(ui.snackbar('Added 4 pages to MTH 101 notes', ['Undo', 'Move…'], 't1-pages-added'), 300), name: 'Tier 1', desc: 'Pages added. The 32 dp <code>t1-pages-added</code> sticker and the new pages tinted <code>highlight-new</code>.' },
    ]),
    states: b.states([[col(ui.snackbar('Sent to @tolu and 2 others', ['Unsend']), 300), 'Rest'], [col(ui.snackbar('Sent to @tolu and 2 others', ['Unsend']).replace('px-snackbar__act px-sl', 'px-snackbar__act px-sl is-hover'), 300), 'Action hover'],
      [col(ui.snackbar('Sent to @tolu and 2 others', ['Unsend']).replace('px-snackbar__act px-sl px-focusable', 'px-snackbar__act px-sl px-focusable is-focus'), 300), 'Action focus'], [col(ui.snackbar('Queued. Publishes when you\'re back online.'), 300), 'Offline']], { wide: true }),
    anatomy: b.anatomy(ui.snackbar('Added 4 pages to MTH 101 notes', ['Undo'], 't1-pages-added', true), [['Container', '<code>inverse-surface</code>, radius 12, 8 dp from the edges.'], ['Art', 'Tier 1 only: 32 dp sticker.'], ['Message', '<code>bodyMedium</code>, 60 characters at most.'], ['Action', '<code>labelLarge</code> in <code>inverse-primary</code>.']], { w: 360 }),
    usage: b.usage(['Confirming something that just happened: saved, sent, queued, pages added.', 'Offering a quick undo.'], ['Errors that need a decision. Show them inline or in a sheet.', 'Celebrating a publish. That is the celebration toast.', 'More than two actions, or actions longer than one word.']),
    dodont: b.dodont([
      [[col(ui.snackbar('Sent to @tolu and 2 others', ['Unsend']), 300), 'Short, specific, one word to undo.'], [col(ui.snackbar('Your file was sent successfully to the recipients you chose', ['View details', 'Undo send']), 300), 'Too long, and two-word actions.']],
    ]),
    tokens: b.tokens('snackbar'),
    a11y: a11y(['Announced politely (<code>role="status"</code>, Flutter <code>SnackBar</code>); it never steals focus.', `With an action it stays ${R.primitive.duration['snackbar-action'] / 1000} s so there's time to reach it. The same action is available elsewhere too.`, 'Actions are at least 48 dp tall.', 'No haptic on ordinary snackbars; tier 1 uses <code>page-added</code> (light).'],
      [['on-inverse-surface', 'inverse-surface'], ['inverse-primary', 'inverse-surface']]),
    code: b.code([['Flutter', `ScaffoldMessenger.of(context).showSnackBar(SnackBar( // colours, shape and float come from snackBarTheme
  content: const Text('Added 4 pages to MTH 101 notes'),
  duration: PlixDurations.snackbarAction,
  action: SnackBarAction(label: 'Undo', onPressed: undo),
));
plixHaptic(PlixCelebrations.micro.haptic);`], ['HTML', `<div class="px-snackbar" role="status">
  <img src="…/05b_Illustration/svg/t1-pages-added.svg" alt="">
  <span class="px-snackbar__msg">Added 4 pages to MTH 101 notes</span>
  <button class="px-snackbar__act px-sl px-focusable">Undo</button>
</div>`]]),
    after(root) {
      const box = root.querySelector('#snack-demo .px-snackbar');
      let t;
      root.querySelector('#snack-play').addEventListener('click', () => {
        clearTimeout(t); enter(box, 'snackbar-enter', 'translateY(16px)');
        t = setTimeout(() => { const m = R.semantic.motion[reduceMotion() ? 'reduced' : 'snackbar-exit']; box.style.transition = `opacity ${m.duration}ms cubic-bezier(${m.easing.join(',')})`; box.style.opacity = '0'; setTimeout(() => { box.style.transition = 'none'; box.style.opacity = '1'; }, m.duration + 400); }, R.primitive.duration['snackbar-action']);
      });
    },
  });

  // ===================== Celebration toast =====================
  comp({
    id: 'celebration-toast', title: 'Celebration toast', keywords: 'toast celebration published live tier 2 small quiet win orchid',
    lede: 'The only Orchid toast. It celebrates a publish (tier 2) and a few quiet wins, like a file saved for offline. The sticker settles in; nothing blocks the next tap.',
    meta: meta('<code>component.celebration-toast</code>', '<code>.px-toast</code>', '<code>PlixCelebrationToast</code>'),
    preview: b.stage(`<div style="width:100%;max-width:360px" id="toast-demo">${ui.toast("It's live. Share it.", 's41-live', 'Share')}</div>`) +
      `<div class="toolbar"><button type="button" class="dbtn" id="toast-play">Play sticker-settle</button><span>${R.semantic.motion['sticker-settle'].duration} ms with overshoot, light haptic when the Tag sticks</span></div>`,
    variants: b.variants([
      { demo: col(ui.toast("It's live. Share it.", 's41-live', 'Share'), 300), name: 'Published (tier 2)', desc: 'After publishing. Offers Share; never shares on its own.' },
      { demo: col(ui.toast("Saved. It's ready offline.", 'toast-ready-offline'), 300), name: 'Saved offline', desc: 'A quiet win after a download. No haptic.' },
      { demo: col(ui.toast('Sent to @tolu and 2 others', 'toast-sent', 'Unsend'), 300), name: 'Sent', desc: 'A quiet win after sending to handles.' },
      { demo: col(ui.toast("Queued. Publishes when you're back online.", 'toast-queued'), 300), name: 'Queued', desc: 'Publishing offline. The toast says what will happen.' },
    ]),
    states: b.states([[col(ui.toast("It's live. Share it.", 's41-live', 'Share'), 300), 'Rest'], [col(ui.toast("It's live. Share it.", 's41-live', 'Share').replace('px-toast__act px-sl', 'px-toast__act px-sl is-hover'), 300), 'Action hover'],
      [col(ui.toast("It's live. Share it.", 's41-live', 'Share').replace('px-toast__act px-sl', 'px-toast__act px-sl is-pressed'), 300), 'Action pressed'], [col(ui.toast("It's live. Share it.", 's41-live', 'Share').replace('px-toast__act px-sl px-focusable', 'px-toast__act px-sl px-focusable is-focus'), 300), 'Action focus']], { wide: true }),
    anatomy: b.anatomy(ui.toast("It's live. Share it.", 's41-live', 'Share', true), [['Container', '<code>brand</code>, radius 22, the flat level 2 shadow.'], ['Art', '40 dp sticker from 05b (<code>s41-live</code> for a publish).'], ['Message', '<code>titleSmall</code> (14 sp, 600) in <code>on-brand</code>.'], ['Action', 'Optional, one word: Share, Unsend.']], { w: 360 }),
    usage: b.usage(['Right after a publish (tier 2).', 'Quiet wins with their own art: saved offline, sent, queued.'], ['Everyday feedback. Use the snackbar.', 'Errors, ever.', 'Big moments (helped 5, top 10). Those are celebration moments.']),
    dodont: b.dodont([
      [[col(ui.toast("It's live. Share it.", 's41-live', 'Share'), 300), 'Plain words, one offer.'], [col(ui.toast('Congrats, your resource has been published 🎉🎉', 's41-live', 'Share'), 300), 'No "Congrats", no emoji in tier 2.']],
    ]),
    tokens: b.tokens('celebration-toast'),
    a11y: a11y(['White on Orchid 500 is 4.64:1, so the toast text is 14 sp or larger.', 'Announced politely; it never takes focus and never blocks input.', 'With Remove animations it cross-fades in 150 ms; the sticker does not settle.', 'The art is decorative (<code>alt=""</code>); the message says it all.'], [['on-brand', 'brand']]),
    code: b.code([['Flutter', `${W.PlixCelebrationToast ? W.PlixCelebrationToast.ctor : ''}

// usage, tier 2
PlixCelebrationToast(
  message: "It's live. Share it.",
  artAsset: 'assets/illustration/s41-live.svg',
  actionLabel: 'Share',
  onAction: share,
);
plixHaptic(PlixCelebrations.small.haptic);`], ['HTML', `<div class="px-toast" role="status">
  <img src="…/05b_Illustration/svg/s41-live.svg" alt="">
  <span class="px-toast__msg">It's live. Share it.</span>
  <button class="px-toast__act px-sl px-focusable">Share</button>
</div>`]], W.PlixCelebrationToast ? `Widget: <code>${W.PlixCelebrationToast.file}</code>` : ''),
    after(root) {
      const el = root.querySelector('#toast-demo .px-toast');
      root.querySelector('#toast-play').addEventListener('click', () => enter(el, 'sticker-settle', 'translateY(12px) scale(0.92)'));
    },
  });

  // ===================== Celebration moment =====================
  const moment = (o) => `<div class="px-moment ${o.huge ? 'px-moment--huge' : ''}"${o.anat ? ' data-anat="1"' : ''}>${o.img || art(o.art, '', o.anat ? 'data-anat="2"' : '')}<p class="px-moment__head"${o.anat ? ' data-anat="3"' : ''}>${o.head}</p><p class="px-moment__body"${o.anat ? ' data-anat="4"' : ''}>${esc(o.body)}</p><div style="display:grid;gap:var(--plix-space-4);width:100%">${o.actions || ui.btn('filled', 'Share', { block: true, anat: o.anat ? 5 : 0 })}</div></div>`;
  const BIG = { art: 't3-helped', head: 'Your MTH 101 notes just helped 5 students <span aria-hidden="true">🎉</span>', body: "5 people opened them. That's a point." };
  const HUGE = { art: 't4-top10', huge: true, head: "You're in this month's top 10. Thank you, @ade.", body: 'Your notes helped people when it mattered.' };
  const ICON = { img: `<img src="../../../../05b_Illustration/app-icons/v3-tag/svg/02-blep-composite.svg" alt="" style="width:160px;height:160px">`, head: 'You earned the Blep icon <span aria-hidden="true">🎉</span>', body: "You've helped 5 students. It's in Settings › App icon.", actions: ui.btn('filled', 'Use it', { block: true }) + ui.btn('text', 'Not now', { block: true }) };
  comp({
    id: 'celebration-moment', title: 'Celebration moment', keywords: 'celebration moment tier 3 tier 4 big huge helped top 10 earned icon',
    lede: 'The loudest Plix gets: tiers 3 and 4, and the earned-icon moment. It arrives over the current screen on the sticker backing, the Tag is the hero, and one tap dismisses it.',
    meta: meta('<code>component.celebration</code>', '<code>.px-moment</code>', '<code>PlixCelebrations</code> (spec); widget in Phase 05'),
    preview: b.stage(`<div style="width:100%;max-width:340px" id="moment-demo">${moment(BIG)}</div>`) + `<div class="toolbar"><button type="button" class="dbtn" id="moment-play">Play sheet-enter</button><span>Then the stickers settle, all done by 1200 ms. Light haptic as the Tag lands.</span></div>` +
      b.note('Example copy from voice-and-tone §4.10. Numbers and course names always come from real data.'),
    variants: b.variants([
      { demo: col(moment(BIG), 280), name: 'Big (tier 3)', desc: 'A resource earns its point: 5 people opened it. <code>headlineMedium</code>, art <code>t3-helped</code> at 280 dp.' },
      { demo: col(moment(HUGE), 280), name: 'Huge (tier 4)', desc: 'Top 10 this month. Full screen, <code>displaySmall</code>, art <code>t4-top10</code> at 312 dp. Light haptic twice.' },
      { demo: col(moment(ICON), 280), name: 'Earned icon', desc: 'A tier 3 moment for a Ship Six icon. Use it opens S62.' },
    ]),
    states: b.states([[col(moment(BIG), 280), 'Final frame (also the reduced-motion state)'], [col(moment({ ...BIG, actions: ui.btn('filled', 'Share', { block: true, cls: 'is-focus' }) }), 280), 'Share focused']], { wide: true }),
    anatomy: b.anatomy(moment({ ...BIG, anat: true }), [['Container', 'Radius 22 (the sticker backing), <code>surface-container-low</code>, over a scrim.'], ['Art', 'The 05b hero piece. The person\'s Tag is in it.'], ['Headline', 'Names the person and the real achievement. One 🎉.'], ['Body', 'Explains what it means, in <code>ink-muted</code>.'], ['Share', 'An offer, never automatic.']], { w: 340 }),
    usage: b.usage(['When a resource earns its point (tier 3).', 'Top 10 this month (tier 4).', 'A Ship Six icon is earned.'], ['Anything everyday. Use the snackbar or toast.', 'Back to back with another moment. One at a time; the higher tier wins.', 'To nudge people to come back. Never tied to streaks or time.']),
    dodont: b.dodont([
      [[col(moment(BIG), 260), 'Name the person and the number. One emoji.'], [col(moment({ art: 't3-helped', head: 'Congratulations 🎉🎉🎉', body: 'Keep climbing to reach the top.' }), 260), 'No "Congrats", no pile of emoji, no "keep climbing".']],
    ]),
    tokens: b.tokens('celebration'),
    a11y: a11y(['Focus moves to the headline; Back or one tap anywhere dismisses.', 'The 🎉 is decorative: TalkBack reads the headline without it.', 'With Remove animations it shows the final frame with a 150 ms cross-fade, and nothing settles.', 'Input stays live through the whole animation.'],
      [['ink', 'surface-container-low'], ['ink-muted', 'surface-container-low'], ['on-primary', 'primary']]),
    code: b.code([['Flutter', `// Spec from plix_celebration.g.dart. The moment widget lands in Phase 05.
final spec = PlixCelebrations.big; // art: '${R.component.celebration.big.art}', artSize: ${R.component.celebration.big['art-size']}
final motion = PlixMotion.of(PlixMotion.sheetEnter, reduce: MediaQuery.disableAnimationsOf(context));
plixHaptic(spec.haptic); // when the Tag lands`], ['HTML', `<div class="px-moment">
  <img src="…/05b_Illustration/svg/t3-helped.svg" alt="">
  <p class="px-moment__head">Your MTH 101 notes just helped 5 students <span aria-hidden="true">🎉</span></p>
  <p class="px-moment__body">5 people opened them. That's a point.</p>
  <button class="px-btn px-btn--filled px-btn--block px-sl px-focusable">Share</button>
</div>
<!-- tier 4: add px-moment--huge -->`]]),
    after(root) {
      const el = root.querySelector('#moment-demo .px-moment');
      root.querySelector('#moment-play').addEventListener('click', () => {
        enter(el, 'sheet-enter', 'translateY(40px)');
        const img = el.querySelector('img');
        setTimeout(() => enter(img, 'sticker-settle', 'scale(0.85) rotate(-3deg)'), reduceMotion() ? 0 : R.semantic.motion['sheet-enter'].duration * 0.5);
      });
    },
  });

  // ===================== Empty and error state (v0.2.0: component.empty-state + component.error-state) =====================
  const empty = (o) => `<div class="px-empty${o.compact ? ' px-empty--compact' : ''}"${o.role ? ` role="${o.role}"` : ''}${o.anat ? ' data-anat="1" data-ax="0.5"' : ''}>${art(o.art, '', o.anat ? 'data-anat="2"' : '')}` +
    `<p class="px-empty__head"${o.anat ? ' data-anat="3"' : ''}>${esc(o.head)}</p>${o.body ? `<p class="px-empty__body"${o.anat ? ' data-anat="4"' : ''}>${esc(o.body)}</p>` : ''}` +
    (o.actions ? `<div class="px-empty__actions"${o.anat ? ' data-anat="5"' : ''}>${o.actions}</div>` : '') + '</div>';
  const inlineErr = (msg = "We couldn't do that. Try again.", o = {}) => `<div class="px-inline-error" role="alert"${o.anat ? ' data-anat="1"' : ''}>${withAnat(hz('AlertCircle'), o.anat ? 2 : 0)}<span class="px-inline-error__msg"${o.anat ? ' data-anat="3"' : ''}>${esc(msg)}</span>${o.anat ? `<span data-anat="4">${ui.btn('text', 'Retry', { cls: o.cls || '', loading: !!o.loading })}</span>` : ui.btn('text', 'Retry', { cls: o.cls || '', loading: !!o.loading })}</div>`;
  const S10 = { art: 's10-empty-library', head: 'Scan your first class.', body: 'Each subject stays one document.', actions: ui.btn('filled', 'Scan', { icon: 'scan' }) + ui.btn('outlined', 'Import PDF', { icon: 'FileImport' }) };
  const S14 = { art: 's14-empty-saved', head: 'Save resources from Explore.', compact: true };
  const EXHUGE = R.semantic.type.displaySmall, EXHM = R.semantic.type.headlineMedium, EXTL = R.semantic.type.titleLarge;
  comp({
    id: 'empty-state', title: 'Empty and error state', keywords: 'empty state blank nothing first run zero no results error failed retry offline corrupt storage full',
    lede: 'What a screen shows before it has anything, or when something failed. An empty state says what will live here and offers the one action that fills it. An error says what happened and what to do. No guilt, no blame, no "nothing to see".',
    meta: meta('<code>component.empty-state</code>, <code>component.error-state</code>', '<code>.px-empty</code>, <code>.px-inline-error</code>', '<code>PlixEmptyState</code>, <code>PlixInlineError</code>'),
    notice: b.note(`<b>Decision (v0.2.0):</b> the hero empty state uses <code>headlineMedium</code> (${EXHM.size}/${EXHM.weight}) and the compact one <code>titleLarge</code> (${EXTL.size}/${EXTL.weight}). <code>displaySmall</code> (${EXHUGE.size}/${EXHUGE.weight}) stays the onboarding headline: on a one-line state like "Save resources from Explore." it read as a shout.`),
    preview: b.stage(empty(S10)),
    variants: b.variants([
      { demo: empty(S10), name: 'Hero · first run', desc: 'S10 Library. 240 dp art, <code>headlineMedium</code>, two actions: Scan and Import PDF.' },
      { demo: empty(S14), name: 'Compact · collection', desc: 'S14 Saved, S15 Downloads, S16 Shared with me. 160 dp art, <code>titleLarge</code>, one line, no button needed.' },
      { demo: empty({ art: 's31-no-results', head: 'Nobody has shared this yet. Be the first.', compact: true, actions: ui.btn('tonal', 'Scan') + ui.btn('outlined', 'Import PDF') }), name: 'No results', desc: 'S31. Offers Scan and Import instead of a dead end.' },
      { demo: empty({ art: 's30-offline', head: 'Connect to the internet to search Explore.', compact: true }), name: 'Offline', desc: 'S30. Your own documents still work, so the copy says only what needs a connection.' },
      { demo: empty({ art: 's32-download-failed', head: 'Download stopped at 40%. Retry?', compact: true, role: 'alert', actions: ui.btn('filled', 'Retry') }), name: 'Error · download', desc: 'S32. Partial progress is kept (ex. number). One way forward: Retry.' },
      { demo: empty({ art: 's22-corrupt', head: "We can't open that file. Try another.", compact: true, role: 'alert', actions: ui.btn('outlined', 'Import PDF', { icon: 'FileImport' }) }), name: 'Error · file', desc: 'S22 unsupported or damaged file. The action picks another file.' },
      { demo: empty({ art: 's21-storage-full', head: 'Your phone is full. Free up space and try again. Nothing was lost.', compact: true, role: 'alert', actions: ui.btn('filled', 'Retry') }), name: 'Error · storage full', desc: 'S21. No button besides Retry. "Nothing was lost" is true and calms.' },
      { demo: `<div style="width:100%;max-width:340px">${inlineErr()}</div>`, name: 'Inline error', desc: 'In place of a row, shelf or section that failed: <code>AlertCircle</code> in <code>error</code>, the words, Retry. The generic line is used only when we truly don\'t know why.' },
    ]),
    states: b.split(() => empty({ ...S10 })) + '<h3>Inline error</h3>' + b.states([[inlineErr(), 'Rest'], [inlineErr(undefined, { cls: 'is-focus' }), 'Retry focus'], [inlineErr(undefined, { cls: 'is-pressed' }), 'Retry pressed'], [inlineErr(undefined, { loading: true }), 'Retrying']], { wide: true }) +
      '<h3>1.3× text</h3>' + b.stage(`<div class="plix-font-scale-130" style="width:100%">${empty({ ...S14, head: 'Downloads you make show up here, ready offline.', art: 's15-empty-downloads' })}</div>`),
    anatomy: b.anatomy(empty({ ...S10, anat: true }), [['Container', 'Centred, 320 dp max text width, 16 dp side inset, 40 dp top and bottom (compact: 32).'], ['Art', 'The 05b spot piece for the screen ID: 240 dp hero, 160 dp compact. Light and dark files.'], ['Headline', '<code>headlineMedium</code> hero, <code>titleLarge</code> compact. What will live here, or what happened.'], ['Body', 'Optional second line, <code>bodyLarge</code>, <code>ink-muted</code>.'], ['Actions', 'At most two: the one that fills it, plus an alternative.']], { w: 360 }) +
      b.anatomy(`<div style="width:100%;max-width:340px">${inlineErr(undefined, { anat: true })}</div>`, [['Inline error', 'A row in place of the failed thing, 8 dp gaps.'], ['Icon', '<code>AlertCircle</code>, 20 dp, <code>error</code>.'], ['Message', '<code>bodyMedium</code> in <code>ink</code>.'], ['Retry', 'A text button.']], { w: 340 }),
    usage: b.usage(['Any list, tab or search with nothing in it yet.', 'Offline, when a feature needs a connection.', 'A failed download, import or load, with one way forward.'], ['A single field that is wrong. Use the field\'s helper text.', 'Loading. Show skeletons.', 'Anything that blames the person, or a joke about the failure.']),
    dodont: b.dodont([
      [[empty(S14), 'Say what will live here.'], [empty({ ...S14, head: 'Nothing to see here.' }), '"Nothing to see" is a dead end.']],
      [[empty(S14), 'One calm line at the compact size.'], [`<div class="px-empty px-empty--compact">${art('s14-empty-saved', '')}<p class="plix-display-small" style="margin:0;text-wrap:balance">Save resources from Explore.</p></div>`, 'At 32/800 a one-line empty state shouts.']],
      [[`<div style="width:100%">${inlineErr("We can't open that file. Try another.")}</div>`, 'Say what happened and what to do.'], [`<div style="width:100%">${inlineErr('Error 500.')}</div>`, 'A code tells nobody what to do next.']],
    ]),
    tokens: '<h3>Empty state</h3>' + b.tokens('empty-state') + '<h3>Error state</h3>' + b.tokens('error-state'),
    a11y: a11y(['The art is decorative (<code>alt=""</code>); the headline carries the meaning.', 'The headline is the screen\'s heading for screen readers; errors are announced with <code>role="alert"</code>.', 'At 1.3× text the headline wraps; it is never cut.', 'Error colour always comes with the <code>AlertCircle</code> icon and words.'], [['ink', 'background'], ['ink-muted', 'background'], ['error', 'surface'], ['primary', 'surface']]),
    code: b.code([['Flutter', `PlixEmptyState(
  art: 's10-empty-library', // loads illustration/<id>.svg or <id>-dark.svg
  headline: 'Scan your first class.',
  body: 'Each subject stays one document.',
  actions: [
    PlixLift(child: FilledButton(onPressed: scan, child: const Text('Scan'))),
    OutlinedButton(onPressed: importPdf, child: const Text('Import PDF')),
  ],
);
const PlixEmptyState(art: 's14-empty-saved', headline: 'Save resources from Explore.', compact: true);
PlixInlineError(message: "We couldn't do that. Try again.", onRetry: reload);`], ['HTML', `<div class="px-empty">
  <img src="…/05b_Illustration/svg/s10-empty-library.svg" alt="">
  <p class="px-empty__head">Scan your first class.</p>
  <p class="px-empty__body">Each subject stays one document.</p>
  <div class="px-empty__actions">…two buttons…</div>
</div>
<div class="px-inline-error" role="alert"><svg>…AlertCircle…</svg>
  <span class="px-inline-error__msg">We couldn't do that. Try again.</span><button class="px-btn px-btn--text">Retry</button></div>`]]),
  });

  // ===================== Dialog (v0.2.0: component.dialog + .px-dialog) =====================
  let dlgN = 0;
  const dialog = (o = {}) => {
    const id = 'dlg' + (++dlgN);
    const k = o.kind || 'destructive';
    const A = (n) => (o.anat ? ` data-anat="${n}"` : '');
    const c = {
      destructive: { title: 'Delete account', body: "This removes your Tag and your private documents from Plix. This can't be undone.", actions: ui.btn('text', 'Not now', { cls: o.focus ? 'is-focus' : '' }) + ui.btn('danger', 'Delete account', { loading: !!o.loading }) },
      field: { title: 'New folder', field: ui.field('Folder name', { value: o.value || '', ph: '', w: 320, cls: o.fieldCls || '' }), actions: ui.btn('text', 'Not now') + ui.btn('filled', 'Create', { cls: o.value ? '' : 'is-disabled' }) },
      basic: { title: 'App icon', body: 'Your launcher may take a moment to show the new icon.', actions: ui.btn('text', 'Done', { cls: o.focus ? 'is-focus' : '' }) },
    }[k];
    return `<div class="px-dialog" role="dialog" aria-modal="true" aria-labelledby="${id}"${A(1)}><p class="px-dialog__title" id="${id}"${A(2)}>${c.title}</p>` +
      (c.body ? `<p class="px-dialog__body"${A(3)}>${esc(c.body)}</p>` : '') + (c.field || '') + `<div class="px-dialog__actions"${A(4)}>${c.actions}</div></div>`;
  };
  const onScrim = (html) => `<div class="stage px-surface stage--tight"><div class="px-dialog-scrim" style="width:100%">${html}</div></div>`;
  comp({
    id: 'dialog', title: 'Dialog', keywords: 'dialog modal alert confirm destructive rename new folder sheet',
    lede: 'Interrupts only for a decision that can\'t be undone, or one short text field. Everything else is a bottom sheet.',
    meta: meta('<code>component.dialog</code>', '<code>.px-dialog</code>, <code>.px-dialog-scrim</code>', '<code>PlixDialog</code>, <code>showPlixConfirmDialog</code>, <code>showPlixTextFieldDialog</code> (theme <code>dialogTheme</code>)'),
    preview: onScrim(dialog()) + b.note('Example: the final confirmation on S63, copy from voice-and-tone §4.14.'),
    variants: b.variants([
      { demo: dialog(), name: 'Destructive confirm', desc: 'S63, removing a published resource. Title names the act, body says what is lost, the danger button repeats the title.' },
      { demo: dialog({ kind: 'field', value: 'MTH 101' }), name: 'One text field', desc: 'S10-folder new folder, S12 rename. The confirm stays disabled while the field is empty. (Field label and "Create" are ex.)' },
      { demo: dialog({ kind: 'basic' }), name: 'Note', desc: 'S62-icon launcher note, after the icon changes. One action. Use rarely: most notes are a snackbar.' },
    ]),
    states: b.states([[dialog(), 'Rest'], [dialog({ focus: true }), 'Focus on Not now (initial)'], [dialog({ loading: true }), 'Deleting'], [dialog({ kind: 'field' }), 'Field empty: Create disabled'], [dialog({ kind: 'field', value: 'MTH 101', fieldCls: 'is-focus' }), 'Field focus']], { wide: true }) +
      '<h3>Light and dark</h3>' + b.split(() => dialog()) + '<h3>1.3× text</h3>' + b.stage(`<div class="plix-font-scale-130" style="width:100%;display:flex;justify-content:center">${dialog()}</div>`) +
      b.note('Enters with <code>sheet-enter</code> (400 ms, scale 96% → 100% and fade), leaves with <code>sheet-exit</code>. With Remove animations on, both are a 150 ms cross-fade.'),
    anatomy: b.anatomy(dialog({ anat: true }), [['Container', '<code>surface-container-low</code>, radius 22, 24 dp padding, 280–360 dp wide, over a 32% scrim. No shadow.'], ['Title', '<code>headlineSmall</code>. The act itself.'], ['Body', '<code>bodyMedium</code> in <code>ink-muted</code>. What will be lost.'], ['Actions', 'End-aligned, 8 dp apart: a text way out, then the action.']], { w: 340 }),
    usage: `<h3>Dialog or bottom sheet?</h3>` + b.table(['Need', 'Use', 'Why'], [
      ['Confirm something that can\'t be undone (delete account, remove a published resource)', 'Dialog', 'It should stop the person for a moment.'],
      ['Name or rename one thing (new folder, rename document)', 'Dialog', 'One field and two buttons; the keyboard pushes a sheet around.'],
      ['Sign in, choose options, a form with up to 4 fields (S05, S21, S34, S40, S42)', 'Bottom sheet', 'Reachable with a thumb, keeps the screen\'s context.'],
      ['Tell them something happened', 'Snackbar or toast', 'No decision needed, so don\'t block them.'],
    ]) + b.usage(['Confirming something that can\'t be undone.', 'One short text field.'], ['Anything a sheet can do.', 'Information with only an OK button.', 'Stacking one dialog on another.']),
    dodont: b.dodont([[[dialog(), 'The button repeats the act.'], [dialog().replace(/(<button[^>]*px-btn--danger[^>]*>)Delete account/, '$1Yes'), '"Yes" makes people reread the question.']]]),
    tokens: b.tokens('dialog'),
    a11y: a11y(['<code>role="dialog"</code> with <code>aria-modal</code>, labelled by its title. Focus moves in and is trapped there; Back closes it and focus returns.', 'Initial focus goes to the safe action ("Not now"), not the destructive one.', 'The danger button label repeats the title, so it reads on its own.', 'At 1.3× text the actions wrap to a second line instead of shrinking.'],
      [['ink', 'surface-container-low'], ['ink-muted', 'surface-container-low'], ['primary', 'surface-container-low'], ['on-error', 'error']]),
    code: b.code([['Flutter', `final bool ok = await showPlixConfirmDialog(
  context,
  title: 'Delete account',
  body: "This removes your Tag and your private documents from Plix. This can't be undone.",
  confirmLabel: 'Delete account',
  destructive: true, // PlixButtonStyles.danger, initial focus on 'Not now'
);
final String? name = await showPlixTextFieldDialog(context, title: 'New folder', fieldLabel: 'Folder name', confirmLabel: 'Create');`], ['HTML', `<div class="px-dialog-scrim">
  <div class="px-dialog" role="dialog" aria-modal="true" aria-labelledby="t">
    <p class="px-dialog__title" id="t">Delete account</p>
    <p class="px-dialog__body">This removes your Tag and your private documents from Plix. This can't be undone.</p>
    <div class="px-dialog__actions"><button class="px-btn px-btn--text">Not now</button><button class="px-btn px-btn--danger">Delete account</button></div>
  </div>
</div>`]]),
  });

  // ===================== Status badge (v0.2.0: component.status, six states) =====================
  const STATUS = [['live', 'Tick02', 'Live', 'Published and visible.'], ['review', 'Clock01', 'In review', '"In review. Usually within 24 h."'], ['needs-fix', 'Alert02', 'Needs a fix', '"Needs a fix: add the course code, then publish again." The reason is always specific.'],
    ['removed', 'AlertCircle', 'Removed', '"Removed. It didn\'t meet our rules. See why." Never "violated".'], ['hidden', 'ViewOff', 'Hidden', 'Not visible in Explore (assumed: made private by its owner, or held while a report is checked; confirm against the moderation spec).'], ['waiting', 'CloudUpload', 'Waiting to publish', 'Offline: "Queued. Publishes when you\'re back online."']];
  const st = (kind, o = {}) => { const s = STATUS.find((x) => x[0] === kind); return `<span class="px-status px-status--${kind}"${o.anat ? ' data-anat="1" data-ax="0.85"' : ''}>${withAnat(hz(s[1]), o.anat ? 2 : 0)}<span${o.anat ? ' data-anat="3"' : ''}>${s[2]}</span></span>`; };
  const allSt = () => row(STATUS.map((s) => st(s[0])).join(''), 8);
  comp({
    id: 'status-badge', title: 'Status badge', keywords: 'status badge live in review published moderation needs a fix removed hidden waiting queued',
    lede: 'Where a published resource stands. Six states, always an icon plus words, never colour alone.',
    meta: meta('<code>component.status</code>', '<code>.px-status</code>', '<code>PlixStatus</code>'),
    preview: b.stage(allSt()),
    variants: b.variants(STATUS.map((s) => ({ demo: st(s[0]), name: s[2], desc: s[3] }))),
    states: b.split(() => allSt()) + '<h3>1.3× text</h3>' + b.stage(`<div class="plix-font-scale-130">${allSt()}</div>`) + b.note('The badge isn\'t interactive. Where a state needs an action (Needs a fix → Fix, Removed → See why), the button sits next to it.'),
    anatomy: b.anatomy(st('live', { anat: true }), [['Container', '24 dp minimum, radius 6, the status container.'], ['Icon', '16 dp in the status colour.'], ['Label', '<code>labelMedium</code> in <code>ink</code>.']]),
    usage: b.usage(['My publications (S60), the S41 state card, the S12 published badge, A01 moderation.'], ['Decoration. Status colours mean status only.', 'A document\'s backup state. Use the list row\'s sync state.']),
    dodont: b.dodont([[[st('review'), 'Icon and words.'], [`<span class="px-status px-status--review" style="width:24px;padding:0"></span>`, 'A coloured dot alone.']], [[st('needs-fix'), 'Needs a fix is a to-do, not a failure.'], [`<span class="px-status px-status--removed">${hz('AlertCircle')}Rejected</span>`, 'Red and "Rejected" for something one edit fixes.']]]),
    tokens: b.tokens('status') + b.note('Dark success and warning containers map to neutral 800 (accepted by the PM, v0.1.1). Labels stay in <code>ink</code>; the icon carries the colour.'),
    a11y: a11y(['The words carry the status; the icon and colour repeat it.', 'Each status icon passes 3:1 on its container in both themes, and the label passes 4.5:1.'], [['success', 'success-container'], ['warning', 'warning-container'], ['error', 'error-container'], ['ink-muted', 'surface-container'], ['ink', 'success-container'], ['ink', 'warning-container'], ['ink', 'error-container']]),
    code: b.code([['Flutter', `const PlixStatus(kind: PlixStatusKind.live);
const PlixStatus(kind: PlixStatusKind.needsFix); // review, removed, hidden, waiting`], ['HTML', `<span class="px-status px-status--live"><svg>…Tick02…</svg>Live</span>
<span class="px-status px-status--needs-fix"><svg>…Alert02…</svg>Needs a fix</span>
<span class="px-status px-status--waiting"><svg>…CloudUpload…</svg>Waiting to publish</span>`]]),
  });
})();

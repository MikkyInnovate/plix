/* Foundations: Colour, Typography, Spacing, Radius, Elevation, Iconography, Illustration, Motion, Haptics. */
(function () {
  const { D, T, R, esc, hz, nv, cu, ph, art, ui, b, page, kebab, easeName, reduceMotion } = window.DOCS;
  const G = 'Foundations';
  const strip = (o) => Object.entries(o).filter(([k]) => !k.startsWith('$'));
  const ref = (v) => String(v).replace(/[{}]/g, '');
  // relative luminance -> pick a readable label colour for a swatch
  const lum = (hex) => { const c = hex.replace('#', '').match(/../g).map((x) => parseInt(x, 16) / 255).map((v) => (v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4)); return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]; };
  const labelOn = (hex) => (lum(hex) > 0.22 ? R.primitive.color.neutral['900'] : R.primitive.color.neutral['0']);
  const ramp = (name, obj) => `<div class="ramp">${strip(obj).map(([k, hex]) => `<div style="background:${hex};color:${labelOn(hex)}"><b>${esc(k)}</b>${hex}</div>`).join('')}</div>`;

  // ---------- Colour ----------
  const ROLE_USE = {
    background: 'The page', surface: 'Cards, nav bar, fields', 'surface-container-low': 'Sheets, dialogs, moments', 'surface-container': 'Input chips', 'surface-container-high': 'Pressed fills',
    ink: 'Text', 'ink-muted': 'Meta text, resting icons', line: 'Dividers, card borders', 'line-strong': 'Chip and outlined button borders', outline: 'Decorative outlines',
    'field-border': 'Text field boundary (3:1)', brand: 'The celebration toast and brand moments (Scan is white since v0.2.2)', 'on-brand': 'Text on brand', primary: 'Filled buttons, links, selected nav icon', 'on-primary': 'Text on primary',
    'primary-container': 'Tonal button and the pinned You row (no longer selected chips, rows or segments: 2026-11-08)', 'selected-border': 'The outline and check of a selected chip, row, segment or tile (2026-11-08, Mikky)', 'on-primary-container': 'Text on primary container', link: 'Links', focus: 'Focus ring',
    'inverse-surface': 'Snackbar', 'on-inverse-surface': 'Snackbar text', 'inverse-primary': 'Snackbar action', success: 'Success icon and text', 'success-container': 'Live badge',
    warning: 'Warning icon and text', 'warning-container': 'In review badge', error: 'Errors, danger button', 'on-error': 'Text on error', 'error-container': 'Error banner', 'on-error-container': 'Text on error container',
    scrim: 'Behind sheets (32%)', 'highlight-new': 'Freshly added pages', 'sticker-shadow': 'Flat offset shadow', 'sticker-backing': 'Sticker backing sheet', 'sticker-cut': 'Sticker cut edge', skeleton: 'Loading placeholders',
  };
  const roleList = (th) => `<div class="roles" style="width:100%">${strip(T.semantic.color[th]).map(([k, v]) =>
    `<div class="role"><i style="background:var(--plix-${k})"></i><span><b>${k}</b><small>${esc(ROLE_USE[k] || '')}</small></span><code>${R.semantic.color[th][k]}<br>${esc(ref(v).replace('primitive.color.', ''))}</code></div>`).join('')}</div>`;

  page({
    id: 'colour', group: G, title: 'Colour', keywords: 'color palette orchid neutral roles semantic tag contrast dark light material',
    lede: 'The app is white and neutral grey. Orchid is spent in a few places only, and ten Tag colours belong to people. Build with roles, never with the ramp.',
    sections: () => [
      { id: 'palette', title: 'Palette', html: `<p>Primitives are raw values. Screens never use them directly; they reach screens through the roles below.</p>
        <h3>Orchid</h3>${ramp('orchid', R.primitive.color.orchid)}<h3>Grey (app)</h3>${ramp('grey', R.primitive.color.grey)}<p>Hue-neutral greys (v0.2.1). Every app surface, line, fill and skeleton maps here.</p><h3>Neutral (brand)</h3>${ramp('neutral', R.primitive.color.neutral)}<p>The plum-tinted ramp stays for brand and marketing outputs (guide, share cards, print). App roles no longer point at it.</p>
        <h3>Status</h3>${ramp('status', Object.fromEntries(strip(R.primitive.color.status)))}` +
        b.note('The shelved squirrel colours stay in <code>primitive.color.mascot-shelved</code> only because Material 3 <code>tertiary</code> maps to them. No component uses them, and orange is never UI.') },
      { id: 'budget', title: 'Orchid budget', html: `<p>Since v0.2.1 the app sits on pure white (light) or neutral near-black (dark), with true grey containers, lines and fills. Orchid shows up only where it means something, so it reads as "this is the action" or "this is chosen".</p>` +
        b.table(['Orchid is allowed on', 'Everything else is ink on white'], [
          ['The one primary action and the active nav tab', 'App bars, headers and the Scan circle'],
          ['The active nav tab and the selected tab indicator', 'Cards, list rows and shelves'],
          ['Selected states: checked controls, selected chips, rows and segments', 'Banners, prompt and info cards (grey ground, Orchid action only)'],
          ['Badges and the Me dot', 'Empty-state grounds'],
          ['Links and text buttons', 'Chips at rest, fields, menus, dialogs'],
          ['Celebration moments (highlight, toast, sticker)', 'The "You" rank row']]) +
        b.note('Tag colours stay on Tags. Brand and marketing outputs keep their own look.') },
      { id: 'roles', title: 'Roles, light and dark', toc: 'Roles', html: `<p>Semantic roles carry meaning and swap per theme. Every component points at a role. Both themes are shown side by side whatever the theme switch says.</p>` +
        b.split((th) => roleList(th), { cls: 'stage--tight', style: 'align-items:stretch;padding:28px 0 4px' }) },
      { id: 'tags', title: 'Tag colours', html: `<p>Each person picks one for their Tag. They're the same in both themes, and a Tag is always colour + emoji + handle, so colour never carries identity alone.</p>` +
        b.stage(`<div style="display:flex;flex-wrap:wrap;gap:10px;justify-content:center">${D.contrast.tags.map((t) => ui.tag(t.id, '●', '@' + t.id)).join('')}</div>`) +
        b.table(['Tag', 'Background', 'Text', '#Contrast'], D.contrast.tags.map((t) => [`<code>${t.id}</code>`, b.sw(t.bg), b.sw(t.on), `<span class="num pass">${t.ratio.toFixed(2)}:1</span>`])) },
      { id: 'material', title: 'Material 3 mapping', toc: 'Material 3', html: `<p>The Flutter <code>ColorScheme</code> is built by hand from these tokens. Wallpaper dynamic colour is off (<code>dynamicColor: ${T.$meta.dynamicColor}</code>) so the brand stays the brand.</p>` +
        b.table(['ColorScheme', 'Light', 'Dark'], strip(T.semantic.material3.light).filter(([k]) => !/tertiary/i.test(k)).map(([k, v]) => [`<code>${k}</code>`, b.sw(R.semantic.material3.light[k]) + ` <span class="mute">${esc(ref(v).replace('primitive.color.', ''))}</span>`, b.sw(R.semantic.material3.dark[k])])) },
      { id: 'contrast', title: 'Contrast', html: `<p>Computed by <code>build.mjs</code> (${esc(D.contrast.method)}), not by eye. The build fails if any pair drops under its minimum. ${D.contrast.failures.length ? `<b>${D.contrast.failures.length} failing.</b>` : 'All pairs pass.'}</p>` +
        b.table(['Pair', 'Use', 'Min', '#Light', '#Dark'], D.contrast.themes.light.map((r) => {
          const d = D.contrast.themes.dark.find((x) => x.fg === r.fg && x.bg === r.bg) || {};
          const aa = (x) => `<span class="aa" style="background:${x.bgHex};color:${x.fgHex}">Aa</span>`;
          return [`<code>${r.fg}</code> on <code>${r.bg}</code>`, esc(r.use), `${r.min}:1`, `<span class="num">${aa(r)} ${r.ratio.toFixed(2)}</span>`, `<span class="num">${aa(d)} ${d.ratio.toFixed(2)}</span>`];
        })) + b.note('The lowest text pair is white on Orchid 500 at 4.64:1, so text on <code>brand</code> is always 14 sp or larger.') },
    ],
  });

  // ---------- Typography ----------
  const SAMPLES = { displayLarge: '#142', displayMedium: 'Thank you, @ade', displaySmall: 'Scan your first class', headlineLarge: 'Library', headlineMedium: 'Top contributors', headlineSmall: 'Send to a handle',
    titleLarge: 'MTH 101 past questions', titleMedium: 'Thank you, @tolu', titleSmall: 'This month', bodyLarge: 'Explore notes and past questions shared by students at any university.', bodyMedium: 'Your phone is full. Free up space and try again. Nothing was lost.',
    bodySmall: '2.1 MB · 18 pages', labelLarge: 'Add pages', labelMedium: 'Past questions', labelSmall: 'In review' };
  page({
    id: 'typography', group: G, title: 'Typography', keywords: 'type font inter inter display optical size opsz plix sans brand scale roles size line height tracking tabular numbers yoruba igbo hausa tone marks',
    lede: 'One app family, Inter, in fifteen roles (Inter, from 2026-11-08, Mikky). Sentence case everywhere, body never under 14, and every number in tabular figures.',
    sections: () => [
      { id: 'scale', title: 'Type scale', html: `<p>Live in Inter at real size, optical sizing on. Sizes are sp in Flutter and px on the web.</p>` +
        b.stage(`<div style="width:100%">${strip(R.semantic.type).filter(([k]) => k !== 'numeric').map(([k, t]) =>
          `<div class="typerow"><div class="typerow__meta"><b>${k}</b>${t.size} / ${t.line} · ${t.weight}${t.tracking ? ` · ${t.tracking} em` : ''}<br>${esc(t.use)}</div><div class="typerow__s plix-${kebab(k)}${/display|bodySmall/.test(k) ? ' plix-num' : ''}">${esc(SAMPLES[k] || k)}</div></div>`).join('')}</div>`, { cls: 'stage--left', style: 'padding:8px 24px' }) },
      { id: 'family', title: 'Inter', html: `<p><b>Inter, from 2026-11-08, Mikky.</b> Inter 4.1 by Rasmus Andersson (rsms/inter, OFL 1.1), self-hosted from the official release; no font service call. It's the only free face in the n007 coverage test that sets Yoruba, Igbo and Hausa in full with the tone marks in the right place: Plix Sans placed the Yoruba tone marks off-centre, and Schibsted Grotesk, Geist and Hanken Grotesk have no ɓ or ɗ.</p>
        <ul><li><b>Web:</b> one variable file (<code>fonts/InterVariable-latin.woff2</code>, opsz 14–32, weight 400–800) with Latin, Latin Extended A, B and Additional, IPA (ɓ ɗ), every combining mark (U+0300–036F) and ₦, so a letter and its tone mark always shape together. Cyrillic and Greek load from a second file only when a name uses them. <code>font-optical-sizing: auto</code> tightens titles from 20 px up.</li>
        <li><b>Flutter:</b> static Inter 400–800 for roles under 20 sp and Inter Display 600–800 from 20 sp (<code>PlixFont.display</code>), since Flutter doesn't pick an optical size on its own.</li>
        <li><b>Tracking:</b> −0.01 to −0.022 em from 20 up, 0 for titles, body and labels, +0.005 em at 11. Line heights are unchanged.</li>
        <li><b>Brand stays Plix Sans.</b> Posters, the guide, brand assets and share cards use <code>css/tokens-brand.css</code> (frozen) or <code>var(--plix-font-brand)</code>. The tokens split into <code>primitive.font.family.sans</code> (app) and <code>.brand</code>, and <code>semantic.type-brand</code> keeps the v0.2.4 brand tracking.</li></ul>` +
        b.stage(`<div style="display:grid;gap:8px;text-align:center"><div class="plix-headline-large">Ẹ̀kọ́ · Ọ̀ṣun · Ńgọ́zị · Ƙasim · Ɗanjuma</div><div class="plix-body-large">Adébáyọ̀ Ọláolúwa · Chụkwụ́emẹ́ka Ọ̀kọ̀nkwọ́ · Ɓala Ɗanƙano · ₦2,500</div></div>`) +
        b.table(['Weight', 'Token', 'Used by'], [['400', '<code>primitive.font.weight.regular</code>', 'Body'], ['500', '<code>medium</code>', 'labelSmall'], ['600', '<code>semibold</code>', 'Titles, labels'], ['700', '<code>bold</code>', 'Headlines, selected nav label, Scan'], ['800', '<code>extrabold</code>', 'Display']]) },
      { id: 'numbers', title: 'Numbers', html: `<p>Ranks, points, page counts and file sizes always use tabular figures so columns line up and numbers don't jump while they count.</p>` +
        b.split(() => `<div style="display:grid;gap:4px;font-size:var(--plix-type-title-medium-size);font-weight:600" class="plix-num"><span>#1 · 118 pts</span><span>#11 · 42 pts</span><span>#142 · 7 pts</span></div>`) +
        b.code([['Flutter', `Text('#142', style: PlixType.titleMedium.copyWith(fontFeatures: PlixType.tabular))`], ['CSS', `<span class="plix-title-medium plix-num">#142</span>`]]) },
      { id: 'rules', title: 'Rules', html: `<ul><li>Sentence case for every title, button and tab. No ALL CAPS (the only exception is the word DELETE typed on S63).</li>
        <li>Body text is 14 or larger. <code>labelSmall</code> (11) is for badges and counters only.</li>
        <li>Respect the system font scale. Rows grow at 1.3×; names never truncate.</li>
        <li>Use the role, not a size: <code>PlixType.titleMedium</code> or <code>.plix-title-medium</code>.</li></ul>` },
    ],
  });

  // ---------- Spacing ----------
  page({
    id: 'spacing', group: G, title: 'Spacing', keywords: 'space scale inset gap touch target padding grid',
    lede: 'A 4 dp scale with a few named roles. Screens inset 16, touch targets are 48, and lists end 100 dp clear of the floating nav and Scan.',
    sections: () => [
      { id: 'scale', title: 'Scale', html: b.stage(`<div class="bars">${strip(R.primitive.space).map(([k, v]) => `<div><span><code style="background:none;border:0;padding:0">--plix-space-${k}</code> · ${v}</span><i style="width:${Math.max(v * 3, 1)}px"></i></div>`).join('')}</div>`, { cls: 'stage--left' }) },
      { id: 'roles', title: 'Roles', html: b.table(['Token', 'CSS variable', '#Value', 'Points at'], strip(T.semantic.space).map(([k, v]) => [`<code>semantic.space.${k}</code>`, D.cssVars.includes(`--plix-${k}`) ? `<code>--plix-${k}</code>` : '<span class="mute">none</span>', `<span class="num">${R.semantic.space[k]} dp</span>`, typeof v === 'string' ? `<code>${ref(v)}</code>` : '<span class="mute">literal</span>'])) },
      { id: 'targets', title: 'Touch targets', html: `<p>Anything tappable gets a 48 dp target, even when it draws smaller. A 32 dp chip and a 28 dp Tag chip both sit in a 48 dp hit area.</p>` +
        b.stage(`<div style="display:flex;gap:24px;align-items:center;flex-wrap:wrap;justify-content:center">${[['chip', ui.chip('Past questions')], ['tag-chip', ui.tag('butter', '🌻', '@tolu')]].map(([n, h]) =>
          `<div style="display:grid;justify-items:center;gap:8px"><div style="min-height:var(--plix-touch-target);display:grid;place-items:center;padding:0 var(--plix-space-2);box-shadow:inset 0 0 0 1px var(--plix-primary);border-radius:var(--plix-radius-2xs)">${h}</div><span class="plix-body-small" style="color:var(--plix-ink-muted)">${n} · 48 dp target</span></div>`).join('')}</div>`) },
    ],
  });

  // ---------- Radius ----------
  const RAD_USE = { button: 'Every button (pill)', control: 'Square controls, not buttons', chip: 'Chips (32 tall)', field: 'Text fields', card: 'Cards', thumbnail: 'Page thumbnails', fab: 'Retired Scan pill (brand outputs only; Scan is now a full circle)', sheet: 'Sheet top corners', moment: 'Celebration moments, toast, dialog', snackbar: 'Snackbar', 'focus-ring': 'Focus ring ends' };
  page({
    id: 'radius', group: G, title: 'Radius', keywords: 'corner radius shape tag ratio sticker rounded',
    lede: 'Controls borrow the Tag corner from the logo: 0.32 × their height. Containers use 12, sheets and moments use the 22 dp sticker backing. Buttons are the one exception: every button and the Scan button is a pill (v0.1.2).',
    sections: () => [
      { id: 'roles', title: 'Roles', html: b.stage(`<div class="shapes">${strip(R.semantic.radius).filter(([k]) => !['tag-ratio', 'focus-ring'].includes(k)).map(([k, v]) =>
        `<div><i style="border-radius:${k === 'sheet' ? `var(--plix-radius-${k}) var(--plix-radius-${k}) 0 0` : `var(--plix-radius-${k})`}"></i><span><b>${k} · ${v}</b>${esc(RAD_USE[k] || '')}</span></div>`).join('')}</div>`) },
      { id: 'tag-ratio', title: 'The Tag ratio', html: `<p>A sticker-like control's corner is <code>${R.semantic.radius['tag-ratio']}</code> × its height (<code>PlixRadius.tag(height)</code>). That's where 9 on a 28 Tag chip comes from. Buttons left the Tag corner in v0.1.2: they are pills; chips, cards and sheets keep it.</p>` +
        b.stage(`<div style="display:flex;gap:20px;align-items:flex-end;flex-wrap:wrap;justify-content:center">${[22, 40, 64, 128].map((s) => ui.avatar('butter', '🌻', s, s >= 64 ? 'px-avatar--hero' : s >= 48 ? 'px-avatar--cut' : '')).join('')}</div>`) },
      { id: 'primitives', title: 'Primitives', html: b.table(['Token', '#Value'], strip(R.primitive.radius).map(([k, v]) => [`<code>--plix-radius-${k}</code>`, `<span class="num">${v} dp</span>`])) },
    ],
  });

  // ---------- Elevation ----------
  const E = R.semantic.elevation;
  page({
    id: 'elevation', group: G, title: 'Elevation', keywords: 'shadow depth surface tone scrim sticker level',
    lede: 'Depth is tone first. Only things that float get a shadow. Most use the flat sticker offset. The filled button uses lift, the one soft shadow; the nav capsule and Scan circle have their own soft shadow. No glow.',
    sections: () => [
      { id: 'levels', title: 'Levels', html: b.split(() => `<div class="elev">
          <div>level 0<small>${esc(E.level0.use)}</small></div>
          <div style="box-shadow:inset 0 0 0 1px var(--plix-line)">level 1<small>${esc(E.level1.use)}</small></div>
          <div style="background:var(--plix-brand);color:var(--plix-on-brand);box-shadow:var(--plix-elevation-2)">level 2<small>${esc(E.level2.use)}</small></div>
          <div style="background:var(--plix-primary);color:var(--plix-on-primary);box-shadow:var(--plix-elevation-lift-rest)">lift<small>${esc(E.lift.use)}</small></div>
          <div style="background:var(--plix-surface-container-low);border-radius:var(--plix-radius-sheet) var(--plix-radius-sheet) 0 0">level 3<small>${esc(E.level3.use)}</small></div>
          <div style="background:var(--plix-sticker-backing);box-shadow:var(--plix-elevation-sticker)">sticker hero<small>${esc(E['sticker-hero'].use)}</small></div></div>`, { style: 'background:var(--plix-background)' }) },
      { id: 'tokens', title: 'Tokens', html: b.table(['Level', 'Shadow', 'CSS variable'], strip(E).map(([k, v]) => [`<code>${k}</code>`, k === 'lift' ? `key <code>${v.key.color}</code> + ambient <code>${v.ambient.color}</code> + 1 dp top light; rest, hover and press, with light and dark opacities` : typeof v.shadow === 'object' ? `x ${v.shadow.x}, y ${v.shadow.y}, blur ${v.shadow.blur}, <code>${v.shadow.color}</code>` : `none${v.border ? ` (1 dp <code>${v.border}</code>)` : ''}${v['scrim-opacity'] ? ` + scrim ${v['scrim-opacity']}` : ''}`,
        k === 'lift' ? '<code>--plix-elevation-lift-rest</code><br><code>--plix-elevation-lift-hover</code><br><code>--plix-elevation-lift-press</code>' : k === 'level2' ? '<code>--plix-elevation-2</code>' : k === 'sticker-hero' ? '<code>--plix-elevation-sticker</code>' : '<span class="mute">none</span>'])) +
        b.note('Flutter: Material elevation is 0 everywhere and <code>surfaceTintColor</code> is transparent. Sheets use tone plus a 32% scrim. Lift is <code>PlixTheme.liftShadow(PlixLiftState.rest)</code>; <code>BoxShadow</code> has no inset, so the <code>PlixLift</code> widget paints the 1 dp top light.') },
    ],
  });

  // ---------- Iconography (v0.2.2: Phosphor, icons.md §4) ----------
  const PHM = R.primitive.icon.phosphor;
  const NAVP = [['navLibrary', 'Library'], ['navExplore', 'Explore'], ['navRank', 'Leaderboard'], ['navMe', 'Me (guest)']];
  const has = (k) => !!(D.icons.ph && D.icons.ph[k]);
  page({
    id: 'iconography', group: G, title: 'Iconography', keywords: 'icons phosphor regular fill nav glyph tab icon library hugeicons retired',
    badge: 'v0.2.2',
    lede: 'Phosphor (MIT) is the app\'s icon library: Regular at rest and Fill for active and selected. Glyphs are drawn at 24 dp in currentColor and tinted by a role, never a hex.',
    meta: '<span><b>Spec</b> <code>brand/foundations/icons.md</code> §4</span><span><b>Tokens</b> <code>primitive.icon.phosphor</code></span><span><b>Web</b> <code>06_Mobile_App/UI_Screens/_shared/icons.js</code></span><span><b>Flutter</b> <code>PlixIcons</code> (<code>phosphor_flutter</code>)</span>',
    sections: () => [
      { id: 'nav', title: 'Navigation pairs', toc: 'Nav pairs', html: `<p>Regular at rest, Fill when the tab is active. On the active tab the Fill glyph is Orchid (<code>nav-active</code>) on the G1 lens. The glyph change is what carries selection, so there's no pill and no label.</p>` +
        b.split(() => `<div class="icongrid">${NAVP.map(([k, l]) => `<div><span class="pair"><span style="color:var(--plix-nav-icon)">${ph(k)}</span><span style="color:var(--plix-nav-active)">${ph(k + 'Fill')}</span></span>${l}<br><code>${PHM.map[k]}</code></div>`).join('')}` +
          `<div><span class="pair"><span>${ph('scan')}</span></span>Scan<br><code>scan</code></div><div><span class="pair"><span>${ph('stack')}</span></span>Add pages<br><code>file-plus</code></div></div>`) +
        b.note('Signed in, the Me tab shows the person\'s Tag (a 24 dp avatar), not the glyph. Scan always uses the Regular glyph in ink on its white circle.') },
      { id: 'keys', title: 'Icon keys', toc: 'Keys', html: `<p>The keys every screen uses (icons.md §4). The same key works in the web build (<code>PlixIcons.search</code>) and in Flutter (<code>PlixIcons.search</code>, from <code>phosphor_flutter</code>). Add <code>Fill</code> for the selected weight. ${Object.keys(PHM.map).filter((k) => !k.startsWith('nav')).length} keys.</p>` +
        b.stage(`<div class="icongrid">${Object.entries(PHM.map).filter(([k]) => !k.startsWith('nav')).map(([k, n]) => `<div>${has(k) ? ph(k) : '<span class="mute">(no web glyph yet)</span>'}<span><b style="color:var(--plix-ink)">${k}</b><br><code>${n}</code></span></div>`).join('')}</div>`) },
      { id: 'rules', title: 'Rules', html: `<ul>
        <li>Two weights only: <b>Regular</b> at rest, <b>Fill</b> for active and selected. The exception is <code>tick</code>, which stays Regular when selected, because Phosphor's check Fill is a filled box and reads as a checkbox.</li>
        <li>24 dp by default (<code>--plix-icon-lg</code>, <code>PlixIcon.lg</code>), 16 dp at the smallest. Touch targets stay 48 dp.</li>
        <li>Glyphs use <code>currentColor</code>: rest in <code>ink</code> or <code>ink-muted</code>, active nav in <code>nav-active</code>, selected in <code>primary</code>. Never colour alone.</li>
        <li>Icon-only buttons always carry a name (aria-label / Semantics / tooltip).</li>
        <li>No locks for not-yet-earned icons ("unlock" is banned), and no fire, trophies, medals, crowns, stars or sparkles.</li>
        <li>Official marks stay official: the Google "G" on sign-in and the Google Play badge come from Google's own files.</li></ul>` },
      { id: 'tokens', title: 'Tokens', html: b.tokens('icon') + b.code([['Flutter', `// v0.2.2: Phosphor via PlixIcons (generated from primitive.icon.phosphor.map)
plixGlyph(PlixIcons.search, PlixTheme.of(context).inkMuted);            // Regular, 24 dp, decorative
Icon(PlixIcons.navLibraryFill, color: PlixTheme.of(context).navActive);  // Fill for the active tab
IconButton(tooltip: 'More options', onPressed: open, icon: plixGlyph(PlixIcons.more, px.inkMuted));`], ['HTML', `<!-- web: the Phosphor 2.1.1 SVG paths (fill="currentColor", 256 viewBox) from _shared/icons.js -->
<svg aria-hidden="true" focusable="false" viewBox="0 0 256 256" fill="currentColor">…magnifying-glass…</svg>`], ['CSS', `.my-icon { width: var(--plix-icon-lg); height: var(--plix-icon-lg); color: var(--plix-ink-muted); }`]]) +
        b.note('Credit (MIT, required on the in-app Licences page and in the brand guide): "Icons by Phosphor Icons (phosphoricons.com), MIT License, © 2023 Phosphor Icons."') },
      { id: 'history', title: 'History', html: `<p>Until 2026-11-06 the app used Hugeicons (free, MIT, 1.75 stroke), six custom Plix icons and an outline/filled nav set. Mikky picked Phosphor on the nav rounds, so Hugeicons is retired for the app. The custom icons stay available to the brand guide and print until they are redrawn in Phosphor's weight. The old sheet is still at <a href="../../../brand/foundations/icons/index.html">Icon system</a>.</p>` +
        b.stage(`<div class="icongrid">${Object.keys(D.icons.custom).map((k) => `<div style="opacity:.7">${cu(k)}<span>${k} <span class="mute">(retired)</span></span></div>`).join('')}</div>`) },
    ],
  });

  // ---------- Illustration ----------
  const SAMPLES_ART = [['s10-empty-library', 'S10 Library empty', 'Spot 240'], ['s31-no-results', 'S31 No results', 'Spot 200'], ['s41-live', 'S41 Published, live', 'Spot 200'],
    ['t3-helped', 'Tier 3: helped 5 students', 'Hero 280'], ['t4-top10', 'Tier 4: top 10', 'Hero 312'], ['s06-tag-peel', 'S06 Create your Tag', 'Hero 280']];
  page({
    id: 'illustration', group: G, title: 'Illustration', keywords: 'art sticker book 05b illustrations empty hero spot micro',
    lede: 'The Sticker book: flat die-cut student objects with a white cut edge, a slight tilt and a flat offset shadow. The person\'s Tag is the hero of every moment it appears in.',
    meta: '<span><b>Full set</b> <a href="../../../../05b_Illustration/gallery.html">05b illustration gallery</a></span><span><b>Spec</b> <code>05b_Illustration/style.md</code></span>',
    sections: () => [
      { id: 'samples', title: 'Samples', html: `<p>Six pieces from the production set. Each has a light and a dark file; the theme switch picks one.</p><div class="artgrid">${SAMPLES_ART.map(([id, t, s]) =>
        `<figure>${b.stage(art(id, t))}<figcaption>${esc(t)}<span><code>${id}</code> · ${s} dp</span></figcaption></figure>`).join('')}</div>` },
      { id: 'tiers', title: 'Sizes', html: b.table(['Tier', 'Where', 'Size', 'Build'], [
        ['Hero', 'Celebration (big, huge), Tag creation, onboarding', '280–312 dp', '3–7 stickers + the Tag'],
        ['Spot', 'Empty states, permission asks, errors', '160–240 dp', '2–3 stickers'],
        ['Micro', 'Toasts, earned icons, marks', '24–48 dp', 'One sticker, no backing sheet'],
      ]) + b.note('From <code>05b_Illustration/style.md</code>. Files are named by screen ID in <code>05b_Illustration/svg/</code>, with <code>-dark</code> twins.') },
      { id: 'rules', title: 'Rules', html: `<ul><li>Use the real 05b file for the screen ID. Never draw a one-off.</li><li>No gradients, glows, blur or sparkles. No stock or generated art.</li>
        <li>The squirrel mascot is shelved. Don't draw or place it.</li><li>Illustrations are decorative: give them empty <code>alt</code> when the copy already says it.</li></ul>` },
    ],
  });

  // ---------- Motion ----------
  page({
    id: 'motion', group: G, title: 'Motion', keywords: 'animation easing duration curve reduced motion settle sheet transition',
    lede: 'Calm until it matters. Only state changes move, there are no entrance animations on content, and only the Tag and stickers overshoot.',
    sections: () => [
      { id: 'tokens', title: 'Motion tokens', toc: 'Tokens', html: `<p>Press play to run each token at its real duration and curve.</p><div class="toolbar"><button type="button" class="dbtn" id="mo-all">Play all</button><button type="button" class="dbtn" id="mo-reduce" aria-pressed="${reduceMotion()}">Preview Remove animations</button><span id="mo-note">${reduceMotion() ? 'Your system asks for reduced motion, so demos cross-fade.' : ''}</span></div>` +
        `<div class="mo px-surface">${strip(R.semantic.motion).map(([k, m]) => `<div class="mo__row"><div><b>${k}</b><span>${m.duration} ms · ${easeName(m.easing)}<br>${esc(m.use)}</span></div>` +
          `<div class="mo__track"><span class="mo__dot ${k === 'sticker-settle' ? 'is-tag' : ''}" data-k="${k}">${k === 'sticker-settle' ? '🌻' : ''}</span></div><button type="button" class="dbtn mo__play" data-k="${k}" aria-label="Play ${k}">Play</button></div>`).join('')}</div>` },
      { id: 'curves', title: 'Curves', html: b.table(['Easing', 'Cubic bezier', 'Shape'], strip(R.primitive.easing).map(([k, c]) => [`<code>${k}</code>`, `<code>${c.join(', ')}</code>`,
        `<svg class="curve" viewBox="-8 -48 116 156" aria-hidden="true"><path class="axis" d="M0 100H100M0 0V100"/><path d="M0 100 C ${c[0] * 100} ${100 - c[1] * 100}, ${c[2] * 100} ${100 - c[3] * 100}, 100 0"/></svg>`])) +
        b.note(`Sticker settle in Flutter is a spring: mass ${R.primitive.spring.settle.mass}, stiffness ${R.primitive.spring.settle.stiffness}, damping ${R.primitive.spring.settle.damping} (<code>PlixMotion.settleSpring</code>). CSS uses the settle curve.`) },
      { id: 'reduced', title: 'Reduced motion', html: `<p>With Android's Remove animations (or <code>prefers-reduced-motion</code> on the web) every transition becomes a ${R.semantic.motion.reduced.duration} ms linear cross-fade, highlights become a static tint, and celebrations show their final frame. <code>css/tokens.css</code> does this automatically; in Flutter wrap every spec in <code>PlixMotion.of</code>.</p>` +
        b.code([['Flutter', `final spec = PlixMotion.of(PlixMotion.sheetEnter, reduce: MediaQuery.disableAnimationsOf(context));
AnimatedContainer(duration: spec.duration, curve: spec.curve, ...);`], ['CSS', `.thing { transition: transform var(--plix-motion-sheet-enter-duration) var(--plix-motion-sheet-enter-easing); }`]]) },
    ],
    after(root) {
      let forced = false;
      const play = (k) => {
        const m = R.semantic.motion[k];
        const dot = root.querySelector(`.mo__dot[data-k="${k}"]`);
        const track = dot.parentNode;
        const reduce = forced || reduceMotion();
        const dist = track.clientWidth - 40;
        const rot = k === 'sticker-settle' ? ' rotate(var(--plix-tag-tilt))' : '';
        dot.style.transition = 'none'; dot.style.transform = 'translateX(0)' + rot; dot.style.opacity = '1';
        void dot.offsetWidth;
        if (reduce) {
          const rm = R.semantic.motion.reduced;
          dot.style.transition = `opacity ${rm.duration}ms linear`; dot.style.opacity = '0';
          setTimeout(() => { dot.style.transition = 'none'; dot.style.transform = `translateX(${dist}px)` + rot; void dot.offsetWidth; dot.style.transition = `opacity ${rm.duration}ms linear`; dot.style.opacity = '1'; }, rm.duration);
          return;
        }
        dot.style.transition = `transform ${m.duration}ms cubic-bezier(${m.easing.join(',')})`;
        dot.style.transform = `translateX(${dist}px)` + rot;
      };
      root.querySelectorAll('.mo__play').forEach((btn) => btn.addEventListener('click', () => play(btn.dataset.k)));
      root.querySelector('#mo-all').addEventListener('click', () => root.querySelectorAll('.mo__play').forEach((x) => play(x.dataset.k)));
      const rb = root.querySelector('#mo-reduce');
      rb.addEventListener('click', () => { forced = !forced; rb.setAttribute('aria-pressed', String(forced || reduceMotion())); root.querySelector('#mo-note').textContent = forced ? 'Demos now cross-fade in 150 ms, as with Remove animations.' : ''; });
    },
  });

  // ---------- Haptics ----------
  const HP = T.semantic.haptic;
  page({
    id: 'haptics', group: G, title: 'Haptics', keywords: 'vibration haptic feedback light tick celebration',
    lede: 'Light only, and only when something real lands. Nothing on taps, errors or tab switches, and every haptic follows the system setting.',
    sections: () => [
      { id: 'tokens', title: 'Tokens', html: b.table(['Moment', 'Token', 'Flutter', 'Android'], strip(R.semantic.haptic).map(([k, v]) => [`<code>${k}</code>`, `<code>${ref(HP[k]).replace('primitive.haptic.', '')}</code>`,
        v.flutter ? `<code>${esc(v.flutter)}</code>` : '<span class="mute">none</span>', v.android ? `<code>${esc(v.android)}</code>` : '<span class="mute">none</span>'])) + b.note(esc(T.semantic.haptic.$note)) },
      { id: 'where', title: 'Where they fire', toc: 'Where', html: b.table(['When', 'Haptic'], [['Pages land in a document (tier 1)', '<code>page-added</code>: light'], ['A page snaps into a new slot while reordering', '<code>reorder-slot</code>: tick'],
        ['The Tag sticks on a published resource (tier 2)', '<code>published</code>: light'], ['A tier 3 moment lands', '<code>celebration-land</code>: light'], ['A tier 4 moment: the Tag lands, then 120 ms later', '<code>celebration-huge</code>: light × 2']]) },
      { id: 'code', title: 'Code', html: b.code([['Flutter', `import 'package:plix_design_system/plix_design_system.dart';

await plixHaptic(PlixHaptics.pageAdded);        // light
await plixHaptic(PlixCelebrations.huge.haptic); // light, then light 120 ms later`]], 'From <code>flutter/lib/src/generated/plix_celebration.g.dart</code>') },
    ],
  });
})();

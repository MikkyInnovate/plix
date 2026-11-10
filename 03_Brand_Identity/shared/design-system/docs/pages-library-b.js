/* Components v0.2.0 (part b): Checkbox and radio, Switch, Banner and prompt card, Nav badge and dot, Progress, Loading.
   Same nine-section template as pages-components.js. Previews use only css/components.css classes and --plix-* variables. */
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
  const A = (on, k) => (on ? ` data-anat="${k}"` : '');
  const fs130 = (html) => `<div class="plix-font-scale-130" style="width:100%;display:flex;justify-content:center">${html}</div>`;
  let uid = 0;
  const nid = (p) => `${p}${++uid}`;

  // ===================== Checkbox and radio =====================
  const check = (label, o = {}) => {
    const radio = !!o.radio;
    const cls = ['px-check', o.top ? 'px-check--top' : '', o.cls || ''].join(' ').trim();
    return `<label class="${cls}"${A(o.anat, 1)}><input type="${radio ? 'radio' : 'checkbox'}" class="px-check__input"${o.name ? ` name="${o.name}"` : ''}${o.checked ? ' checked' : ''}${o.disabled ? ' disabled' : ''}${o.error ? ' aria-invalid="true"' : ''}${o.helper ? ` aria-describedby="${o.hid = nid('h')}"` : ''}>` +
      `<span class="px-check__box${radio ? ' px-check__box--radio' : ''}"${A(o.anat, 2)}>${radio ? '' : hz('Tick02')}</span>` +
      `<span class="px-check__text"><span${A(o.anat, 3)}>${esc(label)}</span>${o.helper ? `<span class="px-check__helper" id="${o.hid}"${A(o.anat, 4)}>${esc(o.helper)}</span>` : ''}</span></label>`;
  };
  const group = (legend, items, o = {}) => {
    const name = nid('g');
    return `<fieldset style="border:0;margin:0;padding:0;min-width:0;width:100%;max-width:${o.w || 340}px"${o.radio ? ' role="radiogroup"' : ''}><legend class="plix-title-small" style="padding:0;margin-bottom:var(--plix-space-2);color:var(--plix-ink-muted)">${esc(legend)}</legend>` +
      items.map((it, i) => check(it.label, { radio: o.radio, name, checked: it.checked, helper: it.helper, disabled: it.disabled, top: it.helper && o.top })).join('') + '</fieldset>';
  };
  const S21 = () => group('Save to', [{ label: 'Add to MTH 101 notes', checked: true }, { label: 'New document' }], { radio: true });
  const S34 = () => group('Report this resource', ['Wrong or misleading', 'Copyright, or it\'s being sold', 'Unsafe or offensive', 'Duplicate or spam', 'Something else'].map((l, i) => ({ label: l, checked: i === 1 })), { radio: true });
  const S62W = () => group('Who can send me files', [{ label: 'Anyone with Requests', checked: true }, { label: 'Only people I\'ve accepted' }, { label: 'No one' }], { radio: true });
  const S40 = (o = {}) => check('I made this, or I have the right to share it.', { checked: o.checked, cls: o.cls || '', error: o.error, helper: o.helper, top: true, anat: o.anat });

  comp({
    id: 'checkbox-radio', title: 'Checkbox and radio', keywords: 'checkbox radio tick selection choice option rights confirm report reasons who can send form',
    lede: 'A checkbox is a yes you give on purpose, like the rights tick before publishing. A radio picks one option from a short list. Both sit in 48 dp rows, and selected always means fill, border and a tick or dot.',
    meta: meta('<code>component.checkbox</code>, <code>component.radio</code>', '<code>.px-check</code>', '<code>PlixCheckboxRow</code>, <code>PlixRadioRow</code> (theme <code>checkboxTheme</code>, <code>radioTheme</code>)'),
    preview: b.stage(col(S21() + `<div style="height:var(--plix-space-4)"></div>` + S40({ checked: true }))) + b.note('Examples: S21 save target and the S40 rights tick. Copy from voice-and-tone §4.3 and §4.7.'),
    variants: b.variants([
      { demo: col(S40()), name: 'Confirmation checkbox', desc: 'S40. One tick that the person sets on purpose. "Publish" stays disabled until it is set. Never pre-ticked.' },
      { demo: col(S21()), name: 'Radio: two choices', desc: 'S21. "Add to MTH 101 notes" is preselected (the most recent document, ex.), "New document" is the other.' },
      { demo: col(S34()), name: 'Radio list', desc: 'S34 report reasons and A01. Up to five rows, then a note field below. Nothing preselected when the choice is a judgement.' },
      { demo: col(S62W()), name: 'Setting', desc: 'S62 "Who can send me files". The current setting is selected.' },
    ], { wide: true }),
    states: `<h3>Checkbox</h3>` + b.states([
      ...S.map((c, i) => [check('Text mode', { cls: c }), SL[i]]),
      [check('Text mode', { checked: true }), 'Checked'], [check('Text mode', { checked: true, cls: 'is-focus' }), 'Checked focus'],
      [check('Text mode', { disabled: true }), 'Disabled'], [check('Text mode', { checked: true, disabled: true }), 'Checked disabled'],
    ]) + `<h3>Radio</h3>` + b.states([
      ...S.map((c, i) => [check('No one', { radio: true, name: nid('s'), cls: c }), SL[i]]),
      [check('No one', { radio: true, name: nid('s'), checked: true }), 'Selected'], [check('No one', { radio: true, name: nid('s'), disabled: true }), 'Disabled'],
      [check('No one', { radio: true, name: nid('s'), checked: true, disabled: true }), 'Selected disabled'],
    ]) + `<h3>Error and helper</h3>` + b.states([
      [S40({ cls: 'is-error', error: true, helper: 'Tick this to publish.' }), 'Error (helper ex.)'],
      [S40({ checked: true, helper: 'You can make it private again any time.' }), 'Checked with helper'],
    ], { wide: true }) + `<h3>Light and dark</h3>` + b.split(() => col(S21())) +
      `<h3>1.3× text</h3>` + b.stage(fs130(col(S40({ checked: true, helper: 'Publishing shares a snapshot. Later changes stay private.' }) + S62W()))) +
      b.note('Hover, focus and pressed are a 40 dp halo in <code>primary</code> at 8%, 10% and 10%. Focus also draws the 2 dp ring around the box. Tick the boxes in the preview to see the real states.'),
    anatomy: b.anatomy(S40({ checked: true, anat: true, helper: 'You can make it private again any time.' }), [
      ['Row', '48 dp tall; the whole row is the tap target (<code>touch-target</code>).'], ['Box', '20 dp, Tag corner 6, 2 dp <code>field-border</code>. Checked: <code>primary</code> fill + border + white <code>Tick02</code>. Radio: round, <code>primary</code> ring + 10 dp dot.'],
      ['Label', '<code>bodyLarge</code> in <code>ink</code>. Wraps; never truncated.'], ['Helper', 'Optional <code>bodySmall</code> in <code>ink-muted</code>; <code>error</code> when something is missing.']], { w: 340 }),
    usage: b.usage(['A checkbox for a single, deliberate yes: the S40 rights tick.', 'A checkbox list when several options can be on at once.', 'Radios for one choice from 2 to 5 visible options: S21, S34, S62, S63.'],
      ['A setting that takes effect at once. Use a switch.', 'More than 5 options. Use a dropdown field.', 'Filters on a results list. Use filter chips.', 'Two radios that mean yes and no. Use a checkbox.']),
    dodont: b.dodont([
      [[col(S40()), 'Leave the rights tick empty. The person sets it.'], [col(S40({ checked: true })), 'A pre-ticked confirmation is a confirmation nobody gave.']],
      [[col(S21()), 'Round radios for one choice.'], [col(group('Save to', [{ label: 'Add to MTH 101 notes', checked: true }, { label: 'New document' }])), 'Square boxes read as "pick any", so people tick both.']],
    ]),
    tokens: '<h3>Checkbox</h3>' + b.tokens('checkbox') + '<h3>Radio</h3>' + b.tokens('radio'),
    a11y: a11y(['Every control is a real <code>input</code> inside its <code>label</code>, so tapping the words toggles it and TalkBack reads "checkbox, not checked" or "radio button, 1 of 3".',
      'Radios sit in a <code>fieldset</code> with a <code>legend</code> (the question), so the group is announced once.', 'The visible box is 20 dp, the target is 48 dp.',
      'Errors set <code>aria-invalid</code> and link the helper with <code>aria-describedby</code>; the words say what to do, colour only repeats it.', 'At 1.3× text the label wraps and the box stays on the first line (<code>.px-check--top</code>).'],
      [['field-border', 'surface'], ['field-border', 'background'], ['primary', 'surface'], ['on-primary', 'primary'], ['error', 'surface']]),
    code: b.code([['Flutter', `// Colours, the Tag-corner box and the 48 dp target come from checkboxTheme / radioTheme.
PlixCheckboxRow(
  label: 'I made this, or I have the right to share it.',
  value: rightsTicked,
  onChanged: (v) => setState(() => rightsTicked = v),
  errorText: showError ? 'Tick this to publish.' : null, // example copy
);

for (final o in WhoCanSend.values)
  PlixRadioRow<WhoCanSend>(
    label: o.label, // 'Anyone with Requests' · "Only people I've accepted" · 'No one'
    value: o,
    groupValue: whoCanSend,
    onChanged: (v) => setState(() => whoCanSend = v),
  );`], ['HTML', `<label class="px-check px-check--top">
  <input type="checkbox" class="px-check__input">
  <span class="px-check__box"><svg>…Tick02…</svg></span>
  <span class="px-check__text"><span>I made this, or I have the right to share it.</span></span>
</label>

<fieldset role="radiogroup"><legend>Save to</legend>
  <label class="px-check"><input type="radio" class="px-check__input" name="to" checked>
    <span class="px-check__box px-check__box--radio"></span><span class="px-check__text"><span>Add to MTH 101 notes</span></span></label>
</fieldset>`]]),
  });

  // ===================== Switch =====================
  const sw = (o = {}) => `<span class="px-switch ${o.cls || ''}"${A(o.anat, 1)}><input type="checkbox" role="switch" class="px-switch__input"${o.label ? ` aria-label="${esc(o.label)}"` : ''}${o.on ? ' checked' : ''}${o.disabled ? ' disabled' : ''}>` +
    `<span class="px-switch__track"${A(o.anat, 2)}></span><span class="px-switch__thumb"${A(o.anat, 3)}>${withAnat(hz('Tick02'), o.anat ? 4 : 0)}</span></span>`;
  const setSw = (label, o = {}) => `<label class="px-set"${o.anat ? ' data-anat="5" data-ax="0.2"' : ''}><span class="px-set__text"><span class="px-set__label">${esc(label)}</span>${o.helper ? `<span class="px-set__helper">${esc(o.helper)}</span>` : ''}</span><span class="px-set__end">${sw({ on: o.on, disabled: o.disabled, cls: o.cls })}</span></label>`;
  const S62SW = () => `<div class="px-list px-list--divided" style="width:100%;max-width:360px;border-radius:var(--plix-radius-card);overflow:hidden">${setSw('Wi-Fi-only backup', { on: true })}${setSw('Text mode as default')}</div>`;
  comp({
    id: 'switch', title: 'Switch', keywords: 'switch toggle on off setting wifi backup text mode notifications',
    lede: 'A switch turns a setting on or off, and it takes effect at once. The track has the Tag corner and the thumb is a small Tag that grows when it is on: the one place a control quotes the sticker.',
    meta: meta('<code>component.switch</code>', '<code>.px-switch</code>', '<code>PlixSwitch</code>, <code>PlixSwitchRow</code> (theme <code>switchTheme</code> as a fallback)'),
    preview: b.stage(S62SW()) + b.note('Example: S62 Settings (Feature_Specifications.md, S62).'),
    variants: b.variants([
      { demo: row(sw({ label: 'Example' }) + sw({ on: true, label: 'Example' })), name: 'Switch alone', desc: 'Off: a 16 dp thumb in <code>field-border</code> on <code>surface-container-high</code> with a 2 dp outline. On: a 24 dp white thumb with a tick on the <code>primary</code> track.' },
      { demo: col(setSw('Wi-Fi-only backup', { on: true })), name: 'In a settings row', desc: 'The usual home. The whole row toggles it; the label says what is on, never "Enable X".' },
      { demo: col(setSw('Text mode as default', { helper: 'Smaller, high-contrast pages.' })), name: 'With helper', desc: 'One short line when the label alone is unclear. Copy from voice-and-tone §4.3.' },
    ], { wide: true }),
    states: b.states([
      ...S.map((c, i) => [sw({ cls: c, label: 'Off ' + SL[i] }), 'Off · ' + SL[i]]),
      ...S.map((c, i) => [sw({ on: true, cls: c, label: 'On ' + SL[i] }), 'On · ' + SL[i]]),
      [sw({ disabled: true, label: 'Disabled' }), 'Off · Disabled'], [sw({ on: true, disabled: true, label: 'Disabled' }), 'On · Disabled'],
    ]) + `<h3>Light and dark</h3>` + b.split(() => S62SW()) + `<h3>1.3× text</h3>` + b.stage(fs130(S62SW())) +
      b.note('The thumb moves, grows from 16 to 24 dp and changes corner in 200 ms (<code>state-change</code>). With Remove animations on it cross-fades in 150 ms. Hover, focus and pressed are a halo on the thumb in <code>ink</code>; focus also rings the track.'),
    anatomy: b.anatomy(`<div style="display:flex;justify-content:center;padding:var(--plix-space-4)">${sw({ on: true, anat: true })}</div>`, [
      ['Control', '52 × 32 dp inside a 48 dp target.'], ['Track', 'Tag corner (<code>radius.md</code> 10). Off: <code>surface-container-high</code> + 2 dp <code>field-border</code>. On: <code>primary</code>.'],
      ['Thumb', 'A small Tag: 16 dp, corner 4, in <code>field-border</code> when off; 24 dp, corner 8, in <code>on-primary</code> when on.'], ['Tick', '16 dp <code>Tick02</code> in <code>primary</code>, only when on, so state never relies on position or colour alone.']], { w: 200 }),
    usage: b.usage(['A setting that takes effect straight away: Wi-Fi-only backup, Text mode as default, notification switches (S62).'],
      ['A choice that needs a Save or Publish button. Use a checkbox.', 'Picking one of several options. Use radios or a segmented control.', 'Actions like "Back up now". Use a button.']),
    dodont: b.dodont([
      [[col(setSw('Wi-Fi-only backup', { on: true })), 'Name the setting. The switch says on or off.'], [col(setSw('Enable Wi-Fi-only backup', { on: true })), '"Enable" doubles the meaning and reads wrong when it is on.']],
      [[col(setSw('Text mode as default')), 'Change it the moment it is tapped.'], [col(setSw('Text mode as default', { on: true }) + `<div style="display:flex;justify-content:flex-end;padding:var(--plix-space-4)">${ui.btn('filled', 'Save')}</div>`), 'A switch with a Save button. If it needs saving, use a checkbox.']],
    ]),
    tokens: b.tokens('switch'),
    a11y: a11y(['A real <code>input type="checkbox" role="switch"</code>: TalkBack reads "Wi-Fi-only backup, switch, on".', 'Inside a settings row the row label names it; alone it needs <code>aria-label</code>.',
      'On is shown three ways: the track fills, the thumb grows and moves, and the tick appears.', 'The 52 × 32 control sits in a 48 dp target.', 'Disabled keeps its state visible at 38% and says why nearby, for example offline.'],
      [['field-border', 'surface-container-high'], ['field-border', 'surface'], ['primary', 'surface'], ['on-primary', 'primary'], ['ink', 'surface']]),
    code: b.code([['Flutter', `// PlixSwitch paints the Tag-cornered track and the Tag-shaped thumb (Material's Switch can't).
PlixSwitchRow(
  label: 'Wi-Fi-only backup',
  value: wifiOnly,
  onChanged: (v) => setState(() => wifiOnly = v),
);

PlixSwitch(value: textMode, onChanged: (v) => setTextMode(v), semanticLabel: 'Text mode as default');`], ['HTML', `<label class="px-set">
  <span class="px-set__text"><span class="px-set__label">Wi-Fi-only backup</span></span>
  <span class="px-set__end">
    <span class="px-switch">
      <input type="checkbox" role="switch" class="px-switch__input" checked>
      <span class="px-switch__track"></span>
      <span class="px-switch__thumb"><svg>…Tick02…</svg></span>
    </span>
  </span>
</label>`]]),
  });

  // ===================== Banner and prompt card =====================
  const OFF = 'Offline: your documents and downloads still work.';
  const offline = (o = {}) => `<div class="px-banner px-banner--offline" role="status"${A(o.anat, 1)}>${withAnat(hz('WifiOff01'), o.anat ? 2 : 0)}<span class="px-banner__msg"${A(o.anat, 3)}>${OFF}</span></div>`;
  const errBanner = (o = {}) => `<div class="px-banner px-banner--error" role="alert"${A(o.anat, 1)}>${hz('AlertCircle')}<span class="px-banner__msg">${esc(o.msg || "We couldn't do that. Try again.")}</span>${ui.btn('text', 'Retry', { loading: !!o.loading, cls: o.cls || '' })}</div>`;
  const prompt = (id, title, text, action, o = {}) => `<div class="px-prompt"${A(o.anat, 1)}>${art(id, '', o.anat ? 'data-anat="2"' : '')}<div class="px-prompt__body"><p class="px-prompt__title"${A(o.anat, 3)}>${esc(title)}</p>${text ? `<p class="px-prompt__text">${esc(text)}</p>` : ''}` +
    `<div class="px-prompt__actions"${A(o.anat, 4)}>${ui.btn('text', action, { cls: o.cls || '' })}</div></div><button type="button" class="px-iconbtn px-sl px-focusable" aria-label="Dismiss"${A(o.anat, 5)}>${hz('Cancel01')}</button></div>`;
  const P_BACKUP = (o) => prompt('s10-backup-offer', 'Sign in to back up.', 'Your documents stay private.', 'Back up', o);
  const P_PICKS = (o) => prompt('s30-finish-picks', 'Finish your picks to see better matches.', '', 'Continue', o);
  const P_S50 = (o) => prompt('s50-guest', 'Share your notes to join the thank-you wall.', '', 'Share notes', o);
  const P_S60 = (o) => prompt('s60-guest-card', 'Sign in to publish.', 'Your notes go live under your Tag.', 'Sign in', o);
  comp({
    id: 'banner', title: 'Banner and prompt card', keywords: 'banner offline connection error retry prompt card offer guest sign in backup finish picks dismiss',
    lede: 'A banner says something about the whole screen: offline, or an error to retry. A prompt card makes one quiet offer, with 05b art and a way to say no. The offline banner is never red: being offline is normal, and the copy says what still works.',
    meta: meta('<code>component.banner</code>, <code>component.prompt-card</code>', '<code>.px-banner</code>, <code>.px-prompt</code>', '<code>PlixOfflineBanner</code>, <code>PlixErrorBanner</code>, <code>PlixPromptCard</code>'),
    preview: b.stage(col(offline() + P_BACKUP(), 360), { cls: 'stage--col' }) + b.note('Examples: the offline banner (voice-and-tone §4.5) and the S10 backup offer (§4.2).'),
    variants: b.variants([
      { demo: col(offline(), 360), name: 'Offline banner', desc: 'Thin, neutral (<code>surface-container</code>), under the app bar on every screen while offline. No dismiss: it leaves when the connection does.' },
      { demo: col(errBanner(), 360), name: 'Error banner', desc: 'When a screen-level load fails. <code>error-container</code>, icon + words + Retry. "Only when we truly don\'t know" what went wrong.' },
      { demo: col(P_BACKUP(), 360), name: 'Prompt card · back up', desc: 'S10 Library. Art <code>s10-backup-offer</code>. Opens the S05 sign-in sheet. (Button label ex.)' },
      { demo: col(P_PICKS(), 360), name: 'Prompt card · finish picks', desc: 'S30 Explore, when onboarding was skipped. Button "Continue".' },
      { demo: col(P_S50(), 360), name: 'Prompt card · guest wall', desc: 'S50 Leaderboard for guests. Button "Share notes".' },
      { demo: col(P_S60(), 360), name: 'Prompt card · guest Me', desc: 'S60 Me for guests. Art <code>s60-guest-card</code>; reason line from S05 (ex. until the copy deck has an S60 row).' },
    ], { wide: true }),
    states: '<h3>Prompt card action</h3>' + b.states([...S.map((c, i) => [col(P_PICKS({ cls: c }), 320), SL[i]])], { wide: true }) +
      '<h3>Error banner</h3>' + b.states([[col(errBanner(), 320), 'Rest'], [col(errBanner({ cls: 'is-focus' }), 320), 'Retry focus'], [col(errBanner({ loading: true }), 320), 'Retrying']], { wide: true }) +
      '<h3>Light and dark</h3>' + b.split(() => col(offline() + errBanner() + P_S50(), 360)) +
      '<h3>1.3× text</h3>' + b.stage(fs130(col(offline() + P_BACKUP(), 360))),
    anatomy: b.anatomy(col(offline({ anat: true }), 340), [['Banner', 'Full width, 40 dp minimum, 16 dp inset, <code>surface-container</code>.'], ['Icon', '<code>WifiOff01</code>, 20 dp, <code>ink-muted</code>.'], ['Message', '<code>bodyMedium</code> in <code>ink</code>. Says what still works.']], { w: 340 }) +
      b.anatomy(col(P_BACKUP({ anat: true }), 340), [['Card', '<code>surface-container-low</code> grey ground (v0.2.1: only the action is Orchid), radius 12, 16 dp padding.'], ['Art', '05b micro art, 64 dp, light and dark files.'], ['Title', '<code>titleMedium</code> in <code>ink</code>, then an optional <code>bodyMedium</code> line in <code>ink-muted</code>.'], ['Action', 'One text button in <code>primary</code>.'], ['Dismiss', '48 dp <code>Cancel01</code>. Dismissed stays dismissed.']], { w: 340 }),
    usage: b.usage(['Offline, on every screen while it lasts.', 'A screen that failed to load and can retry.', 'One optional offer at a time: back up, finish picks, join the wall.'],
      ['Errors in a single field or row. Use the inline error or helper text.', 'Confirmations after an action. Use a snackbar.', 'More than one prompt card on a screen, or one that comes back after dismiss.', 'Nagging. A prompt card never repeats on a timer.']),
    dodont: b.dodont([
      [[col(offline(), 320), 'Neutral, and say what still works.'], [col(`<div class="px-banner px-banner--error" role="status">${hz('WifiOff01')}<span class="px-banner__msg">You're offline.</span></div>`, 320), 'Red for offline treats a normal state as a failure.']],
      [[col(P_PICKS(), 320), 'One offer, one action, a way out.'], [col(`<div class="px-prompt">${art('s30-finish-picks', '')}<div class="px-prompt__body"><p class="px-prompt__title">Finish your picks to see better matches.</p><div class="px-prompt__actions">${ui.btn('text', 'Continue')}${ui.btn('text', 'Later')}${ui.btn('text', 'Learn more')}</div></div></div>`, 320), 'No dismiss and three actions turn an offer into a chore.']],
    ]),
    tokens: '<h3>Banner</h3>' + b.tokens('banner') + '<h3>Prompt card</h3>' + b.tokens('prompt-card'),
    a11y: a11y(['The offline banner is <code>role="status"</code>, announced once when it appears; the error banner is <code>role="alert"</code>.', 'Prompt card art is decorative (<code>alt=""</code>); the title carries the offer.',
      'The dismiss button is 48 dp with the label "Dismiss".', 'At 1.3× text both wrap; the dismiss stays top-right.'],
      [['ink', 'surface-container'], ['ink-muted', 'surface-container'], ['on-error-container', 'error-container'], ['error', 'error-container'], ['ink', 'surface-container-low'], ['ink-muted', 'surface-container-low'], ['primary', 'surface-container-low']]),
    code: b.code([['Flutter', `Column(children: [
  if (offline) const PlixOfflineBanner(), // 'Offline: your documents and downloads still work.'
  if (loadFailed) PlixErrorBanner(message: "We couldn't do that. Try again.", onRetry: reload),
  PlixPromptCard(
    art: 's10-backup-offer',
    title: 'Sign in to back up.',
    body: 'Your documents stay private.',
    actionLabel: 'Back up', // example label
    onAction: openSignInSheet,
    onDismiss: dismissBackupOffer,
  ),
]);`], ['HTML', `<div class="px-banner px-banner--offline" role="status"><svg>…WifiOff01…</svg>
  <span class="px-banner__msg">Offline: your documents and downloads still work.</span></div>

<div class="px-prompt">
  <img src="…/05b_Illustration/svg/s10-backup-offer.svg" alt="">
  <div class="px-prompt__body"><p class="px-prompt__title">Sign in to back up.</p>
    <p class="px-prompt__text">Your documents stay private.</p>
    <div class="px-prompt__actions"><button class="px-btn px-btn--text">Back up</button></div></div>
  <button class="px-iconbtn" aria-label="Dismiss"><svg>…Cancel01…</svg></button>
</div>`]]),
  });

  // ===================== Nav badge and dot =====================
  const cnt = (n, o = {}) => `<span class="px-badge" aria-hidden="true"${A(o.anat, 3)}>${n > 99 ? '99+' : n}</span>`;
  const dot = (o = {}) => `<span class="px-badge px-badge--dot" aria-hidden="true"${A(o.anat, 4)}></span>`;
  // v0.2.2: on the nav capsule the badge is drawn by the nav itself (nav-badge, capsule-coloured ring, clear of the lens)
  const NAV = () => `<div style="width:100%;max-width:360px">${ui.navrow('explore', null, { badge: 2, dot: true })}</div>`;
  const reqRow = (o = {}) => `<button type="button" class="px-row px-row--no-lead px-sl px-focusable ${o.cls || ''}" aria-label="Requests, 2 waiting"><span class="px-row__body"><span class="px-row__title">Requests (2)</span></span><span class="px-row__trail"><span class="px-badge px-badge--dot px-badge--inline" aria-hidden="true"></span>${hz('ArrowRight01')}</span></button>`;
  const lone = (inner, o = {}) => `<span class="px-badge-anchor" style="width:var(--plix-icon-lg);height:var(--plix-icon-lg);color:var(--plix-ink-muted)"${A(o.anat, 1)}>${ph('navLibrary').replace('<svg ', `<svg style="width:100%;height:100%"${o.anat ? ' data-anat="2"' : ''} `)}${inner}</span>`;
  comp({
    id: 'badge', title: 'Nav badge and dot', keywords: 'badge count dot notification new received requests nav tab unread indicator',
    lede: 'A count says how many new things are waiting; a dot says something changed. They are primary, never red: a file from a friend is good news, not an alarm.',
    meta: meta('<code>component.badge</code>', '<code>.px-badge</code>', '<code>PlixNavBadge</code> (theme <code>badgeTheme</code>)'),
    preview: b.stage(NAV(), { cls: 'stage--phone' }) + b.note('Example: 2 received items on Library, a status change on Me (S10, S16, S60). On the nav capsule the badge is <code>nav-badge</code> (Orchid 600; dark Orchid 500, so the disc clears 3:1 on the dark capsule) with a capsule-coloured ring, 2 dp down and 12 dp right of the slot centre (<code>component.nav-capsule.badge</code>). Elsewhere it stays <code>primary</code>.'),
    variants: b.variants([
      { demo: row(lone(cnt(2)) + lone(cnt(12)) + lone(cnt(140)), 32), name: 'Count', desc: 'Received items on the Library tab. Tabular, capped at "99+".' },
      { demo: row(lone(dot())), name: 'Dot', desc: 'The Me tab when a publication changes status (live, needs a fix). No number to chase.' },
      { demo: col(reqRow(), 340), name: 'On a row', desc: 'S16 "Requests (2)": the count stays in the words, the dot marks that it is new.' },
    ]),
    states: b.states([[lone(cnt(1)), '1'], [lone(cnt(9)), '9'], [lone(cnt(99)), '99'], [lone(cnt(100)), '100 → 99+'], [lone(dot()), 'Dot'], [lone(''), 'None (cleared once seen)']]) +
      '<h3>Row</h3>' + b.states([...S.map((c, i) => [col(reqRow({ cls: c }), 300), SL[i]])], { wide: true }) +
      '<h3>Light and dark</h3>' + b.split(() => NAV(), { cls: 'stage--phone' }) + '<h3>1.3× text</h3>' + b.stage(fs130(NAV()), { cls: 'stage--phone' }) +
      b.note('Badges clear when the person opens the place they point to. They never count down, never stack across tabs and never appear for something we want them to do.'),
    anatomy: b.anatomy(`<div style="padding:var(--plix-space-6)">${lone(cnt(2, { anat: true }) , { anat: true })}</div>`, [['Anchor', 'The nav icon or row the badge belongs to.'], ['Icon', '24 dp nav glyph.'], ['Count', '16 dp tall pill, <code>labelSmall</code> tabular, <code>primary</code> + <code>on-primary</code>, 2 dp <code>surface</code> ring, offset (−6, −2).']], { w: 120 }),
    usage: b.usage(['New received files on Library; the Requests row on S16.', 'A dot on Me when a publication changes status.'],
      ['Anything we want the person to do. No "you haven\'t scanned" badges.', 'Points or ranks. The leaderboard celebrates, it doesn\'t nag.', 'Red, or more than one badge per tab.']),
    dodont: b.dodont([
      [[lone(cnt(2)), 'Primary, with a surface ring.'], [`<span class="px-badge-anchor" style="width:var(--plix-icon-lg);height:var(--plix-icon-lg);color:var(--plix-ink-muted)">${ph('navLibrary').replace('<svg ', '<svg style="width:100%;height:100%" ')}<span class="px-badge" style="background:var(--plix-error);color:var(--plix-on-error)">2</span></span>`, 'Red turns a gift into a warning.']],
      [[lone(cnt(140)), 'Cap at 99+.'], [lone('<span class="px-badge" aria-hidden="true">140</span>'), 'Three digits crowd the icon and read as a debt.']],
    ]),
    tokens: b.tokens('badge'),
    a11y: a11y(['The badge itself is hidden from screen readers; the tab or row label carries it: "Library, 2 new", "Requests, 2 waiting".', 'Never colour alone: a count is a number, a dot is paired with a status change the screen explains.',
      'The 2 dp surface ring separates it from the selected primary icon.'], [['on-primary', 'primary'], ['primary', 'surface']]),
    code: b.code([['Flutter', `// on the nav: PlixNavBar draws it (and puts "2 new" in the tab's TalkBack name)
PlixNavBar(selected: tab, onSelected: setTab, libraryBadge: receivedCount, meDot: statusChanged);
// on a row or an icon button
PlixNavBadge(count: requestCount, semanticLabel: '$requestCount waiting', child: plixGlyph(PlixIcons.files, px.inkMuted));`], ['HTML', `<!-- inside a .px-nav__tab (nav capsule) -->
<span class="px-badge px-nav__badge" aria-hidden="true">2</span>
<span class="px-badge px-badge--dot px-nav__badge" aria-hidden="true"></span>
<!-- anywhere else -->
<span class="px-badge-anchor"><svg>…</svg><span class="px-badge" aria-hidden="true">2</span></span>`]]),
  });

  // ===================== Progress =====================
  const prog = (label, value, pct, o = {}) => {
    const cls = ['px-progress', o.kind ? 'px-progress--' + o.kind : '', o.near ? 'is-near-full' : '', o.ind ? 'px-progress--indeterminate' : ''].join(' ').trim();
    const aria = o.ind ? `aria-label="${esc(label)}"` : `aria-label="${esc(label)}" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${pct}"`;
    return `<div class="${cls}" style="max-width:${o.w || 340}px"${A(o.anat, 1)}>${label || value ? `<div class="px-progress__label"><span${A(o.anat, 2)}>${o.labelHtml || esc(label)}</span>${value ? `<span class="px-progress__value"${A(o.anat, 3)}>${esc(value)}</span>` : ''}</div>` : ''}` +
      `<div class="px-progress__bar" role="progressbar" ${aria}${A(o.anat, 4)}><i style="--value:${o.ind ? 30 : pct}%"></i></div>${o.after || ''}</div>`;
  };
  const DL = (o = {}) => prog('MTH 101 past questions', '40%', 40, o);
  const PUB = () => prog('Publishing MTH 101 notes', '', 0, { ind: true });
  const DLFAIL = () => prog('MTH 101 past questions', '', 40, { after: `<div class="px-inline-error" role="alert">${hz('AlertCircle')}<span class="px-inline-error__msg">Download stopped at 40%. Retry?</span>${ui.btn('text', 'Retry')}</div>` });
  const METER = (pct, used, near) => prog('Storage', `${used} of 4 GB`, pct, { kind: 'meter', near, after: near ? `<span class="px-progress__label"><span class="px-progress__warn">${hz('Alert02')}Almost full</span></span>` : '' });
  const EARN = (n = 62) => prog('Earn this icon by helping 100 students.', `${n} of 100 students`, n, { kind: 'earn' });
  comp({
    id: 'progress', title: 'Progress', keywords: 'progress bar linear download publish import storage meter earn progress loading percent',
    lede: 'Progress shows how far something has got: a download, a publish, an import, how full storage is, or how close an earned icon is. Real numbers only, in tabular figures.',
    meta: meta('<code>component.progress</code>', '<code>.px-progress</code>', '<code>PlixLinearProgress</code>, <code>PlixStorageMeter</code>, <code>PlixEarnProgress</code> (theme <code>progressIndicatorTheme</code>)'),
    preview: b.stage(col(DL() + METER(55, '2.2 GB') + EARN(), 340)) + b.note('Examples: an S32 download, the S62 storage meter and S62 earn progress. Numbers are examples.'),
    variants: b.variants([
      { demo: col(DL()), name: 'Linear, determinate', desc: 'Downloads and imports where the size is known. 4 dp, <code>primary</code> on <code>surface-container-high</code>.' },
      { demo: col(PUB()), name: 'Linear, indeterminate', desc: 'Publishing, where the server decides. A 30% segment slides; static with Remove animations on.' },
      { demo: col(DLFAIL()), name: 'Stopped', desc: '"Download stopped at {40%}. Retry?" Partial progress is kept and shown.' },
      { demo: col(METER(55, '2.2 GB')), name: 'Storage meter', desc: 'S15 and S62. 8 dp. Value as "2.2 GB of 4 GB".' },
      { demo: col(METER(94, '3.8 GB', true)), name: 'Storage meter, near full', desc: 'From 90%: <code>warning</code> with <code>Alert02</code> and words ("Almost full", proposed copy).' },
      { demo: col(EARN()), name: 'Earn progress', desc: 'S62 icon tiles. 6 dp. "62 of 100 students" (ex.). The count never goes down.' },
    ], { wide: true }),
    states: b.states([[col(prog('MTH 101 past questions', '0%', 0), 280), 'Started'], [col(DL({ w: 280 }), 280), 'In progress'], [col(prog('MTH 101 past questions', '100%', 100), 280), 'Done'],
      [col(DLFAIL(), 280), 'Error'], [col(PUB(), 280), 'Indeterminate'], [col(METER(94, '3.8 GB', true), 280), 'Near full']], { wide: true }) +
      '<h3>Light and dark</h3>' + b.split(() => col(DL() + METER(94, '3.8 GB', true) + EARN(), 340)) + '<h3>1.3× text</h3>' + b.stage(fs130(col(DL() + EARN(), 340))),
    anatomy: b.anatomy(prog('MTH 101 past questions', '40%', 40, { anat: true }), [['Container', 'Label row + bar, 4 dp gap.'], ['Label', '<code>bodySmall</code> in <code>ink-muted</code>: what is moving.'], ['Value', '<code>titleSmall</code> in <code>ink</code>, tabular.'], ['Bar', '4 dp (meter 8, earn 6), radius 4. Indicator <code>primary</code>, track <code>surface-container-high</code>.']], { w: 340 }),
    usage: b.usage(['Anything over a second with a known size: downloads, imports.', 'Publishing (indeterminate).', 'Storage and earn progress on S15 and S62.'],
      ['Waiting for a list or screen to load. Use skeletons.', 'A button\'s own action. Use the button\'s loading state.', 'Fake or smoothed numbers. Show the real value.']),
    dodont: b.dodont([
      [[col(EARN()), 'Real numbers in words: "62 of 100 students".'], [col(prog('Almost there', '', 62, { kind: 'earn' })), 'A bar with no number asks people to guess.']],
      [[col(METER(94, '3.8 GB', true)), 'Near full adds an icon and words.'], [col(prog('Storage', '3.8 GB of 4 GB', 94, { kind: 'meter', near: true })), 'Only the colour changing is easy to miss.']],
    ]),
    tokens: b.tokens('progress'),
    a11y: a11y(['Bars are <code>role="progressbar"</code> with <code>aria-valuenow</code>; indeterminate bars leave it out.', 'The value is also in words next to the bar, so it never relies on the bar length.',
      'Near full pairs <code>warning</code> with <code>Alert02</code> and words.', 'With Remove animations on, the indeterminate bar stops and shows a static full track at 38%.'],
      [['primary', 'surface-container-high'], ['warning', 'surface-container-high'], ['ink-muted', 'surface'], ['warning', 'surface']]),
    code: b.code([['Flutter', `PlixLinearProgress(value: 0.4, label: 'MTH 101 past questions', valueLabel: '40%');
const PlixLinearProgress(label: 'Publishing MTH 101 notes'); // value: null = indeterminate
PlixStorageMeter(fraction: used / total, label: '3.8 GB of 4 GB'); // warning + Alert02 + words from 0.9
const PlixEarnProgress(current: 62, target: 100); // "62 of 100 students"`], ['HTML', `<div class="px-progress">
  <div class="px-progress__label"><span>MTH 101 past questions</span><span class="px-progress__value">40%</span></div>
  <div class="px-progress__bar" role="progressbar" aria-valuenow="40" aria-valuemin="0" aria-valuemax="100"><i style="--value:40%"></i></div>
</div>`]]),
  });

  // ===================== Loading =====================
  const skelRow = () => `<div class="px-row" aria-hidden="true"><span class="px-row__lead"><span class="px-skel" style="width:var(--plix-list-row-thumb-width);aspect-ratio:1/1.414"></span></span>` +
    `<span class="px-skel-stack"><span class="px-skel px-skel--title" style="width:70%"></span><span class="px-skel px-skel--line" style="width:40%"></span></span><span></span></div>`;
  const skelList = (n = 3) => `<div class="px-list" role="status" aria-label="Loading" style="width:100%;max-width:360px">${Array.from({ length: n }, skelRow).join('')}</div>`;
  const skelCard = () => `<div role="status" aria-label="Loading" style="width:100%;max-width:340px">${ui.card('', '', { cls: 'is-loading' })}</div>`;
  const skelText = () => `<div class="px-skel-stack" role="status" aria-label="Loading" style="width:100%;max-width:300px"><span class="px-skel px-skel--title" style="width:55%"></span><span class="px-skel px-skel--line"></span><span class="px-skel px-skel--line"></span><span class="px-skel px-skel--line" style="width:80%"></span></div>`;
  const spinner = () => `<span class="px-spinner" role="status" aria-label="Loading"></span>`;
  comp({
    id: 'loading', title: 'Loading', keywords: 'loading skeleton shimmer placeholder spinner wait pulse progress',
    lede: 'While content loads, show its shape: skeletons the same size as the rows and cards that will land, pulsing slowly. A spinner is only for a small wait inside something that already exists.',
    meta: meta('<code>component.skeleton</code>', '<code>.px-skel</code>, <code>.px-spinner</code>', '<code>PlixSkeleton</code>, <code>PlixSkeletonRow</code>, <code>PlixSkeletonCard</code>'),
    preview: b.stage(skelList()) + b.note('Example: S10 Library while documents load. Explore (S30) uses skeleton cards.'),
    variants: b.variants([
      { demo: skelList(2), name: 'Skeleton row', desc: 'Lists (S10, S14–S16, S31). A 40 dp page shape, a title bar and a meta bar.' },
      { demo: skelCard(), name: 'Skeleton card', desc: 'The resource card while loading (<code>.px-card.is-loading</code>). S30 shelves.' },
      { demo: skelText(), name: 'Skeleton text', desc: 'A detail screen\'s text block (S32).' },
      { demo: row(spinner() + ui.btn('filled', 'Publish', { loading: true })), name: 'Spinner', desc: 'A 24 dp ring in <code>primary</code>, or a button\'s own loading state. Waits under about two seconds inside existing UI.' },
    ], { wide: true }),
    states: b.states([[skelRow().replace('aria-hidden="true"', 'aria-hidden="true" style="width:100%"'), 'Pulsing (1.5 s, to 55%)'], [skelCard(), 'Card'], [spinner(), 'Spinner']], { wide: true, stretch: true }) +
      '<h3>Light and dark</h3>' + b.split(() => skelList(2)) + '<h3>1.3× text</h3>' + b.stage(fs130(skelList(2))) +
      b.note('Skeletons pulse from 100% to 55% opacity over 1.5 s. With Remove animations on they stay still. No shimmer sweep: it is a gradient, and Plix is flat.'),
    anatomy: b.anatomy(`<div style="width:100%" data-anat="1" data-ax="0.5">${skelRow().replace('<span class="px-row__lead">', '<span class="px-row__lead" data-anat="2">').replace('px-skel--title"', 'px-skel--title" data-anat="3"').replace('px-skel--line"', 'px-skel--line" data-anat="4"')}</div>`,
      [['Row', 'Same min height and padding as the real list row, so nothing jumps.'], ['Thumbnail', '<code>skeleton</code> at the page ratio, radius 6.'], ['Title bar', '16 dp, 70% wide.'], ['Meta bar', '12 dp, 40% wide.']], { w: 360 }),
    usage: b.usage(['First load of a list, shelf or detail screen.', 'Explore results while the search runs.'], ['Under 300 ms: show nothing rather than flash.', 'A download or publish with progress. Use the progress bar.', 'Offline. Show the offline banner and what is cached.']),
    dodont: b.dodont([
      [[skelList(2), 'Match the shape of what is coming.'], [`<div style="display:grid;place-items:center;width:100%;min-height:120px">${spinner()}</div>`, 'A full-screen spinner hides how much is coming and feels slower.']],
    ]),
    tokens: b.tokens('skeleton'),
    a11y: a11y(['The skeleton group is one <code>role="status"</code> with the label "Loading"; the shapes inside are hidden.', 'When content lands, focus stays where it was; nothing is announced twice.', 'The pulse stops with Remove animations / <code>prefers-reduced-motion</code>.'], [['ink', 'surface-container'], ['primary', 'surface']]),
    code: b.code([['Flutter', `// PlixSkeleton pulses unless MediaQuery.disableAnimationsOf(context) is true.
if (loading)
  Column(children: const [PlixSkeletonRow(), PlixSkeletonRow(), PlixSkeletonRow()])
else
  DocumentList(items);

const PlixSkeletonCard(); // the resource card shape
const PlixSkeleton(width: 120); // a single text bar`], ['HTML', `<div class="px-list" role="status" aria-label="Loading">
  <div class="px-row" aria-hidden="true">
    <span class="px-row__lead"><span class="px-skel" style="width:var(--plix-list-row-thumb-width);aspect-ratio:1/1.414"></span></span>
    <span class="px-skel-stack"><span class="px-skel px-skel--title" style="width:70%"></span><span class="px-skel px-skel--line" style="width:40%"></span></span>
  </div>
</div>
<span class="px-spinner" role="status" aria-label="Loading"></span>`]]),
  });
})();

/* Plix Phase 06 · Slice 3 · S62 Settings, shared by S62-settings and S62-icon-launcher-earn (which adds an overlay). Demo data only.
   2026-11-09 redesign from Mikky's two references: an appearance capsule (Light / System / Dark), a bold "App icon" heading over one scrolling row of icon tiles,
   then iOS-style grouped rows (small white icon tile, label, chevron or switch). Every setting and state is kept; only the presentation changed. */
window.S62 = function (o = {}) {
  const { esc, icon, num, pl, params, guest } = P;
  const { v, ICONS, totals, meTag } = S3;
  const cur0 = new URLSearchParams(location.search).has('proto') ? new URLSearchParams(location.search).get('cur') || '' : null; // prototype: the icon the student picked
  const current = cur0 && ICONS.some((ic) => ic.k === cur0) ? cur0 : v === 'changed' ? 'blep' : 'plix';
  const earned = (ic) => ic.k === 'plix' || (!guest && totals[ic.total] >= ic.need);

  // ---------- appearance capsule ----------
  // Phosphor 2.1.1 (MIT) sun, circle-half, moon: icons.js has no theme glyphs, so the Regular + Fill paths are inlined here.
  const TH = {
    light: 'M120,40V16a8,8,0,0,1,16,0V40a8,8,0,0,1-16,0Zm72,88a64,64,0,1,1-64-64A64.07,64.07,0,0,1,192,128Zm-16,0a48,48,0,1,0-48,48A48.05,48.05,0,0,0,176,128ZM58.34,69.66A8,8,0,0,0,69.66,58.34l-16-16A8,8,0,0,0,42.34,53.66Zm0,116.68-16,16a8,8,0,0,0,11.32,11.32l16-16a8,8,0,0,0-11.32-11.32ZM192,72a8,8,0,0,0,5.66-2.34l16-16a8,8,0,0,0-11.32-11.32l-16,16A8,8,0,0,0,192,72Zm5.66,114.34a8,8,0,0,0-11.32,11.32l16,16a8,8,0,0,0,11.32-11.32ZM48,128a8,8,0,0,0-8-8H16a8,8,0,0,0,0,16H40A8,8,0,0,0,48,128Zm80,80a8,8,0,0,0-8,8v24a8,8,0,0,0,16,0V216A8,8,0,0,0,128,208Zm112-88H216a8,8,0,0,0,0,16h24a8,8,0,0,0,0-16Z',
    lightF: 'M120,40V16a8,8,0,0,1,16,0V40a8,8,0,0,1-16,0Zm8,24a64,64,0,1,0,64,64A64.07,64.07,0,0,0,128,64ZM58.34,69.66A8,8,0,0,0,69.66,58.34l-16-16A8,8,0,0,0,42.34,53.66Zm0,116.68-16,16a8,8,0,0,0,11.32,11.32l16-16a8,8,0,0,0-11.32-11.32ZM192,72a8,8,0,0,0,5.66-2.34l16-16a8,8,0,0,0-11.32-11.32l-16,16A8,8,0,0,0,192,72Zm5.66,114.34a8,8,0,0,0-11.32,11.32l16,16a8,8,0,0,0,11.32-11.32ZM48,128a8,8,0,0,0-8-8H16a8,8,0,0,0,0,16H40A8,8,0,0,0,48,128Zm80,80a8,8,0,0,0-8,8v24a8,8,0,0,0,16,0V216A8,8,0,0,0,128,208Zm112-88H216a8,8,0,0,0,0,16h24a8,8,0,0,0,0-16Z',
    system: 'M128,24A104,104,0,1,0,232,128,104.11,104.11,0,0,0,128,24Zm8,16.37a86.4,86.4,0,0,1,16,3V212.67a86.4,86.4,0,0,1-16,3Zm32,9.26a87.81,87.81,0,0,1,16,10.54V195.83a87.81,87.81,0,0,1-16,10.54ZM40,128a88.11,88.11,0,0,1,80-87.63V215.63A88.11,88.11,0,0,1,40,128Zm160,50.54V77.46a87.82,87.82,0,0,1,0,101.08Z',
    systemF: 'M128,24A104,104,0,1,0,232,128,104.11,104.11,0,0,0,128,24ZM40,128a88.1,88.1,0,0,1,88-88V216A88.1,88.1,0,0,1,40,128Z',
    dark: 'M233.54,142.23a8,8,0,0,0-8-2,88.08,88.08,0,0,1-109.8-109.8,8,8,0,0,0-10-10,104.84,104.84,0,0,0-52.91,37A104,104,0,0,0,136,224a103.09,103.09,0,0,0,62.52-20.88,104.84,104.84,0,0,0,37-52.91A8,8,0,0,0,233.54,142.23ZM188.9,190.34A88,88,0,0,1,65.66,67.11a89,89,0,0,1,31.4-26A106,106,0,0,0,96,56,104.11,104.11,0,0,0,200,160a106,106,0,0,0,14.92-1.06A89,89,0,0,1,188.9,190.34Z',
    darkF: 'M235.54,150.21a104.84,104.84,0,0,1-37,52.91A104,104,0,0,1,32,120,103.09,103.09,0,0,1,52.88,57.48a104.84,104.84,0,0,1,52.91-37,8,8,0,0,1,10,10,88.08,88.08,0,0,0,109.8,109.8,8,8,0,0,1,10,10Z'
  };
  const svg = (k) => `<svg aria-hidden="true" focusable="false" viewBox="0 0 256 256" fill="currentColor"><path d="${TH[k]}"/></svg>`;
  const MODES = [['light', 'Light'], ['system', 'System'], ['dark', 'Dark']];
  const mode0 = () => { const m = new URLSearchParams(location.search).get('theme'); return m === 'dark' ? 'dark' : 'light'; }; // the prototype corrects this to the saved mode (System) in wire.js
  const capsule = () => `<div class="s62-cap" role="radiogroup" aria-label="Appearance" data-mode="${mode0()}"><span class="s62-cap__thumb" aria-hidden="true"></span>${MODES.map(([k, label]) =>
    `<button type="button" class="s62-cap__opt px-focusable" role="radio" aria-checked="false" aria-label="${label}" data-m="${k}"><span class="s62-cap__g"><span class="s62-cap__r">${svg(k)}</span><span class="s62-cap__f">${svg(k + 'F')}</span></span><span class="s62-cap__lb">${label}</span></button>`).join('')}</div>`;

  // One spring loop for the three option widths (the DS nav-lens-lead spring, as the Library Fit capsule uses): the chosen option grows to the free width,
  // the others fold to icon-only, and the white thumb rides the chosen one. Interruptible, sleeps when settled, snaps under reduced motion.
  function wireCapsule() {
    const root = document.querySelector('.s62-cap'); if (!root) return;
    const css = getComputedStyle(document.documentElement), tok = (n) => parseFloat(css.getPropertyValue(n));
    const resp = tok('--plix-spring-nav-lens-lead-response') / 1000, damp = tok('--plix-spring-nav-lens-lead-damping'), w0 = (2 * Math.PI) / resp, K = w0 * w0, C = 2 * damp * w0;
    const SLOT = tok('--plix-space-11'), PAD = tok('--plix-space-2'), GAP = tok('--plix-space-3');
    const opts = [...root.querySelectorAll('.s62-cap__opt')], thumb = root.querySelector('.s62-cap__thumb'), reduced = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
    const st = opts.map(() => ({ x: SLOT, v: 0, t: SLOT }));
    let sel = Math.max(0, MODES.findIndex(([k]) => k === root.dataset.mode)), raf = 0, last = 0;
    const big = () => Math.max(SLOT, root.clientWidth - PAD * 2 - SLOT * (opts.length - 1));
    const aim = () => st.forEach((s, i) => { s.t = i === sel ? big() : SLOT; });
    const paint = () => {
      const B = big(); let x = PAD;
      opts.forEach((b, i) => {
        const s = st[i], f = Math.min(1, Math.max(0, (s.x - SLOT) / (B - SLOT || 1)));
        b.style.width = `${s.x}px`; b.style.setProperty('--f', f.toFixed(3)); b.style.setProperty('--lw', `${f * 100}%`);
        if (i === sel) { thumb.style.width = `${s.x}px`; thumb.style.transform = `translateX(${x}px)`; }
        x += s.x;
      });
    };
    const tick = (now) => {
      raf = 0; const dt = Math.min(0.05, Math.max(0.001, (now - last) / 1000)); last = now; const n = Math.max(1, Math.round(dt * 240)), h = dt / n; let awake = false;
      st.forEach((s) => { for (let k = 0; k < n; k++) { s.v += (K * (s.t - s.x) - C * s.v) * h; s.x += s.v * h; } if (Math.abs(s.t - s.x) < 0.05 && Math.abs(s.v) < 0.05) { s.x = s.t; s.v = 0; } else awake = true; });
      paint(); if (awake) raf = requestAnimationFrame(tick);
    };
    // the thumb follows the chosen option: while it moves, its left edge is the sum of the widths before it
    const wake = () => { if (reduced()) { aim(); st.forEach((s) => { s.x = s.t; s.v = 0; }); paint(); return; } if (!raf) { last = performance.now(); raf = requestAnimationFrame(tick); } };
    const mark = () => opts.forEach((b, i) => { b.setAttribute('aria-checked', i === sel); b.tabIndex = i === sel ? 0 : -1; b.classList.toggle('is-on', i === sel); });
    const set = (m, animate = true, emit = false) => {
      const i = MODES.findIndex(([k]) => k === m); if (i < 0) return;
      const changed = i !== sel; sel = i; root.dataset.mode = m; mark(); aim();
      if (animate) wake(); else { st.forEach((s) => { s.x = s.t; s.v = 0; }); paint(); }
      if (emit && changed) document.dispatchEvent(new CustomEvent('plix-theme-mode', { detail: { mode: m } }));
    };
    opts.forEach((b, i) => {
      b.addEventListener('click', () => set(MODES[i][0], true, true));
      b.addEventListener('keydown', (e) => {
        const d = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[e.key]; if (!d) return;
        e.preventDefault(); const j = (i + d + opts.length) % opts.length; opts[j].focus(); set(MODES[j][0], true, true);
      });
    });
    new ResizeObserver(() => { aim(); st.forEach((s) => { s.x = s.t; s.v = 0; }); paint(); }).observe(root);
    set(MODES[sel][0], false);
    window.S62Cap = { set: (m, animate) => set(m, animate !== false, false) }; // wire.js sets the saved mode (System follows the OS)
    // standalone page (no prototype shell): the capsule themes this page itself
    if (!new URLSearchParams(location.search).has('proto')) document.addEventListener('plix-theme-mode', (e) => {
      const m = e.detail.mode, dark = m === 'dark' || (m === 'system' && matchMedia('(prefers-color-scheme: dark)').matches); document.documentElement.dataset.theme = dark ? 'dark' : 'light';
    });
  }

  // ---------- app icon row ----------
  const tile = (ic) => {
    const cur = ic.k === current, ok = earned(ic) || cur; // the picked icon always shows its real art
    const link = cur ? '' : ` data-go="../S62-icon-launcher-earn/index.html?v=${ok ? `launcher${cur0 !== null ? `&amp;icon=${ic.k}` : ''}` : `earn&amp;icon=${ic.k}`}"`;
    const have = ok ? 0 : Math.min(totals[ic.total], ic.need);
    const aria = ok ? `${ic.name} icon, ${cur ? 'current' : ic.k === 'plix' ? 'the default' : 'earned'}` : `${ic.name} icon, not earned yet${guest ? '' : `, ${ic.of(have, ic.need)}`}. How to earn it`;
    const art = ok ? `<img src="${ic.src}" alt="">` : `<span class="s62-art__slot">${P.art('s62-icon-slot')}</span>`;
    const meta = ok ? '' : `<span class="s62-tile__meta">${guest ? 'How to earn' : esc(ic.of(have, ic.need))}</span>`;
    return `<button type="button" class="s62-tile px-focusable ${cur ? 'is-current' : ''} ${ok ? '' : 'is-quiet'}" aria-pressed="${cur}" aria-label="${esc(aria)}"${link}>
      <span class="s62-art">${art}${cur ? `<span class="s62-badge">${icon('tick')}</span>` : ''}</span><span class="s62-tile__name">${esc(ic.name)}</span>${meta}</button>`;
  };
  const icons = () => `<h2 class="s62-h">App icon</h2>${guest ? '<p class="s62-sub">Icons members earn</p>' : ''}
      <div class="s62-icons" role="group" aria-label="App icon">${ICONS.map(tile).join('')}</div>
      <p class="s3-note">${guest ? 'Members earn icons by sharing, scanning and sending. Each one stays yours.' : 'Your launcher may take a moment to show the new icon.'}</p>`;

  // ---------- grouped rows ----------
  const row = (r) => {
    const sw = r.sw !== undefined, el = sw ? 'label' : r.static ? 'div' : 'button';
    const end = (r.value ? `<span>${esc(r.value)}</span>` : '') + (sw ? S3.sw(r.sw, r.label) : '') + (r.chev ? icon('chev') : '') + (r.out ? icon('openOut') : '') + (r.end || '');
    return `<${el}${el === 'button' ? ' type="button"' : ''} class="s62-r ${r.danger ? 's62-r--danger' : ''} ${el === 'button' ? 'px-focusable' : ''}"${r.static ? ` role="group" aria-label="${esc(r.aria || r.label)}"` : ''}${r.note ? ` data-note="${esc(r.note)}"` : ''}${r.go ? ` data-go="${esc(r.go)}"` : ''}${r.aria && !r.static ? ` aria-label="${esc(r.aria)}"` : ''}>` +
      `<span class="s62-ic">${icon(r.icon)}</span><span class="s62-r__t"><span class="s62-r__l">${esc(r.label)}</span>${r.helper ? `<span class="s62-r__h">${esc(r.helper)}</span>` : ''}${r.below || ''}</span>${end ? `<span class="s62-r__e">${end}</span>` : ''}</${el}>`;
  };
  const opt = (label, checked, helper) => `<label class="s62-r s62-r--opt"><input type="radio" class="s62-in" name="send"${checked ? ' checked' : ''}><span class="s62-r__t"><span class="s62-r__l">${esc(label)}</span>${helper ? `<span class="s62-r__h">${esc(helper)}</span>` : ''}</span><span class="s62-tick">${icon('tick')}</span></label>`;
  const group = (html, extra = '') => `<div class="s62-g ${extra}">${html}</div>`;
  const head = (t) => `<h2 class="s62-h">${esc(t)}</h2>`;

  const memberRows = () => `
      ${head('Who can send me files')}
      ${group(`${opt('Anyone', true, 'First-time senders go to Requests.')}${opt("Only people I've accepted", false)}${opt('No one', false)}`, 's62-g--radios').replace('class="s62-g', 'role="radiogroup" aria-label="Who can send me files" class="s62-g')}
      <div class="s62-gap"></div>
      ${group(row({ icon: 'prohibit', label: 'Blocked handles', value: new URLSearchParams(location.search).get('blocked') ?? '2', chev: true, note: 'Blocked handles', aria: `Blocked handles, ${new URLSearchParams(location.search).get('blocked') ?? '2'}` }))}
      ${head('Notifications')}
      ${group(`${row({ icon: 'send', label: 'Files sent to you', sw: true })}${row({ icon: 'users', label: 'Send requests', sw: true })}${row({ icon: 'bell', label: 'Publication updates', helper: 'Live, needs a fix or removed', sw: true })}
        ${row({ icon: 'helped', label: 'Your notes helped people', sw: true })}${row({ icon: 'ranking', label: 'Top 10 this month', sw: true })}${row({ icon: 'appIcon', label: 'Earned icons', sw: true })}`)}
      <p class="s3-note">Plix never sends reminders.</p>
      ${head('Backup')}
      ${group(row({ icon: 'cloud', label: 'Back up on Wi-Fi only', sw: true }))}`;
  const common = () => `
      ${head('Scanning')}
      ${group(row({ icon: 'textMode', label: 'Text mode by default', helper: 'Black and white pages, smaller files', sw: false }))}
      ${head('Storage')}
      ${group(`<div class="s62-meter">${S3.progress(12, 'Plix uses 412 MB on this phone', '3.1 GB free', 'px-progress--meter')}</div>`)}
      ${head('About')}
      ${group(`${row({ icon: 'shield', label: 'Privacy', chev: true, go: '../S64-privacy/index.html' })}${row({ icon: 'fileText', label: 'Terms', chev: true, go: '../S65-terms/index.html' })}`)}`;
  const account = () => `
      ${head('Account')}
      ${group(`${row({ icon: 'user', label: 'Signed in as', static: true, aria: `Signed in as ${meTag.h}`, below: `<span>${P.tag(meTag)}</span>` })}
        ${row({ icon: 'signOut', label: 'Sign out', note: 'Sign out' })}
        ${row({ icon: 'del', label: 'Delete account', danger: true, chev: true, go: '../S63-delete-account/index.html' })}`)}`;

  S3.mount({
    screen: o.screen || 'S62', overlay: o.overlay, nav: 'me', pushed: true, back: '../S60-me/index.html',
    render: () => `
      <div class="app-bar"><div class="px-appbar s62-bar"><button class="px-iconbtn px-hit px-focusable s62-back" aria-label="Back to Me" data-back>${icon('back')}</button><h2 class="px-appbar__title">Settings</h2></div></div>
      <div class="s62">
      ${icons()}
      ${S3.sec('Appearance')}
      ${capsule()}
      ${guest ? '' : memberRows()}
      ${common()}
      ${guest ? '' : account()}
      </div>
      <div class="app-pad"></div>`,
    after: () => { wireCapsule(); if (v === 'changed') P.snackbar('App icon changed to Blep', [], { ms: 600000 }); o.after?.(); }
  });
};

/* Patterns: Celebration tiers, Earned app icons, Empty states. Tier and Ship Six data come from celebration.md via build-docs.mjs. */
(function () {
  const { D, R, esc, art, ui, b, page } = window.DOCS;
  const G = 'Patterns';
  const C = D.celebration;
  const md = (s) => b.inline(String(s || ''));
  const artId = (s) => ((String(s).match(/`([a-z0-9-]+)`/) || [])[1]);
  const LIVE = { micro: 'snackbar', small: 'celebration-toast', big: 'celebration-moment', huge: 'celebration-moment' };
  const APP = '../../../../05b_Illustration/app-icons/';

  page({
    id: 'celebration-tiers', group: G, title: 'Celebration tiers', keywords: 'celebration tiers micro small big huge confetti moment haptic copy',
    lede: 'Celebrate the person and scale the moment to the achievement. Four tiers, from a snackbar to a full-screen moment where the Tag is the hero. Quiet everywhere else, so these have room.',
    meta: '<span><b>Source</b> <code>celebration.md</code></span><span><b>Tokens</b> <code>component.celebration</code></span><span><b>Flutter</b> <code>PlixCelebrations</code></span>',
    sections: () => [
      { id: 'rules', title: 'Rules for every tier', toc: 'Rules', html: (() => {
        const m = D.md.celebration.match(/## Rules for every tier\n([\s\S]*?)\n## /);
        return m ? `<div class="md">${b.md(m[1]).html}</div>` : '';
      })() },
      ...C.tiers.map((t) => {
        const id = artId(t.illustration);
        return { id: t.id, title: t.title, toc: t.title.replace(/^\d · /, ''), html: `<div class="tier"><div class="stage px-surface">${id ? art(id, '') : ''}</div><dl>
          <dt>Trigger</dt><dd>${md(t.trigger)}</dd><dt>Where</dt><dd>${md(t.where)}</dd><dt>Copy</dt><dd>${md(t.copy)}</dd><dt>Motion</dt><dd>${md(t.motion)}</dd>
          <dt>Haptic</dt><dd>${md(t.haptic)}</dd><dt>Type</dt><dd>${md(t.type)}</dd><dt>Art</dt><dd>${md(t.illustration)}</dd><dt>Share</dt><dd>${md(t.share)}</dd>
          <dt>Dismiss</dt><dd>${md(t.dismiss)}</dd><dt>Push</dt><dd>${md(t.push)}</dd><dt>Never</dt><dd>${md(t.never)}</dd></dl></div>
          <p><a href="#/${LIVE[t.id]}">See the ${LIVE[t.id].replace('-', ' ')} component live</a></p>` };
      }),
      { id: 'quiet', title: 'Quiet wins', html: (() => {
        const m = D.md.celebration.match(/### Quiet wins \(not tiers\)\n([\s\S]*?)\n## /);
        return (m ? `<div class="md">${b.md(m[1]).html}</div>` : '') + b.stage(`<div style="display:grid;gap:12px;width:100%;max-width:360px">${ui.toast("Saved. It's ready offline.", 'toast-ready-offline')}${ui.toast('Sent to @tolu and 2 others', 'toast-sent', 'Unsend')}${ui.toast("Queued. Publishes when you're back online.", 'toast-queued')}</div>`);
      })() },
    ],
  });

  page({
    id: 'earned-icons', group: G, title: 'Earned app icons', keywords: 'ship six earned app icon alternate peek blep wink dog-ear chill aww launcher',
    lede: 'Ship Six: six alternate app icons people earn by helping others. Every total only goes up, an icon is never taken back, and nothing is ever shown as locked.',
    meta: `<span><b>Decided</b> Mikky, 2026-11-04</span><span><b>Art</b> <a href="${APP}index.html">05b app icons</a></span><span><b>Spec</b> <code>celebration.md</code></span>`,
    sections: () => [
      { id: 'set', title: 'The six icons', toc: 'The six', html: `<div class="artgrid">${C.shipSix.map((s) => {
        const file = (String(s.art).match(/`([^`]+)\*`/) || [])[1];
        const name = s.icon.replace(/\*\*/g, '');
        const reason = (C.reasons.find((r) => name.startsWith(r.icon)) || {}).reason || '';
        return `<figure>${b.stage(file ? `<img src="${APP}${file}composite.svg" alt="${esc(name)} icon" style="width:120px;height:120px">` : '')}<figcaption>${esc(name)}<span>${esc(s.total)}: <b class="plix-num">${esc(s.threshold)}</b></span><span>"${esc(reason)}."</span></figcaption></figure>`;
      }).join('')}</div>` + b.note('The default icon is always the logo. Every alternate is flat: Tag or Flat finish, no gradients and no gloss. Thresholds come from <code>kept.json</code> and get tuned against real totals after launch.') },
      { id: 'counters', title: 'Counter rules', toc: 'Counters', html: (() => {
        const m = D.md.celebration.match(/\*\*Counter rules[^\n]*\n([\s\S]*?)\n### /);
        return m ? `<div class="md">${b.md(m[1]).html}</div>` : '';
      })() },
      { id: 'moment', title: 'The earned-icon moment', toc: 'Moment', html: `<p>A tier 3 moment: the earned icon lands with <code>sticker-settle</code> and a light haptic.</p>` +
        b.stage(`<div class="px-moment" style="max-width:320px"><img src="${APP}v3-tag/svg/02-blep-composite.svg" alt="" style="width:160px;height:160px"><p class="px-moment__head">You earned the Blep icon <span aria-hidden="true">🎉</span></p><p class="px-moment__body">You've helped 5 students. It's in Settings › App icon.</p><div style="display:grid;gap:var(--plix-space-4);width:100%">${ui.btn('filled', 'Use it', { block: true })}${ui.btn('text', 'Not now', { block: true })}</div></div>`) +
        b.table(['Slot', 'Copy', 'Note'], C.momentCopy.map((r) => [md(r.slot), md(r.copy), md(r.note)])) },
      { id: 'overlap', title: 'When moments overlap', toc: 'Overlap', html: (() => {
        const m = D.md.celebration.match(/\*\*When two moments land together:\*\*([\s\S]*)$/);
        return m ? `<div class="md">${b.md(m[1].trim()).html}</div>` : '';
      })() },
      { id: 'picker', title: 'In the icon picker', toc: 'Picker', html: `<p>On S62 an icon not yet earned shows how to earn it and the progress, never a lock (voice-and-tone §4.12):</p>` +
        b.table(['State', 'Copy'], [['Not yet earned', '"Earn this icon by helping 100 students." and "62 of 100 students" (example numbers)'], ['Earned', '"Earned"'], ['Current', '"Current"'], ['After switching', '"Your launcher may take a moment to show the new icon."']]) },
    ],
  });

  const EMPTY = [['S10 Library', 's10-empty-library', 'Scan your first class. Each subject stays one document.', 'Scan · Import PDF'], ['S11 Folder', 's11-empty-folder', 'Move documents here.', ''],
    ['S14 Saved', 's14-empty-saved', 'Save resources from Explore.', ''], ['S15 Downloads', 's15-empty-downloads', 'Downloads you make show up here, ready offline.', ''],
    ['S16 Shared with me', 's16-empty-shared', 'Files your friends send you land here.', ''], ['S31 No results', 's31-no-results', 'Nobody has shared this yet. Be the first.', 'Scan · Import']];
  page({
    id: 'empty-states', group: G, title: 'Empty states', keywords: 'empty states blank first run copy illustration',
    lede: 'Inviting, never guilty. Say what will live here, then offer the one action that fills it.',
    meta: '<span><b>Copy</b> voice-and-tone §4.4</span><span><b>Art</b> 05b spot pieces</span><span><b>Component</b> <a href="#/empty-state">Empty state</a></span>',
    sections: () => [
      { id: 'set', title: 'Every empty state', toc: 'The set', html: `<div class="artgrid">${EMPTY.map(([s, id, copy, btns]) => `<figure>${b.stage(art(id, ''))}<figcaption>${esc(copy)}<span>${esc(s)} · <code>${id}</code>${btns ? ` · Buttons: ${esc(btns)}` : ''}</span></figcaption></figure>`).join('')}</div>` +
        b.table(['Screen', 'Copy', 'Art'], [['S50 guest', 'Share your notes to join the thank-you wall. (Button: "Share notes")', '<span class="mute">none in 05b yet</span>'], ['S50 empty month', 'Be first this month.', '<span class="mute">none in 05b yet</span>'],
          ['S60 publications', 'Nothing published yet. Share what helped you.', '<span class="mute">none in 05b yet</span>'], ['S61 empty', 'Nothing published yet.', '<span class="mute">none in 05b yet</span>']]) },
      { id: 'rules', title: 'Rules', html: `<ul><li>Name what will live here, in the screen's own words ("Save resources from Explore.").</li><li>Offer the one action that fills it. Two at most (Scan and Import PDF).</li>
        <li>No guilt and no dead ends: never "Nothing to see here", never "You haven't…".</li><li>Use the 05b spot piece named for the screen ID, in its light or dark file.</li><li>Offline: say only what needs a connection, because documents and downloads still work.</li></ul>` },
    ],
  });
})();

/* Plix Phase 06 · Slice 1 · S41 Published, shared by S41-published/ and T2-published-toast/ (T2 = the tier 2 toast over S41). New file.
   States: live · review · queued · failed · fix · removed · worst. The S41 card says where the resource is; the T2 toast carries the celebration line,
   so the two never repeat each other ("It's live. Share it." lives only in the toast). Refs: Play Books points card (small, calm, floating),
   Quizlet result card, Strava share card from real data. */
(function () {
  'use strict';
  const { btn, art, note } = window.S1;
  const { esc, icon } = window.P;
  function published(state, withToast) {
    const worst = state === 'worst';
    const doc = worst ? { title: 'Introduction to Organic Chemistry and Biochemistry for Pre-Medical Students, Second Semester 2025/2026 revision pack', mb: 32.4, pages: 216 } : { title: 'MTH 101 notes', mb: 0.7, pages: 4 };
    const src = worst ? (() => { const W = PlixData.sets.worst.docs; W.forEach((d) => { if (!d.sessions[0].key) P.regDoc(d); }); return W[1]; })() : P.data.docs[0];
    const S = {
      live: ['s41-live-slot', `Your ${esc(doc.title)} are live`, 'Share the link with your class.', ['live', 'globe', 'Live'], true],
      review: ['s41-in-review', 'Sent for review', 'Usually within 24 h. We’ll tell you when it’s live.', ['review', 'clock', 'In review'], true],
      queued: ['s41-queued', 'Waiting to publish', 'It goes live on its own when you’re back online.', ['waiting', 'clock', 'Waiting to publish'], false],
      failed: ['s41-queued', 'Waiting to publish', 'Couldn’t publish. We’ll try again when your connection improves.', ['waiting', 'clock', 'Waiting to publish'], false],
      fix: ['s41-needs-fix', 'Needs a fix', 'Add the course code, then publish again.', ['needs-fix', 'alert', 'Needs a fix'], false],
      removed: ['s41-removed', 'Removed', 'It didn’t meet our rules. <a class="s1-link" href="#why">See why</a>', ['removed', 'xCircle', 'Removed'], false]
    };
    const peek = state === 'peek', firstLive = state === 'first';
    const key = worst || peek || firstLive ? 'live' : S[state] ? state : 'live';
    let [a, title, text, st, points] = S[key];
    if (worst) title = 'Your notes are live';
    // First publish: the Peek icon moment replaces the T2 toast, so the S41 card carries the tier 2 line itself (FR-PRF-06 v0.6, celebration.md).
    if (peek || firstLive) title = 'It’s live. Share it.';
    const card = `<div class="px-card s1-pubcard">${P.docPaper(src, 0, 'px-card__thumb paper--s', `${doc.title}, first page`)}
      <div class="px-card__body"><p class="px-card__title" dir="auto">${esc(doc.title)}</p><p class="px-card__meta">${P.mb(doc.mb)} · ${P.pages(doc.pages)}</p>
      <div class="s1-pubcard__row"><span class="px-status px-status--${st[0]}">${icon(st[1])}${st[2]}</span>${P.tag(window.S1.ME)}</div></div></div>`;
    // -slot art (05b slots.json): the live Tag of the signed-in student on the drawn kiss-cut. Core P.slotArt / P.sizeSlots (one rule for every slice).
    const artHtml = window.P.SLOTS[a] ? window.P.slotArt(a, window.S1.ME, 's1-sheet__art') : art(a, 's1-sheet__art');
    const head = `<div class="s1-center">${artHtml}<h2 class="s1-sheet__title" dir="auto">${title}</h2><p class="s1-sheet__text">${text}</p></div>`;
    const body = `${card}${points ? `<div class="s1-gap--s"></div>${note('info', 'You earn a point when 5 people open it. <a class="s1-link" href="#points">How points work</a>')}` : ''}<div class="s1-gap--s"></div>`;
    const foot = key === 'live' ? btn('Share', 'filled', { block: true, icon: 'share' }) + btn('Done', 'text', { block: true })
      : key === 'fix' ? btn('Fix', 'filled', { block: true, icon: 'edit' }) + btn('Not now', 'text', { block: true })
        : ['queued', 'failed'].includes(key) ? btn('Done', 'filled', { block: true }) + btn('My publications', 'text', { block: true })
          : btn('Done', 'filled', { block: true });
    // T2 fires only when it is really live (PM 2026-11-06). The toast carries the line only; Share is the sheet's (inspector #19). In review and offline get no toast.
    const T = { live: ['s41-live-slot', 'It’s live. Share it.', ''] };
    const t = T[key];
    // the earned-icon moment plays over the published sheet (A Peel, n095)
    const over = peek ? '<div class="app-overlay ep-host"></div>' : withToast && t ? `<div class="s1-toastslot"><div class="px-toast" role="status">${art(t[0])}<span class="px-toast__msg">${t[1]}</span>${t[2] ? `<button type="button" class="px-toast__act px-sl px-focusable">${t[2]}</button>` : ''}</div></div>` : '';
    window.S1.sheet({ screen: withToast ? 'T2' : 'S41', label: title.replace(/<[^>]+>/g, ''), backdrop: '../S12-first-document/index.html?v=live' /* once published (live, in review, waiting, needs a fix or removed), Publish leaves S12's actions */, head, body, foot, over,
      done: peek ? () => window.PlixEarned.mount(document.querySelector('.ep-host'), 'peek') : null });
    window.P.sizeSlots();
  }
  window.S1.published = published;
})();

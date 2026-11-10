/* Direction C · ledger row: code label · title, size and updated time · page count on the right. */
(function () {
  const { icon, esc } = window.P;
  // "MTH 101 notes" → MTH / 101. Documents without a course code get a file icon.
  const codeOf = (d) => { const m = (d.spec && d.spec.code) || ''; const r = /^([A-Za-z]{2,4})\s?(\d{3})/.exec(m || d.title); return r ? [r[1].toUpperCase(), r[2]] : m ? [m, ''] : null; };
  function codeLabel(d) { const c = codeOf(d); return `<span class="code" aria-hidden="true">${c ? `<b>${esc(c[0])}</b>${c[1] ? `<span>${c[1]}</span>` : ''}` : icon('files')}</span>`; }
  function ledgerRow(d, guest) {
    const flags = [P.status(d), guest ? '' : P.syncState(d)].filter(Boolean).join('');
    return `<button class="led px-sl" data-open-doc="${d.id}" aria-label="${esc(`${d.title}, ${P.sizePages(d)}, updated ${d.updated}${P.flagWords(d)}`)}">
      ${codeLabel(d)}
      <span class="led__body"><span class="led__title" dir="auto">${esc(d.title)}</span><span class="led__meta">${P.mb(d.mb)} · ${esc(d.updated)}</span>${flags ? `<span class="led__flags">${flags}</span>` : ''}</span>
      <span class="led__n" aria-hidden="true"><b>${P.num(d.pages)}</b><small>${d.pages === 1 ? 'page' : 'pages'}</small></span></button>`;
  }
  Object.assign(window.P, { ledgerRow, codeLabel, codeOf });
})();

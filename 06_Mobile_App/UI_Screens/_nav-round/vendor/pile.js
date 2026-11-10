/* Direction A · pile depth from page count: 1 → none, 2–4 → 1 sheet, 5–9 → 2, 10–19 → 3, 20–39 → 4, 40–99 → 5, 100+ → 6 (hero adds 2). */
(function () {
  const depth = (n) => (n >= 100 ? 6 : n >= 40 ? 5 : n >= 20 ? 4 : n >= 10 ? 3 : n >= 5 ? 2 : n >= 2 ? 1 : 0);
  function pile(d, cls = '', opts = {}) {
    const base = depth(d.pages), k = base + (base ? opts.extra || 0 : 0); // a 1-page document is one sheet, even in the hero
    let s = '';
    for (let i = k; i >= 1; i--) s += `<span class="pile__sheet${opts.newSheet && i === k ? ' is-new' : ''}" style="--i:${i}"></span>`;
    const paper = d.sessions ? P.docPaper(d, 0, `pile__top ${opts.paper || 'paper--m'}`) : P.paper(d.id, 0, `pile__top ${opts.paper || 'paper--m'}`, `${d.title}, first page`);
    return `<span class="pile ${cls}" style="--k:${k}" aria-hidden="${opts.hidden ? 'true' : 'false'}">${s}${paper}</span>`;
  }
  Object.assign(window.P, { pile, pileDepth: depth });
})();

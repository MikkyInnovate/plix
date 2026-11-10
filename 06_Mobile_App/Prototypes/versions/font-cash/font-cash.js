/* Three specimens and their Pick buttons. Picks go to the PM through /api/feedback; nothing changes in the app. */
(function () {
  const OPTIONS = [
    { k: 'A', name: 'SN Pro', face: '"FC SN"', top: true, why: 'The neatest of the three that has every letter we need, including ₦ and the Hausa ʼ.', cover: 'Every Yoruba, Igbo and Hausa letter, plus ₦.', link: 'https://fonts.google.com/specimen/SN+Pro' },
    { k: 'B', name: 'TikTok Sans', face: '"FC TikTok"', cover: 'Every letter and ₦. Only the Hausa ʼ mark is borrowed from a backup font.', link: 'https://fonts.google.com/specimen/TikTok+Sans' },
    { k: 'C', name: 'Montserrat', face: '"FC Mont"', cover: 'Every Yoruba, Igbo and Hausa letter, plus ₦. Wider than the other two.', link: 'https://fonts.google.com/specimen/Montserrat' }
  ];
  const SCREEN = '/f/06_Mobile_App/Prototypes/versions/font-cash/index.html';
  const LANG = 'Ẹ kú iṣẹ́, ọ̀rẹ́ mi · Ụlọ akwụkwọ · Ƙungiyar ɗalibai, ɓangaren ʼyan makaranta · ₦1,250';
  const list = document.getElementById('list');
  list.innerHTML = OPTIONS.map((o) => `
    <section class="fc-row" style="--fc-face: ${o.face.replace(/"/g, "'")}, system-ui, sans-serif">
      <div>
        <h2 class="plix-title-large fc-name">${o.k} · ${o.name}</h2>
        ${o.top ? '<p class="plix-label-large fc-top">Top pick</p>' : ''}
        ${o.why ? `<p class="plix-body-medium fc-why">${o.why}</p>` : ''}
        <p class="plix-body-small fc-meta">${o.cover} Weights 400 to 800. <a href="${o.link}" target="_blank" rel="noopener">OFL, Google Fonts</a></p>
        <button class="px-btn px-btn--${o.top ? 'filled' : 'outlined'} px-sl px-focusable" type="button" data-k="${o.k}">Pick ${o.k}</button>
        <p class="plix-body-small fc-status" role="status"></p>
      </div>
      <div class="fc-spec">
        <p class="fc-big">Savings</p>
        <p class="fc-amount">All set! $120.00</p>
        <p class="fc-app"><b>What are you studying?</b> Pick up to 3. We'll show matching notes first.</p>
        <p class="fc-lang">${LANG}</p>
      </div>
    </section>`).join('');

  list.addEventListener('click', async (e) => {
    const btn = e.target.closest('button[data-k]');
    if (!btn) return;
    const o = OPTIONS.find((x) => x.k === btn.dataset.k);
    const status = btn.nextElementSibling;
    btn.disabled = true; status.textContent = 'Sending';
    try {
      const r = await fetch('/api/feedback', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ mode: 'pick', note: `font-free: ${o.k} · ${o.name}`, screen: SCREEN, text: 'Font: free options close to your Cash App references' }) });
      if (!r.ok) throw new Error(r.status);
      status.textContent = 'Picked. Sent to the PM.';
    } catch (err) {
      status.textContent = 'That did not send. Try again.';
      btn.disabled = false;
    }
  });
})();

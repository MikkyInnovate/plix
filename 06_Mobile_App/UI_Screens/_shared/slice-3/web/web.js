/* Plix slice 3 · web mock-ups (W02, W03, 404): ?theme=light|dark forces a theme for the review board, and the page reports its height to the board. Demo only. */
(function () {
  var q = new URLSearchParams(location.search), th = q.get('theme');
  window.W = { q: q, theme: th, state: q.get('state') || '' };
  if (th) {
    document.documentElement.setAttribute('data-theme', th);
    var s = document.querySelector('[data-dark]'); if (s) s.remove();
    if (th === 'dark') document.querySelector('[data-logo]').src = '../../../03_Brand_Identity/shared/brand/logo/lockup/plix-lockup-horizontal-on-dark.svg';
  }
  addEventListener('load', function () { var id = q.get('fid'); if (id) parent.postMessage({ plixWeb: { id: id, h: document.documentElement.scrollHeight } }, '*'); });
})();

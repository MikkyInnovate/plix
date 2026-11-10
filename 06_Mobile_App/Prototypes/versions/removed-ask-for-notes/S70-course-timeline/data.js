// Demo data shared by S70 (course timeline) and S71 (ask sheet). FR-ASK. "Today" is fixed so the sample dates stay true to the demo.
window.PlixAsk = (() => {
  const TODAY = new Date(2026, 10, 10);
  const DAY = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'], MON = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const label = (d) => `${DAY[d.getDay()]} ${d.getDate()} ${MON[d.getMonth()]}`;
  // FR-ASK-02: today and up to 14 days back, never the future
  const days = Array.from({ length: 15 }, (_, i) => { const d = new Date(TODAY); d.setDate(d.getDate() - i); return label(d); });
  const LECTURES = [
    { key: 'Thu 5 Nov', need: 2 },
    { key: 'Tue 3 Nov', notes: { title: 'Limits and continuity', res: 'r14', mb: 0.8, pages: 6, by: { h: '@tolu', t: 'butter', e: '🐝' } } },
    { key: 'Thu 29 Oct', notes: { title: 'Functions and graphs', res: 'r14', mb: 1.4, pages: 9, by: { h: '@kemi', t: 'aqua', e: '🦉' } } },
    { key: 'Tue 27 Oct', notes: { title: 'Sets and number systems', res: 'r14', mb: 1.1, pages: 7, by: { h: '@chidi', t: 'coral', e: '🦊' } } }
  ];
  const short = (k) => k.split(' ').slice(0, 2).join(' ');
  const FULL = { Sun: 'Sunday', Mon: 'Monday', Tue: 'Tuesday', Wed: 'Wednesday', Thu: 'Thursday', Fri: 'Friday', Sat: 'Saturday' };
  const dayName = (k) => FULL[k.split(' ')[0]];
  const need = (n) => `${Number(n).toLocaleString('en')} ${n === 1 ? 'student needs' : 'students need'} this`;
  return { days, LECTURES, short, dayName, need };
})();

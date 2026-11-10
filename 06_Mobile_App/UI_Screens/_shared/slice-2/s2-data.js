/* Plix Phase 06 · slice 2 · DEMO data for Library and Explore in depth (S11, S14–S17, S31–S34, S42, S43).
   Every name, handle, note, count and size is an example, not a fact. Loads after _shared/data.js and reuses its people
   and Explore resources, so a resource looks the same on S30, S31, S32, Saved and Downloads.
   Same three sets as data.js: demo · worst (break-ui worst case) · one (every count at 1). "Today" is Thu 5 Nov 2026. */
(function () {
  'use strict';
  const PD = window.PlixData, people = PD.people;
  const T = (h, t, e) => ({ h, t, e });
  // two extra demo people for handle search ("@to…")
  Object.assign(people, { tobi: T('@tobi_k', 'sky', '🛹'), tomiwa: T('@tomiwa', 'iris', '🎨') });
  const uniOf = { '@tolu': 'UNILAG', '@kemi': 'UI', '@ade': 'OAU', '@chidi': 'UNN', '@wanjiru': 'University of Nairobi', '@kwame_a': 'University of Ghana', '@musa': 'LASU',
    '@tobi_k': 'OAU', '@tomiwa': 'UI', '@femi': 'OAU', '@ngozi': 'UI', '@bayo': 'UNN', '@lerato': 'Wits', '@ƙasim': 'ABU', '@jo': 'UI',
    '@oluwaseun_adebayo_okonkwo_ifeanyichukwu': 'Obafemi Awolowo University, Ile-Ife' };
  const X = (set) => PD.sets[set].explore;
  const find = (set, id) => Object.values(X(set)).flat().find((r) => r.id === id);
  const R = (id, title, type, uni, mb, pages, by, spec, extra = {}) => Object.assign({ id, title, type, uni, mb, pages, by: people[by], spec }, extra);
  const copy = (r, extra) => Object.assign({}, r, extra);

  // ---- resource detail fields (S32): subject, level, year, date; textbooks add a licence and a source ----
  const detail = { subject: 'Mathematics', level: '100 level', year: '2015–2023', date: '12 Oct 2026', downloads: 1204 };

  // ---- S11 · one folder (documents without sessions draw their first page from the spec) ----
  const fdoc = (id, title, pages, mb, updated, spec, sync = 'synced') => ({ id, title, pages, mb, updated, spec, sync });

  // ---- S16 · Shared with me ----
  // kind: copy = a private document sent as a snapshot · ref = a reference to a public resource (FR-SND-02/03)
  const item = (o) => Object.assign({ kind: 'copy', isNew: false, saved: false, removed: false }, o);

  const demo = {
    folder: { name: 'Past questions', docs: [
      fdoc('mthpq', 'MTH 101 past questions 2019–2023', 18, 2.1, '29 Oct', { kind: 'exam', subj: 'mth' }),
      fdoc('chmpq', 'CHM 102 past questions 2020–2024', 12, 1.6, '27 Oct', { kind: 'exam', subj: 'chm' }),
      fdoc('phypq', 'PHY 101 past questions 2018–2023', 16, 1.9, '20 Oct', { kind: 'exam', subj: 'phy' }, 'waiting'),
      fdoc('gstpq', 'GST 111 past questions', 10, 1.2, '14 Oct', { kind: 'exam', subj: 'gst' })] },
    saved: [
      copy(find('demo', 'r1'), { downloaded: true }), copy(find('demo', 'r9')), copy(find('demo', 'r6')),
      copy(find('demo', 'r2'), { downloaded: true }), copy(find('demo', 'r10')),
      R('s6', 'PHY 102 lab report guide', 'Study materials', 'UNN', 1.0, 9, 'bayo', { kind: 'handout', subj: 'phy', title: 'PHY 102 lab report guide' }, { removed: true })],
    downloads: [
      copy(find('demo', 'r1'), { when: 'Today 10:00' }), copy(find('demo', 'r2'), { when: 'Tue 16:00' }), copy(find('demo', 'r11'), { when: 'Mon 9:00' }),
      copy(find('demo', 'r3'), { when: '28 Oct' }), copy(find('demo', 'r7'), { when: '21 Oct' })],
    phone: { used: 24.1, total: 32 },
    requests: [
      { by: people.wanjiru, r: copy(find('demo', 'r7')), when: '1 h ago' },
      { by: people.kwame, r: copy(find('demo', 'r6')), when: 'Yesterday' }],
    shared: [
      item({ by: people.tolu, note: 'Tutorial 3 answers, check Q4', r: copy(find('demo', 'r14')), when: '2 h ago', isNew: true }),
      item({ by: people.kemi, note: 'For Friday’s practical', r: copy(find('demo', 'r2')), kind: 'ref', when: 'Yesterday', isNew: true }),
      item({ by: people.ade, note: '', r: copy(find('demo', 'r3')), when: 'Tue 18:00', isNew: true }),
      item({ by: people.chidi, note: 'The one I said in class', r: copy(find('demo', 'r4')), kind: 'ref', when: 'Mon 13:00', saved: true }),
      item({ by: people.musa, note: 'Old CSC notes', r: R('x5', 'CSC 101 lecture slides', 'Lecture notes', 'LASU', 2.2, 20, 'musa', { kind: 'handout', subj: 'csc', title: 'CSC 101 lecture slides' }), kind: 'ref', when: '29 Oct', removed: true })],
    query: 'MTH 101',
    results: [
      copy(find('demo', 'r1'), detail),
      R('q2', 'MTH 101 lecture notes, weeks 1–6', 'Lecture notes', 'University of Ghana', 3.6, 34, 'kwame', { kind: 'notes', subj: 'mth', code: 'MTH 101' }, { code: 'MTH 101', helped: 88 }),
      copy(find('demo', 'r14')),
      R('q4', 'MTH 101 sets and logic summary', 'Study materials', 'OAU', 0.6, 4, 'ade', { kind: 'handout', subj: 'mth', title: 'MTH 101 sets and logic summary' }, { code: 'MTH 101', helped: 41 }),
      R('q5', 'MTH 101 past questions 2019–2023', 'Past questions', 'UI', 1.8, 15, 'femi', { kind: 'exam', subj: 'mth' }, { code: 'MTH 101', helped: 57 }),
      R('q6', 'Open Calculus 1, chapters 1–4', 'Textbook', 'UNN', 6.2, 96, 'chidi', { kind: 'handout', subj: 'mth', title: 'Open Calculus 1' }, { code: 'MTH 101', licence: 'CC BY 4.0', source: 'opencalculus.example.org' })],
    resource: copy(find('demo', 'r1'), detail),
    textbook: { id: 'q6', title: 'Open Calculus 1, chapters 1–4', type: 'Textbook', uni: 'UNN', mb: 6.2, pages: 96, by: people.chidi, spec: { kind: 'handout', subj: 'mth', title: 'Open Calculus 1' },
      code: 'MTH 101', subject: 'Mathematics', level: '100 level', year: '2024', date: '2 Nov 2026', downloads: 64, helped: 12, licence: 'CC BY 4.0', source: 'opencalculus.example.org' },
    recents: [people.tolu, people.kemi, people.ade, people.chidi],
    typed: '@to', matches: [people.tolu, people.tobi, people.tomiwa], closed: ['@tomiwa'],
    picked: [people.tolu, people.kemi, people.ade], note: 'Weeks 1 to 8. Page 31 has the worked example.'
  };

  const L = people.long;
  const worst = {
    folder: { name: 'Second-semester practicals and lab reports for every course this year', docs: null }, // null = every worst-case document
    saved: [
      copy(find('worst', 'w1'), { downloaded: true }), copy(find('worst', 'w2')), copy(find('worst', 'w5')), copy(find('worst', 'w3')),
      R('ws5', 'الكيمياء العامة ١٠١ – أسئلة الامتحانات السابقة مع الحلول الكاملة', 'Past questions', 'Cairo University', 3.2, 40, 'kasim', { kind: 'exam', subj: 'chm' }, { removed: true })],
    downloads: [
      copy(find('worst', 'w1'), { when: 'Today 10:00' }), copy(find('worst', 'w5'), { when: 'Tue 16:00' }), copy(find('worst', 'w2'), { when: 'Mon 9:00' }), copy(find('worst', 'w6'), { when: '1 Oct' })],
    phone: { used: 31.6, total: 32 },
    requests: [
      { by: L, r: copy(find('worst', 'w1')), when: 'Just now' },
      { by: people.jo, r: copy(find('worst', 'w2')), when: '3 Oct' }],
    shared: [
      item({ by: L, note: 'Ẹ jọ̀wọ́ ẹ ka ojú ìwé 212 sí 240 kí ìdánwò Ọjọ́bọ̀ tó dé, àwọn ìbéèrè tó wà níbẹ̀ ṣe pàtàkì gan-an, ó ṣeun púpọ̀ o', r: copy(find('worst', 'w1')), kind: 'ref', when: 'Just now', isNew: true }),
      item({ by: people.jo, note: 'Q', r: copy(find('worst', 'w2')), when: '2 min ago', isNew: true }),
      item({ by: people.kwame, note: '第三章的例题在第五页', r: copy(find('worst', 'w3')), when: 'Yesterday', saved: true }),
      item({ by: people.kasim, note: '', r: copy(find('worst', 'w4')), kind: 'ref', when: '1 Oct', removed: true })],
    query: 'Ẹ̀kọ́ nípa Ìṣirò 101 àwọn ìbéèrè ìdánwò',
    results: [copy(find('worst', 'w1'), { subject: 'Mathematics', level: '100 level', year: '2009–2024', date: '3 Nov 2026', downloads: 99999 }), copy(find('worst', 'w2')), copy(find('worst', 'w3')), copy(find('worst', 'w5')), copy(find('worst', 'w4'))],
    resource: copy(find('worst', 'w1'), { subject: 'Mathematics and Statistics (combined honours)', level: '100 level', year: '2009–2024', date: '3 Nov 2026', downloads: 99999 }),
    textbook: null,
    recents: [L, people.jo, people.kasim, people.wanjiru],
    typed: '@oluwaseun_adebayo', matches: [L], closed: [],
    picked: [L, people.jo, people.tolu, people.kemi, people.ade, people.chidi, people.wanjiru, people.kwame, people.musa, people.lerato],
    note: 'Ẹ jọ̀wọ́ ẹ ka ojú ìwé 212 sí 240 kí ìdánwò Ọjọ́bọ̀ tó dé. Àwọn ìbéèrè tó wà níbẹ̀ ṣe pàtàkì gan-an fún gbogbo wa, ó ṣeun púpọ̀.'.slice(0, 140)
  };

  const one = {
    folder: { name: 'Past questions', docs: [fdoc('mthpq', 'MTH 101 past questions 2019–2023', 1, 0.2, '29 Oct', { kind: 'exam', subj: 'mth' })] },
    saved: [copy(find('one', 'r1'), { downloaded: true })],
    downloads: [copy(find('one', 'r1'), { when: 'Today 10:00' })],
    phone: { used: 1.0, total: 32 },
    requests: [{ by: people.wanjiru, r: copy(find('demo', 'r7'), { pages: 1, mb: 0.1 }), when: '1 h ago' }],
    shared: [item({ by: people.tolu, note: 'Q4', r: copy(find('demo', 'r14'), { pages: 1, mb: 0.1 }), when: '2 h ago', isNew: true })],
    query: 'MTH 101',
    results: [copy(find('one', 'r1'), Object.assign({}, detail, { downloads: 1 }))],
    resource: copy(find('one', 'r1'), Object.assign({}, detail, { downloads: 1, helped: 1 })),
    textbook: null,
    recents: [people.tolu], typed: '@to', matches: [people.tolu], closed: [], picked: [people.tolu], note: 'Q4'
  };

  // Prototype hook (06_Mobile_App/Prototypes/, only with ?proto=1&fresh=week): the same student a week later has saved two
  // resources (one downloaded) and received two; the review boards never set it.
  const pq = new URLSearchParams(location.search);
  if (pq.has('proto') && pq.get('fresh') === 'week') Object.assign(one, {
    saved: [copy(find('demo', 'r1'), { downloaded: true }), copy(find('demo', 'r9'))],
    downloads: [copy(find('demo', 'r1'), { when: 'Tue 18:00' })],
    requests: [{ by: people.wanjiru, r: copy(find('demo', 'r7')), when: '1 h ago' }],
    shared: [
      item({ by: people.tolu, note: 'Tutorial 3 answers, check Q4', r: copy(find('demo', 'r14')), when: '2 h ago', isNew: true }),
      item({ by: people.kemi, note: 'For Friday’s practical', r: copy(find('demo', 'r2')), kind: 'ref', when: 'Yesterday', isNew: true })],
    phone: { used: 3.1, total: 32 }, recents: [people.tolu, people.kemi], matches: [people.tolu, people.tobi, people.tomiwa], picked: [people.tolu]
  });

  // Prototype hook (?proto=1&res=<id>): S32 and S33 show the resource that was tapped, with its own details. Downloads, dates and
  // levels are made up per resource like the rest of this file; the textbook keeps its licence and source.
  const res = pq.has('proto') ? pq.get('res') : null;
  if (res) {
    const SUBJ = { mth: 'Mathematics', sma: 'Mathematics', chm: 'Chemistry', phy: 'Physics', bio: 'Biology', csc: 'Computer Science', eco: 'Economics', gst: 'Use of English' };
    const r = res === 'q6' ? demo.textbook : find('demo', res) || demo.results.find((x) => x.id === res);
    if (r && res !== 'q6') {
      const n = Number(String(r.id).replace(/\D/g, '')) || 1, yrs = (r.title.match(/\d{4}–\d{4}/) || [''])[0];
      demo.resource = copy(r, { subject: SUBJ[(r.spec || {}).subj] || '', level: '100 level', year: yrs, date: `${1 + (n * 5) % 27} Oct 2026`, downloads: r.helped ? r.helped * 3 + n : 20 + n * 7 });
    } else if (r) demo.resource = r;
  }

  window.S2D = { sets: { demo, worst, one }, uniOf };
})();

/* Plix Phase 06 · DEMO data for the anchor screens. Every name, handle, count and size is an example, not a fact.
   Three datasets go through the same boundary (P.data): demo, worst (break-ui worst case) and one (every count at 1).
   "Today" for the demo is Thu 5 Nov 2026. */
(function () {
  'use strict';
  const T = (h, t, e) => ({ h, t, e });
  const people = {
    me: T('@ifeoma', 'apricot', '🦒'),
    tolu: T('@tolu', 'butter', '🐝'), ade: T('@ade', 'coral', '🍊'), kemi: T('@kemi', 'teal', '🧪'), chidi: T('@chidi', 'aqua', '🐢'),
    kasim: T('@ƙasim', 'cocoa', '☕'), kwame: T('@kwame_a', 'sky', '📐'), wanjiru: T('@wanjiru', 'iris', '🎻'), musa: T('@musa', 'night', '🌙'),
    femi: T('@femi', 'sand', '🎧'), ngozi: T('@ngozi', 'iris', '🌻'), bayo: T('@bayo', 'night', '🚲'), lerato: T('@lerato', 'aqua', '🌿'),
    long: T('@oluwaseun_adebayo_okonkwo_ifeanyichukwu', 'teal', '🦉'), jo: T('@jo', 'coral', '🐙')
  };

  // ---- dates ----
  let TODAY = new Date(2026, 10, 5, 12, 0); // Thu 5 Nov 2026 (the prototype's "a week later" moves it to Thu 12 Nov)
  let WEEK_START = new Date(2026, 10, 2); // Mon
  const DAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  const hm = (d) => `${d.getHours()}:${String(d.getMinutes()).padStart(2, '0')}`;
  // Session divider label: this week "Tue 9:00", earlier "27 Oct 9:00" (copy deck S12 divider)
  const label = (d) => (d >= WEEK_START ? `${DAYS[d.getDay()]} ${hm(d)}` : `${d.getDate()} ${MONTHS[d.getMonth()]} ${hm(d)}`);
  const short = (d) => (d >= WEEK_START ? `${DAYS[d.getDay()]} ${hm(d)}` : `${d.getDate()} ${MONTHS[d.getMonth()]}`);
  const handDate = (d) => `${d.getDate()}/${d.getMonth() + 1}/${String(d.getFullYear()).slice(2)}`;
  const D = (m, day, h = 9) => new Date(2026, m - 1, day, h, 0);

  // Build sessions for a document: dates (newest last) and page counts.
  function sess(dates, counts) { return dates.map((d, i) => ({ date: d, n: counts[i] })); }
  function spread(total, last, every = 3.5) {
    // back-fill sessions for a document of `total` pages ending on date `last`
    const out = []; let left = total; let d = new Date(last); let k = 0;
    while (left > 0) {
      const n = Math.min(left, 2 + ((k * 7 + total) % 4));
      out.unshift({ date: new Date(d), n }); left -= n; k++;
      d = new Date(d.getTime() - Math.round(every * 86400000) - (k % 2) * 86400000);
      d.setHours(new Date(last).getHours(), 0, 0, 0); // classes start on the hour (fractional spacing gave "4:12")
    }
    return out;
  }

  // ---- documents ----
  const mthSessions = sess([D(9, 15), D(9, 17), D(9, 22), D(9, 24), D(9, 29), D(10, 1), D(10, 6), D(10, 8), D(10, 13), D(10, 20), D(10, 27), D(11, 3)], [3, 4, 3, 5, 4, 3, 4, 2, 5, 4, 5, 4]);
  const doc = (o) => {
    o.sessions = o.sessions || spread(o.pages, o.updatedAt, o.every);
    o.updated = short(o.updatedAt);
    o.thisWeek = o.updatedAt >= WEEK_START;
    return o;
  };
  const demoDocs = [
    doc({ id: 'mth101', title: 'MTH 101 notes', pages: 46, mb: 8.2, updatedAt: D(11, 3, 9), sessions: mthSessions, spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' }, sync: 'synced' }),
    doc({ id: 'chm102', title: 'CHM 102 notes', pages: 31, mb: 5.6, updatedAt: D(11, 2, 14), spec: { kind: 'notes', subj: 'chm', code: 'CHM 102' }, sync: 'synced' }),
    doc({ id: 'phy101', title: 'PHY 101 notes', pages: 28, mb: 4.9, updatedAt: D(11, 2, 11), spec: { kind: 'notes', subj: 'phy', code: 'PHY 101' }, sync: 'waiting' }),
    doc({ id: 'gst111', title: 'GST 111 notes', pages: 19, mb: 2.3, updatedAt: D(10, 30, 10), spec: { kind: 'notes', subj: 'gst', code: 'GST 111' }, sync: 'synced', status: 'live', helped: 5 }),
    doc({ id: 'mthpq', title: 'MTH 101 past questions 2019–2023', pages: 18, mb: 2.1, updatedAt: D(10, 29, 16), spec: { kind: 'exam', subj: 'mth' }, sync: 'synced', folder: 'pq' }),
    doc({ id: 'bio101', title: 'BIO 101 notes', pages: 22, mb: 3.8, updatedAt: D(10, 28, 12), spec: { kind: 'notes', subj: 'bio', code: 'BIO 101' }, sync: 'synced' }),
    doc({ id: 'csc101', title: 'CSC 101 practicals', pages: 9, mb: 1.4, updatedAt: D(10, 27, 15), spec: { kind: 'notes', subj: 'csc', code: 'CSC 101' }, sync: 'failed', folder: 'prac' }),
    doc({ id: 'form', title: 'Hostel accommodation form', pages: 2, mb: 0.4, updatedAt: D(10, 12, 13), spec: { kind: 'form' }, sync: 'synced', folder: 'forms' })
  ];
  const demoFolders = [{ id: 'pq', name: 'Past questions', n: 4 }, { id: 'prac', name: 'Practicals', n: 1 }, { id: 'forms', name: 'Forms', n: 1 }];

  const worstDocs = [
    doc({ id: 'yor', title: 'Ẹ̀kọ́ nípa Ìṣirò 101: àkọsílẹ̀ kíláàsì láti ọ̀sẹ̀ kẹta sí ọ̀sẹ̀ kẹjọ', pages: 300, mb: 49.9, updatedAt: D(11, 3, 9), every: 1.2, spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' }, sync: 'failed', status: 'live', helped: 99999 }),
    doc({ id: 'long', title: 'Introduction to Organic Chemistry and Biochemistry for Pre-Medical Students, Second Semester 2025/2026 revision pack', pages: 212, mb: 31.7, updatedAt: D(11, 2, 14), every: 1.5, spec: { kind: 'handout', subj: 'chm' }, sync: 'waiting' }),
    doc({ id: 'zh', title: '高等数学（一）课堂笔记 第三章 导数与微分', pages: 1, mb: 0.1, updatedAt: D(11, 2, 8), spec: { kind: 'notes', subj: 'mth', code: '高数' }, sync: 'synced' }),
    doc({ id: 'ar', title: 'الكيمياء العامة ١٠١ – ملاحظات المحاضرة', pages: 120, mb: 18.4, updatedAt: D(10, 28, 12), every: 2, spec: { kind: 'notes', subj: 'chm', code: 'CHM 101' }, sync: 'synced' }),
    doc({ id: 'q', title: 'Q', pages: 1, mb: 0.1, updatedAt: D(10, 20, 9), spec: { kind: 'exam', subj: 'phy' }, sync: 'synced' }),
    doc({ id: 'hi', title: 'हिंदी व्याकरण नोट्स', pages: 7, mb: 0.9, updatedAt: D(9, 30, 9), spec: { kind: 'notes', subj: 'gst', code: 'HIN 101' }, sync: 'synced', status: 'review' })
  ];
  const worstFolders = [{ id: 'f1', name: 'Second-semester practicals and lab reports for every course this year', n: 0 }, { id: 'f2', name: 'Ọ̀rọ̀', n: 1 }, { id: 'f3', name: 'Archive', n: 99999 }];

  const oneDocs = [doc({ id: 'one', title: 'MTH 101 notes', pages: 1, mb: 0.2, updatedAt: D(11, 3, 9), spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' }, sync: 'synced', status: 'live', helped: 1 })];
  const oneFolders = [{ id: 'pq', name: 'Past questions', n: 1 }];

  // ---- Explore resources ----
  const R = (id, title, type, uni, mb, pages, by, spec, extra = {}) => Object.assign({ id, title, type, uni, mb, pages, by: people[by], spec }, extra);
  const demoExplore = {
    fresher: [
      R('r1', 'MTH 101 past questions 2015–2023', 'Past questions', 'UNILAG', 2.1, 18, 'tolu', { kind: 'exam', subj: 'mth' }, { code: 'MTH 101', helped: 312 }),
      R('r2', 'CHM 101 practical manual', 'Study materials', 'UI', 3.4, 24, 'kemi', { kind: 'handout', subj: 'chm', title: 'CHM 101 practical manual' }, { code: 'CHM 101', helped: 140 }),
      R('r3', 'GST 111 Use of English summary', 'Lecture notes', 'OAU', 0.9, 12, 'ade', { kind: 'notes', subj: 'gst', code: 'GST 111' }, { code: 'GST 111', helped: 96 }),
      R('r4', 'PHY 101 mechanics notes', 'Lecture notes', 'UNN', 4.6, 31, 'chidi', { kind: 'notes', subj: 'phy', code: 'PHY 101' }, { code: 'PHY 101', helped: 75 }),
      R('r5', 'BIO 101 cell biology diagrams', 'Lecture notes', 'ABU', 2.8, 15, 'kasim', { kind: 'notes', subj: 'bio', code: 'BIO 101' }, { code: 'BIO 101', helped: 61 })
    ],
    foryou: [
      R('r6', 'MTH 102 calculus worked examples', 'Lecture notes', 'University of Ghana', 3.0, 26, 'kwame', { kind: 'notes', subj: 'mth', code: 'MTH 102' }, { code: 'MTH 102' }),
      R('r7', 'SMA 101 past questions 2018–2024', 'Past questions', 'University of Nairobi', 1.9, 14, 'wanjiru', { kind: 'exam', subj: 'sma' }, { code: 'SMA 101' }),
      R('r8', 'CSC 101 flowcharts and algorithms', 'Lecture notes', 'LASU', 1.2, 10, 'musa', { kind: 'notes', subj: 'csc', code: 'CSC 101' }, { code: 'CSC 101' })
    ],
    popular: [
      R('r9', 'GST 111 past questions 2010–2023', 'Past questions', 'OAU', 1.6, 22, 'femi', { kind: 'exam', subj: 'gst' }, { code: 'GST 111', helped: 212 }),
      R('r10', 'CHM 101 past questions 2016–2023', 'Past questions', 'UI', 2.4, 20, 'ngozi', { kind: 'exam', subj: 'chm' }, { code: 'CHM 101', helped: 187 }),
      R('r11', 'PHY 101 formula sheet', 'Study materials', 'UNN', 0.3, 2, 'bayo', { kind: 'notes', subj: 'phy', code: 'PHY 101' }, { code: 'PHY 101', helped: 154 })
    ],
    newest: [
      R('r12', 'ECO 101 demand and supply', 'Lecture notes', 'Wits', 1.1, 8, 'lerato', { kind: 'notes', subj: 'eco', code: 'ECO 101' }, { code: 'ECO 101', ago: '2 h ago' }),
      R('r13', 'PHY 101 past questions 2019–2024', 'Past questions', 'UNN', 1.3, 12, 'chidi', { kind: 'exam', subj: 'phy' }, { code: 'PHY 101', ago: '5 h ago' }),
      R('r14', 'MTH 101 tutorial sheet 3 solutions', 'Lecture notes', 'UNILAG', 0.8, 6, 'tolu', { kind: 'notes', subj: 'mth', code: 'MTH 101' }, { code: 'MTH 101', ago: 'Yesterday' })
    ]
  };
  const worstExplore = {
    fresher: [
      R('w1', 'Ẹ̀kọ́ nípa Ìṣirò 101: àwọn ìbéèrè ìdánwò àtijọ́ láti 2009 sí 2024 pẹ̀lú ìdáhùn', 'Past questions', 'Obafemi Awolowo University, Ile-Ife', 49.9, 300, 'long', { kind: 'exam', subj: 'mth' }, { code: 'MTH 101', helped: 99999 }),
      R('w2', 'Q', 'Past questions', 'UI', 0.1, 1, 'jo', { kind: 'exam', subj: 'phy' }, { code: 'PHY 101', helped: 1 }),
      R('w3', '高等数学 期末复习 全部章节 例题与习题答案', 'Lecture notes', 'Peking University', 12.3, 88, 'kwame', { kind: 'notes', subj: 'mth', code: 'MTH 101' }, { code: 'MTH 101', helped: 0 }),
      R('w4', 'الكيمياء العامة ١٠١ – أسئلة الامتحانات السابقة', 'Past questions', 'Cairo University', 3.2, 40, 'kasim', { kind: 'exam', subj: 'chm' }, { code: 'CHM 101' })
    ],
    foryou: [
      R('w5', 'Introduction to Organic Chemistry and Biochemistry for Pre-Medical Students, Second Semester revision pack', 'Study materials', 'University of the Witwatersrand, Johannesburg', 31.7, 212, 'long', { kind: 'handout', subj: 'chm' }, { code: 'CHM 102' }),
      R('w6', 'हिंदी व्याकरण नोट्स', 'Lecture notes', 'University of Delhi', 0.9, 7, 'lerato', { kind: 'notes', subj: 'gst', code: 'HIN 101' }, {})
    ],
    popular: [
      R('w7', 'GST 111 past questions 2010–2023 with marking guide and examiner comments', 'Past questions', 'OAU', 1.6, 22, 'long', { kind: 'exam', subj: 'gst' }, { code: 'GST 111', helped: 99999 }),
      R('w8', 'PHY 101 formula sheet', 'Study materials', 'UNN', 0.3, 1, 'jo', { kind: 'notes', subj: 'phy' }, { code: 'PHY 101', helped: 1 })
    ],
    newest: [
      R('w9', 'Ọ̀rọ̀', 'Lecture notes', 'UNILAG', 0.1, 1, 'long', { kind: 'notes', subj: 'gst' }, { code: 'YOR 101', ago: 'Just now' })
    ]
  };
  const oneExplore = {
    fresher: [demoExplore.fresher[0]].map((r) => Object.assign({}, r, { pages: 1, helped: 1 })),
    foryou: [Object.assign({}, demoExplore.foryou[0], { pages: 1 })],
    popular: [Object.assign({}, demoExplore.popular[0], { pages: 1, helped: 1 })],
    newest: [Object.assign({}, demoExplore.newest[0], { pages: 1 })]
  };

  const sets = {
    demo: { docs: demoDocs, folders: demoFolders, explore: demoExplore, libraryBadge: 2, shared: 3, saved: 12, downloads: 5 },
    worst: { docs: worstDocs, folders: worstFolders, explore: worstExplore, libraryBadge: 99999, shared: 99999, saved: 0, downloads: 1 },
    one: { docs: oneDocs, folders: oneFolders, explore: oneExplore, libraryBadge: 1, shared: 1, saved: 1, downloads: 1 }
  };

  // Prototype hooks (06_Mobile_App/Prototypes/, only with ?proto=1; boards never set them):
  // me=<handle>|<tag colour>|<emoji> is the Tag made in the prototype's S06, so "you" is the same person on every screen.
  // fresh=1 turns the "one" set into the fresher's first document (MTH 101 notes, 4 pages, Thu 12:00; pub=1 once published), nothing received yet.
  // fresh=week is the same student a week later: today is Thu 12 Nov, the MTH 101 notes have grown by three classes, two items saved, two received.
  const pq = new URLSearchParams(location.search);
  if (pq.has('proto')) {
    const m = (pq.get('me') || '').split('|');
    if (m.length === 3 && m[0]) Object.assign(people.me, { h: m[0].startsWith('@') ? m[0] : `@${m[0]}`, t: m[1], e: m[2] });
    if (pq.get('fresh') === '1') {
      const first = new Date(2026, 10, 5, 12, 0);
      sets.one.docs = [doc({ id: 'one', title: 'MTH 101 notes', pages: 4, mb: 0.7, updatedAt: first, sessions: [{ date: first, n: 4 }], spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' }, sync: 'synced', status: pq.get('pub') === '1' ? 'live' : undefined })];
      sets.one.folders = []; sets.one.libraryBadge = 0; sets.one.shared = 0; sets.one.saved = 0; sets.one.downloads = 0;
    }
    if (pq.get('fresh') === 'week') {
      TODAY = new Date(2026, 10, 12, 12, 0); WEEK_START = new Date(2026, 10, 9);
      const at = (day) => new Date(2026, 10, day, 12, 0);
      sets.one.docs = [doc({ id: 'one', title: 'MTH 101 notes', pages: 14, mb: 2.4, updatedAt: at(12), sessions: sess([at(5), at(9), at(10), at(12)], [4, 4, 3, 3]), spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' }, sync: 'synced', status: pq.get('pub') === '1' ? 'live' : undefined })];
      sets.one.folders = []; sets.one.libraryBadge = 2; sets.one.shared = 2; sets.one.saved = 2; sets.one.downloads = 1;
    }
  }

  window.PlixData = { people, sets, label, short, handDate, TODAY };
})();

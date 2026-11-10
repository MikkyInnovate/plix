/* Plix Phase 06 · Slice 3 DEMO data (Leaderboard, Me, Settings). Every handle, number, university and title is made up for the demo.
   Three sets, picked by ?data=: demo · worst (break-ui worst case) · one (every count at 1). People come from _shared/data.js (PlixData.people). */
(function () {
  'use strict';
  const P = window.PlixData.people;
  const T = (h, t, e) => ({ h, t, e });
  // leaderboard row: [person, university, points, helped]
  const row = (p, uni, pts, helped) => ({ p, uni, pts, helped });
  const month = [
    row(P.ade, 'UNILAG', 42, 312), row(P.kemi, 'OAU', 32, 240), row(P.femi, 'UNN', 24, 180),
    row(P.tolu, 'UNILAG', 19, 95), row(P.wanjiru, 'University of Nairobi', 16, 80), row(P.bayo, 'UI', 15, 75), row(P.chidi, 'UNN', 14, 70),
    row(P.ngozi, 'UNILORIN', 12, 60), row(P.kasim, 'ABU', 11, 55), row(P.kwame, 'University of Ghana', 10, 50), row(P.lerato, 'Wits', 9, 45),
    row(P.musa, 'LASU', 9, 41), row(T('@zainab', 'sand', '🌵'), 'BUK', 8, 40), row(T('@obi', 'sky', '🛰️'), 'UNIBEN', 8, 38)
  ];
  const allTime = [
    row(P.kemi, 'OAU', 318, 2140), row(P.ade, 'UNILAG', 296, 1980), row(P.wanjiru, 'University of Nairobi', 211, 1402),
    row(P.femi, 'UNN', 188, 1220), row(P.tolu, 'UNILAG', 160, 1012), row(P.kwame, 'University of Ghana', 141, 930), row(P.ngozi, 'UNILORIN', 122, 801),
    row(P.chidi, 'UNN', 118, 760), row(P.bayo, 'UI', 97, 615), row(P.kasim, 'ABU', 90, 588), row(P.lerato, 'Wits', 84, 540), row(P.musa, 'LASU', 77, 499)
  ];
  const worst = [
    row(P.long, 'Obafemi Awolowo University, Ile-Ife', 99999, 99999), row(P.jo, 'UI', 99998, 1), row(T('@ọ̀rẹ́_ṣadé', 'butter', '🌻'), 'University of the Witwatersrand, Johannesburg', 1204, 0),
    row(T('@x', 'coral', '🐙'), 'Q', 1, 1), row(T('@محمد_الكيميائي', 'teal', '🧪'), 'Cairo University', 99, 1), row(T('@李小龙_学习笔记', 'sky', '📐'), 'Peking University', 12, 99999),
    row(T('@aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa', 'night', '🌙'), 'University of Ilorin', 1, 5), row(P.kasim, 'Ahmadu Bello University, Zaria', 1, 1)
  ];
  const one = [row(P.ade, 'UNILAG', 1, 1)];

  // my publications: status live · review · needs-fix · removed · hidden · private · waiting
  const pub = (id, title, mb, pages, status, helped, extra = {}) => Object.assign({ id, title, mb, pages, status, helped, spec: { kind: 'notes', subj: 'gst', code: title.slice(0, 7) } }, extra);
  const myPubs = [
    pub('gst111', 'GST 111 notes', 2.3, 19, 'live', 35, { spec: { kind: 'notes', subj: 'gst', code: 'GST 111' } }),
    pub('mthpq', 'MTH 101 past questions 2019–2023', 2.1, 18, 'review', 0, { spec: { kind: 'exam', subj: 'mth' } }),
    pub('phy101', 'PHY 101 notes', 4.9, 28, 'live', 12, { spec: { kind: 'notes', subj: 'phy', code: 'PHY 101' } })
  ];
  const worstPubs = [
    pub('yor', 'Ẹ̀kọ́ nípa Ìṣirò 101: àkọsílẹ̀ kíláàsì láti ọ̀sẹ̀ kẹta sí ọ̀sẹ̀ kẹjọ', 49.9, 300, 'live', 99999, { spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' } }),
    pub('long', 'Introduction to Organic Chemistry and Biochemistry for Pre-Medical Students, Second Semester 2025/2026 revision pack', 31.7, 212, 'needs-fix', 0, { spec: { kind: 'handout', subj: 'chm' } }),
    pub('ar', 'الكيمياء العامة ١٠١ – ملاحظات المحاضرة', 18.4, 120, 'review', 0, { spec: { kind: 'notes', subj: 'chm', code: 'CHM 101' } }),
    pub('q', 'Q', 0.1, 1, 'removed', 1, { spec: { kind: 'exam', subj: 'phy' } }),
    pub('hi', 'हिंदी व्याकरण नोट्स', 0.9, 7, 'hidden', 4, { spec: { kind: 'notes', subj: 'gst', code: 'HIN 101' } }),
    pub('pv', 'ECO 101 tutorial answers', 1.2, 9, 'private', 22, { spec: { kind: 'notes', subj: 'gst', code: 'ECO 101' } }),
    pub('zh', '高等数学（一）课堂笔记 第三章 导数与微分', 0.1, 1, 'waiting', 0, { spec: { kind: 'notes', subj: 'mth', code: '高数' } })
  ];
  const onePubs = [pub('one', 'MTH 101 notes', 0.2, 1, 'live', 1, { spec: { kind: 'notes', subj: 'mth', code: 'MTH 101' } })];
  // Prototype hook (06_Mobile_App/Prototypes/, only with ?proto=1): the published document is the student's own MTH 101 notes at their real size
  const pq = new URLSearchParams(location.search), fr = pq.has('proto') ? pq.get('fresh') : null;
  if (fr === '1' || fr === 'week') Object.assign(onePubs[0], { helped: 0 }, fr === '1' ? { mb: 0.7, pages: 4 } : { mb: 2.4, pages: 14 }); // just published: no points, no one helped yet
  const protoTotals = fr === '1' || fr === 'week' ? { published: pq.get('pub') === '1' ? 1 : 0, helped: 0, sent: 0, pages: fr === '1' ? 4 : 14 } : null;

  // running totals (never go down) and earned icons (celebration.md "Ship Six")
  const totals = { demo: { published: 3, helped: 35, sent: 3, pages: 62 }, worst: { published: 99999, helped: 99999, sent: 99999, pages: 99999 }, one: protoTotals || { published: 1, helped: 1, sent: 1, pages: 1 } };

  const me = {
    demo: { tag: P.me, uni: 'UNN', rank: 142, pts: 7, helped: 35, downloads: 214, subjects: 'Mathematics, Chemistry', pubs: myPubs },
    worst: { tag: P.long, uni: 'Obafemi Awolowo University, Ile-Ife', rank: 99999, pts: 99999, helped: 99999, downloads: 99999, subjects: 'Mathematics, Chemistry, Physics, Biology, Computer science, Economics, Use of English', pubs: worstPubs },
    one: { tag: P.me, uni: 'UNN', rank: 1, pts: 1, helped: 1, downloads: 1, subjects: 'Mathematics', pubs: onePubs }
  };
  if (protoTotals) Object.assign(me.one, { pts: 0, helped: 0, downloads: 0 });

  // public profile (S61): opened from the leaderboard
  const R = (id, title, type, mb, pages, helped, spec) => ({ id, title, type, mb, pages, helped, spec });
  const profile = {
    demo: { tag: P.ade, uni: 'UNILAG', rank: 1, pts: 42, helped: 312, downloads: 1204, res: [
      R('p1', 'MTH 101 past questions 2015–2023', 'Past questions', 2.1, 18, 312, { kind: 'exam', subj: 'mth' }),
      R('p2', 'GST 111 Use of English summary', 'Lecture notes', 0.9, 12, 96, { kind: 'notes', subj: 'gst', code: 'GST 111' }),
      R('p3', 'PHY 101 formula sheet', 'Study materials', 0.3, 2, 54, { kind: 'notes', subj: 'phy', code: 'PHY 101' }),
      R('p4', 'CHM 101 practical manual', 'Study materials', 3.4, 24, 40, { kind: 'handout', subj: 'chm', title: 'CHM 101 practical manual' })] },
    worst: { tag: P.long, uni: 'Obafemi Awolowo University, Ile-Ife', rank: 99999, pts: 99999, helped: 99999, downloads: 99999, res: [
      R('q1', 'Ẹ̀kọ́ nípa Ìṣirò 101: àwọn ìbéèrè ìdánwò àtijọ́ láti 2009 sí 2024 pẹ̀lú ìdáhùn', 'Past questions', 49.9, 300, 99999, { kind: 'exam', subj: 'mth' }),
      R('q2', 'Q', 'Past questions', 0.1, 1, 1, { kind: 'exam', subj: 'phy' }),
      R('q3', '高等数学 期末复习 全部章节 例题与习题答案', 'Lecture notes', 12.3, 88, 0, { kind: 'notes', subj: 'mth', code: 'MTH 101' })] },
    one: { tag: P.ade, uni: 'UNILAG', rank: 1, pts: 1, helped: 1, downloads: 1, res: [R('o1', 'MTH 101 past questions 2015–2023', 'Past questions', 0.2, 1, 1, { kind: 'exam', subj: 'mth' })] }
  };

  // Push landings (?land=<publication id>, or a bare ?land): one set of numbers for every screen a push opens (S60, T3, T4, the earned-icon moment).
  // @ifeoma is #7 this month with 14 pts and has helped 70 students: 65 from CHM 101 lab notes and 5 from GST 111, which just reached 5 (T3).
  // PHY 101 notes have just gone live, so they've helped no one yet. (From Slice 4's land-s4.js, merge pass 2.)
  if (pq.has('land')) {
    Object.assign(me.demo, { rank: 7, pts: 14, helped: 70 });
    totals.demo.helped = 70;
    me.demo.pubs = me.demo.pubs.map((p) => Object.assign({}, p, p.id === 'gst111' ? { helped: 5 } : p.id === 'phy101' ? { helped: 0 } : {}));
    if (!me.demo.pubs.some((p) => p.id === 'chm101')) me.demo.pubs.push(Object.assign({}, me.demo.pubs[0], { id: 'chm101', title: 'CHM 101 lab notes', mb: 1.8, pages: 14, status: 'live', helped: 65, spec: { kind: 'notes', subj: 'chm', code: 'CHM 101' } }));
  }

  window.PlixS3Data = { board: { demo: { month, allTime }, worst: { month: worst, allTime: worst }, one: { month: one, allTime: one } }, me, profile, totals };
})();

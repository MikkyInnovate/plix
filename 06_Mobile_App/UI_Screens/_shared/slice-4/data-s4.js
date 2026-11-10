/* Plix Phase 06 · Slice 4 demo data: admin screens (A00–A04) and the ways in (E-*).
   Every handle, title, count, time, statement and link is made up for the demo. Links use example.org on purpose.
   Three sets, picked by ?data=: demo · worst (break-ui worst case) · one (every count at 1). People come from _shared/data.js. */
(function () {
  'use strict';
  const P = window.PlixData.people;
  const T = (h, t, e) => ({ h, t, e });
  const R = (id, title, type, code, uni, mb, pages, by, spec, extra = {}) => Object.assign({ id, title, type, code, uni, mb, pages, by, spec }, extra);
  const yor = T('@ọ̀rẹ́_ṣadé', 'butter', '🌻'), ar = T('@محمد_الكيميائي', 'teal', '🧪'), zh = T('@李小龙_学习笔记', 'sky', '📐'), x = T('@x', 'coral', '🐙');
  const LONG_YOR = 'Ẹ̀kọ́ nípa Ìṣirò 101: àkọsílẹ̀ kíláàsì láti ọ̀sẹ̀ kẹta sí ọ̀sẹ̀ kẹjọ, pẹ̀lú àwọn ìbéèrè àtijọ́';

  // ---------- A01 review queue (oldest first). why: new (n of 3) · textbook ----------
  const queue = {
    demo: [
      R('a1q1', 'MTH 101 notes, weeks 1–4', 'Lecture notes', 'MTH 101', 'UNILAG', 3.2, 24, P.tolu, { kind: 'notes', subj: 'mth', code: 'MTH 101' }, { why: 'new', n: 1, waited: '2 days' }),
      R('a1q2', 'Calculus, volume 1', 'Textbook', '', 'University of Ghana', 38.4, 286, P.kwame, { kind: 'notes', subj: 'mth', code: 'Calculus' }, { why: 'textbook', licence: 'CC BY 4.0', source: 'example.org/calculus-volume-1', waited: '1 day' }),
      R('a1q3', 'CHM 102 past questions 2017–2024', 'Past questions', 'CHM 102', 'UI', 1.4, 12, P.ngozi, { kind: 'exam', subj: 'chm' }, { why: 'new', n: 2, waited: '20 h' }),
      R('a1q4', 'BIO 101 cell diagrams', 'Lecture notes', 'BIO 101', 'ABU', 2.0, 9, P.kasim, { kind: 'notes', subj: 'bio', code: 'BIO 101' }, { why: 'new', n: 3, waited: '3 h' })
    ],
    worst: [
      R('a1w1', LONG_YOR, 'Lecture notes', 'MTH 101', 'Obafemi Awolowo University, Ile-Ife', 49.9, 300, P.long, { kind: 'notes', subj: 'mth', code: 'MTH 101' }, { why: 'new', n: 1, waited: '14 days' }),
      R('a1w2', 'An Open Introduction to Organic Chemistry for First-Year Students, Second Edition, Revised', 'Textbook', '', 'University of the Witwatersrand, Johannesburg', 49.8, 300, ar, { kind: 'notes', subj: 'chm', code: 'Organic' }, { why: 'textbook', licence: 'CC BY-NC-SA 4.0', source: 'example.org/open-organic-chemistry-for-first-year-students-second-edition-revised-full', waited: '9 days' }),
      R('a1w3', '高等数学 第一册 课堂笔记 与 历年试题 汇编', 'Past questions', 'MATH 1001', 'Peking University', 0.1, 1, zh, { kind: 'exam', subj: 'mth' }, { why: 'new', n: 2, waited: '3 days' }),
      R('a1w4', 'Q', 'Study materials', 'Q 1', 'Q', 0.1, 1, x, { kind: 'handout', subj: 'gst', title: 'Q' }, { why: 'new', n: 3, waited: '1 h' })
    ],
    one: [R('a1o1', 'MTH 101 notes, weeks 1–4', 'Lecture notes', 'MTH 101', 'UNILAG', 3.2, 24, P.tolu, { kind: 'notes', subj: 'mth', code: 'MTH 101' }, { why: 'new', n: 1, waited: '1 h' })]
  };
  const queueTotal = { demo: 4, worst: 128, one: 1 };

  // ---------- A02 reports + takedowns ----------
  const resources = {
    demo: [
      { kind: 'takedown', r: R('a2t1', 'ECO 201 textbook chapters 1–6', 'Study materials', 'ECO 201', 'UNILAG', 6.1, 64, P.bayo, { kind: 'handout', subj: 'gst', title: 'ECO 201 chapters 1–6' }), status: 'live', due: 31, role: 'Publisher', got: 'Wed 16:30',
        says: 'These chapters are copied from our printed textbook, which is sold in campus bookshops.' },
      { kind: 'reports', r: R('a2g1', 'CSC 201 lecture slides', 'Lecture notes', 'CSC 201', 'LASU', 2.2, 20, P.musa, { kind: 'handout', subj: 'csc', title: 'CSC 201 lecture slides' }), status: 'hidden', count: 3,
        reasons: [['Copyright, or it’s being sold', 2], ['Duplicate or spam', 1]], note: 'The lecturer sells these as a handout.' },
      { kind: 'reports', r: R('a2g2', 'GST 112 summary', 'Lecture notes', 'GST 112', 'OAU', 0.9, 11, P.femi, { kind: 'notes', subj: 'gst', code: 'GST 112' }), status: 'live', count: 1,
        reasons: [['Wrong or misleading', 1]], note: 'Half the pages are from another course.' }
    ],
    worst: [
      { kind: 'takedown', r: R('a2tw', LONG_YOR, 'Lecture notes', 'MTH 101', 'Obafemi Awolowo University, Ile-Ife', 49.9, 300, P.long, { kind: 'notes', subj: 'mth', code: 'MTH 101' }), status: 'live', due: -2, role: 'Lawyer for the rights holder', got: 'Mon 9:10',
        says: 'This work reproduces, without permission, the complete text of a commercially published study guide owned by our client, including its diagrams, its worked examples and its practice questions.' },
      { kind: 'takedown', r: R('a2tw2', 'Q', 'Study materials', 'Q 1', 'Q', 0.1, 1, x, { kind: 'handout', subj: 'gst', title: 'Q' }), status: 'hidden', due: 4, role: 'Author', got: 'Tue 18:02', says: 'Mine.' },
      { kind: 'reports', r: R('a2gw', '高等数学 第一册 课堂笔记 与 历年试题 汇编', 'Past questions', 'MATH 1001', 'Peking University', 0.1, 1, zh, { kind: 'exam', subj: 'mth' }), status: 'hidden', count: 1204,
        reasons: [['Copyright, or it’s being sold', 1100], ['Unsafe or offensive', 99], ['Something else', 5]], note: 'وجدت هذا الملف في مكان آخر مع اسم مختلف تماما وأعتقد أنه منسوخ من كتاب يباع في المكتبات.' }
    ],
    one: [
      { kind: 'reports', r: R('a2go', 'GST 112 summary', 'Lecture notes', 'GST 112', 'OAU', 0.9, 11, P.femi, { kind: 'notes', subj: 'gst', code: 'GST 112' }), status: 'live', count: 1, reasons: [['Wrong or misleading', 1]], note: '' }
    ]
  };
  const people = {
    demo: [
      { who: T('@bulk_sender_22', 'sand', '📦'), count: 2, reasons: [['Spam or scam', 2]], file: R('a2p1', 'Free notes, open inside', 'Private copy', '', '', 0.3, 1, null, { kind: 'handout', subj: 'gst', title: 'Free notes' }), to: '@kemi', when: 'Tue 21:10', upheld: 0 }
    ],
    worst: [
      { who: P.long, count: 99, reasons: [['Spam or scam', 60], ['Unsafe or offensive', 30], ['Something else', 9]], file: R('a2pw', LONG_YOR, 'Private copy', '', '', 49.9, 300, null, { kind: 'notes', subj: 'mth', code: 'MTH 101' }), to: '@ọ̀rẹ́_ṣadé', when: 'Mon 23:59', upheld: 2 },
      { who: ar, count: 1, reasons: [['Something else', 1]], file: R('a2pw2', 'ملاحظات', 'Private copy', '', '', 0.1, 1, null, { kind: 'handout', subj: 'gst', title: 'ملاحظات' }), to: '@x', when: 'Sun 8:00', upheld: 0 }
    ],
    one: [
      { who: T('@bulk_sender_22', 'sand', '📦'), count: 1, reasons: [['Spam or scam', 1]], file: R('a2po', 'Free notes, open inside', 'Private copy', '', '', 0.3, 1, null, { kind: 'handout', subj: 'gst', title: 'Free notes' }), to: '@kemi', when: 'Tue 21:10', upheld: 0 }
    ]
  };

  // ---------- A03 points audit: [person, pts, openers, members %, top single-source share %] ----------
  const A = (p, pts, open, mem, src, extra = {}) => Object.assign({ p, pts, open, mem, src }, extra);
  const audit = {
    demo: [A(P.ade, 42, 1204, 71, 4), A(P.kemi, 32, 980, 64, 6), A(P.femi, 24, 702, 58, 3), A(P.tolu, 19, 455, 66, 5), A(P.wanjiru, 16, 380, 61, 7),
      A(P.bayo, 15, 75, 12, 61, { flag: true }), A(P.chidi, 14, 340, 70, 4), A(P.ngozi, 12, 290, 55, 9)],
    alltime: [A(P.ade, 310, 9840, 73, 2), A(P.kemi, 244, 7120, 69, 3), A(P.tolu, 198, 5210, 64, 4), A(P.femi, 156, 4400, 60, 3), A(P.chidi, 121, 3380, 71, 2), A(P.bayo, 40, 260, 22, 48, { flag: true })],
    worst: [A(P.long, 99999, 99999, 100, 0), A(x, 99998, 5, 0, 100, { flag: true }), A(yor, 1204, 99999, 50, 50, { flag: true }), A(ar, 1, 5, 20, 80, { flag: true }), A(zh, 1, 5, 100, 20)],
    one: [A(P.ade, 1, 5, 60, 20)]
  };
  // the flagged member's ledger (append-only: newest first)
  const person = {
    who: P.bayo, rank: 6, pts: 15, helped: 75, uni: 'UI', trust: 'Trusted', openers: { members: 9, installs: 66, excluded: 31 },
    ledger: [
      { d: +1, title: 'ECO 101 summary notes', why: 'Opened by 5 students', when: 'Tue 3 Nov 14:20', by: 'System', flag: '4 of 5 openers are new installs that opened only @bayo’s notes' },
      { d: +1, title: 'ECO 102 past questions', why: 'Opened by 5 students', when: 'Mon 2 Nov 9:05', by: 'System', flag: '5 of 5 openers are new installs that opened only @bayo’s notes' },
      { d: +1, title: 'ECO 101 notes, week 1', why: 'Opened by 5 students', when: '28 Oct 11:40', by: 'System' },
      { d: -1, title: 'ECO 103 tutorial answers', why: 'Removed after an upheld report', when: '27 Oct 16:00', by: 'System' },
      { d: +1, title: 'ECO 103 tutorial answers', why: 'Opened by 5 students', when: '20 Oct 10:15', by: 'System' }
    ]
  };

  // ---------- A04 catalogue ----------
  const notListed = {
    demo: [
      { typed: 'Unilag Akoka', n: 4, first: 'Tue 9:00', near: 'University of Lagos' },
      { typed: 'Federal Poly Nekede', n: 2, first: 'Mon 14:30', near: '' },
      { typed: 'idk', n: 1, first: 'Today 8:15', near: '', junk: true },
      { typed: 'Univ. of Cape Coast', n: 1, first: '30 Oct', near: 'University of Cape Coast' },
      { typed: 'Makerere', n: 1, first: '28 Oct', near: 'Makerere University' },
      { typed: 'KNUST Kumasi', n: 1, first: '27 Oct', near: 'Kwame Nkrumah University of Science and Technology' }
    ],
    worst: [
      { typed: 'Yunifásítì Ìjọba Àpapọ̀ ti Ìmọ̀ Ẹ̀rọ àti Ìmọ̀ Sáyẹ́nsì, Àkúrẹ́ (ogba ilé ẹ̀kọ́ kejì)', n: 99999, first: '1 Jan', near: 'Federal University of Technology, Akure' },
      { typed: 'جامعة القاهرة كلية الهندسة', n: 12, first: 'Mon 9:00', near: 'Cairo University' },
      { typed: 'x', n: 1, first: 'Today 9:00', near: '', junk: true }
    ],
    one: [{ typed: 'Unilag Akoka', n: 1, first: 'Tue 9:00', near: 'University of Lagos' }]
  };
  const subjects = [['Maths', 12, 'Mathematics'], ['Mathematics', 1204], ['Chemistry', 860], ['Physics', 742], ['Computer science', 655], ['Economics', 410], ['Biology', 388]];
  const unis = [['University of Lagos', 'UNILAG · Nigeria', 3410], ['Obafemi Awolowo University', 'OAU · Nigeria', 2280], ['University of Ghana', 'UG · Ghana', 1630], ['University of Nairobi', 'UoN · Kenya', 1210],
    ['University of the Witwatersrand', 'Wits · South Africa', 980], ['Makerere University', 'Mak · Uganda', 640], ['University of Cape Coast', 'UCC · Ghana', 420]];

  window.PlixS4Data = { queue, queueTotal, resources, people, audit, person, notListed, subjects, unis, LONG_YOR };
})();

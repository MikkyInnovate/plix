/* Plix S30 Explore · DEMO data for the course wall of students past first year.
   Every course, title, count and size here is an example, not a fact. The demo data only has 100-level courses, so this fills year 2, 3, 4 and 5+
   (Part N uses the same year; anything unrecognised, like "HND 1", uses year 2). People and universities are the existing demo ones; art is existing 05b stickers
   and the page thumbnails pages.js already draws (subjects mth, chm, phy, bio, gst, csc, eco). Same shape as the demoExplore items in _shared/data.js. */
(function () {
  'use strict';
  const people = window.PlixData.people;
  let n = 0;
  // course = [code, sticker, name, page-thumbnail subject, [[title, type, uni, mb, pages, by], ...]]
  const make = (courses) => courses.map(([code, art, name, subj, res]) => ({
    code, art, name,
    res: res.map(([title, type, uni, mb, pages, by], i) => ({
      id: `lv${++n}`, title, type, uni, mb, pages, by: people[by], code, helped: 200 - n * 3 - i,
      spec: type === 'Past questions' ? { kind: 'exam', subj } : type === 'Study materials' ? { kind: 'handout', subj, title } : { kind: 'notes', subj, code }
    }))
  }));
  const L = {
    2: make([
      ['MTH 201', 'mathematics', 'Math Methods', 'mth', [['MTH 201 past questions 2016–2024', 'Past questions', 'UNILAG', 2.4, 16, 'tolu'], ['MTH 201 vector calculus notes', 'Lecture notes', 'UI', 3.1, 22, 'kemi'], ['MTH 201 worked examples', 'Study materials', 'OAU', 1.8, 14, 'ade']]],
      ['CSC 201', 'computer-science', 'Data Structures', 'csc', [['CSC 201 stacks, queues and lists', 'Lecture notes', 'LASU', 1.6, 18, 'musa'], ['CSC 201 past questions 2017–2024', 'Past questions', 'UNN', 1.9, 12, 'chidi']]],
      ['ECO 201', 'economics', 'Microeconomics', 'eco', [['ECO 201 demand and supply notes', 'Lecture notes', 'University of Ghana', 2.2, 20, 'kwame'], ['ECO 201 past questions 2018–2024', 'Past questions', 'University of Nairobi', 1.4, 10, 'wanjiru']]],
      ['PHY 201', 'physics', 'Electricity', 'phy', [['PHY 201 electric fields notes', 'Lecture notes', 'UNN', 4.0, 27, 'chidi'], ['PHY 201 formula sheet', 'Study materials', 'ABU', 0.8, 4, 'kasim']]],
      ['BCH 201', 'biochemistry', 'Biochemistry', 'bio', [['BCH 201 enzymes and kinetics', 'Lecture notes', 'ABU', 2.7, 19, 'kasim'], ['BCH 201 past questions 2016–2023', 'Past questions', 'UI', 2.0, 13, 'kemi']]]
    ]),
    3: make([
      ['CSC 301', 'computer-science', 'Operating Systems', 'csc', [['CSC 301 process scheduling notes', 'Lecture notes', 'LASU', 2.3, 24, 'musa'], ['CSC 301 past questions 2016–2024', 'Past questions', 'UNILAG', 2.1, 15, 'tolu'], ['CSC 301 memory management summary', 'Study materials', 'UNN', 1.1, 9, 'femi']]],
      ['STA 301', 'statistics', 'Inference', 'mth', [['STA 301 hypothesis testing notes', 'Lecture notes', 'University of Ghana', 3.3, 26, 'kwame'], ['STA 301 past questions 2017–2024', 'Past questions', 'University of Nairobi', 1.7, 11, 'wanjiru']]],
      ['ECO 301', 'economics', 'Econometrics', 'eco', [['ECO 301 regression notes', 'Lecture notes', 'OAU', 2.9, 21, 'ade'], ['ECO 301 worked problems', 'Study materials', 'UI', 1.5, 12, 'ngozi']]],
      ['MCB 301', 'microbiology', 'Bacteriology', 'bio', [['MCB 301 bacterial growth notes', 'Lecture notes', 'ABU', 3.6, 28, 'kasim'], ['MCB 301 past questions 2015–2023', 'Past questions', 'UNN', 2.2, 14, 'chidi']]],
      ['CHM 301', 'chemistry', 'Physical Chem', 'chm', [['CHM 301 thermodynamics notes', 'Lecture notes', 'UI', 2.8, 23, 'kemi'], ['CHM 301 formula sheet', 'Study materials', 'OAU', 0.7, 3, 'bayo']]]
    ]),
    4: make([
      ['CSC 401', 'computer-science', 'Software Engineering', 'csc', [['CSC 401 design patterns notes', 'Lecture notes', 'LASU', 2.5, 22, 'musa'], ['CSC 401 past questions 2018–2024', 'Past questions', 'UNILAG', 1.8, 12, 'tolu']]],
      ['STA 401', 'statistics', 'Time Series', 'mth', [['STA 401 forecasting notes', 'Lecture notes', 'University of Ghana', 3.0, 25, 'kwame'], ['STA 401 worked examples', 'Study materials', 'University of Nairobi', 1.3, 10, 'wanjiru']]],
      ['ECO 401', 'economics', 'Dev. Economics', 'eco', [['ECO 401 growth models notes', 'Lecture notes', 'OAU', 2.6, 20, 'ade'], ['ECO 401 past questions 2017–2024', 'Past questions', 'UI', 1.6, 9, 'ngozi']]],
      ['BCH 401', 'biochemistry', 'Metabolism', 'bio', [['BCH 401 metabolic pathways notes', 'Lecture notes', 'ABU', 3.4, 29, 'kasim'], ['BCH 401 past questions 2016–2023', 'Past questions', 'UNN', 2.0, 13, 'chidi']]],
      ['PHY 401', 'physics', 'Quantum Mech.', 'phy', [['PHY 401 wave functions notes', 'Lecture notes', 'UNN', 3.8, 30, 'chidi'], ['PHY 401 formula sheet', 'Study materials', 'UNILAG', 0.9, 5, 'femi']]]
    ]),
    5: make([
      ['CSC 501', 'computer-science', 'Distributed Systems', 'csc', [['CSC 501 consensus and replication notes', 'Lecture notes', 'LASU', 2.9, 26, 'musa'], ['CSC 501 past questions 2019–2024', 'Past questions', 'UNILAG', 1.5, 8, 'tolu']]],
      ['STA 501', 'statistics', 'Multivariate', 'mth', [['STA 501 factor analysis notes', 'Lecture notes', 'University of Ghana', 3.2, 24, 'kwame'], ['STA 501 worked examples', 'Study materials', 'University of Nairobi', 1.4, 11, 'wanjiru']]],
      ['ECO 501', 'economics', 'Research', 'eco', [['ECO 501 project proposal guide', 'Study materials', 'OAU', 1.2, 14, 'ade'], ['ECO 501 methods lecture notes', 'Lecture notes', 'UI', 2.4, 19, 'ngozi']]],
      ['MCB 501', 'microbiology', 'Medical Micro', 'bio', [['MCB 501 pathogens notes', 'Lecture notes', 'ABU', 3.5, 27, 'kasim'], ['MCB 501 past questions 2017–2024', 'Past questions', 'UNN', 2.1, 12, 'chidi']]],
      ['CHM 501', 'chemistry', 'Spectroscopy', 'chm', [['CHM 501 NMR and IR notes', 'Lecture notes', 'UI', 2.7, 21, 'kemi'], ['CHM 501 past questions 2018–2024', 'Past questions', 'OAU', 1.7, 10, 'bayo']]]
    ])
  };
  // label ("300 level", "Part 3", "HND 1", typed text) -> demo year; null when it's a first-year label or none was given
  const ROMAN = { i: 1, ii: 2, iii: 3, iv: 4, v: 5 };
  window.PlixDemoLevels = {
    year(label) {
      const l = (label || '').trim().toLowerCase();
      if (!l) return 1;
      let m = l.match(/^(\d)00\b/);
      if (m) return Math.min(5, +m[1]);
      m = l.match(/^(?:part|year)\s*(\d|i{1,3}|iv|v)\b/);
      if (m) return Math.min(5, ROMAN[m[1]] || +m[1]);
      return 2;
    },
    set: (year) => L[Math.min(5, Math.max(2, year))]
  };
})();

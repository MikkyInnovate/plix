/* Plix Phase 06 · demo page art.
   Draws believable scanned pages (handwritten notes on ruled paper, printed past-question sheets, typed handouts)
   as inline SVG. Every colour is a design-system primitive read through CSS classes in app.css (.pg-*):
   paper = grey-0, ballpoint = tag-night / grey-900, ruling = tag-sky, margin = tag-coral, highlighter = tag-butter.
   This is DEMO art standing in for real camera scans; the shipped app shows the user's own page bitmaps.
   Deterministic: the same (subject, index) always draws the same page. */
(function () {
  'use strict';

  // ---------- seeded random ----------
  function rng(seed) {
    let a = 0;
    for (let i = 0; i < seed.length; i++) a = (a * 31 + seed.charCodeAt(i)) | 0;
    return function () {
      a |= 0; a = (a + 0x6D2B79F5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  // ---------- single-stroke handwriting glyphs ----------
  // Units: x-height 10, cap height 14, baseline y = 0, y grows downward. Each stroke: "x,y x,y ...".
  const G = {
    a: [10, '8,-7.5 6,-10 2.5,-10 0.3,-7 0.3,-2.5 2.5,0 5,0 8,-3', '8,-10 8,-1.2 9.3,0'],
    b: [9, '0.5,-15 0.5,0', '0.5,-6 2.5,-9.4 5,-10 7.3,-8.8 8.2,-5.5 7.6,-2.2 5.2,-0.1 2.6,0 0.5,-2'],
    c: [9, '8,-8.4 6,-10 3,-10 0.6,-7.8 0.2,-4.6 1,-1.7 3.4,0 6,0 8.2,-1.8'],
    d: [10, '8,-7 6,-10 3,-10 0.6,-7.6 0.2,-4 1.1,-1 3.3,0 6,0 8,-3', '8,-15.2 8,-1 9.3,0'],
    e: [9, '1,-5 8,-5.3 7.8,-7.6 5.7,-10 2.9,-9.8 0.6,-7.6 0.2,-4.4 1,-1.6 3.4,0 6.2,0 8.2,-1.9'],
    f: [7, '6.5,-14.2 4.8,-15.2 3.2,-14.6 2.6,-12 2.6,0', '0,-9.4 6,-9.6'],
    g: [10, '8,-7.2 6,-10 3,-10 0.6,-7.8 0.6,-3.2 3,-1.2 5.8,-1.2 8,-4', '8,-10 8,3 6,5.2 2.8,5.2 0.8,3.8'],
    h: [9, '0.5,-15 0.5,0', '0.5,-6 2.5,-9.3 5,-10 7.2,-9 8,-6 8,0'],
    i: [3.5, '1.2,-9.8 1.2,0', '1.2,-13.6 1.5,-13.2'],
    j: [5, '3.2,-9.8 3.2,3 2,5.2 0,5', '3.2,-13.6 3.5,-13.2'],
    k: [8.5, '0.5,-15 0.5,0', '7.5,-10 0.5,-4', '2.6,-5.6 7.8,0'],
    l: [3.5, '1.2,-15.2 1.2,-1.2 2.4,0'],
    m: [12.5, '0.5,-10 0.5,0', '0.5,-7 2.4,-9.8 4.3,-10 5.8,-8.2 5.8,0', '5.8,-7.2 7.7,-9.9 9.7,-10 11.3,-8.2 11.3,0'],
    n: [8.5, '0.5,-10 0.5,0', '0.5,-7 2.5,-9.8 5,-10 7.2,-8.3 7.5,-5 7.5,0'],
    o: [9, '4.4,-10 1.4,-8.8 0.2,-5 1.2,-1.2 4.2,0 7.2,-1.1 8.4,-5 7.4,-8.8 4.4,-10'],
    p: [9, '0.5,-10 0.5,5.2', '0.5,-7 2.5,-9.8 5,-10 7.5,-8 8.1,-5 7.5,-2 5,0 2.2,0 0.5,-2'],
    q: [10, '8,-7 6,-10 3,-10 0.6,-7.8 0.2,-4 1.1,-1 3.3,0 6,0 8,-3', '8,-10 8,5.2 9.6,4'],
    r: [7, '0.5,-10 0.5,0', '0.5,-6 2.4,-9.1 4.4,-10 6.6,-9.4'],
    s: [8, '7,-8.8 5,-10 2.2,-10 0.6,-8.4 1.1,-6 4,-5 6.6,-3.9 7.2,-1.9 5.6,-0.3 2.6,0 0,-1.5'],
    t: [6, '2.6,-14 2.6,-1.4 4,0 5.6,-0.6', '0,-9.8 5.6,-10'],
    u: [9, '0.5,-10 0.5,-3 1.8,-0.5 4,0 6.5,-1.4 7.6,-4', '7.6,-10 7.6,-1 8.8,0'],
    v: [8.5, '0,-10 4.1,0 8.2,-10'],
    w: [11.5, '0,-10 2.8,0 5.6,-8.2 8.4,0 11.2,-10'],
    x: [8, '0.2,-10 7.4,0', '7.4,-10 0.2,0'],
    y: [8.5, '0,-10 4,-1', '8.2,-10 4,-1 2,3.6 0,5.2'],
    z: [8, '0.2,-10 7.4,-10 0.2,0 7.8,0'],
    A: [10.5, '0,0 5.2,-14 10.4,0', '2.1,-5 8.3,-5'],
    B: [10, '0.5,0 0.5,-14 6,-14 8.2,-12 8.2,-9.2 6,-7.4 0.5,-7.4', '6,-7.4 8.9,-5.6 9.2,-2.2 7,0 0.5,0'],
    C: [11, '10,-11.8 8,-14 4.2,-14 1.2,-11.8 0.1,-7 1.2,-2.1 4.2,0 8,0 10.2,-2'],
    D: [11, '0.5,0 0.5,-14 5,-14 8.6,-12 10,-7 8.6,-2 5,0 0.5,0'],
    E: [9, '8.2,-14 0.5,-14 0.5,0 8.4,0', '0.5,-7.2 6.4,-7.2'],
    F: [9, '8.2,-14 0.5,-14 0.5,0', '0.5,-7.2 6.4,-7.2'],
    G: [11, '10,-11.8 8,-14 4.2,-14 1.2,-11.8 0.1,-7 1.2,-2.1 4.2,0 8,0 10.2,-2 10.2,-6 6.4,-6'],
    H: [10, '0.5,-14 0.5,0', '9.2,-14 9.2,0', '0.5,-7.2 9.2,-7.2'],
    I: [4, '1.5,-14 1.5,0'],
    J: [8, '7,-14 7,-3 5,0 2,0 0,-2.4'],
    K: [9.5, '0.5,-14 0.5,0', '8.6,-14 0.5,-5', '3,-7.6 9,0'],
    L: [8.5, '0.5,-14 0.5,0 8,0'],
    M: [13, '0.5,0 0.5,-14 6.4,-4 12.3,-14 12.3,0'],
    N: [10.5, '0.5,0 0.5,-14 9.6,0 9.6,-14'],
    O: [12, '5.6,-14 1.6,-12 0.1,-7 1.6,-2 5.6,0 9.6,-2 11.2,-7 9.6,-12 5.6,-14'],
    P: [9.5, '0.5,0 0.5,-14 6,-14 8.6,-12 8.6,-9 6,-7 0.5,-7'],
    Q: [12, '5.6,-14 1.6,-12 0.1,-7 1.6,-2 5.6,0 9.6,-2 11.2,-7 9.6,-12 5.6,-14', '7,-3 11.4,1'],
    R: [10, '0.5,0 0.5,-14 6,-14 8.6,-12 8.6,-9 6,-7 0.5,-7', '4.6,-7 9.2,0'],
    S: [10, '9,-12 7,-14 3.2,-14 0.7,-12 1.1,-9 4.6,-7.4 8,-6 9.5,-3 8,-0.5 4,0 0,-2'],
    T: [10, '0,-14 10,-14', '5,-14 5,0'],
    U: [10.5, '0.5,-14 0.5,-4 2.2,-0.6 5.2,0 8.2,-0.6 9.9,-4 9.9,-14'],
    V: [10.5, '0,-14 5.2,0 10.4,-14'],
    W: [14, '0,-14 3.5,0 7,-11 10.5,0 14,-14'],
    X: [10, '0.2,-14 9.4,0', '9.4,-14 0.2,0'],
    Y: [10, '0,-14 5,-7 10,-14', '5,-7 5,0'],
    Z: [10, '0.2,-14 9.2,-14 0.2,0 9.6,0'],
    0: [10, '4.6,-14 1.2,-12 0.1,-7 1.1,-2 4.6,0 8.1,-2 9.1,-7 8.1,-12 4.6,-14'],
    1: [6, '1,-10.8 4,-14 4,0'],
    2: [10, '0.6,-11 2.6,-13.5 6,-14 8.5,-12 8.5,-9 0.2,0 9.2,0'],
    3: [10, '0.6,-12 3,-14 6.6,-14 8.6,-11.5 7.1,-8.5 4,-7.5 7.6,-6.5 9.1,-3.5 7.1,-0.5 3.6,0 0.5,-2'],
    4: [10, '7.2,0 7.2,-14 0,-4 9.6,-4'],
    5: [10, '8.6,-14 1.6,-14 1.1,-8 4.1,-9 7.1,-8.5 9.1,-6 8.6,-2 5.6,0 2,0 0,-2'],
    6: [10, '8.1,-13 6,-14 3,-13.5 0.6,-10 0.1,-5 1.6,-1 4.6,0 7.6,-1 9.1,-4 8.1,-7 5,-8.5 2,-7.5 0.4,-5'],
    7: [10, '0,-14 9.2,-14 3.6,0'],
    8: [10, '4.6,-7.5 1.6,-9 1.1,-12 3,-14 6,-14 8,-12 7.5,-9 4.6,-7.5 1.1,-6 0.1,-3 2,-0.3 4.6,0 7.1,-0.3 9.1,-3 8.1,-6 4.6,-7.5'],
    9: [10, '8.8,-9 7.1,-7 4.1,-6.5 1.1,-8 0.6,-11 2.6,-13.7 5.6,-14 8.1,-12.5 9.1,-9 8.6,-4 6.1,-0.5 3.1,0 1.1,-1.5'],
    ' ': [5],
    '.': [3, '0.8,-0.6 1.2,0'],
    ',': [3, '1.4,-1 0.2,2.4'],
    ':': [3, '1,-7.2 1.3,-6.8', '1,-0.8 1.3,-0.4'],
    ';': [3, '1,-7.2 1.3,-6.8', '1.4,-1 0.2,2.4'],
    '-': [7, '0.4,-5 6,-5.2'],
    '–': [9, '0.4,-5 8,-5.2'],
    '+': [9, '0.2,-5 8,-5', '4.1,-9 4.1,-1'],
    '=': [9, '0.2,-7 8,-7.1', '0.2,-3 8,-3.1'],
    '/': [7, '0,2 6,-15'],
    '(': [5, '4,-15 1.6,-11 1,-5 1.6,1 4,4'],
    ')': [5, '0.4,-15 2.8,-11 3.4,-5 2.8,1 0.4,4'],
    '[': [5, '4,-15 1.2,-15 1.2,4 4,4'],
    ']': [5, '0.4,-15 3.2,-15 3.2,4 0.4,4'],
    '→': [14, '0.2,-5 12.6,-5.1', '8.6,-8 12.6,-5.1 8.6,-2'],
    '⇒': [14, '0.2,-6.4 11.6,-6.4', '0.2,-3.6 11.6,-3.6', '8.6,-9 12.8,-5 8.6,-1'],
    '>': [9, '0.2,-10 8,-5 0.2,0'],
    '<': [9, '8,-10 0.2,-5 8,0'],
    '∫': [6, '6,-16 4.8,-17.2 3.4,-16.2 2.8,-10 2.2,4 1,5.2 -0.4,4.2'],
    '√': [9, '0,-5.6 2,-6.4 4,0 7.4,-15.4 9.4,-15.4'],
    'π': [10, '0,-9.6 9.4,-10', '2.8,-9.8 2.2,0', '6.8,-9.9 6.8,-1 8.4,0'],
    'Σ': [10, '9.2,-14 0.2,-14 5.2,-7 0.2,0 9.4,0'],
    'Δ': [10.5, '0.2,0 5.2,-14 10.2,0 0.2,0'],
    'θ': [9, '4.4,-14 1.2,-12 0.2,-7 1.2,-2 4.4,0 7.6,-2 8.6,-7 7.6,-12 4.4,-14', '0.4,-7 8.4,-7'],
    'λ': [9, '0,-14 2,-14 8.4,0', '4.6,-8 0.2,0'],
    'α': [9.5, '8.4,-10 6.8,-4 5,-1 3,0 1,-1 0.1,-5 1.6,-9 3.6,-10 5.6,-8 7.1,-3 8.8,0'],
    'μ': [9, '0.5,-10 0.5,5', '0.5,-3 1.8,-0.5 4,0 6.5,-1.4 7.6,-4', '7.6,-10 7.6,-1 8.8,0'],
    '∞': [13, '6,-5 4,-8 1.5,-8 0.1,-5 1.5,-2 4,-2 8,-8 10.5,-8 12,-5 10.5,-2 8,-2 6,-5'],
    '°': [5, '2,-15 0.6,-13.6 2,-12.2 3.4,-13.6 2,-15'],
    '*': [8, '4,-12 4,-4', '0.6,-10 7.4,-6', '7.4,-10 0.6,-6'],
    "'": [3, '1.2,-15 0.6,-11'],
    '?': [9, '0.6,-11 2.6,-13.7 5.6,-14 8,-12 7.6,-9 4.2,-6 4.2,-3.6', '4.2,-0.6 4.4,-0.2'],
    '•': [5, '1.6,-6.4 2.8,-5.2 1.6,-4 0.4,-5.2 1.6,-6.4'],
    '%': [10, '0.4,0 9,-14', '2,-14 0.6,-12.6 2,-11.2 3.4,-12.6 2,-14', '7.6,-2.8 6.2,-1.4 7.6,0 9,-1.4 7.6,-2.8'],
    '≈': [9, '0.2,-6.4 2.2,-7.6 4.2,-6.4 6.2,-5.2 8.2,-6.4', '0.2,-3 2.2,-4.2 4.2,-3 6.2,-1.8 8.2,-3'],
    '≥': [9, '0.2,-11 8,-7 0.2,-3', '0.2,0 8,0'],
    '±': [9, '0.2,-7 8,-7', '4.1,-11 4.1,-3', '0.2,0 8,0'],
    '|': [3, '1,-15 1,4'],
    '"': [5, '1,-15 0.6,-11.6', '3.6,-15 3.2,-11.6'],
    '×': [8, '0.6,-8.6 6.6,-1.6', '6.6,-8.6 0.6,-1.6'],
    '∪': [9, '0.5,-10 0.5,-4 2,-0.8 4.2,0 6.4,-0.8 7.9,-4 7.9,-10'],
    '∩': [9, '0.5,0 0.5,-6 2,-9.2 4.2,-10 6.4,-9.2 7.9,-6 7.9,0'],
    '∝': [11, '10,-8.4 7.4,-8.6 2.6,-2 0.8,-3 0.6,-6 2.4,-8 5,-6 7.6,-2 10,-1.8'],
    '&': [11,'9.6,0 2,-9 2.4,-12.6 4.6,-14 6.8,-12.8 6.4,-10 0.8,-5.6 0.6,-2 3,0 6,0 9.2,-5']
  };
  // parse once
  for (const k in G) {
    const v = G[k];
    G[k] = { w: v[0], s: v.slice(1).map((s) => s.split(' ').map((p) => p.split(',').map(Number))) };
  }

  const f1 = (n) => Math.round(n * 10) / 10;

  // Smooth a stroke through its points with quadratic midpoints.
  function strokePath(pts) {
    if (pts.length === 1) return `M${f1(pts[0][0])} ${f1(pts[0][1])}l.3 .2`;
    if (pts.length === 2) return `M${f1(pts[0][0])} ${f1(pts[0][1])}L${f1(pts[1][0])} ${f1(pts[1][1])}`;
    let d = `M${f1(pts[0][0])} ${f1(pts[0][1])}`;
    for (let i = 1; i < pts.length - 1; i++) {
      const mx = (pts[i][0] + pts[i + 1][0]) / 2, my = (pts[i][1] + pts[i + 1][1]) / 2;
      d += `Q${f1(pts[i][0])} ${f1(pts[i][1])} ${f1(mx)} ${f1(my)}`;
    }
    const l = pts[pts.length - 1];
    return d + `L${f1(l[0])} ${f1(l[1])}`;
  }

  // Write a line of handwriting. "^x" raises one char, "_x" lowers one char. Returns {d, x}.
  function hand(text, x0, y0, o, R) {
    const size = o.size || 0.26, slant = o.slant == null ? 0.16 : o.slant, jit = o.jit == null ? 0.55 : o.jit;
    const maxX = o.maxX || 200;
    let x = x0, d = '', drift = (R() - 0.5) * 0.8, mode = 0;
    const wob = R() * 6;
    for (let ci = 0; ci < text.length; ci++) {
      let ch = text[ci];
      if (ch === '^' || ch === '_') { mode = ch === '^' ? 1 : 2; continue; }
      const g = G[ch] || G[ch.toLowerCase()] || G[' '];
      const sc = size * (mode ? 0.6 : 1) * (0.96 + R() * 0.08);
      const dy = mode === 1 ? -7.5 * size : mode === 2 ? 3 * size : 0;
      if (x + g.w * sc > maxX) break;
      for (const s of g.s || []) {
        const pts = s.map(([px, py]) => {
          const jx = (R() - 0.5) * jit, jy = (R() - 0.5) * jit;
          const yy = py + jy;
          return [x + (px + jx - yy * slant) * sc, y0 + dy + yy * sc + Math.sin((x + wob) * 0.05) * 0.5 + drift * (x - x0) * 0.004];
        });
        d += strokePath(pts);
      }
      x += (g.w + 2.6 + (R() - 0.5) * 1.4) * sc;
      if (ch === ' ') x += R() * 0.8;
      mode = 0;
    }
    return { d, x };
  }

  // A hand-drawn wobbly line between two points.
  function wline(x1, y1, x2, y2, R, wob = 0.6) {
    const n = Math.max(2, Math.round(Math.hypot(x2 - x1, y2 - y1) / 12));
    const pts = [];
    for (let i = 0; i <= n; i++) { const t = i / n; pts.push([x1 + (x2 - x1) * t + (R() - 0.5) * wob, y1 + (y2 - y1) * t + (R() - 0.5) * wob]); }
    return strokePath(pts);
  }
  function wbox(x, y, w, h, R) { return wline(x, y, x + w, y, R) + wline(x + w, y, x + w, y + h, R) + wline(x + w, y + h, x, y + h, R) + wline(x, y + h + 0.4, x + 0.6, y - 0.8, R); }
  function wellipse(cx, cy, rx, ry, R, turns = 1.05) {
    const pts = [], n = 22, a0 = R() * 6.28;
    for (let i = 0; i <= n * turns; i++) { const a = a0 + (i / n) * 6.283; pts.push([cx + Math.cos(a) * rx * (1 + (R() - 0.5) * 0.04), cy + Math.sin(a) * ry * (1 + (R() - 0.5) * 0.04)]); }
    return strokePath(pts);
  }

  // ---------- subject corpora (handwritten) ----------
  const NOTES = {
    mth: {
      heads: ['Limits and continuity', 'Differentiation', 'Sequences and series', 'Quadratic equations', 'Sets and Venn diagrams', 'Indices and logarithms', 'Binomial theorem', 'Trig identities'],
      lines: ['lim (x→2) (x^2 – 4)/(x – 2)', '= lim (x→2) (x + 2) = 4', 'f(x) is continuous at x = a if', 'lim f(x) = f(a)', 'd/dx (x^n) = n x^n^–^1', 'y = 3x^2 + 2x – 5', 'dy/dx = 6x + 2', 'Eg. find dy/dx of y = sin 2x',
        'u = 2x, du/dx = 2', 'dy/dx = 2 cos 2x', 'S_n = n/2 (2a + (n – 1)d)', 'a = 3, d = 4, n = 20', 'S = 10 (6 + 76) = 820', 'x = (–b ± √(b^2 – 4ac)) / 2a', 'b^2 – 4ac > 0 two real roots', 'log_a (xy) = log_a x + log_a y',
        'log 100 = 2', '(a + b)^n = Σ nCr a^n^–^r b^r', 'n(A ∪ B) = n(A) + n(B) – n(A∩B)', 'sin^2 θ + cos^2 θ = 1', 'tan θ = sin θ / cos θ', 'Note: check the domain first', 'Ex 2.3 Q4, 5, 9 (due Friday)', 'GP: ar^n^–^1, r ≠ 1', 'S∞ = a/(1 – r), |r| < 1'],
      box: ['dy/dx = 6x + 2', 'S = 820', 'x = 2 or x = –3', 'lim = 4'],
      dia: ['graph', 'venn', 'none', 'graph', 'none']
    },
    chm: {
      heads: ['Atomic structure', 'Organic chemistry', 'Alkanes', 'Chemical bonding', 'Mole concept', 'Rates of reaction', 'Acids and bases'],
      lines: ['CH_4 + 2O_2 → CO_2 + 2H_2O', 'General formula C_nH_2_n_+_2', 'methane, ethane, propane, butane', 'Isomers: same formula, diff structure', 'no. of moles = mass / molar mass', '1 mole = 6.02 × 10^2^3 particles', 'Electronic config: 1s^2 2s^2 2p^6', 'pH = –log[H^+]',
        'Strong acid: fully ionises', 'HCl + NaOH → NaCl + H_2O', 'Covalent: sharing of electrons', 'Ionic: transfer of electrons', 'Rate ∝ [A]', 'Catalyst lowers activation energy', 'Le Chatelier: system opposes change', 'Na: 2,8,1  Cl: 2,8,7', 'Benzene C_6H_6 (delocalised)', 'Practical on Thursday, lab 3'],
      box: ['n = m / M', 'pH = 3', 'C_nH_2_n_+_2'],
      dia: ['benzene', 'atom', 'none', 'none']
    },
    phy: {
      heads: ["Newton's laws of motion", 'Kinematics', 'Work, energy and power', 'Vectors', 'Projectiles', 'Simple harmonic motion'],
      lines: ['F = ma', 'v = u + at', 's = ut + 1/2 at^2', 'v^2 = u^2 + 2as', 'W = Fs cos θ', 'KE = 1/2 mv^2, PE = mgh', 'P = W/t (watts)', 'Momentum p = mv', 'Range R = u^2 sin 2θ / g', 'Max height H = u^2 sin^2 θ / 2g', 'T = 2π √(l/g)',
        'g = 9.8 m/s^2', 'Resolving: F_x = F cos θ', 'Eg. m = 2 kg, a = 3 m/s^2', 'F = 2 × 3 = 6 N', '1st law: inertia', '3rd law: action = –reaction', 'Units! always SI'],
      box: ['F = 6 N', 'v = 25 m/s', 'T = 2.0 s'],
      dia: ['fbd', 'none', 'proj', 'none']
    },
    bio: {
      heads: ['The cell', 'Cell organelles', 'Mitosis', 'Classification', 'Diffusion and osmosis'],
      lines: ['Cell = basic unit of life', 'Prokaryotes: no true nucleus', 'Eukaryotes: membrane-bound organelles', 'Mitochondria: site of respiration', 'Ribosomes: protein synthesis', 'Nucleus controls the cell', 'Osmosis: water across a', 'partially permeable membrane',
        'Prophase, metaphase, anaphase', 'telophase (PMAT)', 'Kingdom, phylum, class, order', 'family, genus, species', 'Chloroplast only in plant cells', 'Cell wall: cellulose'],
      box: ['PMAT'],
      dia: ['cell', 'cell', 'none']
    },
    gst: {
      heads: ['Parts of speech', 'Summary writing', 'Concord', 'Essay writing', 'Punctuation', 'Note-making'],
      lines: ['• Noun: names a person, place, thing', '• Pronoun: replaces a noun', '• Verb: shows action or state', '• Adjective: describes a noun', 'Subject must agree with the verb', 'Eg. The list of items is long', 'not "are" (head noun = list)', 'Topic sentence first',
        'Use your own words', 'Avoid repetition', 'Intro, body, conclusion', 'Each para = one main idea', 'Comma before "but" in compound', 'Semicolon joins two clauses', 'Read the passage twice', 'Underline key points'],
      box: ['subject = verb'],
      dia: ['none', 'none']
    },
    csc: {
      heads: ['Algorithms', 'Flowcharts', 'Data types', 'Number systems', 'Loops'],
      lines: ['Algorithm: finite set of steps', 'Input → Process → Output', 'IF score ≥ 40 THEN pass', 'ELSE fail', 'FOR i = 1 TO n', '  sum = sum + i', 'NEXT i', 'Binary 1011 = 11', '(13)_1_0 = (1101)_2', 'int, float, char, bool', 'WHILE x > 0 DO', 'Pseudocode before code'],
      box: ['1011 = 11'],
      dia: ['flow', 'none']
    },
    eco: {
      heads: ['Demand and supply', 'Elasticity', 'Market equilibrium'],
      lines: ['Law of demand: P ↑ Qd ↓', 'Ped = %ΔQd / %ΔP', '|Ped| > 1 elastic', 'Equilibrium: Qd = Qs', 'Shift vs movement along curve', 'Substitutes and complements'],
      box: ['Qd = Qs'],
      dia: ['dsc', 'none']
    }
  };
  NOTES.mth.lines = NOTES.mth.lines.map((s) => s.replace('ab', 'ab'));
  // ↑ ↓ are not in the glyph set; swap for words
  NOTES.eco.lines = NOTES.eco.lines.map((s) => s.replace('P ↑ Qd ↓', 'P up, Qd down'));

  // ---------- printed past-question papers ----------
  const PQ = {
    mth: { uni: 'University of Lagos', dept: 'Department of Mathematics', code: 'MTH 101: Elementary Mathematics I', qs: [
      'Evaluate lim (x→2) of (x² − 4)/(x − 2).', 'Find the sum of the first 20 terms of the AP 3, 7, 11, …', 'Solve 2x² + x − 6 = 0 using the formula method.',
      'If A = {1, 2, 3, 4} and B = {3, 4, 5}, find A ∪ B and A ∩ B.', 'Expand (1 + 2x)⁵ up to the term in x³.', 'Show that sin²θ + cos²θ = 1.', 'Simplify log₂ 8 + log₂ 4 − log₂ 2.', 'Differentiate y = x³ − 4x from first principles.'] },
    chm: { uni: 'University of Ibadan', dept: 'Department of Chemistry', code: 'CHM 101: General Chemistry I', qs: [
      'State Avogadro’s law and calculate the number of moles in 22 g of CO₂.', 'Write the electronic configuration of Na and Cl.', 'Distinguish between ionic and covalent bonding with examples.',
      'Calculate the pH of a 0.001 M HCl solution.', 'Name the first four members of the alkane series.', 'State Le Chatelier’s principle.'] },
    gst: { uni: 'Obafemi Awolowo University', dept: 'Special Electives Unit', code: 'GST 111: Use of English I', qs: [
      'Read the passage below and answer the questions that follow.', 'Summarise paragraph two in not more than 50 words.', 'Identify the parts of speech of the underlined words.',
      'Correct the errors of concord in the sentences below.', 'Write an essay of about 400 words on study habits.'] },
    sma: { uni: 'University of Nairobi', dept: 'School of Mathematics', code: 'SMA 101: Basic Mathematics', qs: [
      'Solve the simultaneous equations 2x + y = 7 and x − y = 2.', 'Find the inverse of the matrix A.', 'Evaluate ∫ (3x² + 2) dx.', 'Prove by induction that 1 + 2 + … + n = n(n + 1)/2.'] },
    phy: { uni: 'University of Nigeria, Nsukka', dept: 'Department of Physics', code: 'PHY 101: General Physics I', qs: [
      'State Newton’s three laws of motion.', 'A car accelerates from rest at 2 m/s² for 10 s. Find its final velocity.', 'Define work and power and give their SI units.', 'A ball is projected at 30° with speed 20 m/s. Find its range.'] }
  };

  function wrap(s, n) { const out = []; let cur = ''; for (const w of s.split(' ')) { if ((cur + ' ' + w).trim().length > n) { out.push(cur.trim()); cur = w; } else cur += ' ' + w; } if (cur.trim()) out.push(cur.trim()); return out; }
  const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

  // ---------- diagrams (in page units, millimetres on A4) ----------
  function diagram(kind, x, y, R) {
    let d = '', t = '';
    if (kind === 'graph') {
      d += wline(x, y + 46, x + 70, y + 46, R) + wline(x + 10, y + 52, x + 10, y, R);
      const pts = []; for (let i = 0; i <= 20; i++) { const u = -1 + i / 10; pts.push([x + 38 + u * 26, y + 44 - u * u * 38 + (R() - 0.5) * 0.4]); }
      d += strokePath(pts);
      t += hand('y = x^2', x + 52, y + 12, { size: 0.24 }, R).d + hand('x', x + 72, y + 48, { size: 0.24 }, R).d;
    } else if (kind === 'venn') {
      d += wbox(x, y, 78, 46, R) + wellipse(x + 30, y + 24, 18, 15, R) + wellipse(x + 50, y + 24, 18, 15, R);
      t += hand('A', x + 18, y + 10, { size: 0.24 }, R).d + hand('B', x + 62, y + 10, { size: 0.24 }, R).d + hand('U', x + 3, y + 8, { size: 0.22 }, R).d;
    } else if (kind === 'benzene') {
      const cx = x + 26, cy = y + 24, r = 18; const pts = [];
      for (let i = 0; i <= 6; i++) { const a = Math.PI / 6 + i * Math.PI / 3; pts.push([cx + Math.cos(a) * r, cy + Math.sin(a) * r]); }
      for (let i = 0; i < 6; i++) d += wline(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], R, 0.3);
      d += wellipse(cx, cy, 10, 10, R);
      t += hand('C_6H_6 benzene', x + 52, y + 26, { size: 0.24 }, R).d;
    } else if (kind === 'atom') {
      d += wellipse(x + 30, y + 24, 5, 5, R) + wellipse(x + 30, y + 24, 14, 14, R) + wellipse(x + 30, y + 24, 23, 23, R);
      for (let i = 0; i < 9; i++) { const a = i * 0.7, r = i < 2 ? 14 : 23; d += wellipse(x + 30 + Math.cos(a) * r, y + 24 + Math.sin(a) * r, 1.2, 1.2, R); }
      t += hand('Na (2,8,1)', x + 60, y + 26, { size: 0.24 }, R).d;
    } else if (kind === 'fbd') {
      d += wbox(x + 22, y + 16, 24, 16, R) + wline(x + 46, y + 24, x + 74, y + 24, R) + wline(x + 68, y + 20, x + 74, y + 24, R) + wline(x + 68, y + 28, x + 74, y + 24, R);
      d += wline(x + 34, y + 32, x + 34, y + 52, R) + wline(x + 30, y + 47, x + 34, y + 52, R) + wline(x + 38, y + 47, x + 34, y + 52, R) + wline(x + 0, y + 32, x + 80, y + 32.4, R);
      t += hand('F', x + 76, y + 22, { size: 0.24 }, R).d + hand('mg', x + 37, y + 52, { size: 0.24 }, R).d + hand('2 kg', x + 27, y + 26, { size: 0.2 }, R).d;
    } else if (kind === 'proj') {
      d += wline(x, y + 46, x + 84, y + 46, R);
      const pts = []; for (let i = 0; i <= 20; i++) { const u = i / 20; pts.push([x + 4 + u * 76, y + 46 - Math.sin(u * Math.PI) * 36]); }
      d += strokePath(pts);
      t += hand('H', x + 40, y + 6, { size: 0.22 }, R).d + hand('R', x + 40, y + 54, { size: 0.22 }, R).d;
    } else if (kind === 'cell') {
      d += wellipse(x + 38, y + 26, 34, 24, R) + wellipse(x + 34, y + 24, 9, 8, R) + wellipse(x + 34, y + 24, 3, 3, R) + wellipse(x + 56, y + 34, 6, 3, R) + wellipse(x + 18, y + 34, 5, 2.5, R);
      d += wline(x + 40, y + 20, x + 82, y + 8, R, 0.2) + wline(x + 62, y + 34, x + 84, y + 40, R, 0.2) + wline(x + 70, y + 14, x + 84, y + 24, R, 0.2);
      t += hand('nucleus', x + 84, y + 9, { size: 0.2, maxX: 205 }, R).d + hand('mitochondrion', x + 86, y + 42, { size: 0.2, maxX: 205 }, R).d + hand('membrane', x + 86, y + 26, { size: 0.2, maxX: 205 }, R).d;
    } else if (kind === 'flow') {
      d += wellipse(x + 30, y + 6, 14, 5, R) + wline(x + 30, y + 11, x + 30, y + 17, R) + wbox(x + 14, y + 17, 32, 10, R) + wline(x + 30, y + 27, x + 30, y + 33, R);
      d += wline(x + 30, y + 33, x + 44, y + 41, R) + wline(x + 44, y + 41, x + 30, y + 49, R) + wline(x + 30, y + 49, x + 16, y + 41, R) + wline(x + 16, y + 41, x + 30, y + 33, R);
      t += hand('Start', x + 23, y + 8, { size: 0.18 }, R).d + hand('Input n', x + 18, y + 24, { size: 0.18 }, R).d + hand('n>0?', x + 23, y + 43, { size: 0.18 }, R).d;
    } else if (kind === 'dsc') {
      d += wline(x + 6, y, x + 6, y + 50, R) + wline(x + 6, y + 50, x + 80, y + 50, R) + wline(x + 12, y + 6, x + 72, y + 46, R) + wline(x + 12, y + 46, x + 72, y + 6, R);
      t += hand('D', x + 74, y + 48, { size: 0.22 }, R).d + hand('S', x + 74, y + 8, { size: 0.22 }, R).d + hand('P', x - 2, y + 4, { size: 0.22 }, R).d + hand('Q', x + 80, y + 56, { size: 0.22 }, R).d;
    }
    return { d, t };
  }

  // ---------- page kinds ----------
  function notesPage(subj, idx, opt) {
    const C = NOTES[subj] || NOTES.mth;
    const R = rng(subj + ':' + idx + ':' + (opt.seed || ''));
    const pen = opt.pen || (subj === 'chm' || subj === 'csc' ? 'black' : 'blue');
    let ruled = '', ink = '', red = '', hl = '', head = '';
    const top = 26, gap = 8.2;
    for (let y = top; y < 290; y += gap) ruled += `M0 ${y.toFixed(1)}H210`;
    // header line: course code + date, written at the top
    const first = idx % 4 === 0;
    let y = top + gap - 1.6;
    head += hand(opt.code || '', 30, top - 6, { size: 0.24 }, R).d;
    head += hand(opt.date || '', 160, top - 6, { size: 0.22, maxX: 206 }, R).d;
    let li = Math.floor(R() * C.lines.length);
    let row = 0;
    const rows = Math.floor((290 - y) / gap);
    let usedDia = false;
    while (row < rows) {
      const ry = y + row * gap;
      if (row === 0 || (R() < 0.12 && row < rows - 4)) {
        const h = C.heads[(idx + row) % C.heads.length];
        const r = hand(h, 30, ry, { size: 0.34 }, R);
        ink += r.d; ink += wline(30, ry + 2, Math.min(r.x, 196), ry + 2.4, R, 0.5);
        row += 2; continue;
      }
      if (!usedDia && row > 3 && row < rows - 8 && R() < 0.22) {
        const kind = C.dia[(idx + row) % C.dia.length];
        if (kind !== 'none') { const g = diagram(kind, 40 + R() * 30, ry - 4, R); ink += g.d + g.t; row += 8; usedDia = true; continue; }
      }
      if (R() < 0.1) { row += 1; continue; }
      const line = C.lines[li++ % C.lines.length];
      const indent = 30 + (R() < 0.3 ? 8 : 0);
      const r = hand(line, indent, ry, { size: 0.29 + R() * 0.02 }, R);
      ink += r.d;
      if (R() < 0.1) { hl += `M${indent - 1} ${(ry - 2).toFixed(1)}H${Math.min(r.x + 1, 200).toFixed(1)}`; }
      if (R() < 0.08) {
        const b = C.box[Math.floor(R() * C.box.length)];
        row += 1; const by = y + row * gap; const rb = hand(b, 56, by, { size: 0.3 }, R);
        red += ''; ink += rb.d + wbox(52, by - 6.2, rb.x - 48, 8.6, R);
      }
      row += 1;
    }
    // occasional red-pen tick in the margin
    if (R() < 0.35) red += wline(8, 120, 11, 124, R, 0.2) + wline(11, 124, 18, 112, R, 0.2);
    return `<rect class="pg-paper" width="210" height="297"/>` +
      `<path class="pg-rule" d="${ruled}"/><path class="pg-margin" d="M25 0V297"/>` +
      (hl ? `<path class="pg-hl" d="${hl}"/>` : '') +
      `<path class="pg-ink pg-ink--${pen}" d="${head}${ink}"/>` + (red ? `<path class="pg-red" d="${red}"/>` : '');
  }

  function examPage(subj, idx, opt) {
    const P = PQ[subj] || PQ.mth;
    const R = rng('pq:' + subj + ':' + idx);
    const year = opt.year || (2023 - (idx % 6));
    let t = '', y = 22;
    const line = (s, cls, size, x = 18) => { t += `<text class="pg-print ${cls}" x="${x}" y="${y.toFixed(1)}" font-size="${size}">${esc(s)}</text>`; };
    if (idx % 3 === 0) {
      line(P.uni, 'pg-b', 6.2, 105); y += 8; line(P.dept, '', 4.4, 105); y += 6.4; line(P.code, 'pg-b', 4.6, 105); y += 6.4;
      line(`First semester examinations, ${year - 1}/${year} session`, '', 4, 105); y += 6; line('Time allowed: 2 hours. Answer any four questions.', 'pg-i', 3.8, 105); y += 4;
      t = t.replace(/x="105"/g, 'x="105" text-anchor="middle"');
      t += `<path class="pg-rule-print" d="M18 ${y.toFixed(1)}H192"/>`; y += 10;
    } else { y += 4; }
    let q = (idx % 3) * 3 + 1;
    for (let k = 0; k < 12 && y < 270; k++) {
      const text = P.qs[(idx * 3 + k) % P.qs.length];
      const parts = wrap(text, 78);
      parts.forEach((p, i) => { line((i === 0 ? `${q}. ` : '    ') + p, '', 4.1, i === 0 ? 18 : 22); y += 5.6; });
      if (R() < 0.45) { ['(a)', '(b)'].forEach((s) => { line(`${s} ` + wrap(P.qs[(k + idx + 2) % P.qs.length], 70)[0], '', 3.9, 26); y += 5.4; }); }
      y += 4.6; q++;
    }
    // photocopy: a grey edge band and a staple
    return `<rect class="pg-paper pg-paper--copy" width="210" height="297"/><rect class="pg-copyedge" x="203" width="7" height="297"/>` +
      `<path class="pg-staple" d="M10 8l9 -3"/>` + t +
      `<text class="pg-print" x="105" y="290" font-size="3.6" text-anchor="middle">Page ${opt.pages ? idx + 1 : (idx % 4) + 1} of ${opt.pages || 4}</text>`; // opt.pages: the document's real count (merged from Slice 2, 2026-11-06)
  }

  function handoutPage(subj, idx, opt) {
    const R = rng('ho:' + subj + ':' + idx);
    const C = NOTES[subj] || NOTES.chm;
    let t = '', y = 24, rect = '';
    const line = (s, cls, size, x = 20) => { t += `<text class="pg-print ${cls}" x="${x}" y="${y.toFixed(1)}" font-size="${size}">${esc(s)}</text>`; };
    line((opt.title || C.heads[idx % C.heads.length]), 'pg-b', 6, 20); y += 10;
    for (let k = 0; k < 28 && y < 276; k++) {
      if (k % 7 === 6) { // a small table
        const rows = 4; rect += `<path class="pg-rule-print" d="`;
        for (let r = 0; r <= rows; r++) rect += `M20 ${(y + r * 7).toFixed(1)}H190`;
        rect += `M20 ${y}V${y + rows * 7}M80 ${y}V${y + rows * 7}M140 ${y}V${y + rows * 7}M190 ${y}V${y + rows * 7}"/>`;
        for (let r = 0; r < rows; r++) { const yy = y + r * 7 + 5; t += `<text class="pg-print${r === 0 ? ' pg-b' : ''}" x="23" y="${yy}" font-size="3.6">${r === 0 ? 'Test' : 'Sample ' + r}</text><text class="pg-print" x="83" y="${yy}" font-size="3.6">${r === 0 ? 'Observation' : ['Colour change', 'Precipitate', 'No change'][r - 1]}</text><text class="pg-print" x="143" y="${yy}" font-size="3.6">${r === 0 ? 'Inference' : ['Fe²⁺ present', 'Cl⁻ present', '—'][r - 1]}</text>`; }
        y += rows * 7 + 8; continue;
      }
      if (k % 5 === 0 && k) { y += 3; line(C.heads[(idx + k) % C.heads.length], 'pg-b', 4.6); y += 7; }
      const s = C.lines[(idx * 5 + k) % C.lines.length].replace(/[_^]/g, '');
      const para = wrap(s + '. ' + C.lines[(idx + k * 3) % C.lines.length].replace(/[_^]/g, '') + '. ' + C.lines[(k + 2) % C.lines.length].replace(/[_^]/g, '') + '.', 82);
      para.forEach((p) => { line(p, '', 3.9); y += 5.2; });
      y += 2.6;
    }
    return `<rect class="pg-paper" width="210" height="297"/>${rect}${t}`;
  }

  function page(spec, idx) {
    const kind = spec.kind || 'notes', subj = spec.subj || 'mth';
    if (kind === 'exam') return examPage(subj, idx, spec);
    if (kind === 'handout') return handoutPage(subj, idx, spec);
    if (kind === 'form') return formPage(idx, spec);
    return notesPage(subj, idx, spec);
  }

  function formPage(idx, spec) {
    let t = '', y = 26;
    const line = (s, cls, size, x = 20) => { t += `<text class="pg-print ${cls}" x="${x}" y="${y}" font-size="${size}">${esc(s)}</text>`; };
    line(spec.title || 'Hostel accommodation form', 'pg-b', 6.4); y += 12;
    let boxes = '';
    ['Matric number', 'Faculty', 'Department', 'Level', 'Hall of residence', 'Room preference', 'Next of kin', 'Phone', 'Signature', 'Date'].forEach((f) => {
      line(f, '', 4); boxes += `M70 ${y - 5}H190V${y + 2}H70Z`; y += 14;
    });
    const R = rng('form' + idx);
    const fill = hand('190404123', 74, 38, { size: 0.3 }, R).d + hand('Science', 74, 52, { size: 0.3 }, R).d + hand('Mathematics', 74, 66, { size: 0.3 }, R).d + hand('100', 74, 80, { size: 0.3 }, R).d + hand('Moremi Hall', 74, 94, { size: 0.3 }, R).d;
    return `<rect class="pg-paper" width="210" height="297"/><path class="pg-rule-print" d="${boxes}"/>${t}<path class="pg-ink pg-ink--blue" d="${fill}"/>`;
  }

  // Public: SVG markup for one page. spec = { kind, subj, code, date, title }, idx = page index (0-based).
  function svg(spec, idx, label) {
    return `<svg class="pg" viewBox="0 0 210 297" role="img" aria-label="${esc(label || 'Page ' + (idx + 1))}" preserveAspectRatio="xMidYMid slice">${page(spec, idx)}</svg>`;
  }

  // Lazy fill: any element with data-pg="<key>|<idx>" gets its page when it scrolls near.
  const registry = {};
  function register(key, spec) { registry[key] = spec; }
  let io;
  function hydrate(root) {
    const els = (root || document).querySelectorAll('[data-pg]:not([data-pg-done])');
    if (!io) io = new IntersectionObserver((ents) => {
      for (const e of ents) if (e.isIntersecting) { fill(e.target); io.unobserve(e.target); }
    }, { rootMargin: '400px 400px' });
    els.forEach((el) => io.observe(el));
  }
  function fill(el) {
    if (el.dataset.pgDone) return;
    const [key, i] = el.dataset.pg.split('|');
    const spec = registry[key] || { kind: 'notes', subj: 'mth' };
    el.innerHTML = svg(spec, Number(i), el.dataset.pgLabel);
    el.dataset.pgDone = '1';
  }

  window.PlixPages = { svg, register, hydrate, fill, hand, rng };
})();

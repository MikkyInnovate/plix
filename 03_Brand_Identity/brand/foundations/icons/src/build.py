"""Plix icon build (P4c). The master for every custom and nav icon.

Run:  <venv>/bin/python -I src/build.py [--refresh /path/to/full-hugeicons.json]
Needs skia-pathops (pip install skia-pathops) for the filled states.

- Custom and nav icons are drawn here in the Hugeicons grammar: 24 grid, 2-22 live area,
  round caps and joins, Hugeicons' smooth (continuous-curvature) corners.
- Filled "selected" states are real boolean geometry (silhouette minus knockouts), flattened
  to one fill path. No masks or clipPaths, so flutter_svg renders them as drawn.
- Hugeicons glyphs come from the official `hugeicons` Flutter package 4.4.0 (MIT,
  Copyright (c) 2024 Halal Labs). `--refresh` re-extracts the subset we use from the
  package's lib/styles/stroke_rounded.dart (parsed to JSON first).
"""
import json, math, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)                       # .../foundations/icons
SW = 1.75                                          # THE stroke weight (dp at 24 dp)
SUBSET = os.path.join(HERE, 'hugeicons-subset.json')

# ---------------------------------------------------------------- geometry
# A subpath is {'pts': [(x,y)], 'segs': [('L',(x,y)) | ('C',(c1),(c2),(p))], 'closed': bool}
def sp(start, closed=False):
    return {'start': start, 'segs': [], 'closed': closed}

def corner(V, u, v, r, smooth=True):
    """Segments that round vertex V. u = unit vector V->previous point, v = unit V->next.
    Returns (start_point, [segments]). smooth=True uses Hugeicons' 90-degree smooth corner."""
    S = (V[0] + u[0] * r, V[1] + u[1] * r)
    E = (V[0] + v[0] * r, V[1] + v[1] * r)
    if smooth:
        a, b, c = 0.5286, 0.2929, 0.1464
        P = lambda w, t: (V[0] + w[0] * t * r, V[1] + w[1] * t * r)
        mid = (V[0] + (u[0] + v[0]) * c * r, V[1] + (u[1] + v[1]) * c * r)
        return S, [('C', P(u, a), P(u, b), mid), ('C', P(v, b), P(v, a), E)]
    k = 0.5523
    return S, [('C', (S[0] + (V[0] - S[0]) * k, S[1] + (V[1] - S[1]) * k),
                     (E[0] + (V[0] - E[0]) * k, E[1] + (V[1] - E[1]) * k), E)]

def unit(a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy)
    return (dx / L, dy / L), L

def poly(points, radii, closed=True):
    """Polygon / polyline with rounded vertices. radii: number or list (0 = sharp)."""
    n = len(points)
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * n
    out = None
    idx = range(n) if closed else range(n)
    for i in idx:
        V = points[i]
        r = radii[i]
        is_end = (not closed) and (i == 0 or i == n - 1)
        if r == 0 or is_end:
            if out is None:
                out = sp(V, closed)
            else:
                out['segs'].append(('L', V))
            continue
        P0 = points[(i - 1) % n]; P1 = points[(i + 1) % n]
        u, Lu = unit(V, P0); v, Lv = unit(V, P1)
        r = min(r, Lu / 2 if (closed or i - 1 > 0) else Lu, Lv / 2 if (closed or i + 1 < n - 1) else Lv)
        dot = u[0] * v[0] + u[1] * v[1]
        S, segs = corner(V, u, v, r, smooth=abs(dot) < 0.05)
        if out is None:
            out = sp(S, closed)
        else:
            out['segs'].append(('L', S))
        out['segs'].extend(segs)
    if closed:
        out['segs'].append(('L', out['start']))
    return out

def rect(x, y, w, h, r):
    return poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], r)

def circle(cx, cy, r):
    k = 0.5523 * r
    s = sp((cx + r, cy), True)
    s['segs'] = [('C', (cx + r, cy + k), (cx + k, cy + r), (cx, cy + r)),
                 ('C', (cx - k, cy + r), (cx - r, cy + k), (cx - r, cy)),
                 ('C', (cx - r, cy - k), (cx - k, cy - r), (cx, cy - r)),
                 ('C', (cx + k, cy - r), (cx + r, cy - k), (cx + r, cy))]
    return s

def line(*pts):
    s = sp(pts[0])
    s['segs'] = [('L', p) for p in pts[1:]]
    return s

def quad(a, c, b):
    s = sp(a)
    s['segs'] = [('C', (a[0] + 2 / 3 * (c[0] - a[0]), a[1] + 2 / 3 * (c[1] - a[1])),
                       (b[0] + 2 / 3 * (c[0] - b[0]), b[1] + 2 / 3 * (c[1] - b[1])), b)]
    return s

def xf(s, fn):
    o = sp(fn(s['start']), s['closed'])
    for seg in s['segs']:
        o['segs'].append((seg[0],) + tuple(fn(p) for p in seg[1:]))
    return o

def rot(s, deg, cx, cy):
    a = math.radians(deg); ca, sa = math.cos(a), math.sin(a)
    return xf(s, lambda p: (cx + (p[0] - cx) * ca - (p[1] - cy) * sa, cy + (p[0] - cx) * sa + (p[1] - cy) * ca))

def move(s, dx, dy):
    return xf(s, lambda p: (p[0] + dx, p[1] + dy))

def f(v):
    s = f'{v:.2f}'.rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s

def d_of(subs):
    out = []
    for s in subs:
        out.append(f"M{f(s['start'][0])} {f(s['start'][1])}")
        for seg in s['segs']:
            if seg[0] == 'L':
                out.append(f"L{f(seg[1][0])} {f(seg[1][1])}")
            else:
                out.append('C' + ' '.join(f'{f(p[0])} {f(p[1])}' for p in seg[1:]))
        if s['closed']:
            out.append('Z')
    return ''.join(out)

# ------------------------------------------------- Hugeicons path parser (no arcs in the set)
def parse_d(d):
    toks = re.findall(r'[MLHVCSQZmlhvcsqz]|-?\d*\.?\d+(?:e-?\d+)?', d)
    subs, cur, i, cmd = [], None, 0, None
    x = y = 0.0; lastc = None
    def num():
        nonlocal i
        v = float(toks[i]); i += 1; return v
    while i < len(toks):
        if re.match(r'[A-Za-z]', toks[i]):
            cmd = toks[i]; i += 1
        rel = cmd.islower(); C = cmd.upper()
        if C == 'Z':
            cur['closed'] = True
            if (x, y) != cur['start']:
                cur['segs'].append(('L', cur['start']))
            x, y = cur['start']; lastc = None
            continue
        ox, oy = (x, y) if rel else (0, 0)
        if C == 'M':
            x, y = num() + ox, num() + oy; cur = sp((x, y)); subs.append(cur); cmd = 'l' if rel else 'L'; lastc = None
        elif C == 'L':
            x, y = num() + ox, num() + oy; cur['segs'].append(('L', (x, y))); lastc = None
        elif C == 'H':
            x = num() + ox; cur['segs'].append(('L', (x, y))); lastc = None
        elif C == 'V':
            y = num() + oy; cur['segs'].append(('L', (x, y))); lastc = None
        elif C == 'C':
            c1 = (num() + ox, num() + oy); c2 = (num() + ox, num() + oy); x, y = num() + ox, num() + oy
            cur['segs'].append(('C', c1, c2, (x, y))); lastc = c2
        elif C == 'S':
            c1 = (2 * x - lastc[0], 2 * y - lastc[1]) if lastc else (x, y)
            c2 = (num() + ox, num() + oy); x, y = num() + ox, num() + oy
            cur['segs'].append(('C', c1, c2, (x, y))); lastc = c2
        elif C == 'Q':
            c = (num() + ox, num() + oy); p0 = (x, y); x, y = num() + ox, num() + oy
            q = quad(p0, c, (x, y)); cur['segs'].extend(q['segs']); lastc = None
    return subs

def huge_subs(els):
    out = []
    for tag, a in els:
        if tag == 'path':
            out += parse_d(a['d'])
        elif tag == 'circle':
            out.append(circle(float(a['cx']), float(a['cy']), float(a['r'])))
        elif tag == 'rect':
            x, y, w, h = (float(a[k]) for k in ('x', 'y', 'width', 'height'))
            out.append(rect(x, y, w, h, float(a.get('rx', 0)) * 1.6))
        elif tag == 'ellipse':
            cx, cy, rx, ry = (float(a[k]) for k in ('cx', 'cy', 'rx', 'ry'))
            out.append(xf(circle(0, 0, 1), lambda p: (cx + p[0] * rx, cy + p[1] * ry)))
    return out

# ---------------------------------------------------------------- pathops (filled states)
def P(subs):
    import pathops
    p = pathops.Path()
    for s in subs:
        p.moveTo(*s['start'])
        for seg in s['segs']:
            if seg[0] == 'L':
                p.lineTo(*seg[1])
            else:
                p.cubicTo(*seg[1], *seg[2], *seg[3])
        if s['closed']:
            p.close()
    return p

def stroked(subs, w=SW):
    import pathops
    p = P(subs)
    p.stroke(w, pathops.LineCap.ROUND_CAP, pathops.LineJoin.ROUND_JOIN, 4)
    p.convertConicsToQuads()
    return p

def filled(ops):
    """ops: list of (op, subs[, width]). op in add_fill, add_stroke, add_body (fill+stroke),
    sub_stroke, sub_fill. Returns an SVG path 'd' plus its fill rule."""
    import pathops
    acc = pathops.Path()
    for o in ops:
        kind, subs = o[0], o[1]
        w = o[2] if len(o) > 2 else SW
        if kind == 'add_body':
            part = pathops.op(P(subs), stroked(subs, w), pathops.PathOp.UNION)
            acc = pathops.op(acc, part, pathops.PathOp.UNION)
        elif kind == 'add_fill':
            acc = pathops.op(acc, P(subs), pathops.PathOp.UNION)
        elif kind == 'add_stroke':
            acc = pathops.op(acc, stroked(subs, w), pathops.PathOp.UNION)
        elif kind == 'sub_stroke':
            acc = pathops.op(acc, stroked(subs, w), pathops.PathOp.DIFFERENCE)
        elif kind == 'sub_fill':
            acc = pathops.op(acc, P(subs), pathops.PathOp.DIFFERENCE)
    acc.convertConicsToQuads()
    out = []
    letter = {'MOVE': 'M', 'LINE': 'L', 'QUAD': 'Q', 'CUBIC': 'C', 'CLOSE': 'Z'}
    for verb, pts in acc:  # raw Skia verbs
        L = letter[verb.name]
        out.append(L + ' '.join(f'{f(x)} {f(y)}' for x, y in pts))
    rule = 'evenodd' if 'EVEN' in str(acc.fillType) else 'nonzero'
    return ''.join(out), rule

# ---------------------------------------------------------------- SVG writers
CREDIT_HUGE = 'Derived from Hugeicons {name} (stroke-rounded, free, MIT, (c) 2024 Halal Labs / Hugeicons). '
def svg_outline(subs, title, note=''):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none">'
            f'<!-- Plix icon: {title}. 24 dp grid, {SW} stroke, round caps and joins. {note}-->'
            f'<path d="{d_of(subs)}" stroke="currentColor" stroke-width="{SW}" stroke-linecap="round" stroke-linejoin="round"/></svg>\n')

def svg_filled(d, rule, title, note=''):
    fr = f' fill-rule="{rule}"' if rule == 'evenodd' else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none">'
            f'<!-- Plix icon: {title}, filled (selected). Outlined geometry, flat fill, no masks. {note}-->'
            f'<path d="{d}" fill="currentColor"{fr}/></svg>\n')

def svg_huge(els, name):
    parts = []
    for tag, a in els:
        at = ' '.join(f'{re.sub(r"([A-Z])", lambda m: "-" + m.group(1).lower(), k)}="{v}"' for k, v in a.items() if k != 'key')
        parts.append(f'<{tag} {at}/>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none">'
            f'<!-- Hugeicons strokeRounded{name} (free, MIT, (c) 2024 Halal Labs). Unmodified from hugeicons 4.4.0 (pub.dev). -->'
            + ''.join(parts) + '</svg>\n')

# ---------------------------------------------------------------- the Plix atoms
TILT = -8   # logo B's Tag tilt

def tag_shape(cx, cy, s, k_ratio=0.36, r_ratio=0.42, tilt=TILT):
    """The Tag sticker: a smooth square with logo B's 45-degree peel at the bottom-right.
    Returns (outline subpath, flap curve subpath, cut points)."""
    h = s / 2; k = s * k_ratio; R = s * r_ratio
    pts = [(-h, -h), (h, -h), (h, h - k), (h - k, h), (-h, h)]
    body = poly([(cx + x, cy + y) for x, y in pts], [R, R, 0.9, 0.9, R])
    A = (cx + h, cy + h - k); B = (cx + h - k, cy + h)
    M = ((A[0] + B[0]) / 2, (A[1] + B[1]) / 2)
    n = (-1 / math.sqrt(2), -1 / math.sqrt(2))
    C = (M[0] + n[0] * 0.78 * k, M[1] + n[1] * 0.78 * k)
    # flap starts/ends a hair inside the cut so its caps sit on the edge line
    flap = quad(A, C, B)
    return rot(body, tilt, cx, cy), rot(flap, tilt, cx, cy)

def page(x, y, w, h, r, fold=0):
    """A page. fold > 0 = Hugeicons-style folded corner at bottom-right (returns body, flap)."""
    if not fold:
        return rect(x, y, w, h, r), None
    body = poly([(x, y), (x + w, y), (x + w, y + h - fold), (x + w - fold, y + h), (x, y + h)], [r, r, 0.6, 0.6, r])
    fx, fy = x + w - fold, y + h - fold
    flap = poly([(x + w, fy), (fx + 0.0, fy), (fx, y + h)], [0, 1.8, 0], closed=False)
    return body, flap

# ---------------------------------------------------------------- icon designs
def brackets(inset=3, arm=5.2, r=4.2):
    a, b = inset, 24 - inset
    return [poly([(a, a + arm), (a, a), (a + arm, a)], [0, r, 0], False),
            poly([(b - arm, a), (b, a), (b, a + arm)], [0, r, 0], False),
            poly([(b, b - arm), (b, b), (b - arm, b)], [0, r, 0], False),
            poly([(a + arm, b), (a, b), (a, b - arm)], [0, r, 0], False)]

def icon_scan():
    pb, flap = page(7.5, 6.3, 9, 11.4, 2.4, fold=4)
    outline = brackets(arm=4.8) + [pb, flap]
    ops = [('add_stroke', brackets(arm=4.8)), ('add_body', [pb]), ('sub_stroke', [flap], 1.35)]
    return outline, ops

def icon_stack():
    front = rect(8.5, 9, 12, 12, 4)
    # back page peeks out top-left; its visible run stops short of the front page
    back = poly([(6.4, 15), (3.5, 15), (3.5, 3), (15.5, 3), (15.5, 6.9)], [0, 3.6, 3.6, 3.6, 0], False)
    plus = [line((14.5, 12.4), (14.5, 17.6)), line((11.9, 15), (17.1, 15))]
    outline = [back, front] + plus
    ops = [('add_stroke', [back]), ('add_body', [front]), ('sub_stroke', plus, 1.5)]
    return outline, ops

def icon_tag(emoji=True):
    body, flap = tag_shape(12, 12, 16.2)
    outline = [body, flap]
    ops = [('add_body', [body]), ('sub_stroke', [flap], 1.4)]
    if emoji:
        dot = rot(circle(9.1, 9.3, 2.1), TILT, 12, 12)
        outline.append(dot)
        ops.append(('sub_fill', [rot(circle(9.1, 9.3, 2.1 + 0.15), TILT, 12, 12)]))
    return outline, ops

def icon_rank():
    # podium with the Tag on the top step: the leaderboard celebrates people
    left = poly([(3, 21), (3, 15.5), (9, 15.5), (9, 21)], [0, 2.4, 0, 0], False)
    mid = poly([(9, 21), (9, 12.5), (15, 12.5), (15, 21)], [0, 2.4, 2.4, 0], False)
    right = poly([(15, 21), (15, 17), (21, 17), (21, 21)], [0, 0, 2.4, 0], False)
    base = line((2.5, 21), (21.5, 21))
    tg, flap = tag_shape(12, 6.2, 6.6, k_ratio=0.0001, r_ratio=0.38)
    tg = rot(rect(8.7, 2.9, 6.6, 6.6, 2.5), TILT, 12, 6.2)
    outline = [left, mid, right, base, tg]
    blocks = [poly([(3, 21), (3, 15.5), (9, 15.5), (9, 21)], [0, 2.4, 0, 0]),
              poly([(9, 21), (9, 12.5), (15, 12.5), (15, 21)], [0, 2.4, 2.4, 0]),
              poly([(15, 21), (15, 17), (21, 17), (21, 21)], [0, 0, 2.4, 0])]
    # filled: three silhouettes with 1.4 gaps (shared edges can't be slotted cleanly)
    e = SW / 2
    solid = [poly([(3 - e, 21 + e), (3 - e, 15.5 - e), (8.45, 15.5 - e), (8.45, 21 + e)], [1, 2.8, 1, 1]),
             poly([(9.55, 21 + e), (9.55, 12.5 - e), (14.45, 12.5 - e), (14.45, 21 + e)], [1, 2.8, 2.8, 1]),
             poly([(15.55, 21 + e), (15.55, 17 - e), (21 + e, 17 - e), (21 + e, 21 + e)], [1, 1, 2.8, 1])]
    ops = [('add_fill', solid), ('add_body', [tg])]
    return outline, ops

def icon_send():
    # a paper plane folded from a page, with one round-cap trail mark
    body = poly([(2.8, 10.2), (21, 3), (14.6, 21), (11.2, 12.9)], [1.6, 1.4, 1.6, 0.8])
    crease = line((11.2, 12.9), (17.2, 6.9))
    trail = [line((3.2, 20.8), (4.7, 19.3)), line((6.9, 17.1), (8.2, 15.8))]
    outline = [body, crease] + trail
    ops = [('add_body', [body]), ('sub_stroke', [line((12.3, 11.8), (16.4, 7.7))], 1.35), ('add_stroke', trail)]
    return outline, ops

def icon_celebrate():
    body, flap = tag_shape(9.2, 14.6, 11.4)
    ox, oy = 15.4, 8.6
    bits = []
    for ang in (-98, -45, 8):
        a = math.radians(ang)
        bits.append(line((ox + math.cos(a) * 2.7, oy + math.sin(a) * 2.7), (ox + math.cos(a) * 5.5, oy + math.sin(a) * 5.5)))
    outline = [body, flap] + bits
    ops = [('add_body', [body]), ('sub_stroke', [flap], 1.3), ('add_stroke', bits)]
    return outline, ops

# nav: Library + Explore are Hugeicons glyphs (outline unmodified apart from weight),
# with filled states drawn by us from their own geometry.
def icon_library(H):
    subs = huge_subs(H['strokeRoundedLibrary'])
    outline = subs
    book1, book2 = subs[0], subs[6]   # key0 and key4 (each dot is 2 subpaths)
    ops = [('add_body', [book1, book2]),
           ('sub_stroke', [line((3.9, 7), (8.1, 7))], 1.35),
           ('sub_stroke', [line((13.3, 7.4), (17.2, 6.2))], 1.35),
           ('sub_fill', [circle(6, 17, 1.05), circle(17.78, 16.69, 1.05)])]
    return outline, ops

def icon_explore(H):
    subs = huge_subs(H['strokeRoundedDiscoverCircle'])
    ring, needle = subs[0], subs[1]
    ops = [('add_body', [ring]), ('sub_fill', [needle]), ('add_fill', [circle(12, 12, 1.25)])]
    return subs, ops

CUSTOM = {
    'scan':      ('Scan', icon_scan, 'Scan a page: the scan frame around a page with a folded corner.'),
    'stack':     ('Add pages', icon_stack, 'Add pages to a document (the brand word is Stack; the UI says Add pages).'),
    'tag':       ('Tag', icon_tag, 'A person\'s Tag: the sticker with logo B\'s peel and an emoji slot. Not the logo.'),
    'rank':      ('Rank', icon_rank, 'Leaderboard and rank: a podium with a Tag on the top step.'),
    'send':      ('Send to @handle', icon_send, 'Send a file to a person: a paper plane folded from a page, with a round-cap trail.'),
    'celebrate': ('Celebrate', icon_celebrate, 'A Tag that just popped: three round-cap rays. No sparkles, no stars.'),
}
NAV = {  # file name: (label, builder or custom key)
    'library': ('Library', 'library'),
    'explore': ('Explore', 'explore'),
    'leaderboard': ('Leaderboard', 'rank'),
    'me': ('Me', 'tag'),
    'scan': ('Scan', 'scan'),
}

# ---------------------------------------------------------------- screen map (Hugeicons names, verified)
G = 'HugeIcons.strokeRounded'
SCREENS = [
 ('Global', 'App bar, sheets, states', [('Back', 'ArrowLeft02'), ('Close / clear', 'Cancel01'), ('More (overflow)', 'MoreVertical'), ('Search', 'Search01'), ('Dropdown', 'ArrowDown01'), ('Row chevron', 'ArrowRight01'), ('Offline banner', 'WifiOff01'), ('Sync waiting', 'Clock01'), ('Sync failed', 'Alert02'), ('Retry', 'Refresh'), ('Inline error', 'AlertCircle'), ('Selected / done', 'Tick02'), ('Undo', 'Undo')]),
 ('Resource types', 'S03, S31, S40 type chips and row tags', [('Past questions', 'FileQuestionMark'), ('Lecture notes', 'Note01'), ('Study materials', 'Files02'), ('Textbook', 'Book02'), ('Other', 'File01')]),
 ('S01', 'Splash', []),
 ('S02', 'Q1 Studying', [('Search fields', 'Search01'), ('Clear', 'Cancel01'), ('Picked chip', 'Tick02')]),
 ('S03', 'Q2 Looking for', [('Type chips', 'see Resource types'), ('Picked chip', 'Tick02')]),
 ('S04', 'Q3 University', [('Search', 'Search01'), ('University row', 'University'), ('Clear', 'Cancel01')]),
 ('S05', 'Sign-in sheet', [('Continue with Google', 'OFFICIAL Google "G" mark (not a Hugeicon)'), ('Close', 'Cancel01'), ('Inline error', 'AlertCircle')]),
 ('S06', 'Create your Tag', [('Tag preview', 'plix:tag'), ('Colour picker', 'Palette'), ('Emoji tab', 'Smile'), ('Handle free', 'Tick02'), ('Handle taken', 'Alert02'), ('Suggest another', 'Shuffle')]),
 ('S10', 'Library · Documents', [('Nav', 'plix nav'), ('Search', 'Search01'), ('Sort', 'ArrowUpDown'), ('New folder', 'FolderAdd'), ('Folder row', 'Folder01'), ('Sync waiting / failed', 'Clock01 / Alert02'), ('Row more', 'MoreVertical'), ('Empty: Scan', 'plix:scan'), ('Empty: Import PDF', 'FileImport'), ('Scan FAB', 'plix:scan (filled)')]),
 ('S11', 'Folder', [('Back', 'ArrowLeft02'), ('Rename', 'PencilEdit02'), ('Delete', 'Delete02'), ('More', 'MoreVertical')]),
 ('S12', 'Document', [('Add pages FAB', 'plix:stack'), ('Add pages ▾ Scan', 'plix:scan'), ('Add pages ▾ Import', 'FileImport'), ('Publish to community', 'Upload04'), ('Published badge', 'Globe02'), ('Send to @handle', 'plix:send'), ('Rename', 'PencilEdit02'), ('Move', 'FolderMoveTo'), ('Subject', 'BookOpen01'), ('Export PDF', 'FileExport'), ('Share file', 'Share08'), ('Delete', 'Delete02')]),
 ('S13', 'Edit pages', [('Drag handle', 'DragDropVertical'), ('Rotate', 'RotateClockwise'), ('Delete', 'Delete02'), ('Undo snackbar', 'Undo'), ('Done', 'Tick02')]),
 ('S14', 'Library · Saved', [('Saved', 'Bookmark02'), ('Search', 'Search01')]),
 ('S15', 'Library · Downloads', [('Downloaded', 'Download04'), ('Storage used', 'HardDrive'), ('Delete', 'Delete02')]),
 ('S16', 'Library · Shared with me', [('Requests row', 'Inbox'), ('Save to my Library', 'FileImport'), ('Sender', 'plix:tag (their Tag)')]),
 ('S17', 'Requests', [('Accept', 'Tick02'), ('Decline', 'Cancel01'), ('Block', 'UserBlock01'), ('Report', 'Flag02'), ('More', 'MoreVertical')]),
 ('S20', 'Scanner', [('ML Kit system UI', 'none'), ('Play services missing → import', 'FileImport')]),
 ('S21', 'Save sheet', [('Add to existing', 'plix:stack'), ('New document', 'FileAdd'), ('Folder', 'Folder01'), ('Subject', 'BookOpen01'), ('Quality: Standard', 'Image01'), ('Quality: Text mode', 'TextFont'), ('Dropdown', 'ArrowDown01')]),
 ('S22', 'Import', [('Import', 'FileImport'), ('Error', 'Alert02')]),
 ('S30', 'Explore home', [('Nav', 'plix nav'), ('Search', 'Search01'), ('Shelf: see all', 'ArrowRight01'), ('Dismiss onboarding card', 'Cancel01'), ('Offline banner', 'WifiOff01'), ('Scan FAB', 'plix:scan (filled)')]),
 ('S31', 'Results', [('Search', 'Search01'), ('Filters', 'FilterHorizontal'), ('Remove filter chip', 'Cancel01'), ('Type tags', 'see Resource types'), ('Empty: Scan / Import', 'plix:scan / FileImport')]),
 ('S32', 'Resource detail', [('Download', 'Download04'), ('Save', 'Bookmark02'), ('Share ▾', 'Share08'), ('Share ▾ Link', 'Link04'), ('Share ▾ Send to @handle', 'plix:send'), ('Report', 'Flag02'), ('Licence', 'License'), ('University', 'University'), ('Year', 'Calendar03'), ('Uploader chip', 'plix:tag (their Tag)')]),
 ('S33', 'Viewer', [('Back', 'ArrowLeft02'), ('Share', 'Share08'), ('Go to page', 'ArrowDown01')]),
 ('S34', 'Report sheet', [('Report', 'Flag02'), ('Sent / thanks', 'Tick02')]),
 ('S40', 'Publish sheet', [('Publish', 'Upload04'), ('Types', 'see Resource types'), ('University', 'University'), ('Level', 'Mortarboard02'), ('Year', 'Calendar03'), ('Licence', 'License'), ('Source link', 'Link04'), ('Duplicate / missing field', 'Alert02')]),
 ('S41', 'Published', [('Live moment', 'plix:celebrate'), ('Share', 'Share08'), ('In review', 'Clock01'), ('How points work', 'InformationCircle'), ('Queued (upload failed)', 'CloudUpload')]),
 ('S42', 'Send sheet', [('Send', 'plix:send'), ('Handle search', 'Search01'), ('Handle field', 'AtSign'), ('Remove recipient', 'Cancel01'), ('Private copy', 'Lock'), ('Public resource', 'Globe02'), ('Can\'t send', 'Alert02')]),
 ('S43', 'Sent toast', [('Sent', 'Tick02'), ('Unsend', 'Undo')]),
 ('S50', 'Leaderboard (Top contributors)', [('Nav', 'plix:rank'), ('Top 3 moment', 'plix:celebrate'), ('How points work', 'InformationCircle'), ('Row chevron', 'ArrowRight01')]),
 ('S51', 'How points work', [('Rule met', 'Tick02'), ('Anti-gaming rules', 'ShieldCheck'), ('Info', 'InformationCircle')]),
 ('S60', 'Me', [('Nav', 'plix:tag'), ('Edit Tag', 'PencilEdit02'), ('Rank stat', 'plix:rank'), ('Helped N students', 'UserMultiple'), ('My publications', 'Files02'), ('Status: in review', 'Clock01'), ('Status: live', 'Globe02'), ('Status: hidden', 'ViewOff'), ('Status: removed', 'Alert02'), ('Status: waiting to upload', 'CloudUpload'), ('Interests', 'BookOpen01'), ('Settings', 'Settings01'), ('Admin: Review', 'CheckList'), ('Guest sign-in card', 'OFFICIAL Google "G" mark')]),
 ('S61', 'Public profile', [('Their Tag', 'plix:tag'), ('University', 'University'), ('Rank', 'plix:rank'), ('Helped N students', 'UserMultiple'), ('Downloads of their work', 'Download04'), ('Share profile (P1)', 'Share08')]),
 ('S62', 'Settings', [('App icon', 'DashboardSquare02'), ('Current icon', 'Tick02'), ('Earned icon, not yet earned', 'plix:celebrate (never a lock)'), ('Who can send me files', 'Inbox'), ('Blocked handles', 'UserBlock01'), ('Wi-Fi-only backup', 'Wifi01'), ('Text mode default', 'TextFont'), ('Storage', 'HardDrive'), ('Privacy', 'Shield01'), ('Terms', 'File02'), ('Sign out', 'Logout01'), ('Delete account', 'UserRemove01')]),
 ('S63', 'Delete account', [('Delete', 'Delete02'), ('Warning', 'Alert02')]),
 ('A01', 'Review queue', [('Queue', 'CheckList'), ('Approve', 'Tick02'), ('Reject', 'Cancel01'), ('Edit metadata', 'PencilEdit02'), ('Licence', 'License'), ('Source link', 'Link04')]),
 ('A02', 'Reports + takedowns', [('Report', 'Flag02'), ('Hide', 'ViewOff'), ('Remove', 'Delete02'), ('Dismiss', 'Cancel01'), ('48 h timer', 'Timer01')]),
 ('A03', 'Points audit', [('Audit', 'Audit01'), ('Opener mix', 'UserMultiple'), ('Reverse point', 'Undo'), ('Suspend', 'UserBlock01')]),
 ('A04', 'Catalogue', [('Universities', 'University'), ('Subjects', 'BookOpen01'), ('Add', 'Add01'), ('Merge', 'Merge')]),
 ('W01', 'Share preview (web)', [('Open in Plix / Get it on Google Play', 'OFFICIAL Google Play badge'), ('Pages / size', 'File01')]),
 ('W02', 'Takedown form (web)', [('Header', 'Flag02')]),
 ('W03', 'Account deletion (web)', [('Delete', 'UserRemove01')]),
]
SAMPLES = ['Search01', 'Library', 'DiscoverCircle', 'Ranking', 'User', 'Settings01', 'Download04', 'Bookmark02', 'Share08',
           'Delete02', 'FilterHorizontal', 'Folder01', 'FileImport', 'Upload04', 'Globe02', 'Lock', 'Flag02', 'Tick02',
           'Cancel01', 'ArrowLeft02', 'MoreVertical', 'Scan', 'Send', 'Tag01', 'PartyPopper', 'University', 'Clock01', 'WifiOff01']
PAIRS = [('scan', 'Scan'), ('stack', 'FileAdd'), ('tag', 'Tag01'), ('rank', 'Ranking'), ('send', 'Send'), ('celebrate', 'PartyPopper')]

def used_names():
    names = set(SAMPLES) | {b for _, b in PAIRS} | {'Library', 'DiscoverCircle'}
    for _, _, rows in SCREENS:
        for _, n in rows:
            for part in re.split(r'\s*/\s*', n):
                if re.fullmatch(r'[A-Z][A-Za-z0-9]+', part):
                    names.add(part)
    return sorted(names)

def main():
    if '--refresh' in sys.argv:
        full = json.load(open(sys.argv[sys.argv.index('--refresh') + 1]))
        missing = [n for n in used_names() if 'strokeRounded' + n not in full]
        assert not missing, f'NOT IN hugeicons 4.4.0: {missing}'
        json.dump({'strokeRounded' + n: full['strokeRounded' + n] for n in used_names()}, open(SUBSET, 'w'), indent=0)
        print('subset written:', len(used_names()), 'icons, all verified present')
    H = json.load(open(SUBSET))
    missing = [n for n in used_names() if 'strokeRounded' + n not in H]
    assert not missing, f'missing from subset: {missing}'

    data = {'sw': SW, 'custom': {}, 'nav': {}, 'huge': {}, 'screens': SCREENS, 'pairs': PAIRS, 'samples': SAMPLES}
    builders = dict({k: v[1] for k, v in CUSTOM.items()}, library=lambda: icon_library(H), explore=lambda: icon_explore(H))
    for key, (label, fn, note) in CUSTOM.items():
        outline, _ = fn()
        s = svg_outline(outline, label, note + ' ')
        open(os.path.join(ROOT, 'custom', f'{key}.svg'), 'w').write(s)
        data['custom'][key] = {'label': label, 'note': note, 'svg': s}
    for fname, (label, key) in NAV.items():
        outline, ops = builders[key]()
        credit = CREDIT_HUGE.format(name={'library': 'Library', 'explore': 'DiscoverCircle'}[key]) if key in ('library', 'explore') else ''
        so = svg_outline(outline, f'nav {label}', credit)
        d, rule = filled(ops)
        sf = svg_filled(d, rule, f'nav {label}', credit)
        open(os.path.join(ROOT, 'nav', f'{fname}.svg'), 'w').write(so)
        open(os.path.join(ROOT, 'nav', f'{fname}-filled.svg'), 'w').write(sf)
        data['nav'][fname] = {'label': label, 'svg': so, 'filled': sf}
    for n in used_names():
        s = svg_huge(H['strokeRounded' + n], n)
        open(os.path.join(ROOT, 'hugeicons', f'{n}.svg'), 'w').write(s)
        data['huge'][n] = s
    open(os.path.join(ROOT, 'icons-data.js'), 'w').write('window.PLIX_ICONS = ' + json.dumps(data) + ';\n')
    print('custom', len(CUSTOM), 'nav', len(NAV) * 2, 'hugeicons', len(used_names()))

if __name__ == '__main__':
    main()

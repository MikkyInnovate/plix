"""Plix alternate app icons (FR-PRF-06, S62): three finishes of one six-character cast.

Each character is the logo-B Tag sticker (100-unit rounded square, r 26, 45-degree peel with the
4.5-unit gap, from Logo/concepts/src/marks.py) given eyes and a mood. The peel moves corner when it
becomes part of the face (Peek's fringe, Dog-ear's ear). Blep's mouth is the logo's own p, turned
90 degrees: the :p emoticon.

  v1-flat  Sticker book: Orchid 100 ground, Tag-colour sticker, white cut edge, flat Orchid 300 shadow
  v2-gloss Soft gloss: Orchid ground gradient, shaded body, highlight, soft contact shadow (icons only)
  v3-tag   Bold Tag: one Tag colour full bleed, ink (or white) sticker, face knocked out to the ground

Writes, per icon: <id>-foreground.svg, <id>-background.svg (108 dp adaptive layers) and
<id>-composite.svg (both, for previews). PNGs are made by render.mjs + sheets.py.
Run: python3 05b_Illustration/app-icons/src/build.py
"""
import math, os, re, sys, json

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..'))
PLIX = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, os.path.join(PLIX, '03_Brand_Identity/Logo/concepts/src'))
from geo import Shape, Sub, Xf, xform, d_of, F  # noqa: E402
import marks  # noqa: E402

TOK = json.load(open(os.path.join(PLIX, '03_Brand_Identity/brand/foundations/colour.tokens.json')))['primitive']
O = {int(k): v for k, v in TOK['orchid'].items()}
N = {int(k): v for k, v in TOK['neutral'].items()}
T = TOK['tag']
INK, WHITE = N[900], N[0]
ALLOWED = {v.upper() for g in ('orchid', 'neutral', 'tag') for v in TOK[g].values()}


def n(v):
    s = f'{v:.2f}'.rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s


# ---------------------------------------------------------------- sticker geometry
def sticker_shape(corner='br', c=30, r=26, g=4.5):
    """Logo-B sticker without the p, untilted, 0..100. corner = where the peel is."""
    sh = marks.sticker(Sz=100, r=r, c=c, g=g, tilt=0, with_p=False)
    rot = {'br': 0, 'bl': 90, 'tl': 180, 'tr': -90}[corner]
    if rot:
        xf = Xf(1, rot, 50, 50, 50, 50)
        out = Shape()
        out.items = [(xform(s, xf), role, l) for s, role, l in sh.items]
        sh = out
    face = ''.join(d_of(s) for s, _, l in sh.items if l == 'fg')
    flap = ''.join(d_of(s) for s, _, l in sh.items if l == 'flap')
    return face, flap


def p_mouth(cx, cy, width):
    """The logo's own lowercase p (marks.p_round) turned 90 degrees clockwise: the stem becomes
    the mouth line and the bowl hangs off its right end as a tongue. Returns (outer d, counter d)."""
    pp = marks.p_round()
    x0, y0, x1, y1 = pp.bbox()                     # glyph 0..62 x 0..88
    k = width / (y1 - y0)                          # after the turn, glyph height = mouth width
    # turn +90 about the glyph centre, then place the centre at cx, cy
    xf = Xf(k, 90, cx, cy, (x0 + x1) / 2, (y0 + y1) / 2)
    outer = ''.join(d_of(xform(s, xf)) for s, role, _ in pp.items if role == 'fill')
    hole = ''.join(d_of(xform(s, xf)) for s, role, _ in pp.items if role == 'hole')
    return outer, hole


# ---------------------------------------------------------------- face parts (sticker units)
def oval(cx, cy, rx, ry, f, a=0):
    t = f' transform="rotate({n(a)} {n(cx)} {n(cy)})"' if a else ''
    return f'<ellipse cx="{n(cx)}" cy="{n(cy)}" rx="{n(rx)}" ry="{n(ry)}" fill="{f}"{t}/>'


def dot(cx, cy, r, f):
    return f'<circle cx="{n(cx)}" cy="{n(cy)}" r="{n(r)}" fill="{f}"/>'


def stroke(d, w, c):
    return (f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{n(w)}" '
            f'stroke-linecap="round" stroke-linejoin="round"/>')


def lid_eye(cx, cy, rx, ry, f):
    """Half-lidded eye: an oval with its top cut flat (a D on its back)."""
    top = cy - ry * 0.15
    dx = rx * math.sqrt(1 - (0.15) ** 2)
    return (f'<path d="M{n(cx - dx)} {n(top)}L{n(cx + dx)} {n(top)}'
            f'A{n(rx)} {n(ry)} 0 0 1 {n(cx - dx)} {n(top)}Z" fill="{f}"/>')


# Each character: (id, name, peel corner, peel leg, tilt, face(p) -> svg in sticker units)
# p = palette dict: feat (eyes/mouth), shine (catchlight), tongue, blush, catch (bool)
SW = 7.2   # stroke features (sticker units); about 2 px at a 48 px icon


def face_peek(p):
    # fringe-fold over the right eye; one shy eye looks out, tiny o mouth
    s = oval(24, 62, 6, 3.8, p['blush']) if p.get('blush') else ''
    s += oval(31, 46, 8.6, 11.6, p['feat'])
    s += oval(71, 28, 7.6, 10, p['feat'])          # hidden under the fringe-fold drawn above it
    if p['catch']:
        s += dot(34, 41, 2.9, p['shine'])
    s += oval(38, 70, 4.4, 5.2, p['feat'])
    return s


def face_blep(p):
    # > <  squeezed eyes and the :p tongue
    s = stroke('M24 35L35 41.5L24 48', SW, p['feat'])
    s += stroke('M62 35L51 41.5L62 48', SW, p['feat'])
    outer, hole = p_mouth(43, 66, 34)
    s += f'<path d="{outer}{hole}" fill="{p["feat"]}" fill-rule="evenodd"/>'
    s += f'<path d="{hole}" fill="{p["tongue"]}"/>'
    return s


def face_wink(p):
    s = oval(31, 44, 7.4, 10.2, p['feat'])
    if p['catch']:
        s += dot(33.5, 39.5, 2.5, p['shine'])
    s += stroke('M52 45Q59.5 37.5 67 45', SW, p['feat'])                  # winking lid
    s += stroke('M33 64Q46 72 59 61', SW, p['feat'])                      # lopsided grin
    return s


def face_dogear(p):
    # blissful closed eyes and an open smile; the ear is the top-left fold
    s = stroke('M33 48Q40 55.5 47 48', SW, p['feat'])
    s += stroke('M60 48Q67 55.5 74 48', SW, p['feat'])
    s += f'<path d="M43 63L69 63Q68 78 56 78Q44 78 43 63Z" fill="{p["feat"]}" stroke="{p["feat"]}" stroke-width="2" stroke-linejoin="round"/>'
    s += f'<path d="M50 74.5Q56 69.5 62 74.5Q59 77 56 77Q53 77 50 74.5Z" fill="{p["tongue"]}"/>'
    return s


def face_chill(p):
    s = lid_eye(31, 45, 8.2, 9.5, p['feat'])
    s += lid_eye(59, 45, 8.2, 9.5, p['feat'])
    s += stroke('M38 66L52 66', SW, p['feat'])
    return s


def face_aww(p):
    s = ''
    if p.get('blush'):
        s += oval(22, 60, 6.5, 4, p['blush']) + oval(67, 60, 6.5, 4, p['blush'])
    s += oval(32, 44, 9.6, 12.4, p['feat']) + oval(57, 44, 9.6, 12.4, p['feat'])
    s += dot(35.5, 38.5, 3.6, p['shine']) + dot(60.5, 38.5, 3.6, p['shine'])
    s += dot(29.5, 49.5, 1.7, p['shine']) + dot(54.5, 49.5, 1.7, p['shine'])
    s += stroke('M39 64Q44.5 69 50 64', SW * 0.85, p['feat'])
    return s


CAST = [
    # id, name, corner, peel leg c, tilt, face, earn moment, why
    ('peek', 'Peek', 'tr', 44, -8, face_peek,
     'First resource published (published total reaches 1)',
     'Shy first post: the peel folds down over one eye like a fringe.'),
    ('blep', 'Blep', 'br', 30, 6, face_blep,
     'Helped 5 students (distinct openers reach 5)',
     'The cheeky one. Its tongue is the logo’s p turned on its side: :p.'),
    ('wink', 'Wink', 'br', 30, -10, face_wink,
     'Sent 10 files to handles (files sent reaches 10)',
     'Psst, passed it on. The wink is the send.'),
    ('dogear', 'Dog-ear', 'tl', 30, 8, face_dogear,
     '10 resources published (published total reaches 10)',
     'Well-thumbed notes get dog-eared: the folded corner is its ear.'),
    ('chill', 'Chill', 'br', 38, -4, face_chill,
     '100 pages scanned (pages total reaches 100)',
     'Done a lot, unbothered about it. The bigger peel slumps.'),
    ('aww', 'Aww', 'br', 30, -8, face_aww,
     'Helped 100 students (distinct openers reach 100)',
     'The big one. Pure gratitude, straight from the PRD’s own example.'),
]

# ---------------------------------------------------------------- versions
V1_BODY = {'peek': T['aqua'], 'blep': T['butter'], 'wink': T['coral'], 'dogear': T['sky'],
           'chill': T['sand'], 'aww': T['apricot']}
V1_TONGUE = {'blep': T['coral'], 'dogear': T['coral']}
V1_BLUSH = {'aww': T['coral'], 'peek': T['coral']}

# v2: ground gradient (top-left, bottom-right), body gradient (top, bottom), feature colour
V2 = {
    'peek':   ((O[400], O[600]), (N[0], O[100]), INK),
    'blep':   ((O[400], O[600]), (T['butter'], T['apricot']), INK),
    'wink':   ((O[200], O[400]), (T['coral'], O[400]), INK),
    'dogear': ((O[500], O[700]), (T['aqua'], T['teal']), INK),
    'chill':  ((O[300], O[500]), (N[700], N[950]), N[0]),
    'aww':    ((O[600], O[800]), (O[100], O[300]), INK),
}

V3_GROUND = {'peek': T['aqua'], 'blep': T['coral'], 'wink': T['butter'], 'dogear': T['sand'],
             'chill': T['teal'], 'aww': T['apricot']}


def place(k, tilt):
    return f'translate(54 54) rotate({n(tilt)}) scale({n(k)}) translate(-50 -50)'


R_HALF = 59.9   # centre-to-farthest-point of the 100-unit rounded square (r 26)


def svg(body, defs=''):
    d = f'<defs>{defs}</defs>' if defs else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" width="108" height="108">'
            f'{d}{body}</svg>')


def build_v1(ch):
    cid, name, corner, c, tilt, face = ch[:6]
    body = V1_BODY[cid]
    face_d, flap_d = sticker_shape(corner, c)
    k = 30 / R_HALF
    b = 3.0 / k                                     # 3 dp white cut edge
    off = (2.2 / k, 3.0 / k)                        # flat shadow (micro tier ratio)
    # rotate the dp offset into sticker space so the light stays top-left whatever the tilt
    a = math.radians(-tilt)
    ox, oy = off[0] * math.cos(a) - off[1] * math.sin(a), off[0] * math.sin(a) + off[1] * math.cos(a)
    sil = f'<path d="{face_d}{flap_d}"/>'
    def cut(f):
        return f'<g fill="{f}" stroke="{f}" stroke-width="{n(2 * b)}" stroke-linejoin="round">{sil}</g>'
    pal = {'feat': INK, 'shine': WHITE, 'catch': True, 'tongue': V1_TONGUE.get(cid, T['coral']),
           'blush': V1_BLUSH.get(cid)}
    fg = (f'<g transform="{place(k, tilt)}">'
          f'<g transform="translate({n(ox)} {n(oy)})">{cut(O[300])}</g>{cut(WHITE)}'
          f'<path fill="{body}" d="{face_d}"/>{face(pal)}<path fill="{O[300]}" d="{flap_d}"/></g>')
    bg = f'<rect width="108" height="108" fill="{O[100]}"/>'
    return svg(fg), svg(bg), svg(bg + fg)


def build_v2(ch):
    cid, name, corner, c, tilt, face = ch[:6]
    (g0, g1), (b0, b1), feat = V2[cid]
    face_d, flap_d = sticker_shape(corner, c)
    k = 30.5 / R_HALF
    gid = cid
    bg_defs = (f'<linearGradient id="g{gid}" x1="0" y1="0" x2="1" y2="1">'
               f'<stop offset="0" stop-color="{g0}"/><stop offset="1" stop-color="{g1}"/></linearGradient>')
    bg = f'<rect width="108" height="108" fill="url(#g{gid})"/>'
    # body shading along the sticker's own vertical (user space = sticker units, pre-tilt)
    fg_defs = (
        f'<linearGradient id="b{gid}" gradientUnits="userSpaceOnUse" x1="30" y1="0" x2="62" y2="100">'
        f'<stop offset="0.25" stop-color="{b0}"/><stop offset="1" stop-color="{b1}"/></linearGradient>'
        f'<radialGradient id="h{gid}" gradientUnits="userSpaceOnUse" cx="34" cy="20" r="34">'
        f'<stop offset="0" stop-color="{N[0]}" stop-opacity=".75"/><stop offset="1" stop-color="{N[0]}" stop-opacity="0"/></radialGradient>'
        f'<radialGradient id="s{gid}" cx=".5" cy=".5" r=".5">'
        f'<stop offset="0" stop-color="{O[950]}" stop-opacity=".45"/><stop offset="1" stop-color="{O[950]}" stop-opacity="0"/></radialGradient>'
        f'<linearGradient id="f{gid}" gradientUnits="userSpaceOnUse" x1="100" y1="100" x2="60" y2="60">'
        f'<stop offset="0" stop-color="{N[0]}"/><stop offset="1" stop-color="{O[200]}"/></linearGradient>'
        f'<clipPath id="c{gid}"><path d="{face_d}"/></clipPath>')
    pal = {'feat': feat, 'shine': WHITE if feat == INK else O[300], 'catch': True,
           'tongue': T['coral'], 'blush': T['coral'] if cid in ('aww', 'peek') else None}
    # soft contact shadow under the sticker, then body, rim shade, highlight, face, flap
    shadow = f'<ellipse cx="57" cy="88" rx="30" ry="7" fill="url(#s{gid})"/>'
    rim = (f'<g clip-path="url(#c{gid})"><path d="{face_d}" fill="none" stroke="{b1}" '
           f'stroke-width="9" stroke-opacity=".32" transform="translate(2.5 4)"/></g>')
    hi = f'<g clip-path="url(#c{gid})"><ellipse cx="34" cy="20" rx="40" ry="26" fill="url(#h{gid})"/></g>'
    fg = (f'{shadow}<g transform="{place(k, tilt)}">'
          f'<path fill="url(#b{gid})" d="{face_d}"/>{rim}{hi}{face(pal)}'
          f'<path fill="url(#f{gid})" d="{flap_d}"/></g>')
    return svg(fg, fg_defs), svg(bg, bg_defs), svg(bg + fg, bg_defs + fg_defs)


def build_v3(ch):
    cid, name, corner, c, tilt, face = ch[:6]
    ground = V3_GROUND[cid]
    dark = TOK  # noqa
    on_dark = ground.upper() in (T['teal'].upper(), T['night'].upper(), T['cocoa'].upper())
    body = WHITE if on_dark else INK
    face_d, flap_d = sticker_shape(corner, c)
    k = 32.5 / R_HALF
    # the face is knocked out of the sticker like the logo's p; Blep's p keeps its counter
    pal = {'feat': ground, 'shine': WHITE if not on_dark else body, 'catch': True, 'tongue': body,
           'blush': None}
    flap = N[200] if on_dark else WHITE
    fg = (f'<g transform="{place(k, tilt)}"><path fill="{body}" d="{face_d}"/>{face(pal)}'
          f'<path fill="{flap}" d="{flap_d}"/></g>')
    bg = f'<rect width="108" height="108" fill="{ground}"/>'
    return svg(fg), svg(bg), svg(bg + fg)


VERSIONS = {'v1-flat': build_v1, 'v2-gloss': build_v2, 'v3-tag': build_v3}

# Cut by Mikky on 2026-11-04 after compare.jpg. Their files live in ../_cut/ and are never rebuilt.
# Then on 2026-11-04 Mikky dropped gloss entirely: no gloss icons ship at all.
CUT = {('v2-gloss', 'aww'), ('v3-tag', 'wink'), ('v2-gloss', 'dogear'),
       ('v2-gloss', 'peek'), ('v2-gloss', 'blep'), ('v2-gloss', 'wink'), ('v2-gloss', 'chill')}

# The kept 11, all earned (Ship Six picked by Mikky 2026-11-04; PRD FR-PRF-06 updated). Running totals
# only, never taken back. On each track: Tag first (boldest read), then Flat. Thresholds as proposed.
LADDER = [
    # version, id, metric, threshold, ships
    ('v3-tag', 'peek', 'published', 1, 'v1'),
    ('v1-flat', 'peek', 'published', 3, 'later'),
    ('v3-tag', 'dogear', 'published', 10, 'v1'),
    ('v1-flat', 'dogear', 'published', 25, 'later'),
    ('v3-tag', 'blep', 'helped', 5, 'v1'),
    ('v1-flat', 'blep', 'helped', 25, 'later'),
    ('v3-tag', 'aww', 'helped', 100, 'v1'),
    ('v1-flat', 'aww', 'helped', 250, 'later'),
    ('v1-flat', 'wink', 'sent', 5, 'v1'),
    ('v3-tag', 'chill', 'pages', 100, 'v1'),
    ('v1-flat', 'chill', 'pages', 500, 'later'),
]


def check(path, s):
    kb = len(s.encode()) / 1024
    bad = []
    if '<text' in s: bad.append('TEXT')
    for h in set(re.findall(r'#[0-9A-Fa-f]{6}', s)):
        if h.upper() not in ALLOWED: bad.append('colour ' + h)
    if kb > 30: bad.append('>30KB')
    return kb, bad


def main():
    report = []
    for ver, fn in VERSIONS.items():
        if all((ver, ch[0]) in CUT for ch in CAST):
            continue
        out = os.path.join(ROOT, ver, 'svg')
        os.makedirs(out, exist_ok=True)
        for i, ch in enumerate(CAST, 1):
            if (ver, ch[0]) in CUT:
                continue
            stem = f'{i:02d}-{ch[0]}'
            for kind, s in zip(('foreground', 'background', 'composite'), fn(ch)):
                p = os.path.join(out, f'{stem}-{kind}.svg')
                open(p, 'w').write(s)
                kb, bad = check(p, s)
                report.append((f'{ver}/{stem}-{kind}', kb, bad))
    worst = max(r[1] for r in report)
    for r in report:
        if r[2]: print('FAIL', r)
    print(f'{len(report)} svgs, largest {worst:.1f} KB, failures {sum(1 for r in report if r[2])}')
    json.dump([{'id': c[0], 'name': c[1], 'earn': c[6], 'why': c[7]} for c in CAST],
              open(os.path.join(ROOT, 'src', 'cast.json'), 'w'), indent=1)
    assert len(LADDER) == 18 - len(CUT) and not {(v, i) for v, i, *_ in LADDER} & CUT
    json.dump({'cut': sorted(CUT), 'ladder': [dict(zip(('ver', 'id', 'metric', 'n', 'ships'), r)) for r in LADDER]},
              open(os.path.join(ROOT, 'src', 'kept.json'), 'w'), indent=1)


if __name__ == '__main__':
    main()

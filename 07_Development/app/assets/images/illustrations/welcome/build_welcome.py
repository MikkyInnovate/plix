#!/usr/bin/env python3
"""Plix "Welcome" unboxing art (n031): flat die-cut sticker layers for the top-view box, tape, flaps, front-view box
and the torn study-paper shreds. Run from Plix/:  python3 05b_Illustration/svg/welcome/build_welcome.py

Uses sticker() from routes/src/build.py for every cut edge and shadow. Exceptions to style.md, set by the n031 brief
(Mikky: "I need white", no Orchid but the logo itself): no backing sheet (the white screen is the ground), shadows
are true neutral greys, and inner shading is pushed toward Cocoa instead of Orchid 900 so nothing turns purple.

Each file is a separate layer so Flutter can stack them as plain 2D widgets (flutter_svg). No <text>, no filters.
"""
import math, os, random, sys, json

HERE = os.path.dirname(os.path.abspath(__file__))
PLIX = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, os.path.join(PLIX, '05b_Illustration', 'routes', 'src'))
from build import Doc, R, P, G, S, L, C, poly, at, n, sticker, THEME, mix, text_d, SAND, BUTTER, CORAL, SKY, COCOA, INK, WHITE  # noqa: E402

VERSION = os.path.join(PLIX, '06_Mobile_App', 'Prototypes', 'versions', 'n031-welcome')

GREY = {0: '#FFFFFF', 50: '#F5F5F5', 100: '#EBEBEB', 300: '#C2C2C2', 800: '#2D2D2D'}
LIGHT, DARK = {'sh': GREY[300]}, {'sh': GREY[800]}


def sd(c, t=0.22):
    """Inner shade, neutral-warm: the mass colour pushed toward Cocoa, never toward Orchid."""
    return mix(c, COCOA, t)


INSIDE = mix(SAND, WHITE, 0.2)        # flap inner face
FLOOR = sd(SAND, 0.52)                # the box interior
TAPE = BUTTER
UNDER = mix(BUTTER, WHITE, 0.42)      # the sticky underside of the peeled tape


# ---- geometry shared with the page (dp, 1:1 with the 402 x 874 phone) ---------------------------
BOX_X, BOX_Y, BOX_W, BOX_H = 69, 216, 264, 340     # top view; the hinge line is the near edge, y = 556
CANVAS = {}  # id -> {w, h} written to art.js


def rr(x, y, w, h, rl, rr_, f):
    """Rect with different left and right corner radii."""
    d = (f'M{n(x + rl)} {n(y)}H{n(x + w - rr_)}A{n(rr_)} {n(rr_)} 0 0 1 {n(x + w)} {n(y + rr_)}V{n(y + h - rr_)}'
         f'A{n(rr_)} {n(rr_)} 0 0 1 {n(x + w - rr_)} {n(y + h)}H{n(x + rl)}A{n(rl)} {n(rl)} 0 0 1 {n(x)} {n(y + h - rl)}'
         f'V{n(y + rl)}A{n(rl)} {n(rl)} 0 0 1 {n(x + rl)} {n(y)}Z')
    return P(d, f)


def torn_pts(w, h, seed, teeth=5):
    """Strip outline, centred on 0,0, with torn jagged short ends."""
    rnd = random.Random(seed)
    l, r, t, b = -w / 2, w / 2, -h / 2, h / 2
    pts = [(l + rnd.uniform(1, 7), t)]
    pts.append((r - rnd.uniform(1, 7), t))
    for i in range(1, teeth):
        pts.append((r - (rnd.uniform(5, 11) if i % 2 else rnd.uniform(0, 3)), t + h * i / teeth))
    pts.append((r - rnd.uniform(1, 7), b))
    pts.append((l + rnd.uniform(1, 7), b))
    for i in range(teeth - 1, 0, -1):
        pts.append((l + (rnd.uniform(5, 11) if i % 2 else rnd.uniform(0, 3)), t + h * i / teeth))
    return pts


def scribble(x0, x1, y, seed, w=2.6, c=INK, bumps=None):
    """A handwriting line: a short looping wave, round caps."""
    rnd = random.Random(seed)
    bumps = bumps or max(3, int((x1 - x0) / 11))
    step = (x1 - x0) / bumps
    d, xx = f'M{n(x0)} {n(y)}', x0
    for i in range(bumps):
        amp = rnd.uniform(2.6, 4.6) * (1 if i % 2 else -1)
        xx += step
        d += f'Q{n(xx - step / 2)} {n(y + amp)} {n(xx)} {n(y)}'
    return S(d, w, c)


def numeral(s, size, x, y, c=INK):
    d, adv = text_d(s, size)
    return G(P(d, c), at(x, y)), adv


def strip_art(kind, w, h, pts, seed):
    """One torn strip of real student paper, centred on 0,0. Lecture notes on Sky with ruled lines, handwriting and a
    highlighter pass; past questions on grey paper with a printed number, printed question bars and the marks."""
    l, r, t, b = -w / 2 + 12, w / 2 - 12, -h / 2, h / 2
    if kind in ('notes', 'notes-ring'):
        paper = SKY
        s = poly(pts, paper)
        rule = sd(SKY, 0.32)
        for i in range(2 if h < 42 else 3):
            y = t + 11 + i * (h - 18) / (2 if h < 42 else 3)
            s += L(l, y, r, y, 2.4, rule)
        if kind == 'notes':
            hx0, hx1 = l + w * 0.1, l + w * 0.5
            s += R(hx0 - 2, t + 5, hx1 - hx0 + 4, 11, 3, BUTTER)
            s += scribble(hx0, hx1 + w * 0.16, t + 11, seed, 2.6, INK)
            s += scribble(l + 6, l + w * 0.52, t + 11 + (h - 18) / 2, seed + 1, 2.6, sd(INK, 0.1))
        else:
            cx, cy = r - h * 0.22, 0
            rad = h / 2 - 5
            x1, y1 = cx + rad * math.cos(math.radians(-150)), cy + rad * math.sin(math.radians(-150))
            x2, y2 = cx + rad * math.cos(math.radians(110)), cy + rad * math.sin(math.radians(110))
            s += P(f'M{n(x1)} {n(y1)}A{n(rad)} {n(rad)} 0 1 1 {n(x2)} {n(y2)}', 'none',
                   f' stroke="{sd(SAND, 0.5)}" stroke-width="3.4" stroke-linecap="round"')
            s += scribble(l + 6, cx - rad - 12, t + 11 + (h - 18) / 2, seed + 2, 2.6, INK)
        return s
    # past questions: printed number, printed bars, marks in brackets
    paper = GREY[50]
    s = poly(pts, paper)
    label = random.Random(seed).choice(['3', '4', '7', '2'])
    num, adv = numeral(label, 18, l, t + 18 + (h - 34) * 0.15, INK)
    s += num
    bar_y = t + 12
    s += L(l + adv + 7, bar_y, r - 26, bar_y, 3.6, INK)
    s += L(l + adv + 7, bar_y + 11, r - (74 if kind == 'pq-tick' else 44), bar_y + 11, 3.6, mix(INK, GREY[50], 0.45))
    bx = r - 16
    s += S(f'M{n(bx + 2)} {n(bar_y - 5)}H{n(bx - 2)}V{n(bar_y + 14)}H{n(bx + 2)}', 2.4, INK)
    m, madv = numeral('5', 12, bx + 2, bar_y + 9, INK)
    s += m
    s += S(f'M{n(bx + 3 + madv + 2)} {n(bar_y - 5)}H{n(bx + 3 + madv + 6)}V{n(bar_y + 14)}H{n(bx + 3 + madv + 2)}', 2.4, INK)
    if kind == 'pq-tick':
        s += S(f'M{n(r - 60)} {n(b - 18)}L{n(r - 53)} {n(b - 12)}L{n(r - 40)} {n(b - 26)}', 3.6, CORAL)
    return s


def place_strip(doc, cx, cy, w, h, a, kind, seed, b=7, off=(5, 7)):
    pts = torn_pts(w, h, seed)
    t = at(cx, cy, a)
    return sticker(doc, G(poly(pts, 'inherit'), t), G(strip_art(kind, w, h, pts, seed), t), b=b, off=off, shc=THEME['sh'])


# ---- pieces -------------------------------------------------------------------------------------
def box_bed():
    """Open box from above: rim, dark floor, a bed of torn notes and past questions."""
    doc = Doc(BOX_W + 24, BOX_H + 24, 'Open box seen from above, a bed of torn study notes inside')
    x, y = 8, 8
    W, H = BOX_W, BOX_H
    inner = R(x, y, W, H, 12, SAND) + R(x + W - 14, y + 2, 12, H - 4, 8, sd(SAND, 0.26))
    fx, fy, fw, fh = x + 14, y + 14, W - 28, H - 28
    inner += R(fx, fy, fw, fh, 6, FLOOR)
    pile = ''
    layout = [
        (54, 62, 172, 42, -22, 'pq-tick', 11),
        (150, 88, 182, 44, 14, 'notes', 12),
        (70, 150, 176, 44, 24, 'notes-ring', 13),
        (162, 188, 184, 46, -16, 'pq', 14),
        (66, 236, 170, 44, -30, 'notes', 15),
        (168, 270, 186, 44, 19, 'pq-tick', 16),
        (96, 316, 164, 40, -9, 'notes-ring', 17),
    ]
    for cx, cy, w, h, a, kind, seed in layout:
        pile += place_strip(doc, fx + cx * (fw / 232), fy + cy * (fh / 312), w * 0.84, h * 0.92, a, kind, seed, b=5, off=(3, 4))
    # the floor is a clip so strips never cross the rim
    cid = doc.uid('floor')
    doc.defs.append(f'<clipPath id="{cid}">{R(fx, fy, fw, fh, 6, "#000")}</clipPath>')
    doc.add(sticker(doc, R(x, y, W, H, 12, 'inherit'), inner + G(pile, extra=f' clip-path="url(#{cid})"'), shc=THEME['sh']))
    return doc


def label(doc, x, y, w, h, a, seed=5):
    """The recurring coffee-ringed Sky page, here as a shipping label."""
    pts = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
    c = R(-w / 2, -h / 2, w, h, 5, SKY)
    c += L(-w / 2 + 8, -h / 2 + 13, w / 2 - 22, -h / 2 + 13, 2.6, sd(SKY, 0.36))
    c += L(-w / 2 + 8, -h / 2 + 23, w / 2 - 14, -h / 2 + 23, 2.6, sd(SKY, 0.36))
    c += scribble(-w / 2 + 8, w / 2 - 36, h / 2 - 10, seed, 2.6, INK, bumps=5)
    rad = h * 0.27
    cx, cy = w / 2 - rad - 4, h / 2 - rad - 3
    c += P(f'M{n(cx + rad * math.cos(math.radians(-140)))} {n(cy + rad * math.sin(math.radians(-140)))}'
           f'A{n(rad)} {n(rad)} 0 1 1 {n(cx + rad * math.cos(math.radians(100)))} {n(cy + rad * math.sin(math.radians(100)))}', 'none',
           f' stroke="{sd(SAND, 0.5)}" stroke-width="3.2" stroke-linecap="round"')
    t = at(x, y, a)
    return sticker(doc, G(R(-w / 2, -h / 2, w, h, 5, 'inherit'), t), G(c, t), b=4, off=(3, 4), shc=THEME['sh'])


def flap_out(side):
    w, h = (133 if side == 'left' else 132), BOX_H     # the left flap tucks 1 dp under the right, so the seam never shows the floor through a hairline
    doc = Doc(w, h, f'Closed {side} flap of the box')
    if side == 'left':
        body = rr(0, 0, w, h, 12, 2, SAND)
        body += L(16, 12, 16, h - 12, 2.4, sd(SAND, 0.18))   # the scored fold near the hinge
    else:
        body = rr(0, 0, w, h, 2, 12, SAND)
        body += R(0, 0, 1.4, h, 0, sd(SAND, 0.42))
        body += R(w - 14, 2, 12, h - 4, 8, sd(SAND, 0.26))    # the right-side shade (one per mass)
        body += L(w - 22, 12, w - 22, h - 12, 2.4, sd(SAND, 0.18))
        body += label(doc, w * 0.46, h * 0.72, 86, 58, -8)
    doc.add(body)
    return doc


FLAP_IN_W = 52


def flap_in(side):
    """The inner face, drawn at its opened (foreshortened) width so it never squashes at rest."""
    w, h = FLAP_IN_W + 22, BOX_H + 22
    doc = Doc(w, h, f'Open {side} flap, inner side')
    x = 8
    y = 8
    sil = R(x, y, FLAP_IN_W, BOX_H, 5, 'inherit')
    body = R(x, y, FLAP_IN_W, BOX_H, 5, INSIDE)
    if side == 'right':
        body += R(x + FLAP_IN_W - 11, y + 2, 9, BOX_H - 4, 5, sd(INSIDE, 0.2))
    doc.add(sticker(doc, sil, body, shc=THEME['sh']))
    return doc


def tape():
    w, h = 46, BOX_H
    doc = Doc(w, h, 'Packing tape stuck along the box')
    doc.add(R(0, 0, w, h, 3, TAPE) + R(w - 9, 1, 8, h - 2, 3, sd(TAPE, 0.16)))
    return doc


def tape_flap():
    """The peeled tape (underside) and the pull tab. Tab centre is the drag anchor: local (50, 136)."""
    w, h = 104, 186
    doc = Doc(w, h, 'Pull tab and peeled tape')
    sw = 46
    sx, tx, ty, tw, th = (w - sw) / 2 - 2, (w - 70) / 2 - 2, 110, 70, 52
    sil = R(sx, 0, sw, 114, 3, 'inherit') + R(tx, ty, tw, th, 14, 'inherit')
    body = R(sx, 0, sw, 114, 3, UNDER) + R(tx, ty, tw, th, 14, CORAL)
    cx, cy = tx + tw / 2, ty + th / 2
    body += S(f'M{n(cx - 11)} {n(cy - 5)}L{n(cx)} {n(cy + 7)}L{n(cx + 11)} {n(cy - 5)}', 4, WHITE)
    body += R(tx + tw - 13, ty + 4, 9, th - 8, 4, sd(CORAL, 0.22))
    doc.add(sticker(doc, sil, body, shc=THEME['sh']))
    return doc


def box_front():
    """Front view: the wall, flaps splayed either side, shreds poking over the rim. Rim at local y = 70."""
    W, H = 402, 286
    doc = Doc(W, H, 'Box from the front, torn notes poking out')
    rim, x0, wall_w, wall_h = 70, 69, 264, 186
    flap_l = [(x0, rim + 4), (x0 + 30, rim + 4), (x0 - 18, 16), (x0 - 56, 28)]
    flap_r = [(x0 + wall_w, rim + 4), (x0 + wall_w - 30, rim + 4), (x0 + wall_w + 18, 16), (x0 + wall_w + 56, 28)]
    doc.add(sticker(doc, poly(flap_l, 'inherit'), poly(flap_l, INSIDE), shc=THEME['sh']))
    doc.add(sticker(doc, poly(flap_r, 'inherit'), poly(flap_r, sd(INSIDE, 0.12)), shc=THEME['sh']))
    # strips poking above the rim, either side of the rising logo; the wall hides their lower halves
    for cx, cy, w, h, a, kind, seed in [
        (112, rim + 4, 118, 36, -32, 'pq-tick', 21), (290, rim + 2, 122, 36, 34, 'notes', 22),
        (150, rim + 14, 104, 34, -14, 'notes-ring', 23), (254, rim + 12, 112, 34, 12, 'pq', 24),
    ]:
        doc.add(place_strip(doc, cx, cy, w, h, a, kind, seed, b=5, off=(3, 4)))
    wall = R(x0, rim, wall_w, wall_h, 10, SAND)
    wall += R(x0 + wall_w - 14, rim + 4, 12, wall_h - 8, 8, sd(SAND, 0.26))   # right-side shade
    wall += R(x0, rim, wall_w, 12, 4, sd(SAND, 0.14))                          # the rim band
    doc.add(sticker(doc, R(x0, rim, wall_w, wall_h, 10, 'inherit'), wall, shc=THEME['sh']))
    doc.add(label(doc, x0 + wall_w * 0.32, rim + wall_h * 0.54, 88, 60, -7, seed=9))
    return doc


SHREDS = [
    ('shred-a', 150, 40, -18, 'notes', 31),
    ('shred-b', 160, 42, 12, 'pq-tick', 32),
    ('shred-c', 138, 38, -9, 'notes-ring', 33),
    ('shred-d', 166, 42, 24, 'pq', 34),
    ('shred-e', 146, 40, -26, 'notes', 35),
    ('shred-f', 154, 40, 8, 'pq-tick', 36),
]


def shred(sid, w, h, a, kind, seed):
    """One resting strip, tilt baked in so its flat shadow always falls bottom-right."""
    ra = math.radians(abs(a))
    cw = abs(w * math.cos(ra)) + abs(h * math.sin(ra))
    ch = abs(w * math.sin(ra)) + abs(h * math.cos(ra))
    W, H = int(cw + 34), int(ch + 34)
    doc = Doc(W, H, 'Torn strip of study paper')
    doc.add(place_strip(doc, cw / 2 + 14, ch / 2 + 14, w, h, a, kind, seed))
    return doc, (cw / 2 + 14, ch / 2 + 14)


def write(doc, id_, dark):
    name = id_ + ('-dark' if dark else '') + '.svg'
    svg = doc.svg()
    with open(os.path.join(HERE, name), 'w') as f:
        f.write(svg)
    if not dark:
        CANVAS[id_] = {'w': doc.w, 'h': doc.h}
    return name, len(svg)


if __name__ == '__main__':
    centres = {}
    for dark in (False, True):
        THEME.update(DARK if dark else LIGHT)
        pieces = [('box-bed', box_bed), ('flap-left-out', lambda: flap_out('left')), ('flap-right-out', lambda: flap_out('right')),
                  ('flap-left-in', lambda: flap_in('left')), ('flap-right-in', lambda: flap_in('right')),
                  ('tape', tape), ('tape-flap', tape_flap), ('box-front', box_front)]
        for id_, fn in pieces:
            name, size = write(fn(), id_, dark)
            print(f'{name:28s} {size // 1024:3d} KB')
        for sid, w, h, a, kind, seed in SHREDS:
            doc, centre = shred(sid, w, h, a, kind, seed)
            name, size = write(doc, sid, dark)
            centres[sid] = centre
            print(f'{name:28s} {size // 1024:3d} KB')
    art = {k: dict(v, cx=round(centres[k][0], 1), cy=round(centres[k][1], 1)) if k in centres else v for k, v in CANVAS.items()}
    with open(os.path.join(VERSION, 'art.js'), 'w') as f:
        f.write('// Generated by 05b_Illustration/svg/welcome/build_welcome.py: art sizes (dp) and strip centres. Do not edit.\n')
        f.write('window.WELCOME_ART = ' + json.dumps(art) + ';\n')
    # the checks style.md asks for
    bad = 0
    for fn in os.listdir(HERE):
        if fn.endswith('.svg'):
            s = open(os.path.join(HERE, fn)).read()
            if '<text' in s or 'linearGradient' in s or 'filter' in s or 'opacity' in s:
                print('BANNED feature in', fn); bad += 1
            if os.path.getsize(os.path.join(HERE, fn)) > 30 * 1024:
                print('OVER 30 KB', fn); bad += 1
    print('checks:', 'clean' if not bad else f'{bad} problems')

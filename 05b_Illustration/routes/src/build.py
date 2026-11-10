"""Plix illustration routes: generator for the 9 route sketches.

Run from Plix/:  python3 -I 05b_Illustration/routes/src/build.py
Writes 05b_Illustration/routes/svg/r{1,2,3}-{b1,e1,a4}.svg

Rules baked in: flat fills, no gradients/glows/sparkles, at most one hard shadow
shape per mass, shadows are the mass colour mixed toward Orchid 900 (plum),
light from the top-left (so shadows fall bottom-right). The only text is the
Tag handle "@tolu", outlined from Plix Sans ExtraBold.
"""
import math, os
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen

HERE = os.path.dirname(os.path.abspath(__file__))
PLIX = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
OUT = os.path.join(HERE, '..', 'svg')
FONT = TTFont(os.path.join(PLIX, '03_Brand_Identity/brand/foundations/type/fonts/PlixSans-ExtraBold.ttf'))

# ---- locked palette -------------------------------------------------------
O = {50: '#FEF1FC', 100: '#FFE0FA', 200: '#FDC3F6', 300: '#F2A0E9', 400: '#D879CF',
     500: '#B04FA8', 600: '#93398C', 700: '#792A73', 800: '#5E1F5A', 900: '#451441'}
N = {0: '#FFFFFF', 25: '#FDF9FC', 50: '#F8F4F7', 100: '#ECE8EB', 200: '#DED6DD', 300: '#C2BBC1',
     400: '#9D969C', 500: '#797278', 600: '#5F585E', 700: '#464045', 800: '#2F292E', 900: '#1A151A'}
BUTTER, APRICOT, CORAL, AQUA, SKY = '#F7DD5E', '#F6A564', '#F2786E', '#7FE0CF', '#A6DAF8'
IRIS, SAND, TEAL, NIGHT, COCOA = '#9C88EE', '#D4BC94', '#155E66', '#2F3A66', '#6B3E26'
INK, WHITE = N[900], '#FFFFFF'

# real skin tones, deep to light (illustration-only values, not UI tokens)
SKIN = {'deep': '#4E3022', 'brown': '#7A4A2E', 'medium': '#A8714A', 'tan': '#CF9A70', 'light': '#EFCBB0'}


def mix(a, b, t):
    a = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    b = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return '#%02X%02X%02X' % tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def sh(c, t=0.22):
    """The one hard shadow tone for a mass: its colour pushed toward plum."""
    return mix(c, O[900], t)


# ---- primitives ------------------------------------------------------------
def n(v):
    s = f'{v:.1f}'
    return s[:-2] if s.endswith('.0') else s


def R(x, y, w, h, r, f, extra=''):
    return f'<rect x="{n(x)}" y="{n(y)}" width="{n(w)}" height="{n(h)}" rx="{n(r)}" fill="{f}"{extra}/>'


def C(cx, cy, r, f, extra=''):
    return f'<circle cx="{n(cx)}" cy="{n(cy)}" r="{n(r)}" fill="{f}"{extra}/>'


def E(cx, cy, rx, ry, f, a=0):
    t = f' transform="rotate({n(a)} {n(cx)} {n(cy)})"' if a else ''
    return f'<ellipse cx="{n(cx)}" cy="{n(cy)}" rx="{n(rx)}" ry="{n(ry)}" fill="{f}"{t}/>'


def P(d, f, extra=''):
    return f'<path d="{d}" fill="{f}"{extra}/>'


def L(x1, y1, x2, y2, w, c):
    """Capsule: a round-capped stroke."""
    return (f'<path d="M{n(x1)} {n(y1)}L{n(x2)} {n(y2)}" stroke="{c}" stroke-width="{n(w)}" '
            f'stroke-linecap="round" fill="none"/>')


def S(d, w, c):
    """Round stroke along a path (used for marks such as closed eyes, smiles, ruled lines)."""
    return f'<path d="{d}" stroke="{c}" stroke-width="{n(w)}" stroke-linecap="round" stroke-linejoin="round" fill="none"/>'


def G(inner, t='', extra=''):
    tt = f' transform="{t}"' if t else ''
    return f'<g{tt}{extra}>{inner}</g>'


def at(x, y, a=0, s=1):
    t = f'translate({n(x)} {n(y)})'
    if a:
        t += f' rotate({n(a)})'
    if s != 1:
        t += f' scale({s})'
    return t


def poly(pts, f):
    return P('M' + 'L'.join(f'{n(x)} {n(y)}' for x, y in pts) + 'Z', f)


def text_d(s, size):
    gs, cmap = FONT.getGlyphSet(), FONT.getBestCmap()
    pen = SVGPathPen(gs, ntos=lambda v: n(v))
    k, adv = size / 1000, 0
    for ch in s:
        g = gs[cmap[ord(ch)]]
        g.draw(TransformPen(pen, (k, 0, 0, -k, adv * k, 0)))
        adv += g.width
    return pen.getCommands(), adv * k


class Doc:
    def __init__(self, w, h, title):
        self.w, self.h, self.title, self.parts, self.defs, self.k = w, h, title, [], [], 0
        self.frame = None

    def uid(self, p):
        self.k += 1
        return f'{p}{self.k}'

    def add(self, *s):
        self.parts.extend(s)

    def svg(self):
        body = ''.join(self.parts)
        if self.frame:
            self.defs.append(f'<clipPath id="frame">{R(0, 0, self.w, self.h, self.frame, "#000")}</clipPath>')
            body = f'<g clip-path="url(#frame)">{body}</g>'
        d = f'<defs>{"".join(self.defs)}</defs>' if self.defs else ''
        return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {self.w} {self.h}" width="{self.w}" '
                f'height="{self.h}" role="img" aria-label="{self.title}"><title>{self.title}</title>{d}'
                + body + '</svg>\n')


# ---- shared objects ----------------------------------------------------------
def sunflower(cx, cy, r):
    """The 🌻 emoji, drawn: 12 petals, a seed disc and one hard shadow on the disc."""
    out = []
    for i in range(12):
        a = i * 30
        out.append(E(cx, cy - r * 0.62, r * 0.25, r * 0.42, APRICOT, a).replace(
            f'rotate({n(a)} {n(cx)} {n(cy - r * 0.62)})', f'rotate({n(a)} {n(cx)} {n(cy)})') if a else
                   E(cx, cy - r * 0.62, r * 0.25, r * 0.42, APRICOT))
    out.append(C(cx, cy, r * 0.5, COCOA))
    out.append(P(f'M{n(cx + r * 0.5)} {n(cy)}A{n(r * 0.5)} {n(r * 0.5)} 0 0 1 {n(cx)} {n(cy + r * 0.5)}'
                 f'A{n(r * 0.36)} {n(r * 0.36)} 0 0 0 {n(cx + r * 0.5)} {n(cy)}Z', sh(COCOA, 0.35)))
    return ''.join(out)


def sunflower_flat(cx, cy, r):
    """The 🌻, route 1: two rings of two-tone yellow petals and a seeded brown disc. Flat fills only."""
    gold = mix(BUTTER, APRICOT, 0.62)
    deep = mix(APRICOT, COCOA, 0.25)
    s = ''
    def petal(a, r0, r1, w, c1, c2):
        pth = f'M0 {n(r0)}Q{n(w)} {n((r0 + r1) / 2)} 0 {n(r1)}Q{n(-w)} {n((r0 + r1) / 2)} 0 {n(r0)}Z'
        half = f'M0 {n(r0)}Q{n(w)} {n((r0 + r1) / 2)} 0 {n(r1)}Z'
        return f'<g transform="translate({n(cx)} {n(cy)}) rotate({n(a)})"><path d="{pth}" fill="{c1}"/><path d="{half}" fill="{c2}"/></g>'
    for i in range(13):
        s += petal(i * 360 / 13 + 14, r * 0.3, r * 1.0, r * 0.2, gold, deep)
    for i in range(13):
        s += petal(i * 360 / 13, r * 0.3, r * 0.92, r * 0.21, BUTTER, gold)
    s += C(cx, cy, r * 0.44, COCOA)
    s += P(f'M{n(cx + r * 0.44)} {n(cy)}A{n(r * 0.44)} {n(r * 0.44)} 0 0 1 {n(cx - r * 0.2)} {n(cy + r * 0.39)}'
           f'A{n(r * 0.36)} {n(r * 0.36)} 0 0 0 {n(cx + r * 0.44)} {n(cy)}Z', mix(COCOA, O[900], 0.45))
    g = math.pi * (3 - math.sqrt(5))
    for i in range(1, 30):
        rr = r * 0.4 * math.sqrt(i / 30)
        s += C(cx + rr * math.cos(i * g), cy + rr * math.sin(i * g), r * 0.034 + r * 0.012 * (i / 30), mix(SAND, COCOA, 0.35))
    return s


def books_flat(r):
    """The 📚 emoji, flat: three chunky books stacked, centred on 0,0, fitting a circle of radius r."""
    s = ''
    for i, (w, c, a) in enumerate(((1.5, CORAL, -4), (1.3, TEAL, 3), (1.56, IRIS, -2))):
        bw, bh = r * w, r * 0.36
        y = r * 0.36 * (1 - i) - bh / 2
        bk = R(-bw / 2, -bh / 2, bw, bh, r * 0.07, c)
        bk += R(bw / 2 - r * 0.2, -bh / 2 + r * 0.06, r * 0.14, bh - r * 0.12, 1, N[50])  # page edge
        bk += R(-bw / 2 + r * 0.16, -bh / 2, r * 0.1, bh, 0, sh(c, 0.3))                  # spine band
        s += G(bk, f'translate(0 {n(y + bh / 2)}) rotate({a})')
    return s


def tag_body(h=64, flat=False, pad_r=None):
    """The person's Tag: Butter pill, 🌻, @tolu. Centred on 0,0. Returns (w, h, r, svg).
    flat=True is the route-1 Tag: the sunflower sits in a white socket so its yellow petals read."""
    tsz = h * 0.44
    d, tw = text_d('@tolu', tsz)
    padl = h * (1.02 if flat else 0.96)
    w = padl + tw + (pad_r if pad_r is not None else h * 0.36)
    r = h * 0.32
    x0 = -w / 2
    s = R(x0, -h / 2, w, h, r, BUTTER)
    if flat:
        s += C(x0 + h * 0.5, 0, h * 0.4, WHITE) + sunflower_flat(x0 + h * 0.5, 0, h * 0.36)
    else:
        s += sunflower(x0 + h * 0.5, 0, h * 0.33)
    s += G(P(d, INK), at(x0 + padl, tsz * 0.34))
    return w, h, r, s


def peel_flap(x1, y1, r, k, colour):
    """Logo-B peel: the bottom-right corner of a rounded rect (corner at x1,y1, radius r)
    reflected across the 45° fold x+y = x1+y1-k. Returns (clip polygon pts, flap svg)."""
    c = x1 + y1 - k
    clip = [(-2000, -2000), (c + 2000, -2000), (-2000, c + 2000)]
    flap = P(f'M{n(x1)} {n(y1 - k)}L{n(x1 - k + r)} {n(y1 - k)}A{n(r)} {n(r)} 0 0 0 {n(x1 - k)} {n(y1 - k + r)}'
             f'L{n(x1 - k)} {n(y1)}Z', colour)
    return clip, flap


# Route-1 theme: the colours that change between light and dark mode. build_dark() swaps it.
THEME = {'bg': O[100], 'sh': O[300], 'flap': O[300], 'cut': O[300], 'empty': O[50]}
THEME_DARK = {'bg': O[900], 'sh': '#2A0C28', 'flap': O[400], 'cut': O[700], 'empty': O[800]}


def sticker(doc, sil, content, b=7, off=(5, 7), shc=None, peel=None, flapc=None):
    """Die-cut sticker. sil = silhouette shapes with no fill (inherit). peel = (x1, y1, r, k) of
    the content's rounded-rect corner; the fold is computed on the die-cut edge (b outside)."""
    shc, flapc = shc or THEME['sh'], flapc or THEME['flap']
    clean = sil.replace(' fill="inherit"', '')

    def body(f):
        return (f'<g fill="{f}" stroke="{f}" stroke-width="{2 * b}" stroke-linejoin="round">{clean}</g>')
    inner = G(body(shc), at(*off)) + body(WHITE) + content
    if not peel:
        return inner
    x1, y1, r, k = peel
    clip, flap = peel_flap(x1 + b, y1 + b, r + b, k, flapc)
    cid = doc.uid('pc')
    doc.defs.append(f'<clipPath id="{cid}">' + poly(clip, '#000') + '</clipPath>')
    return G(inner, extra=f' clip-path="url(#{cid})"') + flap


def phone(w, h, body=INK, page=SKY, scan=True, view=None):
    """Phone, screen up, centred on 0,0: camera view of a page, scan frame, scan bar, shutter.
    view(pw, ph) -> svg draws the page in view (top-left at 0,0) instead of the default ruled page."""
    r = w * 0.2
    s = R(-w / 2, -h / 2, w, h, r, body)
    sx, sy, sw, shh = -w / 2 + 5, -h / 2 + 5, w - 10, h - 10
    s += R(sx, sy, sw, shh, r - 4, N[800])
    # the page in view
    pw, ph = sw * 0.72, shh * 0.56
    py = sy + shh * 0.12
    if view:
        s += G(view(pw, ph), f'rotate(-4 0 {n(py + ph / 2)}) translate({n(-pw / 2)} {n(py)})')
    else:
        s += G(R(-pw / 2, py, pw, ph, 3, page) +
               ''.join(L(-pw / 2 + 7, py + 9 + i * ph / 6.2, -pw / 2 + 7 + pw * (0.75 if i % 3 else 0.5), py + 9 + i * ph / 6.2,
                         2.4, sh(page, 0.45)) for i in range(5)),
               f'rotate(-4 0 {n(py + ph / 2)})')
    # scan frame corners
    fx0, fy0, fx1, fy1 = -pw / 2 - 5, py - 6, pw / 2 + 5, py + ph + 6
    cl = min(pw, ph) * 0.22
    for (x, y, dx, dy) in ((fx0, fy0, 1, 1), (fx1, fy0, -1, 1), (fx0, fy1, 1, -1), (fx1, fy1, -1, -1)):
        s += S(f'M{n(x)} {n(y + dy * cl)}L{n(x)} {n(y)}L{n(x + dx * cl)} {n(y)}', 3, O[300])
    if scan:
        s += R(fx0 + 2, py + ph * 0.58, fx1 - fx0 - 4, 3.2, 1.6, O[400])
    # shutter
    by = sy + shh - shh * 0.13
    s += C(0, by, w * 0.15, WHITE) + C(0, by, w * 0.1, O[500])
    return s


def highlighter(l=84, w=22, body=BUTTER):
    """Chunky highlighter, pointing up, centred on 0,0."""
    s = R(-w / 2, -l / 2 + 18, w, l - 18, 6, body)
    s += R(w / 2 - 7, -l / 2 + 18, 7, l - 18, 3, sh(body, 0.2))  # shadow side
    s += R(-w / 2 - 1, -l / 2 + 18, w + 2, 10, 3, sh(body, 0.32))  # grip band
    s += poly([(-w / 2 + 3, -l / 2 + 18), (w / 2 - 3, -l / 2 + 18), (w / 2 - 6, -l / 2 + 4), (-w / 2 + 6, -l / 2 + 10)], INK)
    return s


def pencil(l=96, w=16, body=APRICOT):
    """Hex pencil pointing up, centred on 0,0."""
    t = l / 2
    s = R(-w / 2, t - 14, w, 14, 5, CORAL)          # eraser
    s += R(-w / 2 - 1, t - 22, w + 2, 9, 2, N[300])  # ferrule
    s += R(-w / 2, -t + 22, w, l - 44, 1, body)
    s += R(w / 6, -t + 22, w / 3, l - 44, 0, sh(body, 0.18))
    s += poly([(-w / 2, -t + 22), (w / 2, -t + 22), (0, -t)], SAND)
    s += poly([(-w / 6.5, -t + 7), (w / 6.5, -t + 7), (0, -t)], INK)
    return s


def scallop(cx, cy, r, bumps, f, rot=0, depth=0.16):
    """Coily hair mass: a circle whose edge is a ring of soft bumps."""
    pts = []
    for i in range(bumps):
        a0 = math.radians(rot + i * 360 / bumps)
        pts.append((cx + r * math.cos(a0), cy + r * math.sin(a0)))
    d = f'M{n(pts[0][0])} {n(pts[0][1])}'
    br = r * math.sin(math.pi / bumps) * (1 + depth)
    for i in range(bumps):
        x, y = pts[(i + 1) % bumps]
        d += f'A{n(br)} {n(br)} 0 0 1 {n(x)} {n(y)}'
    return P(d + 'Z', f)


# ======================================================================
# ROUTE 1 · STICKER BOOK
# ======================================================================
R1_SH = O[300]


def r1_backing(doc, x, y, w, h, a=0):
    return G(R(x, y, w, h, 22, THEME['bg']), f'rotate({a} {x + w / 2} {y + h / 2})' if a else '')


def r1_notes(pw=112, ph=142):
    """The student's page of notes (top-left at 0,0): heading, one highlighted line, ruled lines,
    a margin doodle and a coffee ring. Drawn once, reused inside the phone's camera view."""
    s = R(0, 0, pw, ph, 10, SKY)
    s += R(14, 18, 58, 9, 4.5, NIGHT)                                       # heading
    s += R(11, 50, 80, 14, 4, BUTTER)                                       # highlighted line
    for i, ln in enumerate((70, 50, 64, 76, 44)):
        y = 40 + i * 16 + (2 if i == 1 else 0)
        s += L(16, y, 16 + ln, y, 4, sh(SKY, 0.5))
    s += S(f'M16 {ph - 26}l10 -9l10 9l10 -9', 3.2, CORAL)                  # margin doodle
    ring = mix(SAND, COCOA, 0.3)                                            # the mug ring: the real-life mess
    cx, cy, r = pw - 30, ph - 30, 17
    s += P(f'M{n(cx + r)} {n(cy)}A{r} {r} 0 1 1 {n(cx + r * math.cos(5.3))} {n(cy + r * math.sin(5.3))}',
           'none', f' stroke="{ring}" stroke-width="3.6" stroke-linecap="round"')
    return s


def r1_b1():
    d = Doc(312, 220, 'Route 1 Sticker book: scan your first class')
    d.add(r1_backing(d, 8, 8, 296, 204))
    # sticker 1: a page of notes on Sky paper, coffee ring and all
    pw, ph = 112, 142
    page = sticker(d, R(-pw / 2, -ph / 2, pw, ph, 10, 'inherit'), G(r1_notes(pw, ph), at(-pw / 2, -ph / 2)))
    d.add(G(page, at(100, 112, -7)))
    # sticker 2: highlighter, resting against the phone, fully readable
    d.add(G(sticker(d, R(-12, -39, 24, 78, 7, "inherit"), highlighter(78, 24)), at(262, 140, 24)))
    # sticker 3: the phone, mid-scan: the hero. The camera sees the same page, ring included.
    pw2, ph2 = 84, 152
    view = lambda vw, vh: G(r1_notes(), f'scale({n(vw / 112)} {n(vh / 142)})')
    ph_ = phone(pw2, ph2, view=view)
    d.add(G(sticker(d, R(-pw2 / 2, -ph2 / 2, pw2, ph2, pw2 * 0.2, 'inherit'), ph_,
                    peel=(pw2 / 2, ph2 / 2, pw2 * 0.2, 30)), at(196, 108, 9)))
    return d


def r1_page(tab, w=48, h=60):
    """Small note-page sticker with a Tag-colour index tab. Returns (silhouette, content)."""
    sil = R(-w / 2, -h / 2, w, h, 6, 'inherit') + R(w / 2 - 20, -h / 2 - 9, 13, 14, 3, 'inherit')
    s = R(w / 2 - 20, -h / 2 - 9, 13, 14, 3, tab) + R(-w / 2, -h / 2, w, h, 6, N[50])
    s += R(-w / 2 + 8, -h / 2 + 10, 22, 5, 2.5, O[400])
    for j, ln in enumerate((30, 24, 32, 18)):
        s += L(-w / 2 + 9, -h / 2 + 24 + j * 9, -w / 2 + 9 + ln, -h / 2 + 24 + j * 9, 2.6, N[300])
    return sil, s


def r1_e1():
    d = Doc(312, 280, 'Route 1 Sticker book: your notes helped 5 students')
    d.add(r1_backing(d, 8, 8, 296, 264))
    # two small accents in the free top corners
    d.add(G(sticker(d, R(-8, -32, 16, 64, 5, 'inherit'), pencil(64, 16)), at(44, 54, -38)))
    d.add(G(sticker(d, R(-11, -36, 22, 72, 6, 'inherit'), highlighter(72, 22, CORAL)), at(270, 56, 34)))
    # five note pages, one per student, each with that student's colour tab, fanning out of the Tag
    px, py = 156, 170
    for a, tab in zip((-62, -31, 0, 31, 62), (CORAL, SKY, IRIS, AQUA, APRICOT)):
        t = math.radians(a)
        sil, cont = r1_page(tab)
        d.add(G(sticker(d, sil, cont), at(px + 106 * math.sin(t), py - 104 * math.cos(t), a)))
    # hero: the Tag, logo B's −8° and peel
    w, h, r, body = tag_body(76, flat=True)
    d.add(G(sticker(d, R(-w / 2, -h / 2, w, h, r, 'inherit'), body, peel=(w / 2, h / 2, r, 40)), at(px, py, -8)))
    return d


def r1_a4():
    d = Doc(312, 240, 'Route 1 Sticker book: create your Tag')
    # the sticker sheet is the ground
    d.add(r1_backing(d, 8, 8, 296, 224))
    # the Tag, being peeled off its sheet: a big peel, the kiss-cut showing underneath.
    # Extra right padding keeps the handle clear of the flap.
    w, h, r, body = tag_body(62, flat=True, pad_r=48)
    b = 7
    tx, ty, ta = 152, 80, -8
    cut = (f'<rect x="{n(-w / 2 - b)}" y="{n(-h / 2 - b)}" width="{n(w + 2 * b)}" height="{n(h + 2 * b)}" rx="{n(r + b)}" '
           f'fill="none" stroke="{THEME["cut"]}" stroke-width="1.6"/>')
    d.add(G(cut, at(tx, ty, ta)))
    d.add(G(sticker(d, R(-w / 2, -h / 2, w, h, r, 'inherit'), body, peel=(w / 2, h / 2, r, 54)), at(tx, ty, ta)))
    # the spare spots: the ten colour swatches. Butter's spot is empty: it's on your Tag.
    cols = [BUTTER, APRICOT, CORAL, AQUA, SKY, IRIS, SAND, TEAL, NIGHT, COCOA]
    sw = ''
    for i, c in enumerate(cols):
        x, y = 34 + (i % 5) * 36, 164 + (i // 5) * 40 + (i % 5) * 1.5
        if i == 0:
            sw += C(x, y, 13 + 4, THEME['empty'], f' stroke="{THEME["cut"]}" stroke-width="1.6"')
        else:
            sw += G(sticker(d, C(0, 0, 13, 'inherit'), C(0, 0, 13, c), b=4, off=(3, 4)), at(x, y))
    d.add(G(sw, at(0, 0, 0)))
    # a spare emoji sticker on the sheet: the 📚 (not the 🌻, which is already on the Tag)
    d.add(G(sticker(d, C(0, 0, 30, 'inherit'), books_flat(30)), at(250, 180, 12)))
    return d


# ======================================================================
# ROUTE 2 · DESK SCENES (top-down)
# ======================================================================
DESK = O[300]
DESK_SH = sh(DESK, 0.18)


def desk(d):
    d.frame = 24
    d.add(R(0, 0, d.w, d.h, 24, DESK))


def drop(shape, dx=5, dy=7):
    """Flat cast shadow on the desk: the same shape, offset, in the desk shadow tone."""
    return G(shape.replace('fill="#', 'data-x="#'), at(dx, dy), f' fill="{DESK_SH}"')


def sleeve_arm(skin, sleeve, wrist_w=30, arm_w=46, start=24, length=260):
    """Forearm from the wrist (0,start) down to +y, sleeve with cuff."""
    s = R(-wrist_w / 2, start - 4, wrist_w, 40, wrist_w / 2, skin)
    s += R(-arm_w / 2, start + 26, arm_w, length, 10, sleeve)
    s += R(arm_w / 2 - 10, start + 26, 10, length, 6, sh(sleeve, 0.22))
    s += R(-arm_w / 2 - 2, start + 26, arm_w + 4, 11, 5, sh(sleeve, 0.12))
    return s


def hand_flat(skin, sleeve, spread=1.0, mirror=False, nails=True):
    """Back of a hand seen from above, fingers up (-y). Middle fingertip at 0,-86; wrist at 0,20.
    Spread fingers = joy. One shadow pass: every mass offset bottom-right in the skin's plum shade."""
    k = -1 if mirror else 1
    sk = sh(skin, 0.24)
    s = sleeve_arm(skin, sleeve, wrist_w=30, arm_w=46, start=20)
    fingers = [(-14, -28, -18 - 9 * spread, -74), (-5, -32, -5 - 3 * spread, -86),
               (5, -31, 7 + 4 * spread, -81), (14, -25, 21 + 10 * spread, -62)]
    thumb = (-19, 2, -36 - 8 * spread, -20)
    fw = 11.5
    shadow = R(-23 + 3, -38 + 3, 46, 60, 18, sk)
    for x1, y1, x2, y2 in fingers + [thumb]:
        shadow += L(k * x1 + 3, y1 + 3, k * x2 + 3, y2 + 3, fw + 1, sk)
    s += shadow + R(-23, -38, 46, 60, 18, skin)
    for x1, y1, x2, y2 in fingers + [thumb]:
        s += L(k * x1, y1, k * x2, y2, fw + (1.5 if (x1, y1) == thumb[:2] else 0), skin)
    if nails:
        nc = mix(skin, '#F6DCD2', 0.5)
        for x1, y1, x2, y2 in fingers + [thumb]:
            dx, dy = k * (x2 - x1), y2 - y1
            ll = math.hypot(dx, dy)
            s += E(k * x2 - dx / ll * 2.2, y2 - dy / ll * 2.2, 3.2, 4.2, nc, math.degrees(math.atan2(dx, -dy)))
    return s


def r2_b1():
    d = Doc(312, 220, 'Route 2 Desk scenes: scan your first class')
    desk(d)
    # pencil on the desk
    d.add(G(drop(pencil(100, 15)) + pencil(100, 15), at(262, 46, 64)))
    # open notebook spread
    pw, ph = 96, 128
    nb = R(-pw - 6, -ph / 2 - 5, 2 * pw + 12, ph + 10, 10, IRIS)
    pages = R(-pw, -ph / 2, pw, ph, 6, WHITE) + R(0, -ph / 2, pw, ph, 6, WHITE)
    pages += R(-5, -ph / 2, 10, ph, 0, N[100])
    lines = ''
    for i in range(7):
        y = -ph / 2 + 22 + i * 15
        lines += L(-pw + 12, y, -14, y, 1.4, O[100]) + L(14, y, pw - 12, y, 1.4, O[100])
    ink = R(-pw + 12, -ph / 2 + 30, 64, 11, 3, BUTTER)
    for i, ln in enumerate((58, 70, 44, 66, 52, 30)):
        y = -ph / 2 + 22 + i * 15 + 13
        ink += L(-pw + 14, y - 6, -pw + 14 + ln, y - 6, 3.2, N[700])
    for i, ln in enumerate((62, 40, 66)):
        y = -ph / 2 + 22 + i * 15 + 13
        ink += L(16, y - 6, 16 + ln, y - 6, 3.2, N[700])
    book = nb + pages + lines + ink
    d.add(G(drop(R(-pw - 6, -ph / 2 - 5, 2 * pw + 12, ph + 10, 10, IRIS), 6, 8) + book, at(126, 116, -7)))
    # a deep-brown hand holds the phone over the right page
    skin, sleeve = SKIN['deep'], NIGHT
    pw2, ph2 = 66, 124
    arm = sleeve_arm(skin, sleeve, wrist_w=40, arm_w=58, start=40, length=200)
    palm = E(0, 44, 42, 34, skin)
    ph_ = phone(pw2, ph2)
    thumb = L(-38, 34, -36, -6, 15, skin) + E(-36, -6, 4.2, 5, mix(skin, '#F4D9CF', 0.45))
    fingers = ''.join(L(28, y, 40, y + 4, 13, skin) for y in (-22, -4, 14))
    shadow = G(R(-pw2 / 2, -ph2 / 2, pw2, ph2, 13, '#000') + E(0, 44, 42, 34, '#000') + R(-29, 70, 58, 200, 10, '#000'),
               at(8, 12), f' fill="{DESK_SH}"').replace('fill="#000"', '')
    hand = shadow + arm + palm + ph_ + thumb + fingers
    d.add(G(hand, at(214, 102, -26)))
    return d


def r2_e1():
    d = Doc(312, 280, 'Route 2 Desk scenes: your notes helped 5 students')
    desk(d)
    # your notes, under the Tag
    page = R(-74, -92, 148, 184, 8, WHITE)
    lines = R(-56, -70, 70, 9, 4, O[400]) + ''.join(
        L(-54, -44 + i * 16, -54 + (100 if i % 2 else 80), -44 + i * 16, 3.2, N[300]) for i in range(8))
    d.add(G(drop(R(-74, -92, 148, 184, 8, '#000'), 6, 8) + page + lines, at(156, 146, 7)))
    # five students' hands reach in from every edge: five real skin tones, five sleeves
    for tx, ty, a, skin, sleeve, sp, m in (
            (64, 158, 84, SKIN['brown'], CORAL, 1.0, False),
            (100, 104, 156, SKIN['tan'], IRIS, 0.8, True),
            (214, 98, 206, SKIN['medium'], APRICOT, 1.1, False),
            (250, 136, -96, SKIN['deep'], AQUA, 0.9, True),
            (146, 186, -6, SKIN['light'], NIGHT, 1.0, False)):
        d.add(G(hand_flat(skin, sleeve, sp, m), f'translate({tx} {ty}) rotate({a}) translate(0 86)'))
    # hero: the Tag, stuck on the notes, on top of every hand
    w, h, r, body = tag_body(72)
    d.add(G(drop(R(-w / 2 - 6, -h / 2 - 6, w + 12, h + 12, r + 6, '#000'), 6, 8) +
            R(-w / 2 - 6, -h / 2 - 6, w + 12, h + 12, r + 6, WHITE) + body, at(156, 142, -8)))
    return d


def r2_a4():
    d = Doc(312, 240, 'Route 2 Desk scenes: create your Tag')
    desk(d)
    d.add(G(drop(pencil(96, 15)) + pencil(96, 15), at(276, 52, 68)))
    # sticker sheet on the desk with the Tag's empty kiss-cut slot
    w, h, r, body = tag_body(64)
    sheet = R(-118, -66, 236, 132, 10, WHITE)
    slot = R(-w / 2 - 6, -h / 2 - 6, w + 12, h + 12, r + 6, O[50], f' stroke="{O[300]}" stroke-width="2" stroke-dasharray="5 5"')
    minis = (G(C(0, 0, 16, BUTTER) + sunflower(0, 0, 10.5), at(-88, 40)) + G(C(0, 0, 12, SKY), at(-52, 46)) +
             G(C(0, 0, 12, CORAL), at(-22, 48)) + G(C(0, 0, 12, IRIS), at(8, 49)))
    d.add(G(drop(R(-118, -66, 236, 132, 10, '#000'), 6, 8) + sheet + G(slot, at(8, -14, -8)) + minis, at(142, 150, 4)))
    d.defs.append(f'<clipPath id="paper">{G(R(-118, -66, 236, 132, 10, "#000"), at(142, 150, 4))}</clipPath>')
    # the Tag, lifted by its corner
    tx, ty, ta = 140, 96, -16
    tg = G(R(-w / 2 - 6, -h / 2 - 6, w + 12, h + 12, r + 6, WHITE) + body, at(tx, ty, ta))
    tshadow = G(G(R(-w / 2 - 6, -h / 2 - 6, w + 12, h + 12, r + 6, sh(WHITE, 0.14)), at(tx + 14, ty + 30, ta)),
                extra=' clip-path="url(#paper)"')
    cx, cy = w / 2 - 4, h / 2 - 2           # pinch point near the bottom-right corner
    t = math.radians(ta)
    px, py = tx + cx * math.cos(t) - cy * math.sin(t), ty + cx * math.sin(t) + cy * math.cos(t)
    skin, sleeve = SKIN['light'], TEAL
    sk = sh(skin, 0.24)
    back = sleeve_arm(skin, sleeve, wrist_w=32, arm_w=50, start=20, length=220)
    back += R(-25 + 3, -34 + 3, 50, 58, 21, sk) + R(-25, -34, 50, 58, 21, skin)
    for x1, y1, x2, y2 in ((1, -33, 3, -43), (11, -31, 14, -40), (20, -25, 24, -32)):   # curled knuckles
        back += L(x1 + 2, y1 + 2, x2 + 2, y2 + 2, 12.5, sk) + L(x1, y1, x2, y2, 12.5, skin)
    back += L(-12, -30, -22, -64, 12, skin)                                              # index, under the Tag
    nc = mix(skin, '#F6DCD2', 0.3)
    thumb = L(-20, 2, -27, -56, 13.5, sk).replace('M-20 2', 'M-18 4') + L(-21, 0, -28, -57, 13.5, skin) + E(-28, -57, 3.6, 4.6, nc, -7)
    place = f'translate({n(px)} {n(py)}) rotate(-40) translate(25 60)'
    d.add(tshadow, G(back, place), tg, G(thumb, place))
    return d


# ======================================================================
# ROUTE 3 · STUDENTS
# ======================================================================
def face_parts(cx, cy, mood='smile', look=(0, 0), skin=SKIN['deep']):
    s = ''
    if mood == 'joy':
        s += S(f'M{n(cx-12)} {n(cy-1)}q4.5 -5 9 0', 2.8, INK) + S(f'M{n(cx+3)} {n(cy-1)}q4.5 -5 9 0', 2.8, INK)
        s += P(f'M{n(cx-8)} {n(cy+8)}Q{n(cx)} {n(cy+8)} {n(cx+8)} {n(cy+8)}Q{n(cx+7)} {n(cy+19)} {n(cx)} {n(cy+19)}Q{n(cx-7)} {n(cy+19)} {n(cx-8)} {n(cy+8)}Z', INK)
        s += P(f'M{n(cx-4)} {n(cy+16)}Q{n(cx)} {n(cy+12)} {n(cx+4)} {n(cy+16)}Q{n(cx)} {n(cy+19.5)} {n(cx-4)} {n(cy+16)}Z', CORAL)
    else:
        lx, ly = look
        s += E(cx - 8 + lx, cy + ly, 2.6, 3.4, INK) + E(cx + 8 + lx, cy + ly, 2.6, 3.4, INK)
        s += C(cx - 8.8 + lx, cy - 1.2 + ly, 0.9, WHITE) + C(cx + 7.2 + lx, cy - 1.2 + ly, 0.9, WHITE)
        s += S(f'M{n(cx-5+lx)} {n(cy+11)}q{n(5)} 5 10 0', 2.4, INK)
    return s


def r3_ground(d, cx, cy, r):
    d.add(C(cx, cy, r, O[100]))


def r3_b1():
    """Over the shoulder: we see what she sees, her phone framing the first page."""
    d = Doc(312, 220, 'Route 3 Students: scan your first class')
    r3_ground(d, 182, 92, 92)
    skin, top, hij = SKIN['medium'], APRICOT, IRIS
    sk = sh(skin, 0.25)
    # desk surface
    d.add(P('M0 132L312 118V220H0Z', O[200]))
    # open notebook on the desk
    nb = R(-80, -40, 160, 80, 6, NIGHT) + R(-76, -37, 74, 74, 4, WHITE) + R(2, -37, 74, 74, 4, WHITE)
    nb += R(-70, -26, 50, 8, 3, BUTTER)
    for i in range(5):
        nb += L(-68, -22 + i * 11, -68 + (52 if i % 2 else 40), -22 + i * 11, 2.6, N[600]) if i else ''
        nb += L(10, -22 + i * 11, 10 + (50 if i % 2 else 38), -22 + i * 11, 2.6, N[600])
    d.add(G(nb, at(210, 166, -5)))
    # phone held above it: its flat shadow on the page, then the phone
    d.add(G(phone(56, 98, page=WHITE), at(206, 92, 8)))
    # her far shoulder and arm reaching to the phone
    d.add(L(108, 200, 166, 150, 26, top), L(166, 150, 186, 124, 17, skin))
    d.add(E(184, 122, 10, 8, skin, -30))
    d.add(L(178, 128, 180, 96, 11, skin), E(180, 96, 3.4, 4.2, mix(skin, '#F6DCD2', 0.45)))   # thumb on the screen edge
    # her back and head, in the foreground
    d.add(P('M-10 220C-6 190 20 172 56 170C92 168 120 184 128 220Z', top))
    d.add(P('M84 172C104 176 122 192 128 220H98C100 200 96 184 84 172Z', sh(top, 0.2)))
    # hijab from behind, lost profile: a sliver of cheek, the nose tip and lashes on the right edge
    d.add(P('M106 128C110 140 108 154 100 160L94 150Z', skin))
    d.add(P('M30 196C18 170 18 112 66 104C98 98 118 122 112 150C108 170 94 184 78 192C60 200 40 204 30 196Z', hij))
    d.add(P('M30 196C18 170 18 112 66 104C42 116 38 160 52 200C44 201 35 200 30 196Z', sh(hij, 0.28)))
    d.add(P('M108 126C117 130 121 139 115 145L109 146Z', skin))
    d.add(S('M109 125l6 -3', 1.8, INK))
    return d


def tolu_head(cx, cy, mood='smile', look=(0, 0), tilt=0):
    """Tolu: deep brown skin, a high afro puff, small gold hoops."""
    skin = SKIN['brown']
    s = scallop(cx + 2, cy - 36, 21, 13, INK, rot=8)
    s += C(cx - 23, cy + 2, 6, skin) + C(cx + 23, cy + 2, 6, skin)
    s += f'<circle cx="{n(cx-23)}" cy="{n(cy+11)}" r="3.6" fill="none" stroke="{BUTTER}" stroke-width="2"/>'
    s += f'<circle cx="{n(cx+23)}" cy="{n(cy+11)}" r="3.6" fill="none" stroke="{BUTTER}" stroke-width="2"/>'
    s += E(cx, cy + 2, 21, 25, skin)
    s += P(f'M{n(cx+12)} {n(cy+20)}A21 25 0 0 0 {n(cx+21)} {n(cy+2)}Q{n(cx+16)} {n(cy+18)} {n(cx+2)} {n(cy+26)}Q{n(cx+8)} {n(cy+25)} {n(cx+12)} {n(cy+20)}Z', sh(skin, 0.3))
    # hairline: a short coily cap
    s += P(f'M{n(cx-22)} {n(cy-2)}C{n(cx-24)} {n(cy-24)} {n(cx-10)} {n(cy-26)} {n(cx)} {n(cy-26)}C{n(cx+12)} {n(cy-26)} {n(cx+24)} {n(cy-22)} {n(cx+22)} {n(cy-2)}'
           f'C{n(cx+18)} {n(cy-12)} {n(cx+10)} {n(cy-14)} {n(cx)} {n(cy-13)}C{n(cx-10)} {n(cy-14)} {n(cx-18)} {n(cy-10)} {n(cx-22)} {n(cy-2)}Z', INK)
    s += face_parts(cx, cy + 2, mood, look, skin)
    return G(s, f'rotate({tilt} {cx} {cy})' if tilt else '')


def r3_e1():
    d = Doc(312, 280, 'Route 3 Students: your notes helped 5 students')
    r3_ground(d, 156, 132, 118)
    skin = SKIN['brown']
    top = O[600]
    # torso and neck
    d.add(R(146, 156, 20, 22, 8, sh(skin, 0.3)))
    d.add(P('M104 196C106 180 122 172 140 172H172C190 172 206 180 208 196L214 280H98Z', top))
    d.add(P('M172 172C190 172 206 180 208 196L214 280H186C192 240 190 200 172 172Z', sh(top, 0.2)))
    d.add(E(156, 173, 13, 6, sh(skin, 0.3)))
    # arms raised in a V, holding the Tag up
    d.add(L(118, 186, 96, 140, 20, top), L(96, 140, 90, 100, 15, skin))
    d.add(L(196, 184, 224, 136, 20, top), L(224, 136, 222, 92, 15, skin))
    d.add(tolu_head(156, 136, 'joy', tilt=-4))
    # the Tag, held overhead
    w, h, r, body = tag_body(70)
    d.add(G(R(-w / 2 - 6, -h / 2 - 6, w + 12, h + 12, r + 6, WHITE) + body, at(156, 62, -8)))
    d.add(E(88, 98, 9, 8, skin), E(222, 88, 9, 8, skin))
    # the five students, from behind, watching (a global mix)
    heads = ''
    def back(x, y, hair, skin_, shirt):
        s = E(x, y + 40, 34, 22, shirt)
        s += R(x - 8, y + 6, 16, 22, 6, sh(skin_, 0.2))
        if hair == 'afro':
            s += scallop(x, y - 2, 22, 12, INK)
        elif hair == 'bob':
            s += P(f'M{n(x-20)} {n(y+14)}C{n(x-22)} {n(y-14)} {n(x-12)} {n(y-22)} {n(x)} {n(y-22)}C{n(x+12)} {n(y-22)} {n(x+22)} {n(y-14)} {n(x+20)} {n(y+14)}Z', N[800])
        elif hair == 'hijab':
            s += P(f'M{n(x-30)} {n(y+40)}C{n(x-28)} {n(y+16)} {n(x-24)} {n(y-22)} {n(x)} {n(y-22)}C{n(x+24)} {n(y-22)} {n(x+28)} {n(y+16)} {n(x+30)} {n(y+40)}Z', TEAL)
        elif hair == 'braids':
            for i in (-12, -4, 4, 12):
                s += L(x + i, y + 4, x + i * 1.3, y + 34, 6, N[800])
            s += scallop(x, y - 3, 20, 10, N[800], depth=0.05)
            s += C(x - 12 * 1.3, y + 35, 3.2, BUTTER) + C(x + 4 * 1.3, y + 36, 3.2, CORAL)
        elif hair == 'fade':
            s += C(x - 19, y + 2, 5, skin_) + C(x + 19, y + 2, 5, skin_)
            s += C(x, y, 19, skin_)
            s += P(f'M{n(x-19)} {n(y)}A19 19 0 0 1 {n(x+19)} {n(y)}Q{n(x)} {n(y-6)} {n(x-19)} {n(y)}Z', INK)
        return s
    for x, y, hair, sk_, shirt in ((34, 246, 'bob', SKIN['light'], SKY), (94, 254, 'afro', SKIN['deep'], BUTTER),
                                    (156, 258, 'hijab', SKIN['tan'], TEAL), (218, 252, 'fade', SKIN['deep'], CORAL),
                                    (280, 246, 'braids', SKIN['medium'], IRIS)):
        heads += back(x, y, hair, sk_, shirt)
    d.add(heads)
    return d


def r3_a4():
    d = Doc(312, 240, 'Route 3 Students: create your Tag')
    r3_ground(d, 196, 120, 108)
    skin = SKIN['brown']
    top = O[600]
    d.add(R(214, 124, 20, 22, 8, sh(skin, 0.3)))
    d.add(P('M168 170C170 152 186 144 204 144H244C262 144 278 152 280 170L288 240H160Z', top))
    d.add(P('M244 144C262 144 278 152 280 170L288 240H258C264 210 262 172 244 144Z', sh(top, 0.2)))
    d.add(E(224, 145, 13, 6, sh(skin, 0.3)))
    d.add(tolu_head(224, 104, 'smile', look=(-3, 1), tilt=-6))
    # the backing sheet in her other hand, with the empty slot
    sheet = R(-46, -34, 92, 68, 6, WHITE) + R(-34, -18, 68, 26, 12, O[50], f' stroke="{O[300]}" stroke-width="1.6" stroke-dasharray="4 4"')
    d.add(G(sheet, at(262, 210, 12)))
    d.add(L(282, 196, 300, 240, 18, top), E(272, 200, 9, 8, skin), L(266, 198, 262, 186, 8.5, skin))
    # near arm: elbow down, forearm up to a hand that grips the Tag's right end
    w, h, r, body = tag_body(66)
    tx, ty, ta = 90, 160, -8
    t = math.radians(ta)
    def tp(x, y):
        return tx + x * math.cos(t) - y * math.sin(t), ty + x * math.sin(t) + y * math.cos(t)
    hx, hy = tp(w / 2 + 12, 4)
    d.add(L(186, 168, 176, 206, 21, top), L(176, 206, hx + 4, hy + 12, 15, skin))
    d.add(E(hx + 2, hy + 2, 13, 15, sh(skin, 0.24), ta), E(hx, hy, 13, 15, skin, ta))     # back of the hand
    d.add(G(R(-w / 2 - 6, -h / 2 - 6, w + 12, h + 12, r + 6, WHITE) + body, at(tx, ty, ta)))
    d.add(G(L(w / 2 + 2, -20, w / 2 - 2, 2, 11, skin) + E(w / 2 - 2, 2, 3.4, 4.2, mix(skin, '#F6DCD2', 0.45), 8),
            at(tx, ty, ta)))                                                              # thumb in front
    return d


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for name, fn in (('r1-b1', r1_b1), ('r1-e1', r1_e1), ('r1-a4', r1_a4),
                     ('r2-b1', r2_b1), ('r2-e1', r2_e1), ('r2-a4', r2_a4),
                     ('r3-b1', r3_b1), ('r3-e1', r3_e1), ('r3-a4', r3_a4)):
        svg = fn().svg()
        with open(os.path.join(OUT, name + '.svg'), 'w') as f:
            f.write(svg)
        print(name, len(svg) // 1024, 'KB')
    # dark-mode proofs for route 1
    THEME.update(THEME_DARK)
    os.makedirs(os.path.join(OUT, 'dark'), exist_ok=True)
    for name, fn in (('r1-b1', r1_b1), ('r1-e1', r1_e1), ('r1-a4', r1_a4)):
        with open(os.path.join(OUT, 'dark', name + '-dark.svg'), 'w') as f:
            f.write(fn().svg())

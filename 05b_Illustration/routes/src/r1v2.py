"""Route 1 · v2: Sticker book rendered at the object-rendering bar (pin 07 craft, Orchid palette).

Run from Plix/:  python3 05b_Illustration/routes/src/r1v2.py
Writes 05b_Illustration/routes/svg/r1v2-{b1,e1,a4}.svg

How it works: every object is a real slab (an outline extruded to a thickness) in a tiny 3D
scene, seen by an orthographic three-quarter camera. Faces are shaded light / mid / dark /
core by one fixed light (top-left, slightly behind), so every cast shadow falls down-right.
Cast shadows are the hull of the object projected onto the ground along the light: hard and
near-black. Grain is feTurbulence thresholded into hard specks (texture, not a gradient),
used only inside shadow areas. Production note: flutter_svg ignores filters, so grained art
ships as WebP @2x/@3x.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import (O, N, BUTTER, APRICOT, CORAL, AQUA, SKY, IRIS, SAND, TEAL, NIGHT, COCOA, INK, WHITE,
                   mix, n, R, C, E, P, L, S, G, text_d, Doc, OUT)

CORE = O[900]


# ---------------------------------------------------------------- vectors
def add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def mul(a, k): return (a[0] * k, a[1] * k, a[2] * k)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def norm(a):
    l = math.sqrt(dot(a, a))
    return mul(a, 1 / l)


def rot(p, o, axis, ang):
    """Rodrigues: rotate point p about the axis through o with direction axis, by ang degrees."""
    k = norm(axis)
    v = sub(p, o)
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    r = add(add(mul(v, c), mul(cross(k, v), s)), mul(k, dot(k, v) * (1 - c)))
    return add(o, r)


def rotv(v, axis, ang):
    return rot(v, (0, 0, 0), axis, ang)


# ---------------------------------------------------------------- camera + light
class Cam:
    def __init__(self, yaw, pitch, ox, oy, s=1.0):
        self.yaw, self.pitch, self.ox, self.oy, self.s = math.radians(yaw), math.radians(pitch), ox, oy, s
        c, si = math.cos(self.yaw), math.sin(self.yaw)
        cp, sp = math.cos(self.pitch), math.sin(self.pitch)
        self.view = (-cp * si, -cp * c, sp)                  # toward the camera, world space
        lc = norm((-0.5, 0.3, 0.85))                         # toward the light, in the camera's yaw frame
        self.light = norm((lc[0] * c + lc[1] * si, -lc[0] * si + lc[1] * c, lc[2]))

    def lin(self, v):
        c, si = math.cos(self.yaw), math.sin(self.yaw)
        x1, y1 = v[0] * c - v[1] * si, v[0] * si + v[1] * c
        return (self.s * x1, -self.s * (v[2] * math.cos(self.pitch) + y1 * math.sin(self.pitch)))

    def p(self, v):
        x, y = self.lin(v)
        return (self.ox + x, self.oy + y)

    def matrix(self, o, u, v):
        a, b = self.lin(u)
        c, d = self.lin(v)
        e, f = self.p(o)
        return f'matrix({a:.4f} {b:.4f} {c:.4f} {d:.4f} {e:.2f} {f:.2f})'


def tones(c):
    return {'light': c, 'mid': mix(c, CORE, 0.3), 'dark': mix(c, CORE, 0.68), 'core': mix(c, CORE, 0.88)}


def shade(cam, nrm, c):
    d = dot(nrm, cam.light)
    t = tones(c)
    return t['light'] if d >= 0.55 else t['mid'] if d >= 0.0 else t['dark'] if d >= -0.55 else t['core']


# ---------------------------------------------------------------- 2D helpers
def rr_pts(w, h, r, seg=7):
    pts = []
    for cx, cy, a0 in ((w / 2 - r, -h / 2 + r, -90), (w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180)):
        for i in range(seg + 1):
            a = math.radians(a0 + 90 * i / seg)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def circ_pts(r, seg=28):
    return [(r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg)) for i in range(seg)]


def clip(poly, a, b, c):
    """Keep a*x + b*y <= c (Sutherland–Hodgman, one plane)."""
    out = []
    for i in range(len(poly)):
        p, q = poly[i], poly[(i + 1) % len(poly)]
        fp, fq = a * p[0] + b * p[1] - c, a * q[0] + b * q[1] - c
        if fp <= 0:
            out.append(p)
        if (fp < 0) != (fq < 0) and fp != fq:
            t = fp / (fp - fq)
            out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def hull(pts):
    pts = sorted(set((round(x, 2), round(y, 2)) for x, y in pts))
    if len(pts) < 3:
        return pts
    def cr(o, a, b): return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cr(lo[-2], lo[-1], p) <= 0: lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cr(up[-2], up[-1], p) <= 0: up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def dpoly(pts):
    return 'M' + 'L'.join(f'{n(x)} {n(y)}' for x, y in pts) + 'Z'


# ---------------------------------------------------------------- scene objects
class Scene:
    def __init__(self, w, h, title, cam):
        self.doc = Doc(w, h, title)
        self.cam = cam
        self.doc.defs.append(GRAIN_DEFS)

    def uid(self, p):
        return self.doc.uid(p)

    def add(self, *s):
        self.doc.add(*s)


GRAIN_DEFS = ''.join(
    f'<filter id="g{k}" x="0" y="0" width="1" height="1" color-interpolation-filters="sRGB">'
    f'<feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="{7 + k}" result="t"/>'
    f'<feColorMatrix in="t" type="matrix" values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 24 0 0 0 {-24 * th:.2f}" result="a"/>'
    f'<feComposite in="SourceGraphic" in2="a" operator="in"/></filter>'
    for k, th in ((1, 0.62), (2, 0.55), (3, 0.47)))      # g1 sparse · g2 medium · g3 dense


def grain(pts, colour, k=2):
    return f'<path d="{dpoly(pts)}" fill="{colour}" filter="url(#g{k})"/>'


def band(pts, d, f0, f1):
    """Part of a screen polygon between fractions f0..f1 along direction d (unit 2D)."""
    proj = [p[0] * d[0] + p[1] * d[1] for p in pts]
    lo, hi = min(proj), max(proj)
    a = lo + (hi - lo) * f0
    b = lo + (hi - lo) * f1
    q = clip(pts, d[0], d[1], b)
    return clip(q, -d[0], -d[1], -a)


def grain_fade(pts, colour, d, start=0.45, dense=False):
    """Stipple that thickens toward direction d: sparse, then medium (then dense) specks."""
    s = ''
    m = (1 - start) / 2
    steps = ((1, (start, start + m)), (2, (start + m, 1.0001))) if not dense else \
        ((1, (start, start + m * 2 / 3)), (2, (start + m * 2 / 3, start + m * 4 / 3)), (3, (start + m * 4 / 3, 1.0001)))
    for k, (f0, f1) in steps:
        q = band(pts, d, f0, f1)
        if len(q) >= 3:
            s += grain(q, colour, k)
    return s


class Slab:
    """An outline (local u→right, v→down) on the plane O + uU + vV, extruded by thick behind it."""

    def __init__(self, outline, o, u, v, thick, side, front=WHITE, back=None, content='', grain_sides=True):
        self.u, self.v, self.o = u, v, o
        self.w = norm(cross(v, u))
        self.outline = outline
        self.f3 = [add(o, add(mul(u, a), mul(v, b))) for a, b in outline]
        self.b3 = [sub(p, mul(self.w, thick)) for p in self.f3]
        self.side, self.front, self.back = side, front, back or side
        self.content = content
        self.grain_sides = grain_sides
        self.thick = thick

    def rotate(self, o, axis, ang):
        self.f3 = [rot(p, o, axis, ang) for p in self.f3]
        self.b3 = [rot(p, o, axis, ang) for p in self.b3]
        self.o = rot(self.o, o, axis, ang)
        self.u, self.v, self.w = rotv(self.u, axis, ang), rotv(self.v, axis, ang), rotv(self.w, axis, ang)
        return self

    def pts3(self):
        return self.f3 + self.b3

    def faces(self):
        c3 = mul(self.f3[0], 0)
        for p in self.f3 + self.b3:
            c3 = add(c3, p)
        c3 = mul(c3, 1 / (2 * len(self.f3)))
        out = []
        m = len(self.f3)
        for i in range(m):
            a, b = self.f3[i], self.f3[(i + 1) % m]
            q = [a, b, self.b3[(i + 1) % m], self.b3[i]]
            nn = cross(sub(b, a), self.w)
            if dot(nn, sub(a, c3)) < 0:
                nn = mul(nn, -1)
            out.append(('side', q, norm(nn)))
        out.append(('back', self.b3, mul(self.w, -1)))
        out.append(('front', self.f3, self.w))
        return out

    def render(self, sc):
        cam = sc.cam
        vis = [f for f in self.faces() if dot(f[2], cam.view) > 1e-6]
        vis.sort(key=lambda f: sum(dot(p, cam.view) for p in f[1]) / len(f[1]))
        sides, caps = [f for f in vis if f[0] == 'side'], [f for f in vis if f[0] != 'side']
        s = ''
        dark_pts = []
        for kind, q, nn in sides:
            col = shade(cam, nn, self.side)
            pts = [cam.p(p) for p in q]
            s += f'<path d="{dpoly(pts)}" fill="{col}" stroke="{col}" stroke-width=".7" stroke-linejoin="round"/>'
            if col in (tones(self.side)['dark'], tones(self.side)['core']):
                dark_pts.append(pts)
        if self.grain_sides and dark_pts:
            # specks of the mid tone scattered over the dark band: the pin's stippled turn
            allp = [p for q in dark_pts for p in q]
            hp = hull(allp)
            s += grain(hp, tones(self.side)['mid'], 1)
        for kind, q, nn in caps:
            pts = [cam.p(p) for p in q]
            fill = self.front if kind == 'front' else self.back
            s += f'<path d="{dpoly(pts)}" fill="{fill}" stroke="{fill}" stroke-width=".5" stroke-linejoin="round"/>'
            if kind == 'front' and self.content:
                cid = sc.uid('lc')
                sc.doc.defs.append(f'<clipPath id="{cid}"><path d="{dpoly(self.outline)}"/></clipPath>')
                s += f'<g transform="{cam.matrix(self.o, self.u, self.v)}"><g clip-path="url(#{cid})">{self.content}</g></g>'
        return s

    def screen_front(self, cam):
        return [cam.p(p) for p in self.f3]


def cast(sc, objs, gz=0.0, colour=INK, clip_pts=None):
    """Hard cast shadow of objects on the plane z = gz, along the light."""
    L = sc.cam.light
    pts = []
    for ob in objs:
        for p in ob.pts3():
            t = (p[2] - gz) / L[2]
            pts.append(sc.cam.p(sub(p, mul(L, t))))
    h = hull(pts)
    s = f'<path d="{dpoly(h)}" fill="{colour}"/>'
    if clip_pts:
        cid = sc.uid('cs')
        sc.doc.defs.append(f'<clipPath id="{cid}"><path d="{dpoly(clip_pts)}"/></clipPath>')
        s = f'<g clip-path="url(#{cid})">{s}</g>'
    return s


def lying(cx, cy, z, ang):
    a = math.radians(ang)
    return (cx, cy, z), (math.cos(a), math.sin(a), 0), (math.sin(a), -math.cos(a), 0)


# ---------------------------------------------------------------- the 🌻, drawn properly
def sunflower2(cx, cy, r):
    """A real sunflower: two rings of two-tone yellow petals, a seeded brown disc."""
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
           f'A{n(r * 0.36)} {n(r * 0.36)} 0 0 0 {n(cx + r * 0.44)} {n(cy)}Z', mix(COCOA, CORE, 0.45))
    g = math.pi * (3 - math.sqrt(5))
    for i in range(1, 34):
        rr = r * 0.4 * math.sqrt(i / 34)
        s += C(cx + rr * math.cos(i * g), cy + rr * math.sin(i * g), r * 0.032 + r * 0.012 * (i / 34), mix(SAND, COCOA, 0.35))
    return s


def tag_face(hp=64):
    """The Tag's printed face, local, centred: Butter pill, 🌻 in a white socket, @tolu."""
    tsz = hp * 0.42
    d, tw = text_d('@tolu', tsz)
    padl = hp * 1.02
    w = padl + tw + hp * 0.36
    r = hp * 0.32
    x0 = -w / 2
    s = R(x0, -hp / 2, w, hp, r, BUTTER)
    s += C(x0 + hp * 0.5, 0, hp * 0.4, WHITE)
    s += sunflower2(x0 + hp * 0.5, 0, hp * 0.36)
    s += G(P(d, INK), f'translate({n(x0 + padl)} {n(tsz * 0.34)})')
    return w, hp, r, s


def tag_slab(sc, o, u, v, hp=64, rim=8, thick=11, peel=34, a1=62, a2=88, lift=None):
    """Thick die-cut Tag slab with logo B's peel curling off the bottom-right corner.
    lift = (hinge_point_fn, axis, angle) to peel the whole slab up off a sheet."""
    w, h, r, face = tag_face(hp)
    W, H, RR = w + 2 * rim, h + 2 * rim, r + rim
    outer = rr_pts(W, H, RR, 8)
    c1 = W / 2 + H / 2 - peel
    c2 = c1 + peel * 0.48
    body = Slab(clip(outer, 1, 1, c1), o, u, v, thick, O[300], O[100], content=face)
    inner = Slab(clip(clip(outer, -1, -1, -c1), 1, 1, c2), o, u, v, thick * 0.6, O[300], O[100], O[300], content=face)
    outer_p = Slab(clip(outer, -1, -1, -c2), o, u, v, thick * 0.6, O[300], O[100], O[300], content=face)
    pieces = [body, inner, outer_p]
    if lift:
        hp_, ax, ang = lift
        for pc in pieces:
            pc.rotate(hp_, ax, ang)
    # fold axes, in the slab's (possibly lifted) frame
    def world(a, b):
        return add(body.o, add(mul(body.u, a), mul(body.v, b)))
    A1, A2 = world(W / 2, H / 2 - peel), world(W / 2, H / 2 - peel + peel * 0.48)
    axis = sub(world(-1, 1), world(0, 0))
    # pick the rotation sign that lifts the flap toward the camera side of the face
    test = rot(world(W / 2 - 4, H / 2 - 4), A1, axis, 10)
    sgn = 1 if dot(sub(test, world(W / 2 - 4, H / 2 - 4)), body.w) > 0 else -1
    outer_p.rotate(A2, axis, sgn * a2)
    inner.rotate(A1, axis, sgn * a1)
    outer_p.rotate(A1, axis, sgn * a1)
    return body, inner, outer_p, (w, h, W, H)


# ======================================================================
def e1():
    cam = Cam(yaw=-34, pitch=24, ox=150, oy=206)
    sc = Scene(312, 280, 'Route 1 v2 Sticker book: your notes helped 5 students', cam)
    # five note pages fan out behind the Tag like a hand of cards; each carries a different
    # student's colour tab (the witty bit: every one of the five marked your notes)
    pages = []
    for i, (ang, tab) in enumerate(zip((-54, -28, -2, 24, 50), (CORAL, SKY, IRIS, AQUA, APRICOT))):
        a = math.radians(ang)
        u = (math.cos(a), 0, math.sin(a))
        v = (math.sin(a), 0, -math.cos(a))
        piv = (0, 26 + i * 3.4, 40)
        o = add(piv, mul(v, -70))
        cont = R(-36, -48, 72, 96, 4, WHITE)
        cont += R(-26, -38, 34, 6, 3, O[400])
        for j in range(6):
            cont += L(-26, -24 + j * 11, -26 + (46 if j % 2 else 36), -24 + j * 11, 2.6, N[300])
        cont += R(-36 + 50, -48 - 9, 14, 16, 2, tab)
        pg = Slab(rr_pts(72, 96, 4, 3), o, u, v, 2.2, WHITE, WHITE, content=cont, grain_sides=False)
        pages.append(pg)
    # the hero Tag, hovering
    a = math.radians(-8)
    u, v = (math.cos(a), 0, math.sin(a)), (math.sin(a), 0, -math.cos(a))
    body, inner, outer_p, dims = tag_slab(sc, (0, 0, 50), u, v, hp=70, rim=9, thick=18, peel=56, a1=78, a2=70)
    sc.add(cast(sc, pages + [body, inner, outer_p]))
    # a petal fell off on the way up
    sc.add(f'<g transform="{cam.matrix((62, -50, 0), (1, 0, 0), (0, -1, 0))}"><g transform="rotate(30) scale(2.6)">'
           f'<path d="M0 -10Q5 0 0 10Q-5 0 0 -10Z" fill="{BUTTER}"/><path d="M0 -10Q5 0 0 10Z" fill="{mix(BUTTER, APRICOT, .62)}"/></g></g>')
    for pg in pages:
        sc.add(pg.render(sc))
    sc.add(body.render(sc))
    # core shadow stipple on the Tag face, thickening toward the lower right
    sc.add(grain_fade(body.screen_front(cam), mix(BUTTER, APRICOT, 0.5), (0.55, 0.83), 0.72))
    sc.add(inner.render(sc), outer_p.render(sc))
    return sc.doc


def b1():
    cam = Cam(yaw=-28, pitch=42, ox=150, oy=150)
    sc = Scene(312, 220, 'Route 1 v2 Sticker book: scan your first class', cam)
    objs = []
    # two notebooks (cover / page block / cover) and a loose page of notes
    def notebook(cx, cy, z, ang, w, d, cover, label=True):
        o, u, v = lying(cx, cy, z, ang)
        parts = []
        parts.append(Slab(rr_pts(w, d, 5, 3), add(o, (0, 0, 2)), u, v, 2, cover, tones(cover)['light']))
        parts.append(Slab(rr_pts(w - 6, d - 4, 3, 2), add(o, (0, 0, 12)), u, v, 10, mix(WHITE, SAND, .25), WHITE, grain_sides=True))
        top = R(-w / 2, -d / 2, w, d, 5, cover)
        if label:
            top += R(-w / 2 + 14, -d / 2 + 14, 48, 22, 3, WHITE) + R(-w / 2 + 20, -d / 2 + 21, 30, 4, 2, N[400]) + R(-w / 2 + 20, -d / 2 + 28, 20, 3, 1.5, N[300])
        top += R(w / 2 - 22, -d / 2, 8, d, 0, mix(cover, CORE, .22))   # elastic band
        parts.append(Slab(rr_pts(w, d, 5, 3), add(o, (0, 0, 14)), u, v, 2, cover, cover, content=top))
        return parts, z + 14
    nb1, z1 = notebook(-6, 6, 0, 0, 170, 120, IRIS, label=False)
    nb2, z2 = notebook(4, 0, 14, 7, 156, 108, CORAL)
    # the loose page, with a coffee ring (the witty bit: it shows up on the scan too)
    o, u, v = lying(-12, -2, z2, -6)
    ring = f'<circle cx="26" cy="20" r="15" fill="none" stroke="{mix(SAND, COCOA, .35)}" stroke-width="2.6" stroke-dasharray="70 9 12 5"/>'
    pc = R(-50, -38, 100, 76, 3, WHITE) + R(-40, -28, 44, 9, 3, BUTTER) + R(-40, -27, 34, 4, 2, N[700])
    for j in range(4):
        pc += L(-40, -8 + j * 10, -40 + (62 if j % 2 else 50), -8 + j * 10, 2.4, N[600])
    pc += ring
    page = Slab(rr_pts(100, 76, 3, 2), add(o, (0, 0, 1.4)), u, v, 1.4, WHITE, WHITE, content=pc, grain_sides=False)
    # the phone, held up over the page, screen tipped toward us
    a, bt = math.radians(-10), math.radians(52)
    u = (math.cos(a), math.sin(a), 0)
    v = (math.sin(a) * math.cos(bt), -math.cos(a) * math.cos(bt), -math.sin(bt))
    sw, sh_ = 56, 104
    scr = R(-sw / 2 + 4, -sh_ / 2 + 4, sw - 8, sh_ - 8, 8, N[900])
    pv = R(-18, -34, 36, 46, 2, WHITE) + R(-14, -29, 17, 4, 2, BUTTER)
    for j in range(3):
        pv += L(-14, -20 + j * 6, -14 + (24 if j % 2 else 18), -20 + j * 6, 1.6, N[500])
    pv += f'<circle cx="8" cy="2" r="6.5" fill="none" stroke="{mix(SAND, COCOA, .35)}" stroke-width="1.3" stroke-dasharray="30 4 6 3"/>'
    scr += G(pv, 'rotate(-4)')
    for x, y, dx, dy in ((-22, -40, 1, 1), (22, -40, -1, 1), (-22, 18, 1, -1), (22, 18, -1, -1)):
        scr += S(f'M{x} {y + dy * 8}L{x} {y}L{x + dx * 8} {y}', 2.4, O[300])
    scr += R(-21, -6, 42, 2.6, 1.3, O[400])
    scr += C(0, 36, 7, WHITE) + C(0, 36, 4.6, O[500])
    ph = Slab(rr_pts(sw, sh_, 10, 5), (40, -6, 96), u, v, 7, NIGHT, mix(NIGHT, WHITE, .12), content=scr)
    stack = nb1 + nb2
    sc.add(cast(sc, stack + [page]))
    sc.add(cast(sc, [ph]))
    for pt in stack:
        sc.add(pt.render(sc))
    sc.add(page.render(sc))
    top_poly = hull(nb2[2].screen_front(cam) + page.screen_front(cam))
    sc.add(cast(sc, [ph], gz=z2 + 1.4, colour=mix(N[900], CORE, .3), clip_pts=top_poly))
    sc.add(ph.render(sc))
    return sc.doc


def a4():
    cam = Cam(yaw=-22, pitch=48, ox=152, oy=132, s=1.12)
    sc = Scene(312, 240, 'Route 1 v2 Sticker book: create your Tag', cam)
    # the sticker sheet: glossy backing card, the Tag's kiss-cut, and the colour swatches.
    # The witty bit: the Butter swatch is missing; it's on your Tag.
    sw_cols = [BUTTER, APRICOT, CORAL, AQUA, SKY, IRIS, SAND, TEAL, NIGHT, COCOA]
    W, D = 214, 140
    w0, h0, r0, _ = tag_face(56)
    W0, H0 = w0 + 14, h0 + 14
    cont = R(-W / 2, -D / 2, W, D, 8, O[50])
    cont += R(-W0 / 2 - 14, -D / 2 + 14, W0, H0, r0 + 7, O[100], f' stroke="{O[300]}" stroke-width="1.6" stroke-dasharray="5 4"')
    for i, c in enumerate(sw_cols):
        x, y = -W / 2 + 20 + i * 19.4, D / 2 - 22
        if i == 0:
            cont += f'<circle cx="{n(x)}" cy="{n(y)}" r="8.5" fill="{O[100]}" stroke="{O[300]}" stroke-width="1.4" stroke-dasharray="3 2.4"/>'
        else:
            cont += C(x + 1.4, y + 1.8, 8.5, mix(O[300], CORE, .25)) + C(x, y, 8.5, c) + P(f'M{n(x + 8.5)} {n(y)}A8.5 8.5 0 0 1 {n(x - 6)} {n(y + 6)}A7 7 0 0 0 {n(x + 8.5)} {n(y)}Z', mix(c, CORE, .25))
        o, u, v = lying(0, 0, 6, 0)
    sheet = Slab(rr_pts(W, D, 8, 4), o, u, v, 6, O[400], O[50], content=cont)
    # the Tag, peeled up off its kiss-cut: hinged on its far edge, near edge lifted toward us
    to = add(o, add(mul(u, -14), mul(v, -D / 2 + 14 + H0 / 2)))
    to = add(to, (0, 0, 1))
    hinge = add(to, mul(v, H0 / 2))
    body, inner, outer_p, dims = tag_slab(sc, to, u, v, hp=56, rim=7, thick=9, peel=44, a1=74, a2=70,
                                          lift=(hinge, u, 0))
    lift_ang = 38
    sgn = 1 if rot(add(to, mul(v, -10)), hinge, u, 10)[2] > to[2] else -1
    for pc in (body, inner, outer_p):
        pc.rotate(hinge, u, sgn * lift_ang)
    sc.add(cast(sc, [sheet]))
    sc.add(sheet.render(sc))
    sc.add(cast(sc, [body, inner, outer_p], gz=6, colour=mix(N[900], CORE, .3), clip_pts=sheet.screen_front(cam)))
    sc.add(body.render(sc))
    sc.add(grain_fade(body.screen_front(cam), mix(BUTTER, APRICOT, 0.5), (0.55, 0.83), 0.72))
    sc.add(inner.render(sc), outer_p.render(sc))
    return sc.doc


if __name__ == '__main__':
    for name, fn in (('r1v2-b1', b1), ('r1v2-e1', e1), ('r1v2-a4', a4)):
        svg = fn().svg()
        with open(os.path.join(OUT, name + '.svg'), 'w') as f:
            f.write(svg)
        print(name, len(svg) // 1024, 'KB')

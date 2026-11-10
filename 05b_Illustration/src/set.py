"""Plix production set: Sticker book v1 (style.md). Batch 1.

Run from Plix/:  python3 05b_Illustration/src/set.py
(plain python3, not -I: fontTools lives in the user site-packages)
Writes 05b_Illustration/svg/<screen-id>-<slug>.svg and -dark.svg.

Primitives come from routes/src/build.py (the master); nothing is copied.
New shared parts here (book, magnifier, plane, ruler, cup, phone_back) are the
SHELF, PLANE, CUP and LENS families in inventory.md and get reused in later batches.
"""
import math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'routes', 'src'))
import build as B  # noqa: E402
from build import (Doc, R, C, P, L, S, G, at, n, poly, mix, sh, sticker, phone, highlighter,  # noqa: E402
                   pencil, r1_notes, r1_backing, tag_body, O, N, BUTTER, APRICOT, CORAL, AQUA, SKY,
                   IRIS, SAND, TEAL, NIGHT, COCOA, INK, WHITE)

OUT = os.path.abspath(os.path.join(HERE, '..', 'svg'))
T = B.THEME            # read at call time, so THEME.update(THEME_DARK) re-themes every piece
W, H = 312, 220        # spot master (shown at 160–240 dp)
RING = mix(SAND, COCOA, 0.3)   # the coffee-ring / string brown


def base(title, w=W, h=H):
    d = Doc(w, h, title)
    d.add(r1_backing(d, 8, 8, w - 16, h - 16))
    return d


def notes(s=1.0):
    """The Sky notes page (coffee ring and all), centred on 0,0 at scale s. Returns (sil, content, w, h)."""
    pw, ph = 112 * s, 142 * s
    sil = R(-pw / 2, -ph / 2, pw, ph, 10 * s, 'inherit')
    return sil, G(r1_notes(), f'translate({n(-pw / 2)} {n(-ph / 2)}) scale({s})'), pw, ph


# ---- SHELF ------------------------------------------------------------------
def book(w, h, c):
    """Upright book, spine facing out, top-left at 0,0: two bands and a label."""
    s = R(0, 0, w, h, 4, c)
    s += R(w * 0.66, 0, w * 0.34, h, 3, sh(c, 0.22))                      # shadow side
    for y in (h * 0.1, h * 0.84):
        s += R(0, y, w, 5, 1.5, sh(c, 0.38))                             # bands
    s += R(w * 0.2, h * 0.36, w * 0.6, h * 0.22, 2, N[50])                # spine label
    return s


def magnifier(r=24, ring=8, a=40):
    """Magnifying glass, lens centred on 0,0, handle pointing down-right at angle a."""
    hl, hw = r * 1.5, ring * 1.7
    handle = f'rotate({a}) translate({n(r + ring - 2)} {n(-hw / 2)})'
    sil = C(0, 0, r + ring, 'inherit') + G(R(0, 0, hl, hw, hw / 2, 'inherit'), handle)
    glass = mix(SKY, WHITE, 0.45)
    s = G(R(0, 0, hl, hw, hw / 2, COCOA) + R(0, hw * 0.55, hl, hw * 0.45, hw / 4, sh(COCOA, 0.3)), handle)
    s += C(0, 0, r + ring, NIGHT) + C(0, 0, r, glass)
    s += S(f'M{n(-r * 0.62)} {n(-r * 0.12)}A{n(r * 0.64)} {n(r * 0.64)} 0 0 1 {n(-r * 0.1)} {n(-r * 0.62)}',
           3.6, WHITE)                                                    # one flat shine stroke, not a glow
    return sil, s


# ---- PLANE ------------------------------------------------------------------
def plane(s=1.0):
    """Paper plane seen from above, folded from a ruled notes page. Nose at +x, centred on 0,0.
    The top wing still carries the page's Butter highlighted line."""
    Nx, Ax, Ay, Tx = 64 * s, -50 * s, 38 * s, -30 * s
    top = [(Nx, 0), (Ax, -Ay), (Tx, 0)]
    bot = [(Nx, 0), (Tx, 0), (Ax, Ay)]
    sil = poly(top, 'inherit').replace('fill="inherit"', '') + poly(bot, 'inherit').replace('fill="inherit"', '')
    c = poly(top, SKY) + poly(bot, sh(SKY, 0.28))

    def span(k):  # x range of the top wing at height y = -k
        t = k / Ay
        return Tx + (Ax - Tx) * t, Nx + (Ax - Nx) * t
    for k, col, w in ((9 * s, BUTTER, 6.5 * s), (19 * s, sh(SKY, 0.5), 3 * s), (28 * s, sh(SKY, 0.5), 3 * s)):
        x0, x1 = span(k)
        c += L(x0 + 7 * s, -k, x1 - 9 * s, -k, w, col)
    c += L(Tx + 6 * s, 0, Nx - 4, 0, 2.2 * s, sh(SKY, 0.55))             # the centre fold
    return sil, c


def ruler(l=210, w=30, c=SAND):
    """Wooden ruler centred on 0,0 with ticks along the top edge."""
    s = R(-l / 2, -w / 2, l, w, 5, c) + R(-l / 2, w / 2 - 8, l, 8, 4, sh(c, 0.18))
    for i in range(1, int(l / 10)):
        x = -l / 2 + i * 10
        s += L(x, -w / 2 + 4, x, -w / 2 + (13 if i % 5 == 0 else 8), 2.4, sh(c, 0.5))
    return R(-l / 2, -w / 2, l, w, 5, 'inherit'), s


# ---- CUP --------------------------------------------------------------------
def cup(c, band, tw=58, bw=42, h=66):
    """Paper cup, upright, centred on 0,0 (rim at the top). Returns (sil, content)."""
    body = [(-tw / 2, -h / 2), (tw / 2, -h / 2), (bw / 2, h / 2), (-bw / 2, h / 2)]
    sil = poly(body, 'inherit') + R(-tw / 2 - 3, -h / 2 - 5, tw + 6, 11, 5, 'inherit')
    s = poly(body, c)
    s += poly([(tw * 0.18, -h / 2), (tw / 2, -h / 2), (bw / 2, h / 2), (bw * 0.12, h / 2)], sh(c, 0.2))
    y0, y1 = -h * 0.02, h * 0.2                                           # printed band
    k0, k1 = (y0 + h / 2) / h, (y1 + h / 2) / h
    x0, x1 = tw / 2 - (tw - bw) / 2 * k0, tw / 2 - (tw - bw) / 2 * k1
    s += poly([(-x0, y0), (x0, y0), (x1, y1), (-x1, y1)], band)
    s += R(-tw / 2 - 3, -h / 2 - 5, tw + 6, 11, 5, N[50])                 # rolled rim
    s += R(tw * 0.2, -h / 2 - 5, tw * 0.3 + 3, 11, 5, N[200])
    return sil, s


# ---- LENS -------------------------------------------------------------------
def phone_back(w=96, h=168, body=CORAL):
    """Phone from the back in a Tag-colour case, centred on 0,0: a big camera bump top-left.
    Returns (sil, content, lens centre) so a privacy sticker can sit on the main lens."""
    r = w * 0.2
    s = R(-w / 2, -h / 2, w, h, r, body)
    s += R(w / 2 - w * 0.22, -h / 2 + r * 0.5, w * 0.22, h - r, w * 0.11, sh(body, 0.18))   # shadow side
    bx, by, bs = -w / 2 + 9, -h / 2 + 9, w * 0.56
    s += R(bx, by, bs, bs * 1.12, bs * 0.3, sh(body, 0.42))                                  # camera bump
    l1 = (bx + bs * 0.5, by + bs * 0.33)
    l2 = (bx + bs * 0.5, by + bs * 0.82)
    for (x, y), rr in ((l1, bs * 0.3), (l2, bs * 0.17)):
        s += C(x, y, rr, INK) + C(x, y, rr * 0.7, N[700]) + C(x, y, rr * 0.4, INK) + C(x - rr * 0.25, y - rr * 0.25, rr * 0.16, N[500])
    s += C(bx + bs + 10, by + 12, 5, N[50])                                # flash
    return R(-w / 2, -h / 2, w, h, r, 'inherit'), s, l1, bs


# ======================================================================
# BATCH 1
# ======================================================================
def s10_empty_library():
    """#14 S10 Library empty: r1-b1 as approved. The coffee ring shows up in the scan."""
    d = B.r1_b1()
    d.title = 'Scan your first class'
    return d


def s31_no_results():
    """#33 S31 no results: a shelf with one gap, the search came back empty, your notes page drops in.
    Witty detail: it's the same coffee-ringed page from S10 (be the first)."""
    d = base('Nobody has shared this yet. Be the first.')
    base_y = 0
    books = [(30, 98, CORAL, 0), (36, 110, TEAL, 0), None, (32, 104, IRIS, -12), (28, 92, NIGHT, 0), (34, 106, APRICOT, 0)]
    x, sil, cont, gap = 0, '', '', 0
    for b in books:
        if b is None:
            gap = x + 30                                                  # centre of the gap
            x += 60                                                       # the gap: one page wide
            continue
        w, h, c, lean = b
        tf = f'translate({n(x)} {n(base_y - h)})'
        if lean:
            tf = f'rotate({lean} {n(x)} {n(base_y)}) ' + tf
        sil += G(R(0, 0, w, h, 4, 'inherit'), tf)
        cont += G(book(w, h, c), tf)
        x += w + 4
    rw = x - 4
    ox, oy, rot = 150, 178, -7
    d.add(G(G(sticker(d, sil, cont), f'translate({n(-rw / 2)} 0)'), at(ox, oy, rot)))
    # where the gap's centre lands after the row's tilt
    t = math.radians(rot)
    gx, gy = gap - rw / 2, -46
    px, py = ox + gx * math.cos(t) - gy * math.sin(t), oy + gx * math.sin(t) + gy * math.cos(t)
    # the page, dropping into the gap: the acted-on object, so it carries the one peel
    psil, pc, pw, ph = notes(0.5)
    d.add(G(sticker(d, psil, pc, peel=(pw / 2, ph / 2, 5, 20)), at(px + 4, py - 52, 9)))
    # the search, empty-handed, in the free corner
    msil, mc = magnifier(22, 7, 40)
    d.add(G(sticker(d, msil, mc), at(234, 62, -8)))
    return d


def phone_reader(w, h, s_notes=None):
    """Phone, screen up, showing your notes page full-screen (reading, not scanning)."""
    r = w * 0.2
    out = R(-w / 2, -h / 2, w, h, r, INK)
    sx, sy, sw, shh = -w / 2 + 5, -h / 2 + 5, w - 10, h - 10
    out += R(sx, sy, sw, shh, r - 4, N[800])
    pw, ph = sw - 10, (sw - 10) * 142 / 112
    out += G(r1_notes(), f'translate({n(-pw / 2)} {n(sy + 14)}) scale({n(pw / 112)})')
    out += R(-w * 0.14, h / 2 - 13, w * 0.28, 4, 2, N[500])                # home bar
    return R(-w / 2, -h / 2, w, h, r, 'inherit'), out


def s30_offline():
    """#32 S30/S31 offline: the phone is in airplane mode, literally: a paper plane is parked on it.
    Witty detail: your notes are still open on the screen underneath (downloads still work)."""
    d = base('Connect to the internet to search Explore.')
    d.add(G(sticker(d, R(-12, -39, 24, 78, 7, 'inherit'), highlighter(78, 24, CORAL)), at(64, 132, -24)))
    fsil, fc = phone_reader(92, 160)
    d.add(G(sticker(d, fsil, fc), at(150, 106, -8)))
    psil, pc = plane(0.86)
    d.add(G(sticker(d, psil, pc), f'translate(220 82) rotate(152) scale(1 -1)'))
    return d


def s41_queued():
    """#41 S41 queued / upload failed: the plane (folded from your notes) is parked on a ruler runway,
    nose turned back round for another go. Witty detail: the wing still carries your highlighted line."""
    d = base('Queued. Publishes when you’re back online.')
    # the flight that didn't make it: one loop, ending at the runway
    d.add(S('M286 40C250 30 214 44 222 66C230 88 262 76 252 58C244 44 214 62 228 104', 3.6, O[400]))
    rsil, rc = ruler(220, 32)
    d.add(G(sticker(d, rsil, rc), at(156, 168, -8)))
    psil, pc = plane(1.18)
    d.add(G(sticker(d, psil, pc), f'translate(168 118) rotate(200) scale(1 -1)'))
    return d


def s20_camera_ask():
    """#23 S20 camera permission: the phone from the back, a privacy sticker over the lens, peeling.
    Witty detail: allowing the camera is literally peeling that sticker off. The page waits."""
    d = base('Plix needs your camera to scan pages.')
    psil, pc, pw, ph = notes(0.82)
    d.add(G(sticker(d, psil, pc), at(102, 112, -9)))
    bsil, bc, (lx, ly), bs = phone_back(92, 164, CORAL)
    # privacy sticker over the main lens: the one peel in the piece
    ps = bs * 0.54
    priv = sticker(d, R(-ps / 2, -ps / 2, ps, ps, ps * 0.3, 'inherit'), R(-ps / 2, -ps / 2, ps, ps, ps * 0.3, BUTTER),
                   b=4, off=(3, 4), shc=sh(CORAL, 0.45), peel=(ps / 2, ps / 2, ps * 0.3, ps * 0.72))
    d.add(G(sticker(d, bsil, bc + G(priv, at(lx, ly, -8))), at(208, 108, 12)))
    return d


def s41_live():
    """#39 S41 published, live (tier 2, small): your notes page signed with your Tag.
    Witty detail: five empty tab slots on the page's top edge wait for the five students of E1."""
    d = base('It’s live. Share it.')
    pw, ph = 128, 150
    s = pw / 112
    tabs_sil, tabs = '', ''
    for i in range(5):
        tx = 12 + i * 21
        tabs_sil += R(tx, -12, 15, 18, 3, 'inherit')
        tabs += R(tx, -12, 15, 18, 3, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.6"')
    sil = G(R(0, 0, pw, ph, 10, 'inherit') + tabs_sil, f'translate({n(-pw / 2)} {n(-ph / 2)})')
    cont = G(tabs + G(r1_notes(), f'scale({n(s)} {n(ph / 142)})'), f'translate({n(-pw / 2)} {n(-ph / 2)})')
    d.add(G(sticker(d, sil, cont), at(124, 108, -7)))
    d.add(G(sticker(d, R(-11, -36, 22, 72, 6, 'inherit'), highlighter(72, 22, CORAL)), at(262, 70, 28)))
    # hero: the Tag, stuck across the page's corner, logo B's −8° and peel
    w, h, r, body = tag_body(54, flat=True)
    d.add(G(sticker(d, R(-w / 2, -h / 2, w, h, r, 'inherit'), body, peel=(w / 2, h / 2, r, 32)), at(196, 160, -8)))
    return d





# ======================================================================
# BATCH 2 · shared parts (TAG, FAN, PASS, BELL, SHEET, micro)
# ======================================================================
from build import text_d, books_flat, sunflower_flat, r1_page  # noqa: E402

LOGO_FG = os.path.join(B.PLIX, '03_Brand_Identity/shared/brand/logo/app-icon/android/ic_launcher_foreground.svg')


def emoji_moon(cx, cy, r):
    return C(cx, cy, r * 0.78, BUTTER) + C(cx + r * 0.4, cy - r * 0.3, r * 0.64, WHITE)


def emoji_bolt(cx, cy, r):
    k = r / 10
    pts = [(1.5, -9), (-5.5, 1), (-0.5, 1), (-2, 9), (5.5, -2), (0.5, -2), (2.5, -9)]
    return poly([(cx + x * k, cy + y * k) for x, y in pts], APRICOT)


def emoji_books(cx, cy, r):
    return G(books_flat(r * 0.86), at(cx, cy))


def tag(h, colour, emoji, handle):
    """Anyone's Tag (tag_body is @tolu only): pill in their colour, emoji in a white socket, outlined handle."""
    tsz = h * 0.44
    d, tw = text_d(handle, tsz)
    padl = h * 1.02
    w = padl + tw + h * 0.36
    r = h * 0.32
    x0 = -w / 2
    s = R(x0, -h / 2, w, h, r, colour) + C(x0 + h * 0.5, 0, h * 0.4, WHITE) + emoji(x0 + h * 0.5, 0, h * 0.36)
    s += G(P(d, INK), at(x0 + padl, tsz * 0.34))
    return w, h, r, s


def tolu(h, peel_k=None, doc=None):
    """@tolu's Tag as a finished sticker (optionally with the logo-B peel)."""
    w, h, r, body = tag_body(h, flat=True)
    return sticker(doc, R(-w / 2, -h / 2, w, h, r, 'inherit'), body,
                   peel=(w / 2, h / 2, r, peel_k) if peel_k else None), w


def folded_note(w=170, h=104, paper=SKY):
    """A note folded in thirds and passed in class, centred on 0,0. The top flap is the lit side;
    the flap edge sits at y = -h * 0.12. Returns (sil, content, flap_y)."""
    fy = -h * 0.12
    s = R(-w / 2, -h / 2, w, h, 8, paper)
    for i, ln in enumerate((0.62, 0.44, 0.56)):                                       # ruled lines below the flap
        y = fy + 16 + i * 14
        s += L(-w / 2 + 14, y, -w / 2 + 14 + w * ln, y, 3, sh(paper, 0.45))
    s += R(-w / 2, fy, w, 7, 0, sh(paper, 0.22))                                       # the flap's shadow
    s += R(-w / 2, -h / 2, w, h / 2 + fy, 8, mix(paper, WHITE, 0.35))                  # the flap
    s += R(-w / 2, fy - 8, w, 8, 0, mix(paper, WHITE, 0.35))
    return R(-w / 2, -h / 2, w, h, 8, 'inherit'), s, fy


def fan_pages(cols, pw=50, ph=66, rad=96, spread=160):
    """A fanned deck of tabbed note pages as ONE die-cut (so a big fan stays one sticker).
    Each page drops a flat shadow on the one before it, so pages separate without outlines.
    Pivot at 0,0, pages rise above it. Returns (sil, content)."""
    k = len(cols)
    sil = cont = ''
    for i, tab in enumerate(cols):
        a = -spread / 2 + spread * i / (k - 1)
        t = math.radians(a)
        x, y = rad * math.sin(t), -rad * math.cos(t)
        psil, pc = r1_page(tab, pw, ph)
        tf = at(x, y, a)
        sil += G(psil, tf)
        shadow = G(R(-pw / 2, -ph / 2, pw, ph, 6, sh(N[50], 0.2)), f'{tf} translate(-4 3)')
        cont += shadow + G(pc, tf)
    return sil, cont


def bell(r=46):
    """Desk bell, centred on its base at 0,0."""
    gold = mix(BUTTER, APRICOT, 0.35)
    s = R(-r - 14, -4, 2 * r + 28, 16, 8, NIGHT) + R(-r - 14, 4, 2 * r + 28, 8, 4, sh(NIGHT, 0.3))
    s += P(f'M{-r} 0A{r} {r} 0 0 1 {r} 0Z', gold)
    s += P(f'M{n(r * 0.25)} {n(-r * 0.97)}A{r} {r} 0 0 1 {r} 0H{n(r * 0.42)}Q{n(r * 0.42)} {n(-r * 0.6)} {n(r * 0.25)} {n(-r * 0.97)}Z',
           sh(gold, 0.2))
    s += R(-5, -r - 12, 10, 14, 3, N[400]) + R(-11, -r - 18, 22, 9, 4.5, N[200])
    sil = R(-r - 14, -4, 2 * r + 28, 16, 8, 'inherit') + P(f'M{-r} 0A{r} {r} 0 0 1 {r} 0Z', 'inherit') + \
        R(-11, -r - 18, 22, 22, 4.5, 'inherit')
    return sil, s


def notebook(w=200, h=118, cover=TEAL):
    """Open notebook lying flat, centred on 0,0: cover edge, two pages, spine."""
    s = R(-w / 2 - 6, -h / 2 - 5, w + 12, h + 10, 9, cover)
    s += R(-w / 2, -h / 2, w / 2, h, 6, N[50]) + R(0, -h / 2, w / 2, h, 6, N[50])
    s += R(-4, -h / 2, 8, h, 0, N[200])
    for i in range(5):
        y = -h / 2 + 22 + i * 18
        s += L(-w / 2 + 14, y, -16, y, 2.4, O[100]) + L(16, y, w / 2 - 14, y, 2.4, O[100])
    return R(-w / 2 - 6, -h / 2 - 5, w + 12, h + 10, 9, 'inherit'), s


def micro(title):
    return Doc(64, 64, title)


def ms(d, sil, cont, x=32, y=32, a=0):
    """Micro sticker: cut 4, shadow (3, 4), no backing."""
    d.add(G(G(sticker(d, sil, cont, b=4, off=(3, 4)), at(x, y, a)), 'translate(31 30) scale(0.92) translate(-32 -32)'))
    return d


# ======================================================================
# BATCH 2 · pieces
# ======================================================================
def s06_tag_peel():
    """#8 S06 Create your Tag: r1-a4 as approved. Butter's swatch spot is empty: it's on your Tag."""
    d = B.r1_a4()
    d.title = 'Create your Tag'
    return d


def t3_helped():
    """#57 Tier 3: r1-e1 as approved (the quality bar). Five tab colours, one per student helped."""
    d = B.r1_e1()
    d.title = 'Your notes just helped 5 students'
    return d


def podium(w=200, layers=6, lh=17):
    """A podium built from your stacked note pages, index tabs poking out of both sides.
    Top surface at y=0, rising upward from y = layers*lh. Returns (sil, content)."""
    cols = [CORAL, SKY, IRIS, AQUA, APRICOT, SAND, TEAL, NIGHT, COCOA]
    sil = cont = ''
    slots = [(i, side) for i in range(layers) for side in ((-1, 1) if i % 2 else (1, -1))][:len(cols)]
    for i in range(layers):
        y = i * lh
        x0 = -w / 2 + (6 if i % 2 else -4)
        for (j, side), c in zip(slots, cols):                            # index tabs between the pages
            if j == i:
                tx = x0 - 14 if side < 0 else x0 + w - 4
                cont += R(tx, y + 3, 18, lh - 6, 3, c)
                sil += R(tx, y + 3, 18, lh - 6, 3, 'inherit')
        cont += R(x0, y, w, lh, 4, N[50] if i % 2 == 0 else mix(SKY, WHITE, 0.45))
        cont += R(x0, y + lh - 4, w, 4, 2, sh(N[50], 0.14))
        sil += R(x0, y, w, lh, 4, 'inherit')
    return sil, cont


def rank_sticker(r=30, label='10'):
    """Round rank sticker with outlined numerals (Plix Sans ExtraBold, no <text>)."""
    sz = r * 1.05
    d_, tw = text_d(label, sz)
    s = C(0, 0, r, NIGHT) + G(P(d_, WHITE), at(-tw / 2, sz * 0.36))
    return C(0, 0, r, 'inherit'), s


def t4_top10():
    """#60 Tier 4 top 10 (huge): your Tag standing on a podium made of your own stacked notes,
    a "10" rank sticker slapped on its corner, sticker-paper confetti around.
    Witty detail: the podium's nine index tabs plus your Butter Tag are the full ten-colour palette."""
    d = base('You’re in this month’s top 10', 312, 300)
    sil, cont = podium(188, 5, 19)
    d.add(G(sticker(d, sil, cont), at(156, 166, -7)))
    for x, y, c in ((44, 60, CORAL), (270, 54, AQUA), (36, 168, IRIS), (282, 180, APRICOT)):
        d.add(G(sticker(d, C(0, 0, 9, 'inherit'), C(0, 0, 9, c), b=4, off=(3, 4)), at(x, y)))
    t, w = tolu(70, 38, d)
    d.add(G(t, at(150, 134, -8)))
    d.add(G(burst(46, 12, O[300]), at(238, 92, 8)))
    rsil, rc = rank_sticker(30)
    d.add(G(sticker(d, rsil, rc), at(238, 92, 12)))
    return d



def t4_rank_hero():
    """#98 Rank hero (made for 04.01 V3): the t4-top10 scene with no handle and no number, so the app
    lays the person's live Tag chip on top (at 150,134, 70 tall, -8 deg) and any rank works (no "10" vs "#3").
    The podium of stacked notes, confetti, and a flat burst where the Tag lands.
    Witty detail: the podium's nine index tabs leave one colour free: the live Tag brings the tenth."""
    d = base('Top contributors this month', 312, 300)
    sil, cont = podium(188, 5, 19)
    d.add(G(sticker(d, sil, cont), at(156, 166, -7)))
    for x, y, c in ((44, 60, CORAL), (270, 54, AQUA), (36, 168, IRIS), (282, 180, APRICOT)):
        d.add(G(sticker(d, C(0, 0, 9, 'inherit'), C(0, 0, 9, c), b=4, off=(3, 4)), at(x, y)))
    d.add(G(burst(84, 14, O[300]), at(150, 126, 6)))
    return d

def s50_guest():
    """#48 S50 guest: a sheet of other people's Tags. Witty detail: one handle-sized kiss-cut slot is empty: yours."""
    d = base('Share your notes to join the thank-you wall.', 312, 240)
    w, h = 140, 46
    slot = R(-w / 2 - 6, -h / 2 - 6, w + 12, h + 12, h * 0.32 + 6, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.8"')
    d.add(G(slot, at(208, 174, -8)))
    for (x, y, a), (c, e, hnd) in zip(((100, 56, -8), (214, 100, 7), (86, 132, -11)),
                                        ((CORAL, emoji_books, '@ade'), (AQUA, emoji_moon, '@mei'),
                                         (APRICOT, emoji_bolt, '@sam'))):
        w, h, r, body = tag(42, c, e, hnd)
        d.add(G(sticker(d, R(-w / 2, -h / 2, w, h, r, 'inherit'), body), at(x, y, a)))
    return d


def s17_request():
    """#21 S17 incoming request: a passed note, sealed with the sender's Tag.
    Witty detail: the seal has no peel: nothing opens until you accept."""
    d = base('@tolu wants to send you a file')
    d.add(G(sticker(d, R(-8, -32, 16, 64, 5, 'inherit'), pencil(64, 16)), at(270, 58, 34)))
    nsil, nc, fy = folded_note(196, 122)
    d.add(G(sticker(d, nsil, nc), at(148, 118, 7)))
    t, w = tolu(48, None, d)
    d.add(G(t, at(150, 118 + fy + 4, -8)))
    return d


def s16_empty_shared():
    """#19 S16 Shared with me empty: a passed note landing on your open notebook.
    Witty detail: its seal is a blank Tag outline: the sender is still to come."""
    d = base('Files your friends send you land here.')
    bsil, bc = notebook(176, 86, TEAL)
    d.add(G(sticker(d, bsil, bc), at(146, 136, -7)))
    d.add(S('M40 52C64 30 96 34 112 60', 3.4, O[400]))                         # the throw
    nsil, nc, fy = folded_note(116, 72)
    seal = R(-30, -11, 60, 22, 7, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.6"')
    d.add(G(sticker(d, nsil, nc + G(seal, at(0, fy + 2))), at(186, 74, -16)))
    return d


def not_permission():
    """#10 notification ask: a desk bell with exactly two things tucked under it.
    Witty detail: only two (a passed note, a tabbed page) because 'Nothing else. No reminders.'"""
    d = base('Get told when someone sends you a file or your notes help people')
    nsil, nc, fy = folded_note(104, 64)
    d.add(G(sticker(d, nsil, nc), at(86, 148, -14)))
    psil, pc = r1_page(CORAL, 62, 78)
    d.add(G(sticker(d, psil, pc), at(230, 134, 16)))
    bsil, bc = bell(52)
    d.add(G(sticker(d, bsil, bc), at(156, 140, -7)))
    return d


# ---- micro (64 master, shown 24–48 dp) ----
def t1_pages_added():
    """#56 Tier 1: a page stack, the new top pages highlighted."""
    d = micro('Added pages')
    sil = R(-14, -20, 30, 38, 4, 'inherit') + R(-17, -17, 30, 38, 4, 'inherit') + R(-20, -14, 30, 38, 4, 'inherit')
    c = R(-14, -20, 30, 38, 4, SKY) + R(-17, -17, 30, 38, 4, mix(SKY, WHITE, 0.4)) + R(-20, -14, 30, 38, 4, BUTTER)
    return ms(d, sil, c, 32, 29, -8)


def contributor_mark():
    """#51 contributor mark: one tabbed page."""
    d = micro('Contributor')
    sil = R(-14, -16, 28, 36, 4, 'inherit') + R(2, -23, 9, 10, 2, 'inherit')
    c = R(2, -23, 9, 10, 2, O[500]) + R(-14, -16, 28, 36, 4, N[50])
    return ms(d, sil, c, 32, 34, -9)


def toast_ready_offline():
    """#79 a phone with a page in it."""
    d = micro('Ready offline')
    sil = R(-12, -20, 24, 40, 6, 'inherit')
    c = R(-12, -20, 24, 40, 6, INK) + R(-7, -13, 14, 20, 2, SKY) + R(-5, 11, 10, 3.6, 1.8, N[500])
    return ms(d, sil, c, 31, 30, 9)


def toast_queued():
    """#80 a parked paper plane (two-tone, no inner lines)."""
    d = micro('Queued')
    top = [(22, 0), (-18, -14), (-11, 0)]
    bot = [(22, 0), (-11, 0), (-18, 14)]
    sil = poly(top, 'inherit').replace(' fill="inherit"', '') + poly(bot, 'inherit').replace(' fill="inherit"', '')
    c = poly(top, SKY) + poly(bot, sh(SKY, 0.28))
    d.add(G(sticker(d, sil, c, b=4, off=(3, 4)), 'translate(32 32) rotate(200) scale(1 -1)'))
    return d


def toast_sent():
    """#81 a passed note in flight, sealed with a Butter seal."""
    d = micro('Sent')
    sil = R(-20, -13, 40, 26, 4, 'inherit')
    c = R(-20, -13, 40, 26, 4, SKY) + R(-20, -13, 40, 12, 4, mix(SKY, WHITE, 0.35)) + R(-20, -3, 40, 2, 0, sh(SKY, 0.22))
    c += R(-7, -6, 14, 9, 3, BUTTER)
    return ms(d, sil, c, 32, 33, -16)


def icon_slot():
    """#71 not-yet-earned icon: a small sticker sheet. Your current icon sits in one spot; the next spot
    is an empty kiss-cut with its five tab cuts already in place, waiting."""
    d = micro('Not yet earned')
    cur = R(-10, -10, 20, 20, 6, O[500]) + G(logo_fg(), 'scale(0.37) translate(-54 -54)')
    nxt = R(-10, -10, 20, 20, 6, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.4"')
    nxt += ''.join(R(-8 + i * 3.6, -14, 2.6, 4, 1, 'none', f' stroke="{T["cut"]}" stroke-width="1"') for i in range(5))
    sheet = R(-23, -15, 46, 30, 6, T['bg']) + G(cur, at(-10.5, 0.5)) + G(nxt, at(11.5, 1.5))
    return ms(d, R(-23, -15, 46, 30, 6, 'inherit'), sheet, 31, 29, -8)


def logo_fg():
    """Logo B foreground paths, read from the approved kit and never edited."""
    import re
    return ''.join(re.findall(r'<path [^>]*/>', open(LOGO_FG).read()))


def earned_icon(stack):
    """#69/#70 earned icons, 108 dp adaptive preview. Background Orchid 500 (kit) and the kit's
    foreground paths byte-identical at their own scale (re-fitted to a 27 dp radius). Decoration sits
    only around the mark: five reader tabs above its top edge; icon 2 also sits on a short stack."""
    d = Doc(108, 108, 'Earned app icon')
    d.add(R(0, 0, 108, 108, 0, O[500]))
    deco = ''
    if stack:
        for i, c in enumerate((CORAL, APRICOT, BUTTER)):
            o = 2.4 * (3 - i)
            deco += G(R(32, 32, 44, 44, 11, c), f'translate({o} {o}) rotate(-8 54 54)')
        deco += G(R(36, 35, 30, 38, 6, O[500]), 'rotate(-8 54 54)')   # behind the mark only, so its p stays Orchid
    deco += ''.join(G(R(39.5 + i * 6.6, 25, 5, 10, 1.6, c), 'rotate(-8 54 54)')
                    for i, c in enumerate((CORAL, SKY, IRIS, AQUA, APRICOT)))
    d.add(deco + logo_fg())
    return d




# ======================================================================
# BATCH 3 · P1 spots (FOLDER, FLAG, shelf row)
# ======================================================================
def shelf_row(books, gap_w=60, bookend=False, ribbon=None):
    """Row of upright books standing on y=0, left edge at x=0. None marks the gap.
    Returns (sil, content, row width, gap centre x)."""
    x, sil, cont, gap = 0, '', '', None
    for b in books:
        if b is None:
            gap = x + gap_w / 2
            if ribbon:                                                    # left behind where the book was
                cont += P(f'M{n(gap - 5)} -2V-30L{n(gap)} -24L{n(gap + 5)} -30V-2Z', ribbon)
                sil += R(gap - 7, -32, 14, 32, 2, 'inherit')
            if bookend:
                cont += R(gap - 28, -14, 56, 14, 3, IRIS) + R(gap - 28, -6, 56, 6, 3, sh(IRIS, 0.25))
                sil += R(gap - 28, -14, 56, 14, 3, 'inherit')
            x += gap_w
            continue
        w, h, c, lean = b
        tf = f'translate({n(x)} {n(-h)})'
        if lean:
            tf = f'rotate({lean} {n(x)} 0) ' + tf
        sil += G(R(0, 0, w, h, 4, 'inherit'), tf)
        cont += G(book(w, h, c), tf)
        x += w + 4
    return sil, cont, x - 4, gap


def flag(c=CORAL, w=40, h=18):
    """Sticky index flag pointing left (tip at x=-w/2): part sticky film, part solid."""
    pts = [(-w / 2, 0), (-w / 2 + 9, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2 + 9, h / 2)]
    s = poly(pts, c) + R(w / 2 - 12, -h / 2, 12, h, 0, sh(c, 0.18))
    return poly(pts, 'inherit').replace(' fill="inherit"', ''), s


def folder(w=150, h=104, c=SAND, page=None):
    """Manila folder, front view, centred on 0,0; optional page (svg, drawn between back and front).
    Corner radius scales with the folder so small ones stay folders, not bags."""
    k = min(9, w * 0.06)
    tab = R(-w / 2 + w * 0.08, -h / 2 - h * 0.12, w * 0.36, h * 0.2, k * 0.7, c)
    s = tab + R(-w / 2, -h / 2, w, h, k, sh(c, 0.12))
    s += page or ''
    s += R(-w / 2, -h / 2 + h * 0.17, w, h * 0.83, k, c) + R(w / 2 - w * 0.15, -h / 2 + h * 0.17, w * 0.15, h * 0.83, k, sh(c, 0.2))
    sil = R(-w / 2 + w * 0.08, -h / 2 - h * 0.12, w * 0.36, h * 0.2, k * 0.7, 'inherit') + R(-w / 2, -h / 2, w, h, k, 'inherit')
    return sil, s


def phone_empty(w, h, inner=''):
    """Phone, screen up, empty dark screen (optionally something on it)."""
    r = w * 0.2
    s = R(-w / 2, -h / 2, w, h, r, INK) + R(-w / 2 + 5, -h / 2 + 5, w - 10, h - 10, r - 4, N[800]) + inner
    s += R(-w * 0.14, h / 2 - 13, w * 0.28, 4, 2, N[500])
    return R(-w / 2, -h / 2, w, h, r, 'inherit'), s


def ring(cx, cy, r, w=3.6):
    return P(f'M{n(cx + r)} {n(cy)}A{r} {r} 0 1 1 {n(cx + r * math.cos(5.3))} {n(cy + r * math.sin(5.3))}',
             'none', f' stroke="{RING}" stroke-width="{w}" stroke-linecap="round"')


def s14_empty_saved():
    """#16 S14 Saved empty: a book with a bookmark. Witty detail: the bookmark is a sticky flag in your Butter."""
    d = base('Save resources from Explore.')
    fsil, fc = flag(BUTTER, 46, 20)
    bw, bh = 120, 140
    cover = R(-bw / 2, -bh / 2, bw, bh, 8, TEAL) + R(-bw / 2, -bh / 2, 18, bh, 6, sh(TEAL, 0.3))
    cover += R(-bw / 2 + 34, -bh / 2 + 30, bw - 58, 30, 5, N[50]) + R(-bw / 2 + 44, -bh / 2 + 40, 50, 6, 3, O[400])
    cover += R(bw / 2 - 8, -bh / 2 + 6, 8, bh - 12, 3, N[100])                            # page block edge
    fl = G(fc, at(bw / 2 - 30, -bh / 2 - 6, 90))
    sil = R(-bw / 2, -bh / 2, bw, bh, 8, 'inherit') + G(fsil, at(bw / 2 - 30, -bh / 2 - 6, 90))
    d.add(G(sticker(d, sil, fl + cover), at(136, 118, -9)))
    d.add(G(sticker(d, R(-11, -36, 22, 72, 6, 'inherit'), highlighter(72, 22, CORAL)), at(250, 128, 22)))
    return d


def s15_empty_downloads():
    """#18 S15 Downloads empty: your page sliding down into the phone, ready offline.
    Witty detail: the coffee ring got there first: it's already on the screen."""
    d = base('Downloads you make show up here, ready offline.')
    psil, pc = phone_empty(92, 150, ring(14, 34, 15))
    d.add(G(sticker(d, psil, pc), at(180, 110, 8)))
    nsil, nc, pw, ph = notes(0.62)
    d.add(G(sticker(d, nsil, nc, peel=(pw / 2, ph / 2, 6, 20)), at(104, 70, -16)))
    return d


def s12_first_document():
    """#22 S12 first document: the first scanned page stuck into a new notebook.
    Witty detail: the block of blank pages underneath has room for the whole term."""
    d = base('Added pages to your first document')
    sil, c = notebook(196, 110, CORAL)
    under = ''.join(R(-104 + i, -55 + 5 + i * 4, 208, 110, 9, N[50] if i % 2 else N[200]) for i in range(5, 0, -1))
    usil = R(-104, -50, 214, 130, 9, 'inherit')
    c2 = G(r1_notes(), 'translate(-92 -50) scale(0.66)')
    d.add(G(sticker(d, usil + sil, under + c + c2), at(150, 98, -7)))
    return d


def s20_camera_denied():
    """#24 S20 camera denied (assumed state): the privacy sticker pressed flat over the lens.
    Witty detail: the page beside it has its import corner turned up: another way in."""
    d = base('Camera is off. Import a PDF instead.')
    bsil, bc, (lx, ly), bs = phone_back(92, 164, CORAL)
    ps = bs * 0.54
    priv = sticker(d, R(-ps / 2, -ps / 2, ps, ps, ps * 0.3, 'inherit'), R(-ps / 2, -ps / 2, ps, ps, ps * 0.3, BUTTER),
                   b=4, off=(3, 4), shc=sh(CORAL, 0.45))
    d.add(G(sticker(d, bsil, bc + G(priv, at(lx, ly, -8))), at(208, 108, 12)))
    psil, pc, pw, ph = notes(0.82)
    d.add(G(sticker(d, psil, pc, peel=(pw / 2, ph / 2, 8, 30)), at(102, 112, -9)))
    return d


def s20_no_scanner():
    """#25 S20 no scanner: a folder feeding a page into the phone instead.
    Witty detail: the phone's shutter is a flat, unlit dot: no camera today, the folder does the job."""
    d = base('Scanning isn’t available on this phone. Import a PDF instead.')
    psil, pc = phone_empty(88, 156, C(0, 52, 13, WHITE) + C(0, 52, 9, T['empty']))
    d.add(G(sticker(d, psil, pc), at(216, 110, 9)))
    page = G(r1_notes(), 'translate(-40 -86) scale(0.7)')
    fsil, fc = folder(150, 104, SAND, page)
    d.add(G(sticker(d, fsil + R(-40, -86, 79, 60, 7, 'inherit'), fc), at(104, 128, -10)))
    return d


def s21_storage_full():
    """#26 S21 storage full: the phone stuffed, pages sticking out of its top.
    Witty detail: your notes page (coffee ring) sits safely on top: nothing was lost."""
    d = base('Your phone is full. Free up space and try again. Nothing was lost.')
    stuff_sil = stuff = ''
    for a, c in ((-16, N[50]), (2, mix(SKY, WHITE, 0.4)), (18, N[50])):
        stuff_sil += G(R(-26, -100, 52, 64, 5, 'inherit'), f'rotate({a} 0 -40)')
        stuff += G(R(-26, -100, 52, 64, 5, c) + L(-15, -88, 11, -88, 3, N[300]) + L(-15, -78, 5, -78, 3, N[300]),
                   f'rotate({a} 0 -40)')
    psil, pc = phone_empty(88, 124)
    d.add(G(sticker(d, stuff_sil + psil, stuff + pc), at(140, 124, -7)))
    nsil, nc, pw, ph = notes(0.5)
    d.add(G(sticker(d, nsil, nc), at(242, 80, 14)))
    return d


def s32_unavailable():
    """#34 S32 no longer available: a shelf with a gap and a bookend lying flat.
    Witty detail: the ribbon bookmark is still there, where the book stood."""
    d = base('This resource is no longer available.')
    sil, c, rw, gap = shelf_row([(32, 104, CORAL, 0), (38, 118, TEAL, 0), None, (34, 110, APRICOT, 0), (30, 96, NIGHT, 0)],
                                70, bookend=True, ribbon=CORAL)
    d.add(G(G(sticker(d, sil, c), f'translate({n(-rw / 2)} 0)'), at(156, 176, -7)))
    return d


def s41_in_review():
    """#40 S41 in review: a highlighter checking your page.
    Witty detail: it's got exactly halfway down: usually within 24 h."""
    d = base('In review. Usually within 24 h.')
    pw, ph = 132, 160
    sc = pw / 112
    marks = ''.join(R(11, y, 80, 12, 4, mix(BUTTER, WHITE, 0.2)) for y in (34, 66))
    cont = G(r1_notes() + marks, f'translate({n(-pw / 2)} {n(-ph / 2)}) scale({n(sc)} {n(ph / 142)})')
    d.add(G(sticker(d, R(-pw / 2, -ph / 2, pw, ph, 10, 'inherit'), cont), at(132, 110, -8)))
    d.add(G(sticker(d, R(-12, -42, 24, 84, 7, 'inherit'), highlighter(84, 24)), at(224, 116, 62)))
    return d


def s41_needs_fix():
    """#42 S41 needs a fix: a sticky flag pointing at the page's empty heading.
    Witty detail: the flag points at the exact missing line, nothing else is marked."""
    d = base('Needs a fix: add the course code, then publish again.')
    pw, ph = 132, 160
    sc = pw / 112
    blank = R(12, 16, 62, 13, 5, SKY) + R(13, 16, 60, 12, 6, mix(SKY, WHITE, 0.6), f' stroke="{sh(SKY, 0.35)}" stroke-width="1.6"')
    cont = G(r1_notes() + blank, f'translate({n(-pw / 2)} {n(-ph / 2)}) scale({n(sc)} {n(ph / 142)})')
    d.add(G(sticker(d, R(-pw / 2, -ph / 2, pw, ph, 10, 'inherit'), cont), at(140, 106, -8)))
    fsil, fc = flag(CORAL, 52, 22)
    d.add(G(sticker(d, fsil, fc), at(222, 56, -14)))
    return d


def past_paper(pw=118, ph=150):
    """A past-question paper (top-left 0,0): heading, four questions with answer bubbles."""
    s = R(0, 0, pw, ph, 9, N[50]) + R(14, 14, 64, 9, 4.5, NIGHT)
    for i in range(4):
        y = 40 + i * 26
        s += C(20, y + 3, 5, BUTTER if i == 1 else 'none').replace('fill="none"', f'fill="none" stroke="{O[400]}" stroke-width="2"') \
            if i != 1 else C(20, y + 3, 5.5, BUTTER)
        s += L(32, y, 32 + pw * (0.6 if i % 2 else 0.5), y, 3, N[300]) + L(32, y + 9, 32 + pw * 0.4, y + 9, 3, N[300])
    return s


def w01_hero():
    """#85 W01 preview page: the resource as a page, the uploader's Tag stuck on it.
    Witty detail: one answer bubble is already filled in: someone's been using it."""
    d = base('Shared by @tolu on Plix')
    pw, ph = 118, 146
    d.add(G(sticker(d, R(0, 0, pw, ph, 9, 'inherit'), past_paper(pw, ph)), at(60, 38, -8)))
    d.add(G(sticker(d, R(-8, -30, 16, 60, 5, 'inherit'), pencil(60, 16)), at(262, 64, 30)))
    t, w = tolu(50, 30, d)
    d.add(G(t, at(196, 158, -8)))
    return d


def w_404():
    """#87 web 404: a page torn out of a spiral notebook.
    Witty detail: the torn holes along its edge match the spiral it came from, right beside it."""
    d = base('Page not found')
    nb = R(-56, -78, 112, 156, 9, TEAL) + R(-56, -78, 112, 156, 9, TEAL) + R(30, -78, 26, 156, 9, sh(TEAL, 0.25))
    for i in range(7):
        y = -64 + i * 21
        nb += R(-64, y, 22, 8, 4, N[300]) + R(-64, y + 4, 22, 4, 2, N[400])
    nsil = R(-56, -78, 112, 156, 9, 'inherit') + R(-64, -66, 22, 140, 4, 'inherit')
    d.add(G(sticker(d, nsil, nb), at(92, 108, -8)))
    pw, ph = 104, 140
    zig = 'M0 0' + ''.join(f'L{6 if i % 2 else 0} {i * 10}' for i in range(1, 16)) + f'L0 {ph}'
    page = P(zig + f'H{pw - 9}Q{pw} {ph} {pw} {ph - 9}V9Q{pw} 0 {pw - 9} 0Z', N[50])
    for i in range(7):
        page += C(14, 8 + i * 21, 4, mix(O[100], N[50], 0.2))
    for i, ln in enumerate((62, 48, 70, 40, 58)):
        page += L(28, 30 + i * 18, 28 + ln, 30 + i * 18, 3, N[300])
    d.add(G(sticker(d, P(zig + f'H{pw - 9}Q{pw} {ph} {pw} {ph - 9}V9Q{pw} 0 {pw - 9} 0Z', 'inherit').replace(' fill="inherit"', ''),
                    page), at(176, 34, 10)))
    return d




# ======================================================================
# BATCH 4 · P1 cards and store (style.md → Card tier)
# ======================================================================
def rr(x, y, w, h, r):
    """Rounded-rect subpath (for even-odd cut-outs)."""
    return (f'M{n(x + r)} {n(y)}H{n(x + w - r)}A{n(r)} {n(r)} 0 0 1 {n(x + w)} {n(y + r)}V{n(y + h - r)}'
            f'A{n(r)} {n(r)} 0 0 1 {n(x + w - r)} {n(y + h)}H{n(x + r)}A{n(r)} {n(r)} 0 0 1 {n(x)} {n(y + h - r)}'
            f'V{n(y + r)}A{n(r)} {n(r)} 0 0 1 {n(x + r)} {n(y)}Z')


def card(fn, W, H, box, title=None):
    """Hero scene on a full-bleed ground: the scene's own backing is dropped, the rest scaled evenly
    to fit box = (x, y, w, h), centred in it."""
    src = fn()
    d = Doc(W, H, title or src.title)
    d.defs = src.defs
    d.add(R(0, 0, W, H, 0, T['bg']))
    bx, by, bw, bh = box
    k = min(bw / src.w, bh / src.h)
    x, y = bx + (bw - src.w * k) / 2, by + (bh - src.h * k) / 2
    d.add(G(''.join(src.parts[1:]), f'translate({n(x)} {n(y)}) scale({n(k)})'))
    return d


def t3_card_story():
    return card(t3_helped, 1080, 1920, (96, 680, 888, 900))


def t3_card_feed():
    return card(t3_helped, 1080, 1350, (72, 420, 936, 858))


def t4_card_story():
    return card(t4_top10, 1080, 1920, (96, 680, 888, 900))


def t4_card_feed():
    return card(t4_top10, 1080, 1350, (72, 420, 936, 858))


def w01_og():
    """#84 W01 Open Graph: the resource page with its uploader's Tag on the left; the right half
    is the template's live-text slot (title, size, pages)."""
    return card(w01_hero, 1200, 630, (36, 40, 568, 550), 'Shared by @tolu on Plix')


# ---- store screenshots: art layer around a device window cut out of the ground ----
WIN = (240, 500, 600, 1250, 60)   # style.md → Card tier: stickers may cross the bezel, never the screen


def store_base(title):
    d = Doc(1080, 1920, title)
    x, y, w, h, r = WIN
    d.add(P(rr(0, 0, 1080, 1920, 0.01) + rr(x, y, w, h, r), T['bg'], ' fill-rule="evenodd"'))
    d.add(P(rr(x - 24, y - 24, w + 48, h + 48, r + 24) + rr(x, y, w, h, r), INK, ' fill-rule="evenodd"'))
    return d


def big(d, sil, cont, x, y, a=0, k=3.0, **kw):
    d.add(G(sticker(d, sil, cont, **kw), f'translate({n(x)} {n(y)}) rotate({n(a)}) scale({k})'))


def store_01():
    """#89 One notebook. Everyone's notes: the coffee-ringed page crosses the frame's left edge."""
    d = store_base('One notebook. Everyone’s notes.')
    nsil, nc, pw, ph = notes(1.0)
    big(d, nsil, nc, 128, 1460, -9, 1.9)
    big(d, R(-12, -39, 24, 78, 7, 'inherit'), highlighter(78, 24), 960, 760, 24, 2.2)
    return d


def store_02():
    """#90 Add pages, not files: a stack of pages grows beside the phone, the new one on top."""
    d = store_base('Add pages, not files.')
    sil = c = ''
    for i, col in enumerate((mix(SKY, WHITE, 0.5), SKY)):
        o = i * 9
        sil += R(-40 - o, -50 + o, 80, 100, 8, 'inherit')
        c += R(-40 - o, -50 + o, 80, 100, 8, col)
    sil += R(-58, -32, 80, 100, 8, 'inherit')
    c += G(r1_notes(), 'translate(-58 -32) scale(0.714 0.704)')
    big(d, sil, c, 950, 1480, 8, 1.9)
    big(d, R(-8, -32, 16, 64, 5, 'inherit'), pencil(64, 16), 120, 760, -30, 2.4)
    return d


def store_03():
    """#91 Free to explore: a stack of books at the frame's corner, the magnifier opposite."""
    d = store_base('Free to explore. Free to download. No account.')
    big(d, C(0, 0, 50, 'inherit'), books_flat(50), 140, 1640, -8, 2.0)
    msil, mc = magnifier(22, 7, 40)
    big(d, msil, mc, 950, 660, -8, 2.2)
    return d


def store_04():
    """#92 People see your Tag, not your name: the Tag peeling off along the bottom of the frame."""
    d = store_base('People see your Tag, not your name.')
    w, h, r, body = tag_body(62, flat=True)
    big(d, R(-w / 2, -h / 2, w, h, r, 'inherit'), body, 560, 1836, -8, 2.5, peel=(w / 2, h / 2, r, 40))
    for x, y, c in ((120, 700, CORAL), (960, 820, AQUA), (110, 1120, IRIS), (970, 1240, APRICOT)):
        big(d, C(0, 0, 13, 'inherit'), C(0, 0, 13, c), x, y, 0, 2.6, b=4, off=(3, 4))
    return d


def store_05():
    """#93 Plix celebrates you, by name: tabbed pages fly out round the phone, the Tag at its foot."""
    d = store_base('Plix celebrates you, by name.')
    for a, tab, (x, y) in zip((-30, 26, -14, 18), (CORAL, SKY, AQUA, APRICOT),
                              ((124, 640), (958, 680), (118, 1080), (962, 1120))):
        psil, pc = r1_page(tab)
        big(d, psil, pc, x, y, a, 2.4)
    w, h, r, body = tag_body(62, flat=True)
    big(d, R(-w / 2, -h / 2, w, h, r, 'inherit'), body, 540, 1836, -8, 2.5, peel=(w / 2, h / 2, r, 40))
    return d


def store_feature():
    """#97 Feature graphic: Scan. Stack. Share. as three stickers: phone, page stack, Tag."""
    d = Doc(1024, 500, 'Scan. Stack. Share.')
    d.add(R(0, 0, 1024, 500, 0, T['bg']))
    k = 3.28
    inner = Doc(312, 152, '')
    inner.add(G(sticker(inner, R(-30, -54, 60, 108, 12, 'inherit'), phone(60, 108)), at(66, 78, -8)))
    sil = c = ''
    for i, col in enumerate((mix(SKY, WHITE, 0.5), SKY)):
        o = i * 7
        sil += R(-30 - o, -38 + o, 60, 76, 7, 'inherit')
        c += R(-30 - o, -38 + o, 60, 76, 7, col)
    c += G(r1_notes(), 'translate(-37 -31) scale(0.536)')
    inner.add(G(sticker(inner, sil, c), at(146, 76, 6)))
    w, h, r, body = tag_body(40, flat=True)
    inner.add(G(sticker(inner, R(-w / 2, -h / 2, w, h, r, 'inherit'), body, peel=(w / 2, h / 2, r, 24)), at(240, 80, -8)))
    d.defs = inner.defs
    d.add(G(''.join(inner.parts), f'translate({n((1024 - 312 * k) / 2)} 0) scale({k})'))
    return d




# ======================================================================
# BATCHES 5–8 · P2
# ======================================================================
def tag_slot(w, h):
    """An empty, Tag-shaped kiss-cut on the sheet."""
    return R(-w / 2 - 6, -h / 2 - 6, w + 12, h + 12, h * 0.32 + 6, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.8"')


def put_tag(d, x, y, a, h, c, e, hnd, peel=None):
    w, h, r, body = tag(h, c, e, hnd)
    d.add(G(sticker(d, R(-w / 2, -h / 2, w, h, r, 'inherit'), body, peel=(w / 2, h / 2, r, peel) if peel else None),
            at(x, y, a)))
    return w


def book_cover(bw=96, bh=120, c=TEAL):
    s = R(-bw / 2, -bh / 2, bw, bh, 7, c) + R(-bw / 2, -bh / 2, 14, bh, 5, sh(c, 0.3))
    s += R(-bw / 2 + 26, -bh / 2 + 22, bw - 44, 22, 4, N[50]) + R(bw / 2 - 7, -bh / 2 + 5, 7, bh - 10, 3, N[100])
    return R(-bw / 2, -bh / 2, bw, bh, 7, 'inherit'), s


def s02_studying():
    """#1 S02: three books, each with a sticky flag on top. Detail: one flag per pick, max three."""
    d = base('What are you studying?')
    x, sil, c = -66, '', ''
    for w, h, col, fl in ((38, 120, CORAL, BUTTER), (44, 132, TEAL, AQUA), (40, 112, APRICOT, IRIS)):
        sil += R(x, -h, w, h, 4, 'inherit') + R(x + w * 0.3, -h - 16, 12, 22, 2, 'inherit')
        c += R(x + w * 0.3, -h - 16, 12, 22, 2, fl) + G(book(w, h, col), f'translate({n(x)} {n(-h)})')
        x += w + 4
    d.add(G(sticker(d, sil, c), at(140, 184, -7)))
    d.add(G(sticker(d, R(-8, -32, 16, 64, 5, 'inherit'), pencil(64, 16)), at(252, 108, 26)))
    return d


def s03_looking_for():
    """#2 S03: a past-question paper, a notes page and a textbook, fanned like cards.
    Detail: the past-question paper already has a coffee ring."""
    d = base('What are you looking for?')
    bsil, bc = book_cover(92, 116, NIGHT)
    d.add(G(sticker(d, bsil, bc), at(226, 110, 14)))
    nsil, nc, pw, ph = notes(0.8)
    d.add(G(sticker(d, nsil, nc), at(158, 108, 3)))
    d.add(G(sticker(d, R(0, 0, 100, 128, 9, 'inherit'), past_paper(100, 128) + ring(72, 100, 13)), at(48, 40, -12)))
    return d


def s04_university():
    """#3 S04: a student ID on a lanyard clip. Detail: the photo square holds a 🌻 sticker, never a face."""
    d = base('Which university?')
    cw, ch = 176, 108
    c = R(-6, -ch / 2 - 50, 12, 38, 4, CORAL)                                   # lanyard
    c += R(-12, -ch / 2 - 18, 24, 22, 5, N[300]) + R(-6, -ch / 2 - 12, 12, 8, 3, N[500])
    c += R(-cw / 2, -ch / 2, cw, ch, 10, N[50]) + R(-cw / 2, -ch / 2, cw, 28, 10, TEAL) + R(-cw / 2, -ch / 2 + 18, cw, 10, 0, TEAL)
    c += R(-cw / 2 + 16, -ch / 2 + 40, 50, 58, 7, WHITE) + sunflower_flat(-cw / 2 + 41, -ch / 2 + 69, 18)
    for i, ln in enumerate((80, 60, 72)):
        c += L(-cw / 2 + 84, -ch / 2 + 50 + i * 16, -cw / 2 + 84 + ln, -ch / 2 + 50 + i * 16, 4, N[300])
    sil = R(-cw / 2, -ch / 2, cw, ch, 10, 'inherit') + R(-12, -ch / 2 - 50, 24, 56, 5, 'inherit')
    d.add(G(sticker(d, sil, c), at(156, 134, -8)))
    return d


def s06_tag_edit():
    """#9 S06 edit: the new Tag on the sheet, the old one's kiss-cut beside it.
    Detail: the handle stayed, the colour and emoji changed."""
    d = base('Edit your Tag')
    w, h, r, body = tag_body(48, flat=True)
    d.add(G(tag_slot(w, h), at(118, 70, -8)))
    put_tag(d, 180, 150, -8, 54, AQUA, emoji_moon, '@tolu', peel=34)
    return d


def not_permission_again():
    """#11 notification ask, second chance: the bell, the passed note in front."""
    d = base('Get told when someone sends you a file')
    bsil, bc = bell(56)
    d.add(G(sticker(d, bsil, bc), at(176, 124, -7)))
    nsil, nc, fy = folded_note(120, 74)
    d.add(G(sticker(d, nsil, nc + G(R(-14, -9, 28, 18, 6, BUTTER), at(0, fy + 2))), at(96, 148, -12)))
    return d


def s10_backup_offer():
    """#13 backup offer: your notes in a folder. Detail: an identical copy peeks out behind: ring and all."""
    d = base('Sign in to back up. Your documents stay private.')
    pages = G(r1_notes(), 'translate(-26 -96) scale(0.62)') + G(r1_notes(), 'translate(-50 -86) scale(0.62)')
    fsil, fc = folder(170, 112, SAND, pages)
    d.add(G(sticker(d, fsil + R(-50, -96, 94, 96, 7, 'inherit'), fc), at(152, 128, -8)))
    return d


def folder_t(w, h, c, tabc, page=''):
    sil, s_ = folder(w, h, c, page)
    return sil, s_.replace(f'fill="{c}"', f'fill="{tabc}"', 1)


def s11_empty_folder():
    """#15 S11 folder empty: an open folder, a page tilting in. Detail: the tab is the page's Butter."""
    d = base('Move documents here.')
    fsil, fc = folder_t(168, 104, SAND, BUTTER)
    d.add(G(sticker(d, fsil, fc), at(130, 128, -7)))
    nsil, nc, pw, ph = notes(0.6)
    d.add(G(sticker(d, nsil, nc, peel=(pw / 2, ph / 2, 6, 20)), at(226, 74, 22)))
    return d


def s30_fresher_shelf():
    """#30 Fresher shelf header (wide): a full row of books. Detail: one small new book leans on the others."""
    d = base('Fresher shelf', 312, 156)
    sil, c, rw, gap = shelf_row([(26, 92, CORAL, 0), (32, 104, TEAL, 0), (28, 96, IRIS, 0), (30, 100, APRICOT, 0),
                                 (26, 88, NIGHT, 0), (32, 102, AQUA, 0), (24, 62, BUTTER, -16)], 0)
    sil, c = G(sil, 'scale(0.86)'), G(c, 'scale(0.86)')
    rw *= 0.86
    d.add(G(G(sticker(d, sil, c), f'translate({n(-rw / 2)} 0)'), at(160, 118, -7)))
    return d


def s34_report_sent():
    """#36 S34 report sent: a page with a sticky flag on its edge, placed on a tray. Calm, not an alarm."""
    d = base('Thanks. We’ll take a look.')
    d.add(G(sticker(d, R(-110, -20, 220, 40, 10, 'inherit'), R(-110, -20, 220, 40, 10, TEAL) + R(-100, -20, 200, 12, 6, sh(TEAL, 0.3))),
            at(152, 168, -6)))
    fsil, fc = flag(CORAL, 40, 18)
    nsil, nc, pw, ph = notes(0.74)
    d.add(G(sticker(d, nsil + G(fsil, at(pw / 2 + 6, -ph / 2 + 30, 180)), G(fc, at(pw / 2 + 6, -ph / 2 + 30, 180)) + nc),
            at(144, 98, -10)))
    return d


def s40_duplicate():
    """#37 S40 duplicate: two identical pages. Detail: the same coffee ring on both."""
    d = base('Someone already shared this. View it.')
    for x, y, a in ((112, 108, -12), (194, 116, 9)):
        nsil, nc, pw, ph = notes(0.92)
        d.add(G(sticker(d, nsil, nc), at(x, y, a)))
    return d


def s41_removed():
    """#43 removed or not approved: the page slid back into a folder, private again. Calm, no red."""
    d = base('Removed. It didn’t meet our rules. See why.')
    fsil, fc = folder(172, 104, SAND, G(r1_notes(), 'translate(-36 -96) scale(0.62)'))
    d.add(G(sticker(d, fsil + R(-36, -96, 70, 90, 7, 'inherit'), fc), at(152, 130, -7)))
    return d


def s60_empty_publications():
    """#44 My publications empty: your Tag on an empty page with one blank tab slot. Detail: the slot is
    outlined in Butter, waiting for your first point."""
    d = base('Nothing published yet. Share what helped you.')
    pw, ph = 124, 148
    pc = R(26, -14, 18, 20, 3, N[50], f' stroke="{BUTTER}" stroke-width="2.4"') + R(0, 0, pw, ph, 10, N[50])
    pc += R(14, 18, 54, 9, 4.5, O[300]) + ''.join(L(16, 44 + i * 16, 16 + ln, 44 + i * 16, 3.4, N[200]) for i, ln in enumerate((70, 50, 62)))
    sil = R(0, 0, pw, ph, 10, 'inherit') + R(26, -14, 18, 20, 3, 'inherit')
    d.add(G(sticker(d, sil, pc), at(56, 46, -7)))
    t, w = tolu(50, 30, d)
    d.add(G(t, at(198, 160, -8)))
    return d


def s50_empty_month():
    """#49 S50 nothing yet this month: a fresh sheet of Tag-shaped kiss-cuts.
    Detail: only the top-left one is empty: its Tag is the first one peeled."""
    d = base('Be first this month.')
    for x, y in ((92, 66), (222, 66), (92, 150), (222, 150)):
        d.add(G(tag_slot(104, 36), at(x, y, -8)))
    for x, y in ((222, 66), (92, 150), (222, 150)):
        d.add(G(R(-52, -18, 104, 36, 12, mix(T['empty'], O[200], 0.35)), at(x, y, -8)))
    put_tag(d, 112, 84, -16, 40, CORAL, emoji_books, '@ade', peel=26)
    return d


def s51_points():
    """#50 S51 how points work: one page → five readers' tabs → one point.
    Detail: the five tabs are E1's five colours."""
    d = base('You earn a point when 5 people open something you shared.')
    psil, pc = r1_page(O[400], 64, 82)
    d.add(G(sticker(d, psil, pc), at(60, 118, -9)))
    tabs_sil = tabs = ''
    for i, c in enumerate((CORAL, SKY, IRIS, AQUA, APRICOT)):
        tabs_sil += R(-46 + i * 19, -12, 15, 24, 4, 'inherit')
        tabs += R(-46 + i * 19, -12, 15, 24, 4, c)
    d.add(G(sticker(d, tabs_sil, tabs), at(158, 116, 7)))
    rsil, rc = rank_sticker(28, '1')
    d.add(G(sticker(d, rsil, rc.replace(NIGHT, O[500])), at(256, 114, 10)))
    for x0 in (98, 210):
        d.add(S(f'M{x0} 158Q{x0 + 10} 172 {x0 + 22} 160', 3.2, O[400]))
    return d


def s61_empty():
    """#68 S61 public profile empty: a Tag on a clean sheet, no pages yet."""
    d = base('Nothing published yet.')
    put_tag(d, 156, 104, -8, 60, CORAL, emoji_books, '@ade')
    return d


def s63_deleted():
    """#72 S63 / W03 account deleted: a clean sheet with an empty Tag-shaped kiss-cut. Calm, no goodbye."""
    d = base('Your account is deleted.')
    w, h, r, body = tag_body(56, flat=True)
    d.add(G(tag_slot(w, h), at(156, 110, -8)))
    return d


def spot_tag_banner():
    """#63 Spotlight banner (wide): three Tags side by side on a strip of sheet."""
    d = base('Top contributors this month', 312, 156)
    put_tag(d, 74, 58, -8, 34, CORAL, emoji_books, '@ade')
    put_tag(d, 160, 104, 6, 34, AQUA, emoji_moon, '@mei')
    put_tag(d, 244, 56, -10, 34, APRICOT, emoji_bolt, '@sam')
    return d


def spotlight_scene():
    """Spotlight thank-you: @ade's Tag with the thank-you fan (E1 construction, someone else's Tag)."""
    d = base('Thank you, @ade. Top contributors this month.', 312, 280)
    px, py = 156, 170
    for a, tab in zip((-62, -31, 0, 31, 62), (BUTTER, SKY, IRIS, AQUA, APRICOT)):
        t = math.radians(a)
        sil, cont = r1_page(tab)
        d.add(G(sticker(d, sil, cont), at(px + 106 * math.sin(t), py - 104 * math.cos(t), a)))
    put_tag(d, px, py, -8, 74, CORAL, emoji_books, '@ade', peel=40)
    return d


def rank_scene():
    """Rank card: your Tag over a strip of seven point stickers. Detail: the strip has an eighth spot, empty."""
    d = base('You · #142 · 7 pts', 312, 280)
    strip = R(-130, -24, 260, 48, 12, N[50])
    for i in range(8):
        x = -112 + i * 32
        strip += C(x, 0, 11, O[500]) if i < 7 else C(x, 0, 11, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.6"')
    d.add(G(sticker(d, R(-130, -24, 260, 48, 12, 'inherit'), strip), at(156, 196, -6)))
    t, w = tolu(76, 40, d)
    d.add(G(t, at(156, 112, -8)))
    return d


def fresher_scene():
    """Resource / fresher card: a book row, the one you need tilted out towards you."""
    d = base('Somebody already shared it. Free, no account.', 312, 280)
    sil, c, rw, gap = shelf_row([(32, 120, CORAL, 0), (38, 134, TEAL, 0), (34, 124, IRIS, 0), None,
                                 (30, 112, NIGHT, 0), (36, 128, APRICOT, 0)], 48)
    d.add(G(G(sticker(d, sil, c), f'translate({n(-rw / 2)} 0)'), at(156, 236, -6)))
    bsil, bc = book_cover(84, 118, BUTTER)
    d.add(G(sticker(d, bsil, bc), at(166, 112, 16)))
    return d


def ldb_spotlight_card():
    return card(spotlight_scene, 1080, 1350, (72, 420, 936, 858))


def prf_rank_card():
    return card(rank_scene, 1080, 1350, (72, 420, 936, 858))


def res_card_fresher():
    return card(fresher_scene, 1080, 1350, (72, 420, 936, 858))


# ---- micro (P2) ----
def mic(title, sil, c, a=-8, x=32, y=32):
    return ms(micro(title), sil, c, x, y, a)


def m_plane_up():
    d = micro('Publish')
    top = [(22, 0), (-18, -14), (-11, 0)]
    bot = [(22, 0), (-11, 0), (-18, 14)]
    sil = poly(top, 'inherit').replace(' fill="inherit"', '') + poly(bot, 'inherit').replace(' fill="inherit"', '')
    d.add(G(sticker(d, sil, poly(top, SKY) + poly(bot, sh(SKY, 0.28)), b=4, off=(3, 4)), at(31, 33, -24)))
    return d


def m_folder():
    sil, c = folder(40, 28, SAND, R(-10, -22, 20, 18, 3, SKY))
    return mic('Back up', sil + R(-10, -22, 20, 18, 3, 'inherit'), c, -8, 32, 35)


def m_flag(col=CORAL, title='Report'):
    sil, c = flag(col, 44, 20)
    return mic(title, sil, c, -16)


def m_note(seal=BUTTER, title='Send', two=False):
    one = R(-19, -12, 38, 24, 4, SKY) + R(-19, -12, 38, 11, 4, mix(SKY, WHITE, 0.35)) + R(-19, -3, 38, 2, 0, sh(SKY, 0.22))
    one += R(-7, -6, 14, 9, 3, seal) if seal else R(-7, -6, 14, 9, 3, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.2"')
    sil = R(-19, -12, 38, 24, 4, 'inherit')
    if two:
        sil = G(sil, 'translate(4 -6)') + sil
        one = G(R(-19, -12, 38, 24, 4, mix(SKY, WHITE, 0.4)), 'translate(4 -6)') + one
        return mic(title, sil, one, -8, 31, 35)
    return mic(title, sil, one, -8)


def m_book_flag():
    s_ = R(-8, -24, 10, 14, 2, BUTTER) + R(-14, -16, 28, 38, 4, TEAL) + R(-14, -16, 7, 38, 3, sh(TEAL, 0.3))
    return mic('Finish your picks', R(-14, -16, 28, 38, 4, 'inherit') + R(-8, -24, 10, 14, 2, 'inherit'), s_, -10, 32, 34)


def m_flag_empty():
    sil, c = flag(N[200], 44, 20)
    return mic('No longer available', sil, c, -16)


def m_thick_book():
    s_ = R(-20, -18, 40, 36, 5, CORAL) + R(-20, 6, 40, 12, 3, N[50]) + R(-20, 14, 40, 4, 2, sh(CORAL, 0.3))
    return mic('Over 50 MB', R(-20, -18, 40, 36, 5, 'inherit'), s_, -8)


def m_clip_page():
    s_ = R(-14, -16, 28, 36, 4, N[50]) + R(-9, -22, 18, 10, 3, INK) + R(-5, -26, 10, 6, 2, N[400])
    return mic('Password-protected', R(-14, -16, 28, 36, 4, 'inherit') + R(-9, -26, 18, 14, 3, 'inherit'), s_, -8, 32, 34)


def m_crumpled():
    pts = [(-16, -14), (-4, -19), (6, -13), (17, -17), (14, -2), (19, 10), (6, 18), (-6, 14), (-18, 17), (-14, 2)]
    sil = poly(pts, 'inherit').replace(' fill="inherit"', '')
    c = poly(pts, N[50]) + poly([(6, -13), (17, -17), (14, -2), (19, 10), (6, 18), (1, 2)], N[200])
    return mic('Can’t open that file', sil, c, 0)


def m_phone_plane(title='Offline'):
    d = micro(title)
    sil = R(-12, -20, 24, 40, 6, 'inherit') + poly([(20, -14), (2, -22), (6, -14)], 'inherit').replace(' fill="inherit"', '')
    c = R(-12, -20, 24, 40, 6, INK) + R(-7, -13, 14, 20, 2, SKY)
    c += poly([(20, -14), (2, -22), (6, -14)], N[50]) + poly([(20, -14), (6, -14), (4, -8)], N[200])
    sil += poly([(20, -14), (6, -14), (4, -8)], 'inherit').replace(' fill="inherit"', '')
    return ms(d, sil, c, 30, 34, -8)


def m_half_download():
    s_ = R(-12, -12, 24, 34, 6, INK) + R(-8, -24, 16, 22, 2, SKY) + R(-7, -6, 14, 2, 1, N[800])
    return mic('Download stopped', R(-12, -12, 24, 34, 6, 'inherit') + R(-8, -24, 16, 22, 2, 'inherit'), s_, -8, 32, 34)


def m_plane_flat():
    s_ = poly([(-22, -3), (22, -6), (22, 6), (-22, 3)], SKY) + poly([(-22, 0), (22, 0), (22, 6), (-22, 3)], sh(SKY, 0.28))
    return mic('Try again tomorrow', poly([(-22, -3), (22, -6), (22, 6), (-22, 3)], 'inherit').replace(' fill="inherit"', ''), s_, -12)


def m_stack(k, tabs):
    d = micro('Milestone')
    sil = c = ''
    cols = (CORAL, SKY, IRIS, AQUA, APRICOT)
    for i in range(tabs):
        tx = -14 + i * 6
        sil += R(tx, -22 - (k - 1) * 2, 5, 10, 1.5, 'inherit')
        c += R(tx, -22 - (k - 1) * 2, 5, 10, 1.5, cols[i])
    for i in range(k):
        o = (k - 1 - i) * 2
        sil += R(-16, -16 - o, 32, 38, 4, 'inherit')
        c += R(-16, -16 - o, 32, 38, 4, N[50] if i % 2 == k % 2 else mix(SKY, WHITE, 0.45))
    return ms(d, sil, c, 32, 34, -8)


def m_blank_tag():
    s_ = R(-24, -11, 48, 22, 7, N[100]) + C(-13, 0, 8, WHITE)
    return mic('Guest', R(-24, -11, 48, 22, 7, 'inherit'), s_, -8)


def m_ribbon():
    s_ = P('M-8 -22H8V20L0 12L-8 20Z', CORAL) + P('M2 -22H8V20L2 14Z', sh(CORAL, 0.2))
    return mic('Saved', P('M-8 -22H8V20L0 12L-8 20Z', 'inherit').replace(' fill="inherit"', ''), s_, 12)


def m_folder_page():
    sil, c = folder(40, 28, SAND, G(R(-9, -26, 18, 22, 3, SKY), 'rotate(-12)'))
    return mic('Saved to my Library', sil + G(R(-9, -26, 18, 22, 3, 'inherit'), 'rotate(-12)'), c, -6, 32, 36)


def m_flag_page():
    fsil, fc = flag(CORAL, 26, 12)
    s_ = R(-14, -18, 28, 36, 4, N[50]) + G(fc, at(12, -8, 180))
    return mic('Request received', R(-14, -18, 28, 36, 4, 'inherit') + G(fsil, at(12, -8, 180)), s_, -8, 30, 33)


def store_06():
    """#94 Share what helped you: a paper plane leaves the frame."""
    d = store_base('Share what helped you.')
    psil, pc = plane(1.0)
    big(d, psil, pc, 930, 700, -28, 2.6)
    big(d, R(-8, -32, 16, 64, 5, 'inherit'), pencil(64, 16), 120, 1480, -24, 3.0)
    return d


def store_07():
    """#95 Thank you, @ade: Tags stuck round the frame."""
    d = store_base('Thank you, @ade. Top contributors this month.')
    for x, y, a, c, e, h_ in ((150, 720, -12, CORAL, emoji_books, '@ade'), (930, 1080, 10, AQUA, emoji_moon, '@mei'),
                              (150, 1480, -8, APRICOT, emoji_bolt, '@sam')):
        w, hh, r, body = tag(34, c, e, h_)
        big(d, R(-w / 2, -hh / 2, w, hh, r, 'inherit'), body, x, y, a, 2.7)
    return d


def store_08():
    """#96 Send to a handle: a passed note, sealed with a Tag, crossing the bezel."""
    d = store_base('Send to a handle')
    nsil, nc, fy = folded_note(120, 74)
    big(d, nsil, nc + G(R(-14, -9, 28, 18, 6, BUTTER), at(0, fy + 2)), 150, 1460, -14, 2.6)
    big(d, R(-8, -32, 16, 64, 5, 'inherit'), pencil(64, 16), 960, 760, 28, 3.0)
    return d




# ---- Fizz-thinking swaps (one object doing a clever thing) ----
def burst(r=40, k=12, f=O[300]):
    """Flat burst accent, celebration/attention moments only. No sparkle, no glow."""
    pts = [(r * (1 if i % 2 == 0 else 0.74) * math.cos(math.pi * i / k), r * (1 if i % 2 == 0 else 0.74) * math.sin(math.pi * i / k))
           for i in range(2 * k)]
    return poly(pts, f)


def m_hourglass(title='Try again tomorrow'):
    """Daily limit: an hourglass, the sand all run through: today's done, it turns over tomorrow."""
    glass = 'M-11 -17H11L2 0L11 17H-11L-2 0Z'
    c = P(glass, mix(SKY, WHITE, 0.3)) + P('M-9 17H9L3 9H-3Z', BUTTER) + P('M-1 0L1 0L0.6 9H-0.6Z', BUTTER)
    c += R(-16, -23, 32, 7, 3, NIGHT) + R(-16, 16, 32, 7, 3, NIGHT)
    sil = P(glass, 'inherit').replace(' fill="inherit"', '') + R(-16, -23, 32, 7, 3, 'inherit') + R(-16, 16, 32, 7, 3, 'inherit')
    return mic(title, sil, c, 8)


def m_mailbox():
    """Requests row: a mailbox, flag up, a note sticking out of the slot."""
    body = 'M-20 22V-4A14 14 0 0 1 -6 -18H8A14 14 0 0 1 22 -4V22Z'
    c = R(-6, -24, 18, 10, 3, SKY) + P(body, TEAL) + P('M8 -18A14 14 0 0 1 22 -4V22H12V-4A10 10 0 0 0 8 -18Z', sh(TEAL, 0.25))
    c += R(-14, -8, 18, 4, 2, sh(TEAL, 0.45)) + R(18, -16, 4, 18, 1.5, N[400]) + R(18, -16, 12, 8, 2, CORAL)
    sil = P(body, 'inherit').replace(' fill="inherit"', '') + R(-6, -24, 18, 10, 3, 'inherit') + R(18, -16, 12, 18, 2, 'inherit')
    return mic('Requests', sil, c, -6, 28, 35)


def m_too_thick():
    """Over 50 MB: a book too thick for the slot, jammed halfway."""
    c = R(-22, -4, 44, 10, 3, N[400]) + R(-12, -22, 24, 30, 4, CORAL) + R(-12, -22, 24, 8, 3, N[50]) + R(-22, 2, 44, 10, 3, N[300])
    sil = R(-22, -4, 44, 16, 3, 'inherit') + R(-12, -22, 24, 30, 4, 'inherit')
    return mic('Over 50 MB', sil, c, -8, 32, 36)


def m_stamp():
    """W02 received: a rubber stamp mid-press, its Orchid mark already on the page."""
    c = R(-17, 4, 34, 18, 4, N[50]) + C(0, 13, 6, 'none').replace('fill="none"', f'fill="none" stroke="{O[500]}" stroke-width="2.6"')
    c += R(-10, -6, 20, 8, 2, NIGHT) + R(-4, -18, 8, 13, 3, COCOA) + C(0, -20, 6, COCOA)
    sil = R(-17, 4, 34, 18, 4, 'inherit') + R(-10, -6, 20, 10, 2, 'inherit') + C(0, -20, 6, 'inherit') + R(-4, -18, 8, 13, 3, 'inherit')
    return mic('Request received', sil, c, -10, 32, 33)




# ======================================================================
# POLISH ROUND · dedupe and real moments (PM review of all 91)
# ======================================================================
def wire(d_, w, c, b=7):
    """A bent-wire object (paper clip): content stroke + matching die-cut silhouette."""
    sil = f'<path d="{d_}" fill="none" stroke-width="{n(w + 2 * b)}" stroke-linecap="round" stroke-linejoin="round"/>'
    return sil, S(d_, w, c)


CLIP = 'M-5 14V-16A7 7 0 0 1 9 -16V20A11 11 0 0 1 -13 20V-20'
CLIP_OPEN = 'M-5 14V-16A7 7 0 0 1 9 -16V20A11 11 0 0 1 -13 20V-4L-26 -18'


def s20_camera_denied_v2():
    """#24 camera denied: the lens cap is on, and its cord is tied round the folder's tab.
    Witty detail: the camera's shut, so the folder's open: import is the way in."""
    d = base('Camera is off. Import a PDF instead.')
    fsil, fc = folder(170, 112, SAND, G(r1_notes(), 'translate(-46 -100) scale(0.66)'))
    d.add(G(sticker(d, fsil + R(-46, -100, 74, 94, 7, 'inherit'), fc), at(124, 132, -8)))
    cap = C(0, 0, 30, INK) + C(0, 0, 23, N[800]) + C(0, 0, 14, INK) + C(-8, -8, 4, N[500])
    d.add(G(sticker(d, C(0, 0, 30, 'inherit'), cap), at(240, 76, 0 + 12)))
    d.add(S('M216 92C190 112 170 70 104 64', 3.2, N[400]))
    return d


def not_permission_again_v2():
    """#11 notification ask, second chance (first open of Shared with me): a shop-door bell above a mail slot,
    a note halfway through. Witty detail: the bell only rings when something comes through the slot."""
    d = base('Get told when someone sends you a file')
    gold = mix(BUTTER, APRICOT, 0.35)
    bell_ = R(-34, -44, 50, 9, 4, COCOA) + R(-4, -38, 6, 14, 2, COCOA)
    bell_ += P('M-18 4Q-18 -26 0 -26Q18 -26 18 4L24 12H-24Z', gold) + P('M4 -25Q18 -24 18 4L24 12H8Q12 -6 4 -25Z', sh(gold, 0.2))
    bell_ += C(0, 18, 6, NIGHT)
    bsil = R(-34, -44, 50, 9, 4, 'inherit') + R(-4, -38, 6, 14, 2, 'inherit') + P('M-18 4Q-18 -26 0 -26Q18 -26 18 4L24 12H-24Z', 'inherit') + C(0, 18, 6, 'inherit')
    d.add(G(sticker(d, bsil, bell_), at(232, 70, 10)))
    plate = R(-84, -30, 168, 60, 12, N[300]) + R(-64, -7, 128, 14, 7, INK)
    note = R(-34, -52, 68, 50, 5, SKY) + R(-34, -52, 68, 18, 5, mix(SKY, WHITE, 0.35)) + R(-10, -48, 20, 12, 4, BUTTER)
    plate += note + R(-64, 0, 128, 7, 3.5, sh(N[300], 0.3))
    psil = R(-84, -30, 168, 60, 12, 'inherit') + R(-34, -52, 68, 50, 5, 'inherit')
    d.add(G(sticker(d, psil, plate), at(124, 140, -7)))
    return d


def m_jar():
    """s42 send limit: a jar of folded notes, lid screwed on until tomorrow."""
    c = R(-17, -14, 34, 36, 8, mix(SKY, WHITE, 0.55))
    for x, y, a, col in ((-7, 12, -14, SKY), (6, 10, 12, BUTTER), (-2, 2, 4, N[50]), (7, -3, -10, SKY)):
        c += G(R(-6, -4, 12, 8, 2, col), at(x, y, a))
    c += R(-19, -22, 38, 10, 3, CORAL) + R(-19, -15, 38, 3, 1.5, sh(CORAL, 0.3))
    sil = R(-17, -14, 34, 36, 8, 'inherit') + R(-19, -22, 38, 10, 3, 'inherit')
    return mic('You’ve reached today’s sending limit', sil, c, -6, 32, 34)


def m_plane_clipped():
    """s42 offline: the paper plane is held down by a binder clip on its tail: grounded until you're back online."""
    top = [(22, 0), (-18, -14), (-11, 0)]
    bot = [(22, 0), (-11, 0), (-18, 14)]
    sil = poly(top, 'inherit').replace(' fill="inherit"', '') + poly(bot, 'inherit').replace(' fill="inherit"', '') + R(-22, -8, 12, 16, 3, 'inherit')
    c = poly(top, SKY) + poly(bot, sh(SKY, 0.28)) + R(-22, -7, 12, 14, 3, INK) + R(-24, -12, 4, 8, 1.5, N[400])
    return mic('Sending needs a connection', sil, c, -14, 34, 32)


def m_part_highlight():
    """s32 download failed: the highlight stopped at 40 %, the highlighter resting where it stopped.
    Partial progress is kept."""
    c = R(-15, -19, 30, 38, 4, N[50]) + R(-15, -6, 12, 10, 2, BUTTER)
    hl = G(R(-4, -14, 8, 20, 2, BUTTER) + poly([(-4, -14), (4, -14), (2, -19), (-2, -19)], INK), at(-1, 3, 30))
    sil = R(-15, -19, 30, 38, 4, 'inherit') + G(R(-4, -19, 8, 25, 2, 'inherit'), at(-1, 3, 30))
    return mic('Download stopped', sil, c + hl, -8)


def s32_unavailable_v2():
    """#34 S32 no longer available: an empty punched sleeve.
    Witty detail: the page is gone, but its coffee ring stayed on the plastic."""
    d = base('This resource is no longer available.')
    pw, ph = 126, 150
    c = R(0, 0, pw, ph, 8, mix(SKY, WHITE, 0.6)) + R(0, 0, 18, ph, 6, N[50])
    c += ''.join(C(9, 30 + i * 50, 5, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.4"') for i in range(3))
    c += R(18, 0, pw - 18, 10, 4, mix(SKY, WHITE, 0.35)) + ring(pw - 40, ph - 46, 20, 4)
    c += P(f'M{pw - 30} 18L{pw - 10} 18L{pw - 10} 70Z', mix(SKY, WHITE, 0.75))                # one flat sheen facet
    d.add(G(sticker(d, R(0, 0, pw, ph, 8, 'inherit'), c), at(82, 40, -8)))
    d.add(G(sticker(d, R(-12, -39, 24, 78, 7, 'inherit'), highlighter(78, 24, CORAL)), at(254, 120, 24)))
    return d


def w01_unavailable_v2():
    """#86 W01 hidden or removed: a chain of paper clips, the last link bent open.
    Witty detail: the link literally broke."""
    d = base('This resource is no longer available.')
    for (x, y, a, col, path) in ((86, 100, -38, CORAL, CLIP), (150, 110, 30, AQUA, CLIP), (222, 106, -30, APRICOT, CLIP_OPEN)):
        sil, c = wire(path, 6, col)
        d.add(G(sticker(d, sil, c), f'translate({x} {y}) rotate({a}) scale(2.1)'))
    return d


def s03_looking_for_v2():
    """#2 S03 what are you looking for: a ring binder with four dividers, one per kind of material.
    Witty detail: one divider is already pulled out: the one you'll pick."""
    d = base('What are you looking for?')
    bw, bh = 150, 150
    c = R(-bw / 2, -bh / 2, bw, bh, 9, TEAL) + R(-bw / 2, -bh / 2, 20, bh, 7, sh(TEAL, 0.3))
    c += R(-bw / 2 + 26, -bh / 2 + 8, bw - 34, bh - 16, 6, N[50])
    sil = R(-bw / 2, -bh / 2, bw, bh, 9, 'inherit')
    for i, (col, out) in enumerate(((CORAL, 0), (BUTTER, 22), (AQUA, 0), (APRICOT, 0))):
        y = -bh / 2 + 18 + i * 32
        x = bw / 2 - 10 + out
        tab = R(x, y, 26, 24, 5, col)
        c = tab + c if not out else c + tab
        sil += R(x, y, 26, 24, 5, 'inherit')
    for i, ln in enumerate((64, 48, 70, 40)):
        c += L(-bw / 2 + 40, -bh / 2 + 30 + i * 22, -bw / 2 + 40 + ln, -bh / 2 + 30 + i * 22, 3.4, N[300])
    d.add(G(sticker(d, sil, c), at(140, 112, -8)))
    d.add(G(sticker(d, R(-8, -32, 16, 64, 5, 'inherit'), pencil(64, 16)), at(262, 96, 30)))
    return d


def s63_deleted_v2():
    """#72 S63/W03 deleted: the Tag's kiss-cut is empty and an eraser sits beside it.
    Witty detail: the only trace left is a few eraser crumbs. Calm, no goodbye."""
    d = base('Your account is deleted.')
    w, h, r, body = tag_body(52, flat=True)
    d.add(G(tag_slot(w, h), at(132, 100, -8)))
    crumb = mix(CORAL, WHITE, 0.35)
    for x, y, a in ((176, 140, 20), (188, 154, -30), (168, 160, 50), (196, 134, 10)):
        d.add(G(R(-4, -2.5, 8, 5, 2.5, crumb), at(x, y, a)))
    er = R(-36, -17, 72, 34, 7, crumb) + R(-6, -17, 42, 34, 7, SKY) + R(-6, -17, 10, 34, 0, SKY) + R(24, -17, 12, 34, 6, sh(SKY, 0.2))
    d.add(G(sticker(d, R(-36, -17, 72, 34, 7, 'inherit'), er), f'translate(228 160) rotate(-16) scale(1.3)'))
    return d


def s06_tag_edit_v2():
    """#9 S06 edit: the new Tag stuck right over the old one.
    Witty detail: the old 🌻 still peeks out underneath. Same handle, new look."""
    d = base('Edit your Tag')
    w, h, r, body = tag_body(50, flat=True)
    d.add(G(sticker(d, R(-w / 2, -h / 2, w, h, r, 'inherit'), body), at(124, 92, -16)))
    put_tag(d, 182, 132, -8, 54, AQUA, emoji_moon, '@tolu', peel=34)
    return d


def s61_empty_v2():
    """#68 S61 nothing published yet: an open ring binder, the Tag stuck on its cover as the label.
    Witty detail: the rings are open and there's nothing in them yet."""
    d = base('Nothing published yet.')
    cw, ch = 112, 140
    c = R(-cw - 4, -ch / 2, cw, ch, 9, TEAL) + R(4, -ch / 2, cw, ch, 9, TEAL) + R(-6, -ch / 2 + 4, 12, ch - 8, 4, sh(TEAL, 0.35))
    c += R(16, -ch / 2 + 10, cw - 24, ch - 20, 6, sh(TEAL, 0.18))
    for y in (-44, 0, 44):
        c += P(f'M14 {y + 8}A12 12 0 1 1 34 {y + 4}', 'none', f' stroke="{N[300]}" stroke-width="5" stroke-linecap="round"')
    d.add(G(sticker(d, R(-cw - 4, -ch / 2, 2 * cw + 8, ch, 9, 'inherit'), c), at(156, 106, -7)))
    put_tag(d, 104, 112, -8, 34, CORAL, emoji_books, '@ade')
    return d


def m_boat():
    """s22 corrupt or unsupported: the page has been folded into a paper boat: it isn't a page any more."""
    hull = [(-22, 4), (22, 4), (14, 16), (-14, 16)]
    sail = [(-12, 4), (12, 4), (0, -20)]
    c = poly(hull, SKY) + poly(sail, mix(SKY, WHITE, 0.45)) + poly([(0, -20), (12, 4), (0, 4)], sh(SKY, 0.15))
    sil = poly(hull, 'inherit').replace(' fill="inherit"', '') + poly(sail, 'inherit').replace(' fill="inherit"', '')
    return mic('We can’t open that file', sil, c, -8, 32, 34)


def m_point():
    """Contributor mark: a point sticker, outlined numeral 1, with an index-tab notch."""
    rsil, rc = rank_sticker(18, '1')
    return mic('Contributor', rsil + R(-5, -24, 10, 9, 2, 'inherit'), R(-5, -24, 10, 9, 2, BUTTER) + rc.replace(NIGHT, O[500]), -8)


def m_flag_scrap():
    """s14 removed row: the sticky flag is still stuck, holding only a torn scrap of the page."""
    scrap = 'M-16 -10H10V4L6 8L2 3L-3 9L-8 3L-12 8L-16 4Z'
    fsil, fc = flag(CORAL, 26, 12)
    c = P(scrap, N[50]) + G(fc, at(6, -12, 0))
    sil = P(scrap, 'inherit').replace(' fill="inherit"', '') + G(fsil, at(6, -12, 0))
    return mic('No longer available', sil, c, -12, 31, 34)




# ---- final fixes: guest card and milestone ladder ----
def m_guest_slot():
    """s60 guest card: a sticker sheet with an empty, Tag-shaped kiss-cut, a pencil already resting
    on its handle line: your name goes here."""
    sheet = R(-26, -15, 52, 30, 6, T['bg'])
    sheet += R(-21, -8, 42, 16, 6, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.2"')
    sheet += C(-14, 0, 5, WHITE) + R(-6, 2, 20, 2.4, 1.2, O[300])
    pen = G(R(-2.5, -14, 5, 18, 1.5, APRICOT) + poly([(-2.5, 4), (2.5, 4), (0, 9)], SAND) + R(-2.5, -17, 5, 4, 1.5, CORAL), at(16, -8, 40))
    sil = R(-26, -15, 52, 30, 6, 'inherit') + G(R(-2.5, -17, 5, 26, 1.5, 'inherit'), at(16, -8, 40))
    return mic('Your Tag goes here', sil, sheet + pen, -8, 31, 34)


def m_mile_10():
    """10: a neat squared stack, one tab."""
    c = R(-15, -22, 6, 9, 1.5, CORAL)
    for i, col in enumerate((mix(SKY, WHITE, 0.4), N[50], SKY)):
        c += R(-16, -16 + i * 3, 32, 34, 4, col)
    sil = R(-16, -16, 32, 40, 4, 'inherit') + R(-15, -22, 6, 9, 1.5, 'inherit')
    return mic('Helped 10', sil, c, -8, 32, 30)


def m_mile_50():
    """50: the stack is thick enough to need a binder clip."""
    c = R(-15, -20, 6, 9, 1.5, CORAL) + R(-6, -20, 6, 9, 1.5, SKY)
    for i in range(5):
        c += R(-17, -14 + i * 2.2, 34, 30, 4, N[50] if i % 2 else mix(SKY, WHITE, 0.4))
    c += R(-9, -19, 18, 10, 2, INK) + P('M-6 -19L-8 -25H8L6 -19', 'none').replace('fill="none"', f'fill="none" stroke="{N[400]}" stroke-width="2"')
    sil = R(-17, -14, 34, 39, 4, 'inherit') + R(-15, -21, 30, 12, 2, 'inherit') + R(-10, -26, 20, 8, 2, 'inherit')
    return mic('Helped 50', sil, c, -8, 32, 32)


def m_mile_100():
    """100: it's become a ring binder, three tabs out of its edge."""
    c = ''.join(R(14, -16 + i * 9, 8, 7, 2, col) for i, col in enumerate((CORAL, SKY, IRIS)))
    c += R(-18, -20, 34, 42, 5, TEAL) + R(-18, -20, 8, 42, 4, sh(TEAL, 0.3))
    c += ''.join(C(-14, -12 + i * 12, 2.6, N[300]) for i in range(3)) + R(-5, -10, 16, 8, 2, N[50])
    sil = R(-18, -20, 34, 42, 5, 'inherit') + R(14, -16, 8, 25, 2, 'inherit')
    return mic('Helped 100', sil, c, -8, 30, 32)


def m_mile_500():
    """500: a whole shelf section, and the middle volume has your Tag on its spine."""
    c = R(-22, -16, 11, 36, 2.5, CORAL) + R(-10, -22, 13, 42, 2.5, BUTTER) + R(4, -14, 10, 34, 2.5, TEAL) + R(15, -18, 9, 38, 2.5, IRIS)
    c += C(-3.5, -12, 4, WHITE) + R(-7, -2, 7, 12, 1.5, sh(BUTTER, 0.25))
    c += R(-25, 20, 52, 5, 2, COCOA)
    sil = R(-22, -22, 46, 42, 3, 'inherit') + R(-25, 20, 52, 5, 2, 'inherit')
    return mic('Helped 500', sil, c, -7, 29, 31)


BATCH1 = (('s10-empty-library', s10_empty_library), ('s31-no-results', s31_no_results),
          ('s30-offline', s30_offline), ('s41-queued', s41_queued),
          ('s20-camera-ask', s20_camera_ask), ('s41-live', s41_live))

BATCH2 = (('s06-tag-peel', s06_tag_peel), ('t3-helped', t3_helped), ('t4-top10', t4_top10),
          ('s50-guest', s50_guest), ('s17-request', s17_request), ('s16-empty-shared', s16_empty_shared),
          ('not-permission', not_permission), ('t1-pages-added', t1_pages_added),
          ('prf-contributor-mark', m_point), ('toast-ready-offline', toast_ready_offline),
          ('toast-queued', toast_queued), ('toast-sent', toast_sent), ('s62-icon-slot', icon_slot),
          ('s62-icon-earned-1', lambda: earned_icon(False)), ('s62-icon-earned-2', lambda: earned_icon(True)))

BATCH3 = (('s14-empty-saved', s14_empty_saved), ('s15-empty-downloads', s15_empty_downloads),
          ('s12-first-document', s12_first_document), ('s20-camera-denied', s20_camera_denied_v2),
          ('s20-no-scanner', s20_no_scanner), ('s21-storage-full', s21_storage_full),
          ('s32-unavailable', s32_unavailable_v2), ('w01-unavailable', w01_unavailable_v2),
          ('s41-in-review', s41_in_review), ('s41-needs-fix', s41_needs_fix),
          ('w01-hero', w01_hero), ('w-404', w_404))

BATCH4 = (('t3-card-story', t3_card_story), ('t3-card-feed', t3_card_feed),
          ('t4-card-story', t4_card_story), ('t4-card-feed', t4_card_feed), ('w01-og', w01_og),
          ('store-01-hero-frame', store_01), ('store-02-scan-frame', store_02), ('store-03-explore-frame', store_03),
          ('store-04-tag-frame', store_04), ('store-05-helped-frame', store_05), ('store-feature', store_feature))

BATCH5 = (('s02-studying', s02_studying), ('s03-looking-for', s03_looking_for_v2), ('s04-university', s04_university),
          ('s05-reason-publish', m_plane_up), ('s05-reason-backup', m_folder), ('s05-reason-report', m_flag),
          ('s05-reason-send', m_note), ('s06-tag-edit', s06_tag_edit_v2), ('not-permission-again', not_permission_again_v2),
          ('s30-finish-picks', m_book_flag), ('s10-backup-offer', s10_backup_offer), ('s11-empty-folder', s11_empty_folder),
          ('s14-removed-row', m_flag_scrap), ('s16-requests-row', m_mailbox))
BATCH6 = (('s22-too-big', m_too_thick), ('s22-password', m_clip_page), ('s22-corrupt', m_boat),
          ('s30-fresher-shelf', s30_fresher_shelf), ('s30-offline-banner', lambda: m_phone_plane('Offline')),
          ('s32-download-failed', m_part_highlight), ('s34-report-sent', s34_report_sent), ('s40-duplicate', s40_duplicate),
          ('s40-limit', m_hourglass), ('s41-removed', s41_removed), ('s60-empty-publications', s60_empty_publications),
          ('s42-no-match', lambda: m_note(None, 'No one with that handle')), ('s42-limit', m_jar),
          ('s42-offline', m_plane_clipped), ('s50-empty-month', s50_empty_month))
BATCH7 = (('s51-points', s51_points), ('prf-milestone-10', m_mile_10), ('prf-milestone-50', m_mile_50),
          ('prf-milestone-100', m_mile_100), ('prf-milestone-500', m_mile_500),
          ('ldb-spotlight-banner', spot_tag_banner), ('ldb-spotlight-card', ldb_spotlight_card), ('prf-rank-card', prf_rank_card),
          ('res-card-fresher', res_card_fresher), ('s60-guest-card', m_guest_slot), ('s61-empty', s61_empty_v2), ('s63-deleted', s63_deleted_v2))
BATCH8 = (('toast-saved', m_ribbon), ('toast-saved-library', m_folder_page), ('w02-received', m_stamp),
          ('store-06-share-frame', store_06), ('store-07-top-frame', store_07), ('store-08-send-frame', store_08))

def write(name, svg):
    p = os.path.join(OUT, name + '.svg')
    with open(p, 'w') as f:
        f.write(svg)
    kb = len(svg.encode()) / 1024
    bad = [k for k in ('<text', 'Gradient', 'filter', 'opacity') if k in svg]
    print(f'{name:28s} {kb:5.1f} KB' + (f'  BANNED: {bad}' if bad else '') + ('  OVER 30 KB' if kb > 30 else ''))


BATCH9 = (('t4-rank-hero', t4_rank_hero),)   # made for 04.01 V3 (2026-11-04)


# ======================================================================
# BATCH 10 · -slot variants (2026-11-06): no baked handle, a Tag slot for the live chip
# ======================================================================
# The screens show the signed-in person's Tag, so any art with "@tolu" (or another handle) baked in
# contradicts them. Each -slot piece is the original scene with its Tag sticker swapped for an empty,
# Tag-shaped kiss-cut (the set's "your Tag goes here" mark, as on s50-guest and s63). The app lays the
# live Tag sticker (DS .px-tag-sticker, chip 28 dp tall x scale, -8 deg) centred on the slot.
# The kiss-cut is drawn at SLOT_W x the Tag height, narrower than the shortest real chip, so the
# live chip always covers it; bare, it still reads as an empty spot. Originals are untouched.
# Slot geometry lands in svg/slots.json (master units, in % and in dp at the master width).
SLOT_W = 1.8          # kiss-cut width / Tag height. A 3-letter handle chip is ~1.86 h wide
CHIP_H = 28           # DS --plix-tag-chip-height (dp): chip scale = slot height / 28
SLOTS = {}            # name -> spec, filled as pieces are built


def live_slot(h):
    """The empty Tag slot: a Tag-proportioned kiss-cut (radius 0.32 h), Orchid 50 / dark Orchid 800."""
    w = h * SLOT_W
    return R(-w / 2, -h / 2, w, h, h * 0.32, T['empty'], f' stroke="{T["cut"]}" stroke-width="1.8"')


def drop_tag(d, cx, cy, h, a=-8, mark=True):
    """Swap the scene's last part (its Tag sticker) for the slot. Drops the Tag's peel clipPath too."""
    tag_part = d.parts.pop()
    if 'clip-path="url(#' in tag_part:
        cid = tag_part.split('clip-path="url(#', 1)[1].split(')', 1)[0]
        d.defs = [x for x in d.defs if f'id="{cid}"' not in x]
    if mark:
        d.add(G(live_slot(h), at(cx, cy, a)))
    return d


def spec(name, fw, fh, cx, cy, h, a=-8, kind='kiss-cut', x0=16, x1=None):
    """max_chip_width: widest chip that stays inside the art (backing inset 8 + 8 air, or the card's art box);
    a longer handle steps the chip scale down (the T4 long-handle rule)."""
    x1 = fw - 16 if x1 is None else x1
    SLOTS[name] = dict(frame=[fw, fh], centre=[round(cx, 1), round(cy, 1)],
                       max_chip_width=round(2 * min(cx - x0, x1 - cx), 1),
                       centre_pct=[round(100 * cx / fw, 2), round(100 * cy / fh, 2)],
                       tag_height=round(h, 1), tag_height_pct_of_width=round(100 * h / fw, 2),
                       chip_scale_at_master=round(h / CHIP_H, 3), tilt_deg=a, mark=kind,
                       kiss_cut=[round(h * SLOT_W, 1), round(h, 1)] if kind == 'kiss-cut' else None)


def slotted(name, fn, cx, cy, h, a=-8, title=None):
    """A -slot piece from a scene whose last part is its Tag."""
    def make():
        d = drop_tag(fn(), cx, cy, h, a)
        if title:
            d.title = title
        spec(name, d.w, d.h, cx, cy, h, a)
        return d
    return make


def slotted_card(name, src_name, scene, W_, H_, box, title=None):
    """A -slot card: the slot scene through card(), with its slot mapped into card pixels."""
    def make():
        d = card(scene, W_, H_, box, title)
        s = SLOTS[src_name]
        sw, sh_ = s['frame']
        bx, by, bw, bh = box
        k = min(bw / sw, bh / sh_)
        x, y = bx + (bw - sw * k) / 2, by + (bh - sh_ * k) / 2
        spec(name, W_, H_, x + s['centre'][0] * k, y + s['centre'][1] * k, s['tag_height'] * k, s['tilt_deg'], s['mark'], bx, bx + bw)
        if s['mark'] == 'kiss-cut':
            SLOTS[name]['kiss_cut'] = [round(v * k, 1) for v in s['kiss_cut']]
        return d
    return make


def t4_rank_hero_slot():
    """t4 has its slot already (#98 t4-rank-hero: a flat burst where the chip lands, no "10")."""
    d = t4_rank_hero()
    spec('t4-rank-hero', d.w, d.h, 150, 134, 70, -8, 'burst')
    return d


# Positions are the original Tag's centre, height and tilt in each scene (see each function above).
t3_helped_slot = slotted('t3-helped-slot', t3_helped, 156, 170, 76)
s60_slot = slotted('s60-empty-publications-slot', s60_empty_publications, 198, 160, 50)
s41_live_slot = slotted('s41-live-slot', s41_live, 196, 160, 54)
rank_scene_slot = slotted('rank-scene-slot', rank_scene, 156, 112, 76)
s17_slot = slotted('s17-request-slot', s17_request, 150, 118 + folded_note(196, 122)[2] + 4, 48,
                   title='Someone wants to send you a file')
s61_slot = slotted('s61-empty-slot', s61_empty_v2, 104, 112, 34)
w01_hero_slot = slotted('w01-hero-slot', w01_hero, 196, 158, 50, title='Shared on Plix')
spotlight_slot = slotted('spotlight-scene-slot', spotlight_scene, 156, 170, 74, title='Thank you. Top contributors this month.')

BATCH10 = (('t3-helped-slot', t3_helped_slot),
           ('t3-card-story-slot', slotted_card('t3-card-story-slot', 't3-helped-slot', t3_helped_slot, 1080, 1920, (96, 680, 888, 900))),
           ('t3-card-feed-slot', slotted_card('t3-card-feed-slot', 't3-helped-slot', t3_helped_slot, 1080, 1350, (72, 420, 936, 858))),
           ('t4-card-story-slot', slotted_card('t4-card-story-slot', 't4-rank-hero', t4_rank_hero_slot, 1080, 1920, (96, 680, 888, 900))),
           ('t4-card-feed-slot', slotted_card('t4-card-feed-slot', 't4-rank-hero', t4_rank_hero_slot, 1080, 1350, (72, 420, 936, 858))),
           ('s60-empty-publications-slot', s60_slot),
           ('s41-live-slot', s41_live_slot),
           ('prf-rank-card-slot', slotted_card('prf-rank-card-slot', 'rank-scene-slot', rank_scene_slot, 1080, 1350, (72, 420, 936, 858))),
           ('s17-request-slot', s17_slot),
           ('s61-empty-slot', s61_slot),
           ('w01-hero-slot', w01_hero_slot),
           ('ldb-spotlight-card-slot', slotted_card('ldb-spotlight-card-slot', 'spotlight-scene-slot', spotlight_slot, 1080, 1350, (72, 420, 936, 858))),
           ('w01-og-slot', slotted_card('w01-og-slot', 'w01-hero-slot', w01_hero_slot, 1200, 630, (36, 40, 568, 550), 'Shared on Plix')))


def write_slots():
    import json
    path = os.path.join(OUT, 'slots.json')
    keep = json.load(open(path))['slots'] if os.path.exists(path) else {}     # a partial build keeps the rest
    keep.update({k: v for k, v in SLOTS.items() if k.endswith('-slot') and '-scene-' not in k})
    keep = dict(sorted(keep.items()))
    doc = {'_about': 'Tag slots in the -slot art (05b). Units are the SVG viewBox: for app art 1 unit = 1 dp at the '
                     'master width (frame[0]); scale everything by rendered_width / frame[0]. Cards are in px. '
                     'Lay the live Tag sticker centred on `centre` (or `centre_pct`), rotated tilt_deg, at chip '
                     'height `tag_height` (DS chip 28 dp x chip_scale). kiss_cut = the drawn slot [w, h]; the chip '
                     'is always wider, so it covers it.', 'slots': keep}
    with open(path, 'w') as f:
        json.dump(doc, f, indent=1)


BATCHES = BATCH1 + BATCH2 + BATCH3 + BATCH4 + BATCH5 + BATCH6 + BATCH7 + BATCH8 + BATCH9 + BATCH10
ONLY = sys.argv[1:]

if __name__ == '__main__':
    if ONLY:
        BATCHES = tuple(b for b in BATCHES if b[0] in ONLY)
    os.makedirs(OUT, exist_ok=True)
    light = dict(T)
    for name, fn in BATCHES:
        write(name, fn().svg())
    T.update(B.THEME_DARK)
    for name, fn in BATCHES:
        write(name + '-dark', fn().svg())
    T.update(light)
    if any(k.endswith('-slot') for k in SLOTS):
        write_slots()

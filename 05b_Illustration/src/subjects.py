"""Plix subject stickers (S02 "What are you studying?" tiles). Sticker book v1, micro tier.

Run from Plix/:  python3 05b_Illustration/src/subjects.py [slugs...]
Writes 05b_Illustration/svg/subjects/<slug>.svg and <slug>-dark.svg.

One object per subject, built with set.py's micro helper (`mic`: 64 master, cut edge 4, shadow (3, 4),
no backing), so every subject shares the stroke, cut edge, palette and top-left light of the 05b set.
Nothing from build.py or set.py is copied; this file only adds the subject objects.
Rules for this family (SUBJECT in inventory.md):
- one readable object per subject, shown at 40-44 dp on a white tile
- Tag colours only, paper N50 / cream, ink N900, metal N300/N400; Iris, Sky and Night only small or as glass
- tilt ±7..±32 (style.md props range, never 0; long thin objects lean more), shading on the right, no text: `</>` is drawn as strokes
- no faces, hands, people, masks, red crosses or currency signs
- no clear object -> the generic book in the subject's field hue (GENERIC below)
"""
import os, re, sys, math

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import set as K  # noqa: E402  (imports routes/src/build.py itself)
from set import mic, T  # noqa: E402
from build import (R, C, P, S, E, G, at, n, poly, mix, sh, O, N, BUTTER, APRICOT, CORAL, AQUA, SKY,  # noqa: E402
                   IRIS, SAND, TEAL, NIGHT, COCOA, INK, WHITE, THEME_DARK)

OUT = os.path.abspath(os.path.join(HERE, '..', 'svg', 'subjects'))
GLASS = mix(SKY, WHITE, 0.3)        # same glass as the s40 hourglass
CREAM = mix(SAND, WHITE, 0.55)      # bone, enamel, old paper: never pure white on a white cut edge
METAL, METAL_D = N[300], N[400]


def X(svg):
    """Content -> silhouette: every fill becomes 'inherit' (sticker() strips it and paints the cut)."""
    return re.sub(r'fill="#[0-9A-Fa-f]{6}"', 'fill="inherit"', svg)


def ws(d, w, c, b=4):
    """A stroked part (tubing, wire, handle): content stroke + its die-cut silhouette."""
    sil = f'<path d="{d}" fill="none" stroke-width="{n(w + 2 * b)}" stroke-linecap="round" stroke-linejoin="round"/>'
    return sil, S(d, w, c)


# ---------------------------------------------------------------- the objects
def laptop():
    """Computer Science: a laptop, </> on its screen."""
    lid = R(-19, -19, 38, 26, 4, INK)
    c = lid + R(-15, -15, 30, 18, 2, TEAL)
    c += S('M-6 -10L-10 -6L-6 -2', 2.6, BUTTER) + S('M2 -11L-2 -1', 2.6, BUTTER) + S('M6 -10L10 -6L6 -2', 2.6, BUTTER)
    base = P('M-24 8H24L21 15H-21Z', METAL)
    c += base + P('M10 8H24L21 15H8Z', METAL_D) + R(-6, 8, 12, 2.6, 1.3, METAL_D)
    return X(lid + base), c


def stethoscope():
    """Medicine and Surgery: a stethoscope."""
    s1, c1 = ws('M-13 -19V-5A9 9 0 0 0 5 -5V-19', 4.2, TEAL)
    s2, c2 = ws('M-4 4C-4 16 6 20 13 12', 4.2, TEAL)
    tips = C(-13, -20, 3.4, METAL_D) + C(5, -20, 3.4, METAL_D)
    head = C(14, 9, 8, METAL) + C(14, 9, 5, AQUA) + P('M14 1A8 8 0 0 1 14 17A8 8 0 0 0 14 1Z', METAL_D)
    return s1 + s2 + X(tips + C(14, 9, 8, '#000000')), c1 + c2 + tips + head


def scales():
    """Law: scales of justice."""
    pan_l = P('M-26 0A9 9 0 0 0 -8 0Z', BUTTER)
    pan_r = P('M8 0A9 9 0 0 0 26 0Z', BUTTER)
    strings = S('M-17 -13L-24 0M-17 -13L-10 0M17 -13L10 0M17 -13L24 0', 1.8, sh(BUTTER, 0.35))
    post = R(-2.5, -17, 5, 34, 2, COCOA) + R(-21, -16, 42, 5, 2.5, COCOA) + R(-11, 15, 22, 6, 3, COCOA) + C(0, -19, 4, BUTTER)
    sil = X(post + pan_l + pan_r) + poly([(-17, -14), (-26, 0), (-8, 0)], 'inherit') + poly([(17, -14), (8, 0), (26, 0)], 'inherit')
    return sil, post + strings + pan_l + pan_r + P('M-12 0H-8A9 9 0 0 1 -13 8Z', sh(BUTTER, 0.2)) + P('M22 0H26A9 9 0 0 1 21 8Z', sh(BUTTER, 0.2))


def chart_coin():
    """Economics: a rising chart with a coin."""
    card = R(-21, -21, 36, 36, 5, N[50])
    c = card + R(-15, 4, 6, 8, 1.5, AQUA) + R(-6, -3, 6, 15, 1.5, AQUA) + R(3, -10, 6, 22, 1.5, AQUA)
    c += S('M-16 -6L-7 -12L1 -9L10 -17', 3, TEAL) + P('M5 -19L12 -19L11 -12Z', TEAL)
    coin = C(13, 12, 10, BUTTER)
    c += coin + C(13, 12, 6.4, sh(BUTTER, 0.18)) + C(13, 12, 4, BUTTER)
    return X(card + coin), c


def calculator():
    """Accounting: a calculator."""
    body = R(-15, -21, 30, 42, 6, TEAL)
    c = body + R(9, -21, 6, 42, 3, sh(TEAL, 0.25)) + R(-11, -17, 22, 10, 2, AQUA)
    for i in range(3):
        for j in range(3):
            c += R(-11 + j * 8, -3 + i * 7, 6, 5, 1.5, APRICOT if (i, j) == (2, 2) else N[50])
    return X(body), c


def plaster():
    """Nursing: a sticking plaster."""
    strip = R(-25, -8, 50, 16, 8, SAND)
    pad = R(-8, -6, 16, 12, 2.5, CREAM)
    c = strip + R(-25, 2, 50, 6, 3, sh(SAND, 0.18)) + pad
    c += ''.join(C(x, y, 1.1, sh(SAND, 0.3)) for x in (-18, -14) for y in (-3, 2)) + ''.join(C(x, y, 1.1, sh(SAND, 0.3)) for x in (14, 18) for y in (-3, 2))
    return X(strip), c


def capsule():
    """Pharmacy: a capsule."""
    body = R(-23, -9, 46, 18, 9, CORAL)
    c = body + P('M0 -9H14A9 9 0 0 1 14 9H0Z', BUTTER)
    c += P('M-23 2H23A9 9 0 0 1 14 9H-14A9 9 0 0 1 -23 2Z', sh(CORAL, 0.2))
    c += P('M0 2H23A9 9 0 0 1 14 9H0Z', sh(BUTTER, 0.2)) + R(-16, -5, 10, 3, 1.5, mix(CORAL, WHITE, 0.4))
    return X(body), c


def flask_molecule():
    """Biochemistry: a conical flask with a molecule (a six-ring) in the liquid."""
    glass = P('M-5 -16H5V-8L18 15A4 4 0 0 1 14 20H-14A4 4 0 0 1 -18 15L-5 -8Z', GLASS)
    liquid = P('M-10.5 2H10.5L18 15A4 4 0 0 1 14 20H-14A4 4 0 0 1 -18 15Z', AQUA)
    rim = R(-8, -21, 16, 6, 3, METAL)
    hexd = 'M' + 'L'.join(f'{n(1 + 5 * math.cos(math.radians(30 + 60 * i)))} {n(11 + 5 * math.sin(math.radians(30 + 60 * i)))}' for i in range(6)) + 'Z'
    c = glass + liquid + P('M10.5 2L18 15A4 4 0 0 1 14 20H8Z', sh(AQUA, 0.2)) + rim
    c += S(hexd, 2.4, TEAL) + S('M5.3 8.5L10 6', 2.4, TEAL)
    return X(glass + rim), c


def microphone():
    """Mass Communication: a studio mic."""
    head = R(-9, -24, 18, 26, 9, INK)
    c = head + R(3, -24, 6, 26, 3, N[700]) + R(-9, -8, 18, 4, 0, CORAL)
    c += S('M-4 -18H4M-5 -13H5', 2, N[600])
    s1, c1 = ws('M-13 -6V-2A13 13 0 0 0 13 -2V-6', 3.2, METAL_D)
    stand = R(-2, 10, 4, 8, 1.5, METAL_D) + R(-11, 17, 22, 5, 2.5, METAL_D)
    return X(head + stand) + s1, c1 + c + stand


def gear():
    """Mechanical Engineering: a gear."""
    pts = []
    for i in range(8):
        a = i * 45
        for da, r in ((-22.5 + 6, 15), (-9, 21), (9, 21), (22.5 - 6, 15)):
            t = math.radians(a + da)
            pts.append((r * math.cos(t), r * math.sin(t)))
    g = poly(pts, APRICOT)
    c = g + C(0, 0, 15, APRICOT) + P('M0 -15A15 15 0 0 1 0 15Z', sh(APRICOT, 0.18)) + C(0, 0, 6.5, N[50])
    return X(g + C(0, 0, 15, APRICOT)), c


def tractor():
    """Agricultural and Bioresources Engineering: a tractor."""
    body = R(-21, -4, 30, 13, 3, CORAL) + R(0, -20, 16, 22, 3, CORAL)
    c = R(-16, -13, 3.4, 10, 1.5, N[600]) + body + R(3, -17, 10, 9, 2, SKY)
    rear, front = C(10, 10, 11, INK), C(-15, 13, 7, INK)
    c += rear + C(10, 10, 4.5, METAL) + front + C(-15, 13, 2.8, METAL)
    return X(body + rear + front + R(-16, -13, 3.4, 10, 1.5, N[600])), c


def coin_sprout():
    """Agricultural Economics: a seedling growing out of a stack of coins."""
    coins = ''
    for i in range(3):
        y = 16 - i * 7
        coins += R(-14, y - 4, 28, 9, 4.5, BUTTER) + R(-14, y + 1, 28, 4, 2, sh(BUTTER, 0.2))
    leaf_l = P('M0 -6C-4 -16 -14 -18 -18 -14C-14 -6 -6 -4 0 -6Z', AQUA)
    leaf_r = P('M0 -9C4 -19 14 -21 18 -17C14 -9 6 -7 0 -9Z', TEAL)
    stem = R(-1.5, -10, 3, 12, 1.5, TEAL)
    return X(coins + leaf_l + leaf_r + stem), stem + leaf_l + leaf_r + coins


def watering_can():
    """Agricultural Economics and Extension Services: a watering can (tending what grows)."""
    body = P('M-15 -4A6 6 0 0 1 -9 -10H3A6 6 0 0 1 9 -4V16A4 4 0 0 1 5 20H-11A4 4 0 0 1 -15 16Z', TEAL)
    spout = poly([(5, 12), (18, -9), (22, -6), (9, 18)], TEAL)
    rose = G(R(-6, -3, 12, 6, 2.5, sh(TEAL, 0.25)), at(20.5, -9, 32))
    s1, c1 = ws('M-15 -2C-24 -2 -24 13 -15 13', 3.6, sh(TEAL, 0.25))
    c = c1 + spout + rose + body + P('M3 -10A6 6 0 0 1 9 -4V16A4 4 0 0 1 5 20H3Z', sh(TEAL, 0.22)) + R(-11, 3, 12, 5, 2.5, AQUA)
    return s1 + X(body + spout + rose), c


def bone():
    """Anatomy: a bone."""
    shapes = R(-15, -5.5, 30, 11, 5.5, CREAM) + C(-16.5, -6, 6.6, CREAM) + C(-16.5, 6, 6.6, CREAM) + C(16.5, -6, 6.6, CREAM) + C(16.5, 6, 6.6, CREAM)
    c = shapes + R(-15, 1.5, 30, 4, 2, sh(CREAM, 0.18)) + C(16.5, 6, 4.4, sh(CREAM, 0.18))
    return X(shapes), c


def set_square():
    """Architecture: a set square with a pencil-drawn scale."""
    tri = poly([(-20, 20), (22, 20), (-20, -22)], APRICOT)
    hole = poly([(-13, 13), (4, 13), (-13, -4)], N[50])
    c = tri + poly([(-20, 14), (16, 14), (22, 20), (-20, 20)], sh(APRICOT, 0.2)) + hole
    c += S('M-14 20V16M-6 20V17M2 20V16M10 20V17', 1.8, INK)
    return X(tri), c


def bank_card():
    """Banking and Finance: a bank card."""
    card = R(-23, -15, 46, 30, 5, TEAL)
    c = card + R(-23, -9, 46, 6, 0, sh(TEAL, 0.3)) + R(-17, 1, 10, 8, 2, BUTTER)
    c += C(11, 8, 4.4, CORAL) + C(16, 8, 4.4, APRICOT) + R(-17, 11, 16, 2.4, 1.2, AQUA)
    return X(card), c


def potted_plant():
    """Botany: a potted plant."""
    pot = P('M-11 4H11L8 21H-8Z', APRICOT)
    rim = R(-13, 1, 26, 6, 3, sh(APRICOT, 0.15))
    leaves = E(-8, -8, 5.5, 12, AQUA, -38) + E(8, -10, 5.5, 12, TEAL, 38) + E(0, -14, 5.5, 12, AQUA, 0)
    c = leaves + pot + P('M4 4H11L8 21H3Z', sh(APRICOT, 0.2)) + rim
    return X(leaves + pot + rim), c


def briefcase():
    """Business Administration: a briefcase."""
    s1, c1 = ws('M-6 -10V-14A2 2 0 0 1 -4 -16H4A2 2 0 0 1 6 -14V-10', 3.6, sh(COCOA, 0.2))
    body = R(-21, -10, 42, 29, 5, COCOA)
    c = c1 + body + R(-21, -1, 42, 4, 0, sh(COCOA, 0.25)) + R(-4, -3, 8, 7, 2, BUTTER)
    return s1 + X(body), c


def valve():
    """Chemical Engineering: a pipe with a valve wheel."""
    pipe = R(-25, 6, 50, 11, 3, TEAL)
    c = pipe + R(-25, 12, 50, 5, 2, sh(TEAL, 0.25)) + R(-10, 3, 5, 17, 2, sh(TEAL, 0.35)) + R(5, 3, 5, 17, 2, sh(TEAL, 0.35))
    c += R(-1.8, -6, 3.6, 12, 1.5, METAL_D)
    ring = f'<circle cx="0" cy="-11" r="9" fill="none" stroke="{CORAL}" stroke-width="3.6"/>'
    c += ring + S('M-6.4 -17.4L6.4 -4.6M6.4 -17.4L-6.4 -4.6', 2.4, CORAL) + C(0, -11, 2.8, sh(CORAL, 0.25))
    return X(pipe + R(-10, 3, 20, 17, 2, '#000000') + C(0, -11, 10.8, '#000000')), c


def beaker():
    """Chemistry: a beaker, mid-reaction."""
    glass = P('M-14 -16H14V16A4 4 0 0 1 10 20H-10A4 4 0 0 1 -14 16Z', GLASS)
    c = glass + P('M-14 0H14V16A4 4 0 0 1 10 20H-10A4 4 0 0 1 -14 16Z', CORAL) + P('M8 0H14V16A4 4 0 0 1 10 20H8Z', sh(CORAL, 0.2))
    c += C(-4, 9, 2.6, mix(CORAL, WHITE, 0.45)) + C(3, 4, 1.8, mix(CORAL, WHITE, 0.45)) + C(-1, -5, 2.2, GLASS)
    c += R(-18, -20, 36, 5, 2.5, METAL) + S('M8 -10H12M8 -4H12', 1.8, METAL_D)
    return X(glass + R(-18, -20, 36, 5, 2.5, METAL)), c


def hard_hat():
    """Civil Engineering: a hard hat."""
    dome = P('M-19 9A19 19 0 0 1 19 9Z', BUTTER)
    brim = R(-24, 5, 48, 9, 4.5, sh(BUTTER, 0.12))
    c = dome + P('M6 9A19 19 0 0 0 5 -9.3A19 19 0 0 1 19 9Z', sh(BUTTER, 0.15)) + R(-3.5, -11, 7, 20, 3.5, sh(BUTTER, 0.2)) + brim
    return X(dome + brim), c


def microchip():
    """Computer Engineering: a microchip."""
    body = R(-14, -14, 28, 28, 4, INK)
    pins = ''
    for k in (-8, 0, 8):
        pins += R(k - 1.8, -20, 3.6, 7, 1.5, METAL) + R(k - 1.8, 13, 3.6, 7, 1.5, METAL)
        pins += R(-20, k - 1.8, 7, 3.6, 1.5, METAL) + R(13, k - 1.8, 7, 3.6, 1.5, METAL)
    c = pins + body + R(-7, -7, 14, 14, 2.5, BUTTER) + C(-9, -9, 1.6, N[600])
    return X(pins + body), c


def tooth():
    """Dentistry: a tooth."""
    d = 'M-14 -12C-14 -21 -5 -22 0 -18C5 -22 14 -21 14 -12C14 -5 11 1 10 8C9 16 7 21 4 21C1 21 2 9 0 9C-2 9 -1 21 -4 21C-7 21 -9 16 -10 8C-11 1 -14 -5 -14 -12Z'
    t = P(d, CREAM)
    c = t + P('M7 -20C11 -19 14 -16 14 -12C14 -5 11 1 10 8C9 16 7 21 4 21C6 14 8 4 8 -4C8 -12 8 -17 7 -20Z', sh(CREAM, 0.18))
    return X(t), c


def tree():
    """Ecology: a tree on its patch of ground."""
    crown = C(-7, -3, 9.5, AQUA) + C(7, -3, 9.5, AQUA) + C(0, -12, 11, AQUA)
    c = R(-3, 2, 6, 15, 2, COCOA) + crown + P('M7 -12.5A9.5 9.5 0 0 1 7 6.5A10 10 0 0 0 7 -12.5Z', sh(AQUA, 0.2))
    ground = R(-17, 15, 34, 6, 3, TEAL)
    return X(crown + R(-3, 2, 6, 15, 2, COCOA) + ground), c + ground


def chalkboard():
    """Economics Education: a chalkboard with a rising chart."""
    frame = R(-24, -18, 48, 34, 5, SAND)
    c = frame + R(-20, -14, 40, 26, 3, TEAL) + R(-24, 12, 48, 4, 2, sh(SAND, 0.2))
    c += S('M-14 6L-6 -1L1 3L12 -8', 2.6, N[50]) + P('M7 -10L14 -10L13 -3Z', N[50])
    c += R(6, 15, 9, 3, 1.5, N[50])
    return X(frame + R(6, 15, 9, 3, 1.5, N[50])), c


def bulb():
    """Electrical and Electronics Engineering: a light bulb."""
    glass = P('M-14 -7A14 14 0 1 1 7 5L6 9H-6L-7 5A14 14 0 0 1 -14 -7Z', BUTTER)
    c = glass + P('M2 -21A14 14 0 0 1 7 5L6 9H2Z', sh(BUTTER, 0.15)) + S('M-4 6V-4L-2 -7L0 -4L2 -7L4 -4V6', 1.8, APRICOT)
    base = R(-7, 9, 14, 10, 3, METAL) + R(-3, 19, 6, 4, 2, INK)
    c += base + S('M-6 12.5H6M-6 15.5H6', 1.6, METAL_D)
    return X(glass + base), c


def plug():
    """Electrical Engineering: a plug and its cord."""
    s1, c1 = ws('M0 14C0 22 12 23 16 16', 4, INK)
    prongs = R(-8, -21, 4.5, 12, 1.5, METAL) + R(3.5, -21, 4.5, 12, 1.5, METAL)
    body = R(-13, -11, 26, 26, 7, APRICOT)
    c = c1 + prongs + body + R(5, -11, 8, 26, 4, sh(APRICOT, 0.2)) + R(-6, 3, 12, 3, 1.5, sh(APRICOT, 0.3))
    return s1 + X(prongs + body), c


def quill_pot():
    """English: a quill in an inkpot."""
    feather = P('M0 4C-1 -8 6 -19 18 -22C16 -11 10 -2 0 4Z', APRICOT)
    c = feather + P('M0 4C7 -2 13 -9 18 -22C15 -12 8 -3 0 4Z', sh(APRICOT, 0.18)) + S('M1 2L15 -18', 1.6, sh(APRICOT, 0.35))
    pot = R(-14, 3, 26, 18, 6, INK) + R(-8, -1, 14, 6, 2, N[700])
    c = c + pot + R(-10, 9, 18, 7, 2, SKY)
    return X(feather + pot), c


def house():
    """Estate Management: a house."""
    roof = poly([(-23, -2), (0, -22), (23, -2)], CORAL)
    wall = R(-17, -5, 34, 26, 3, SAND)
    c = wall + R(9, -5, 8, 26, 2, sh(SAND, 0.18)) + roof + R(-4, 9, 9, 12, 2, COCOA) + R(-13, 1, 7, 7, 1.5, SKY)
    return X(roof + wall), c


def globe():
    """Geography: a globe on its stand."""
    ball = C(-2, -5, 15, TEAL)
    land = P('M-12 -12C-8 -16 -2 -14 -2 -10C-2 -6 -8 -6 -8 -2C-8 2 -12 2 -14 -2C-15 -6 -14 -10 -12 -12Z', AQUA)
    land += P('M2 -16C6 -18 10 -14 9 -10C8 -7 4 -8 3 -11Z', AQUA) + P('M0 2C4 0 8 2 7 6C6 9 2 9 1 6Z', AQUA)
    s1, c1 = ws('M10 -16A16 16 0 0 1 -10 9', 3, METAL_D)
    stand = R(-2, 9, 3.6, 9, 1.5, METAL_D) + R(-10, 16, 20, 5, 2.5, COCOA)
    return X(ball + stand) + s1, ball + land + P('M8 -16A15 15 0 0 1 3 9A16 16 0 0 0 8 -16Z', sh(TEAL, 0.25)) + c1 + stand


def crystals():
    """Geology: a crystal cluster on a rock."""
    rock = P('M-20 20C-22 12 -16 6 -8 7C0 3 12 4 18 10C22 14 21 20 18 20Z', SAND)
    big = poly([(-4, 8), (-5, -14), (1, -22), (7, -14), (6, 8)], AQUA)
    left = poly([(-14, 10), (-17, -4), (-13, -9), (-8, -4), (-6, 9)], AQUA)
    right = poly([(7, 9), (10, -4), (15, -7), (18, -2), (14, 10)], AQUA)
    c = left + poly([(-11, -6), (-8, -4), (-6, 9), (-10, 9)], sh(AQUA, 0.2))
    c += right + poly([(14, -6), (18, -2), (14, 10), (12, 9)], sh(AQUA, 0.2))
    c += big + poly([(1, -22), (7, -14), (6, 8), (1, 8), (1, -14)], sh(AQUA, 0.2)) + rock + P('M8 6C12 6 16 8 18 10C21 13 21 18 18 20H10Z', sh(SAND, 0.18))
    return X(rock + big + left + right), c


def scroll():
    """History and International Studies: a scroll with a wax seal."""
    paper = R(-15, -15, 30, 30, 2, CREAM)
    rolls = R(-19, -21, 38, 8, 4, SAND) + R(-19, 13, 38, 8, 4, SAND)
    c = paper + S('M-10 -7H10M-10 -2H10M-10 3H4', 2.4, sh(CREAM, 0.3)) + rolls
    c += R(-19, 17, 38, 4, 2, sh(SAND, 0.2)) + R(-19, -17, 38, 4, 2, sh(SAND, 0.2)) + C(9, 10, 5, CORAL)
    return X(paper + rolls), c


def saucepan():
    """Home Economics: a saucepan with its lid on."""
    pot = R(-16, -6, 32, 24, 5, CORAL)
    lid = R(-19, -11, 38, 6, 3, sh(CORAL, 0.15))
    knob = R(-4, -17, 8, 7, 2.5, INK)
    handles = R(-24, -1, 9, 5, 2.5, INK) + R(15, -1, 9, 5, 2.5, INK)
    c = handles + pot + R(8, -6, 8, 24, 4, sh(CORAL, 0.2)) + lid + knob
    return X(pot + lid + knob + handles), c


def factory():
    """Industrial Chemistry: a factory with a striped chimney."""
    hall = P('M-22 20V-2L-12 -10V-2L-2 -10V-2L8 -10V20Z', APRICOT)
    chim = R(10, -22, 9, 42, 2, METAL)
    c = chim + R(10, -14, 9, 4, 0, CORAL) + R(10, -6, 9, 4, 0, CORAL) + hall + R(2, -2, 6, 22, 0, sh(APRICOT, 0.2))
    c += ''.join(R(x, 4, 5, 6, 1.5, SKY) for x in (-18, -10, -2))
    return X(hall + chim), c


def protractor():
    """Mathematics: a protractor."""
    half = P('M-23 10A23 23 0 0 1 23 10Z', BUTTER)
    c = half + R(-23, 7, 46, 6, 2, sh(BUTTER, 0.18)) + P('M-9 10A9 9 0 0 1 9 10Z', N[50])
    for a in range(15, 180, 30):
        t = math.radians(180 + a)
        c += S(f'M{n(20 * math.cos(t))} {n(10 + 20 * math.sin(t))}L{n(15 * math.cos(t))} {n(10 + 15 * math.sin(t))}', 1.8, INK)
    return X(half + R(-23, 7, 46, 6, 2, BUTTER)), c


def sample_tube():
    """Medical Laboratory Science: a sample tube."""
    tube = R(-6, -16, 12, 38, 6, GLASS)
    cap = R(-8, -23, 16, 9, 3, TEAL)
    c = tube + P('M-6 4H6V16A6 6 0 0 1 -6 16Z', CORAL) + P('M2 4H6V16A6 6 0 0 1 2 21.6Z', sh(CORAL, 0.2)) + R(-6, -9, 12, 8, 1, N[50]) + cap
    return X(tube + cap), c


def microscope():
    """Microbiology: a microscope."""
    s1, c1 = ws('M10 16C17 6 15 -6 6 -12', 6, TEAL)
    tube = G(R(-4.5, -14, 9, 24, 3, METAL) + R(-6, -18, 12, 6, 2.5, INK) + R(-3, 10, 6, 5, 1.5, INK), at(-1, -5, -28))
    stage = R(-15, 5, 22, 4.5, 2, INK) + R(-8, 3, 9, 2.5, 1, CORAL)
    base = R(-16, 15, 32, 7, 3.5, TEAL)
    tube_sil = G(R(-6, -18, 12, 33, 3, '#000000'), at(-1, -5, -28))
    return s1 + X(tube_sil + stage + base), c1 + tube + stage + base


def generic_book(c):
    """The fallback: a closed book standing in the subject's field hue, a ribbon marking the page."""
    def make():
        book = R(-15, -21, 30, 42, 4, c)
        body = book + R(9, -19, 4, 38, 1.5, N[50]) + R(-15, -21, 6, 42, 3, sh(c, 0.25))
        body += R(-4, -12, 14, 6, 2, mix(c, WHITE, 0.55)) + P('M0 17H6V25L3 22L0 25Z', BUTTER)
        return X(book + R(0, 17, 6, 8, 1, '#000000')), body
    return make


def magnet():
    """Physics: a horseshoe magnet."""
    s1, c1 = ws('M-10 -14V2A10 10 0 0 0 10 2V-14', 10, CORAL)
    tips = R(-15, -22, 10, 9, 2, METAL) + R(5, -22, 10, 9, 2, METAL)
    c = c1 + tips + R(10, -22, 5, 9, 2, METAL_D) + S('M13 -12V2A13 13 0 0 1 9 11', 2.6, sh(CORAL, 0.2))
    return s1 + X(tips), c


def lungs():
    """Physiology: a pair of lungs."""
    left = P('M-3 -7C-3 -12 -9 -12 -13 -7C-19 0 -21 10 -19 16C-17 21 -10 20 -6 16C-3 13 -3 6 -3 -7Z', CORAL)
    right = P('M3 -7C3 -12 9 -12 13 -7C19 0 21 10 19 16C17 21 10 20 6 16C3 13 3 6 3 -7Z', CORAL)
    pipe = R(-2.5, -22, 5, 18, 2.5, sh(CORAL, 0.3))
    c = pipe + left + right + P('M10 -10C12 -9 13 -7 13 -7C19 0 21 10 19 16C17 21 13 21 11 19C15 12 15 0 10 -10Z', sh(CORAL, 0.18))
    c += S('M0 -6L-6 0M0 -6L6 0', 2.6, sh(CORAL, 0.3))
    return X(pipe + left + right), c


def ballot_box():
    """Political Science: a ballot going into a ballot box."""
    paper = G(R(-7, -12, 14, 17, 2, N[50]) + S('M-3 -5L-1 -2.5L3 -8', 2, TEAL), at(-1, -10, -8))
    box = R(-18, -3, 36, 25, 4, APRICOT)
    c = paper + box + R(10, -3, 8, 25, 3, sh(APRICOT, 0.2)) + R(-11, -3, 22, 4, 2, NIGHT) + R(-8, 8, 16, 6, 2, N[50])
    return X(G(R(-7, -12, 14, 17, 2, '#000000'), at(-1, -10, -8)) + box), c


def brain():
    """Psychology: a brain."""
    lobes = C(-8, -7, 10, CORAL) + C(7, -8, 10, CORAL) + C(-11, 5, 8, CORAL) + C(10, 5, 9, CORAL) + C(0, 2, 11, CORAL)
    c = lobes + P('M8 -18A10 10 0 0 1 17 -6A9 9 0 0 1 10 14A9 9 0 0 1 4 12Z', sh(CORAL, 0.15))
    c += S('M0 -16V11M-11 -8C-7 -6 -7 -2 -11 0M10 -9C6 -7 7 -3 11 -1M-6 9C-4 6 -1 6 0 8', 2.2, sh(CORAL, 0.32))
    return X(lobes), c


def civic():
    """Public Administration: a civic building with columns."""
    roof = poly([(-22, -8), (0, -21), (22, -8)], SAND)
    beam = R(-21, -9, 42, 5, 1.5, sh(SAND, 0.15))
    cols = ''.join(R(x, -4, 5, 18, 1, SAND) for x in (-17, -8, 3, 12))
    steps = R(-21, 14, 42, 4, 1, sh(SAND, 0.2)) + R(-24, 18, 48, 4, 1.5, COCOA)
    return X(roof + R(-21, -9, 42, 31, 1.5, SAND) + R(-24, 18, 48, 4, 1.5, SAND)), roof + beam + cols + steps


def tube_rack():
    """Science Laboratory Technology: a rack of test tubes."""
    tubes = ''
    for x, col in ((-15, CORAL), (-4, AQUA), (7, BUTTER)):
        tubes += R(x, -21, 8, 34, 4, GLASS) + P(f'M{x} 2H{x + 8}V9A4 4 0 0 1 {x} 9Z', col)
    rack = R(-22, -4, 44, 6, 2, SAND) + R(-20, 2, 4, 16, 1.5, sh(SAND, 0.2)) + R(16, 2, 4, 16, 1.5, sh(SAND, 0.2)) + R(-22, 14, 44, 6, 2, SAND)
    return X(R(-15, -21, 30, 34, 4, '#000000') + rack), tubes + rack


def pie_chart():
    """Statistics: a pie chart, one slice pulled out."""
    base = P('M0 0V-19A19 19 0 1 0 16.5 9.5Z', TEAL)
    slice2 = P('M-2 2L14.5 11.5A19 19 0 0 1 -11.5 18.5Z', BUTTER)
    out = G(P('M0 0V-19A19 19 0 0 1 16.5 9.5Z', CORAL), 'translate(4 -3)')
    return X(base + slice2 + out), base + slice2 + out


def curtains():
    """Theatre Arts: a stage with its curtains drawn back."""
    frame = R(-23, -21, 46, 43, 4, COCOA)
    c = frame + R(-19, -13, 38, 31, 2, sh(COCOA, 0.35))
    c += P('M-19 -13H-5C-5 0 -12 10 -9 18H-19Z', CORAL) + P('M19 -13H5C5 0 12 10 9 18H19Z', CORAL)
    c += P('M13 -13H19V18H13C12 6 13 0 13 -13Z', sh(CORAL, 0.2)) + R(-23, -21, 46, 8, 3, BUTTER) + R(-23, 17, 46, 5, 2, SAND)
    return X(frame), c


def paw():
    """Zoology: a paw print."""
    pad = P('M0 0C-8 0 -15 8 -15 14C-15 20 -9 21 -5 19C-2 18 2 18 5 19C9 21 15 20 15 14C15 8 8 0 0 0Z', COCOA)
    toes = E(-15, -6, 4.6, 6, COCOA, -20) + E(-6, -15, 4.6, 6.5, COCOA, -6) + E(6, -15, 4.6, 6.5, COCOA, 6) + E(15, -6, 4.6, 6, COCOA, 20)
    return X(pad + toes), pad + toes


# ---------------------------------------------------------------- the subject map
# slug: (name, object fn, tilt). Tilts stay inside style.md's ±7..±38 and never 0; long thin objects lean more.
SUBJECTS = {
    'accounting': ('Accounting', calculator, -8),
    'agricultural-and-bioresources-engineering': ('Agricultural and Bioresources Engineering', tractor, -7),
    'agricultural-economics': ('Agricultural Economics', coin_sprout, 7),
    'agricultural-economics-and-extension-services': ('Agricultural Economics and Extension Services', watering_can, -8),
    'anatomy': ('Anatomy', bone, -30),
    'architecture': ('Architecture', set_square, 8),
    'banking-and-finance': ('Banking and Finance', bank_card, -10),
    'biochemistry': ('Biochemistry', flask_molecule, 8),
    'botany': ('Botany', potted_plant, -7),
    'business-administration': ('Business Administration', briefcase, 8),
    'chemical-engineering': ('Chemical Engineering', valve, -8),
    'chemistry': ('Chemistry', beaker, 8),
    'civil-engineering': ('Civil Engineering', hard_hat, -10),
    'computer-engineering': ('Computer Engineering', microchip, 10),
    'computer-science': ('Computer Science', laptop, -8),
    'dentistry': ('Dentistry', tooth, 8),
    'ecology': ('Ecology', tree, -7),
    'economics': ('Economics', chart_coin, 8),
    'economics-education': ('Economics Education', chalkboard, -8),
    'electrical-and-electronics-engineering': ('Electrical and Electronics Engineering', bulb, 10),
    'electrical-engineering': ('Electrical Engineering', plug, -12),
    'english': ('English', quill_pot, -7),
    'estate-management': ('Estate Management', house, 7),
    'geography': ('Geography', globe, -8),
    'geology': ('Geology', crystals, 7),
    'history-and-international-studies': ('History and International Studies', scroll, -8),
    'home-economics': ('Home Economics', saucepan, 8),
    'industrial-chemistry': ('Industrial Chemistry', factory, -7),
    'law': ('Law', scales, -8),
    'mass-communication': ('Mass Communication', microphone, 12),
    'mathematics': ('Mathematics', protractor, -10),
    'mechanical-engineering': ('Mechanical Engineering', gear, 12),
    'medical-laboratory-science': ('Medical Laboratory Science', sample_tube, 18),
    'medicine-and-surgery': ('Medicine and Surgery', stethoscope, -8),
    'microbiology': ('Microbiology', microscope, 7),
    'nursing': ('Nursing', plaster, -30),
    'pharmacy': ('Pharmacy', capsule, -32),
    'philosophy': ('Philosophy', generic_book(APRICOT), -8),
    'physics': ('Physics', magnet, 14),
    'physiology': ('Physiology', lungs, -7),
    'political-science': ('Political Science', ballot_box, 7),
    'psychology': ('Psychology', brain, -8),
    'public-administration': ('Public Administration', civic, 7),
    'science-laboratory-technology': ('Science Laboratory Technology', tube_rack, -8),
    'sociology': ('Sociology', generic_book(AQUA), 8),
    'statistics': ('Statistics', pie_chart, -10),
    'theatre-arts': ('Theatre Arts', curtains, 7),
    'zoology': ('Zoology', paw, -12),
}
GENERIC = ('philosophy', 'sociology')   # no clear, non-face object: the field-hue book
# Field hues for the generic book: humanities Apricot, social sciences Aqua (Iris is off: a big Iris mass beside the Orchid shadow reads as a second brand colour)


def piece(slug):
    name, fn, a = SUBJECTS[slug]
    sil, c = fn()
    return mic(name, sil, c, a)


def write(name, svg):
    p = os.path.join(OUT, name + '.svg')
    with open(p, 'w') as f:
        f.write(svg)
    kb = len(svg.encode()) / 1024
    bad = [k for k in ('<text', 'Gradient', 'filter', 'opacity') if k in svg]
    print(f'{name:52s} {kb:5.1f} KB' + (f'  BANNED: {bad}' if bad else '') + ('  OVER 30 KB' if kb > 30 else ''))


if __name__ == '__main__':
    only = sys.argv[1:] or list(SUBJECTS)
    os.makedirs(OUT, exist_ok=True)
    light = dict(T)
    for s in only:
        write(s, piece(s).svg())
    T.update(THEME_DARK)
    for s in only:
        write(s + '-dark', piece(s).svg())
    T.update(light)
    print(len(only), 'subjects x light + dark')

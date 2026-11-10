"""Plix resource-type stickers (S03 "What are you looking for?" bento, n023). Sticker book v1.

Run from Plix/:  python3 05b_Illustration/src/looking_for.py
Writes 05b_Illustration/svg/looking-for/<slug>.svg and <slug>-dark.svg.

Same construction as the S02 subject stickers (subjects.py): one die-cut object from build.py's sticker(), cut edge 4,
flat shadow (3, 4) in Orchid 300 (dark #2A0C28), no backing, shading on the right, Tag colours, no text.
They are drawn bigger than the 64 master because a bento tile shows them at 100-190 dp, so they carry more detail than a micro.
One moment and one witty detail each:
- past-questions: three years of papers clipped together, and the same line highlighted on every one (it always comes back)
- lecture-notes: the coffee-ringed Sky page; the last line sags off the rule where the lecture got long
- textbooks: the fat set text, its only tab still on page one
- study-materials: a folder stuffed past shut, one rubber band holding it
"""
import os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import set as K  # noqa: E402,F401  (imports routes/src/build.py itself)
from set import T  # noqa: E402
from build import (Doc, R, C, P, S, G, at, n, mix, sh, N, BUTTER, APRICOT, CORAL, AQUA, SKY,  # noqa: E402
                   SAND, TEAL, COCOA, INK, WHITE, THEME_DARK, sticker)

OUT = os.path.abspath(os.path.join(HERE, '..', 'svg', 'looking-for'))
CREAM = mix(SAND, WHITE, 0.55)
METAL, METAL_D = N[300], N[400]
PAPER = N[50]


def build(title, w, h, sil, c, a, x=None, y=None):
    d = Doc(w, h, title)
    d.add(G(sticker(d, sil, c, b=4, off=(3, 4)), at(w / 2 if x is None else x, h / 2 if y is None else y, a)))
    return d


def sheet(w, h, paper, rule, front=False):
    """One exam paper, centred. The highlight sits at the same spot on every paper: that's the joke."""
    x, y = -w / 2, -h / 2
    s = R(x, y, w, h, 4, paper)
    s += R(x + 3, y + h * 0.495, w - 6, 10, 2.5, BUTTER)
    for i, ry in enumerate((0.34, 0.53, 0.70, 0.86)):
        s += C(x + w * 0.15, y + h * ry, 2.6, INK if front else rule)
        s += S(f'M{n(x + w * 0.27)} {n(y + h * ry)}H{n(x + w * (0.86 if i != 2 else 0.68))}', 3, rule)
    return s


def past_questions():
    w, h = 80, 112
    back = G(sheet(w, h, mix(SAND, WHITE, 0.25), sh(SAND, 0.3)), at(-9, 5, -11))
    mid = G(sheet(w, h, CREAM, sh(SAND, 0.25)), at(8, 2, 9))
    front = sheet(w, h, PAPER, N[300], True)
    # the paper's head and a big question mark: reads as "exam" at small size
    front += R(-20, -48, 40, 4, 2, INK) + R(-28, -40, 56, 3, 1.5, N[300])
    front += S('M-7 -29C-7 -36 7 -36 7 -28C7 -22 0 -22 0 -15', 5, CORAL) + C(0, -8.5, 3, CORAL)
    # shade on the right of the top paper, one shape
    front += P(f'M{n(w / 2 - 12)} {n(-h / 2)}H{n(w / 2 - 4)}A4 4 0 0 1 {n(w / 2)} {n(-h / 2 + 4)}V{n(h / 2 - 4)}A4 4 0 0 1 {n(w / 2 - 4)} {n(h / 2)}H{n(w / 2 - 12)}Z', sh(PAPER, 0.1))
    # a wide bulldog clip, no arch: an arch reads as a padlock, and locks are banned
    clip = R(-24, -63, 48, 13, 3, INK) + R(-24, -63, 48, 4.5, 2.5, N[800]) + R(14, -63, 10, 13, 3, N[800])
    def sil_rect(cx, cy, a):
        return G(f'<rect x="{n(-w / 2)}" y="{n(-h / 2)}" width="{n(w)}" height="{n(h)}" rx="4"/>', at(cx, cy, a))
    sil = sil_rect(-9, 5, -11) + sil_rect(8, 2, 9) + sil_rect(0, 0, 0) + '<rect x="-24" y="-63" width="48" height="13" rx="3"/>'
    return sil, back + mid + front + clip


def lecture_notes():
    w, h = 76, 92
    x, y = -w / 2, -h / 2
    page = R(x, y, w, h, 5, SKY)
    rule = sh(SKY, 0.4)
    c = page
    # the coffee ring (the set's recurring page), top-right
    c += S(f'M{n(x + 50)} {n(y + 5)}a12 12 0 1 1 -9 6', 3, mix(SKY, COCOA, 0.55))
    # heading, then the notes get worse: tidy lines, then the last one sags off the rule to where the pencil stopped
    c += R(x + 13, y + 11, 24, 5, 2.5, INK)
    c += R(x + 13, y + 34, 38, 7, 2, BUTTER)
    for i, ry in enumerate((27, 37.5, 48, 58.5)):
        c += S(f'M{n(x + 13)} {n(y + ry)}H{n(x + (64 if i % 2 == 0 else 54))}', 2.8, rule if i != 1 else INK)
    c += S(f'M{n(x + 13)} {n(y + 69)}C{n(x + 24)} {n(y + 67)} {n(x + 26)} {n(y + 73)} {n(x + 33)} {n(y + 73)}C{n(x + 42)} {n(y + 73)} {n(x + 45)} {n(y + 84)} {n(x + 54)} {n(y + 86)}', 2.8, INK)
    c += P(f'M{n(x + w - 10)} {n(y)}H{n(x + w - 5)}A5 5 0 0 1 {n(x + w)} {n(y + 5)}V{n(y + h - 5)}A5 5 0 0 1 {n(x + w - 5)} {n(y + h)}H{n(x + w - 10)}Z', sh(SKY, 0.14))
    rings = ''.join(R(x - 7, y + 11 + i * 18, 14, 5, 2.5, METAL_D) for i in range(5))
    # the pencil, stopped at the end of that line
    pen = G(R(-22, -5, 44, 10, 2, APRICOT) + R(-22, -5, 44, 3.4, 1.7, mix(APRICOT, WHITE, 0.35)) + P('M22 -5H34L44 0L34 5H22Z', CREAM) + P('M38.5 -2.2L44 0L38.5 2.2Z', INK) + R(-30, -5, 9, 10, 2.5, CORAL) + R(-22, -5, 5, 10, 1, METAL_D), at(x + 66, y + 80, -150))
    sil = f'<rect x="{n(x)}" y="{n(y)}" width="{n(w)}" height="{n(h)}" rx="5"/>' + ''.join(f'<rect x="{n(x - 7)}" y="{n(y + 11 + i * 18)}" width="14" height="5" rx="2.5"/>' for i in range(5)) + f'<rect x="{n(x - 7)}" y="{n(y + 11)}" width="12" height="77" rx="2.5"/>'
    sil += G('<rect x="-30" y="-5" width="64" height="10" rx="2.5"/><path d="M34 -5L44 0L34 5Z"/>', at(x + 66, y + 80, -150))
    return sil, c + rings + pen


def textbooks():
    # the big set text, lying down, pages to the viewer
    cover = R(-40, -40, 80, 58, 5, CORAL)
    pages = R(-26, -33, 62, 44, 1.5, CREAM)
    lines = ''.join(S(f'M-24 {n(y)}H34', 1.6, sh(SAND, 0.2)) for y in (-27, -21, -15, -9, -3, 3))
    spine = R(-40, -40, 15, 58, 5, sh(CORAL, 0.12)) + R(-39, -29, 13, 3.4, 1, BUTTER) + R(-39, 3, 13, 3.4, 1, BUTTER)
    # the one tab, still on page one
    tab = R(30, -36, 15, 9, 2, BUTTER) + R(40, -36, 5, 9, 2, sh(BUTTER, 0.18))
    bottom = R(-44, 18, 88, 26, 6, TEAL)
    bottom += R(-44, 18, 88, 8, 4, mix(TEAL, WHITE, 0.16)) + R(-31, 18, 5, 26, 1, sh(TEAL, 0.28)) + R(25, 18, 5, 26, 1, sh(TEAL, 0.28))
    bottom += R(-16, 28, 32, 7, 3.5, BUTTER) + P('M32 18H38A6 6 0 0 1 44 24V38A6 6 0 0 1 38 44H32Z', sh(TEAL, 0.2))
    sil = '<rect x="-40" y="-40" width="80" height="58" rx="5"/><rect x="30" y="-36" width="15" height="9" rx="2"/><rect x="-44" y="18" width="88" height="26" rx="6"/>'
    return sil, bottom + cover + pages + lines + spine + tab


def study_materials():
    # what's stuffed in: a page, a slide, a sticky, a highlighter
    pg = G(R(-22, -30, 44, 58, 4, SKY) + ''.join(S(f'M-14 {n(y)}H14', 2.6, sh(SKY, 0.4)) for y in (-20, -12, -4)), at(-16, -20, -12))
    slide = G(R(-27, -19, 54, 38, 4, PAPER) + R(-20, -12, 18, 4, 2, INK) + R(-20, -3, 18, 12, 2, AQUA) + S('M4 -2H20M4 5H16', 2.6, N[300]), at(16, -24, 9))
    hl = G(R(-7, -24, 14, 34, 3, BUTTER) + R(-7, -24, 5, 34, 2.5, mix(BUTTER, WHITE, 0.3)) + P('M-5 -24L-3 -33H3L5 -24Z', INK), at(38, -22, 24))
    back = R(-44, -14, 88, 54, 6, sh(SAND, 0.22)) + P('M-44 -8A6 6 0 0 1 -38 -14H-18L-12 -22H-38A6 6 0 0 0 -44 -16Z', sh(SAND, 0.22))
    tab = P('M-44 -10V-18A6 6 0 0 1 -38 -24H-20C-16 -24 -14 -14 -8 -14Z', sh(SAND, 0.22))
    # the front, bowing out over too much paper
    front = P('M-46 -3C-46 -7 -43 -9 -39 -8.5C-14 -5 14 -5 39 -8.5C43 -9 46 -7 46 -3L44 40A6 6 0 0 1 38 46H-38A6 6 0 0 1 -44 40Z', SAND)
    front += P('M30 -7C33 -7.4 36 -8 39 -8.5C43 -9 46 -7 46 -3L44 40A6 6 0 0 1 38 46H28Z', sh(SAND, 0.14))
    # the one rubber band, at its limit
    band = S('M-46 22C-20 30 20 30 46 22', 3.4, CORAL)
    sil = G('<rect x="-22" y="-30" width="44" height="58" rx="4"/>', at(-16, -20, -12)) + G('<rect x="-27" y="-19" width="54" height="38" rx="4"/>', at(16, -24, 9))
    sil += G('<rect x="-7" y="-24" width="14" height="34" rx="3"/><path d="M-5 -24L-3 -33H3L5 -24Z"/>', at(38, -22, 24))
    sil += '<path d="M-44 -10V-18A6 6 0 0 1 -38 -24H-20C-16 -24 -14 -14 -8 -14H38A6 6 0 0 1 44 -8V40A6 6 0 0 1 38 46H-38A6 6 0 0 1 -44 40Z"/>'
    sil += '<path d="M-46 -3C-46 -7 -43 -9 -39 -8.5C-14 -5 14 -5 39 -8.5C43 -9 46 -7 46 -3L44 40A6 6 0 0 1 38 46H-38A6 6 0 0 1 -44 40Z"/>'
    return sil, back + tab + pg + slide + hl + front + band


PIECES = {
    'past-questions': ('Past questions', past_questions, 148, 162, -5, 77, 80),
    'lecture-notes': ('Lecture notes', lecture_notes, 128, 132, 8, 63, 60),
    'textbooks': ('Textbooks', textbooks, 120, 120, -7, 56, 56),
    'study-materials': ('Study materials', study_materials, 136, 132, 7, 62, 67),
}


def piece(slug):
    title, fn, w, h, a, x, y = PIECES[slug]
    sil, c = fn()
    return build(title, w, h, sil, c, a, x, y)


def write(name, svg):
    p = os.path.join(OUT, name + '.svg')
    with open(p, 'w') as f:
        f.write(svg)
    kb = len(svg.encode()) / 1024
    bad = [k for k in ('<text', 'Gradient', 'filter', 'opacity') if k in svg]
    print(f'{name:34s} {kb:5.1f} KB' + (f'  BANNED: {bad}' if bad else '') + ('  OVER 30 KB' if kb > 30 else ''))


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    light = dict(T)
    for s in PIECES:
        write(s, piece(s).svg())
    T.update(THEME_DARK)
    for s in PIECES:
        write(s + '-dark', piece(s).svg())
    T.update(light)

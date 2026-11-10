"""PNG previews, mask tests, home-screen rows and compare sheets for the alternate icons.
Needs the 768 px composites from render.mjs in CACHE (build_all.sh does both).
Run: python3 sheets.py <cacheDir>
"""
import os, sys, json
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..'))
PLIX = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
CACHE = sys.argv[1]
FONT = os.path.join(PLIX, '03_Brand_Identity/brand/foundations/type/fonts/PlixSans-Medium.ttf')
FONT_B = os.path.join(PLIX, '03_Brand_Identity/brand/foundations/type/fonts/PlixSans-Bold.ttf')
CAST = json.load(open(os.path.join(HERE, 'cast.json')))
KEPT = json.load(open(os.path.join(HERE, 'kept.json')))
CUT = {tuple(c) for c in KEPT['cut']}
NAME = {c['id']: c['name'] for c in CAST}
IDX = {c['id']: i for i, c in enumerate(CAST, 1)}
VERS = [('v1-flat', 'Flat sticker buddies'), ('v3-tag', 'Bold Tag colours')]   # v2 gloss cut by Mikky
LIGHT, DARK, PAPER = '#ECE8EB', '#110C11', '#F8F4F7'      # neutral.100, neutral.950, neutral.50
INK, MUTED = '#1A151A', '#5F585E'
SS = 4  # supersampling for mask edges


def font(sz, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, sz)


def viewport(path):
    """108 dp composite at 768 px -> the 72 dp visible viewport, 512 px square."""
    im = Image.open(path).convert('RGBA')
    return im.crop((128, 128, 640, 640))


def mask(shape, size):
    big = size * SS
    m = Image.new('L', (big, big), 0)
    d = ImageDraw.Draw(m)
    if shape == 'circle':
        d.ellipse((0, 0, big - 1, big - 1), fill=255)
    elif shape == 'rounded':
        d.rounded_rectangle((0, 0, big - 1, big - 1), radius=int(big * 0.24), fill=255)
    else:  # squircle: superellipse, n = 4
        nexp, r, pts = 4.0, big / 2, []
        import math
        for i in range(720):
            t = 2 * math.pi * i / 720
            c, s = math.cos(t), math.sin(t)
            pts.append((r + r * (abs(c) ** (2 / nexp)) * (1 if c >= 0 else -1),
                        r + r * (abs(s) ** (2 / nexp)) * (1 if s >= 0 else -1)))
        d.polygon(pts, fill=255)
    return m.resize((size, size), Image.LANCZOS)


def masked(vp, shape, size):
    im = vp.resize((size, size), Image.LANCZOS)
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    out.paste(im, (0, 0), mask(shape, size))
    return out


def label(d, xy, text, sz=14, fill=MUTED, anchor='mt', bold=False):
    d.text(xy, text, font=font(sz, bold), fill=fill, anchor=anchor)


MAIN = viewport(os.path.join(CACHE, 'main-composite.png'))


def icon(ver, i, cid):
    return viewport(os.path.join(CACHE, ver, f'{i:02d}-{cid}-composite.png'))


def masks_sheet(vp, name):
    W, H = 3 * 192 + 4 * 40, 192 + 48 + 150
    im = Image.new('RGB', (W, H), PAPER)
    d = ImageDraw.Draw(im)
    for j, (shape, lab) in enumerate((('circle', 'Circle'), ('squircle', 'Squircle'), ('rounded', 'Rounded square'))):
        x = 40 + j * (192 + 40)
        im.paste(masked(vp, shape, 192), (x, 28), mask(shape, 192))
        small = masked(vp, shape, 48)
        im.paste(small, (x + 72, 28 + 192 + 22), small)
        label(d, (x + 96, 28 + 192 + 22 + 48 + 14), f'{lab} · 192 / 48 px', 14)
    label(d, (W / 2, H - 22), name, 15, INK, 'mb', True)
    return im


def home_strip(icons, bg, fg, size=144, gap=56, labels=None):
    n = len(icons)
    W = n * size + (n + 1) * gap
    H = size + 110
    im = Image.new('RGB', (W, H), bg)
    d = ImageDraw.Draw(im)
    for j, vp in enumerate(icons):
        x = gap + j * (size + gap)
        ic = masked(vp, 'circle', size)
        im.paste(ic, (x, 34), ic)
        label(d, (x + size / 2, 34 + size + 16), (labels or ['Plix'] * n)[j], 22, fg)
    return im


def stack(ims, bg=PAPER, pad=0):
    W = max(i.width for i in ims)
    out = Image.new('RGB', (W, sum(i.height for i in ims) + pad * (len(ims) - 1)), bg)
    y = 0
    for i in ims:
        out.paste(i, ((W - i.width) // 2, y)); y += i.height + pad
    return out


def main():
    all_icons = {}
    for ver, title in VERS:
        png = os.path.join(ROOT, ver, 'png')
        os.makedirs(png, exist_ok=True)
        row, kept = [], []
        for i, c in enumerate(CAST, 1):
            if (ver, c['id']) in CUT:
                row.append(None); continue
            vp = icon(ver, i, c['id']); row.append(vp); kept.append((c, vp))
            stem = f'{i:02d}-{c["id"]}'
            vp.convert('RGB').save(os.path.join(png, f'{stem}-512.png'), optimize=True)
            masks_sheet(vp, f'{c["name"]} · {title}').save(os.path.join(png, f'{stem}-masks.png'), optimize=True)
            hs = stack([home_strip([MAIN, vp], LIGHT, INK, labels=['Plix', 'Plix · ' + c['name']]),
                        home_strip([MAIN, vp], DARK, '#F8F4F7', labels=['Plix', 'Plix · ' + c['name']])])
            hs.save(os.path.join(png, f'{stem}-home.png'), optimize=True)
        all_icons[ver] = row
        # version-level home rows: the main icon then all six alternates
        names = ['Plix'] + [c['name'] for c, _ in kept]
        ics = [MAIN] + [vp for _, vp in kept]
        stack([home_strip(ics, LIGHT, INK, 112, 34, names),
               home_strip(ics, DARK, '#F8F4F7', 112, 34, names)]).save(
            os.path.join(ROOT, ver, 'home-row.png'), optimize=True)
        # version-level sheet: six icons in squircle masks on paper
        sheet = Image.new('RGB', (len(kept) * 240 + 40, 300), PAPER)
        d = ImageDraw.Draw(sheet)
        for j, (c, vp) in enumerate(kept):
            ic = masked(vp, 'squircle', 200)
            sheet.paste(ic, (40 + j * 240, 30), ic)
            label(d, (140 + j * 240, 250), c['name'], 18, INK)
        sheet.save(os.path.join(ROOT, ver, 'set.png'), optimize=True)

    # compare: all 18 at 192 (plus the main icon for reference), and the same at 48
    for cell, gap, out, lab in ((192, 28, 'compare.jpg', 16), (48, 14, 'compare-48.jpg', 11)):
        left = 200 if cell > 100 else 120
        cols = 7
        W = left + cols * cell + (cols + 1) * gap
        rowh = cell + gap + (30 if cell > 100 else 18)
        H = 70 + rowh * len(VERS) + (0 if cell > 100 else rowh * len(VERS) + 40)
        im = Image.new('RGB', (W, H), PAPER)
        d = ImageDraw.Draw(im)
        label(d, (gap, 22), f'Plix alternate icons · main icon + the kept 11 (gloss and V3 Wink cut) · {cell} px · rounded-square mask',
              lab + 2, INK, 'lt', True)
        grounds = [(PAPER, INK, 70)] + ([] if cell > 100 else [(DARK, '#F8F4F7', 70 + rowh * len(VERS) + 40)])
        for bg, fg, y0 in grounds:
            if bg == DARK:
                d.rectangle((0, y0 - 20, W, H), fill=DARK)
            for r, (ver, title) in enumerate(VERS):
                y = y0 + r * rowh
                label(d, (gap, y + cell / 2), title, lab, fg, 'lm', True)
                for j, vp in enumerate([MAIN] + all_icons[ver]):
                    x = left + gap + j * (cell + gap)
                    if vp is None:
                        continue
                    ic = masked(vp, 'rounded', cell)
                    im.paste(ic, (x, y), ic)
                    if cell > 100:
                        label(d, (x + cell / 2, y + cell + 8), 'Main' if j == 0 else CAST[j - 1]['name'], lab, fg)
        im.save(os.path.join(ROOT, out), quality=90)

    # the kept set: main icon + 15 on a 4 x 4 home screen, light and dark, in ladder order
    order = [(r, viewport(os.path.join(CACHE, r['ver'], f'{IDX[r["id"]]:02d}-{r["id"]}-composite.png')))
             for r in KEPT['ladder']]
    cell, gx, gy, pad = 150, 44, 86, 56
    pw = 4 * cell + 3 * gx + 2 * pad
    rows = (len(KEPT['ladder']) + 1 + 3) // 4
    ph = rows * cell + (rows - 1) * gy + 2 * pad + 40
    phones = []
    for bg, fg in ((LIGHT, INK), (DARK, '#F8F4F7')):
        ph_im = Image.new('RGB', (pw, ph), bg)
        d = ImageDraw.Draw(ph_im)
        items = [('Plix', MAIN, False)] + [(NAME[r['id']], vp, r['ships'] == 'v1') for r, vp in order]
        for k, (nm, vp, v1) in enumerate(items):
            x, y = pad + (k % 4) * (cell + gx), pad + (k // 4) * (cell + gy)
            ic = masked(vp, 'circle', cell)
            ph_im.paste(ic, (x, y), ic)
            label(d, (x + cell / 2, y + cell + 14), nm, 22, fg)
            if v1:   # small accent dot under the label: ships in v1
                d.ellipse((x + cell / 2 - 5, y + cell + 50, x + cell / 2 + 5, y + cell + 60), fill='#B04FA8')
        phones.append(ph_im)
    kept_im = Image.new('RGB', (pw * 2 + 24, ph), PAPER)
    kept_im.paste(phones[0], (0, 0)); kept_im.paste(phones[1], (pw + 24, 0))
    kept_im.save(os.path.join(ROOT, 'kept-set.png'), optimize=True)
    print('sheets done')


if __name__ == '__main__':
    main()

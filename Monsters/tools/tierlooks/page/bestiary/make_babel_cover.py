"""RSQ Babel Bestiary cover: the BDXM big-boss cover (RSQ_BDXM_01_Cover.png) with two text changes (owner 2026-12-16
08:27-08:28): the gold title reads BABEL, the footer's middle reads RSQ BABELTIERS. Everything else is the BDXM page.

The gold title is rebuilt on the cover's own cell grid (63 x 14 cells for BDXM, outline included): both B's are copied
cell for cell from the cover's B; A, E and L are the series lettering (design/readme_art/arcade.py) lit from the
cover's own colours. Run: python3 make_babel_cover.py [out.png]"""
import os, sys, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '../../../../..'))
sys.path.insert(0, os.path.join(REPO, 'design/readme_art'))
import arcade as A

SRC = os.path.join(REPO, 'Monsters/docs/bestiary/RSQ_BDXM_01_Cover.png')
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(REPO, 'Monsters/docs/bestiary/RSQ_Babel_01_Cover.png')
W, BG, INK = 1275, (11, 11, 14), (8, 8, 10)
X0, X1, Y0, Y1 = 240, 1036, 216, 396           # the cover's gold BDXM, outline included (ink bbox, measured)
GW, GH = 63, 14                                # its cells: 61 + 2 wide, 12 + 2 tall
SX, SY = (X1 - X0) / GW, (Y1 - Y0) / GH
CX = (X0 + X1) / 2
POP = '/usr/share/fonts/truetype/google-fonts/Poppins-%s.ttf'
FOOT_Y = 1531
BEST_W = 1071 - 196 + 1                        # BESTIARY's ink width


def cells_of(im):
    """the cover's BDXM as a 14 x 63 grid of cell colours, read at each cell's centre"""
    a = np.asarray(im.convert('RGB'))
    g = np.zeros((GH, GW, 3), np.uint8)
    for j in range(GH):
        for i in range(GW):
            g[j, i] = a[int(Y0 + (j + 0.5) * SY), int(X0 + (i + 0.5) * SX)]
    return g


def draw_grid(im, g, x0, y0, sx=SX, sy=SY):
    """paint a cell grid back at a scale (the cover's by default: cells land on its uneven pixel edges)"""
    a = np.array(im.convert('RGB'))
    gh, gw = g.shape[:2]
    xs = [round(x0 + i * sx) for i in range(gw + 1)]
    ys = [round(y0 + j * sy) for j in range(gh + 1)]
    for j in range(gh):
        for i in range(gw):
            c = g[j, i]
            if tuple(c) == BG: continue
            a[ys[j]:ys[j + 1], xs[i]:xs[i + 1]] = c
    return Image.fromarray(a)


def main():
    cov = Image.open(SRC).convert('RGB')
    g = cells_of(cov)
    # the B: the cover's first letter (columns 0..15: outline + 14 cells + the gap's outline overlap)
    bright_cov, rim_cov = A.text_cells('BDXM')
    rimc = {0: tuple(g[1 + 0, 1 + 0])}
    top_rim, bot_rim = (161, 100, 13), (171, 158, 80)
    # the cover's lit colours per half, darkest to brightest
    def ramp(rows):
        cs = set()
        for j in rows:
            for i in range(61):
                if bright_cov[j, i]: cs.add(tuple(int(v) for v in g[1 + j, 1 + i]))
        return sorted(cs, key=lambda c: c[0] * 3 + c[1] * 6 + c[2])
    top, bot = ramp(range(6)), ramp(range(6, 12))

    bright, rim = A.text_cells('BABEL')
    h, w = bright.shape
    lv = A._levels(bright, 7)
    new = np.zeros((h + 2, w + 2, 3), np.uint8); new[:] = BG
    fill = np.zeros((h + 2, w + 2), bool); fill[1:-1, 1:-1] = bright | rim
    out = fill.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            out |= np.roll(np.roll(fill, dy, 0), dx, 1)
    new[out] = INK
    for y in range(h):
        rp, rc = (top, top_rim) if y < 6 else (bot, bot_rim)
        for x in range(w):
            if rim[y, x]: new[1 + y, 1 + x] = rc
            elif bright[y, x]: new[1 + y, 1 + x] = rp[int(round(lv[y, x] * (len(rp) - 1)))]
    # both B's: the cover's own cells
    bw = A.glyph_cells('B')[0].shape[1]
    for x0 in (0, 2 * (bw + 1)):                                # B at letter 0 and letter 2 (A is 14 wide too)
        new[1:-1, 1 + x0:1 + x0 + bw] = g[1:-1, 1:1 + bw]
    assert A.glyph_cells('A')[0].shape[1] == bw

    im = cov.copy()
    ImageDraw.Draw(im).rectangle((0, Y0 - 6, W - 1, Y1 + 6), fill=BG)
    # BABEL is 76 cells to BDXM's 63: at the cover's cell size it would outrun BESTIARY (ink 196..1071), so its cells
    # shrink to sit just inside that width, BDXM's place kept: same bottom line over BESTIARY, centred.
    k = min(1.0, (BEST_W - 2 * SX) / ((w + 2) * SX))
    sx, sy = SX * k, SY * k
    im = draw_grid(im, new, CX - (w + 2) * sx / 2, Y1 - GH * sy, sx, sy)

    d = ImageDraw.Draw(im)
    d.rectangle((0, FOOT_Y - 4, W - 1, FOOT_Y + 27), fill=BG)
    f = ImageFont.truetype(POP % 'Bold', 19)
    s = 'RSQ MONSTERS  ·  RSQ BABELTIERS  ·  RSQ MINIBOSS'
    d.text(((W - d.textlength(s, font=f)) / 2, FOOT_Y), s, font=f, fill=(232, 185, 49))
    # owner 09:12: no BD22 VR Reloaded; owner 13:34: Doom Arcade in the middle
    d.rectangle((0, FOOT_Y + 27, W - 1, FOOT_Y + 60), fill=BG)
    f2 = ImageFont.truetype(POP % 'Regular', 17)
    s2 = 'RSQ UBQ Series  ·  Doom Arcade  ·  QuestZDoom 17.3'
    d.text(((W - d.textlength(s2, font=f2)) / 2, FOOT_Y + 31), s2, font=f2, fill=(146, 143, 140))
    im.save(OUT)
    print(OUT)


def selftest():
    """rebuild the cover's BDXM from its own grid and say how far it lands from the real pixels"""
    cov = Image.open(SRC).convert('RGB')
    g = cells_of(cov)
    blank = cov.copy(); ImageDraw.Draw(blank).rectangle((0, Y0 - 6, W - 1, Y1 + 6), fill=BG)
    re = np.asarray(draw_grid(blank, g, X0, Y0)).astype(int)
    a = np.asarray(cov).astype(int)
    d = np.abs(re - a).sum(2)[Y0 - 6:Y1 + 6]
    print('selftest: pixels off by >30:', int((d > 30).sum()), 'of', d.size)


if __name__ == '__main__':
    if os.environ.get('SELFTEST'): selftest()
    main()

#!/usr/bin/env python3
"""THE MEMORY CARD (owner 2026-12-22 02:02; his render 26): models/rsqas/memcard.md3 and its skin, and the rings under it.

A chunky plastic card with a cut corner, a sunk window with a sunburst, its name, and eight gold contacts at the foot.
The marine's face in the window, the lit contacts and everything that moves are the script's (zscript/rsqas/memcard.zs).
Card units are map units: 17 wide, 23 tall, 2.6 thick; the skin has 4 dots to the unit, doubled.
"""
import os, re, sys, struct, zlib, math
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
MOD = os.path.join(HERE, '..', '..', 'ArcadeSystems')
W, H, T = 17.0, 23.0, 2.6
WX0, WX1, WY0, WY1 = 7, 61, 10, 56            # the window, in dots from the card's top left (68 x 92)
PINS = 8


def glyphs():
    src = open(os.path.join(HERE, '..', '..', 'design', 'arcade_systems', 'art_scripts', 'kit.py')).read()
    return {c: np.array([[ch == '1' for ch in r] for r in s.split()], bool) for c, s in re.findall(r"^g\('(.)','([01 ]+)'\)", src, re.M)}


def skin():
    a = np.zeros((92, 172, 3), float)
    top, foot = np.array((255, 96, 116.)), np.array((176, 18, 56.))
    for y in range(92):
        a[y, :136] = top + (foot - top) * round(y / 91 * 9) / 9
    for ox in (0, 68):                                      # the moulded line round both sides
        a[1, ox + 1:ox + 67] = a[1:91, ox + 1] = (255, 176, 186)
        a[90, ox + 1:ox + 67] = a[1:91, ox + 66] = (112, 8, 36)
    # the window: cream frame, a violet sunburst
    a[WY0 - 2:WY1 + 2, WX0 - 2:WX1 + 2] = (255, 236, 170)
    cx, cy = (WX0 + WX1) / 2 - .5, WY0 + 26
    for y in range(WY0, WY1):
        for x in range(WX0, WX1):
            ray = int(math.floor((math.atan2(y - cy, x - cx) + math.pi) / (2 * math.pi) * 24)) & 1
            d = min(1, math.hypot(x - cx, y - cy) / 40)
            c = np.array((150, 82, 236.)) if ray else np.array((84, 32, 168.))
            a[y, x] = c * (1.12 - .5 * round(d * 5) / 5)
    a[WY0:WY0 + 2, WX0:WX1] *= .55; a[WY0:WY1, WX0:WX0 + 2] *= .7      # the shade of its upper lip
    G = glyphs()
    def word(s, x, y):
        for col, dx, dy in (((92, 6, 32), 1, 1), ((255, 255, 255), 0, 0)):
            for i, ch in enumerate(s):
                yy, xx = np.nonzero(G[ch]); a[yy + y + dy, xx + x + dx + i * 8] = col
    word('MEMORY', 10, 60); word('CARD', 18, 70)
    # the contacts, unlit, in a dark slot
    a[81:92, 5:63] = (58, 6, 24)
    for i in range(PINS):
        x = 6 + i * 7
        a[82:92, x:x + 6] = (150, 104, 34); a[82, x:x + 6] = (196, 146, 60); a[82:92, x + 5] = (104, 66, 18)
    # the back: ribs to hold it by, and its name again
    for y in range(12, 52, 6): a[y:y + 3, 68 + 10:68 + 58] = (132, 10, 42); a[y, 68 + 10:68 + 58] = (90, 4, 28)
    for s, x, y in (('RSQ', 68 + 22, 62),): word(s, x, y)
    # the edges' colours, by the way they face: up, side, down, the window's lip
    for i, c in enumerate(((255, 150, 164), (206, 38, 74), (120, 8, 38), (255, 214, 120))): a[i * 12:i * 12 + 12, 140:172] = c
    im = np.clip(a, 0, 255).astype(np.uint8).repeat(2, 0).repeat(2, 1)
    Image.fromarray(im, 'RGB').save(os.path.join(MOD, 'models', 'rsqas', 'memcard.png'))


def model():
    from bake_marine import to_md3, write_md3
    P, UV, TRI = [], [], []
    def uv(x, y, back):                                     # card point (x right, y up, both from its middle) to the skin
        dx = (x + W / 2) * 4; dy = (H / 2 - y) * 4
        if back: dx = 68 + (68 - dx)
        return dx / 172, dy / 92
    def poly(pts, n, back=False, swatch=None):              # a convex polygon
        b = len(P)
        for p in pts:
            P.append((p[2], p[0], p[1]))                    # depth forward, right, up
            UV.append(uv(p[0], p[1], back) if swatch is None else (156 / 172, (swatch * 12 + 6) / 92))
        for i in range(1, len(pts) - 1): TRI.append((b, b + i, b + i + 1))
    cut = 2.3; w, h, d = W / 2, H / 2, T / 2; be = .45
    def ring(i): return [(-w + i, -h + i), (w - i, -h + i), (w - i, h - cut - i * .42), (w - cut - i * .42, h - i), (-w + i, h - i)]
    outer, inner = ring(0), ring(be)
    n = len(outer)
    for i in range(n):
        j = (i + 1) % n
        (x0, y0), (x1, y1) = outer[i], outer[j]
        ny = -(x1 - x0) / math.hypot(x1 - x0, y1 - y0)
        sw = 0 if ny > .5 else 2 if ny < -.5 else 1
        poly([(x0, y0, d - be), (x1, y1, d - be), (x1, y1, be - d), (x0, y0, be - d)], None, swatch=sw)
        for s in (1, -1): poly([(*outer[i], s * (d - be)), (*outer[j], s * (d - be)), (*inner[j], s * d), (*inner[i], s * d)], None, swatch=0 if ny > .5 else 1 if ny > -.5 else 2)
    poly([(x, y, -d) for x, y in inner], None, back=True)
    # the front, round the window
    a0, a1 = -w + WX0 / 4, -w + WX1 / 4; b1, b0 = h - WY0 / 4, h - WY1 / 4
    L, R, B, U = -w + be, w - be, -h + be, h - be
    poly([(L, B, d), (R, B, d), (R, b0, d), (L, b0, d)], None)
    poly([(L, b0, d), (a0, b0, d), (a0, b1, d), (L, b1, d)], None)
    poly([(a1, b0, d), (R, b0, d), (R, b1, d), (a1, b1, d)], None)
    poly([(L, b1, d), (R, b1, d), inner[2] + (d,), inner[3] + (d,), (L, U, d)], None)
    s = d - .8
    poly([(a0, b0, s), (a1, b0, s), (a1, b1, s), (a0, b1, s)], None)
    for q in (((a0, b0), (a1, b0)), ((a1, b0), (a1, b1)), ((a1, b1), (a0, b1)), ((a0, b1), (a0, b0))):
        poly([(*q[0], d), (*q[1], d), (*q[1], s), (*q[0], s)], None, swatch=3)
    v = np.array(P, float); nrm = np.tile((1., 0, 0), (len(v), 1))
    write_md3(os.path.join(MOD, 'models', 'rsqas', 'memcard.md3'), 'memcard', [(to_md3(v), to_md3(nrm))], [('card', np.arange(len(v)), TRI, np.array(UV))])
    print('memory card', len(v), 'points', len(TRI), 'triangles')


def bursts():
    """RQMS<v|r><nn>: the window's sunburst turning, and a wave of light going out from behind his head. Fifteen pictures of
    two degrees are one ray's width and its neighbour's: they run round without a seam."""
    wd, hg = WX1 - WX0, WY1 - WY0; cx, cy = wd / 2 - .5, 25.5
    for tag, lo, hi, hot in (('v', (74, 26, 158), (150, 82, 236), (214, 170, 255)), ('r', (168, 22, 10), (255, 104, 20), (255, 232, 120))):
        for f in range(15):
            im = np.zeros((hg, wd, 4), np.uint8); im[..., 3] = 255
            for y in range(hg):
                for x in range(wd):
                    r = math.hypot(x - cx, y - cy); an = math.degrees(math.atan2(y - cy, x - cx)) + f * 2
                    c = np.array(hi if int(math.floor((an % 360) / 15)) & 1 else lo, float) * (1.12 - .5 * round(min(1, r / 40) * 5) / 5)
                    w = ((r / 30 - f / 15) % 1.0)
                    if w > .86: c = c + (np.array(hot) - c) * .5
                    im[y, x, :3] = np.clip(c, 0, 255)
            im[:2, :, :3] = (im[:2, :, :3] * .55).astype(np.uint8); im[:, :2, :3] = (im[:, :2, :3] * .7).astype(np.uint8)
            grab(im, 'RQMS%s%02d.png' % (tag, f), wd // 2, 0)
    for n in range(1, PINS + 1):                            # the first n contacts lit
        im = np.zeros((10, 56, 4), np.uint8)
        for i in range(n):
            x = i * 7; im[:, x:x + 6] = (255, 226, 40, 255); im[0, x:x + 6] = (255, 255, 190, 255); im[:, x + 5] = (236, 150, 20, 255)
        grab(im, 'RQMP%d.png' % n, 28, 0)


def grab(im, name, ox, oy):
    f = os.path.join(MOD, 'graphics', 'rsqas', name); Image.fromarray(im, 'RGBA').save(f)
    b = open(f, 'rb').read(); c = b'grAb' + struct.pack('>ii', ox, oy)
    open(f, 'wb').write(b[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + b[33:])


def rings():
    yy, xx = np.mgrid[0:256, 0:256]; r = np.hypot(xx - 127.5, yy - 127.5) / 128
    for i, c in enumerate(((255, 255, 255), (60, 236, 255), (190, 80, 255))):
        im = np.zeros((256, 256, 4), np.uint8); line = np.clip(1 - np.abs(r - .86) / .022, 0, 1) ** .7; halo = np.exp(-((r - .86) / .055) ** 2) * .42
        core = line[..., None]; im[..., :3] = np.array(c) + (255 - np.array(c)) * core * .5
        im[..., 3] = np.clip((np.maximum(line, halo)) * np.clip((1 - r) / .05, 0, 1) * 255, 0, 255)
        grab(im, 'RQMR%d.png' % i, 128, 128)
    yy, xx = np.mgrid[0:64, 0:64]; r = np.hypot(xx - 31.5, yy - 31.5) / 32
    im = np.zeros((64, 64, 4), np.uint8); im[..., :3] = (255, 236, 200); im[..., 3] = np.clip(1 - r, 0, 1) ** 1.7 * 255
    grab(im, 'RQMGLOW.png', 32, 32)


if __name__ == '__main__':
    skin(); model(); rings(); bursts()

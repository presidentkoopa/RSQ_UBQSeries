#!/usr/bin/env python3
# TOOL ONLY. GAME OVER's three panels (ArcadeSystems/zscript/rsqas/gameover.zs), after the owner's render 33: green on black,
# a sunburst in reds, amber on black; and the frames the three letters stand in.   python3 tools/arcade/gameover_art.py
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ArcadeSystems', 'graphics', 'rsqas')
S = 6


def save(n, a): Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(OUT, n + '.png'))


def side(n, w, h, tint, edge):
    W, H = w * S, h * S; y, x = np.mgrid[0:H, 0:W].astype(float)
    a = np.array(tint)[None, None] * (.35 + .65 * (y / H)[..., None]) * (1 - .25 * ((y // 3) % 2))[..., None]
    d = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))[..., None]
    e = np.array(edge)[None, None]
    a = a + e * np.exp(-d / 10) * .35
    a = np.where(d < 4, e * (.75 + .25 * (d < 3) * (d > 0)), a)
    save(n, a)


def night(n, w, h):
    """black, a fire's light low along the horizon and on the ground before it; the flames themselves are the script's (Score's own)"""
    W, H = w * S, h * S; y, x = np.mgrid[0:H, 0:W].astype(float); hz = H * .775
    up = np.exp(-np.maximum(0, hz - y) / (H * .10)); dn = np.exp(-np.maximum(0, y - hz) / (H * .07))
    a = np.array((150, 44, 8.))[None, None] * (np.where(y < hz, up * .55, dn * .5) * (.75 + .25 * np.cos((x - W / 2) / W * np.pi)))[..., None]
    a += np.array((70, 8, 4.))[None, None] * (np.exp(-np.maximum(0, hz - y) / (H * .26)) * (y < hz) * .35)[..., None]
    d = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))[..., None]
    a = np.where(d < 4, np.array((255, 72, 40.))[None, None], a)
    save(n, a)


def cell(n, col, fill, glow):
    W, H = 18 * S, 24 * S; y, x = np.mgrid[0:H, 0:W].astype(float)
    d = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))[..., None]; c = np.array(col, float)[None, None]
    a = np.array(fill, float)[None, None] + c * np.exp(-d / 9) * glow
    save(n, np.where(d < 5, c, a))


side('RQGOL', 71, 100, (2, 26, 12), (60, 220, 110))
night('RQGOM', 64, 100)
y, x = np.mgrid[0:132, 0:384].astype(float); q = np.clip((y - 6 - 5 * np.sin(x / 31) - 3 * np.sin(x / 11 + 1)) / 14, 0, 1)      # the ground before the flames
c = np.exp(-np.maximum(0, y - 14) / 26)[..., None] * np.array((120, 34, 6.))[None, None] * .8
save('RQGOG', np.dstack([c, q * 255]))
side('RQGOR', 71, 100, (24, 14, 2), (255, 176, 48))
cell('RQGOC', (112, 62, 40), (18, 10, 6), .10); cell('RQGOS', (255, 232, 64), (44, 26, 4), .45)
save('RQGOB', np.zeros((8, 8, 3)))
# the stat wall's bars (statwall.zs) are cut into blocks by this
g = np.zeros((28, 224, 4)); g[:, 6::8, 3] = 255; g[:, 7::8, 3] = 255; g[:7, :, :] = np.where(g[:7, :, 3:] > 0, g[:7], np.array((255, 255, 255, 70.))); save('RQSWG', g)
COLOURS = {0: 0xFF9628, 1: 0xFFD63C, 2: 0x5AF06E, 3: 0x46E6FF, 4: 0xFF503C, 5: 0xEBEBF5, 6: 0xBE5AFF, 7: 0x10151C, 8: 0x9080FF, 9: 0x1E8C46}
COLOURS.update({21 + i: c for i, c in enumerate((0xD6B08C, 0x5AF05A, 0x508CFF, 0xC85AFF, 0x46F0F0, 0xBE6E3C, 0xFFCD32, 0xFF7832, 0xAAAAAF, 0xFF3C32, 0x7846FF, 0x5F5F6E, 0xFFFFFF))})
for i, c in COLOURS.items(): save('RQSC%02d' % i, np.zeros((8, 8, 3)) + np.array(((c >> 16) & 255, (c >> 8) & 255, c & 255)))
# the apostrophe, which the owner's stat names need: the comma, up at the top
for f in 'GWARY':
    im = Image.open(os.path.join(OUT, 'RQC%s044.png' % f)); b = im.getbbox(); t = Image.new('RGBA', im.size)
    ref = Image.open(os.path.join(OUT, 'RQC%s065.png' % f)).getbbox(); t.paste(im.crop(b), (b[0], ref[1])); t.save(os.path.join(OUT, 'RQC%s039.png' % f))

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


def burst(n, w, h):
    W, H = w * S, h * S; y, x = np.mgrid[0:H, 0:W].astype(float); cx, cy = W / 2, H * .30
    ang = np.degrees(np.arctan2(y - cy, x - cx)); r = np.hypot(x - cx, y - cy)
    ray = np.clip(np.sin(np.radians(ang * 9 + 90)) * r * .35, -.5, .5) + .5
    a = np.array((96, 6, 34.))[None, None] * (1 - ray[..., None]) + np.array((186, 18, 62.))[None, None] * ray[..., None]
    a *= (1.12 - .55 * np.clip(r / (H * .8), 0, 1))[..., None]                        # brightest behind his head
    a *= np.clip(1.35 - np.maximum(0, y / H - .72) * 4.2, .10, 1)[..., None]           # and dark where he stands
    d = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))[..., None]
    a = np.where(d < 4, np.array((255, 84, 120.))[None, None], a)
    save(n, a)


def cell(n, col, fill, glow):
    W, H = 18 * S, 24 * S; y, x = np.mgrid[0:H, 0:W].astype(float)
    d = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))[..., None]; c = np.array(col, float)[None, None]
    a = np.array(fill, float)[None, None] + c * np.exp(-d / 9) * glow
    save(n, np.where(d < 5, c, a))


side('RQGOL', 76, 100, (2, 26, 12), (60, 220, 110))
burst('RQGOM', 46, 100)
side('RQGOR', 76, 100, (24, 14, 2), (255, 176, 48))
cell('RQGOC', (112, 62, 40), (18, 10, 6), .10); cell('RQGOS', (255, 232, 64), (44, 26, 4), .45)
save('RQGOB', np.zeros((8, 8, 3)))
# the apostrophe, which the owner's stat names need: the comma, up at the top
for f in 'GWARY':
    im = Image.open(os.path.join(OUT, 'RQC%s044.png' % f)); b = im.getbbox(); t = Image.new('RGBA', im.size)
    ref = Image.open(os.path.join(OUT, 'RQC%s065.png' % f)).getbbox(); t.paste(im.crop(b), (b[0], ref[1])); t.save(os.path.join(OUT, 'RQC%s039.png' % f))

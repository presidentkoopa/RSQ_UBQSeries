#!/usr/bin/env python3
"""gen_revivefire.py -- RSQ Score's revival fire sprites, drawn by the PSX Doom fire algorithm.

    python3 tools/revivefire/gen_revivefire.py            writes Score/sprites/revivefire/
    python3 tools/revivefire/gen_revivefire.py --sheet    also writes a contact sheet to /tmp/revivefire_sheet.png

The algorithm is the one PSX Doom (and Doom 64) drew its title fire with, as Fabien Sanglard's write-up describes it:
a grid of heat values 0..36, a hot source row at the bottom, and every cell copied one row up, jittered sideways at
random and cooled by a random step; each value is drawn as one color of a 37-color palette. Nothing is copied from
any game: the code is ours and the palette is the 37-color ramp written out below. Fixed seed, so a rerun gives the
same files.

What it writes (all fullbright in the game, transparent background, PNG grAb offsets):
  RVF1..RVF6  A-P   flame tongues, 16 frames each, bottom-centered: 1 thin, 2 fat, 3 short, 4 medium, 5 forked,
                    6 tall (the finale's column)
  RVF7        A-H   the ember ring, a flat sprite: the same fire run round a circle, licking outward, centered
  RVF8        A-C   scorch marks, flat, centered (shared by both sets)
  RVF9        A-L   chunks: square embers of big pixels (2 x 2 each), 3 shapes x 4 heats (white-hot, yellow, orange,
                    deep red), centered
  RVB1..RVB7, RVB9  the same tongues, ring and chunks in the blue "soul fire" palette
"""
import os, sys, math, random, struct
import numpy as np
from PIL import Image, PngImagePlugin

HUB = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(HUB, 'Score', 'sprites', 'revivefire')

# The 37-color fire ramp (black, deep reds, orange, yellow, the warm pale top, white)
P = [(7,7,7),(31,7,7),(47,15,7),(71,15,7),(87,23,7),(103,31,7),(119,31,7),(143,39,7),(159,47,7),(175,63,7),
     (191,71,7),(199,71,7),(223,79,7),(223,87,7),(223,87,7),(215,95,7),(215,103,15),(207,111,15),(207,119,15),
     (207,127,15),(207,135,23),(199,135,23),(199,143,23),(199,151,31),(215,159,31),(223,167,39),(231,175,47),
     (235,183,55),(239,191,63),(243,199,79),(247,207,95),(251,215,111),(207,207,111),(223,223,159),(239,239,199),
     (255,255,255),(255,255,255)]
P = np.array(P, np.uint8)
# soul fire: the same ramp with red and blue swapped, a little green from the red, and the low end lifted into blue
BLUE = np.array([(min(255, int(b)), min(255, int(g * 0.9 + r * 0.1)), min(255, int(r * 0.6 + 80 * (i > 3))))
                 for i, (r, g, b) in enumerate(P)], np.uint8)

FRAMES = 16
LETTERS = 'ABCDEFGHIJKLMNOP'


def step(fire, f, srcs, cool, sidek, wave, rng):
    """One PSX fire step. fire[0] is the top row, fire[-1] the source row. `cool`: how much heat a cell loses on average
    as it rises a row (so the flame reaches about 36 / cool rows); Sanglard's own fire is 0.5."""
    H, W = fire.shape
    src = np.zeros(W, int)
    for cx, sw in srcs:
        w = sw + rng.uniform(-0.8, 0.8)                     # the source breathes a little
        for x in range(W):
            if abs(x + 0.5 - cx) < w:
                src[x] = 36 if rng.random() > 0.12 else 33
    fire[-1] = src
    # Sanglard's spreadFire, in place, column by column, each row written from the row under it: a cell's heat goes up
    # one row to x - r + 1 (r = 0..3 at random) and cools by r & 1. Ours spreads it -1..+1 (no lean), adds the sway
    # (row by row) and extra cooling away from the source, which narrows the sheet of fire into a tongue.
    for x in range(W):
        for y in range(1, H):
            v = fire[y, x]
            if v == 0:
                fire[y - 1, x] = 0
                continue
            sw_ = math.sin(y * 0.22 - f * 0.35)
            r = rng.randint(0, 3)
            o = rng.randint(-1, 1)                          # Sanglard's r - 1 leans left; ours stands up straight
            if sw_ > wave and rng.random() < 0.5: o += 1
            elif sw_ < -wave and rng.random() < 0.5: o -= 1
            dx = min(W - 1, max(0, x + o))
            side = min(abs(dx + 0.5 - cx) / max(1.0, sw * 2.0) for cx, sw in srcs)
            if cool <= 0.5: d = (r & 1) * (1 if rng.random() < cool * 2 else 0)
            else: d = (r & 1) + (1 if rng.random() < cool - 0.5 else 0)
            d += (1 if rng.random() < side * side * sidek else 0) + (1 if rng.random() < side * side * sidek * 0.5 else 0)
            fire[y - 1, dx] = max(0, v - d)
    return fire


def tongue(W, H, srcs, cool, sidek=0.9, wave=0.6, seed=1, burn=70):
    rng = random.Random(seed)
    fire = np.zeros((H + 1, W), int)                         # one extra row: the source, cropped off
    out = []
    f = 0
    for _ in range(burn):
        fire = step(fire, f, srcs, cool, sidek, wave, rng); f += 1
    for _ in range(FRAMES):
        fire = step(fire, f, srcs, cool, sidek, wave, rng); f += 1
        fire = step(fire, f, srcs, cool, sidek, wave, rng); f += 1   # two fire steps a frame: a frame is shown 2 tics
        out.append(fire[:-1].copy())
    # soften the loop's seam: the last 3 frames take more and more of their pixels from the first frame
    nr = np.random.RandomState(seed)
    for k in range(3):
        a = (k + 1) / 4.0
        i = FRAMES - 3 + k
        out[i] = np.where(nr.rand(*out[i].shape) < a, out[0], out[i])
    return out


def ring(n=8, size=128, r0=48, depth=12, seed=7):
    """The fire run in a strip and wrapped round a circle: low flames licking outward from radius r0."""
    rng = random.Random(seed)
    W = int(2 * math.pi * (r0 + depth / 2))
    fire = np.zeros((depth + 1, W), int)
    frames = []
    f = 0
    for i in range(40 + n):
        fire[-1] = [rng.choice((36, 36, 30, 24, 0)) for _ in range(W)]
        nf = np.zeros_like(fire)
        for y in range(depth):
            for x in range(W):
                v = fire[y + 1, x]
                if v == 0:
                    continue
                r = rng.randint(0, 3)
                dx = (x - r + 1) % W                        # wraps: it is a circle
                nf[y, dx] = max(nf[y, dx], v - (r & 1) - (1 if rng.random() < 0.9 else 0) - rng.randint(0, 1))
        nf[-1] = fire[-1]
        fire = nf
        if i >= 40:
            frames.append(fire.copy())
    out = []
    c = size / 2.0
    for fr in frames:
        img = np.zeros((size, size), int)
        for py in range(size):
            for px in range(size):
                dx, dy = px + 0.5 - c, py + 0.5 - c
                rr = math.hypot(dx, dy)
                k = rr - r0
                if k < 0 or k >= depth + 1:
                    continue
                row = depth - int(k)                         # the source row at r0, flames outward
                col = int((math.atan2(dy, dx) + math.pi) / (2 * math.pi) * W) % W
                img[py, px] = fr[min(depth, row), col]
        out.append(img)
    return out


def scorch(seed, size=40):
    rng = random.Random(seed)
    c = size / 2.0
    a = np.zeros((size, size), float)
    blobs = [(rng.uniform(-5, 5), rng.uniform(-5, 5), rng.uniform(5, 10)) for _ in range(5)]
    for py in range(size):
        for px in range(size):
            v = 0
            for bx, by, br in blobs:
                d = math.hypot(px - c - bx, py - c - by) / br
                v = max(v, 1 - d)
            if v > 0 and rng.random() < 0.15 + v:
                a[py, px] = min(1, v * 1.6) * rng.uniform(0.6, 1.0)
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., 0] = 14; rgba[..., 1] = 10; rgba[..., 2] = 8
    rgba[..., 3] = (a * 220).astype(np.uint8)
    return rgba


def chunks():
    """3 shapes x 4 heats, 8 x 8 px of 2 x 2 cells: frame = shape * 4 + heat. A cell cools from the middle outward."""
    out = []
    heats = [(36, 30), (30, 22), (20, 12), (10, 4)]            # (core, rim) palette indices for each heat
    for sh in range(3):
        rng = random.Random(900 + sh)
        on = [[rng.random() < (0.95 if (1 <= cx <= 2 and 1 <= cy <= 2) else 0.45) for cx in range(4)] for cy in range(4)]
        rim = [[rng.random() < 0.5 for _ in range(4)] for _ in range(4)]
        for core, edge in heats:
            img = np.zeros((8, 8), int)
            for cy in range(4):
                for cx in range(4):
                    if not on[cy][cx]: continue
                    inner = 1 <= cx <= 2 and 1 <= cy <= 2
                    v = core if inner else (edge if rim[cy][cx] else (core + edge) // 2)
                    img[cy * 2:cy * 2 + 2, cx * 2:cx * 2 + 2] = v
            out.append(img)
    return out


def to_rgba(heat, pal):
    h = np.clip(heat, 0, 36)
    rgba = np.zeros(h.shape + (4,), np.uint8)
    rgba[..., :3] = pal[h]
    alpha = np.where(h >= 3, 255, np.where(h == 2, 200, np.where(h == 1, 120, 0)))
    rgba[..., 3] = alpha
    return rgba


def save(rgba, name, ox, oy):
    info = PngImagePlugin.PngInfo()
    info.add(b'grAb', struct.pack('>ii', ox, oy))
    Image.fromarray(rgba, 'RGBA').save(os.path.join(OUT, name + '.png'), pnginfo=info, optimize=True)


# (sprite number, what, W, H, sources [(cx, half width)], reach (of H), side cooling, sway threshold)
TONGUES = [
    (1, 'thin',   24, 64, [(12, 2.5)],          0.95, 1.4, 0.6),
    (2, 'fat',    40, 56, [(20, 7.5)],          0.95, 1.2, 0.6),
    (3, 'short',  32, 40, [(16, 5.0)],          0.95, 1.2, 0.6),
    (4, 'medium', 32, 64, [(16, 4.5)],          0.95, 1.4, 0.6),
    (5, 'forked', 40, 64, [(13, 3.0), (27, 3.0)], 0.95, 1.4, 0.5),
    (6, 'tall',   32, 96, [(16, 5.5)],          0.95, 1.2, 0.35),
]


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.endswith('.png'):
            os.remove(os.path.join(OUT, f))
    sheet = []
    for num, what, W, H, srcs, reach, sidek, wave in TONGUES:
        frames = tongue(W, H, srcs, 36.0 / (reach * H), sidek, wave, seed=100 + num)
        for i, fr in enumerate(frames):
            save(to_rgba(fr, P), 'RVF%d%s0' % (num, LETTERS[i]), W // 2, H)
            save(to_rgba(fr, BLUE), 'RVB%d%s0' % (num, LETTERS[i]), W // 2, H)
        sheet.append(frames)
        print('tongue %d (%s) %dx%d, %d frames' % (num, what, W, H, len(frames)))
    rings = ring()
    for i, fr in enumerate(rings):
        save(to_rgba(fr, P), 'RVF7%s0' % LETTERS[i], 64, 64)
        save(to_rgba(fr, BLUE), 'RVB7%s0' % LETTERS[i], 64, 64)
    print('ember ring 128x128, %d frames' % len(rings))
    for i, fr in enumerate(chunks()):
        save(to_rgba(fr, P), 'RVF9%s0' % LETTERS[i], 4, 4)
        save(to_rgba(fr, BLUE), 'RVB9%s0' % LETTERS[i], 4, 4)
    print('chunks: 12')
    for i in range(3):
        save(scorch(30 + i), 'RVF8%s0' % LETTERS[i], 20, 20)
    print('scorch marks: 3')
    if '--sheet' in sys.argv:
        S = 3
        cols = []
        for pal in (P, BLUE):
            for frames in sheet:
                for k in (0, 5, 10):
                    cols.append(Image.fromarray(to_rgba(frames[k], pal), 'RGBA'))
        cols.append(Image.fromarray(to_rgba(rings[0], P), 'RGBA'))
        Wt = sum(c.width * S + 6 for c in cols); Ht = max(c.height * S for c in cols)
        bg = Image.new('RGBA', (Wt, Ht), (20, 18, 24, 255)); x = 0
        for c in cols:
            c2 = c.resize((c.width * S, c.height * S), Image.NEAREST)
            bg.alpha_composite(c2, (x, Ht - c2.height)); x += c2.width + 6
        bg.convert('RGB').save('/tmp/revivefire_sheet.png')
        print('sheet /tmp/revivefire_sheet.png')


if __name__ == '__main__':
    main()

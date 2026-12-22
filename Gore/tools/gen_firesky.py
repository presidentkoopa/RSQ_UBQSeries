#!/usr/bin/env python3
"""gen_firesky.py -- the fire sky of Doom 64: Unseen Evil as one picture of ready-made frames (zscript/rsqgo/firesky.zs).

Its own script works the fire out in play: 64 x 128 cells, each a script call, then each drawn as a 1 x 1 square, every second tic, on
every map. That is 83% of the game's logic on the maps that show it and on those that do not (rig, 2026-12-22). This runs the same rule
once, here: the cell below, less 0 or 1, blown -2 to +1 sideways; the bottom row at 16; the first 17 of its colors. The dice are made
to repeat after N steps, and since a cell knows only what is below it, the fire then repeats exactly: a loop with no seam.

  usage: python3 Gore/tools/gen_firesky.py      writes graphics/rsqgo/firesky.png (needs Pillow)
"""
import os
import random

from PIL import Image

W, H, N, COLS = 64, 128, 128, 16        # 128 steps of 2 tics: 7.3 seconds
PAL = [(0, 0, 0), (0x1F, 7, 7), (0x2F, 0xF, 7), (0x47, 0xF, 7), (0x57, 0x17, 7), (0x67, 0x1F, 7), (0x77, 0x1F, 7), (0x8F, 0x27, 7),
       (0x9F, 0x2F, 7), (0xAF, 0x3F, 7), (0xBF, 0x47, 7), (0xC7, 0x47, 7), (0xDF, 0x4F, 7), (0xDF, 0x57, 7), (0xDF, 0x57, 7), (0xD7, 0x5F, 7),
       (0xD7, 0x5F, 7)]


def main():
    rnd = random.Random(64)
    dice = [[rnd.randrange(256) for _ in range(W * H)] for _ in range(N)]
    f = [0] * (W * H)
    f[(H - 1) * W:] = [16] * W
    prev = None
    for lap in range(12):
        shots = []
        for t in range(N):
            d = dice[t]
            for x in range(W):
                for y in range(1, H):
                    s = y * W + x
                    p = f[s]
                    if p:
                        r = d[s]
                        f[(y - 1) * W + ((x - (r & 3) + 1) & (W - 1))] = p - (r & 1)
                    else:
                        f[s - W] = 0
            shots.append(bytes(f))
        if shots == prev:
            break
        prev = shots
    else:
        raise SystemExit('it does not repeat')
    top = min(i // W for s in shots for i, v in enumerate(s) if v)
    top -= top % 8
    h = H - top
    im = Image.new('P', (W * COLS, h * (N // COLS)))
    im.putpalette([c for q in PAL for c in q])
    for t, s in enumerate(shots):
        im.paste(Image.frombytes('P', (W, h), s[top * W:]), ((t % COLS) * W, (t // COLS) * h))
    out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'graphics', 'rsqgo', 'firesky.png')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    im.save(out, optimize=True, bits=8)
    print('repeats after lap', lap, '| flames in rows', top, 'to', H, '| picture', im.size, os.path.getsize(out), 'bytes')


main()

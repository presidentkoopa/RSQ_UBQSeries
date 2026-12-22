#!/usr/bin/env python3
# TOOL ONLY. The radio (zscript/rsqas/radio.zs), after the owner's picture 32 (2026-12-22 13:23), in the neon halls' steel and tubes (hallart.py).
#   python3 tools/arcade/radio_art.py [OTEX folder]   -> graphics/rsqas/radio/*.png, zscript/rsqas/RSQASRM.txt (how loud our own song is, a digit each 3 tics)
# The panel is 1740 x 1100, as in his picture; radio.zs uses the same numbers.
import os, subprocess
import numpy as np
from PIL import Image
import hallart as H
OUT = os.path.join(H.MOD, 'graphics', 'rsqas', 'radio'); os.makedirs(OUT, exist_ok=True)
F = np.float32
COL = [(1., .30, .92), (.22, .55, 1.), (.52, .30, 1.), (.32, .95, .22), (1., .66, .14), (1., .20, .14)]     # pink, blue, violet, green, amber, red


def sd(w, h, x0, y0, x1, y1, r):                        # distance from a rounded box, minus inside
    y, x = np.mgrid[0:h, 0:w].astype(F)
    dx = np.abs(x - (x0 + x1) / 2) - ((x1 - x0) / 2 - r); dy = np.abs(y - (y0 + y1) / 2) - ((y1 - y0) / 2 - r)
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r


def steel(w, h, n):
    a = H.lum(H.art(n)); a = np.kron(a, np.ones((2, 2), F)); a = np.tile(a, (h // a.shape[0] + 1, w // a.shape[1] + 1))[:h, :w]
    return np.clip(a * 1.6, 0, 1)[..., None]


def out(name, rgb, al):
    a = (np.clip(np.dstack([rgb, al]), 0, 1) * 255).astype(np.uint8)
    Image.fromarray(a).save(os.path.join(OUT, name + '.png'))


def framed(d, o, t, m):                                 # body o inside d < 0, tube light t over it and a little past it; m the margin outside
    inn = np.clip(.5 - d, 0, 1); hal = t.max(2) * np.clip((m - d) / m, 0, 1); al = np.maximum(inn, np.clip(hal * 1.2, 0, 1))
    return np.where((d < 0)[..., None], o + t, t / np.maximum(t.max(2), .01)[..., None]), al


def panel():
    w, h = 1800, 1160; d = sd(w, h, 30, 30, 1770, 1130, 26); y = np.linspace(0, 1, h, dtype=F)[:, None, None]
    V = np.array(H.PAL['V']['tube'], F)
    o = steel(w, h, 'OMETLC57') * (np.array((.30, .27, .42), F) * (1.1 - y * .75) + V * np.exp(-np.abs(d) / 60)[..., None] * .8)
    t = H.neon(np.abs(d), V, 5.)
    g = sd(w, h, 85, 85, 1715, 295, 12); A = np.array(COL[4], F)                                     # the display
    o = np.where((g < 0)[..., None], np.array((.045, .022, .008), F) + A * np.exp(-np.abs(g) / 26)[..., None] * .30, o); t += H.neon(np.abs(g), A, 3.4) * np.where(g < 0, .8, 1.)[..., None]
    for i in range(65):                                                                              # the dial's marks
        x = 130 + i * 24; big = i % 8 == 0; o[(222 if big else 240):264, x:x + (5 if big else 3)] = A * (.95 if big else .5)
    k = sd(w, h, 360, 930, 1440, 1068, 10)                                                           # the meter's glass
    o = np.where((k < 0)[..., None], np.array((.012, .010, .025), F), o); t += H.neon(np.abs(k), V, 1.6) * .6
    out('RQRDP', *framed(d, o, t, 28))


def cards():
    for n, hh in ((4, 258), (6, 172)):
        for i, c in enumerate(COL):
            for lit in (0, 1):
                m = 16; w, h = 803 + 2 * m, hh + 2 * m; d = sd(w, h, m, m, w - m, h - m, 14); C = np.array(c, F); y = np.linspace(0, 1, h, dtype=F)[:, None, None]
                o = steel(w, h, 'OMETLC43') * C * ((.62 - .3 * y) if lit else (.22 - .12 * y)) + C * np.exp(-np.abs(d) / 34)[..., None] * (.55 if lit else .16) + .012
                t = H.neon(np.abs(d), C, 5. if lit else 2.) * (1. if lit else .7)
                out('RQRD%d%d%d' % (n, i, lit), *framed(d, o, t, 15))


def knob():
    w = 176; y, x = np.mgrid[0:w, 0:w].astype(F) - (w - 1) / 2; r = np.hypot(x, y); a = np.arctan2(y, x)
    V = np.array((.62, .56, .80), F)
    face = np.where(r < 40, .34 - (x + y) / 420, np.where(r < 64, (.72 - (x + y) / 330) * (.86 + .14 * np.sign(np.cos(a * 30))), .05))
    o = face[..., None] * V * 1.15 + np.exp(-np.abs(r - 40) / 1.6)[..., None] * -.25
    p = np.hypot(x, np.maximum(0, np.maximum(-58 - y, y + 16)))
    t = H.neon(np.abs(r - 71), H.PAL['V']['tube'], 2.6) * .9; m = H.neon(np.where(r < 66, p, 99.), (1., .16, .08), 5.)
    rgb, al = framed(r - 72, o, t, 14)
    im = Image.fromarray((np.clip(np.dstack([rgb, al]), 0, 1) * 255).astype(np.uint8)); base = np.asarray(im).astype(F) / 255
    pm = Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8))
    for i in range(24):                                 # the light on it stays, the red mark goes round
        q = np.asarray(pm.rotate(-15 * i, Image.BICUBIC)).astype(F) / 255; b = q.max(2)[..., None]
        out('RQRDK%02d' % i, base[..., :3] * (1 - b * .9) + q, base[..., 3])


def small():
    A = np.array((1., .80, .38), F); w = np.zeros((16, 8, 3), F) + A; out('RQRDW', w, np.ones((16, 8), F))         # a piece of the wave
    d = np.abs(np.mgrid[0:210, 0:40][1].astype(F) - 19.5); t = H.neon(d, (1., .14, .07), 4.5); out('RQRDN', t / np.maximum(t.max(2), .01)[..., None], np.clip(t.max(2) * np.clip((19 - d) / 8, 0, 1) * 1.1, 0, 1))
    for n in range(11):                                 # the meter's column, n lit of 10
        a = np.zeros((120, 18, 4), F)
        for k in range(10):
            c = (.24, 1., .36) if k < 6 else (1., .92, .22) if k < 8 else (1., .24, .14); y = 120 - 12 * (k + 1)
            a[y + 2:y + 11, :, :3] = np.array(c, F) * (1. if k < n else .10); a[y + 2:y + 11, :, 3] = 1
        out('RQRDM%02d' % n, a[..., :3], a[..., 3])


def song():
    f = os.path.join(H.MOD, 'music', 'RSQASRM.ogg')
    a = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', '22050', '-f', 's16le', '-'], stdout=subprocess.PIPE, check=True).stdout, np.int16).astype(F)
    n = int(22050 * 3 / 35.); k = len(a) // n; e = np.sqrt((a[:k * n].reshape(k, n) ** 2).mean(1)); e = np.clip((e / np.percentile(e, 97)) ** 1.3, 0, 1)
    open(os.path.join(H.MOD, 'zscript', 'rsqas', 'RSQASRM.txt'), 'w').write(''.join('%d' % round(v * 9) for v in e)); print('song', len(a) / 22050., 's', k)


panel(); cards(); knob(); small(); song()

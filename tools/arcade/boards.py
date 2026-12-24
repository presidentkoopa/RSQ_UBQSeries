#!/usr/bin/env python3
"""TOOL ONLY. WHAT CHANGES OUTSIDE THE LOUNGE'S WINDOW FROM BOARD TO BOARD (owner 2026-12-24 07:24: "maybe big changes happen in the room between 5 map runs"; 08:33: "window changes"):
rain, a blackout, the city on fire. The rain, the
lightning, the ash, the embers, their sounds and the skies are RSQ ENVIRONMENT'S OWN (08:37: "do not generate weather get it from RSQ Environment"): nothing of them is made here. And THANKS FOR PLAYING! in the turquoise hall (08:33).
    python3 boards.py            models, pictures, MODELDEF.boards, GLDEFS.boards
The road, the lamps, the clear skies: highway.py. The script: zscript/rsqas/window.zs (its tables have twelve looks: five clear hours, five in rain, the blackout, the fire)."""
import math, os, sys
import numpy as np
from PIL import Image, ImageFilter
import highway as H
from highway import MOD, OUT, quads_md3, box, noise
AT = (1578., 250.)                                       # where all that is wide hangs from (window.zs Set): the strip against the glass that has no haze
r = np.random.RandomState(24)
pic = lambda a, *p: Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(MOD, *p), optimize=True)
D = ["// Written by tools/arcade/boards.py: rain, the blackout and the burning city outside the lounge's window (zscript/rsqas/window.zs)"]; G = ["// Written by tools/arcade/boards.py"]


def model(cls, md3, skin, frame=0, k=1.0):
    D.append('Model %s\n{\n\tPath "models/rsqas/road"\n\tModel 0 "%s.md3"\n\tSkin 0 "%s.png"\n\tScale %.4g %.4g %.4g\n\tNOPERPIXELLIGHTING\n\tDONTCULLBACKFACES\n\tFrameIndex BAL1 %s 0 0\n}' % (cls, md3, skin, k, k, k * 1.2, chr(65 + frame)))
def shader(skin, fp): G.append('HardwareShader Texture "models/rsqas/road/%s.png" { Shader "shaders/rsqas/%s.fp" }' % (skin, fp))


WET = dict(dawn=(150, 124, 128), morning=(150, 164, 178), afternoon=(164, 160, 150), dusk=(150, 84, 84), night=(80, 84, 170))
HOURS = list(WET)


def skies():
    """a second bowl round the window for RSQ Environment's own moving skies (his, 08:37: "do not generate weather get it from RSQ Environment"): its pictures stay in its pack, 64 to a sky.
    They are 360 degrees wide and 45 high; hung low, so that it is mostly cloud over the road"""
    R, base = 3440., -640.; n, m = 48, 48; prof = [(1., base)] + [(math.cos(t), 1750 * math.sin(t)) for t in np.linspace(0, math.pi / 2, m)]
    for md3, low, u0 in (('skyenv', -13., .55), ('skyenv2', -27., .30)):                                    # (the stars have higher mountains: they hang lower)
        def v(q):                                                                                            # over its top edge the picture goes on as its own reflection
            e = (math.degrees(math.atan2(q[1] * 1.2 - 60, max(1, q[0] * R))) - low) / 45.; return min(.995, max(.006, 1 - e if e <= 1 else e - 1))
        Q = []
        for i in range(len(prof) - 1):
            for k in range(n):
                a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n; f = lambda q, t: (q[0] * R * math.cos(t) / 8, q[0] * R * math.sin(t) / 8, q[1] / 8); u = lambda j: u0 - j / n
                Q.append(([f(prof[i], a), f(prof[i], b), f(prof[i + 1], b), f(prof[i + 1], a)], [(u(k), v(prof[i])), (u(k + 1), v(prof[i])), (u(k + 1), v(prof[i + 1])), (u(k), v(prof[i + 1]))], (0, 0, 1)))
        quads_md3(os.path.join(OUT, md3 + '.md3'), 'sky', Q)
    for cls, name in (('Gray', 'RSKEO'), ('Storm', 'RSKES'), ('Stars', 'RSKEV'), ('Smoke', 'RSKMS')):
        for i in range(64): spr = 'BAL1' if i < 26 else 'BAL2' if i < 52 else 'BAL7'; D.append('Model RSQAS_Sky%s\n{\n\tPath "models/rsqas/road"\n\tModel 0 "%s.md3"\n\tPath "textures/rsenv/sky"\n\tSkin 0 "%s%02d.png"\n\tScale 8 8 8\n\tNOPERPIXELLIGHTING\n\tDONTCULLBACKFACES\n\tFrameIndex %s %s 0 0\n}' % (cls, 'skyenv2' if cls == 'Stars' else 'skyenv', name, i + 1, spr, chr(65 + i % 26)))
    # the light through the window in each of the seven new looks
    val = lambda k: np.asarray(Image.open(os.path.join(OUT, 'pane_%s.png' % k)).convert('RGB'), float).max(2, keepdims=True) / max(H.FALL[k])
    for i, k in enumerate(HOURS): pic(val(k) * WET[k], 'models', 'rsqas', 'road', 'pane_rain_%s.png' % k); model('RSQAS_WindowPane', 'light_' + k, 'pane_rain_' + k, 5 + i)
    pic(val('night') * (74, 100, 190), 'models', 'rsqas', 'road', 'pane_dark.png'); model('RSQAS_WindowPane', 'light_night', 'pane_dark', 10)
    pic(val('night') * (255, 96, 34), 'models', 'rsqas', 'road', 'pane_fire.png'); model('RSQAS_WindowPane', 'light_dusk', 'pane_fire', 11)
    # a hanging lamp whose light is out
    S = np.asarray(Image.open(os.path.join(OUT, 'pendant.png')).convert('RGB'), float).copy(); S[:, 128:] *= (.16, .17, .20); pic(S, 'models', 'rsqas', 'road', 'pendant_off.png')
    D.append('Model RSQAS_Pendant\n{\n\tPath "models/rsqas/road"\n\tModel 0 "pendant.md3"\n\tSkin 0 "pendant_off.png"\n\tNOPERPIXELLIGHTING\n\tDONTCULLBACKFACES\n\tFrameIndex BAL1 B 0 0\n}')


def city():
    """plain dark blocks a long way beyond the road, on part of a circle round the window; the fires on five of its quarters, one more each map"""
    N, T = 8, 128; A = np.zeros((512, N * T, 3))
    for i in range(N):                                   # eight fronts: dark, some windows still lit, some with fire behind them
        x0 = i * T; base = np.array((15, 10, 13.)) * (.8 + .5 * r.rand()); A[:, x0:x0 + T] = base * (.8 + .4 * noise(512, T, r, 16)[..., None]); cw, ch = (8, 10) if i % 3 else (12, 9)
        burn = r.rand() * 380 + 60
        for y in range(8, 500, ch):
            for x in range(6, T - 8, cw):
                near = math.exp(-((y - burn) / 46.) ** 2); p = r.rand()
                if p < .06 + .62 * near: A[y:y + ch - 5, x0 + x:x0 + x + cw - 4] = np.array((255, 120, 36) if r.rand() < .35 + near else (210, 150, 80)) * (.35 + .65 * r.rand())
                else: A[y:y + ch - 5, x0 + x:x0 + x + cw - 4] = (7, 6, 9)
    low = np.linspace(0, 1, 512)[:, None, None] ** 3; pic(A * (1 - .8 * low) + low * (150, 54, 20), 'models', 'rsqas', 'road', 'city.png')
    Q, tops = [], []
    for row, R0 in ((0, 3000), (1, 2650)):
        a = -78.
        while a < 78:
            w, d = r.uniform(110, 230), r.uniform(100, 170); mid = math.exp(-((a - 8) / 34.) ** 2); h = r.uniform(180, 420) * (1 - .25 * row) + mid * r.uniform(60, 560) * (1 if row == 0 else .55); R1 = R0 + r.uniform(-90, 90); t = math.radians(a); cx, cy = R1 * math.cos(t), R1 * math.sin(t); i = r.randint(N)
            parts = [(w, d, -640, h)]
            if r.rand() < .35: parts = [(w, d, -640, h * .72), (w * .62, d * .62, h * .72, h)]
            if r.rand() < .30: parts.append((5, 5, parts[-1][3], parts[-1][3] + r.uniform(40, 130)))
            for pw, pd, z0, z1 in parts:
                for c, uv, n in box(-pd / 2, -pw / 2, z0, pd / 2, pw / 2, z1, (i + .01) / N, (i + .99) / N, max(0, 1 - (z1 + 640) / 1700.), 1 - (z0 + 640) / 1700.):
                    if n[2] < 0 or n[0] > .5: continue
                    f = lambda p: ((cx + p[0] * math.cos(t) - p[1] * math.sin(t)) / 8, (cy + p[0] * math.sin(t) + p[1] * math.cos(t)) / 8, p[2] / 8); Q.append(([f(p) for p in c], uv if n[2] == 0 else [(.002, .02)] * 4, (n[0] * math.cos(t) - n[1] * math.sin(t), n[0] * math.sin(t) + n[1] * math.cos(t), n[2])))
            tops.append((a, R1 - d, h, w)); a += math.degrees((w + r.uniform(4, 60)) / R1)
    print('the city:', len(tops), 'blocks,', quads_md3(os.path.join(OUT, 'city.md3'), 'city', Q), 'triangles'); model('RSQAS_RoadCity', 'city', 'city', 0, 8.)
    pic(np.full((8, 8, 3), 235., float), 'models', 'rsqas', 'road', 'flame.png'); shader('flame', 'flame')
    for g, (lo, hi, n) in enumerate(((14, 30, 3), (-26, -8, 3), (34, 58, 3), (-60, -30, 4), (-10, 16, 4))):
        Q = []; pool = [t for t in tops if lo <= t[0] <= hi]; r.shuffle(pool)
        for a, R1, h, w in pool[:n]:
            s = w * r.uniform(1.5, 2.5); tall = s * r.uniform(1.2, 1.7); z = h - tall * r.uniform(.28, .55); R2 = R1 - 40; t = math.radians(a); cx, cy = R2 * math.cos(t), R2 * math.sin(t); f = lambda o, z: ((cx - o * math.sin(t)) / 8, (cy + o * math.cos(t)) / 8, z / 8)
            Q.append(([f(-s / 2, z), f(s / 2, z), f(s / 2, z + tall), f(-s / 2, z + tall)], [(0, 1), (1, 1), (1, 0), (0, 0)], (-math.cos(t), -math.sin(t), 0)))
        quads_md3(os.path.join(OUT, 'fire_%d.md3' % g), 'fire', Q); model('RSQAS_RoadFire', 'fire_%d' % g, 'flame', g, 8.)


def thanks():
    """THANKS FOR PLAYING! in the title's thin letters, white, in its own light (halls.zs)"""
    import importlib.util
    s = importlib.util.spec_from_file_location('thin', os.path.join(H.HERE, '..', '..', 'design', 'arcade_systems', 'art_scripts', 'thin.py')); thin = importlib.util.module_from_spec(s); s.loader.exec_module(thin)
    W, Hh = 1024, 384; M = np.zeros((Hh * 2, W * 2), np.uint8); k, t, sp = 23.2, 12, 28
    for row, line in enumerate(('THANKS FOR', 'PLAYING!')):
        m = thin.line(line, k, t, sp); m = m[:, :np.nonzero(m.any(0))[0].max() + 1]; y, x = 96 + row * 300, (W * 2 - m.shape[1]) // 2; M[y:y + m.shape[0], x:x + m.shape[1]] |= (m[:Hh * 2 - y] * 255).astype(np.uint8)
    core = Image.fromarray(M).resize((W, Hh), Image.LANCZOS); g = lambda s: np.asarray(core.filter(ImageFilter.GaussianBlur(s)), float) / 255
    c = np.asarray(core, float) / 255; e = np.minimum(np.minimum(np.arange(W), np.arange(W)[::-1])[None] / 60., np.minimum(np.arange(Hh), np.arange(Hh)[::-1])[:, None] / 30.).clip(0, 1)
    out = c[..., None] * 255 + (g(5) * 1.1)[..., None] * (150, 210, 215) + (g(18) * 1.5 * e)[..., None] * (60, 170, 180); pic(out, 'graphics', 'rsqas', 'hall', 'RQHTHANK.png')
    import struct, zlib                                  # where it hangs from: the middle of its foot (without this the engine hangs it by its corner: seen in the run of 2026-12-24)
    p = os.path.join(MOD, 'graphics', 'rsqas', 'hall', 'RQHTHANK.png'); d = open(p, 'rb').read(); c = b'grAb' + struct.pack('>ii', W // 2, Hh); open(p, 'wb').write(d[:33] + struct.pack('>I', 8) + c + struct.pack('>I', zlib.crc32(c)) + d[33:])


if __name__ == '__main__':
    skies(); city(); thanks()
    open(os.path.join(MOD, 'MODELDEF.boards'), 'w').write('\n'.join(D) + '\n'); open(os.path.join(MOD, 'GLDEFS.boards'), 'w').write('\n'.join(G) + '\n')

#!/usr/bin/env python3
"""TOOL ONLY. THE TURNING HALLS (owner 2026-12-24 11:58: "can we make the floor a grated walkway and can each rectangle rotate at a slightly different rate?"): the frames, the grate and
its two lines of light, models/rsqas/hall/*, MODELDEF.halls, and the rings of light his steps throw. zscript/rsqas/halls.zs puts them up and turns them; the pit, the walk's solid (a floor
of its own that is not drawn) and its edges are mkroom.py's tube(). Heights here are true (map height x 1.2).

  Two sizes: 0 the green and the red hall, 1 the violet and the rainbow one, whose walk is wider (the dead lie on it). A frame is clear of the walk at every angle: half its height is more
  than the way from the axis to the walk's edge."""
import math, os
import numpy as np
from PIL import Image
from bake_marine import write_md3
A = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ArcadeSystems')) + '/'; O = A + 'models/rsqas/hall/'; os.makedirs(O, exist_ok=True)
AXIS = 52 * 1.2; SIZE = ((104, 77, 40), (108, 93, 64)); BAY = 96         # half the width and height inside; half the walk
for w, h, k in SIZE: assert h > math.hypot(AXIS, k) + 1, 'the frames meet the walk'
COLOR = dict(green=(24, 255, 70), lime=(150, 255, 24), red=(255, 26, 12), orange=(255, 120, 12), violet=(130, 50, 255), blue=(40, 110, 255), teal=(24, 230, 200), azure=(30, 150, 255), yellow=(255, 214, 30), pink=(255, 40, 160))


class Mesh:
    def __init__(s): s.v, s.n, s.t, s.f = [], [], [], []
    def quad(s, p, uv, n=(0, 0, 1)):
        i = len(s.v); s.v += p; s.t += uv; s.n += [n] * 4; s.f += [(i, i + 1, i + 2), (i, i + 2, i + 3)]
    def box(s, x0, x1, y0, y1, z0, z1, k=1 / 32, skip=''):
        P = lambda *c: [(x, y, z) for x, y, z in c]
        for name, c, n, a, b in (('x-', ((x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)), (-1, 0, 0), y1 - y0, z1 - z0), ('x+', ((x1, y1, z0), (x1, y0, z0), (x1, y0, z1), (x1, y1, z1)), (1, 0, 0), y1 - y0, z1 - z0),
                                 ('y-', ((x1, y0, z0), (x0, y0, z0), (x0, y0, z1), (x1, y0, z1)), (0, -1, 0), x1 - x0, z1 - z0), ('y+', ((x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)), (0, 1, 0), x1 - x0, z1 - z0),
                                 ('z-', ((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)), (0, 0, -1), x1 - x0, y1 - y0), ('z+', ((x0, y1, z1), (x1, y1, z1), (x1, y0, z1), (x0, y0, z1)), (0, 0, 1), x1 - x0, y1 - y0)):
            if name not in skip: s.quad(P(*c), [(0, 0), (a * k, 0), (a * k, b * k), (0, b * k)], n)
    def save(s, f):
        v = np.array(s.v, float); assert np.abs(v).max() < 511; write_md3(O + f, f[:-4], [(v, np.array(s.n, float))], [('m', np.arange(len(v)), s.f, s.t)]); print(f, len(s.f), 'triangles')


def frame(i):                                       # it lies across the way: x along the hall, y and z across it, its middle at 0
    w, h, _ = SIZE[i]; t, d = 7, 6; m = Mesh()
    for y0, y1, z0, z1 in ((-w - t, w + t, -h - t, -h), (-w - t, w + t, h, h + t), (-w - t, -w, -h, h), (w, w + t, -h, h)): m.box(-d, d, y0, y1, z0, z1)
    for z in range(-h + 14, h - 18, 32):            # clamps on its two sides, over the light
        for s in (-1, 1): m.box(-d - 1, d + 1, s * w - 5, s * w + 5, z, z + 9)
    m.save('frame%d.md3' % i); n = Mesh(); c = [(-w, -h), (w, -h), (w, h), (-w, h)]
    core, far = (0, .25), (.25, 1.)
    for (ay, az), (by, bz) in zip(c, c[1:] + c[:1]):
        l = math.hypot(by - ay, bz - az); ty, tz = (by - ay) / l, (bz - az) / l; iy, iz = -tz, ty            # inward
        E = lambda q, e: ((ay + iy * q - ty * e, az + iz * q - tz * e), (by + iy * q + ty * e, bz + iz * q + tz * e))
        a, b = E(.15, 0); n.quad([(-3.2, *a), (3.2, *a), (3.2, *b), (-3.2, *b)], [(core[0], .5), (core[1], .5), (core[1], .5), (core[0], .5)])                       # the tube, seen from inside
        for x in (-d - .15, d + .15):
            a, b = E(1.0, 1); q, r = E(-4.2, 4); n.quad([(x, *a), (x, *b), (x, *r), (x, *q)], [(core[0], .5), (core[0], .5), (core[1], .5), (core[1], .5)])           # and from the front
        a, b = E(17, -16); q, r = E(-20, 19); n.quad([(0, *a), (0, *b), (0, *r), (0, *q)], [(far[0], .5), (far[0], .5), (far[1], .5), (far[1], .5)])                 # its glow in the air
    n.save('neon%d.md3' % i)


def grate(i):                                       # one bay of the walk: x along, the top at 0
    k = SIZE[i][2]; m = Mesh(); n = 2 * k // 5
    for j in range(1, n): y = -k + j * 2 * k / n; m.box(0, BAY, y - .5, y + .5, -2.8, 0, 1 / 16, 'x-x+z-')
    for j in range(8): m.box(j * 12 + 5.5, j * 12 + 6.5, -k, k, -2.3, -.25, 1 / 16, 'y-y+z-')
    for s in (-1, 1): m.box(0, BAY, *sorted((s * k, s * (k + 4))), -6, 1.2, 1 / 16)
    m.save('grate%d.md3' % i); e = Mesh()
    for s in (-1, 1):
        y = s * (k + 2); e.quad([(0, y - 1, 1.35), (BAY, y - 1, 1.35), (BAY, y + 1, 1.35), (0, y + 1, 1.35)], [(0, .5), (0, .5), (.25, .5), (.25, .5)]); e.quad([(0, y - 9, 1.5), (BAY, y - 9, 1.5), (BAY, y + 9, 1.5), (0, y + 9, 1.5)], [(.25, .5), (.25, .5), (1, .5), (1, .5)])
    e.save('rail%d.md3' % i)


def skins():
    u = (np.arange(256) + .5) / 256; r = np.random.default_rng(5)
    for n, c in COLOR.items():
        core = np.clip(1 - np.abs(u[:64] * 8 - 1) ** 2.2, 0, 1); far = np.clip(1 - np.abs((u[64:] - .25) / .75 * 2 - 1), 0, 1) ** 2.6; c = np.array(c, float)
        a = np.concatenate((core[:, None] * c + (core[:, None] ** 5) * (255 - c) * .62, far[:, None] * c * .46)); Image.fromarray(np.repeat(np.clip(a, 0, 255).astype(np.uint8)[None], 8, 0)).save(O + 'neon_%s.png' % n)
    g = np.full((64, 64), 58.) + np.kron(r.normal(0, 5, (32, 32)), np.ones((2, 2))) + r.normal(0, 3, (64, 1)); g[[0, 1, 62, 63]] += 34; g[:, [0, 1, 62, 63]] += 34                    # steel, its edges rubbed bright
    Image.fromarray(np.clip(g[..., None] * (1., 1.02, 1.14), 0, 255).astype(np.uint8)).save(O + 'steel.png')
    # A STEP'S RING, in hard pixels as the series' effects are (lab/fx_lab/STYLE.md): 48 across, drawn four times as large
    y, x = np.mgrid[:48, :48] - 23.5; d = np.hypot(x, y)
    for k, n in dict(G='lime', R='orange', V='violet', A='teal', Z='pink').items():
        c = np.array(COLOR[n], float); im = np.zeros((48, 48, 4), np.uint8)
        for lo, hi, q, w in ((18, 23.4, .35, 0), (19.4, 22.4, .75, 0), (20.4, 21.6, 1, .75)): s = (d >= lo) & (d < hi); im[s] = (*np.clip(c * q + (255 - c) * w, 0, 255).astype(int), 255)
        p = A + 'graphics/rsqas/hall/RQHST%s.png' % k; Image.fromarray(im).resize((192, 192), Image.NEAREST).save(p)
        import struct, zlib                         # its middle is where it lies
        b = open(p, 'rb').read(); g_ = b'grAb' + struct.pack('>ii', 96, 96); open(p, 'wb').write(b[:33] + struct.pack('>I', 8) + g_ + struct.pack('>I', zlib.crc32(g_)) + b[33:])


def deff():
    o = ['// Written by tools/arcade/hallframes.py: the turning halls (zscript/rsqas/halls.zs)']
    def block(cls, mdl, skin, fr, turn=False): o.append('Model %s\n{\n\tPath "models/rsqas/hall"\n\tModel 0 "%s"\n\tSkin 0 "%s"\n%s\tDONTCULLBACKFACES\n\tNOPERPIXELLIGHTING\n\tFrameIndex BAL1 %s 0 0\n}' % (cls, mdl, skin, '\tUSEACTORROLL\n\tCORRECTPIXELSTRETCH\n' if turn else '', fr))
    for i in (0, 1):
        block('RSQAS_HallFrame', 'frame%d.md3' % i, 'steel.png', 'AB'[i], True); block('RSQAS_HallGrate', 'grate%d.md3' % i, 'steel.png', 'AB'[i])
        for j, n in enumerate(COLOR): block('RSQAS_HallNeon', 'neon%d.md3' % i, 'neon_%s.png' % n, chr(65 + i * 10 + j), True); block('RSQAS_HallRail', 'rail%d.md3' % i, 'neon_%s.png' % n, chr(65 + i * 10 + j))
    open(A + 'MODELDEF.halls', 'w').write('\n'.join(o) + '\n')


for i in (0, 1): frame(i); grate(i)
skins(); deff(); print(list(COLOR))

# TOOL ONLY. Writes ArcadeSystems/maps/RSQAMB.wad: AMBUSHED! (owner 2026-12-23 12:50: "AMBUSHED! or something, and this red hallway and this warning appears ...
# a center circular chamber with waist high cover some elevation and grapple ledges"), and the pictures only it uses (graphics/rsqas/ambush, TEXTURES.ambush),
# cut out of the red hall's own (hallart.py). rectmap.py is only read. zscript/rsqas/ambush.zs has these numbers too: change both.
#
#   the red hall   x -96..96, y -1500..-700, built as the break room's lanes are. He begins at its south end. Tags: 100 + bay its light, 131 the slab behind him,
#                  132 the slab before the chamber
#   the chamber    sixteen sides round (0, 0), 700 from the middle to a side. Side k's middle is at 22.5 * k degrees. Tag 140
#                    openings: 270 the hall, 90 the way on; the six gates 0 45 135 180 225 315, tags 121..126 in that order
#                    grapple ledges, 160 up (a running jump off the high platform tops out at 140): 67.5 157.5 247.5 337.5
#                    a platform 48 up in the west and one 80 up in the east, steps at both ends
#                    cover 26 high: four arcs at 240, four at 550
#                    over the middle a black box hangs out of the dark, 128 a side, its foot at 232: the big number is on its four sides
#   the way on     y 700..1500, tag 150 + bay, its slab 133; its red becomes green for the easier map (the script)
#   python3 tools/arcade/mkambush.py [picture.png]      (a plan of it, to look at)
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rectmap import RectMap  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.normpath(os.path.join(HERE, '..', '..', 'ArcadeSystems'))
R, SKY, DIVS = 700, 640, 32
BLACK, RED, WHITE = 'RQAC10', 'RQAC02', 'RQAC00'
WALLS = ('RQXAMW0', 'RQXAMW1', 'RQXAMW2')
STEEL, FLOOR = 'RQXHRT', 'RQXHRF00'
GATES = (0, 45, 135, 180, 225, 315)
GATEW, GATEH, SLAB, DEEP = 96, 124, 16, 200         # a gate: half its width, its height, the slab's thickness, how far back it goes
HALLH, BAY = 144, 96
COVER, LEDGE, LOW, HIGH = 26, 160, 48, 80


class AmbushMap(RectMap):
    """RectMap, and lines a player cannot cross but a monster can (the gates' mouths)."""
    def __init__(self, **k):
        super().__init__(**k)
        self.bars = []

    def udmf(self):
        text, nv, nl, ns = super().udmf()
        out, i, shut = [], 0, 0
        on = lambda c, bar: abs(math.dist(c, bar[0]) + math.dist(c, bar[1]) - math.dist(*bar)) < 0.01
        for line in text.split('\n'):
            if line.startswith('linedef {'):
                p, q, a, b = self.lines[i]
                i += 1
                if b >= 0 and any(on(p, bar) and on(q, bar) for bar in self.bars):
                    line = line[:-1] + 'blockplayers = true; }'
                    shut += math.dist(p, q)
            out.append(line)
        assert i == nl and abs(shut - sum(math.dist(*bar) for bar in self.bars)) < 0.1, (i, nl, shut)
        return '\n'.join(out), nv, nl, ns


def at(r, j):
    """the point at apothem r and division j (0..32, parts too) of the sixteen sides: odd j a corner, even j the middle of a side"""
    def one(i):
        a = math.radians(i * 360 / DIVS)
        q = r / math.cos(math.radians(360 / DIVS)) if i % 2 else r
        return q * math.cos(a), q * math.sin(a)
    lo = math.floor(j)
    p = one(lo % DIVS)
    if j == lo:
        return p
    q, u = one((lo + 1) % DIVS), j - lo
    return p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u


def cell(m, r0, r1, j0, j1, **k):
    js = [j0] + [j for j in range(math.floor(j0) + 1, math.ceil(j1))] + [j1]
    m.P([at(r1, j) for j in js] + [at(r0, j) for j in reversed(js)], **k)


def chamber(m):
    base = dict(ceil=SKY, ctex=BLACK, wall=WALLS[0], side=STEEL, tag=140)
    ground = dict(floor=0, ftex=FLOOR, light=176, **base)
    cover = dict(ground, floor=COVER, ftex=STEEL, side='RQXAMC', light=224)

    def band(r0, r1, marks, **plain):
        """a ring of the floor: `marks` (from, to, what) lie in it, the plain floor between them, never more than half a ring in one piece"""
        marks = sorted(marks, key=lambda q: q[0])
        for a, b, what in marks:
            cell(m, r0, r1, a, b, **what)
        ends = [(q[1], n[0]) for q, n in zip(marks, marks[1:])] + [(marks[-1][1], marks[0][0] + DIVS)] if marks else [(0, DIVS)]
        for a, b in ends:
            while b - a > 1e-6:
                e = min(b, a + DIVS / 4)
                cell(m, r0, r1, a, e, **plain)
                a = e

    # the middle: the box over it, white light in the floor under its edge, then the ground round it
    s = 64
    sq = [(s, s), (-s, s), (-s, -s), (s, -s)]                       # at divisions 4 12 20 28
    m.P(sq, **dict(ground, ceil=232, side=BLACK, wall=BLACK, light=200))
    for n in range(4):
        js = range(4 + 8 * n, 13 + 8 * n)
        m.P([sq[n]] + [at(124, j) for j in js] + [sq[(n + 1) % 4]], **ground)
    band(124, 130, [], **dict(ground, ftex=WHITE, light=255))
    band(130, 230, [], **ground)
    arcs = [(j - 1, j + 1, cover) for j in (4, 12, 20, 28)]
    band(230, 254, arcs, **ground)
    band(254, 330, [], **ground)

    # the two platforms, 330 to 470: the west one over divisions 14..18, the east one over 30..34; a line of light along the edges
    def platform(j0, j1, high, steps, face):
        top = dict(ground, floor=high, ftex=STEEL, side=face, light=208)
        out = [(j0, j1, top)]
        run = 26 / 78.5                                             # a step is about 26 deep
        for i in range(1, steps):
            f = dict(top, floor=round(high * (steps - i) / steps), side=STEEL)
            out += [(j1 + run * (i - 1), j1 + run * i, f), (j0 - run * i, j0 - run * (i - 1), f)]
        return out
    west, east = platform(14, 18, LOW, 2, 'RQXAML'), platform(30, 34, HIGH, 4, 'RQXAMH')
    for a, b, lit in ((330, 334, True), (334, 466, False), (466, 470, True)):
        marks = [(p, q, dict(k, ftex=RED, light=255) if lit else k) for p, q, k in west + east]
        band(a, b, marks, **ground)
    band(470, 538, [], **ground)
    band(538, 562, [(j - 1, j + 1, cover) for j in (2, 10, 18, 26)], **ground)
    band(562, 610, [], **ground)
    # the outer ring: the four high ledges, and the wall, a different brick on each side
    marks = []
    for side in range(16):
        w = dict(ground, wall=WALLS[side % 3])
        if side in (3, 7, 11, 15):
            w = dict(w, floor=LEDGE, ftex=STEEL, side='RQXAMK', light=208)
        marks.append((2 * side - 1, 2 * side + 1, w))
    band(610, R, marks, **ground)

    for n, deg in enumerate(GATES):
        a = math.radians(deg)
        e, o = (-math.sin(a), math.cos(a)), (math.cos(a), math.sin(a))
        q = lambda s, d: (round(o[0] * (R + d) + e[0] * s, 3), round(o[1] * (R + d) + e[1] * s, 3))
        box = lambda d0, d1, **k: m.P([q(-GATEW, d0), q(GATEW, d0), q(GATEW, d1), q(-GATEW, d1)], ctex=BLACK, **k)
        box(0, SLAB, floor=GATEH, ceil=GATEH, ftex=STEEL, wall=STEEL, side='RQXAMG', sidetop=BLACK, light=200, tag=121 + n)
        box(SLAB, SLAB + 40, floor=0, ceil=GATEH, ftex=STEEL, wall=STEEL, side=STEEL, light=72)
        box(SLAB + 40, SLAB + DEEP, floor=0, ceil=GATEH, ftex=BLACK, wall=BLACK, side=BLACK, light=0)
        m.bars.append((q(-GATEW, 0), q(GATEW, 0)))


def hall(m, way, tag, slab, shut, bays):
    """The break room's lane (mkroom.py), without its channel: way -1 the hall he arrives in, +1 the way on. d: how far from the chamber's wall."""
    T = lambda q: 'RQXHR' + q
    trim, lip, post = T('T'), T('S'), T('P')

    def V(xa, a, xb, b, **k):
        ya, yb = sorted((way * (R + a), way * (R + b)))
        m.R(xa, ya, xb, yb, **k)
    up = HALLH if shut else 0
    V(-96, 0, 96, SLAB, floor=up, ceil=HALLH, ftex=trim, ctex=trim, wall=trim, side='RQXAMD', sidetop=BLACK, light=200, tag=slab)
    V(-96, SLAB, 96, 32, floor=0, ceil=HALLH, ftex=T('F00'), ctex=trim, wall=trim, side=trim, light=160, tag=tag)
    for k in range(bays):
        a, b = 32 + BAY * k, 32 + BAY * (k + 1)
        on = dict(tag=tag + k, light=224)
        wall, aw = T('W%d' % (k % 3)), a + 11 if k == 0 else a
        be = b - 11 if k == bays - 1 else b                         # nothing of it is wider than its ends
        for xa, xb in ((-106, -96), (96, 106)):
            V(xa, aw, xb, be, floor=14, ceil=146, ftex=trim, ctex=trim, wall=wall, side=lip, **on)
        V(-96, a, 96, b, floor=0, ceil=160, ftex=T('F00'), ctex=trim, wall=wall, side=lip, **on)
        V(-64, a, 64, b, floor=0, ceil=172, ftex=T('F00'), ctex=T('C'), wall=wall, side=lip, **on)
        V(-86, a, 86, a + 10, floor=0, ceil=144, ftex=T('F00'), ctex=trim, wall=wall, side=lip, **on)
        for xa, xb in ((-(106 if k else 96), -86), (86, 106 if k else 96)):
            V(xa, a, xb, a + 10, floor=172, ceil=172, ftex=trim, ctex=trim, side=post, **on)
    return 32 + BAY * bays


def build():
    m = AmbushMap(height=SKY, light=176, wall=WALLS[0], floor=FLOOR, ceil=BLACK)
    chamber(m)
    end = hall(m, -1, 100, 132, True, 8)                            # its south end is y -1500
    y = -R - end
    m.R(-96, y - SLAB, 96, y, floor=0, ceil=HALLH, ftex='RQXHRF00', ctex=STEEL, wall=STEEL, side='RQXAMD', sidetop=STEEL, light=224, tag=131)
    m.R(-96, y - SLAB - 160, 96, y - SLAB, floor=0, ceil=HALLH, ftex='RQXHRF00', ctex=STEEL, wall='RQXAMD', side=STEEL, light=96, tag=110)
    hall(m, 1, 150, 133, True, 8)
    for k, x in ((1, 0), (2, -40), (3, 40), (4, 0)):
        m.T(x, y + (24 if k == 4 else 72), k, angle=90)
    m.light(0, 0, 200, 0xFFE8E0, 300)
    for deg in (67.5, 157.5, 247.5, 337.5):                         # a red one before each high ledge
        a = math.radians(deg)
        m.light(int(560 * math.cos(a)), int(560 * math.sin(a)), 120, 0xFF3020, 210)
    return m


def pictures():
    from PIL import Image
    art, out = os.path.join(MOD, 'graphics', 'rsqas', 'hall'), os.path.join(MOD, 'graphics', 'rsqas', 'ambush')
    os.makedirs(out, exist_ok=True)
    text = ['// Written by tools/arcade/mkambush.py: the red hall\'s surfaces cut to AMBUSHED!\'s heights (maps/RSQAMB).']

    def tex(name, w, h, sx, sy, path):
        text.append('Texture "%s", %d, %d { XScale %.4f YScale %.4f WorldPanning Patch "%s", 0, 0 }' % (name, w, h, sx, sy, path))
    k = 256 / 96                                                    # the walls' dots to a unit
    for n in range(3):                                              # the brick at the foot, its light fading up, and the dark over it: one wall 640 high
        im = Image.open(os.path.join(art, 'RQHRW%d.png' % n)).convert('RGB')
        wall = Image.new('RGB', (256, 1704))
        wall.paste(im, (0, 1704 - 352))
        px = wall.load()
        for y in range(240):
            f = (1 - (y + 1) / 241) ** 2.2
            for x in range(256):
                px[x, 1351 - y] = (int(120 * f), int(16 * f), int(8 * f))
        wall.quantize(96, dither=Image.Dither.NONE).save(os.path.join(out, 'RQAMW%d.png' % n), optimize=True)
        tex('RQXAMW%d' % n, 256, 1704, k, 1704 / SKY, 'graphics/rsqas/ambush/RQAMW%d.png' % n)
    base = 'graphics/rsqas/hall/'
    tex('RQXAMC', 128, 64, 4, 64 / COVER, base + 'RQHRS.png')                    # a cover's side: one tube along it
    tex('RQXAMD', 256, 352, k, 352 / HALLH, base + 'RQHRW1.png')                 # the halls' slabs
    tex('RQXAMG', 256, 352, k, 352 / GATEH, base + 'RQHRW1.png')                 # the gates'
    tex('RQXAMK', 256, 352, k, 352 / LEDGE, base + 'RQHRW0.png')                 # the grapple ledges' faces
    tex('RQXAML', 256, 128, k, 128 / LOW, base + 'RQHRW0.png')                   # the two platforms' faces: the top of the brick
    tex('RQXAMH', 256, 213, k, 213 / HIGH, base + 'RQHRW2.png')
    for n in range(10):                                             # the count's figures in white, its dark bars left dark
        im = Image.open(os.path.join(MOD, 'graphics', 'rsqas', 'RQC7%d.png' % n)).convert('RGBA')
        px = im.load()
        for x in range(im.width):
            for y in range(im.height):
                r, _, _, a = px[x, y]
                px[x, y] = (0, 0, 0, 0) if a == 0 else (255, 250, 244, 255) if r > 150 else (46, 42, 40, 255)
        im.save(os.path.join(out, 'RQAM7%d.png' % n), optimize=True)
    open(os.path.join(MOD, 'TEXTURES.ambush'), 'w').write('\n'.join(text) + '\n')


def plan(m, path):
    from PIL import Image, ImageDraw
    s = 0.6
    W = Image.new('RGB', (int(2000 * s), int(3400 * s)), (0, 0, 0))
    d = ImageDraw.Draw(W)
    f = lambda p: ((p[0] + 1000) * s, (1700 - p[1]) * s)
    for r in m.rects:
        pts = r.get('pts') or [(r['x0'], r['y0']), (r['x1'], r['y0']), (r['x1'], r['y1']), (r['x0'], r['y1'])]
        h = min(255, 40 + r['floor'])
        d.polygon([f(p) for p in pts], fill=(255, 40, 30) if r['ftex'] == RED else (255, 255, 255) if r['ftex'] == WHITE else (h, h, h // 2 + 20 if r['floor'] else h))
    for p, q, a, b in m.lines:
        d.line([f(p), f(q)], fill=(255, 90, 60) if b < 0 else (90, 90, 130))
    for t in m.things:
        x, y = f((t['x'], t['y']))
        d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(80, 255, 80) if t['type'] < 5 else (255, 200, 60))
    W.save(path)


if __name__ == '__main__':
    m = build()
    data, (nv, nl, ns) = m.wad('RSQAMB')
    bad = m.check()
    for b in bad[:20]:
        print('BAD', b)
    if bad:
        sys.exit(1)
    pictures()
    open(os.path.join(MOD, 'maps', 'RSQAMB.wad'), 'wb').write(data)
    print('wrote RSQAMB: %d vertices, %d lines, %d sectors, %d things' % (nv, nl, ns, len(m.things)))
    if len(sys.argv) > 1:
        plan(m, sys.argv[1])

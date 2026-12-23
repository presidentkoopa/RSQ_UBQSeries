#!/usr/bin/env python3
# TOOL ONLY. The break room's furniture (owner 2026-12-22 22:53: "what sort of DoomCute assrts can we find?"): plain boxes, as a Doom mapper
# builds a couch out of sectors, in the hallways' own steel and neon. One skin for all. x, y, z of a model are the room's own, seen at angle 0.
#   python3 tools/arcade/props.py   -> ArcadeSystems/models/rsqas/props.png, prop_*.md3, ArcadeSystems/MODELDEF.props
import os, sys
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from bake_marine import write_md3
MOD = os.path.join(HERE, '..', '..', 'ArcadeSystems'); OUT = os.path.join(MOD, 'models', 'rsqas'); HALL = os.path.join(MOD, 'graphics', 'rsqas', 'hall')
C, S = 64, 512
MAT = ['steel', 'violet', 'green', 'red', 'leather', 'wood', 'black', 'gold', 'white', 'peg', 'side', 'panel', 'blue', 'dark', 'rubber', 'chrome']
SPECIAL = {'ice': (0, 6, 4, 2), 'vend': (4, 6, 2, 2), 'marquee': (6, 6, 2, 1), 'crane': (6, 7, 2, 1)}


def hall(n): return np.asarray(Image.open(os.path.join(HALL, n)).convert('RGB').resize((C, C))).astype(float)
def flat(c): return np.zeros((C, C, 3)) + np.array(c, float)
def tube(c):
    y = np.abs(np.arange(C) - 31.5)[:, None, None] / 32; c = np.array(c, float)
    return np.clip(c * (1.15 - .75 * y) + 255 * np.clip(.55 - y, 0, 1), 0, 255) + np.zeros((C, C, 3))
def edge(a, k=1.6, w=2):
    a = a.copy(); a[:w] *= k; a[:, :w] *= k; a[-w:] /= k; a[:, -w:] /= k; return a


rng = np.random.RandomState(7); noise = rng.rand(16, 16, 1).repeat(4, 0).repeat(4, 1)
steel = hall('RQHVT.png')
T = {'steel': edge(steel * 1.5 + 14), 'violet': tube((150, 96, 255)), 'green': tube((70, 255, 80)), 'red': tube((255, 70, 24)),
     'leather': edge(flat((150, 22, 30)) * (.8 + .3 * noise)), 'wood': edge(flat((122, 76, 38)) * (.75 + .4 * rng.rand(16, 1, 1).repeat(4, 0))),
     'black': flat((14, 14, 20)) * (.8 + .5 * noise), 'gold': tube((255, 176, 40)), 'white': edge(flat((214, 214, 226)) * (.92 + .1 * noise)),
     'dark': edge(steel * .7 + 5), 'rubber': edge(flat((40, 40, 48)) * (.8 + .4 * noise)), 'chrome': edge(np.linspace(240, 90, C)[:, None, None] + np.zeros((C, C, 3))),
     'blue': tube((60, 140, 255))}
peg = steel * 1.1 + 10
for y in range(6, C, 12):
    for x in range(6, C, 12): peg[y:y + 3, x:x + 3] = 4
T['peg'] = edge(peg)
a = flat((26, 20, 48)); a[:, 8:14] = (150, 96, 255); a[:, 18:21] = (255, 90, 40); a[40:46] = (150, 96, 255); T['side'] = edge(a)
a = steel * .9 + 8
for x in (10, 26, 42): a[24:36, x:x + 12] = ((255, 60, 40), (255, 190, 40), (70, 220, 90))[(x - 10) // 16]
T['panel'] = edge(a)
sheet = np.zeros((S, S, 3))
for sh, k in enumerate((1, .74, .5)):
    for i, n in enumerate(MAT):
        x, y = (i % 8) * C, (sh * 2 + i // 8) * C
        sheet[y:y + C, x:x + C] = np.clip(T[n] * (k if n not in ('violet', 'green', 'red', 'gold', 'blue') else 1), 0, 255)
im = Image.fromarray(sheet.astype(np.uint8)); d = ImageDraw.Draw(im)
# the ice: 256 x 128, its long way along the picture
d.rectangle((0, 384, 255, 511), fill=(222, 232, 248), outline=(80, 60, 200), width=3)
for x in range(8, 252, 8):
    for y in range(392, 508, 8): d.point((x, y), fill=(120, 130, 170))
d.line((128, 386, 128, 509), fill=(230, 40, 40), width=3); d.ellipse((104, 424, 152, 472), outline=(40, 80, 230), width=3)
for x in (64, 192): d.line((x, 386, x, 509), fill=(40, 80, 230), width=3)
d.pieslice((-26, 422, 26, 474), -90, 90, outline=(230, 40, 40), width=3); d.pieslice((230, 422, 282, 474), 90, 270, outline=(230, 40, 40), width=3)
# the drinks machine: 128 x 128, cans behind glass
d.rectangle((256, 384, 383, 511), fill=(120, 14, 26), outline=(255, 90, 60), width=3); d.rectangle((266, 394, 346, 482), fill=(10, 12, 24), outline=(210, 210, 230))
for r in range(4):
    for k in range(6):
        c = ((60, 140, 255), (70, 220, 80), (255, 70, 40), (255, 190, 40))[(r + k) % 4]; x, y = 271 + k * 12, 399 + r * 21
        d.rectangle((x, y, x + 8, y + 14), fill=c); d.line((x + 2, y, x + 2, y + 14), fill=(255, 255, 255)); d.rectangle((x, y + 15, x + 9, y + 16), fill=(90, 90, 110))
d.rectangle((354, 400, 374, 430), fill=(20, 20, 30), outline=(90, 230, 120)); d.rectangle((272, 490, 340, 504), fill=(6, 6, 10), outline=(180, 40, 50))
for x in range(384, 512, 16): d.polygon([(x, 384), (x + 8, 384), (x + 16, 447), (x + 8, 447)], fill=(150, 96, 255) if x // 16 % 2 else (255, 90, 40))
for x in range(384, 512, 16): d.polygon([(x, 448), (x + 8, 448), (x, 511), (x - 8, 511)], fill=(255, 190, 40) if x // 16 % 2 else (30, 20, 50))
im = im.quantize(255, dither=Image.Dither.NONE); im.save(os.path.join(OUT, 'props.png'))


def uvbox(m, shade):
    if m in SPECIAL: x, y, w, h = SPECIAL[m]
    else: i = MAT.index(m); x, y, w, h = i % 8, shade * 2 + i // 8, 1, 1
    e = .6 / S
    return x * C / S + e, y * C / S + e, (x + w) * C / S - e, (y + h) * C / S - e


class Model:
    def __init__(s): s.P, s.N, s.UV, s.T = [], [], [], []
    def quad(s, pts, n, m, shade, turn=0):
        u0, v0, u1, v1 = uvbox(m, shade); q = [(u0, v1), (u1, v1), (u1, v0), (u0, v0)]; b = len(s.P)
        s.P += pts; s.N += [n] * 4; s.UV += q[turn:] + q[:turn]; s.T += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    # a box; f: another material on one side, {'+x': 'vend'}; sides as somebody before each one sees it, left foot first
    def box(s, x0, y0, z0, x1, y1, z1, m, turn=0, **f):
        g = lambda k: f.get(k, m)
        s.quad([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0), g('px'), 1)
        s.quad([(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], (-1, 0, 0), g('nx'), 1)
        s.quad([(x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)], (0, 1, 0), g('py'), 1)
        s.quad([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0), g('ny'), 2)
        s.quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1), g('top'), 0, turn)
        s.quad([(x0, y1, z0), (x1, y1, z0), (x1, y0, z0), (x0, y0, z0)], (0, 0, -1), g('foot'), 2)
        return s
    def disc(s, r, z0, z1, m, top, n=12):
        a = [(r * np.cos(2 * np.pi * i / n), r * np.sin(2 * np.pi * i / n)) for i in range(n)]
        for (xa, ya), (xb, yb) in zip(a, a[1:] + a[:1]):
            s.quad([(xa, ya, z0), (xb, yb, z0), (xb, yb, z1), (xa, ya, z1)], (xa / r, ya / r, 0), m, 1)
            s.quad([(0, 0, z1), (xa, ya, z1), (xb, yb, z1), (0, 0, z1)], (0, 0, 1), top, 0)
        return s


DEF = ['// Written by tools/arcade/props.py: the break room\'s furniture.']
def save(name, cls, *frames):
    p = [(np.array(f.P, float), np.array(f.N, float)) for f in frames]; f = frames[0]
    write_md3(os.path.join(OUT, 'prop_%s.md3' % name), name, p, [(name, np.arange(len(f.P)), f.T, np.array(f.UV))])
    DEF.append('Model %s\n{\n\tPath "models/rsqas"\n\tModel 0 "prop_%s.md3"\n\tSkin 0 "props.png"\n\tDONTCULLBACKFACES\n%s}' % (cls, name, ''.join('\tFrameIndex BAL1 %s 0 %d\n' % ('ABCD'[i], i) for i in range(len(frames)))))


# the drinks machine, looking north
save('vend', 'RSQAS_PropVend', Model().box(-15, -11, 0, 15, 11, 54, 'side', py='vend').box(-15, 11, 53, 15, 11.6, 55, 'red').box(-15, 11, 0, 15, 11.6, 1.6, 'red'))
# the arcade cabinet, looking north: its screen is black, what moves on it is the script's
save('cab', 'RSQAS_PropCab', Model().box(-13, -13, 0, 13, 9, 22, 'side').box(-13, -13, 22, 13, 13, 25, 'side', top='panel').box(-13, -13, 25, 13, -3, 46, 'side', py='black')
     .box(-13, -13, 25, -11, 7, 46, 'side').box(11, -13, 25, 13, 7, 46, 'side').box(-13, -13, 46, 13, 9, 54, 'side', py='marquee').box(-13, 9, 45, 13, 9.5, 46, 'violet'))
# the bench, looking north: a pegboard over a steel top
save('bench', 'RSQAS_PropBench', Model().box(-46, -10, 22, 46, 12, 25, 'steel').box(-46, 12, 22.6, 46, 12.5, 24, 'violet').box(-44, -8, 0, -38, 10, 22, 'dark').box(38, -8, 0, 44, 10, 22, 'dark')
     .box(-38, -8, 5, 38, 10, 7, 'dark').box(-46, -11, 25, 46, -10, 66, 'peg').box(-46, -11, 66, 46, -9, 67.5, 'violet').box(-46, -11, 25, -44.6, -9, 66, 'violet').box(44.6, -11, 25, 46, -9, 66, 'violet')
     .box(-8, -4, 25, 8, 6, 26, 'black'))
save('pad', 'RSQAS_PropPad', Model().box(-3.4, -2.6, 0, 3.4, 2.6, 1.6, 'gold'))
# (the crane is forged: tools/arcade/forge/crane.py, MODELDEF.crane)
# (the air hockey table is forged: tools/arcade/forge/airhockey.py, MODELDEF.hockey)
open(os.path.join(MOD, 'MODELDEF.props'), 'w').write('\n'.join(DEF) + '\n')

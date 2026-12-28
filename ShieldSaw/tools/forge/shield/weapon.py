"""The ShieldSaw, forged. The look is the one it has (../now.jpg): a green dish in a brass ring, eight iron claws with a red eye each, sixteen hooked teeth; behind it a copper drum, a turned steel hub,
the arm plate, the motor, and the leather handle. What was painted on is cut here.

cm. The disc's middle is 0, 0, 0 across; the front looks to -y; y is the old mesh's own y, x is its x + 9.4: the handle, the rim and the saw stand where they stood, so what blocks and what is seen stay one.
    python weapon.py [coarse] [all]     parts.npz, weapon.json.   all: every tooth, claw and bolt stands in it, for pictures"""
import json, math, os, sys
import numpy as np
F2 = os.environ.get('F2', 'RS_Forge2'); sys.path.insert(0, F2)
from forge2.forged.kit import bin as B
from forge2.forged.kit.solids import Vol, bends, join, save, spline, turned
HERE = os.path.dirname(os.path.abspath(__file__)); ROUGH = 1.0; TAU = 2 * math.pi; f32 = np.float32
def vol(x, y, z, vox): return Vol(x, y, z, vox * ROUGH)
full = lambda v, a: np.broadcast_to(a, v.F.shape)
rad = lambda v: np.hypot(v.X, v.Z)
def under(v, r, P): return np.interp(r, *zip(*P)).astype(f32)
def shell(v, front, back, r0, r1, e=.12):
    """Between two radii, from the front line to the back line, both [(radius, y)...]."""
    r = rad(v); a = v.meet(full(v, v.Y - under(v, r, front)), full(v, under(v, r, back) - v.Y), e)
    return v.meet(a, full(v, np.minimum(r - f32(r0), f32(r1) - r)), e)
def grooves(v, radii, y, w, d):
    """Rings cut into the face at y (looking to +y)."""
    r = rad(v)
    for q in radii: v.cut(full(v, np.minimum(f32(w) / 2 - np.abs(r - f32(q)), v.Y - f32(y - d))), .02)
def ball(v, c, s): return full(v, (1 - np.sqrt(sum(((a - f32(q)) / f32(k)) ** 2 for a, q, k in zip((v.X, v.Y, v.Z), c, s)))) * f32(min(s)))
def spokes(v, n, wide, a0=0.0):
    """How far inside a radial slot each point is, n of them round the disc."""
    st = TAU / n; a = np.arctan2(v.Z, v.X); a = np.abs((a - a0 + st / 2) % st - st / 2); return full(v, (f32(wide) / 2 - rad(v) * np.sin(np.minimum(a, 1.5))).astype(f32))

DISH = [(0, -15.7), (8, -15.45), (16, -14.7), (23.4, -13.3)]
RIMF = [(23.0, -13.9), (24.2, -13.95), (26.6, -12.7), (28.5, -10.9), (29.3, -9.9)]

def dish():
    v = vol((-23.7, 23.7), (-16.2, -12.0), (-23.7, 23.7), .10); v.add(shell(v, DISH, [(q, y + 1.0) for q, y in DISH], -1, 23.4, .1))
    for x, z, a, b, t, k in ((9.5, 7.0, 3.6, 2.2, .5, .34), (-11, -5.0, 2.4, 3.6, .9, .26), (4.5, -12.5, 4.2, 1.8, -.3, .30), (-6.5, 12.5, 1.7, 2.6, .2, .20), (15.0, -4, 1.3, 1.9, 0, .22), (-14.5, 5.5, 1.2, 1.2, 0, .16)):      # what has hit it: long, slanted, deeper at one end
        c, s = math.cos(t), math.sin(t); p, q = ((v.X - f32(x)) * c + (v.Z - f32(z)) * s) / f32(a), (-(v.X - f32(x)) * s + (v.Z - f32(z)) * c) / f32(b)
        v.F = np.minimum(v.F, full(v, v.Y - under(v, rad(v), DISH) - f32(k) * np.exp(-(p * p + q * q) * f32(1.6)) * (1 + f32(.45) * p))).astype(f32)
    for a, b, w in (((-9.5, 9.5), (2.5, 6.3), .16), ((-7.5, 10.8), (1.0, 8.6), .10), ((8, -3), (15.5, -9.5), .15), ((-15, 2), (-8.5, -9), .12), ((3, 12), (11.5, 10.2), .12)):          # claws and blades that slid
        P = np.linspace(a, b, 24); v.cut(full(v, np.minimum(v.side(P, width=w * np.sin(np.linspace(.25, math.pi - .25, 24)) * 2)[:, None, :], under(v, rad(v), DISH) + f32(.13) - v.Y)), .03)
    return v.mesh(.2)
def ring():
    v = vol((-24.4, 24.4), (-14.9, -12.2), (-24.4, 24.4), .10); v.add(shell(v, [(20.6, -14.15), (21.0, -14.45), (23.4, -14.05), (23.9, -13.6)], [(20, -12.9), (24, -12.5)], 20.6, 23.9, .16))
    r = rad(v); v.cut(full(v, np.minimum(f32(.09) - np.abs(r - f32(22.9)), f32(-13.95) - v.Y)), .04); v.cut(np.minimum(spokes(v, 40, .16, .04), full(v, np.minimum(f32(-14.05) - v.Y, f32(22.7) - r))), .05)
    return v.mesh(.2)
def rim():
    v = vol((-29.6, 29.6), (-14.4, -8.7), (-29.6, 29.6), .115); v.add(shell(v, RIMF, [(23, -9.0), (30, -9.0)], 23.0, 29.2, .22)); r = rad(v); face = under(v, r, RIMF)
    v.cut(np.minimum(spokes(v, 16, .26, TAU / 32), full(v, face + f32(.55) - v.Y)), .07)                                 # sixteen plates, their seams
    st = TAU / 16; k = np.floor((np.arctan2(v.Z, v.X) - TAU / 32) / st) % 16                                              # every other one a little prouder
    v.F = np.where((k % 2 == 0) & (r > 24.7) & (r < 28.3), np.maximum(v.F, full(v, np.minimum(v.Y - face + f32(.20), f32(-10) - v.Y))), v.F).astype(f32)
    v.cut(full(v, np.minimum(f32(.11) - np.abs(r - f32(24.5)), face + f32(.28) - v.Y)), .05)
    for a, q, s in ((.33, 28.9, 1.0), (1.9, 29.2, .7), (2.75, 28.8, 1.2), (4.1, 29.1, .8), (5.2, 28.7, 1.1), (3.45, 29.3, .6), (.95, 29.2, .9), (2.35, 28.9, .8), (4.75, 29.2, 1.1), (5.85, 29.0, .8), (1.35, 27.4, .55), (3.9, 26.4, .5)): v.cut(ball(v, (q * math.cos(a), -10.6, q * math.sin(a)), (s, .9, s * .8)), .12)      # bites out of its edge
    for a, q, s, d in ((.62, 26.8, 1.9, .34), (1.62, 26.2, 1.5, .28), (2.5, 27.2, 2.2, .40), (3.62, 26.6, 1.7, .30), (4.42, 27.0, 2.1, .36), (5.5, 26.4, 1.6, .30)):      # hammered: blows it took on the plates
        x, z = q * math.cos(a), q * math.sin(a); v.F = np.minimum(v.F, full(v, v.Y - face + f32(.24) - f32(d + .24) * np.exp(-((v.X - f32(x)) ** 2 + (v.Z - f32(z)) ** 2) / f32(s * s)) - f32(9) * (((v.X - f32(x)) ** 2 + (v.Z - f32(z)) ** 2) > f32(4 * s * s)) * f32(-1))).astype(f32)
    return v.mesh(.22)
CLAWY = [(14.0, -15.25), (15.5, -15.75), (18, -16.05), (21, -16.0), (23.4, -15.5), (25.4, -14.6), (27.4, -13.2), (29.0, -11.4)]
def claw():
    """The one at the top: the other seven are it, turned."""
    v = vol((-5.4, 5.4), (-16.8, -9.6), (13.6, 29.3), .055); z = v.z
    P = [(-4.9, 28.7), (-4.55, 25.2), (-3.7, 23.6), (-2.75, 22.9), (-2.1, 20.6), (-1.1, 17.2), (0, 14.2), (1.1, 17.2), (2.1, 20.6), (2.75, 22.9), (3.7, 23.6), (4.55, 25.2), (4.9, 28.7)]
    s = v.side(P)[:, None, :]; top = np.interp(z, *zip(*CLAWY)).astype(f32)[None, None, :] + np.abs(v.X) * f32(.20)
    v.add(v.meet(full(v, s), full(v, np.minimum(v.Y - top, top + f32(3.4) - v.Y)), .16))
    q = v.side([(-1.75, 24.9), (1.75, 24.9), (2.6, 27.7), (-2.6, 27.7)])[:, None, :]; v.cut(full(v, np.minimum(q, top + f32(.30) - v.Y)), .10)       # the sunk seat its bolt lies in
    v.cut(full(v, np.minimum(v.side([(0, 18.6), (0, 20.2)], width=1.25)[:, None, :], top + f32(.75) - v.Y)), .10)                                     # the eye's socket
    for x in (-1, 1): v.cut(full(v, np.minimum(v.side([(x * 1.9, 21.6), (x * 1.15, 18.3)], width=.17)[:, None, :], top + f32(.22) - v.Y)), .04)       # a line drawn along each cheek
    for x, zz, s_ in ((-4.4, 25.9, .55), (2.2, 21.4, .35), (4.9, 27.6, .6)): v.cut(ball(v, (x, float(np.interp(zz, *zip(*CLAWY))) + .7, zz), (s_, .8, s_)), .08)
    return v.mesh(.13)
def eye():
    v = vol((-.75, .75), (-16.2, -14.7), (17.8, 21.0), .035); v.add(v.capsule((0, -15.42, 18.75), (0, -15.42, 20.05), .46)); return v.mesh(.1)
def tooth():
    """The one at the top, out: pivot at PIN, leaning the way the saw turns."""
    v = vol((-2.6, 6.4), (-9.05, -7.55), (26.0, 35.6), .045); c = f32(-8.3)
    out = spline([(-2.05, 28.0), (-2.0, 30.0), (-1.15, 32.0), (1.0, 33.9), (4.7, 35.1)], 12); back = spline([(4.7, 35.1), (3.85, 33.1), (3.4, 31.3), (3.05, 29.7), (2.35, 28.2)], 12)
    s = v.side(np.vstack([out, back[1:], [(1.4, 26.9), (0, 26.2), (-1.4, 26.9)]]))[:, None, :]
    v.add(full(v, np.minimum(s, np.minimum(f32(.40), s * f32(.46) + f32(.03)) - np.abs(v.Y - c))))                                                   # ground to an edge all round
    v.add(full(v, np.minimum(f32(1.22) - np.hypot(v.X, v.Z - f32(27.8)), f32(.47) - np.abs(v.Y - c))), .06)
    v.cut(full(v, np.minimum(v.side(spline([(-.35, 30.0), (.6, 31.8), (2.2, 33.3)], 10), width=.62)[:, None, :], np.abs(v.Y - c) - f32(.25))), .05)      # the blood groove, both sides
    v.cut(full(v, f32(.42) - np.hypot(v.X, v.Z - f32(27.8))), .06)
    for x, z in ((3.35, 31.9), (3.0, 30.2)): v.cut(ball(v, (x + .25, c, z), (.32, .6, .32)), .05)
    return v.mesh(.1)
def race(): v, f, _ = turned([(-9.0, 0), (-9.0, 27.6), (-8.75, 28.1), (-8.72, 26.2), (-7.88, 26.2), (-7.85, 28.1), (-7.6, 27.6), (-7.6, 0)], axis='y', n=128); return v, f, bends(v, f, .2)
def brim():
    v = vol((-29.6, 29.6), (-7.8, -3.4), (-29.6, 29.6), .115); v.add(shell(v, [(22, -7.6), (30, -7.6)], [(23.0, -4.5), (23.9, -3.95), (26.6, -3.95), (28.2, -4.8), (29.2, -6.0)], 23.0, 29.2, .2)); r = rad(v)
    v.cut(np.minimum(spokes(v, 8, .22, TAU / 16), full(v, v.Y - f32(-4.35))), .06); v.cut(full(v, np.minimum(f32(.10) - np.abs(r - f32(26.7)), v.Y - f32(-4.25))), .04)
    return v.mesh(.22)
def latch():
    """At the top, and turned at the bottom: what holds the front half to the back."""
    v = vol((-8.4, 8.4), (-6.6, -2.4), (19.6, 29.2), .075)
    s = v.side([(-8.0, 28.0), (-7.2, 24.6), (-4.0, 22.4), (-3.4, 20.4), (3.4, 20.4), (4.0, 22.4), (7.2, 24.6), (8.0, 28.0), (4, 28.7), (-4, 28.7)])[:, None, :]; r = rad(v); hi = np.interp(r, [20, 22, 25, 27.5, 29.2], [-3.3, -3.0, -3.0, -3.6, -5.0]).astype(f32)
    v.add(v.meet(full(v, np.minimum(s, f32(28.95) - r)), full(v, np.minimum(v.Y - f32(-6.4), hi - v.Y)), .22))
    v.cut(v.box((-1.5, 1.5), (-4.6, 0), (20.9, 23.0), .2), .10); v.cut(v.box((-.75, .75), (-3.75, 0), (24.2, 24.9), .12), .05)
    for x in (-1, 1): v.cut(full(v, np.minimum(v.side([(x * 2.6, 26.6), (x * 5.9, 26.0)], width=.45)[:, None, :], v.Y - (hi - f32(.35)))), .08)
    return v.mesh(.16)
def lamp(): v = vol((-.75, .75), (-4.1, -2.9), (24.1, 25.0), .03); v.add(v.box((-.62, .62), (-3.95, -3.12), (24.28, 24.82), .1)); return v.mesh(.1)
def drum():
    P = [(-7.0, 11.5), (-7.0, 23.35), (-5.25, 23.35)]                                                                  # turned: the cutter's own track, and four deeper rings
    for q in np.arange(23.1, 13.6, -.17): i = int(round((23.1 - q) / .17)); P.append((float(np.interp(q, (11, 14, 22, 23.4), (-4.6, -4.7, -5.1, -5.2))) - (.030 if i % 2 else 0) - (.20 if i % 14 in (12, 13) else 0), q))
    v, f, _ = turned(P + [(-4.65, 11.5), (-7.0, 11.5)], axis='y', n=200); return v, f, bends(v, f, .1)
def hub():
    v = vol((-13.9, 13.9), (-6.4, -3.2), (-13.9, 13.9), .07); P = [(0, -4.0), (8.7, -4.0), (8.9, -4.3), (9.4, -4.3), (9.6, -3.75), (12.5, -3.75), (12.8, -4.05), (13.5, -4.5)]
    v.add(shell(v, [(0, -6.2), (30, -6.2)], P, -1, 13.5, .12)); grooves(v, (7.0, 7.45, 7.9, 9.95, 12.1), -3.75, .14, .55)
    v.cut(full(v, f32(.55) - rad(v)), .08); return v.mesh(.12)
def arm():
    v = vol((-9.6, 15.6), (-4.6, -1.9), (-8.2, 8.6), .062); s = v.side([(-9, -5.4), (-9, 5.4), (-5.5, 6.7), (12.6, 7.9), (14.9, 7.9), (14.9, -7.1), (12.6, -7.1), (3.6, -7.1), (2.2, -6.0), (-5.5, -6.0)])[:, None, :]
    v.add(v.meet(full(v, s), full(v, np.minimum(v.Y - f32(-4.3), f32(-2.5) - v.Y)), .20)); v.cut(full(v, np.minimum(np.minimum(f32(.12) - np.abs(s - f32(.75)), v.Y - f32(-2.72)), f32(12.4) - v.X)), .04)
    for z in (-3.6, 0, 3.6): v.cut(full(v, np.minimum(v.side([(6.0, z), (10.2, z)], width=1.5)[:, None, :], v.Y - f32(-3.35))), .14)                       # three long pockets: a lighter arm
    v.cut(v.rody(1.0, 0, .85, -9, 9), .10); v.cut(full(v, np.minimum(f32(.16) - np.abs(np.hypot(v.X - f32(1.0), v.Z) - f32(2.7)), v.Y - f32(-2.75))), .05)
    return v.mesh(.12)
def cheek():
    v = vol((13.4, 24.0), (-6.0, -2.9), (-10.0, 10.0), .07); r = rad(v); v.add(v.meet(full(v, np.minimum(np.minimum(v.X - f32(13.7), f32(9.5) - np.abs(v.Z)), f32(23.7) - r)), full(v, np.minimum(v.Y - f32(-5.7), f32(-3.35) - v.Y)), .2))
    for z in (-4.6, -1.5, 1.5, 4.6): v.cut(full(v, np.minimum(v.side([(17.0, z), (20.6, z)], width=.8)[:, None, :], v.Y - f32(-4.1))), .09)
    v.cut(full(v, np.minimum(f32(.09) - np.abs(np.minimum(f32(8.8) - np.abs(v.Z), f32(23.0) - r)), v.Y - f32(-3.55))), .03); return v.mesh(.13)
def motor():
    v = vol((-16.6, -1.4), (-4.8, -.9), (-7.6, 7.6), .062); r = np.hypot(v.X + f32(9), v.Z); hi = np.interp(r, [0, 5.0, 5.2, 6.3, 6.6, 7.2], [-2.05, -2.05, -1.55, -1.55, -1.8, -2.5]).astype(f32)
    v.add(v.meet(full(v, f32(7.15) - r), full(v, np.minimum(v.Y - f32(-4.6), hi - v.Y)), .16)); a = np.arctan2(v.Z, v.X + f32(9)); st = TAU / 24; a = np.abs((a + st / 2) % st - st / 2)
    v.cut(full(v, np.minimum(np.minimum(f32(.20) - r * np.sin(a), r - f32(6.75)), v.Y - f32(-4.0))), .06); return v.mesh(.12)                                 # cooling fins round its side
def gear():
    v = vol((-14, -4), (-2.7, -.4), (-5, 5), .05); r = np.hypot(v.X + f32(9), v.Z); a = np.arctan2(v.Z, v.X + f32(9)); lobe = f32(3.75) + f32(.55) * np.tanh(3 * np.cos(8 * a))
    v.add(v.meet(full(v, (lobe - r).astype(f32) * f32(.8)), full(v, np.minimum(v.Y - f32(-2.5), f32(-1.15) - v.Y)), .13)); v.cut(full(v, np.minimum(f32(.55) - np.abs(r - f32(2.35)), v.Y - f32(-1.6))), .08)
    v.cut(full(v, np.minimum(f32(1.12) - r, v.Y - f32(-1.95))), .08)
    for k in range(8): v.cut(v.rody(-9 + 3.35 * math.cos(TAU * k / 8), 3.35 * math.sin(TAU * k / 8), .24, -1.6, 0), .04)
    return v.mesh(.1)
def core(): v = vol((-10.2, -7.8), (-2.2, -.9), (-1.2, 1.2), .035); v.add(ball(v, (-9, -1.75, 0), (1.02, .62, 1.02))); return v.mesh(.1)
HX, HY = 14.1, 2.9                                       # where the old bar runs, to the hair: his hand is posed on it
def post():
    """The upper one; the lower is it, turned over."""
    v = vol((12.4, 15.8), (-4.3, 4.6), (7.4, 10.9), .05); P = [(12.85, 0), (15.35, 0)]
    a = v.meet(full(v, np.minimum(f32(1.2) + np.maximum(f32(-1.6) - v.Y, 0) * f32(.35) - np.abs(v.X - f32(HX)), f32(.82) + np.maximum(f32(-1.6) - v.Y, 0) * f32(.30) - np.abs(v.Z - f32(9.05)))), full(v, np.minimum(v.Y - f32(-4.1), f32(HY) - v.Y)), .18); v.add(a)
    v.add(full(v, np.minimum(f32(1.28) - np.hypot(v.X - f32(HX), v.Y - f32(HY)), f32(.95) - np.abs(v.Z - f32(9.05)))), .15)
    for s in (-1, 1): v.cut(full(v, np.minimum(np.minimum(f32(.42) - np.abs(v.X - f32(HX)), (v.X - f32(HX)) * 0 + f32(1.35) - np.abs(v.Y - f32(-.4))), s * (v.Z - f32(9.05)) - f32(.55))), .08)
    return v.mesh(.12)
def grip():
    v = vol((12.6, 15.6), (1.4, 4.4), (-7.9, 8.5), .045); r = np.hypot(v.X - f32(HX), v.Y - f32(HY)); a = np.arctan2(v.Y - f32(HY), v.X - f32(HX)) / f32(TAU)
    R = f32(1.10) + f32(.10) * np.cos((v.Z - f32(.3)) * f32(.21)); t = ((v.Z / f32(.86) + a) % 1); R = R + f32(.085) * np.minimum(1, 3.2 * np.minimum(t, 1 - t)) - f32(.05)                  # leather wound on, one turn over the next
    v.add(v.meet(full(v, (R - r).astype(f32)), full(v, np.minimum(v.Z - f32(-7.75), f32(8.25) - v.Z)), .1)); return v.mesh(.1)
def tab(): v = vol((-11.6, -6.4), (-4.6, -2.3), (7.0, 10.3), .05); v.add(v.box((-11.2, -6.8), (-4.4, -2.75), (7.2, 9.9), .22)); v.cut(v.box((-9.9, -8.1), (-3.15, 0), (7.9, 9.2), .15), .07); return v.mesh(.12)
def hose():
    P = spline([(-13.2, -2.9, 4.2), (-14.6, -2.0, 7.4), (-13.0, -1.7, 12.6), (-8.6, -1.9, 18.0), (-4.7, -2.7, 22.6)], 12); v = vol((-16, -3.4), (-4.1, -.4), (3.2, 23.8), .075); d = np.full(v.F.shape, -9, f32); q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    for a, b, s in zip(P, P[1:], q): d = np.maximum(d, v.capsule(a, b, .52 + (.10 if int(s / .55) % 2 else 0)))
    v.add(d)
    for a, b in ((P[0], P[3]), (P[-4], P[-1])): v.add(v.capsule(a, b, .82), .05)
    return v.mesh(.12)
def bolt(r, at, kind='hex'): return B.at(B.screw(r, kind, vox=r / 18), at)
def rear(r, at, kind='hex'):
    """A bolt that looks to +y."""
    v, f, b = B.screw(r, kind, vox=r / 18); return np.asarray(v) * (-1, -1, 1) + np.asarray(at, float), f, b
PIN = 27.8
#        what it is made of, triangles, how it is made, its copies (degrees round the disc, the first is itself)
ONE = dict(dish=('green', 2600, dish, 0), ring=('brassy', 1700, ring, 0), rim=('rimiron', 4200, rim, 0), claw=('clawiron', 620, claw, 8), eye=('red', 60, eye, 8), bolt=('boltbrass', 90, lambda: bolt(.95, (0, -13.75, 26.35)), 8), race=('oilsteel', 500, race, 0),
           tooth=('toothsteel', 260, tooth, 16), brim=('greyrim', 3200, brim, 0), latch=('greyrim', 900, latch, 2), lamp=('red', 24, lamp, 2), drum=('copperdrum', 2400, drum, 0), hub=('turnedsteel', 1800, hub, 0), hubbolt=('steelbolt', 90, lambda: rear(.72, (0, -3.6, 11.1)), 8),
           rivet=('steelbolt', 40, lambda: rear(.46, (28 * math.sin(TAU / 48), -4.45, 27.6 * math.cos(TAU / 48)), 'rivet'), 24), arm=('armsteel', 2000, arm, 0), cheek=('greyrim', 900, cheek, 0), motor=('armsteel', 1700, motor, 0), gear=('orangegear', 900, gear, 0), core=('red', 120, core, 0),
           post=('armsteel', 520, post, -1), grip=('gripleather', 1300, grip, 0), tab=('armsteel', 220, tab, -1), hose=('hoserubber', 1000, hose, 0))
def turn(part, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a); R = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]); return R
def copies():
    out = {}
    for n, (_, _, _, k) in ONE.items():
        if k == -1: out[n + '1'] = (n, np.diag([1., 1., -1.]), [0, 0, .6 if n == 'post' else 0])            # mirrored: the lower post, the lower tab
        for i in range(1, max(k, 1)): out['%s%d' % (n, i)] = (n, turn(n, 360. * i / k), [0, 0, 0])
    return out
if __name__ == '__main__':
    import time
    A = [a for a in sys.argv[1:]]; ROUGH = float(A[0]) if A and A[0] != 'all' else 1.0; t0 = time.time(); parts = {}
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(5) as ex: made = list(ex.map(lambda n: ONE[n][2](), ONE))
    parts = dict(zip(ONE, made)); C = copies(); spec = {n: [m, k] for n, (m, k, _, _) in ONE.items()}
    if 'all' in A:
        for n, (src, R, t) in C.items():
            v, f, b = parts[src]; parts[n] = (np.asarray(v) @ R.T + t, f[:, ::-1] if np.linalg.det(R) < 0 else f, b); spec[n] = [ONE[src][0], ONE[src][1]]
    json.dump(dict(parts=spec, pack='plain', sky='gun', same={n: [s, [float(x) for x in R.ravel()], [float(x) for x in t]] for n, (s, R, t) in C.items()} if 'all' not in A else {}), open(os.path.join(HERE, 'weapon.json'), 'w'))
    save(os.path.join(HERE, 'parts.npz'), parts); print('%.0f s' % (time.time() - t0))

#!/usr/bin/env python3
"""TOOL ONLY. The Beacon's marine: RSQ Avatar's two bodies (Avatar/models/rsqav, rsqavdg, as tools/bake.py there cut them) posed and written as few models,
for an actor of his own (owner 2026-12-23 00:50: "better, with our avatars"). Reads ../../Avatar and writes ../models/rsqga/companion*. Python and numpy, no
Blender, no game.

    companion_bake.py                          both bodies, the small things, ../MODELDEF.companion; prints the numbers companion.zs holds
    companion_bake.py --rifle gun.md3 gun.png  ... with a gun in his hands: a HELD model as Forge 2 makes them (cm, the controller's frame, x along the aim)
    companion_bake.py --look DIR               pictures of the poses, to judge them by

WHY NOT THE AVATAR'S FIFTEEN PIECES: those are solved every tic from your hands. He has no hands to follow, so his limbs are solved here, once, into frames:
    legs   (the actor himself)  origin on the floor under his hips, +X the way he walks        torso  origin between the hip joints, turns with his aim
    head   origin at the neck joint                                                            arms   both arms and hands, origin between the shoulders, +X the aim
    death  the whole body in one, for when it is no use to anyone
Four draws instead of fifteen. Map units (his eye at 57, drawn 1.2x taller: CORRECTPIXELSTRETCH); the engine glides from frame to frame.
"""
import math, os, re, struct, sys, wave
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); AV = os.path.join(HERE, '..', '..', 'Avatar'); OUT = os.path.join(HERE, '..', 'models', 'rsqga')
sys.path.insert(0, os.path.join(AV, 'tools'))
import mesh  # noqa: E402
from md3io import read_md3  # noqa: E402
arg = lambda n, k=1: (sys.argv[sys.argv.index(n) + 1:sys.argv.index(n) + 1 + k] if n in sys.argv else None)
RIFLE, LOOK = arg('--rifle', 2), arg('--look')
EYE = 57.0; CM = EYE / 160.0          # his eye over the floor, map units; a centimetre of a held model in his hands
BLADE = 20.0                          # his chest is turned this far to the right of his aim, as a man with a rifle stands (companion.zs has it too)
BODY = [('slayer', 'rsqav', 'consts.zs', 'rsqav', (1024, 1024)), ('doomguy', 'rsqavdg', 'consts_doomguy.zs', 'doomguy', (1024, 768))]
V = lambda *a: np.array(a, float)
n1 = lambda v: v / np.linalg.norm(v)
ss = lambda t: t * t * (3 - 2 * t)


def rot(ax, d):
    a = math.radians(d); x, y, z = n1(np.array(ax, float)); c, s = math.cos(a), math.sin(a); C = 1 - c
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s], [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


RX, RY, RZ = (lambda d: rot((1, 0, 0), d)), (lambda d: rot((0, 1, 0), d)), (lambda d: rot((0, 0, 1), d))      # RY(+) nods down, RZ(+) turns left


class Body:
    def __init__(b, name, folder, consts, skin, size):
        t = open(os.path.join(AV, 'zscript/rsqav', consts)).read(); num = r'\(?(-?[\d.]+)(?:, (-?[\d.]+), (-?[\d.]+)\))?'
        def get(fn):
            q = re.findall(r'return ' + num + ';', t[t.index(fn + '('):])[:2]; return [V(*map(float, m)) if m[1] else float(m[0]) for m in q]
        b.name, b.folder, b.skin, b.size = name, folder, skin, size
        b.k = k = EYE / float(re.search(r'EYEHEIGHT = ([\d.]+)', t)[1])
        b.sh, b.hip, b.rest, b.wr, b.hh = get('Shoulder'), get('Hip'), get('FootRest'), get('Wrist'), get('HandHinge')
        b.a1, b.a2, b.l1, b.l2, b.an = get('ArmL1'), get('ArmL2'), get('LegL1'), get('LegL2'), get('Ankle')
        for q in (b.sh, b.hip, b.rest, b.wr, b.a1, b.a2, b.l1, b.l2, b.an): q[0], q[1] = q[0] * k, q[1] * k
        b.p = {}
        for f in 'torso collar head uarm_r uarm_l farm_r farm_l hand_r hand_l thigh_r thigh_l shin_r shin_l foot_r foot_l'.split():
            m = read_md3(os.path.join(AV, 'models', folder, f + '.md3')); m['pos'] = m['pos'] * k; b.p[f] = m
        b.piv = (b.hip[0] + b.hip[1]) / 2; b.floor = (b.rest[0][2] + b.rest[1][2]) / 2 - (b.an[0] + b.an[1]) / 2
        b.H0 = b.piv[2] - b.floor                                 # the hips over the floor, standing straight
        b.mid = (b.sh[0] + b.sh[1]) / 2                           # between the shoulders

    # a piece put somewhere: its axes the columns of R, its origin at `at`. (positions, normals, uv, tris)
    def put(b, f, R, at, fr=0, long=1.0):
        m = b.p[f]; v = m['pos'][fr] * (1, 1, long); return v @ R.T + at, m['nrm'][fr] @ R.T, m['uv'], m['tris']


def limb(root, to, hint, l1, l2, tight):
    """Avatar math.zs RSQAV_Limb.Solve: where the middle joint goes, the two bones and the hinge"""
    w = to - root; d = np.linalg.norm(w); wn = w / d; dc = min(max(d, math.sqrt(l1 * l1 + l2 * l2 - 2 * l1 * l2 * math.cos(math.radians(tight)))), (l1 + l2) * .9995)
    q = n1(hint - wn * (hint @ wn)); al = math.acos(np.clip((l1 * l1 + dc * dc - l2 * l2) / (2 * l1 * dc), -1, 1)); mid = root + (q * math.sin(al) + wn * math.cos(al)) * l1; end = root + wn * dc
    return mid, end, n1(mid - root), n1(end - mid), np.cross(wn, q), d - dc


seg = lambda bone, hinge: np.array([hinge, np.cross(hinge, bone), -bone]).T


def merge(parts):
    p, n, u, t = [], [], [], []; o = 0
    for a, b, c, d in parts: p.append(a); n.append(b); u.append(c); t.append(d + o); o += len(a)
    return np.concatenate(p), np.concatenate(n), np.concatenate(u), np.concatenate(t)


# ---- LEGS: ankles (from the floor under the hips), how each foot is turned (yaw, pitch: toes down) and how far the hips are down
def leg_pair(b, hips, R, ank, foot, hint=(1, 0, 0)):
    """hips: where the middle of the hips is; R: how the pelvis stands"""
    out = []
    for s, c in enumerate('rl'):
        root = hips + R @ (b.hip[s] - b.piv); yaw, pit = foot[s]; F = RZ(yaw) @ RY(pit); h = RZ(yaw) @ V(*hint) + V(0, (-.12, .12)[s], 0)
        mid, end, u, f, hg, over = limb(root, ank[s], h, b.l1[s], b.l2[s], 30); out += [b.put('thigh_' + c, seg(u, hg), root), b.put('shin_' + c, seg(f, hg), mid), b.put('foot_' + c, F, end)]
        if over > .6: print('   %s: a leg is %.1f too short' % (b.name, over))
    return out


SIDE = (-1, 1); TOE = 6.2
def gait(b, ph, A, stance, lift, wide, back=0.):
    """one foot's place in the stride: on the floor it goes back in a straight line, then it swings forward"""
    if ph < stance: t = ph / stance; x = A * (1 - 2 * t); z = 0; pit = -14 * max(0, 1 - t * 5) + 34 * max(0, t * 3 - 2) ** 1.3; z = max(0, math.sin(math.radians(pit))) * TOE
    else: t = (ph - stance) / (1 - stance); x = A * (2 * ss(t) - 1); z = lift * math.sin(math.pi * t) + TOE * .56 * (1 - t) ** 3; pit = 34 * (1 - t) + back * math.sin(math.pi * min(1, t * 1.4)) * .6 - 14 * t
    return x, z, pit


def legs(b):
    F, name, drop = [], [], []; ay = [abs(b.rest[s][1] - b.piv[1]) for s in (0, 1)]
    def add(n, d, ank, foot, x=0.): F.append(merge(leg_pair(b, V(x, 0, b.H0 - d), np.eye(3), [V(a[0], a[1], a[2] + b.an[s]) for s, a in enumerate(ank)], foot))); name.append(n); drop.append(d)
    ST = [(-4.5, -ay[0] - .8, 0), (4.5, ay[1] + .8, 0)]; SF = [(-26, 0), (6, 0)]
    add('stand', DROP['stand'], ST, SF)                                                                                                  # 0
    for i in range(8): g = [gait(b, (i / 8 + s * .5) % 1, 11.5, .6, 4.2, 0) for s in (0, 1)]; add('walk%d' % i, DROP['walk'], [(g[s][0], SIDE[s] * ay[s] * .8, g[s][1]) for s in (0, 1)], [(SIDE[s] * 5, g[s][2]) for s in (0, 1)])   # 1-8
    for i in range(8): g = [gait(b, (i / 8 + s * .5) % 1, 17.0, .4, 9.5, 0, 45) for s in (0, 1)]; add('run%d' % i, DROP['run'], [(g[s][0] - 1.5, SIDE[s] * ay[s] * .6, g[s][1]) for s in (0, 1)], [(SIDE[s] * 3, g[s][2]) for s in (0, 1)])  # 9-16
    KN = [(-15.0, -ay[0] - .5, .5), (11.0, ay[1] + 1.0, 0)]; KF = [(-8, 62), (4, 0)]
    for i in (1, 2, 3):                                                                                                                  # 17-19: down on the right knee
        t = i / 3; add('kneel%d' % i, DROP['stand'] + (DROP['kneel'] - DROP['stand']) * t, [tuple(np.array(ST[s]) * (1 - t) + np.array(KN[s]) * t + (0, 0, (1.5 * math.sin(math.pi * t)))) for s in (0, 1)], [(SF[s][0] * (1 - t) + KF[s][0] * t, KF[s][1] * t) for s in (0, 1)])
    add('air', 0., [(-6, -ay[0], 5), (5, ay[1], 7)], [(-8, 30), (4, 18)])                                                                # 20
    return F, name


DROP = {'stand': 1.1, 'walk': 1.6, 'run': 3.0, 'kneel': 14.2}

# ---- ARMS. Everything here is in centimetres from between his shoulders, x along the aim. A hand is where its controller would be: (place, turn).
# The gun is in the right hand, so the right hand's controller is the gun's own frame: a held model needs nothing but that.
_u = math.radians(50.339); K_, F_ = V(math.cos(_u), 0, math.sin(_u)), V(math.sin(_u), 0, -math.cos(_u)); PALM = V(-1.5, 0, -4.2)     # Avatar bake.py GRIP, H2C: little finger to index, wrist to knuckles, the handle
def under(turn):
    """the left hand's turn, under a fore-end: index finger forward, palm up and to the right, fingers round the right side"""
    A = np.array([F_, V(0, -1, 0), K_]).T; fwd = V(1, 0, 0); up = RX(-28) @ V(0, 0, 1); f = np.cross(fwd, -up) * -1
    B = np.array([n1(np.cross(up, fwd)) * -1, up, fwd]).T
    B[:, 0] = np.cross(B[:, 1], B[:, 2]) * np.sign(np.linalg.det(np.array([F_, V(0, -1, 0), K_])))
    return turn @ B @ np.linalg.inv(A)


FORE = V(27.0, 0.0, 1.5)              # the fore-end he holds, from the gun hand's controller, in the gun's frame (cm)
MAG = V(9.0, 0.0, -11.0)              # where a magazine goes in
AIM = (V(27, -9.5, -1.0), np.eye(3)); LOW = (V(17, -11.5, -25), RZ(30) @ RY(33)); PATROL = (V(17, -12, -22), RZ(38) @ RY(22))
at_gun = lambda g, p: g[0] + g[1] @ p
def left_on(g, p=FORE):
    R = under(g[1]); return at_gun(g, p) - R @ PALM, R
def mix(a, b, t):
    q = a[1].T @ b[1]; ang = math.degrees(math.acos(np.clip((np.trace(q) - 1) / 2, -1, 1))); ax = V(q[2, 1] - q[1, 2], q[0, 2] - q[2, 0], q[1, 0] - q[0, 1])
    return a[0] * (1 - t) + b[0] * t, a[1] @ (rot(ax, ang * t) if ang > .1 else np.eye(3))


def arm_frames():
    """(name, gun hand, left hand, the left hand's fingers)"""
    f = []; both = lambda n, g: f.append((n, g, left_on(g), 'grip'))
    both('aim', AIM); both('kick', (AIM[0] + (-2.6, 0, .9), AIM[1] @ RY(-2.2))); both('kick2', (AIM[0] + (-1.2, 0, .4), AIM[1] @ RY(-1)))                   # 0-2
    both('raise1', mix(LOW, AIM, .35)); both('raise2', mix(LOW, AIM, .7)); both('low', LOW); both('low2', (LOW[0] + (.3, .2, -.9), LOW[1] @ RY(1.2)))        # 3-6 (two lows: he breathes)
    T = (V(21, -10, -11), RX(-24) @ RY(-14)); belt = (V(2, 27, -44), RZ(-20) @ RY(75)); hold = at_gun(T, MAG); R = under(T[1]) @ RX(35)                      # the gun tipped up to him, the left hand to the belt and back
    well = (hold - R @ PALM - V(0, 0, 3), R); mid = mix(left_on(T), belt, .5)
    f += [('mag1', mix(AIM, T, .6), mix(left_on(AIM), well, .5), 'relax'), ('mag2', T, well, 'grip'), ('mag3', T, (well[0] + (0, 3, -12), well[1]), 'grip'), ('mag4', T, mix(well, belt, .6), 'relax'), ('mag5', T, belt, 'grip'),
          ('mag6', T, mix(belt, well, .55), 'grip'), ('mag7', T, (well[0] + (0, 1, -5), well[1]), 'grip'), ('mag8', (T[0] + (0, 0, 1.6), T[1]), (well[0] + (0, 0, 1.6), well[1]), 'grip'), ('mag9', mix(T, AIM, .5), mix(well, left_on(AIM), .6), 'relax')]   # 7-15
    both('run', PATROL); both('run2', (PATROL[0] + (-2.5, 3.5, 1.5), RZ(8) @ PATROL[1]))                                                                     # 16, 17
    return f


POSE = dict(open=0, relax=1, grip=2, fist=3, point=4)
def arm_pair(b, SH, hands, body):
    """SH: the two shoulders; hands: (place, turn, fingers) in map units; body: how the chest stands, for the elbows"""
    out = []; fw, lf, up = body[:, 0], body[:, 1], body[:, 2]
    for s, c in enumerate('rl'):
        at, R, fin = hands[s]; to = at + R @ b.wr[s]; hint = lf * (SIDE[s] * .55) - up - fw * .35 - R[:, 2] * .45; w = to - SH[s]; d = np.linalg.norm(w); full = (b.a1[s] + b.a2[s]) * .985; sh = SH[s]
        if d > full: sh = sh + w / d * min(d - full, 2.2 * b.k); over = d - full - 2.2 * b.k; print('   %s: arm %s is %.1f too short' % (b.name, c, over)) if over > .3 else 0
        mid, end, u, f, hg, _ = limb(sh, to, hint, b.a1[s], b.a2[s], 22)
        kw = R @ b.hh[s]; kp = kw - f * (kw @ f); hp = -hg + f * (hg @ f); tw = 0 if min(np.linalg.norm(kp), np.linalg.norm(hp)) < 1e-4 else math.degrees(math.atan2(np.cross(n1(hp), n1(kp)) @ f, n1(hp) @ n1(kp)))
        tw = np.clip(tw, -120, 120) * .5; h2 = hg * math.cos(math.radians(tw)) + np.cross(f, hg) * math.sin(math.radians(tw))
        bend = math.degrees(math.acos(np.clip(f @ n1(-(R @ b.wr[s])), -1, 1))) - 8; cuff = .2 * min(2 * math.tan(math.radians(min(bend, 100) / 2)), 1) if bend > 0 and b.name == 'slayer' else 0      # Avatar math.zs RSQAV_Cuff: his stiff sleeve reaches over a bent wrist
        out += [b.put('uarm_' + c, seg(u, hg), sh), b.put('farm_' + c, seg(f, h2), mid, long=1 + cuff), b.put('hand_' + c, R, end - R @ b.wr[s], POSE[fin])]
    return out


def arms(b):
    F, G, name = [], [], []; B = RZ(-BLADE); SH = [B @ (b.sh[s] - b.mid) for s in (0, 1)]
    for n, g, l, fin in arm_frames(): F.append(merge(arm_pair(b, SH, [(g[0] * CM, g[1], 'grip'), (l[0] * CM, l[1], fin)], B))); G.append((g[0] * CM, g[1])); name.append(n)
    return F, name, G


# ---- DEATH, the whole of him: hit, the knees go, he sits back on them and falls on his back
def death(b):
    KEY = [  # t: hips x, hips over the floor (share of standing), pelvis nod, chest nod, head nod, ankles x (right, left), feet nod, hands (from the shoulders, cm: right, left)
        (0, 0, .96, 0, 4, 10, (-4, 4), (0, 0), (24, -12, -14), (30, 6, -18)), (1, -3, .90, -4, -10, -14, (-5, 5), (0, 0), (20, -34, -4), (24, 30, -10)), (2, -4, .74, 4, 8, 18, (-10, 0), (30, 20), (16, -26, -34), (18, 26, -34)),
        (3, -3, .47, 6, 16, 30, (-16, -15), (74, 74), (18, -24, -44), (16, 24, -44)), (4, -5, .40, -8, 4, 26, (-15, -13), (80, 80), (12, -30, -42), (12, 30, -42)), (5, -12, .27, -38, -36, -6, (1, 4), (30, 25), (6, -44, -24), (6, 46, -20)),
        (6, -15, .20, -70, -74, -50, (9, 11), (4, 0), (4, -50, 0), (2, 50, 6)), (7, -17, .19, -88, -88, -78, (8, 10), (-25, -20), (-4, -50, -14), (4, 48, -26)), (8, -17, .18, -88, -88, -84, (8.5, 10), (-40, -55), (-6, -50, -20), (4, 46, -32))]
    F = []
    for _, x, h, pn, cn, hn, ax, fn, hr, hl in KEY:
        R, C, N = RY(pn), RY(cn), RY(hn); low = (b.p['torso']['pos'][0] - b.piv) @ C.T; hips = V(x, 0, max(b.H0 * h, -low[:, 2].min() - .4)); ay = [abs(b.rest[s][1] - b.piv[1]) + 1 for s in (0, 1)]
        ank = [V(ax[s], SIDE[s] * ay[s], b.an[s] + max(0, math.sin(math.radians(fn[s]))) * TOE * .8 - (1.5 if fn[s] > 60 else 0)) for s in (0, 1)]
        if h < .16: ank = [a * (1, 1, .55) for a in ank]
        neck = hips + C @ -b.piv; SH = [neck + C @ b.sh[s] for s in (0, 1)]; mid = neck + C @ b.mid
        H = []
        for s, q in enumerate((hr, hl)):
            at = mid + C @ (V(*q) * CM); at[2] = max(at[2], 3.0); d = n1(at - SH[s]); y = n1(np.cross(V(0, 0, 1), d)); H.append((at, np.array([d, y, np.cross(d, y)]).T, 'relax'))
        F.append(merge(leg_pair(b, hips, R, ank, [(-10, fn[0]), (10, fn[1])], (1, 0, .4)) + [b.put('torso', C, neck), b.put('collar', C, neck), b.put('head', N, neck)] + arm_pair(b, SH, H, C)))
    return F


# ---- writing. More than 4096 points go in as several surfaces, a piece at a time
def write(path, F, skin, names=None):
    pos = [f[0] for f in F]; uv, tr = F[0][2], F[0][3]; S = []; own = np.zeros(len(uv), int)
    adj = tr.max(1); cut = [0]; ends = [0]                                                            # pieces are laid one after another, so points split cleanly where no triangle spans
    lo, hi = tr.min(1), tr.max(1); o = np.argsort(lo); top = -1
    for i in o:
        if lo[i] > top: cut.append(lo[i])
        top = max(top, hi[i])
    cut = sorted(set(cut + [len(uv)])); a = 0
    while a < len(uv):
        e = max([c for c in cut if a < c <= a + 4000]); t = tr[(tr.min(1) >= a) & (tr.max(1) < e)] - a
        S.append(dict(name='s%d' % len(S), skin=skin, tris=t, uv=uv[a:e], pos=np.stack([f[0][a:e] for f in F]), nrm=np.stack([f[1][a:e] for f in F]))); a = e
    assert sum(len(s['tris']) for s in S) == len(tr) and max(np.abs(p).max() for p in pos) < 500
    mesh.write(path, S); print('%-28s %2d frames %5d points %5d triangles %d surfaces %4d KB' % (os.path.basename(path), len(F), len(uv), len(tr), len(S), os.path.getsize(path) // 1024))


# ---- a look at it: every triangle flat, far to near
def draw(parts, tex, yaw, size=300, zoom=4.2, mid=30, tilt=8):
    im = Image.new('RGB', (size, size), (52, 54, 60)); D = ImageDraw.Draw(im); R = RY(-tilt) @ RZ(yaw); P = []
    for (p, n, u, t), T in parts:
        q = p @ R.T; m = n @ R.T; c = T[np.clip((u[t].mean(1)[:, 1] % 1 * T.shape[0]).astype(int), 0, T.shape[0] - 1), np.clip((u[t].mean(1)[:, 0] % 1 * T.shape[1]).astype(int), 0, T.shape[1] - 1)]
        l = np.clip(m[t].mean(1) @ n1(V(.8, .4, .7)), 0, 1) * 1.6 + .9; P.append((q[t], c * l[:, None], m[t].mean(1)[:, 0]))
    q, c, f = (np.concatenate([x[i] for x in P]) for i in range(3)); keep = f > -.25; q, c = q[keep], c[keep]
    for i in np.argsort(q[:, :, 0].mean(1)): D.polygon([(size / 2 - v[1] * zoom, size / 2 - (v[2] - mid) * zoom) for v in q[i]], fill=tuple(int(min(255, x)) for x in c[i]))
    return im


def sheet(b, L, T, H, A, G, D, gun):
    tex = np.asarray(Image.open(os.path.join(OUT, 'companion_%s.png' % b.name)).convert('RGB'), float); mv = lambda f, R, at: (f[0] @ R.T + at, f[1] @ R.T, f[2], f[3]); W = []
    def man(l, a, drop, yaw, pit=0, legyaw=0, turn=0):
        hips = V(0, 0, b.H0 - drop); C = RZ(-BLADE) @ RY(pit * .3 + turn); neck = hips + C @ -b.piv; mid = neck + C @ b.mid; g = [(mv(gun[a], RY(pit), mid), GT)] if gun else []
        return draw([(mv(L[l], RZ(legyaw), 0), tex), (mv(T, C, hips), tex), (mv(H, RY(pit * .6), neck), tex), (mv(A[a], RY(pit), mid), tex)] + g, tex, yaw)
    for y in (90, 35, 180, -60): W.append(man(0, 0, DROP['stand'], y))
    for y in (90, 35, -90, 0): W.append(man(0, 5, DROP['stand'], y))
    W += [man(1 + i * 2, 16, DROP['walk'], 90) for i in range(4)] + [man(9 + i * 2, 16 + i % 2, DROP['run'], 90, turn=8) for i in range(4)] + [man(19, 0, DROP['kneel'], y) for y in (90, 35)] + [man(0, 0, DROP['stand'], 90, -40), man(0, 0, DROP['stand'], 90, 35)]
    W += [man(0, 7 + i, DROP['stand'], 35) for i in range(9)] + [man(18, 5, DROP['stand'] + (DROP['kneel'] - DROP['stand']) * 2 / 3, 60), man(20, 16, 0, 60), man(3, 0, DROP['walk'], 35, legyaw=60)]
    W += [draw([(mv(f, np.eye(3), V(12, 0, 0)), tex)], tex, 90, zoom=3.6, mid=24, tilt=0) for f in D] + [draw([(mv(D[8], np.eye(3), V(12, 0, 0)), tex)], tex, 60, zoom=3.6, mid=2, tilt=60)]
    W += [draw([(mv(A[a], np.eye(3), 0), tex)], tex, y, zoom=9, mid=-4) for a in (0, 5, 8, 9, 11) for y in (90, 0, -60)]
    im = Image.new('RGB', (300 * 8, 300 * ((len(W) + 7) // 8)))
    for i, w in enumerate(W): im.paste(w, (i % 8 * 300, i // 8 * 300))
    im.save(os.path.join(LOOK[0], 'companion_%s.png' % b.name))


# ---- the small things: the column he comes in on, the health tick, the sounds (all made here, nobody's)
def small():
    N, F = 24, []
    for i in range(8):                                                                               # a column that shoots up and thins out, two rings that run out over the floor
        t = i / 7; q = []; r = 15 * (1 - .75 * t ** 2); h = 74 * min(1, t * 2.2 + .15)
        ring = lambda r, z: np.array([(r * math.cos(2 * math.pi * k / N), r * math.sin(2 * math.pi * k / N), z) for k in range(N + 1)])
        for (r0, z0), (r1, z1), v0, v1 in (((r, 0), (r * .8, h), 0, .5), ((10 + 34 * t, .6), (16 + 40 * t, .6), .5, 1)):
            p = np.concatenate([ring(r0, z0), ring(r1, z1)]); u = np.array([(k / N, v) for v in (v0, v1) for k in range(N + 1)]); f = np.array([x for k in range(N) for x in ((k, k + 1, N + 1 + k), (k + 1, N + 2 + k, N + 1 + k))]); q.append((p, np.tile([0, 0, 1.], (len(p), 1)), u, f))
        F.append(merge(q))
    write(os.path.join(OUT, 'companion_beam.md3'), F, 'companion_beam.png')
    y, x = np.mgrid[0:64, 0:32]; v = np.where(y < 32, np.clip(1 - y / 32, 0, 1) ** 1.4 * (.55 + .45 * ((x // 2) % 3 == 0)), np.sin(np.clip((y - 32) / 32, 0, 1) * math.pi) ** 2); Image.fromarray((v[..., None] * (90, 255, 150)).astype('uint8')).save(os.path.join(OUT, 'companion_beam.png'))
    F = []
    for i in range(1, 11):                                                                           # the tick: ten little blocks, i of them lit; the rest folded away
        q = []
        for k in range(10): a = -5 + k; w = .8 if k < i else 0; p = V(0, 0, 0) + [(0, -a, 0), (0, -a - w, 0), (0, -a - w, 1.3), (0, -a, 1.3)]; q.append((p, np.tile([1., 0, 0], (4, 1)), np.array([(0, 0), (1, 0), (1, 1), (0, 1.)]), np.array([(0, 1, 2), (0, 2, 3)])))
        F.append(merge(q))
    write(os.path.join(OUT, 'companion_tick.md3'), F, 'companion_tick_g.png')
    for n, c in (('g', (70, 230, 60)), ('y', (240, 200, 40)), ('r', (240, 50, 40))): Image.new('RGB', (4, 4), c).save(os.path.join(OUT, 'companion_tick_%s.png' % n))
    Image.new('RGBA', (1, 1), (0, 0, 0, 0)).save(os.path.join(OUT, 'companion_clear.png'))
    r = np.random.default_rng(22); S = 22050; T = lambda s: np.arange(int(S * s)) / S
    def low(x, k): return np.convolve(x, np.hanning(k) / np.hanning(k).sum(), 'same')
    def save(n, x): x = np.tanh(x / np.abs(x).max() * 1.15) * .8; w = wave.open(os.path.join(OUT, 'companion_%s.wav' % n), 'wb'); w.setparams((1, 2, S, 0, 'NONE', '')); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
    t = T(.32); nz = r.normal(size=len(t)); save('fire', nz * np.exp(-t * 90) + low(nz, 9) * 3 * np.exp(-t * 26) + 1.6 * np.sin(2 * math.pi * (55 * t + 6 * (1 - np.exp(-t * 30)))) * np.exp(-t * 18) + low(np.roll(nz, 900), 21) * 1.2 * np.exp(-t * 9))
    def click(t, at, f, d): k = np.clip(t - at, 0, None); return (t >= at) * (np.sin(2 * math.pi * f * k) + .7 * np.sin(2 * math.pi * f * 2.71 * k) + .8 * r.normal(size=len(t))) * np.exp(-k * d)
    t = T(.22); save('mag_out', click(t, .01, 1900, 90) + .7 * click(t, .07, 900, 60)); t = T(.3); save('mag_in', click(t, .01, 700, 60) + 1.2 * click(t, .12, 1500, 80) + .6 * click(t, .16, 2400, 110))
    def radio(n, notes, bend=0):                                                                     # his radio: a squelch, two or three notes with a hiss round them, a squelch
        L = sum(d for _, d in notes) + .13; t = T(L); x = .22 * low(r.normal(size=len(t)), 5); x[int(S * .035):-int(S * .05)] *= .25; a = .05
        for f, d in notes: k = np.clip(t - a, 0, None); m = (t >= a) & (t < a + d); x += m * np.sign(np.sin(2 * math.pi * (f * k + bend * k * k))) * .35 * np.minimum(1, np.minimum(k * 200, np.clip(a + d - t, 0, None) * 200)); a += d
        save(n, low(x, 5))
    radio('yes', [(880, .06), (1175, .09)]); radio('here', [(660, .07), (880, .07), (1320, .11)]); radio('hold', [(700, .09), (700, .09)]); radio('go', [(990, .05), (0, .03), (990, .05), (1480, .08)]); radio('hurt', [(520, .08), (390, .14)], -300); radio('lost', [(520, .12), (390, .12), (260, .3)], -90)
    t = T(.9); save('beam', np.sin(2 * math.pi * (240 * t + 620 * t * t)) * np.sin(math.pi * np.clip(t / .9, 0, 1)) ** 2 * (.6 + .4 * np.sin(2 * math.pi * 31 * t)) + .5 * low(r.normal(size=len(t)), 7) * np.sin(math.pi * t / .9) ** 3)


# ---- MODELDEF
MD = ['// GENERATED by tools/companion_bake.py. Do not edit. The Beacon\'s marine (zscript/rsqga/companion.zs): RSQ Avatar\'s two bodies, posed.\n// QGC + L legs, T torso, H head, A arms, D dying for the Slayer; M, U, E, B, F for Doomguy (the DG classes: a block belongs to one class, and the engine glides to the next state). A sprite name holds 26 frames.\n']
def block(cls, model, skins, frames, extra=(), more=None):
    r = ['Model %s' % cls, '{', '\tPath "models/rsqga"', '\tModel 0 "%s"' % model] + ['\t' + s for s in skins]
    if more: r += ['\tModel 1 "%s"' % more[0], '\tSkin 1 "%s"' % more[1]]
    r += ['\tScale 1.0 1.0 1.0'] + ['\t' + e for e in extra]
    for spr, l, f in frames: r += ['\tFrameIndex %s %s 0 %d' % (spr, l, f)] + (['\tFrameIndex %s %s 1 %d' % (spr, l, f)] if more else [])
    MD.append('\n'.join(r + ['}']) + '\n')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); [os.remove(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.startswith('companion')]
    L_ = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'; NUM = []; gsrc = mesh.read(RIFLE[0]) if RIFLE else None; GT = None
    if RIFLE: im = Image.open(RIFLE[1]).convert('RGB'); im.save(os.path.join(OUT, 'companion_rifle.png')); GT = np.asarray(im, float)
    small()
    for i, (B, C) in enumerate(zip(BODY, ('LTHAD', 'MUEBF'))):
        b = Body(*B); n = b.name
        for q in ('', '_d1', '_d2'): Image.open(os.path.join(AV, 'models', b.folder, b.skin + q + '.png')).convert('RGB').resize(b.size, Image.LANCZOS).save(os.path.join(OUT, 'companion_%s%s.png' % (n, q)), optimize=True)
        L, ln = legs(b); T = merge([b.put('torso', np.eye(3), -b.piv), b.put('collar', np.eye(3), -b.piv)]); H = merge([b.put('head', np.eye(3), V(0, 0, 0))]); A, an, G = arms(b); D = death(b); gun = None
        for k, F in (('legs', L), ('torso', [T]), ('head', [H]), ('arms', A), ('death', D)): write(os.path.join(OUT, 'companion_%s_%s.md3' % (n, k)), F, 'companion_%s.png' % n)
        if RIFLE:
            m = merge([(s['pos'][0] * CM, s['nrm'][0], s['uv'], s['tris']) for s in gsrc]); gun = [(m[0] @ R.T + at, m[1] @ R.T, m[2], m[3]) for at, R in G]
            write(os.path.join(OUT, 'companion_%s_rifle.md3' % n), gun, 'companion_rifle.png')
        sk = ['Skin 0 "companion_%s.png"' % n]; fl = ['USEACTORPITCH', 'USEACTORROLL', 'CORRECTPIXELSTRETCH', 'NOPERPIXELLIGHTING']; S = ['QGC' + c for c in C]; dg = 'DG' if i else ''
        block('RSQGA_Companion' + dg, 'companion_%s_legs.md3' % n, sk, [(S[0], L_[f], f) for f in range(len(L))], fl[2:])
        block('RSQGA_CompanionTorso' + dg, 'companion_%s_torso.md3' % n, sk, [(S[1], 'A', 0)], fl); block('RSQGA_CompanionHead' + dg, 'companion_%s_head.md3' % n, sk, [(S[2], 'A', 0)], fl)
        block('RSQGA_CompanionArms' + dg, 'companion_%s_arms.md3' % n, sk, [(S[3], L_[f], f) for f in range(len(A))], fl, ('companion_%s_rifle.md3' % n, 'companion_rifle.png') if RIFLE else None)
        block('RSQGA_Companion' + dg, 'companion_%s_death.md3' % n, sk, [(S[4], L_[f], f) for f in range(len(D))], fl[2:])
        q = lambda v: '%.2f, %.2f, %.2f' % tuple(v); NUM.append('%s: hips %.2f  neck from hips (%s)  shoulders from neck (%s)' % (n, b.H0, q(-b.piv), q(b.mid)))
        if LOOK: sheet(b, L, T, H, A, G, D, gun)
    lit = lambda k: 'r' if k < 3 else 'y' if k < 6 else 'g'
    for c in 'ryg': block('RSQGA_CompanionTick', 'companion_tick.md3', ['Skin 0 "companion_tick_%s.png"' % c], [('QGCK', L_[k], k) for k in range(10) if lit(k) == c], ['CORRECTPIXELSTRETCH', 'DONTCULLBACKFACES', 'NoInterpolation'])
    block('RSQGA_CompanionBeam', 'companion_beam.md3', ['Skin 0 "companion_beam.png"'], [('QGCO', L_[k], k) for k in range(8)], ['CORRECTPIXELSTRETCH', 'DONTCULLBACKFACES'])
    # the beacon itself (gadgets.py forges it): its lamp dark while he is out, green when it is ready, red while it charges
    bea = lambda m, sc, off, spr, li: MD.append('Model RSQGA_Beacon\n{\n\tPath "models/rsqga"\n\tModel 0 "%s"\n\tSurfaceSkin 0 0 "beacon.png"\n\tSurfaceSkin 0 1 "li_%s.png"\n\tScale %s\n%s\tFrameIndex %s 0 0\n}\n' % (m, li, sc, off, spr))
    for l, li in zip('EFG', ('off', 'green', 'red')): bea('held_beacon.md3', '-1.0 1.0 1.0', '\tOffset 0.0 -30.0 -5.0\n\tNoInterpolation\n', 'QGAH ' + l, li)
    bea('beacon.md3', '0.800 0.800 0.800', '', 'QGAI L', 'red')
    open(os.path.join(HERE, '..', 'MODELDEF.companion'), 'w').write('\n'.join(MD))
    print('\n'.join(NUM)); print('drops', DROP); print('gun hand (cm from between the shoulders, x the aim): aim %s, fore-end %s from it, magazine %s from it; low %s' % (AIM[0], FORE, MAG, LOW[0]))

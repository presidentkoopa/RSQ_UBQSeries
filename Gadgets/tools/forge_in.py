#!/usr/bin/env python3
"""TOOL ONLY. The forged gadgets into the mod (2026-12-24): skins, world copies, both bodies' posed hands, figures, icons, MODELDEF.

    FORGE2=<RS_Forge2 checkout with examples/gadgets baked> $F2PY Gadgets/tools/forge_in.py [quick]        quick: no skins and no icons

Shapes and bakes: RS_Forge2 examples/gadgets (make.py says which kit each piece is out of). How each is held: tools/forge/table.py. The fingers close by themselves
until they touch (tools/forge/holds.py), for the Slayer's gauntlet and for Doomguy's glove. A TURRET IS IN SECTIONS: base, head, barrel, each a model of its own about ONE
point, the pivot, so a script puts all of them at the same place; its JOINTS come out of make.py into zscript/rsqga/forged.zs."""
import json, math, os, re, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); G_ = os.path.join(HERE, '..'); sys.path[:0] = [os.path.join(HERE, 'forge')]
from holds import *
from table import TABLE
HERE = os.path.dirname(os.path.abspath(__file__))              # (holds.py has a HERE of its own)
FORGE = os.path.abspath(os.path.join(F, '..', '..')); sys.path.insert(0, FORGE)
M = os.path.join(G_, 'models', 'rsqga'); QUICK = 'quick' in sys.argv; ST = 1.2; SIZE = 1024
LIT = dict(sentry_cannon=['eye'], mine_charge=['charge_glass', 'charge_lamp', 'charge_lit'], mine_arms=['mine_button'], mine_trip=['mine_eye'], mine_ball=['mine_lamp'], decoy=['cell_lens', 'cell_windows'], shield=['orb_light'],
           pad=['pad_light'], burner=['reactor_glow'], alarm=['alarm_dome'], handset=['handset_lights'], scanner=['tracker_glass', 'tracker_arcs'], stick=['yoke_button', 'yoke_ring'], stinger=['stinger_eyes'], car=['cab_lights'])
NAMES = ['sentry_cannon', 'sentry_gatling', 'sentry_light', 'mine_charge', 'mine_arms', 'mine_trip', 'mine_ball', 'decoy', 'shield', 'pad', 'burner', 'alarm', 'handset', 'scanner', 'stick', 'stinger', 'car']
LETTER = dict(sentry_cannon='1', sentry_gatling='2', sentry_light='3', mine_charge='4', mine_arms='5', mine_trip='6', mine_ball='7', decoy='D', shield='E', pad='P', burner='8', car='9', stinger='T')
spec = lambda n: json.load(open(os.path.join(F, n, 'weapon.json')))

ref = mesh.read(A + 'models/rsqav/held_hand.md3')[0]
def sign(p, n, t): c = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]); return np.sign((c * n[t[:, 0]]).sum())
WIND = sign(ref['pos'][0], ref['nrm'][0], ref['tris'])

def surf(name, part, move=None, frames=None):
    """a part of low.npz as a surface; frames: [(how the points go, how the normals go)]"""
    v, f, uv, n = part; a = np.c_[v[f].reshape(-1, 3), np.asarray(uv).reshape(-1, 2), np.asarray(n).reshape(-1, 3)]
    _, first, inv = np.unique(np.round(a * np.r_[[512] * 3, [16384] * 2, [40] * 3]).astype(np.int64), axis=0, return_index=True, return_inverse=True); a = a[first]; t = inv.reshape(-1, 3)
    P, N = a[:, :3], a[:, 5:]; fr = frames or [lambda p, q: (p, q)]; out = [g(P, N) for g in fr]
    if move: out = [move(p, q) for p, q in out]
    pos, nrm = np.array([o[0] for o in out]), np.array([o[1] for o in out])
    if sign(pos[0], nrm[0], t) != WIND: t = t[:, ::-1]
    return dict(name=name, skin='', tris=t, uv=a[:, 3:5], pos=pos, nrm=nrm)

def put(R, at=(0, 0, 0), k=1.0, st=1.0):
    at = np.asarray(at, float)
    def g(p, n): q = (p * k) @ R.T + at; m = n @ R.T; q = q / (1, 1, st); m = m * (1, 1, st); return q, m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
    return g
def about(R, c): c = np.asarray(c, float); return lambda p, n: ((p - c) @ R.T + c, n @ R.T)
def write(name, S): mesh.write(os.path.join(M, name + '.md3'), S); print('%-18s %2d frames %6d triangles' % (name, len(S[0]['pos']), sum(len(s['tris']) for s in S)))
def box(parts): a = np.concatenate([p[0] for p in parts.values()]); return a.min(0), a.max(0)

# ---------------------------------------------------------------- skins
def skins():
    from forge2.forged.kit import surface
    for n in NAMES:
        to = os.path.join(M, 'fg_%s.png' % n); surface.pictures(os.path.join(F, n), to, SIZE)
        if n in LIT: surface.lit(os.path.join(F, n), to, LIT[n], 512); os.replace(to[:-4] + '_g.png', to[:-4] + '_b.png')
        for x in os.listdir(M):
            if x.startswith('fg_%s_' % n) and not x.endswith('_b.png'): os.remove(os.path.join(M, x))
        print('skin', n)
    from PIL import Image
    w = Image.open(os.path.join(HERE, 'forge', 'old', 'wall_green.png')); r, g, b = w.convert('RGB').split(); q = Image.merge('RGB', (r, b.point(lambda x: x), g)); q = Image.merge('RGB', (r, Image.blend(b, g, .55), g))
    if w.mode == 'RGBA': q.putalpha(w.split()[3])
    q.save(os.path.join(M, 'wall_blue.png'))

# ---------------------------------------------------------------- the turrets
TUR = ['sentry_cannon', 'sentry_gatling', 'sentry_light']; PIV = dict(sentry_cannon=30.0, sentry_gatling=36.0, sentry_light=28.0)
BASE = {'sentry_cannon': ('base',), 'sentry_gatling': ('base', 'neck'), 'sentry_light': ('base',)}
def legs_of(n):
    """the hinge of the legs: (axis x y, the height they hang from, how far out it is, how far a leg is splayed)"""
    s = spec(n); ax = np.array(s['joints']['turn'][0][:2]); v = load(n, only=('base',))['base'][0]; r = np.linalg.norm(v[:, :2] - ax, axis=1); k = s['size']; far = r > r.max() * .93; fr, fz = r[far].mean(), v[far][:, 2].mean()
    top, out = dict(sentry_cannon=(-1.7, .6), sentry_gatling=(0.0, .22), sentry_light=(-.02, .10))[n]; z = top * k + s['origin'][2]; o = out * k
    return ax, z, o, math.degrees(math.atan2(fr - o, z - fz))
def fold(n, deg):
    """every point of a leg turned about its hinge: deg 0 as it stands"""
    ax, z, o, _ = legs_of(n)
    def g(p, q):
        d = p[:, :2] - ax; r = np.linalg.norm(d, axis=1); a = np.arctan2(d[:, 1], d[:, 0]); below = (p[:, 2] < z + .3) & (r > o * .9)
        v = load(n, only=('base',))['base'][0]; rr = np.linalg.norm(v[:, :2] - ax, axis=1); feet = v[rr > rr.max() * .9]; fa = np.arctan2(feet[:, 1] - ax[1], feet[:, 0] - ax[0]); best = max(np.arange(0, 120, .5), key=lambda t: np.cos(3 * (fa - np.radians(t))).sum())
        leg = np.radians(best) + np.round((a - np.radians(best)) / (2 * np.pi / 3)) * 2 * np.pi / 3; P, Q = p.copy(), q.copy()
        for l in np.unique(leg[below].round(4)):
            i = below & (np.abs(leg - l) < .01); u = np.array([math.cos(l), math.sin(l), 0]); c = np.r_[ax, z] + u * o; R = rot(np.cross([0, 0, 1.], u), deg); P[i] = (p[i] - c) @ R.T + c; Q[i] = q[i] @ R.T
        return P, Q
    return g
def turret(i, n):
    s = spec(n); J = {k: np.array(v[0], float) for k, v in s['joints'].items()}; piv = J['turn']; P = load(n); _, _, _, splay = legs_of(n); low = lambda deg: fold(n, deg)(P['base'][0], np.zeros((len(P['base'][0]), 3)))[0][:, 2].min()
    k = PIV[n] * ST / (piv[2] - low(0)); T = i + 1; ang = []
    for f in range(17): x = min(max((f - 4) / 12, 0), 1); ang.append(splay * (1 - x * x * (3 - 2 * x)) * .93)       # it stands on folded legs, and they go out
    lows = [low(a) for a in ang]; rise = [(lows[-1] - l) * k / ST for l in lows]                       # how much higher the pivot is than when it stands
    S = [surf(b, P[b], None, [(lambda a, l: lambda p, q: put(SAME, (-piv[0] * k, -piv[1] * k, -l * k), k, ST)(*(fold(n, a)(p, q) if b == 'base' else (p, q))))(a, l) for a, l in zip(ang, lows)]) for b in BASE[n]]
    write('fg_base%d' % T, S)
    m = put(SAME, -piv * k, k, ST); write('fg_head%d' % T, [surf(b, P[b], m) for b in P if b == 'head' or b == 'eye'])
    ax = J['barrel']; step = 0 if n == 'sentry_cannon' else 15
    write('fg_barrel%d' % T, [surf('barrel', P['barrel'], m, [about(rot((1, 0, 0), step * j), ax) for j in range(4)])])
    muz = (P['barrel'][0][:, 0].max() - piv[0]) * k; fl = mesh.read(os.path.join(HERE, 'forge', 'old', 'sentry_flash.md3')); b = [x['pos'][0] for x in fl]; x0 = min(q[:, 0].min() for q in b); big = dict(sentry_cannon=1.5, sentry_gatling=1.0, sentry_light=.75)[n]
    for x in fl: c = x['pos'].mean((0, 1)); x['pos'] = (x['pos'] - (x0, 0, 0)) * big + (muz - 1, 0, 0)
    write('fg_flash%d' % T, fl)
    # folded, whole: in the hand and on the floor
    F_ = {b: ((fold(n, splay * .93)(P[b][0], np.zeros((len(P[b][0]), 3)))[0]) if b == 'base' else P[b][0], *P[b][1:]) for b in P}
    off = lambda q: ((np.array(q) - piv) * k / (1, 1, ST)).round(2).tolist(); at, way, high = s['joints']['show']
    return dict(name=n, k=k, rise=[round(r, 2) for r in rise], piv=PIV[n], muzzle=round(muz, 2), joints={q: off(v) for q, v in J.items() if q != 'turn'}, show=off(at), high=round(high * s['size'] * k, 2)), F_

# ---------------------------------------------------------------- the rest in the world: (how it lies, how big (map units), stands on its lowest point)
WORLD = dict(mine_charge=(UP, 12, 1), mine_arms=(UP, 15, 1), mine_trip=(rot((0, 1, 0), -90), 13, 1), mine_ball=(SAME, 10, 0), decoy=(SAME, 24, 1), shield=(SAME, 27, 1), pad=(UP, 40, 1), burner=(UP, 30, 1), car=(NOSE, 27, 1), stinger=(SAME, 11, 0),
             alarm=(FWD, 15, 1), handset=(FWD, 24, 1), scanner=(FWD, 22, 1), stick=(FWD, 15, 1))
def claws(deg):
    def g(p, n):
        r = np.linalg.norm(p[:, :2], axis=1); a = np.degrees(np.arctan2(p[:, 1], p[:, 0])); P, N = p.copy(), n.copy(); up = (p[:, 2] > -5.4) & (r > 1.9)
        for l in (90, 210, 330):
            i = up & (np.abs((a - l + 180) % 360 - 180) < 60); u = np.array([math.cos(math.radians(l)), math.sin(math.radians(l)), 0]); c = u * 2.2 + (0, 0, -5.6); R = rot(np.cross([0, 0, 1.], u), deg); P[i] = (p[i] - c) @ R.T + c; N[i] = n[i] @ R.T
        return P, N
    return g
# ---- WHAT THE OTHER HAND WORKS (2026-12-24, his word: "we need to manipulate them all"): a part's poses, a frame each, in the forge's own frame (the face looks to -y).
def arms(deg):
    """the clamp mine: each of its four arms bent at the hub. + towards its face (cocked), - away from it (shut on what it is on)"""
    def g(p, n):
        r = np.hypot(p[:, 0], p[:, 2]); a = np.arctan2(p[:, 2], p[:, 0]); tip = r > r.max() * .93; first = np.angle(np.exp(4j * a[tip]).mean()) / 4; P, N = p.copy(), n.copy()
        arm = first + np.round((a - first) / (np.pi / 2)) * np.pi / 2; u = np.c_[np.cos(arm), 0 * arm, np.sin(arm)]; t = np.clip(((p * u).sum(1) - 2.9) / 1.6, 0, 1); t = t * t * (3 - 2 * t)
        for i in np.where(t > 0)[0]: c = u[i] * 3.7 + (0, .4, 0); R = rot(np.cross(u[i], [0, -1., 0]), deg * t[i]); P[i] = R @ (p[i] - c) + c; N[i] = R @ n[i]
        return P, N
    return g
def proud(far, wire=False):
    """the laser mine: its battery stands out of its cradle, and the wires' ends go with it"""
    def g(p, n): w = np.clip((-p[:, 2] - .3) / 4.2, 0, 1) if wire else np.ones(len(p)); P = p.copy(); P[:, 0] += far * w * w * (3 - 2 * w); return P, n
    return g
def turned(deg):
    """the burner: the ring with its three clamps turned about the middle"""
    R = rot((0, 1, 0), deg)
    return lambda p, n: (p @ R.T, n @ R.T)
def ring_off(part):
    """the burner's ring with its clamps cut out of its body: (what stays, the ring). A triangle that is half of each stays: all that is round there looks the same turned"""
    v, f, uv, n = part; r = np.hypot(v[:, 0], v[:, 2]); a = np.degrees(np.arctan2(v[:, 2], v[:, 0])); clamp = (np.abs((a - 90 + 60) % 120 - 60) < 24) & (r > 4.9) & (v[:, 1] < -2.75)
    foot = (np.abs((a - 90 + 60) % 120 - 60) < 26) & (r > 4.6); go = (((r > 6.05) & (v[:, 1] < -.15)) | clamp)[f].all(1) | (clamp[f].any(1) & foot[f].all(1))
    # behind each clamp, where nothing was ever made: a piece of plate a hair under the plate's own height, in its colour
    by = (np.abs(np.abs((a - 90 + 60) % 120 - 60) - 30) < 5) & (r > 4.4) & (r < 5.6); y = np.percentile(v[by][:, 1], 25) + .12; c = np.argmin(np.hypot(v[f[~go]][:, :, 0].mean(1), v[f[~go]][:, :, 2].mean(1) - 4.6) + np.abs(v[f[~go]][:, :, 1].mean(1) - y)); u0 = uv[~go][c].mean(0); W, F_ = [], []
    for l in (90, 210, 330):
        t = np.radians(np.linspace(l - 26, l + 26, 7)); b = len(v) + len(W) * 14; W.append(np.vstack([np.c_[q * np.cos(t), 0 * t + y, q * np.sin(t)] for q in (4.5, 6.9)])); F_ += [x for i in range(6) for x in ((b + i, b + i + 7, b + i + 1), (b + i + 1, b + i + 7, b + i + 8))]
    v2 = np.vstack([v] + W); F_ = np.array(F_); e = np.cross(v2[F_[:, 1]] - v2[F_[:, 0]], v2[F_[:, 2]] - v2[F_[:, 0]])[:, 1]; F_[e > 0] = F_[e > 0][:, ::-1]; k = len(F_)
    return (v2, np.vstack([f[~go], F_]), np.concatenate([uv[~go], np.tile(u0, (k, 3, 1))]), np.concatenate([n[~go], np.tile([0, -1., 0], (k, 3, 1))])), (v, f[go], uv[go], n[go])
STILL = lambda p, n: (p, n)
def poses(n, q):
    """every pose of a part, or None: it has one. mine_arms: flat, cocked, shut; mine_trip: as you get it, pushed in; burner: as you get it, turned"""
    if n == 'mine_arms': return [STILL, arms(32), arms(-48)] if q == 'mine' else [STILL] * 3
    if n == 'mine_trip': return [proud(1.7, q == 'mine_wires'), STILL] if q in ('mine_battery', 'mine_wires') else [STILL] * 2
    if n == 'burner': return [STILL, turned(38)] if q == 'reactor_ring' else [STILL] * 2
CAGE = about(rot((1, 0, 0), 118), (0, .4, 2.9))
def blips(part):
    """the scanner's picture without the two that were drawn on it: ours are alive"""
    v, f, uv, n = part; p = np.arange(len(v))
    def r(a):
        while p[a] != a: p[a] = p[p[a]]; a = p[a]
        return a
    for t in f: p[r(t[0])] = r(t[1]); p[r(t[1])] = r(t[2])
    root = np.array([r(i) for i in range(len(v))]); keep = np.ones(len(f), bool)
    for c in np.unique(root): q = v[root == c]; e = np.ptp(q, 0); keep &= ~((root[f[:, 0]] == c) & (e[0] < 1.3) & (e[2] < 1.3) & (min(e[0], e[2]) > .35))
    return v, f[keep], uv[keep], n[keep]
def parts_of(n):
    P = load(n)
    if n == 'scanner': P['tracker_arcs'] = blips(P['tracker_arcs'])
    if n == 'mine_trip': P.pop('mine_beam', None)
    if n == 'burner': P['reactor'], P['reactor_ring'] = ring_off(P['reactor'])
    return P
def world():
    for n, (R, big, foot) in WORLD.items():
        P = parts_of(n); lo, hi = box({q: (p[0] @ R.T,) for q, p in P.items()}); k = big / (hi - lo).max(); c = -(lo + hi) / 2 * k
        if foot: c[2] = -lo[2] * k
        m = put(R, c, k, ST); S = []
        for q, p in P.items():
            fr = poses(n, q)
            if n == 'shield': fr = [claws(0), claws(34)] if q == 'orb' else [about(np.eye(3), (0, 0, 0))] * 2
            if n == 'car':
                fr = [about(np.eye(3), (0, 0, 0))] * 8
                if q[-1].isdigit(): h = P['knobby' + q[-1]][0]; o = (h.min(0) + h.max(0)) / 2; fr = [about(rot((0, 1, 0), -45 * j), o) for j in range(8)]
            S.append(surf(q, p, m, fr))
        write('fg_' + n, S)
    t = np.linspace(0, 2 * np.pi, 7)[:-1]; ring = np.c_[0 * t, .35 * np.cos(t), .35 * np.sin(t)]; v = np.vstack([ring, ring + (32, 0, 0)]); f = np.array([x for i in range(6) for x in ((i, (i + 1) % 6, i + 6), ((i + 1) % 6, (i + 1) % 6 + 6, i + 6))]); nn = np.vstack([ring, ring]) / .35
    write('fg_beam', [dict(name='beam', skin='', tris=f if sign(v, nn, f) == WIND else f[:, ::-1], uv=np.full((12, 2), .5), pos=v[None], nrm=nn[None])])

# ---------------------------------------------------------------- figures: the series' own lettering, flat shapes, no tile of light behind them (the forge's rule)
GLYPH = np.load(os.path.join(FORGE, 'forge2', 'kit', 'letters_jfo.npz'))
def figure(d, high, at=(0, 0, 0), slot=0.0):
    """0-9, upright, read along +x by an eye at -y"""
    v = GLYPH['%d_v' % (48 + d)].astype(float); w = float(GLYPH['%d_w' % (48 + d)]); p = np.c_[(v[:, 0] - w / 2) * high + slot, 0 * v[:, 0], (v[:, 1] - .5) * high] + at; t = GLYPH['%d_t' % (48 + d)].astype(int); n = np.tile([0, -1., 0], (len(v), 1))
    return p, n, t
def figs():
    S = [figure(d, 1.0) for d in range(10)]
    for d, (p, n, t) in enumerate(S): mesh.write(os.path.join(M, 'fg_n%d.md3' % d), [dict(name='n', skin='', tris=t if sign(p, n, t) == WIND else t[:, ::-1], uv=np.full((len(p), 2), .5), pos=(p / (1, 1, ST))[None], nrm=n[None])])

# ---------------------------------------------------------------- in the hand
ORDER = ['sentry_cannon', 'decoy', 'shield', 'mine_charge', 'stick', 'stick', 'alarm', 'head_gun', 'head_missile', 'head_flame', 'head_shock', 'stinger', 'alarm', 'empty', 'pad', 'sentry_gatling', 'sentry_light', 'mine_arms', 'mine_trip', 'mine_ball', 'burner', 'handset', 'scanner', 'empty', 'car', 'mine_charge']
#            A              B        C         D             E        F        G         H           I               J             K             L          M        N        O          P               Q              R            S            T           U           V          W          X        Y          Z
USES = dict(SentryGun='A', SentryHeavy='P', SentryLight='Q', Decoy='BEF', Shield='C', Mine='DZEF', MineArms='REF', MineTrip='SEF', MineBall='TEF', Teleporter='OEF', Emergency='GM', HeadGun='H', HeadMissile='I', HeadFlame='J', HeadShock='K', Swarmers='LN', Burner='U', Car='YV', Scanner='W')
FLOOR = dict(SentryGun='A', Decoy='B', Shield='C', Mine='D', Teleporter='E', Emergency='F', Swarmers='K', SentryHeavy='M', SentryLight='N', MineArms='O', MineTrip='P', MineBall='Q', Burner='R', Car='S', Scanner='T')
FLOORS = dict(Decoy='decoy', Shield='shield', Mine='mine_charge', Teleporter='pad', Emergency='alarm', Swarmers='stinger', MineArms='mine_arms', MineTrip='mine_trip', MineBall='mine_ball', Burner='burner', Car='car', Scanner='scanner')
HELD = '\tScale -1.0 1.0 1.0\n\tOffset 0.0 -30.0 -5.0\n\tNoInterpolation\n'
def skin_of(n, q, off=False): return 'li_off' if off and q in LIT.get(n, ()) else 'fg_' + n
def held(fold_):
    H = {b: Hand(b) for b in ('sl', 'dg')}; K = {b: [] for b in H}; out = {}; seen = {}; view = {}
    for i, n in enumerate(ORDER):
        o = TABLE[n]; L = chr(65 + i); key = n + ('_open' if L == 'M' else '_bare' if L == 'Z' else '')
        if o.get('none'):
            for b in H: K[b].append(H[b].pose((1.0,) * 5))
            continue
        if o.get('old'):
            old = mesh.read(os.path.join(HERE, 'forge', 'old', o['old'] + '.md3')); a = np.concatenate([s['pos'][0] for s in old]); c = (a.min(0) + a.max(0)) / 2; mv = np.array(o['at']) - c; P = {s['name'] + str(j): (s['pos'][0] + mv, s['tris'] if WIND > 0 else s['tris'][:, ::-1], None, None) for j, s in enumerate(old)}
            for s in old: s['pos'] = s['pos'] + mv
            write('held_fg_' + n, old); R, at, k = np.eye(3), np.zeros(3), 1.0; out[n] = None
        else:
            P = fold_[n] if o.get('legs') else parts_of(n); k, R = o['k'], o['R']
            if o.get('legs'):                                              # by its folded legs: their axis through the fist
                s = spec(n); ax, z, _, _ = legs_of(n); lo = P['base'][0][:, 2].min(); at = np.array([-.6, .9, -4.2]) - np.array([ax[0], ax[1], (z + lo) / 2 + .10 * (z - lo)]) * k
                R = LEAN; at = np.array([-.6, .9, -4.2]) - R @ (np.array([ax[0], ax[1], (z + lo) / 2 + .10 * (z - lo)]) * k)
            else: at = np.array(o['at'], float)
            for d in o.get('drop', ()): P.pop(d, None)
            if L == 'G': v, f, uv, nn = P['alarm_cage']; P['alarm_cage'] = (CAGE(v, v)[0], f, uv, (nn.reshape(-1, 3) @ rot((1, 0, 0), 118).T).reshape(nn.shape))
            if L == 'Z': P.pop('charge_pin')
            if key + L not in seen: S = [surf(q, p, put(R, at, k), poses(n, q)) for q, p in P.items()]; write('held_fg_' + key, S)
            out[key] = [q for q in P]
        for b in H:
            t, palm = close(H[b], P, R, at, k, o.get('most', (3,) * 5), o.get('least', (0,) * 5)); K[b].append(H[b].pose(t))
            if palm > .5: print('   LOOK: %s %s: the palm is %.2f cm in it' % (n, b, palm))
        view[L] = (P, R, at, k, [K[b][-1] for b in H])
    for b in H:
        tr = H[b].tris; pos = np.array(K[b]); nr = []
        w = np.unique(np.round(H[b].pos[0] * 50).astype(int), axis=0, return_inverse=True)[1].ravel()
        for p in pos:
            c = np.cross(p[tr[:, 1]] - p[tr[:, 0]], p[tr[:, 2]] - p[tr[:, 0]]) * WIND; N = np.zeros((w.max() + 1, 3)); [np.add.at(N, w[tr[:, j]], c) for j in range(3)]; N = N[w]; nr.append(N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9))
        mesh.write(os.path.join(M, 'fg_hand_%s.md3' % b), [dict(name='hand', skin='', tris=tr, uv=np.asarray(H[b].uv, float), pos=pos, nrm=np.array(nr))]); print('hand', b, len(tr), 'triangles', len(pos), 'poses')
    return H, view, out

def signs(view):
    """the figures and the dots that lie on what is held: [(sprite, frame, md3, skin)] and where"""
    W = {}
    def lay(L, x, z, high, slots, tag, back=False):
        P, R, at, k, _ = view[L]; T = np.concatenate([p[0][p[1]] for p in P.values()]); X, Z = T[:, :, 0], T[:, :, 2]; near = (X.min(1) < x + 1) & (X.max(1) > x - 1) & (Z.min(1) < z + high / 2) & (Z.max(1) > z - high / 2)
        y = (T[near][:, :, 1].max() + .06) if back else (T[near][:, :, 1].min() - .06)
        for s in range(slots):
            for d in range(10):
                p, n, t = figure(d, high, slot=(s - (slots - 1) / 2) * high * 1.02)
                if back: p = p * (-1, 1, 1); n = -n
                p = p + (x, y, z); q = (p * k) @ R.T + at; m = n @ R.T; mesh.write(os.path.join(M, 'fg_%s%d%d.md3' % (tag, s, d)), [dict(name='n', skin='', tris=t if sign(q, m, t) == WIND else t[:, ::-1], uv=np.full((len(p), 2), .5), pos=q[None], nrm=m[None])])
    lay('W', 0.6, -3.6, 1.5, 2, 'bat'); lay('E', 0, 7.0, 1.7, 2, 'out', True); lay('V', -3.4, -2.6, 1.7, 2, 'hp')
    P, R, at, k, _ = view['W']; y = P['tracker_glass'][0][:, 1].min() - .55
    for i in range(20):
        b, r = -56 + 28 * (i % 5), 1.1 + 1.15 * (i // 5); c = np.array([.25 + math.sin(math.radians(b)) * r * 1.15, y, 1.0 + math.cos(math.radians(b)) * r]); a = np.linspace(0, 2 * np.pi, 9)[:-1]; p = np.vstack([c, c + np.c_[.42 * np.cos(a), 0 * a, .42 * np.sin(a)]]); t = np.array([(0, j + 1, (j + 1) % 8 + 1) for j in range(8)])
        q = (p * k) @ R.T + at; m = np.tile([0, -1., 0], (9, 1)) @ R.T; mesh.write(os.path.join(M, 'fg_dot%d.md3' % i), [dict(name='dot', skin='', tris=t if sign(q, m, t) == WIND else t[:, ::-1], uv=np.full((9, 2), .5), pos=q[None], nrm=m[None])])

def twohand():
    """the car's remote when both hands have it shut: the engine aims from hand to hand then, so it lies along the aim (x) and not across it (y). The hand that holds it, too"""
    def turn(src, dst, keep=None):
        S = mesh.read(os.path.join(M, src + '.md3'))
        for s in S:
            if keep is not None: s['pos'], s['nrm'] = s['pos'][keep:keep + 1], s['nrm'][keep:keep + 1]
            for q in ('pos', 'nrm'): v = np.asarray(s[q]); s[q] = np.stack([v[..., 1], -v[..., 0], v[..., 2]], -1)
        mesh.write(os.path.join(M, dst + '.md3'), S)
    turn('held_fg_handset', 'held_fg_handset_two')
    for b in ('sl', 'dg'): turn('fg_hand_' + b, 'fg_hand_%s_two' % b, ord('V') - 65)
    for s in (0, 1):
        for d in range(10): turn('fg_hp%d%d' % (s, d), 'fg_ht%d%d' % (s, d))

# ---------------------------------------------------------------- MODELDEF
def modeldef(out, folded):
    T = ['// GENERATED by tools/forge_in.py. Do not edit. The forged gadgets (RS_Forge2 examples/gadgets), 2026-12-24.\n']; SPR = set(); old = open(os.path.join(G_, 'MODELDEF.txt')).read(); W = {}
    def m(cls, spr, fr, models, lines=''):
        T.append('Model %s\n{\n\tPath "models/rsqga"\n' % cls); SPR.add(spr + fr)
        for i, (md, sk, _) in enumerate(models): T.append('\tModel %d "%s.md3"\n' % (i, md) + ''.join('\tSurfaceSkin %d %d "%s.png"\n' % (i, j, q) for j, q in enumerate(sk)))
        T.append(lines if 'Scale' in lines else '\tScale 1.0 1.0 1.0\n' + lines); T.extend('\tFrameIndex %s %s %d %d\n' % (spr, fr, i, f) for i, (_, _, f) in enumerate(models)); T.append('}\n')
    HEAD = dict(head_gun=('sentry', 'li_green', 'sentry'), head_missile=('sentry_missile', 'li_green', 'sentry_missile'), head_flame=('sentry_flame', 'li_green'), head_shock=('sentry_shock', 'li_green'))
    def hand(cls, fr, worked=0):
        """worked: the pose the other hand has put it in; it has sprites of its own (QGJ?), for the letters of QGH? are all taken"""
        n = ORDER[ord(fr) - 65]; key = n + ('_open' if fr == 'M' else '_bare' if fr == 'Z' else ''); md = [] if n == 'empty' else [('held_fg_' + key, HEAD.get(n) or [skin_of(n, q, fr == 'E') for q in out[key]], worked)]; s = 'QGJ' if worked else 'QGH'
        if md: m(cls, 'QGJH' if worked else 'QGAH', fr, md, HELD)
        for spr, b, path, pic in ((s + 'S', 'sl', 'models/rsqav', 'rsqav.png'), (s + 'D', 'dg', 'models/rsqavdg', 'doomguy.png')):
            i = len(md); T.append('Model %s\n{\n\tPath "models/rsqga"\n' % cls); SPR.add(spr + fr)
            for j, (q, sk, _) in enumerate(md): T.append('\tModel %d "%s.md3"\n' % (j, q) + ''.join('\tSurfaceSkin %d %d "%s.png"\n' % (j, a, c) for a, c in enumerate(sk)))
            T.append('\tModel %d "fg_hand_%s.md3"\n\tPath "%s"\n\tSkin %d "%s"\n' % (i, b, path, i, pic) + HELD); T.extend('\tFrameIndex %s %s %d %d\n' % (spr, fr, j, f) for j, (_, _, f) in enumerate(md)); T.append('\tFrameIndex %s %s %d %d\n}\n' % (spr, fr, i, ord(fr) - 65))
    for c, fr in USES.items():
        for f in fr: hand('RSQGA_' + c, f)
    for c, f in (('MineArms', 'R'), ('MineTrip', 'S'), ('Burner', 'U')): hand('RSQGA_' + c, f, 1)
    for c, n in FLOORS.items(): m('RSQGA_' + c, 'QGAI', FLOOR[c], [('fg_' + n, [skin_of(n, q) for q in parts_of(n)], 0)], {'mine_ball': '\tScale 1.0 1.0 1.0\n\tZOffset 4.2\n', 'stinger': '\tScale 1.0 1.0 1.0\n\tZOffset 2.2\n'}.get(n, ''))        # (these two are made about their middle)
    for c, n in (('SentryGun', TUR[0]), ('SentryHeavy', TUR[1]), ('SentryLight', TUR[2])): m('RSQGA_' + c, 'QGAI', FLOOR[c], [('fg_floor_' + n, ['fg_' + n] * len(folded[n]), 0)])
    N = 'USEACTORPITCH', 'USEACTORROLL'; turn = '\tUSEACTORPITCH\n\tUSEACTORROLL\n'
    for i, n in enumerate(TUR):
        P = load(n); t = i + 1
        for f in range(17): m('RSQGA_SentryOut', 'QGB%d' % t, chr(65 + f), [('fg_base%d' % t, ['fg_' + n] * len(BASE[n]), f)])
        m('RSQGA_SentryHead', 'QGT%d' % t, 'A', [('fg_head%d' % t, ['fg_' + n] * sum(q in ('head', 'eye') for q in P), 0)], turn)
        for f in range(8): m('RSQGA_SentryBarrel', 'QGR%d' % t, chr(65 + f), [('fg_barrel%d' % t, ['fg_' + n], f % 4)] + ([('fg_flash%d' % t, ['flash'], 0)] if f > 3 else []), turn + '\tNoInterpolation\n\tDONTCULLBACKFACES\n')
    full = lambda n, off=False, f=0: ('fg_' + n, [skin_of(n, q, off) for q in parts_of(n)], f)
    for cls, spr, n in (('RSQGA_MineOut', 'QGAM', 'mine_charge'), ('RSQGA_MineOutArms', 'QGM2', 'mine_arms'), ('RSQGA_MineOutTrip', 'QGM3', 'mine_trip'), ('RSQGA_MineOutBall', 'QGM4', 'mine_ball')):
        for f in range(dict(mine_arms=3, mine_trip=2).get(n, 1)): m(cls, spr, 'ACE'[f], [full(n, True, f)], turn); m(cls, spr, 'BDF'[f], [full(n, False, f)], turn)      # a pose, unlit and lit
    m('RSQGA_Beam', 'QGMB', 'A', [('fg_beam', ['li_red'], 0)], turn + '\tNoInterpolation\n'); m('RSQGA_DecoyOut', 'QGAD', 'A', [full('decoy', True)]); m('RSQGA_DecoyOut', 'QGAD', 'B', [full('decoy')])
    red = ('fg_pad', ['li_red' if q in LIT['pad'] else 'fg_pad' for q in parts_of('pad')], 0); m('RSQGA_PadOut', 'QGAP', 'A', [full('pad')]); m('RSQGA_PadOut', 'QGAP', 'B', [red])
    for f, c in enumerate(('fg_shield', 'li_yellow', 'li_orange', 'li_red', 'li_off', 'fg_shield')): m('RSQGA_ShieldOut', 'QGAE', 'ABCDEF'[f], [('fg_shield', ['fg_shield' if q == 'orb' else c for q in parts_of('shield')], 0 if f == 5 else 1)])
    [m('RSQGA_BurnerOut', 'QGBN', 'ABCD'[2 * f + off], [full('burner', bool(off), f)]) for f in (0, 1) for off in (0, 1)]
    for f in range(8): m('RSQGA_CarOut', 'QGCR', chr(65 + f), [full('car')[:2] + (f,)], turn)
    m('RSQGA_Mite', 'QGAO', 'A', [full('stinger')], turn); m('RSQGA_Mite', 'QGAO', 'B', [('mite', ('mite',), 0)], '\tScale 0.9 0.9 0.9\n' + turn); m('RSQGA_SwarmOut', 'QGAB', 'A', [full('stinger')])
    for c, s in zip('GYOR', ('green', 'yellow', 'orange', 'red')):
        for d in range(10):
            L = chr(65 + d); m('RSQGA_Figure', 'QGN' + c, L, [('fg_n%d' % d, ['li_' + s], 0)], turn + '\tNoInterpolation\n\tDONTCULLBACKFACES\n')
            for j, (tag, cl) in enumerate((('bat', ('Scanner',)), ('hp', ('Car',)), ('out', ('Mine', 'MineArms', 'MineTrip', 'MineBall')))):
                for x in cl if (tag != 'out' or c == 'R') else ():
                    for slot in (0, 1): m('RSQGA_' + x, 'QG%s%d' % (c, slot), L, [('fg_%s%d%d' % (tag, slot, d), ['li_' + s], 0)], HELD + '\tDONTCULLBACKFACES\n')
    for i in range(20): m('RSQGA_Scanner', 'QGDT', chr(65 + i), [('fg_dot%d' % i, ['li_red'], 0)], HELD + '\tDONTCULLBACKFACES\n')
    sk = [skin_of('handset', q) for q in out['handset']]; m('RSQGA_Car', 'QGJH', 'V', [('held_fg_handset_two', sk, 0)], HELD)
    for spr, b, path, pic in (('QGJS', 'sl', 'models/rsqav', 'rsqav.png'), ('QGJD', 'dg', 'models/rsqavdg', 'doomguy.png')):
        SPR.add(spr + 'V'); T.append('Model RSQGA_Car\n{\n\tPath "models/rsqga"\n\tModel 0 "held_fg_handset_two.md3"\n' + ''.join('\tSurfaceSkin 0 %d "%s.png"\n' % (a, c) for a, c in enumerate(sk)) + '\tModel 1 "fg_hand_%s_two.md3"\n\tPath "%s"\n\tSkin 1 "%s"\n' % (b, path, pic) + HELD + '\tFrameIndex %s V 0 0\n\tFrameIndex %s V 1 0\n}\n' % (spr, spr))
    for tens, ones, s in (('QGG2', 'QGG3', 'green'), ('QGY2', 'QGY3', 'yellow'), ('QGO2', 'QGO3', 'orange'), ('QGR4', 'QGR5', 'red')):
        for d in range(10):
            for slot, spr in enumerate((tens, ones)): m('RSQGA_Car', spr, chr(65 + d), [('fg_ht%d%d' % (slot, d), ['li_' + s], 0)], HELD + '\tDONTCULLBACKFACES\n')
    # what is replaced goes out of the older files
    gone = re.compile(r'RSQGA_(SentryGun|Decoy|Shield|Mine|Teleporter|Emergency|Head\w+|Swarmers|SwarmOut|MineOut|DecoyOut|PadOut|ShieldOut|Mite)$'); have = set(re.findall(r'FrameIndex (\w{4}) (\w)', ''.join(T)))
    def cut(t):
        o = []
        for b in re.split(r'(?m)^(?=Model )', t):
            c = re.match(r'Model (\S+)', b); fr = re.findall(r'FrameIndex (\w{4}) (\w)', b)
            if c and gone.match(c[1]) and not (c[1].startswith('RSQGA_Head') and fr and fr[0][0] == 'QGAI'): continue
            if c and c[1] == 'RSQGA_SentryOut' or c and c[1] == 'RSQGA_SentryHead' and fr[0][0] == 'QGAG': continue
            o.append(b)
        return ''.join(o)
    open(os.path.join(G_, 'MODELDEF.txt'), 'w').write(cut(old).replace('wall_green.png', 'wall_blue.png')); open(os.path.join(G_, 'MODELDEF.forged'), 'w').write(''.join(T))
    from PIL import Image
    one = Image.new('RGBA', (1, 1), (0, 0, 0, 0))
    for s in SPR:
        p = os.path.join(G_, 'sprites', 'rsqga', s + '0.png')
        if not os.path.exists(p): one.save(p)
    open(os.path.join(G_, 'GLDEFS.forged'), 'w').write('// GENERATED by tools/forge_in.py: what is lit on the forged gadgets\n' + ''.join('brightmap texture "models/rsqga/fg_%s.png"\n{\n\tmap "models/rsqga/fg_%s_b.png"\n}\n' % (n, n) for n in LIT))
    print(len(T), 'lines of MODELDEF,', len(SPR), 'pictures named')

def script(D):
    L = ['// GENERATED by tools/forge_in.py. Do not edit. What the forge measured on the turrets (map units, about the pivot: x ahead, y left, z up).\n// JOINTS: where a section or a later part stands (forge2/mounts.py\'s names). barrel is never empty.\nclass RSQGA_F play\n{\n']
    for f, n in (('Rise', 'rise'),):
        L.append('\tstatic double Rise(int t, int f)\n\t{\n'); [L.append('\t\tstatic const double R%d[] = { %s };\n' % (i, ', '.join(map(str, d[n])))) for i, d in enumerate(D)]; L.append('\t\treturn t == 0 ? R0[f] : t == 1 ? R1[f] : R2[f];\n\t}\n')
    for q in ('barrel', 'top', 'side', 'under', 'magazine'): L.append('\tstatic Vector3 %s(int t) { if (t == 0) return (%s); if (t == 1) return (%s); return (%s); }\n' % ('J' + q, *(', '.join(map(str, d['joints'][q])) for d in D)))
    L.append('\tstatic Vector3 Show(int t) { if (t == 0) return (%s); if (t == 1) return (%s); return (%s); }\n' % tuple(', '.join(map(str, d['show'])) for d in D))
    for f, q in (('ShowHigh', 'high'), ('Muzzle', 'muzzle'), ('Pivot', 'piv')): L.append('\tstatic double %s(int t) { return t == 0 ? %s : t == 1 ? %s : %s; }\n' % (f, *(d[q] for d in D)))
    open(os.path.join(G_, 'zscript', 'rsqga', 'forged.zs'), 'w').write(''.join(L) + '}\n')

def ghosts(D, folded):
    k = dict(disc=.8, shield=.9, mine=.7, pad=.8, sentry=1.0)
    for g, n in (('disc', 'decoy'), ('shield', 'shield'), ('mine', 'mine_arms'), ('pad', 'pad')): S = mesh.read(os.path.join(M, 'fg_%s.md3' % n)); e = slice(-1, None) if g == 'shield' else slice(0, 1); [s.update(pos=s['pos'][e] / k[g], nrm=s['nrm'][e]) for s in S]; mesh.write(os.path.join(M, 'ghost_%s.md3' % g), [mesh.join(S, 'ghost')])
    a = mesh.read(os.path.join(M, 'fg_base1.md3')); [s.update(pos=s['pos'][-1:], nrm=s['nrm'][-1:]) for s in a]
    for q in ('fg_head1', 'fg_barrel1'): b = mesh.read(os.path.join(M, q + '.md3')); [s.update(pos=s['pos'][:1] + (0, 0, D[0]['piv']), nrm=s['nrm'][:1]) for s in b]; a += b
    mesh.write(os.path.join(M, 'ghost_sentry.md3'), [mesh.join(a, 'ghost')])

def icons():
    import cv2; from look import raster; from PIL import Image
    I = dict(SEN='sentry_cannon', SHV='sentry_gatling', SLT='sentry_light', DEC='decoy', SHI='shield', MIN='mine_charge', MAR='mine_arms', MTR='mine_trip', MBA='mine_ball', TEL='pad', EME='alarm', SWA='stinger', BUR='burner', CAR='car', SCA='scanner'); rows = []
    for c, n in I.items():
        t = cv2.imread(os.path.join(M, 'fg_%s.png' % n)); H = t.shape[0]; it = []
        for q, (v, f, uv, nn) in (load(n) if n != 'scanner' else parts_of(n)).items():
            u = (uv.mean(1) % 1 * (H - 1)).astype(int); col = cv2.blur(t, (5, 5))[u[:, 1], u[:, 0]][:, ::-1] / 255.
            if q in LIT.get(n, ()): col = np.clip(col * 1.5 + .1, 0, 1)
            it.append((v[f], np.clip(col * 1.35 + .04, 0, 1)))
        az = 65 if n in TUR else 150 if n == 'car' else 70; S = 512; im = raster(it, az if n != 'stinger' else 80, 24, S); wh = raster([(a, np.ones((len(a), 3))) for a, _ in it], az if n != 'stinger' else 80, 24, S); al = ((wh != 30).any(2) * 255).astype(np.uint8)
        Image.fromarray(np.dstack([im[:, :, ::-1], al])).resize((128, 128), Image.LANCZOS).save(os.path.join(G_, 'graphics', 'rsqga', 'QGAIC%s.png' % c))
    p = os.path.join(G_, 'TEXTURES.txt'); s = open(p).read()
    for c in I:
        if '"QGAIC%s"' % c not in s: s += 'Graphic "QGAIC%s", 128, 128 { XScale 4 YScale 4 Patch "QGAIC%s", 0, 0 }\n' % (c, c)
    open(p, 'w').write(s)

if __name__ == '__main__':
    if not QUICK: skins()
    D, folded = [], {}
    for i, n in enumerate(TUR): d, f = turret(i, n); D.append(d); folded[n] = f
    for n in TUR:
        P = folded[n]; lo, hi = box(P); k = 34 / (hi - lo).max(); write('fg_floor_' + n, [surf(q, p, put(SAME, -(lo + hi) / 2 * k * (1, 1, 0) + (0, 0, -lo[2] * k), k, ST)) for q, p in P.items()])
    world(); figs(); H, view, out = held({n: dict(folded[n]) for n in TUR}); signs(view); twohand(); modeldef(out, folded); script(D); ghosts(D, folded)
    c = [x for x in USES]; open(os.path.join(G_, 'RSQAVHND.txt'), 'w').write('// GENERATED by tools/forge_in.py: RSQ Avatar brings its forearm to these wrists while one of ours is in the hand (Avatar/docs/FOR_WEAPON_SETS.md)\n' + ''.join('RSQGA_%s %s %s\nRSQGA_%s %sglove %s\n' % (x, r, '-9.667 -3.493 1.187', x, r, '-16.253 -4.119 -1.551') for x in c for r in ('main', 'off')))
    if not QUICK: icons()
    print({d['name']: d['rise'] for d in D})
    import pickle; pickle.dump((view, {b: H[b].tris for b in H}), open('/tmp/view.pkl', 'wb'))

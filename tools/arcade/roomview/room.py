#!/usr/bin/env python3
"""TOOL ONLY. THE ROOM'S MAP, PROVED AND DRAWN, from the .wad as it is written (not from the generator): no game is started.
    room.py check                                          every sector closed, no line twice or crossing, no two sectors in one place, every place the scripts name in a
                                                           sector, and with the furniture's blocks in: can he walk everywhere?
    room.py top <out.png>                                  the whole of it from above, with the furniture's places
    room.py view <out.png> "(x,y,z,yaw,pitch,fov)" [hour]  from inside, models and all (rast.c beside this; hour 0 dawn to 4 night)"""
import math, os, random, re, struct, subprocess, sys, tempfile
import numpy as np
from collections import defaultdict
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(os.path.join(HERE, '..', '..', '..')); A = R + '/ArcadeSystems/'; Z = A + 'zscript/rsqas/'


def load(n=0):
    b = open(A + 'maps/RSQAR%02d.wad' % n, 'rb').read(); num, d = struct.unpack('<ii', b[4:12]); t = ''
    for i in range(num):
        p, l, nm = struct.unpack('<ii8s', b[d + 16 * i:d + 16 * i + 16])
        if nm.rstrip(b'\0') == b'TEXTMAP': t = b[p:p + l].decode()
    M = defaultdict(list)
    for k, body in re.findall(r'(\w+) \{([^}]*)\}', t):
        M[k].append({a: (v.strip('"') if v[0] == '"' else v == 'true' if v in ('true', 'false') else float(v)) for a, v in re.findall(r'(\w+) = ("[^"]*"|[^;]+);', body)})
    return M


M = load(); V = [(v['x'], v['y']) for v in M['vertex']]; S = M['sector']; SD = M['sidedef']; L = M['linedef']
sec = lambda l, k: int(SD[int(l[k])]['sector']) if k in l else -1
EDGE = defaultdict(list)                                # sector: its edges, the sector on their right
for l in L:
    p, q = V[int(l['v1'])], V[int(l['v2'])]; f, b = sec(l, 'sidefront'), sec(l, 'sideback'); EDGE[f].append((p, q))
    if b >= 0: EDGE[b].append((q, p))


def inside(s, x, y):
    n = 0
    for (ax, ay), (bx, by) in EDGE[s]:
        if (ay > y) != (by > y) and x < ax + (y - ay) * (bx - ax) / (by - ay): n += 1
    return n % 2 == 1


BOX = {s: (min(min(p[0], q[0]) for p, q in e), min(min(p[1], q[1]) for p, q in e), max(max(p[0], q[0]) for p, q in e), max(max(p[1], q[1]) for p, q in e)) for s, e in EDGE.items()}
def where(x, y): return [s for s, b in BOX.items() if b[0] <= x <= b[2] and b[1] <= y <= b[3] and inside(s, x, y)]


def table(f, name):
    t = open(Z + f).read(); t = re.sub(r'//.*', '', t); m = re.search(r'static const \w+ ' + name + r'\[\] *= *\{([^}]*)\}', t); return [float(v) if re.match(r'^\s*[-\d.]+\s*$', v) else v.strip().strip('"') for v in m[1].split(',')]
def lamp(name): m = re.search(r'double ' + name + r'\(int i\) \{ static const double T\[\] = \{([^}]*)\}', open(Z + 'window.zs').read()); return [float(v) for v in m[1].split(',')]


PX, PY, TURN, KIND, WIDE, HIGHT, WHAT = (table('lounge.zs', n) for n in ('PX', 'PY', 'TURN', 'KIND', 'WIDE', 'HIGH', 'WHAT'))
STX, STY = table('lounge.zs', 'STX'), table('lounge.zs', 'STY')
PLACES = [('lounge.zs %s' % w, x, y) for w, x, y in zip(WHAT, PX, PY)] + [('lounge.zs stands %d' % i, x, y) for i, (x, y) in enumerate(zip(STX, STY))] + [('window.zs lamp %d' % i, x, y) for i, (x, y) in enumerate(zip(lamp('LampX'), lamp('LampY')))]
PLACES += [('bar.zs stool', 525 + 36 * i, 140) for i in range(6)] + [('bar.zs booth', 830 + 80 * i, 72) for i in range(3)] + [('bar.zs the bar', 620, 170), ('register', 510, 172), ('pool.zs table', 880, 152), ('pool.zs rack', 880, 246), ('poker', 472, 160), ('the gun kiosk', 60, 246), ('memory card', 64, -92)]
PLACES += [('alley', 1200 + 40 * i, y) for i in range(4) for y in (433, 554)] + [('lane', x, y) for x in (884, 936, 1020, 1072) for y in (486, 1030, 1062)] + [('ball return', 978, y) for y in (420, 478)] + [('fan', 1386, 425), ('fan', 1106, 350)]


def blocks():
    B = []
    for x, y, t, k, w in zip(PX, PY, TURN, KIND, WIDE):
        a, b = math.cos(math.radians(t)), math.sin(math.radians(t)); B += [(x + a * o, y + b * o, w) for o in {1: (-24, 0, 24), 7: (-13.5, 0, 13.5), 5: (-9, 9)}.get(k, (0,))]
    B += [(488 + i * 22.8, 170, 12) for i in range(11)] + [(753, 169 + min(i * 26, 65), 13) for i in range(4)] + [(830 + 80 * b + o, 72, 8.5) for b in range(3) for o in (-13.5, 0, 13.5)] + [(880 + o, 152, 22) for o in (-20, 0, 20)]
    B += [(1200 + 40 * i, y, 20) for i in range(4) for y in range(452, 560, 20)] + [(978, y, 9) for y in (429, 447, 465)] + [(472, 166, 12)]                # the other lanes' things, about
    return B


def check():
    bad = []; say = lambda *a: bad.append(' '.join(map(str, a)))
    for s, e in EDGE.items():
        d = defaultdict(int)
        for p, q in e: d[p] += 1; d[q] -= 1
        if any(d.values()): say('sector', s, 'is open at', [p for p, n in d.items() if n][:3])
        area = sum((p[1] + q[1]) * (q[0] - p[0]) for p, q in e) / 2
        if area < .5: say('sector', s, 'has no floor', area)
    if len(EDGE) != len(S): say('sectors with no line')
    seen = set()
    for l in L:
        k = tuple(sorted((V[int(l['v1'])], V[int(l['v2'])])))
        if k in seen or k[0] == k[1]: say('line twice, or a point', k)
        seen.add(k)
        if ('sideback' in l) != bool(l.get('twosided')): say('sides', k)
        if 'sideback' not in l and not l.get('blocking'): say('a wall that lets through', k)
    P = np.array([(*V[int(l['v1'])], *V[int(l['v2'])]) for l in L])
    for i in range(len(P)):                             # crossings, and corners on a line's middle
        a, b, c, d = P[i]; Q = P[i + 1:]; m = (np.minimum(Q[:, 0], Q[:, 2]) <= max(a, c)) & (np.maximum(Q[:, 0], Q[:, 2]) >= min(a, c)) & (np.minimum(Q[:, 1], Q[:, 3]) <= max(b, d)) & (np.maximum(Q[:, 1], Q[:, 3]) >= min(b, d)); Q = Q[m]
        if not len(Q): continue
        cr = lambda ax, ay, bx, by, x, y: ((bx - ax) * (y - ay) - (by - ay) * (x - ax)) / np.hypot(bx - ax, by - ay)
        s0, s1 = cr(a, b, c, d, Q[:, 0], Q[:, 1]), cr(a, b, c, d, Q[:, 2], Q[:, 3]); t0, t1 = cr(Q[:, 0], Q[:, 1], Q[:, 2], Q[:, 3], a, b), cr(Q[:, 0], Q[:, 1], Q[:, 2], Q[:, 3], c, d)
        for q in Q[(np.minimum(s0, s1) < -.002) & (np.maximum(s0, s1) > .002) & (np.minimum(t0, t1) < -.002) & (np.maximum(t0, t1) > .002)]: say('lines cross', P[i], q)
    r = random.Random(1)
    for n in range(6000):
        x, y = r.uniform(-610, 1640), r.uniform(-500, 1095); w = where(x, y)
        if len(w) > 1: say('two sectors at', x, y, w)
    for n, x, y in PLACES:
        w = where(x + .013, y + .017)
        if len(w) != 1: say(n, (x, y), 'stands in', len(w), 'sectors')
        elif S[w[0]]['heightceiling'] - S[w[0]]['heightfloor'] < 40: say(n, (x, y), 'is in a wall')
    for t in M['thing']:
        if len(where(t['x'] + .01, t['y'] + .01)) != 1: say('thing', t['type'], t['x'], t['y'], 'is outside')
    # what stands in a wall: a block against the walls themselves
    walls = [l for l in L if 'sideback' not in l or l.get('blockeverything') or l.get('blockplayers') or min(S[sec(l, 'sidefront')]['heightceiling'], S[sec(l, 'sideback')]['heightceiling']) - max(S[sec(l, 'sidefront')]['heightfloor'], S[sec(l, 'sideback')]['heightfloor']) < 56 or abs(S[sec(l, 'sidefront')]['heightfloor'] - S[sec(l, 'sideback')]['heightfloor']) > 24]
    W = np.array([(*V[int(l['v1'])], *V[int(l['v2'])]) for l in walls])
    def dist(x, y): d = W[:, 2:] - W[:, :2]; t = np.clip(((x - W[:, 0]) * d[:, 0] + (y - W[:, 1]) * d[:, 1]) / (d ** 2).sum(1), 0, 1); return np.hypot(W[:, 0] + d[:, 0] * t - x, W[:, 1] + d[:, 1] * t - y).min()
    # can he walk everywhere? a player is 16 wide each way; on a grid of 4
    G = 4; ok = set(); B = blocks(); xs, ys = range(-600, 1560, G), range(-488, 1064, G)
    free = lambda x, y: all(abs(x - a) >= 16 + w or abs(y - b) >= 16 + w for a, b, w in B) and dist(x, y) >= 16 and len(where(x + .01, y + .01)) == 1
    todo = [(0, -128)]; ok.add((0, -128))
    while todo:
        x, y = todo.pop()
        for q in ((x + G, y), (x - G, y), (x, y + G), (x, y - G)):
            if q not in ok and -600 <= q[0] <= 1560 and -488 <= q[1] <= 640 and free(*q): ok.add(q); todo.append(q)
    near = lambda x, y, d: any(math.hypot(a - x, b - y) <= d for a, b in ok)
    for n, x, y, d in (('the bar', 620, 116, 6), ('the table game', 1196, 124, 14), ('the round floor', 1410, 250, 16), ('an alley 1', 1200, 408, 10), ('an alley 4', 1320, 408, 10), ('the window', 1540, 160, 30), ('the jukebox', 1508, 96, 24), ('booth 4', 1330, 100, 16), ('the door', 1022, 256, 6), ('the back couches', 768, 400, 24),
                       ('the right bathroom\'s sink', -227, -330, 8), ('the left one\'s', -517, -330, 8), ('a stall', -281, -440, 8), ('the last stall', -175, -440, 8), ('a stall on the left', -463, -440, 8), ('the attendant', -372, -358, 8), ('lane 1', 884, 460, 8), ('lane 4', 1072, 460, 8), ('the fan', 1080, 350, 12), ('the west couch of the back lounge', 700, 372, 20)):
        if not near(x, y, d): say('he cannot get to', n)
    print(len(L), 'lines', len(S), 'sectors', len(PLACES), 'places; he can stand on', len(ok), 'of the grid\'s points;', 'NOTHING WRONG' if not bad else '%d WRONG' % len(bad)); [print(' ', b) for b in bad[:40]]; return ok, not bad


def slabs(s):
    """a sector's floor as trapezoids: holes and all"""
    e = [(p, q) if p[1] < q[1] else (q, p) for p, q in EDGE[s] if p[1] != q[1]]; ys = sorted({y for p, q in e for y in (p[1], q[1])}); at = lambda p, q, y: p[0] + (q[0] - p[0]) * (y - p[1]) / (q[1] - p[1])
    for y0, y1 in zip(ys, ys[1:]):
        if y1 - y0 < 1e-6: continue
        m = (y0 + y1) / 2; c = sorted((at(p, q, m), at(p, q, y0), at(p, q, y1)) for p, q in e if p[1] < m < q[1])
        for a, b in zip(c[::2], c[1::2]): yield (a[1], y0), (b[1], y0), (b[2], y1), (a[2], y1)


TX = {}
for f in ('TEXTURES.halls', 'TEXTURES.rainbow', 'TEXTURES.txt', 'TEXTURES.road', 'TEXTURES.bath'):
    for q in re.finditer(r'Texture "(\w+)", (\d+), (\d+) \{ XScale ([\d.]+) YScale ([\d.]+).*?Patch "([^"]+)"', open(A + f).read()): TX[q[1]] = (A + q[6], int(q[2]) / float(q[4]), int(q[3]) / float(q[5]))
FILES = {os.path.splitext(f)[0]: d + '/' + f for d, _, fs in os.walk(A) if '/textures' in d or '/flats' in d for f in fs if f.endswith('.png')}
def tex(n, _said=set()):
    if n not in TX:
        if n not in FILES: (n in _said) or print('NO PICTURE', n); _said.add(n); return TX['RQXHWT']
        TX[n] = (FILES[n], *Image.open(FILES[n]).size)
    return TX[n]


def top(out):
    x0, y0, x1, y1 = -480, -620, 2560, 1120; k = .72; W, H = int((x1 - x0) * k), int((y1 - y0) * k); im = Image.new('RGB', (W * 2, H * 2), (8, 8, 11)); d = ImageDraw.Draw(im); at = lambda p: ((p[0] - x0) * k * 2, (y1 - p[1]) * k * 2); av = {}
    for s in sorted(EDGE, key=lambda s: S[s]['heightfloor']):
        t = S[s]['texturefloor']
        if t not in av: av[t] = np.asarray(Image.open(tex(t)[0]).convert('RGB').resize((1, 1), Image.BOX))[0, 0]
        c = av[t] * (.35 + .65 * S[s]['lightlevel'] / 255) * (1.9 if t == 'RQXCPT' else 1.4) + (10, 10, 14)
        for q in slabs(s): d.polygon([at(p) for p in q], fill=tuple(int(min(255, v)) for v in c))
    for l in L: a, b = V[int(l['v1'])], V[int(l['v2'])]; one = 'sideback' not in l; d.line([at(a), at(b)], fill=(190, 178, 255) if one else (70, 220, 255) if l.get('blockeverything') else (64, 60, 88), width=4 if one or l.get('blockeverything') else 1)
    for x, y, w in blocks(): d.rectangle([at((x - w, y + w)), at((x + w, y - w))], outline=(255, 170, 60), width=2)
    for n, x, y in PLACES: a = at((x, y)); d.ellipse((a[0] - 5, a[1] - 5, a[0] + 5, a[1] + 5), fill=(80, 255, 140) if n.startswith(('window', 'lounge')) else (255, 90, 150))
    im.resize((W, H), Image.LANCZOS).save(out); print(out, W, H)


def fires(g, tris, tid, T=3.):
    """shaders/rsqas/flame.fp worked out here, one picture to each sheet of fire"""
    d = open(A + 'models/rsqas/road/fire_%d.md3' % g, 'rb').read(); so = struct.unpack_from('<i', d, 100)[0]; nv, _, _, _, _, ox = struct.unpack_from('<6i', d, so + 80); v = np.frombuffer(d, '<i2', nv * 4, so + ox).reshape(-1, 4)[:, :3] / 64. * 8 + (1578, 250, 0)
    def hs(p): p = p * np.array((.1031, .1130)); p = p - np.floor(p); p = p + (p * (p[..., ::-1] + 33.33)).sum(-1, keepdims=True); q = (p[..., 0] + p[..., 1]) * p[..., 0] * 7.13; return q - np.floor(q)
    def ns(p): i = np.floor(p); f = p - i; f = f * f * (3 - 2 * f); o = lambda a, b: hs(i + np.array((a, b), float)); return (o(0, 0) * (1 - f[..., 0]) + o(1, 0) * f[..., 0]) * (1 - f[..., 1]) + (o(0, 1) * (1 - f[..., 0]) + o(1, 1) * f[..., 0]) * f[..., 1]
    ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
    for q in range(0, nv, 4):
        p = v[q:q + 4]; N = 256; V, U = np.mgrid[:N, :N] / (N - 1.); up = 1 - V; Y = p[0][1] + (p[1][1] - p[0][1]) * U; Zz = p[0][2] + (p[2][2] - p[0][2]) * up; w = np.stack((Y, Zz), -1) * .016; t = T * .9; k = lambda s, a, b: ns(w * s + np.array((a, b)))
        n = k(1, 0, -t) * .55 + k(2.1, 3, -t * 1.9) * .30 + k(4.3, 9, -t * 3.1) * .15; h = (1 - np.abs(U * 2 - 1) ** 2.2) * (.35 + .95 * n) - up * 1.05 - .10; f = ss(0, .46, h) * ss(.02, .34, up); mix = lambda a, b, x: np.array(a) * (1 - x[..., None]) + np.array(b) * x[..., None]
        c = mix((.42, .05, .01), (1., .36, .05), ss(.05, .55, f)); c = c * (1 - ss(.55, 1, f))[..., None] + np.array((1., .80, .38)) * ss(.55, 1, f)[..., None]; glow = np.exp(-6 * np.hypot(U - .5, (V - .8) * .95)) * .34 * (1 - ss(.36, .5, np.hypot(U - .5, V - .5)))
        o = c * f[..., None] * .92 + np.array((1., .30, .06)) * np.maximum(glow, 0)[..., None]; i = tid('fire%d_%d' % (g, q), Image.fromarray(np.clip(o * 255, 0, 255).astype(np.uint8)))
        for a in ((0, 1, 2), (0, 2, 3)): tris.append((sum([list(p[j]) for j in a], []), sum([list(((.002, .998), (.998, .998), (.998, .002), (.002, .002))[j]) for j in a], []), i, 2 | 64, 1.))


def view(out, cam, hour=3):
    texs, ids, tris = [], {}, []
    def tid(path, im=None):
        if path not in ids: ids[path] = len(texs); q = (im if im is not None else Image.open(path)).convert('RGBA'); texs.append(q)
        return ids[path]
    w = open(Z + 'window.zs').read(); row = lambda n: [int(v, 0) if 'x' in v else float(v) for v in re.search(r'\w+ ' + n + r'\(int h\) \{ static const \w+ T\[\] = \{([^}]*)\}', w)[1].split(',')]; haze, thick, bright = row('Haze')[hour], row('Thick')[hour], row('Bright')[hour]; hz = np.array([(haze >> k & 255) / 255 for k in (16, 8, 0)]); dim = .82 if cam[2] < 400 else 1
    def quad(p, uv, t, light, fl=0):
        for i in ((0, 1, 2), (0, 2, 3)): tris.append((sum([list(p[k]) for k in i], []), sum([list(uv[k]) for k in i], []), t, fl, light))
    LAMPS = [(t['x'], t['y'], t['height'], np.array([t['arg0'], t['arg1'], t['arg2']]) / 255, t['arg3']) for t in M['thing'] if t['type'] == 9800]
    def lit(s, x, y, z):                                 # (the engine lights by the dot; here by the piece, white)
        b = 1. if S[s].get('id') == 23 else bright / 255. if S[s].get('id') == 20 else S[s]['lightlevel'] / 255. * (.55 if S[s]['lightlevel'] < 250 else .9); return b if S[s].get('id') in (20, 23) else min(1.5, b + sum(max(0, 1 - math.dist((x, y, z * 1.2), (a, c, e * 1.2)) / r) * .75 for a, c, e, _, r in LAMPS))
    near = lambda x, y: math.hypot(x - cam[0], y - cam[1]) < 3600
    for s in EDGE:
        o = S[s]
        for q in slabs(s):
            step = 48 if o.get('id') not in (20, 21, 23) else 400
            (ax, y0), (bx, _), (cx, y1), (dx, _) = q; ny = max(1, math.ceil((y1 - y0) / step)); nx = max(1, math.ceil(max(bx - ax, cx - dx) / step))
            P = lambda i, j: ((lambda v: (ax + (dx - ax) * v + ((bx - ax) + ((cx - dx) - (bx - ax)) * v) * i / nx, y0 + (y1 - y0) * v))(j / ny))
            for i in range(nx):
                for j in range(ny):
                    c = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)]; mx, my = sum(p[0] for p in c) / 4, sum(p[1] for p in c) / 4
                    if not near(mx, my): continue
                    for z, t in ((o['heightfloor'], o['texturefloor']), (o['heightceiling'], o['textureceiling'])):
                        path, tw, th = tex(t); quad([(*p, z) for p in c], [((p[0] + o.get('xpanningfloor', 0)) / tw, -p[1] / th) for p in c], tid(path), lit(s, mx, my, z))
    for l in L:
        p, q = V[int(l['v1'])], V[int(l['v2'])]; f, b = sec(l, 'sidefront'), sec(l, 'sideback')
        def wall(s, sd, p, q, z0, z1, t, ref):
            if z1 <= z0 or not near(*p) or t == '': return
            path, tw, th = tex(t); ln = math.dist(p, q); n = max(1, math.ceil(ln / 40)) if S[s].get('id') not in (20, 21, 23) else max(1, math.ceil(ln / 400)); u0 = sd.get('offsetx_mid', 0)
            for i in range(n):
                g = [(p[0] + (q[0] - p[0]) * v, p[1] + (q[1] - p[1]) * v) for v in (i / n, (i + 1) / n)]; u = [(u0 + ln * v) / tw for v in (i / n, (i + 1) / n)]
                quad([(*g[0], z0), (*g[1], z0), (*g[1], z1), (*g[0], z1)], [(u[0], (ref - z0) / th), (u[1], (ref - z0) / th), (u[1], (ref - z1) / th), (u[0], (ref - z1) / th)], tid(path), lit(s, *[(g[0][k] + g[1][k]) / 2 for k in (0, 1)], (z0 + z1) / 2))
        for s, o, k, a, c in ((f, b, 'sidefront', p, q), (b, f, 'sideback', q, p)):
            if s < 0: continue
            sd = SD[int(l[k])]; me = S[s]
            if o < 0: wall(s, sd, a, c, me['heightfloor'], me['heightceiling'], sd.get('texturemiddle', ''), me['heightceiling']); continue
            ot = S[o]; wall(s, sd, a, c, me['heightfloor'], min(ot['heightfloor'], me['heightceiling']), sd['texturebottom'], ot['heightfloor']); z = ot['heightceiling']; wall(s, sd, a, c, max(z, me['heightfloor']), me['heightceiling'], sd['texturetop'], me['heightceiling'] if l.get('dontpegtop') else z + tex(sd['texturetop'])[2])
    def md3(f, skin, x, y, z, ang, light=1, fl=0, k=1., glow=None):
        d = open(A + 'models/rsqas/' + f, 'rb').read(); so = struct.unpack_from('<i', d, 100)[0]; ns = struct.unpack_from('<i', d, 84)[0]; q = tid(A + 'models/rsqas/' + skin)
        for _ in range(ns):
            _, nf, _, nv, nt, ot, _, os_, ox, e = struct.unpack_from('<10i', d, so + 68); T = np.frombuffer(d, '<i4', nt * 3, so + ot).reshape(-1, 3); uv = np.frombuffer(d, '<f4', nv * 2, so + os_).reshape(-1, 2); v = np.frombuffer(d, '<i2', nv * 4, so + ox).reshape(-1, 4)[:, :3] / 64. * k; a = math.radians(ang); X = x + v[:, 0] * math.cos(a) - v[:, 1] * math.sin(a); Y = y + v[:, 0] * math.sin(a) + v[:, 1] * math.cos(a)
            for t in T: tris.append((sum([[X[i], Y[i], z + v[i, 2]] for i in t], []), sum([list(uv[i]) for i in t], []), q, fl, light))
            so += e
    SK = dict(re.findall(r'Model (RSQAS_\w+)\n\{\n(?:\tScale 1 1 1.2\n)?\tPath "models/rsqas"\n\tModel 0 "([\w.]+)"', open(A + 'MODELDEF.lounge').read() + open(A + 'MODELDEF.bar').read())); 
    for n, x, y, t in zip(WHAT, PX, PY, TURN): f = SK[n][:-4]; md3(f + '.md3', next(f + e for e in ('.jpg', '.png') if os.path.exists(A + 'models/rsqas/' + f + e)), x, y, 0, t, .95)
    for f, x, y, z, t in [('bar', 620, 170, 0, 90), ('register', 510, 172, 31, 90), ('pool', 880, 152, 0, 0)] + [('stool', 525 + 36 * i, 140, 0, 90) for i in range(6)] + [('booth', 830 + 80 * i, 72, 0, 180) for i in range(3)]: md3(f + '.md3', next(f + e for e in ('.jpg', '.png') if os.path.exists(A + 'models/rsqas/' + f + e)), x, y, z, t, .95)
    import machines
    for q in machines.P:
        c, x, y, z, t = q[:5]; f, sk, sc = machines.BL[c]; sk = q[6] if len(q) > 6 else sk; tid(A + 'models/rsqas/' + sk, machines.skin(sk) if A + 'models/rsqas/' + sk not in ids else None); md3(f, sk, x, y, z, t, 1.0, 2 if 'Halo' in c else 0, sc * (q[5] if len(q) > 5 else 1))
    if os.environ.get('WAD') and not os.environ.get('EMPTY'):
        for nm, im, x, y, z, pw, h, ox, oy in machines.people(os.environ['WAD'], cam):
            pw, h, ox, oy = (.84 * v for v in (pw, h, ox, oy)); l = math.hypot(cam[0] - x, cam[1] - y); rx, ry = -(cam[1] - y) / l, (cam[0] - x) / l; z0 = z + (oy - h if nm[:4] != 'HEAD' else -h / 2); z0 = max(z0, z)
            a, b = (x - rx * ox, y - ry * ox), (x + rx * (pw - ox), y + ry * (pw - ox)); wh = where(x + .01, y + .01); li = lit(wh[0], x, y, z) if wh else .6
            quad([(*a, z0), (*b, z0), (*b, z0 + h), (*a, z0 + h)], [(0, 1), (1, 1), (1, 0), (0, 0)], tid('wad:' + nm, im), min(1, .35 + li), 4)
    for n_, (x, y, z) in enumerate(zip(lamp("LampX"), lamp("LampY"), lamp("LampZ"))): md3("road/pendant.md3", "road/pendant_off.png" if hour == 10 and 7 <= n_ < 11 else "road/pendant.png", x, y, z, 0)
    # twelve looks (window.zs): five hours, five in rain, the blackout, the fire (its map: ROW=0..4). RSQ Environment's own falling rain, ash and lightning are not in the picture
    H5 = ('dawn', 'morning', 'afternoon', 'dusk', 'night'); on = hour % 5 in (0, 3, 4) and hour < 10 or hour == 11; H12 = H5 + tuple('rain_' + k for k in H5) + ('dark', 'fire'); L12 = H5 * 2 + ('night', 'dusk')
    HIS = {5: 'RSKEO', 6: 'RSKEO', 7: 'RSKEO', 8: 'RSKES', 9: 'RSKES', 10: 'RSKEV', 11: 'RSKMS'}.get(hour)
    if hour == 11:
        md3('road/city.md3', 'road/city.png', 1578, 250, 0, 0, 1, 64, 8.)
        for g in range(int(os.environ.get('ROW', 4)) + 1): fires(g, tris, tid)
    md3('road/light_%s.md3' % L12[hour], 'road/pane_%s.png' % H12[hour], 1448, 250, 0, 0, row('Strong')[hour], 2)
    if HIS: md3('road/skyenv2.md3' if hour == 10 else 'road/skyenv.md3', '../../../Environment/textures/rsenv/sky/' + HIS + '01.png', 1578, 250, 0, 0, 1, 64, 8.)
    else: md3('road/sky.md3', 'road/sky_%s.png' % H5[hour], 1578, 250, 0, 0, 1, 64, 8.)
    for i in range(13):
        y = 250 + (i - 6) * 500 - 90; md3('road/mast.md3', 'road/mast.png' if on else 'road/mast_off.png', 2052, y, -58, 0, 1)
        if on: md3('road/pool.md3', 'road/pool.png', 2052, y, -73.5, 0, .8, 2)
    r = random.Random(11); names = re.findall(r'Model 0 "(\S+)"\n\tSkin 0 "(\S+)"', open(A + 'MODELDEF.road').read()); busy = int(row('Busy')[hour]); taken = defaultdict(list)
    for i in range(busy):
        for _ in range(40):
            ln = r.randrange(6); y = r.uniform(-1700, 2200) if i > 5 else r.uniform(-350, 850)
            if all(abs(y - q) > 260 for q in taken[ln]): break
        taken[ln].append(y); x = 1644 + (88 + 120 * ln if ln < 3 else 488 + 120 * (ln - 3)); m, sk = names[r.randrange(len(names))]; a = 270 if ln < 3 else 90; md3('road/' + m, 'road/' + sk, x, y, -74, a, bright / 255.)
        if on or hour == 10: md3('road/beam.md3', 'road/beam.png', x, y + (80 if a == 90 else -80), -73.2, a, .6, 2)
    d = tempfile.mkdtemp(); W, H = 1600, 900; Q = 2
    with open(d + '/scene.bin', 'wb') as f:
        f.write(struct.pack('<ii7f', W * Q, H * Q, cam[0], cam[1], cam[2] * 1.2, math.radians(cam[3]), math.radians(cam[4]), math.radians(cam[5]), 0)); f.write(struct.pack('<i', len(texs)))
        for t in texs: f.write(struct.pack('<ii', *t.size)); f.write(t.tobytes())
        f.write(struct.pack('<i', len(tris)))
        for p, uv, t, fl, l in tris: f.write(struct.pack('<15f2if', *[q * 1.2 if i % 3 == 2 else q for i, q in enumerate(p)], *uv, t, fl, l))
    c = open(HERE + '/rast.c').read()                    # the haze: all that is east of the glass but the sky (64)
    c = c.replace('float l=a->light;', 'float l=a->light;float hx=cam[0]+fw*cy+vx*sy,hk=(hx>1580&&!(a->fl&64))?1-expf(-%f*sqrtf(vx*vx+vy*vy+g*g)/64000.f):0;static float HZ[3]={%f,%f,%f};' % (thick, *hz)).replace('O[i]=col[i]*l;', 'O[i]=col[i]*l*(1-hk)+HZ[i]*hk;').replace('float k=l*d[3]/255.f;for(int i=0;i<3;i++)O[i]+=', 'float k=l*d[3]/255.f*(1-hk);for(int i=0;i<3;i++)O[i]+=')
    open(d + '/r.c', 'w').write(c); subprocess.run(['gcc', '-O3', '-w', '-o', d + '/r', d + '/r.c', '-lm'], check=True); subprocess.run([d + '/r', d + '/scene.bin', d + '/o'], check=True)
    Image.frombytes('RGB', (W * Q, H * Q), open(d + '/o', 'rb').read()).resize((W, H), Image.BOX).save(out); __import__('shutil').rmtree(d); print(out, len(tris), 'triangles')


if __name__ == '__main__':
    if sys.argv[1] == 'check': sys.exit(0 if check()[1] else 1)
    if sys.argv[1] == 'top': top(sys.argv[2])
    if sys.argv[1] == 'view': view(sys.argv[2], eval(sys.argv[3]), int(sys.argv[4]) if len(sys.argv) > 4 else 3)

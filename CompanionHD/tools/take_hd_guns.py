#!/usr/bin/env python3
"""take_hd_guns.py <HideousDestructor.pk3> <doom2.wad> <the engine's pista0.png> <RS_HideousModels.pk3> [preview.png]

HIDEOUS DESTRUCTOR'S OWN GUNS FOR HIS HANDS. Writes ../models/rsqch/, ../MODELDEF.txt, ../pieces.txt and the gun lines of ../RSQCOGUN.txt between the marks.
The Hunter is the owner's forged one (RS_HideousModels), its body and its pump. The others are built out of the picture HD draws for each of them on the floor: its shape, its
colours, its shading, made round to the depth its outline has (the way of the skill sprite-to-cube-model). Nothing is drawn by hand. The Thunder Buster and the BFG are not here:
HD draws them with Doom's own plasma rifle and BFG, and his models of those (Companion/models/rsqco/std) are those two guns.
The pictures belong to Hideous Destructor and to Doom: what comes out goes into the pack and never into the repo (.gitignore)."""
import math, os, struct, sys, zipfile
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hdpics import Pics

TOP = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
STD = os.path.join(TOP, '..', 'Companion', 'models', 'rsqco', 'std')
UP = 4                      # cubes to a pixel (Scale2x, twice)

# gun, picture, cm long, trigger (x, y), bore row, middle of the grip, where the other hand is ("" by the main one), rows a depth run stops at, round, whose flash, patches that are a part
G = [
 dict(gun='HDPistol',         tag='Pistol',  pic='PISTA0', cm=21,  trig=(12.5, 8),  bore=3.5, grip=(6, 11),    off=None,       cut=[7.6],  rnd=.55, flash='pistol',  butt=0,  rows=[('Slide', 0, 5, 'slide 3.2')]),
 dict(gun='HDRevolver',       tag='Revolver',pic='REVLA0', cm=29,  trig=(11.5, 11), bore=3.5, grip=(3.5, 12.5),off=None,       cut=[8.6],  rnd=.6,  flash='pistol',  butt=0),
 dict(gun='HDSMG',            tag='Smg',     pic='SMGNA0', cm=62,  trig=(21.5, 8),  bore=3.5, grip=(18, 9),    off=(33, 8),    cut=[6.8],  rnd=.5,  flash='chaingun',butt=1,  mag='SMGNM0'),
 dict(gun='ZM66AssaultRifle', tag='Zm66',    pic='RIFLA0', cm=80,  trig=(17, 12),   bore=7,   grip=(13.5, 13.5),off=(25, 10.5),cut=[10.6], rnd=.5,  flash='chaingun',butt=1,  mag='ZMMAGAT'),
 dict(gun='Slayer',           tag='Slayer',  pic='SLAYA0', cm=100, trig=(21, 6),    bore=2,   grip=(17, 5.5),  off=(28, 6.5),  cut=[],     rnd=.6,  flash='super',   butt=1),
 dict(gun='LiberatorRifle',   tag='Liberator',pic='BRFLA0',cm=85,  trig=(18, 12.5), bore=8.5, grip=(14.5, 14.5),off=(27, 11.5),cut=[11.6], rnd=.5,  flash='chaingun',butt=1,  mag='LIBMAGAT'),
 dict(gun='BossRifle',        tag='Boss',    pic='BORFA0', cm=125, trig=(22.5, 11), bore=6,   grip=(17, 10),   off=(38, 10),   cut=[4.6],  rnd=.6,  flash='chaingun',butt=1),
 dict(gun='Vulcanette',       tag='Vulcanette',pic='VULCA0',cm=100,trig=(12, 15),   bore=9.5, grip=(8, 17.5),  off=(18.5, 18), cut=[14.6], rnd=.75, flash='chaingun',butt=0),
 dict(gun='HDRL',             tag='Launcher',pic='LAUNA0', cm=105, trig=(17.5, 13), bore=6.5, grip=(13.5, 14), off=(33, 14.5), cut=[11.6], rnd=.8,  flash='rocket',  butt=1),
]
THICK = 9.0                 # no gun is thicker than this, cm

def scale2x(a):
    p = np.pad(a, 1, mode='edge'); e = p[1:-1, 1:-1]; b, h, d, f = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    o = np.zeros((a.shape[0] * 2, a.shape[1] * 2), a.dtype); ok = (b != h) & (d != f)
    o[::2, ::2] = np.where(ok & (d == b), d, e); o[::2, 1::2] = np.where(ok & (b == f), f, e)
    o[1::2, ::2] = np.where(ok & (d == h), d, e); o[1::2, 1::2] = np.where(ok & (h == f), f, e)
    return o

def index(im, pal):
    a = np.array(im.convert('RGBA')); o = np.zeros(a.shape[:2], np.int32)
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            if a[y, x, 3] < 128: continue
            o[y, x] = pal.setdefault(tuple(int(v) for v in a[y, x, :3]), len(pal) + 1)
    return o

def clean(o):               # a pixel by itself is dirt
    p = np.pad(o > 0, 1); n = sum(np.roll(np.roll(p, i, 0), j, 1) for i in (-1, 0, 1) for j in (-1, 0, 1)) - p
    return np.where(n[1:-1, 1:-1] == 0, 0, o)

def half(o, rnd, cuts, most):   # how many cubes deep to a side, at each place of the picture: every upright run of it an ellipse
    h, w = o.shape; d = np.zeros((h, w), np.int32); cut = {int(c * UP) for c in cuts}
    for x in range(w):
        y = 0
        while y < h:
            if o[y, x] == 0: y += 1; continue
            e = y + 1
            while e < h and o[e, x] and e not in cut: e += 1
            r = (e - y) / 2
            for k in range(y, e):
                t = (k + .5 - y - r) / r; d[k, x] = max(1, round(min(rnd * r, most) * math.sqrt(max(0, 1 - t * t))))
            y = e
    return d

def quads(o, d):            # the outside of it, one-colour rectangles joined: (corner, edge, edge, colour, normal)
    h, w = o.shape; top = int(d.max()); out = []
    def grow(m, put):
        m = m.copy(); H, W = m.shape
        for a in range(H):
            b = 0
            while b < W:
                c = m[a, b]
                if c == 0: b += 1; continue
                e = b + 1
                while e < W and m[a, e] == c: e += 1
                f = a + 1
                while f < H and (m[f, b:e] == c).all(): f += 1
                m[a:f, b:e] = 0; put(a, b, f, e, int(c)); b = e
    for k in range(1, top + 1):
        m = np.where(d == k, o, 0)
        if m.any():
            grow(m, lambda a, b, f, e, c, k=k: out.append(((b, k, a), (e - b, 0, 0), (0, 0, f - a), c, (0, 1, 0))))
            grow(m, lambda a, b, f, e, c, k=k: out.append(((b, -k, a), (e - b, 0, 0), (0, 0, f - a), c, (0, -1, 0))))
    P = np.pad(d, 1)
    for dy, dx, n in ((0, 1, (1, 0, 0)), (0, -1, (-1, 0, 0)), (1, 0, (0, 0, -1)), (-1, 0, (0, 0, 1))):
        q = P[1 + dy:h + 1 + dy, 1 + dx:w + 1 + dx]                     # its neighbour's depth
        for line in range(w if dx else h):
            me = d[:, line] if dx else d[line]; it = q[:, line] if dx else q[line]; co = o[:, line] if dx else o[line]
            m = np.zeros((2 * top, len(me)), np.int32)
            for k in range(len(me)):
                if me[k] > it[k]: m[top + it[k]:top + me[k], k] = co[k]; m[top - me[k]:top - it[k], k] = co[k]
            if not m.any(): continue
            at = line + (1 if dx > 0 or dy > 0 else 0)
            if dx: grow(m, lambda a, b, f, e, c: out.append(((at, a - top, b), (0, f - a, 0), (0, 0, e - b), c, n)))
            else: grow(m, lambda a, b, f, e, c: out.append(((b, a - top, at), (e - b, 0, 0), (0, f - a, 0), c, n)))
    return out

def normal(n):
    lng = math.acos(max(-1, min(1, n[2]))); lat = math.atan2(n[1], n[0]) % (2 * math.pi)
    return (int(lat * 255 / (2 * math.pi)) & 255) << 8 | (int(lng * 255 / (2 * math.pi)) & 255)

def md3(path, name, V, T):  # V: (x, y, z, n, u, v); T: threes. Wound as the engine has it (clockwise from outside)
    xyz = b''.join(struct.pack('<3hH', *(max(-32768, min(32767, round(c * 64))) for c in v[:3]), v[3]) for v in V)
    lo = [min(v[k] for v in V) for k in range(3)]; hi = [max(v[k] for v in V) for k in range(3)]
    tri = b''.join(struct.pack('<3i', *t) for t in T); st = b''.join(struct.pack('<2f', v[4], v[5]) for v in V); sh = struct.pack('<64si', b'', 0)
    a = 108; b = a + len(sh); c = b + len(tri); e = c + len(st); end = e + len(xyz)
    s = struct.pack('<4s64s10i', b'IDP3', name.encode(), 0, 1, 1, len(V), len(T), b, a, c, e, end) + sh + tri + st + xyz
    fr = struct.pack('<10f16s', *lo, *hi, 0, 0, 0, max(map(abs, lo + hi)), b'a')
    open(path, 'wb').write(struct.pack('<4si64s9i', b'IDP3', 15, name.encode(), 0, 1, 0, 1, 0, 108, 108 + len(fr), 108 + len(fr), 108 + len(fr) + len(s)) + fr + s)

def shifted(src, dst, by, frames=None):         # an md3 as it is, moved; only its first frames
    d = open(src, 'rb').read() if isinstance(src, str) else src
    h = struct.unpack('<4si64s9i', d[:108]); nf = min(frames or h[4], h[4]); out = []; o = h[10]
    fr = b''
    for i in range(nf):
        f = list(struct.unpack('<10f16s', d[h[8] + 56 * i:h[8] + 56 * i + 56]))
        for k in range(3): f[k] += by[k]; f[3 + k] += by[k]
        fr += struct.pack('<10f16s', *f)
    for _ in range(h[6]):
        s = struct.unpack('<4s64s10i', d[o:o + 108]); nv, nt = s[5], s[6]
        X = np.frombuffer(d, '<i2', nv * 4 * nf, o + s[10]).reshape(-1, 4).copy()
        X[:, :3] = np.clip(X[:, :3] + np.round(np.array(by) * 64), -32768, 32767)
        body = [d[o + s[8]:o + s[8] + 68 * s[4]], d[o + s[7]:o + s[7] + 12 * nt], d[o + s[9]:o + s[9] + 8 * nv], X.astype('<i2').tobytes()]
        a = 108; b = a + len(body[0]); c = b + len(body[1]); e = c + len(body[2]); end = e + len(body[3])
        out.append(struct.pack('<4s64s10i', b'IDP3', s[1], s[2], nf, s[4], nv, nt, b, a, c, e, end) + b''.join(body)); o += s[11]
    blob = b''.join(out); at = 108 + len(fr)
    open(dst, 'wb').write(struct.pack('<4si64s9i', b'IDP3', 15, h[2], 0, nf, 0, h[6], 0, 108, at, at, at + len(blob)) + fr + blob)

def bounds(d):              # by its points: the forge writes one box for all frames
    h = struct.unpack('<4si64s9i', d[:108]); o = h[10]; s = struct.unpack('<4s64s10i', d[o:o + 108])
    X = np.frombuffer(d, '<i2', s[5] * 4 * h[4], o + s[10]).reshape(h[4], -1, 4)[:, :, :3] / 64.; return [(*x.min(0), *x.max(0)) for x in X]

def main():
    hd, iwad, pist, forged = sys.argv[1:5]; P = Pics(hd, iwad, pist); O = os.path.join(TOP, 'models', 'rsqch'); os.makedirs(O, exist_ok=True)
    defs, cls, lines, sheet = [], [], {}, []
    def piece(c, md, skins, frames=1, flash=False):
        cls.append((c, flash))
        defs.append('Model %s\n{\n\tModel 0 "models/rsqch/%s"\n%s\n\tScale 1.0 1.0 1.0\n\tUSEACTORPITCH\n\tUSEACTORROLL\n\tCORRECTPIXELSTRETCH\n%s\n}\n' % (c, md, '\n'.join('\tSurfaceSkin 0 %d "%s"' % x for x in enumerate(skins)),
                    '\n'.join('\tFrameIndex RQCG %s 0 %d' % ('ABC'[i], i) for i in range(frames))))
    def flash(tag, whose, muz):
        d = open(os.path.join(STD, whose + 'flash.md3'), 'rb').read(); was = {'pistol': 12.9, 'super': 50.1, 'chaingun': 67.9, 'rocket': 61.2}[whose]
        shifted(d, os.path.join(O, tag.lower() + '_flash.md3'), (muz - was, 0, 0)); c = 'RSQCH_%sFlash' % tag
        piece(c, tag.lower() + '_flash.md3', ['models/rsqco/std/%s_flash.png' % whose], 3, True); return 'piece  %s flash' % c
    for g in G:
        pal = {}; im = P.get(g['pic']); w, h = im.size; k = g['cm'] / w; cu = k / UP; tx, ty = g['trig']; bz = g['bore']
        full = clean(index(im, pal)); parts = [('Body', '', full, g['rnd'])]
        if g.get('mag'):
            bare = clean(index(P.get(g['pic'], without=(g['mag'],)), pal)); m = np.where((bare == 0) & (full > 0), full, 0)
            parts = [('Body', '', bare, g['rnd']), ('Mag', 'mag 0.00 0.00 -1.00', m, .4)]
        for n, a, b, how in g.get('rows', []):
            m = np.zeros_like(full); m[a:b] = full[a:b]; rest = full.copy(); rest[a:b] = 0; parts = [('Body', '', rest, g['rnd'])] + parts[1:] + [(n, how, m, g['rnd'])]
        out = []; tris = 0
        N = 1
        while N * N < len(pal) + 1: N *= 2
        for n, how, o, rnd in parts:
            if not o.any(): continue
            o = scale2x(scale2x(o)); d = half(o, rnd, g['cut'], THICK / 2 / cu); V, T = [], []
            for c, u, v, col, nn in quads(o, d):
                pt = lambda q: ((q[0] / UP - tx) * k, q[1] * cu, (bz - q[2] / UP) * k)
                q = [pt([c[i] + u[i] * a + v[i] * b for i in range(3)]) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]
                e1 = [q[1][i] - q[0][i] for i in range(3)]; e2 = [q[2][i] - q[0][i] for i in range(3)]
                cr = (e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0])
                if sum(cr[i] * nn[i] for i in range(3)) > 0: q.reverse()
                b = len(V); uv = (((col - 1) % N + .5) / N, ((col - 1) // N + .5) / N)
                V += [(*p, normal(nn), *uv) for p in q]; T += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
            f = '%s_%s.md3' % (g['tag'].lower(), n.lower()); md3(os.path.join(O, f), n, V, T); tris += len(T)
            c = 'RSQCH_%s%s' % (g['tag'], n); piece(c, f, ['models/rsqch/%s.png' % g['tag'].lower()]); out.append(('piece  %s %s' % (c, how)).rstrip()); sheet.append((g['gun'], V, T, col))
        t = Image.new('RGB', (N, N))
        for c, i in pal.items(): t.putpixel(((i - 1) % N, (i - 1) // N), c)
        t.save(os.path.join(O, g['tag'].lower() + '.png')); g['skin'] = t
        solid = np.argwhere(full > 0); muz = (solid[:, 1].max() + 1 - tx) * k; back = (tx - solid[:, 1].min()) * k
        out.append(flash(g['tag'], g['flash'], muz))
        gx, gz = (g['grip'][0] - tx) * k, (bz - g['grip'][1]) * k
        stock = g['gun'] in ('Slayer', 'BossRifle')                    # (held round the neck of a stock, as his shotgun)
        mz = gz + (2.0 if stock else 0.0)
        # (a low gun is carried at the hip: body.zs Hold asks for 12 or more. One for the shoulder is held a little nearer than that)
        if g['butt'] and mz < -11.8: mz = -11.8
        if not g['butt'] and g['cm'] > 40: mz = min(mz, -12.2)
        main_ = (gx - 8.0, -2.9, mz)
        out.append('main   %.2f %.2f %.2f' % main_)
        if g['off'] is None: out.append('off    %.2f %.2f %.2f' % (main_[0] + 9.0, 6.47, main_[2] - 1.8))
        else: out.append('off    %.2f %.2f %.2f' % ((g['off'][0] - tx) * k, -2.8, (bz - g['off'][1]) * k - 6.0))
        out += ['butt   %.1f' % (back if g['butt'] else 0), 'muzzle %.1f' % muz]
        lines[g['gun']] = out; print('%-17s %5d triangles, %d colours, muzzle %.1f, back %.1f, grip %.1f %.1f' % (g['gun'], tris, len(pal), muz, back, gx, gz))
    # ---- the forged Hunter: its trigger to 0, its bore to 0
    z = zipfile.ZipFile(forged); rd = lambda n: z.read('models/hdhunter/' + n); by = (-5.2, 0, -1.95)
    shifted(rd('body.md3'), os.path.join(O, 'hunter_body.md3'), by, 1); B = bounds(rd('pump.md3')); shifted(rd('pump.md3'), os.path.join(O, 'hunter_pump.md3'), by, 1)
    for n in ('hunter_steel.png', 'hunter_wood.png'): open(os.path.join(O, n), 'wb').write(rd(n))
    sk = ['models/rsqch/hunter_steel.png', 'models/rsqch/hunter_wood.png']; piece('RSQCH_HunterBody', 'hunter_body.md3', sk); piece('RSQCH_HunterPump', 'hunter_pump.md3', sk)
    back = max(B[0][0] - b[0] for b in B); b0 = bounds(rd('body.md3'))[0]; muz = b0[3] + by[0]
    lines['Hunter'] = ['piece  RSQCH_HunterBody', 'piece  RSQCH_HunterPump slide %.1f' % back, flash('Hunter', 'super', muz), 'main   -13.20 -2.90 -8.50', 'off    28.00 -2.35 -10.30 on RSQCH_HunterPump', 'butt   %.1f' % (-b0[0] - by[0]), 'muzzle %.1f' % muz]
    print('Hunter: pump goes back', back)
    put = lambda n, s: open(os.path.join(TOP, n), 'w', newline='\r\n').write(s)
    head = '// MADE BY tools/take_hd_guns.py. DO NOT EDIT BY HAND: run the tool again.\n'
    put('MODELDEF.txt', head + '\n' + '\n'.join(defs))
    put('pieces.txt', head + ''.join('class %s : RSQCO_GunPiece {%s}\n' % (c, ' Default { RenderStyle "Add"; +BRIGHT } ' if f else '') for c, f in cls))
    t = open(os.path.join(TOP, 'RSQCOGUN.txt'), encoding='utf-8').read().replace('\r', '').split('\n\n'); o = []
    for b in t:                                                         # (in each gun's lines: what is seen and where it is held; the rest is written by hand)
        l = b.split('\n'); i = next((i for i, x in enumerate(l) if x.startswith('gun ')), None)
        if i is not None and l[i].split()[1] in lines:
            keep = [x for x in l if x.split()[:1] and x.split()[0] not in ('piece', 'main', 'off', 'butt', 'muzzle')]; n = next(j for j, x in enumerate(keep) if x.startswith('name'))
            l = keep[:n + 1] + lines[l[i].split()[1]] + keep[n + 1:]
        o.append('\n'.join(l))
    put('RSQCOGUN.txt', '\n\n'.join(o).rstrip('\n') + '\n')
    if len(sys.argv) > 5: preview(sys.argv[5])

def tris_of(path):
    d = open(path, 'rb').read(); h = struct.unpack('<4si64s9i', d[:108]); o = h[10]; r = []
    for si in range(h[6]):
        s = struct.unpack('<4s64s10i', d[o:o + 108]); X = np.frombuffer(d, '<i2', s[5] * 4, o + s[10]).reshape(-1, 4)[:, :3] / 64.; T = np.frombuffer(d, '<i4', s[6] * 3, o + s[7]).reshape(-1, 3); U = np.frombuffer(d, '<f4', s[5] * 2, o + s[9]).reshape(-1, 2)
        r.append((X[T], U[T].mean(1), si)); o += s[11]
    return r

def preview(path):          # each gun, put together from what the table names: from the side, from in front, from above; the two wrists marked
    import re
    md = open(os.path.join(TOP, 'MODELDEF.txt')).read(); B = dict(re.findall(r'(?s)Model (RSQCH_\w+)\n\{(.*?)\n\}', md)); guns = [b for b in open(os.path.join(TOP, 'RSQCOGUN.txt')).read().split('\n\n') if '\ngun ' in '\n' + b and 'RSQCH_' in b.replace('RSQCH_Guns', '')]
    S = 5; W = Image.new('RGB', (1500, 230 * len(guns)), (90, 110, 90)); D = ImageDraw.Draw(W)
    for gi, b in enumerate(guns):
        F = []
        for l in b.split('\n'):
            if l.startswith('piece') and 'flash' not in l and l.split()[1] in B:
                x = B[l.split()[1]]; sk = [np.array(Image.open(os.path.join(TOP, s)).convert('RGB')) for s in re.findall(r'SurfaceSkin \d+ \d+ "([^"]+)"', x)]
                for V, U, si in tris_of(os.path.join(TOP, re.search(r'Model 0 "([^"]+)"', x)[1])):
                    t = sk[si]; c = t[(np.clip(U[:, 1] % 1, 0, .9999) * t.shape[0]).astype(int), (np.clip(U[:, 0] % 1, 0, .9999) * t.shape[1]).astype(int)]
                    F.append((V, c))
        V = np.concatenate([f[0] for f in F]); C = np.concatenate([f[1] for f in F]).astype(float); n = np.cross(V[:, 2] - V[:, 0], V[:, 1] - V[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-9
        for ox, (a, bb, dep, sx) in ((230, (0, 2, 1, 1)), (880, (1, 2, 0, 1)), (1130, (0, 1, 2, 1))):
            sc = S if gi and len(V) else S
            if 'HDPistol' in b or 'HDRevolver' in b: sc = 12
            if ox > 1000: sc = min(sc, 3)
            oy = 230 * gi + 90; P2 = np.stack([ox + V[:, :, a] * sc, oy - V[:, :, bb] * sc], 2); li = np.clip(n[:, dep] * .75 + .25 * n[:, 2] + .15, .15, 1.2)
            for i in np.argsort(V[:, :, dep].mean(1)):
                if n[i, dep] <= 0: continue
                D.polygon([tuple(p) for p in P2[i]], fill=tuple(int(min(255, 30 + c * li[i] * 1.3)) for c in C[i]))
            for w, col in (('main', (255, 60, 60)), ('off', (60, 160, 255))):
                l = next(x for x in b.split('\n') if x.startswith(w + ' ')).split(); q = [float(v) for v in l[1:4]]; px, py = ox + q[a] * sc, oy - q[bb] * sc; D.ellipse((px - 4, py - 4, px + 4, py + 4), outline=col, width=2)
        D.text((4, 230 * gi + 4), re.search(r'gun\s+(\w+)', b)[1], fill=(255, 255, 255))
    W.save(path)
main()

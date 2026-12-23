"""TOOL ONLY. The small stuff (zscript/rsqas/clutter.zs, tools/arcade/forge/clutter.py) for pictures: every model on one sheet, and room.py's views with it all in place.
    clutter_view.py sheet <out.jpg>
    clutter_view.py view <out.png> "(x,y,z,yaw,pitch,fov)" [hour]
Turned and tipped as the engine does it (gzdoom r_data/models.cpp: roll, then pitch nose down, then angle; CORRECTPIXELSTRETCH in true measure)."""
import math, os, re, struct, subprocess, sys, tempfile
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); A = os.path.abspath(os.path.join(HERE, '..', '..', '..')) + '/ArcadeSystems/'; T = 1.2
BL = {}
for m in re.finditer(r'(?ms)^Model\s+(\w+)\s*\{(.*?)^\}', open(A + 'MODELDEF.clutter').read()):
    b = m[2]; BL[m[1]] = ('clutter/' + re.search(r'Model 0 "([^"]+)"', b)[1], ['clutter/' + s for s in re.findall(r'Skin 0 (?:\d+ )?"([^"]+)"', b)], 'CORRECTPIXELSTRETCH' in b)


def md3(f, frame=0):
    d = open(A + 'models/rsqas/' + f, 'rb').read(); so = struct.unpack_from('<i', d, 100)[0]
    for _ in range(struct.unpack_from('<i', d, 84)[0]):
        _, nf, _, nv, nt, ot, _, os_, ox, e = struct.unpack_from('<10i', d, so + 68)
        yield np.frombuffer(d, '<i2', nv * 4, so + ox + frame * nv * 8).reshape(-1, 4)[:, :3] / 64., np.frombuffer(d, '<i4', nt * 3, so + ot).reshape(-1, 3), np.frombuffer(d, '<f4', nv * 2, so + os_).reshape(-1, 2); so += e


def tris(put, tid, light=1.):
    """put: (class, x, y, z, angle, pitch, roll, frame), z a map height -> the drawer's triangles"""
    out = []
    for c, x, y, z, a, p, r, fr in put:
        f, skins, free = BL[c]; ca, sa, cp, sp, cr, sr = (g(math.radians(q)) for q in (a, p, r) for g in (math.cos, math.sin))
        M = np.array(((ca, -sa, 0), (sa, ca, 0), (0, 0, 1))) @ np.array(((cp, 0, sp), (0, 1, 0), (-sp, 0, cp))) @ np.array(((1, 0, 0), (0, cr, -sr * -1), (0, -sr, cr)))
        for i, (V, F, U) in enumerate(md3(f, fr)):
            W = V @ M.T * ((1, 1, 1 / T) if free else (1, 1, 1)) + (x, y, z); q = tid(A + 'models/rsqas/' + skins[min(i, len(skins) - 1)])
            out += [(W[t].ravel().tolist(), U[t].ravel().tolist(), q, 0, light) for t in F]
    return out


def flats(put, tid):                            # (picture, x, y, z, how large its 128 dots, angle, alpha)
    out = []
    for n, x, y, z, s, a, al in put:
        f = A + 'graphics/rsqas/clutter/%s.png' % n; q = tid(f); c, k = math.cos(math.radians(a)) * s * 64, math.sin(math.radians(a)) * s * 64; P = [(x + u * c - v * k, y + u * k + v * c, z) for u, v in ((-1, 1), (1, 1), (1, -1), (-1, -1))]; U = ((0, 0), (1, 0), (1, 1), (0, 1))
        out += [(sum((list(P[i]) for i in t), []), sum((list(U[i]) for i in t), []), q, 16, al) for t in ((0, 1, 2), (0, 2, 3))]
    return out


def draw(texs, tr, cam, W, H, out, Q=2, bg=None):
    d = tempfile.mkdtemp()
    with open(d + '/s', 'wb') as f:
        f.write(struct.pack('<ii7f', W * Q, H * Q, cam[0], cam[1], cam[2] * T, *[math.radians(v) for v in cam[3:6]], 0) + struct.pack('<i', len(texs)))
        for t in texs: f.write(struct.pack('<ii', *t.size) + t.tobytes())
        f.write(struct.pack('<i', len(tr)))
        for p, uv, t, fl, l in tr: f.write(struct.pack('<15f2if', *[q * T if i % 3 == 2 else q for i, q in enumerate(p)], *uv, t, fl, l))
    open(d + '/r.c', 'w').write(open(HERE + '/rast.c').read()); subprocess.run(['gcc', '-O3', '-w', '-o', d + '/r', d + '/r.c', '-lm'], check=True); subprocess.run([d + '/r', d + '/s', d + '/o'], check=True); im = Image.frombytes('RGB', (W * Q, H * Q), open(d + '/o', 'rb').read()).resize((W, H), Image.LANCZOS)
    if out: im.save(out)
    return im


def table(n, z=[None]):
    if z[0] is None: z[0] = re.sub(r'//.*', '', open(A + 'zscript/rsqas/clutter.zs').read())
    m = re.search(r'static const \w+ ' + n + r'\[\] *= *\{([^}]*)\}', z[0]); return [float(v) for v in m[1].split(',')]
def num(n): table('CSX'); return float(re.search(r'const ' + n + r' = ([-\d.]+);', table.__defaults__[0][0])[1])


def places():
    """clutter.zs Lay(), again"""
    P = []; r = np.random.RandomState(5); T_ = lambda *n: zip(*(table(k) for k in n))
    for i, (x, y, z, k, a) in enumerate(T_('CSX', 'CSY', 'CSZ', 'CSK', 'CSA')): P.append(('RSQAS_ClutCoaster%d' % k, x, y, z, a, -65 if i == num('LEANER') else 0, 0, 0))
    P += [('RSQAS_ClutTipped', x, y, .05, a, 0, 0, 0) for x, y, a in T_('TPX', 'TPY', 'TPA')] + [('RSQAS_ClutBucket', num('BUX'), num('BUY'), num('BUZ'), 30, 0, 0, 0), ('RSQAS_ClutChalk', num('CUBEX'), num('CUBEY'), num('CUBEZ'), 24, 0, 0, 0)]
    for x, y, z, a, k in T_('FRX', 'FRY', 'FRZ', 'FRA', 'FRP'): P.append(('RSQAS_ClutFrame%d' % k, x + .15 * math.cos(math.radians(a)), y + .15 * math.sin(math.radians(a)), z, a, 0, r.uniform(2.5, 7.5) * r.choice((-1, 1)), 0))
    X, Y, L = num('RACKX'), num('RACKY'), num('SHOELEAN'); P.append(('RSQAS_ClutRack', X, Y, 0, 0, 0, 0, 0))
    for i, k in enumerate(table('SHK')):
        if k < 0: continue
        w = 2.75 if k == 6 else 1.86; x = X + (2 - i % 5) * num('COLUMN') - (1.6 if k == 6 else 0); P += [('RSQAS_ClutShoe%d' % (k * 2 + s), x + (-w if s else w), Y + .2, (table('SHZ')[i // 5] + 4.8 * math.tan(math.radians(L))) / T, 270 + r.uniform(-3, 3), -L, 0, 0) for s in (0, 1)]
    H = num('HOOKX'), num('HOOKY'), num('HOOKZ'); P.append(('RSQAS_ClutHooks', *H, 0, 0, 0, 0)); P += [(c, H[0], H[1] + y, H[2], 0, 0, 0, 0) for c, y in zip(('RSQAS_ClutJacket', 'RSQAS_ClutLongCoat', 'RSQAS_ClutGreatCoat', 'RSQAS_ClutHat'), table('CTY'))]
    F = [(('RQCLRNG%d' % k) if k < 4 else 'RQCLPAL%d' % (k - 4), x, y, z + .08, num('RINGSIZE'), a, .85) for x, y, z, k, a in T_('RGX', 'RGY', 'RGZ', 'RGK', 'RGA')] + [('RQCLCHK%d' % k, x, y, z, s, a, .8 if z > 1 else .42) for x, y, z, k, s, a in T_('CHX', 'CHY', 'CHZ', 'CHK', 'CHS', 'CHA')]
    return P, F
def glasses():                                  # the thirteen, empty and full, for the eye
    return [(k, 620 - (94 - 13 * k if k < 6 else -29 - 13 * (k - 6)), 164, 31) for k in range(13)] + [(3, 833, 46, 25), (8, 993, 46, 25)]


def view(out, cam, hour):
    """room.py's own view, with all this put in as it goes by"""
    s = open(HERE + '/room.py', encoding='utf8').read(); at = '    for x, y, z in zip(lamp(\'LampX\')'; assert at in s; s = s.replace(at, '    CLUT(tris, tid, md3)\n' + at, 1).split("if __name__ == '__main__':")[0]
    def put(tr, tid, md3):
        P, F = places(); tr += tris(P, tid); tr += flats(F, tid)
        for k, x, y, z in glasses(): md3('glass%d.md3' % k, 'glass%d.jpg' % k if os.path.exists(A + 'models/rsqas/glass%d.jpg' % k) else 'glass%d.png' % k, x, y, z, 0, .8, 2)
    sys.path.insert(0, HERE); g = {'__file__': HERE + '/room.py', '__name__': 'room', 'CLUT': put}; exec(compile(s, 'room.py', 'exec'), g); g['view'](out, cam, hour)


def sheet(out):
    # class, its angle, how the eye stands to it: yaw round, pitch, how wide the view is; frame
    S = [('RSQAS_ClutJacket', 0, 180 + 24, -4, 34, 0), ('RSQAS_ClutLongCoat', 0, 180 - 22, -4, 48, 0), ('RSQAS_ClutGreatCoat', 0, 180 + 20, -4, 48, 0), ('RSQAS_ClutHat', 0, 180 + 30, -8, 17, 0), ('RSQAS_ClutHooks', 0, 180 + 25, -10, 66, 0),
         ('RSQAS_ClutShoe0', 0, 60, -26, 14, 0), ('RSQAS_ClutShoe2', 0, 20, -18, 12, 0), ('RSQAS_ClutShoe7', 0, 130, -30, 14, 0), ('RSQAS_ClutShoe12', 0, 215, -28, 13, 0), ('RSQAS_ClutRack', 0, 270 - 25, -14, 60, 0),
         ('RSQAS_ClutBucket', 0, 60, -26, 13, 0), ('RSQAS_ClutBucket', 0, 60, -40, 13, 2), ('RSQAS_ClutTipped', 0, 120, -32, 28, 0), ('RSQAS_ClutHandful', 0, 60, -26, 5, 0), ('RSQAS_ClutKernel', 0, 60, -26, 2.2, 0),
         ('RSQAS_ClutFrame0', 0, 180, 0, 33, 0), ('RSQAS_ClutFrame1', 0, 180 + 24, -6, 33, 0), ('RSQAS_ClutFrame2', 0, 180, 0, 33, 0), ('RSQAS_ClutFrame3', 0, 180, 0, 33, 0), ('RSQAS_ClutFrame4', 0, 180, 0, 33, 0),
         ('RSQAS_ClutFrame5', 0, 180, 0, 33, 0), ('RSQAS_ClutFrame6', 0, 180, 0, 33, 0), ('RSQAS_ClutFrame7', 0, 180, 0, 33, 0), ('RSQAS_ClutFrame8', 0, 180, 0, 33, 0), ('RSQAS_ClutChalk', 0, 60, -36, 2.4, 0),
         ('RSQAS_ClutCoaster0', 0, 90, -50, 7, 0), ('RSQAS_ClutCoaster1', 0, 90, -50, 7, 0), ('RSQAS_ClutCoaster2', 0, 90, -50, 7, 0), 'RINGS', 'CHALK']
    w, h = 380, 340; im = Image.new('RGB', (w * 5, h * 6), (30, 28, 38))
    for n, s in enumerate(S):
        texs, ids = [], {}
        def tid(p):
            if p not in ids: ids[p] = len(texs); texs.append(Image.open(p).convert('RGBA'))
            return ids[p]
        if isinstance(s, str):
            g = Image.new('RGBA', (8, 8), (150, 146, 140, 255) if s == 'RINGS' else (40, 34, 52, 255)); texs.append(g); tr = [((-20, -20, 0, 20, -20, 0, 20, 20, 0), (0,) * 6, 0, 0, 1.), ((-20, -20, 0, 20, 20, 0, -20, 20, 0), (0,) * 6, 0, 0, 1.)]
            N = ['RQCLRNG0', 'RQCLRNG1', 'RQCLRNG2', 'RQCLRNG3'] if s == 'RINGS' else ['RQCLCHK0', 'RQCLCHK1', 'RQCLCHK2', 'RQCLPUFF']; tr += flats([(q, (i % 2 - .5) * 6, (.5 - i // 2) * 6, .05, 6 / 128, 0, 1.) for i, q in enumerate(N)], tid); cam = (0, 0, 14, 90, -89, 60)
        else:
            c, a, yaw, pit, wide, fr = s; tr = tris([(c, 0, 0, 0, a, 0, 0, fr)], tid); P = np.array([t[0] for t in tr]).reshape(-1, 3) * (1, 1, T); m = (P.min(0) + P.max(0)) / 2; fov = 30; D = wide / 2 / math.tan(math.radians(fov / 2)) * 1.02; e = np.array((math.cos(math.radians(yaw)) * math.cos(math.radians(pit)), math.sin(math.radians(yaw)) * math.cos(math.radians(pit)), math.sin(math.radians(pit)))); p = m - e * D
            K = 10. if D < 60 else 1.; tr = [([v * K for v in t[0]], *t[1:]) for t in tr]; p = p * K; cam = (p[0], p[1], p[2] / T, yaw, pit, fov)
        q = draw(texs, tr, cam, w - 6, h - 6, None, 3); a_ = np.asarray(q).astype(int); a_ = np.where(a_.sum(2, keepdims=True) < 3, np.array((30, 28, 38)), a_); im.paste(Image.fromarray(a_.astype(np.uint8)), (n % 5 * w + 3, n // 5 * h + 3))
    im.save(out, quality=92); print(out)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet': sheet(sys.argv[2])
    if sys.argv[1] == 'view': view(sys.argv[2], eval(sys.argv[3]), int(sys.argv[4]) if len(sys.argv) > 4 else 4)

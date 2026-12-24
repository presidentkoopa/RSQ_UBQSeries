"""MD3 files with several surfaces and frames: read, thin out (skins and poses stay put), write. Needs numpy; thinning needs
meshoptimizer (pip install meshoptimizer). Used by hang.py and by the packs' bakers."""
import math, os, struct
import numpy as np

NRM = [('x', '<i2'), ('y', '<i2'), ('z', '<i2'), ('n', '<u2')]


def read(path):
    """[{name, skin, tris (n,3), uv (v,2), pos (frames,v,3), nrm (frames,v,3)}]"""
    d = open(path, 'rb').read()
    assert d[:4] == b'IDP3', path
    nf, _, ns = struct.unpack_from('<3i', d, 76); o = struct.unpack_from('<i', d, 100)[0]; out = []
    for _ in range(ns):
        name = d[o + 4:o + 68].split(b'\0')[0].decode('latin-1')
        _, snf, nsh, nv, nt, otri, osh, ost, oxyz, oend = struct.unpack_from('<10i', d, o + 68)
        a = np.frombuffer(d, NRM, nv * snf, o + oxyz).reshape(snf, nv)
        lat = ((a['n'] >> 8) & 255) * math.pi / 128; lng = (a['n'] & 255) * math.pi / 128
        out.append(dict(name=name, skin=d[o + osh:o + osh + 64].split(b'\0')[0].decode('latin-1') if nsh else '',
                        tris=np.frombuffer(d, '<i4', nt * 3, o + otri).reshape(-1, 3).astype(np.int64), uv=np.frombuffer(d, '<f4', nv * 2, o + ost).reshape(-1, 2).copy(),
                        pos=np.stack([a['x'], a['y'], a['z']], 2) / 64.0, nrm=np.stack([np.cos(lat) * np.sin(lng), np.sin(lat) * np.sin(lng), np.cos(lng)], 2)))
        o += oend
    return out


def read_obj(path):
    """an .obj as the engine takes it (y up, turned to z up), one surface a material, its skin the material's name"""
    V, T, N, by = [], [], [], {}; cur = ''
    for l in open(path, encoding='latin-1'):
        w = l.split()
        if not w: continue
        if w[0] == 'v': V.append([float(x) for x in w[1:4]])
        elif w[0] == 'vt': T.append([float(x) for x in w[1:3]])
        elif w[0] == 'vn': N.append([float(x) for x in w[1:4]])
        elif w[0] == 'usemtl': cur = w[1]
        elif w[0] == 'f':
            c = [tuple(int(i) if i else 0 for i in (x + '//').split('/')[:3]) for x in w[1:]]
            for k in range(1, len(c) - 1): by.setdefault(cur, []).append((c[0], c[k], c[k + 1]))
    V, T, N = np.array(V), np.array(T if T else [[0, 0]]), np.array(N if N else [[0, 1, 0]]); out = []
    for sk, F in by.items():
        F = np.array(F).reshape(-1, 3); u, inv = np.unique(F, axis=0, return_inverse=True); v, n, t = V[u[:, 0] - 1], N[u[:, 2] - 1], T[u[:, 1] - 1]
        z = lambda q: np.c_[q[:, 0], -q[:, 2], q[:, 1]]
        out.append(dict(name=os.path.basename(path)[:-4], skin=sk, tris=inv.reshape(-1, 3), uv=np.c_[t[:, 0], 1 - t[:, 1]], pos=z(v)[None], nrm=z(n)[None]))
    return out


def write(path, surfs):
    nf = len(surfs[0]['pos']); name = lambda s, n=64: s.encode()[:n - 1].ljust(n, b'\0'); fr = b''
    for i in range(nf):
        p = np.concatenate([s['pos'][i] for s in surfs]); assert np.abs(p).max() < 511.9, 'a point is outside what an MD3 can hold'
        fr += struct.pack('<10f', *p.min(0), *p.max(0), 0, 0, 0, float(np.linalg.norm(p, axis=1).max())) + name('f%d' % i, 16)
    body = b''
    for s in surfs:
        nv, nt = len(s['uv']), len(s['tris']); vb = b''
        for p, n in zip(s['pos'], s['nrm']):
            n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); a = np.zeros(nv, NRM)
            q = np.clip(np.round(p * 64), -32767, 32767); a['x'], a['y'], a['z'] = q.T
            a['n'] = ((np.round(np.arctan2(n[:, 1], n[:, 0]) * 128 / math.pi).astype(int) & 255) << 8) | (np.round(np.arccos(np.clip(n[:, 2], -1, 1)) * 128 / math.pi).astype(int) & 255)
            vb += a.tobytes()
        tb = s['tris'].astype('<i4').tobytes(); sb = name(s.get('skin', '')) + struct.pack('<i', 0); ub = s['uv'].astype('<f4').tobytes()
        ot = 108; osk = ot + len(tb); ou = osk + len(sb); ox = ou + len(ub)
        body += b'IDP3' + name(s['name']) + struct.pack('<10i', 0, nf, 1, nv, nt, ot, osk, ou, ox, ox + len(vb)) + tb + sb + ub + vb
    of = 108; os_ = of + len(fr)
    open(path, 'wb').write(struct.pack('<4si', b'IDP3', 15) + name('rsqav') + struct.pack('<9i', 0, nf, 0, len(surfs), 0, of, os_, os_, os_ + len(body)) + fr + body)


def join(surfs, name='m'):
    """several surfaces that wear one skin, as one"""
    at = 0; t = []
    for s in surfs: t.append(s['tris'] + at); at += len(s['uv'])
    return dict(name=name, skin=surfs[0].get('skin', ''), tris=np.concatenate(t), uv=np.concatenate([s['uv'] for s in surfs]),
                pos=np.concatenate([s['pos'] for s in surfs], 1), nrm=np.concatenate([s['nrm'] for s in surfs], 1))


def pick(s, tris):
    """the surface with only these triangles, and only the points they use"""
    used, inv = np.unique(tris, return_inverse=True)
    return dict(s, tris=inv.reshape(-1, 3), uv=s['uv'][used], pos=s['pos'][:, used], nrm=s['nrm'][:, used])


def thin(s, want, frames=None, uv=1.0, nrm=0.5, prune=True, lock=None):
    """about `want` triangles of it. Points are only dropped, never moved, so every pose of every frame stays as it was; the skin's
    seams hold. frames: which frames' shapes must survive too (default: up to eight, spread out). lock: points that must stay."""
    if len(s['tris']) <= want: return s
    nf = len(s['pos']); fs = frames if frames is not None else sorted(set(np.linspace(0, nf - 1, min(nf, 8)).round().astype(int)))
    base = s['pos'][fs[0]]; size = float((base.max(0) - base.min(0)).max()) or 1.0
    at = [s['uv'], s['nrm'][fs[0]]] + [(s['pos'][f] - base) / size for f in fs[1:]]
    w = [uv] * 2 + [nrm] * 3 + [1.0] * 3 * (len(fs) - 1)
    A = np.ascontiguousarray(np.concatenate(at, 1).astype(np.float32)); P = np.ascontiguousarray(base.astype(np.float32))
    I = np.ascontiguousarray(s['tris'].astype(np.uint32).ravel()); dst = np.zeros_like(I)
    L = np.ascontiguousarray((lock if lock is not None else np.zeros(len(P), bool)).astype(np.uint8))
    opt = (1 << 3) if prune else 0                       # SimplifyPrune: bits too small to matter go whole
    from ctypes import POINTER, c_float, c_size_t, c_ubyte, c_uint
    from meshoptimizer._loader import lib                # (the package's own wrapper hands the error over as the wrong kind of number)
    f = lib.meshopt_simplifyWithAttributes; f.restype = c_size_t; U, F = POINTER(c_uint), POINTER(c_float)
    f.argtypes = [U, U, c_size_t, F, c_size_t, c_size_t, F, c_size_t, F, c_size_t, POINTER(c_ubyte), c_size_t, c_float, c_uint, F]
    W = np.array(w, np.float32); err = c_float(0)
    best = None
    for e in (.01, .02, .04, .07, .12, .2, .35, 1.0):     # the smallest error that gets there: a large one lets it throw whole parts away
        n = f(dst.ctypes.data_as(U), I.ctypes.data_as(U), len(I), P.ctypes.data_as(F), len(P), 12, A.ctypes.data_as(F), 4 * A.shape[1], W.ctypes.data_as(F), len(W),
              L.ctypes.data_as(POINTER(c_ubyte)), want * 3, e, opt, err)
        if n < want * 1.2: break                            # (less than a third of what was asked: too much went; the step before stands)
        best = dst[:int(n)].copy()
        if n <= want * 3 * 1.05: break
    if best is None: best = dst[:int(n)].copy() if n else I
    dst, n = best, len(best)
    return pick(s, dst[:int(n)].reshape(-1, 3).astype(np.int64))


def remake(surfs, texs, want, size=512, prune=True, show=None):
    """One light mesh with one small skin of its own, for a weapon that only hangs on a belt: the shape is thinned with no regard
    for the old skins' seams, unwrapped afresh, and painted with what the full model wears at each spot. (thin() keeps the old
    skin, but a skin cut into thousands of islands lets it drop almost nothing.) surfs: one frame each; texs: their pictures
    (h, w, 3), uint8. Needs xatlas, scipy."""
    import xatlas
    from scipy.spatial import cKDTree
    V, T, at = [], [], 0
    for s in surfs: V.append(s['pos'][0]); T.append(s['tris'] + at); at += len(s['uv'])
    V, T = np.concatenate(V), np.concatenate(T)
    q, inv = np.unique(np.round(V * 128).astype(np.int64), axis=0, return_inverse=True); inv = inv.ravel()      # one point where the skins cut it in two
    W = np.zeros((len(q), 3)); np.add.at(W, inv, V); W /= np.bincount(inv)[:, None]; F = inv[T]
    F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
    # ---- the full model as points with a colour and a direction, denser than the new skin
    a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]; area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2; rng = np.random.default_rng(1)
    if show is not None: area = area * show                      # (painted only with what can be seen from outside: a gun's works and the backs of its plates came through as black)
    n = size * size * 2; t = rng.choice(len(T), n, p=area / area.sum()); r = rng.random((n, 2)); m = r.sum(1) > 1; r[m] = 1 - r[m]; w = np.c_[1 - r.sum(1), r]
    SP = np.einsum('ij,ijk->ik', w, V[T[t]]); own = np.concatenate([np.full(len(s['tris']), i) for i, s in enumerate(surfs)])[t]
    UV = np.concatenate([s['uv'] for s in surfs]); NN = np.concatenate([s['nrm'][0] for s in surfs]); u = np.einsum('ij,ijk->ik', w, UV[T[t]]) % 1.0; SN = np.einsum('ij,ijk->ik', w, NN[T[t]])
    C = np.zeros((n, 3), np.float32)
    for i, x in enumerate(texs):
        k = own == i; h, wd = x.shape[:2]; C[k] = x[np.minimum((u[k, 1] * h).astype(int), h - 1), np.minimum((u[k, 0] * wd).astype(int), wd - 1), :3]
    # ---- thin, unwrap
    z = np.zeros_like(W); g = np.cross(W[F[:, 1]] - W[F[:, 0]], W[F[:, 2]] - W[F[:, 0]])
    for j in range(3): np.add.at(z, F[:, j], g)
    z /= np.maximum(np.linalg.norm(z, axis=1, keepdims=True), 1e-12)
    l = thin(dict(tris=F, uv=np.zeros((len(W), 2)), pos=W[None], nrm=z[None]), want, nrm=.15, prune=prune); P, F = l['pos'][0], l['tris']
    P = np.asarray(P); F = np.asarray(F); used, inv = np.unique(F, return_inverse=True); P = P[used]; F = inv.reshape(-1, 3)
    vm, FI, uv = xatlas.parametrize(P.astype(np.float32), F.astype(np.uint32)); P = P[vm].astype(float); F = FI.astype(np.int64)
    tree = cKDTree(SP); d, k = tree.query(P, 24); g = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); fn = np.zeros_like(P)
    for j in range(3): np.add.at(fn, F[:, j], g)
    q, inv = np.unique(np.round(P * 256).astype(np.int64), axis=0, return_inverse=True); s_ = np.zeros((len(q), 3)); np.add.at(s_, inv.ravel(), fn); fn = s_[inv.ravel()]      # smooth across the new cuts
    fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-9)
    if np.einsum('ij,ij->i', SN[k[:, 0]], fn).mean() < 0: fn = -fn
    # ---- paint
    im = np.zeros((size, size, 3), np.float32); hit = np.zeros((size, size), bool); px = uv * (size - 4) + 2; A, B, D = px[F[:, 0]], px[F[:, 1]], px[F[:, 2]]
    X, Y, Q, Nn = [], [], [], []
    for i in range(len(F)):
        x0, y0 = np.floor(np.minimum(np.minimum(A[i], B[i]), D[i]) - .5).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(A[i], B[i]), D[i]) + .5).astype(int)
        gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, size - 1) + 1), np.arange(max(y0, 0), min(y1, size - 1) + 1)); e, f_ = B[i] - A[i], D[i] - A[i]; det = e[0] * f_[1] - e[1] * f_[0]
        if abs(det) < 1e-9: continue
        dx, dy = gx + .5 - A[i][0], gy + .5 - A[i][1]; v1 = (dx * f_[1] - dy * f_[0]) / det; v2 = (e[0] * dy - e[1] * dx) / det; eps = .75 * (np.abs(e).max() + np.abs(f_).max()) / abs(det)
        m = (v1 > -eps) & (v2 > -eps) & (v1 + v2 < 1 + eps)
        if not m.any(): continue
        v1, v2 = np.clip(v1[m], 0, 1), np.clip(v2[m], 0, 1); X.append(gx[m]); Y.append(gy[m]); w0 = (1 - v1 - v2)[:, None]
        Q.append(P[F[i, 0]] * w0 + P[F[i, 1]] * v1[:, None] + P[F[i, 2]] * v2[:, None]); Nn.append(fn[F[i, 0]] * w0 + fn[F[i, 1]] * v1[:, None] + fn[F[i, 2]] * v2[:, None])
    X, Y, Q, Nn = map(np.concatenate, (X, Y, Q, Nn)); d, k = tree.query(Q, 12); w = np.maximum(np.einsum('ijk,ik->ij', SN[k], Nn), .02) / (d + 1e-3 * np.ptp(P)) ** 1.5      # what faces the same way counts most
    im[Y, X] = (C[k] * w[..., None]).sum(1) / w.sum(1)[:, None]; hit[Y, X] = True
    from scipy.ndimage import distance_transform_edt
    ix = distance_transform_edt(~hit, return_distances=False, return_indices=True); im = im[ix[0], ix[1]]
    uv = px / size
    return dict(name='m', skin='', tris=F, uv=uv.astype(np.float32), pos=P[None], nrm=fn[None]), np.clip(im + .5, 0, 255).astype(np.uint8)

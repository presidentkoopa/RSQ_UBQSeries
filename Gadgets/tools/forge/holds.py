"""Where each gadget sits in the right hand (the controller's frame, cm: x ahead, y left, z up), and how the fingers close on it. Both bodies' hands."""
import os, struct, sys, numpy as np
from scipy.spatial import cKDTree
HERE = os.path.dirname(os.path.abspath(__file__)); GA = os.path.abspath(os.path.join(HERE, '..', '..')); sys.path[:0] = [os.path.join(GA, '..', 'Avatar', 'tools'), HERE]
import mesh
A = os.path.join(GA, '..', 'Avatar', ''); F = os.path.join(os.environ.get('FORGE2', '/home/claude/rs_forge2'), 'examples', 'gadgets', '')
F5 = ['thumb', 'index', 'middle', 'ring', 'pinky']

class Hand:
    """the four standing poses (open, relax, grip, fist) on each finger by itself"""
    def __init__(s, body):
        if body == 'sl': q = mesh.read(A + 'models/rsqav/held_hand.md3')[0]; s.pos = np.asarray(q['pos'], float)[:4]; s.uv, s.tris, s.skin = q['uv'], q['tris'], 'rsqav'
        else:
            z = np.load(A + 'tools/doomguy_glove.npz'); q = mesh.thin(dict(name='hand', pos=z['pos'].astype(float), nrm=z['nrm'].astype(float), uv=(z['uv'].astype(float) * 1024 + (1024, 0)) / (2048, 1536), tris=z['tris'].astype(int), skin=''), 2600, prune=False, uv=.6, nrm=.3)
            s.pos, s.uv, s.tris, s.skin = np.asarray(q['pos'], float)[:4], q['uv'], q['tris'], 'doomguy'
        P = s.pos; mv = np.linalg.norm(P[3] - P[0], axis=1); u, inv = np.unique(np.round(P[0] * 50).astype(int), axis=0, return_inverse=True); inv = inv.ravel(); n = len(u); par = np.arange(n)
        m = np.zeros(n); m[inv] = mv
        def comp(th):
            p = np.arange(n)
            def f(a):
                while p[a] != a: p[a] = p[p[a]]; a = p[a]
                return a
            for t in s.tris:
                a, b, c = inv[t]
                for x, y in ((a, b), (b, c)):
                    if m[x] > th and m[y] > th: p[f(x)] = f(y)
            r = np.array([f(i) for i in range(n)]); r[m <= th] = -1; return r
        for th in np.arange(.6, 8, .2):
            r = comp(th); k = [c for c in np.unique(r) if c >= 0 and (r == c).sum() >= (6 if body == 'sl' else 30)]
            if len(k) == 5: break
        assert len(k) == 5, (body, len(k))
        cen = np.array([P[0][np.isin(inv, np.where(r == c)[0])].mean(0) for c in k])
        th_ = int(np.argmax(cen[:, 1] + cen[:, 2] * .8)); rest = sorted([i for i in range(5) if i != th_], key=lambda i: -cen[i][2]); order = [th_] + rest
        seed = [np.where(r[inv] == k[i])[0] for i in order]; lab = np.concatenate([np.full(len(q), i) for i, q in enumerate(seed)]); tree = cKDTree(P[0][np.concatenate(seed)])
        d, i = tree.query(P[0], k=6); s.f = np.array([np.bincount(lab[x], minlength=5).argmax() for x in i]); s.mv = mv; s.body = body
    def pose(s, t):
        """t: five numbers, 0 open .. 3 fist"""
        t = np.clip(np.asarray(t, float), 0, 3)[s.f]; i = np.minimum(t.astype(int), 2); k = (t - i)[:, None]; n = np.arange(len(s.f)); return s.pos[i, n] * (1 - k) + s.pos[i + 1, n] * k

def load(n, drop=(), only=None):
    z = np.load(F + n + '/low.npz'); return {k[:-2]: (z[k].astype(float), z[k[:-2] + '_f'], z[k[:-2] + '_uv'], z[k[:-2] + '_n']) for k in z.files if k.endswith('_v') and k[:-2] not in drop and (not only or k[:-2] in only)}

def rot(ax, deg):
    a = np.radians(deg); ax = np.asarray(ax, float) / np.linalg.norm(ax); K = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K
FWD = np.array([[0, -1., 0], [1, 0, 0], [0, 0, 1]])        # its face (-y) goes ahead
BACK = np.array([[0, 1., 0], [-1, 0, 0], [0, 0, 1]])       # its face looks back at you
SAME = np.eye(3)                                           # its +x goes ahead
NOSE = np.diag([-1., -1, 1])                               # its -x goes ahead
UP = np.array([[1., 0, 0], [0, 0, 1], [0, -1, 0]])         # its face (-y) looks up
AX = np.array([.30, 0, 1.]) / np.linalg.norm([.30, 0, 1.])  # the way a handle stands in the fist (its top leans ahead)
LEAN = rot((0, 1, 0), np.degrees(np.arctan2(.30, 1)))

def surface(parts, R, at, k, n=60000):
    P, N = [], []; tot = []
    for v, f, *_ in parts.values(): T = v[f] * k; c = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); tot.append((T, c))
    T = np.concatenate([x[0] for x in tot]); c = np.concatenate([x[1] for x in tot]); a = np.linalg.norm(c, axis=1); g = np.random.default_rng(1); i = g.choice(len(T), n, p=a / a.sum()); u, w = g.random(n), g.random(n); s = np.sqrt(u)
    p = T[i, 0] * (1 - s)[:, None] + T[i, 1] * (s * (1 - w))[:, None] + T[i, 2] * (s * w)[:, None]; return p @ R.T + at, (c[i] / (a[i, None] + 1e-12)) @ R.T

def close(h, parts, R, at, k, most=(3,) * 5, least=(0,) * 5, give=.12):
    """each finger from open: stops the step before it is `give` into the thing"""
    P, N = surface(parts, R, at, k); tree = cKDTree(P); t = np.array(least, float)
    def deep(q): d, i = tree.query(q); s = ((q - P[i]) * N[i]).sum(1); return np.where((s < 0) & (d < 2.2), d, 0)
    for f in range(5):
        idx = np.where((h.f == f) & (h.mv > (2.2 if h.body == 'sl' else 1.6)))[0]; t0 = t.copy(); t0[f] = least[f]; idx = idx[deep(h.pose(t0)[idx]) < .05]; last = least[f]
        if len(idx) < 4: continue
        for x in np.arange(least[f], most[f] + 1e-6, .05):
            tt = t.copy(); tt[f] = x; q = h.pose(tt)[idx]
            if np.sort(deep(q))[-3:].mean() > give: break
            last = x
        t[f] = last
    p = h.pose(t); still = np.where(h.mv < 1.0)[0]; return t, float(np.sort(deep(p[still]))[-5:].mean())

def straight(n, parts):
    """some pieces were drawn leaning for their picture: stood straight"""
    def turned(R, c=(0, 0, 0)): c = np.array(c); return {k: ((v - c) @ R.T + c, f, uv, nn @ R.T) for k, (v, f, uv, nn) in parts.items()}
    if n == 'pad':
        v = np.concatenate([parts['pad_light'][0]]); u, s, w = np.linalg.svd(v - v.mean(0), full_matrices=False); a = w[2] * (1 if w[2][1] < 0 else -1); b = np.array([0, -1., 0]); x = np.cross(a, b); return turned(rot(x, np.degrees(np.arcsin(np.linalg.norm(x)))))
    return parts
_load = load
def load(n, drop=(), only=None): p = straight(n, _load(n)); return {k: v for k, v in p.items() if k not in drop and (not only or k in only)}

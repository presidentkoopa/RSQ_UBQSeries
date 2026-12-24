#!/usr/bin/env python3
"""THE HAND'S SIGNS (2026-12-24, his words: "look into ... bd22testv6 for the middle finger gesture"): two more poses on the end of a hand model that is made,
8 "bird" (the fist with the middle finger straight) and 9 "thumb" (the fist with the thumb up). No bake and no source model: every point of a finger is taken from
the pose that finger is in, out of the poses the file has (0 open, 3 fist, 4 point).      python3 tools/signs.py [--show out.png]"""
import collections, os, re, struct, sys
import numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
def sort(F, T):
    """0 the palm, 1 the thumb, 2 the first finger, 3 the middle one, 4 the other two: what moves between open and fist, by the finger it is on"""
    mv = lambda a, b: np.linalg.norm(F[a] - F[b], axis=1); of, pf = mv(0, 3), mv(4, 3)
    _, inv = np.unique(np.round(F[0], 3), axis=0, return_inverse=True); inv = inv.ravel(); n = inv.max() + 1; par = list(range(n)); mo = np.zeros(n, bool); mo[inv[of > .15]] = True
    def top(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for t in inv[T]:
        for a, b in ((0, 1), (1, 2)):
            if mo[t[a]] and mo[t[b]]: par[top(t[a])] = top(t[b])
    c = collections.defaultdict(list)
    for i in np.where(mo)[0]: c[top(i)].append(i)
    big = max(c.values(), key=len); kind = np.zeros(len(F[0]), int); inbig = np.isin(inv, big); kind[mo[inv] & ~inbig] = 1; ix = inbig & (pf > .1); kind[ix] = 2; ot = inbig & ~ix
    # the index too where it is near its knuckle: across the hand, the fingers are as wide as each other
    X = F[0]; m = X[ix].mean(0); _, _, V = np.linalg.svd(X[ix] - m); f = V[0]; g = X[ot].mean(0) - m; L = g - f * (g @ f); L /= np.linalg.norm(L); s = (X - m) @ L
    kind[ot] = np.where(s[ot] < .55, 2, np.where(s[ot] < 1.98, 3, 4)); return kind
def signs(path):
    d = open(path, 'rb').read(); nf, ntag, ns = struct.unpack('<3i', d[76:88]); ofr, otg, osf = struct.unpack('<3i', d[92:104]); assert ns == 1 and ntag == 0
    h = list(struct.unpack('<10i', d[osf + 68:osf + 108])); nv = h[3]; V = np.frombuffer(d, '<i2', nf * nv * 4, osf + h[8]).reshape(nf, nv, 4)[:8]; T = np.frombuffer(d, '<i4', h[4] * 3, osf + h[5]).reshape(-1, 3); F = V[:, :, :3] / 64.0
    k = sort(F, T); bird, thumb = V[3].copy(), V[3].copy(); bird[k == 3] = V[0][k == 3]
    # the thumb of an open hand lies forward: it is turned up about its own root, less the nearer the root
    X = F[0]; th = np.where(k == 1)[0]; pal = X[k == 0]; near = np.array([np.linalg.norm(pal - X[i], axis=1).min() for i in th]); q = X[th[near < .75]].mean(0); w = np.clip(np.linalg.norm(X[th] - q, axis=1) / 1.3, 0, 1); w = w * w * (3 - 2 * w)
    a = np.radians(76) * w; r = X[th] - q; r = np.c_[r[:, 0] * np.cos(a) - r[:, 2] * np.sin(a), r[:, 1] * (1 - .6 * w), r[:, 0] * np.sin(a) + r[:, 2] * np.cos(a)]
    thumb[th, :3] = np.round((q + r) * 64)
    V = np.concatenate([V, bird[None], thumb[None]]); n = len(V)
    fr = b''
    for i in range(n):
        q = V[i, :, :3] / 64.0; name = (['bird', 'thumb'][i - 8].encode() if i >= 8 else d[ofr + i * 56 + 40:ofr + i * 56 + 56]).ljust(16, b'\0')
        fr += struct.pack('<10f', *q.min(0), *q.max(0), 0, 0, 0, float(np.linalg.norm(q, axis=1).max())) + name
    sf = bytearray(d[osf:osf + h[8]]); h[1] = n; h[9] = h[8] + n * nv * 8; struct.pack_into('<10i', sf, 68, *h); sf += V.astype('<i2').tobytes()
    H = bytearray(d[:108]); ofr2 = 108; osf2 = ofr2 + len(fr); struct.pack_into('<i', H, 76, n); struct.pack_into('<4i', H, 92, ofr2, osf2, osf2, osf2 + len(sf))
    return bytes(H) + fr + bytes(sf), V[:, :, :3] / 64.0, T, k
def frames(t):
    """the hand's blocks of MODELDEF.txt with frames I and J, once"""
    return re.sub(r'(Model RSQAV_Hand[RL]\s*\{[^}]*?)(\tFrameIndex (\w{4}) H 0 7\n)(?!\tFrameIndex \w{4} I)', lambda m: m[1] + m[2] + '\tFrameIndex %s I 0 8\n\tFrameIndex %s J 0 9\n' % (m[3], m[3]), t)
if __name__ == '__main__':
    q = os.path.join(ROOT, 'MODELDEF.txt'); t = open(q).read(); u = frames(t); open(q, 'w', newline='\n').write(u); print('MODELDEF.txt', u.count(' I 0 8'), 'blocks with the signs')
    show = sys.argv[sys.argv.index('--show') + 1] if '--show' in sys.argv else None
    for s in 'rl':
        p = os.path.join(ROOT, 'models/rsqav/hand_%s.md3' % s); o, F, T, k = signs(p); open(p, 'wb').write(o); print(p, len(F), 'poses, points a finger', np.bincount(k))
        if show and s == 'r':
            import cv2
            im = np.full((420, 1500, 3), 40, np.uint8); C = np.array([(150, 150, 150), (60, 160, 255), (90, 220, 90), (60, 60, 240), (220, 150, 60)])
            for c, (fr, (x, y, z)) in enumerate([(8, ((0, 1, 0), (0, 0, 1), (-1, 0, 0))), (8, ((-1, 0, 0), (0, 0, 1), (0, -1, 0))), (9, ((0, 1, 0), (0, 0, 1), (-1, 0, 0))), (9, ((1, 0, 0), (0, 0, 1), (0, 1, 0))), (4, ((1, 0, 0), (0, 0, 1), (0, 1, 0)))]):
                q = F[fr] @ np.array([x, y, z], float).T; tri = q[T]; order = np.argsort(tri[:, :, 2].mean(1)); nn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-9)[:, None]
                for t in order: cv2.fillConvexPoly(im, np.int32(np.c_[150 + c * 300 + 34 * (tri[t, :, 0] + 0), 190 - 34 * (tri[t, :, 1] + 1)]), [int(v) for v in C[k[T[t]].max()] * (.45 + .55 * abs(nn[t, 2]))])
            cv2.imwrite(show, im)

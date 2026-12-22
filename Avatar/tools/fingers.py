#!/usr/bin/env python3
"""ONE HAND THAT BENDS: a body's own hand with bones in it, and every pose it has as a named clip of a few numbers.

    python3 Avatar/tools/fingers.py <body> <folder with rig.npz and clips.npz> [--repo <folder>]        after the baker and wrist.py

Forge 2's one hand (forge2/onehand.py, the owner 2026-12-22: "check with Forge2 it might have unified hand shit"), on the bodies' own hands. Until
then each pose was a frozen copy of the whole hand, and the fingers jumped from one to the next. Here the hand is stored once, and the engine moves the
fingers between two clips at the headset's own rate (Actor.SetAnimation, +DECOUPLEDANIMATIONS, a BaseFrame block in MODELDEF). It was thought that stock
QuestZDoom never bends an IQM: that was the headless test rig (forge2/robot/nestedmap.c says why and puts it right: preload it).

The mesh is the one the pack already draws ("hands" in tools/bodies/<body>.json, the first), thinned and closed by wrist.py; the weights come from the
baker's finer mesh (rig.npz) by the nearest point. clips.npz: "names" clip:frame, "rot" (n, 5, 3, 4) finger turns, "R" (n, 3, 3) and "t" (n, 3) where the hand
is on its controller, cm. The clip's first bone is the seat, so one model serves the gun hand, the other hand and the hand on the front of a gun.
Every pose is drawn again from the bones and compared with the frozen ones.
"""
import argparse, os, struct, sys
import numpy as np
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mesh, port
F5 = ['thumb', 'index', 'middle', 'ring', 'pinky']; BONES = ['seat', 'palm'] + ['%s%d' % (f, k + 1) for f in F5 for k in range(3)]; PARENT = [-1, 0] + [1 if k == 0 else 1 + 3 * i + k for i in range(5) for k in range(3)]


def mat(q): x, y, z, w = np.asarray(q, float) / np.linalg.norm(q); return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
def quat(m):
    t = np.trace(m); q = np.array([m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], 1 + t]); d = np.diag(m)
    if t < 0:
        i = int(np.argmax(d)); j, k = (i + 1) % 3, (i + 2) % 3; q = np.zeros(4); q[i] = 1 + d[i] - d[j] - d[k]; q[j] = m[j, i] + m[i, j]; q[k] = m[k, i] + m[i, k]; q[3] = m[k, j] - m[j, k]
    return q / np.linalg.norm(q)


class Rig:
    def __init__(s, path):
        z = np.load(path, allow_pickle=True); bn = list(z['bones']); s.V, s.N, s.piv, s.FR = z['v'], z['n'], z['piv'], z['frame']; W = z['w']; s.W = np.zeros((len(s.V), 17)); c = [bn.index(n) for ch in z['chain'] for n in ch]
        s.W[:, 2:] = W[:, c]; s.W[:, 1] = 1 - s.W[:, 2:].sum(1); s.W = np.clip(s.W, 0, None); s.W /= s.W.sum(1, keepdims=True)
        at = [np.zeros(3), np.zeros(3)] + [s.piv[i][k] for i in range(5) for k in range(3)]; s.rest = np.array(at); s.off = np.array([a - (at[p] if p >= 0 else 0) for a, p in zip(at, PARENT)])
    def turn(s, i, k, q): return s.FR[i][k] @ mat(q) @ s.FR[i][k].T
    def bones(s, rot):
        """(17, 3, 3), (17, 3): where each bone is, in the hand's own space"""
        R, c = [np.eye(3)] * 2, [np.zeros(3)] * 2
        for b in range(2, 17):
            p = PARENT[b]; i, k = divmod(b - 2, 3); c.append(c[p] + R[p] @ s.off[b]); R.append(R[p] @ s.turn(i, k, rot[i][k]))
        return np.array(R), np.array(c)
    def skin(s, v, W, rot):
        R, c = s.bones(rot); return np.einsum('vb,bij,vbj->vi', W, R, v[:, None] - s.rest) + W @ c
    def rows(s, rot, R, t):                                                 # a frame of the file: (place, turn) a bone, from its parent
        return np.array([np.r_[t, quat(R)]] + [np.r_[s.off[1], 0, 0, 0, 1]] + [np.r_[s.off[b], quat(s.turn(*divmod(b - 2, 3), rot[(b - 2) // 3][(b - 2) % 3]))] for b in range(2, 17)])


def iqm(path, name, v, n, uv, tris, W, off, clips, rate=35.0):
    """clips: {name: [rows, ...]}"""
    i = np.argsort(-W, 1)[:, :4]; q = np.take_along_axis(W, i, 1); q = q / q.sum(1, keepdims=True); b = np.floor(q * 255).astype(int); b[:, 0] += 255 - b.sum(1); text, at = bytearray(b'\0'), {}
    def s(x):
        if x not in at: at[x] = len(text); text.extend(x.encode() + b'\0')
        return at[x]
    meshes = struct.pack('<6I', s(name), s(name), 0, len(v), 0, len(tris)); joints = b''.join(struct.pack('<Ii10f', s(x), p, *o, 0, 0, 0, 1, 1, 1, 1) for x, p, o in zip(BONES, PARENT, off)); F, anims = [], b''
    for c, fr in clips.items(): anims += struct.pack('<3IfI', s(c), len(F), len(fr), rate, 0); F += fr
    F = np.array(F, float)
    for k in range(1, len(F)): far = (F[k, :, 3:] * F[k - 1, :, 3:]).sum(-1) < 0; F[k, far, 3:] *= -1        # the near way round
    lo, span = F.min(0), np.ptp(F, 0); poses, live = b'', []
    for b_, p in enumerate(PARENT): m = sum(1 << k for k in range(7) if span[b_, k] > 1e-7); live += [(b_, k) for k in range(7) if m >> k & 1]; poses += struct.pack('<iI20f', p, m, *lo[b_], 1, 1, 1, *(span[b_] / 65535), 0, 0, 0)
    frames = np.stack([np.round((F[:, x, k] - lo[x, k]) / span[x, k] * 65535) for x, k in live], 1).astype('<u2').tobytes(); tan = np.cross(n, (0, 0, 1.0)); tan = np.c_[tan / np.maximum(np.linalg.norm(tan, axis=1, keepdims=True), 1e-6), np.ones(len(n))]
    arrays = [(0, 7, 3, v.astype('<f4')), (1, 7, 2, uv.astype('<f4')), (2, 7, 3, n.astype('<f4')), (3, 7, 4, tan.astype('<f4')), (4, 1, 4, i.astype('u1')), (5, 1, 4, b.astype('u1'))]; bounds = np.tile(np.r_[v.min(0) - 60, v.max(0) + 60, 90, 90], (len(F), 1)).astype('<f4').tobytes()
    while len(text) % 4: text.append(0)
    head, body, o = {}, b'', 16 + 27 * 4
    def put(k, d): nonlocal body; body += b'\0' * (-len(body) % 4); head[k] = o + len(body); body += d
    put('text', bytes(text)), put('meshes', meshes); head['va'] = o + len(body); a0, data, va = head['va'] + 20 * len(arrays), b'', b''
    for kind, fmt, size, a in arrays: va += struct.pack('<5I', kind, 0, fmt, size, a0 + len(data)); data += a.tobytes()
    put('va', va + data), put('tris', np.asarray(tris).astype('<u4').tobytes()), put('joints', joints), put('poses', poses), put('anims', anims), put('frames', frames), put('bounds', bounds)
    h = [2, o + len(body), 0, len(text), head['text'], 1, head['meshes'], len(arrays), len(v), head['va'], len(tris), head['tris'], 0, 17, head['joints'], 17, head['poses'], len(clips), head['anims'], len(F), len(live), head['frames'], head['bounds'], 0, 0, 0, 0]
    open(path, 'wb').write(b'INTERQUAKEMODEL\0' + struct.pack('<27I', *h) + body); return o + len(body)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); ap.add_argument('body'); ap.add_argument('rig'); ap.add_argument('--repo'); a = ap.parse_args()
    c = port.load(a.body); top = port.root(c, a.repo); g = Rig(os.path.join(a.rig, 'rig.npz')); z = np.load(os.path.join(a.rig, 'clips.npz'), allow_pickle=True); names = [str(n) for n in z['names']]; rot, R, t = z['rot'], z['R'], z['t']
    src = next(iter(c['hands'])); s = mesh.join(mesh.read(os.path.join(top, src)), 'hand'); n0 = int(z['first'])                      # the first frames of clips.npz are that model's, in order
    P = (s['pos'][0] - t[n0]) @ R[n0]; fine = g.skin(g.V, g.W, rot[n0]); d, i = cKDTree(fine).query(P); W = g.W[i]
    Rb, cb = g.bones(rot[n0]); A = np.einsum('vb,bij->vij', W, Rb); D = W @ cb - np.einsum('vb,bij,bj->vi', W, Rb, g.rest); v = np.linalg.solve(A, (P - D)[..., None])[..., 0]; n = np.linalg.solve(A, (s['nrm'][0] @ R[n0])[..., None])[..., 0]; n /= np.linalg.norm(n, axis=1, keepdims=True)
    worst = [];
    for f in range(len(s['pos'])): e = np.linalg.norm(g.skin(v, W, rot[n0 + f]) @ R[n0 + f].T + t[n0 + f] - s['pos'][f], axis=1); worst.append((e.max(), np.percentile(e, 99), names[n0 + f]))
    clips = {}
    for k, nm in enumerate(names): cl, _ = nm.rsplit(':', 1); clips.setdefault(cl, []).append(g.rows(rot[k], R[k], t[k]))
    dst = os.path.join(top, os.path.dirname(src), c.get('fingers', os.path.basename(src)[:-4] + 's') + '.iqm'); size = iqm(dst, 'hand', v, n, s['uv'], s['tris'], W, g.off, clips); worst.sort(reverse=True)
    print('%s: %s, %d triangles, %d clips, %d poses, %d KB. Against the frozen hands: 99 of 100 points within %.2f cm, the worst %.2f cm (%s)' % (a.body, os.path.basename(dst), len(s['tris']), len(clips), len(names), size // 1024, max(w[1] for w in worst), worst[0][0], worst[0][2]))

if __name__ == '__main__': main()

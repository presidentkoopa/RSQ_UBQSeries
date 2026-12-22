#!/usr/bin/env python3
"""BD22 VR Reloaded's hands, read back out of its models as data:
       python3 tools/bd22_solve.py <RSQ_BD_VR_Reloaded checkout> <Forge2 checkout> [the Avatar folder]

BD22 VR Reloaded draws the FBX hand as models: 36 of them, each frame the hand in one pose, sitting where one gun wants
it. Every frame is the same 1,937 points as Forge2's boned copy of that hand (hand/hand_fbx_A.iqm), in another order;
the texture coordinates pair them up exactly. So each frame can be solved: where the palm is, and how far each of the
fifteen finger joints is turned. This writes bd22/frames.json:

    scale       BD22's model units a centimetre of Forge2's hand
    models      <model name>: left (a left hand: solved as its mirror image), frames: [ {name, M, rot, err_mm} ]
                M    3 x 4, Forge2's hand space (cm: x wrist to middle knuckle, y out of the palm, z little finger to
                     index, the middle knuckle at 0) -> the model's own space
                rot  fifteen turns (thumb, index, middle, ring, pinky; three joints each), x y z w, each from the open
                     hand in its joint's own frame: what a 'rot' line holds (tools/fbx_poses.py)
                wrist, cuff   where the wrist joint is and how the cuff is turned (the wrist bends), in hand space
                err_mm  how far the worst point of the frame is from the hand rebuilt out of M and rot

tools/bake.py reads it and writes this body's own hand in every one of those poses and places (bd22/pk3).
Nothing of BD22 or of the FBX hand is copied: only the numbers above."""
import os, sys, json, glob, struct, math
import numpy as np
from scipy.spatial import cKDTree
if len(sys.argv) < 3: sys.exit(__doc__)
BD, F2 = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
OUT = os.path.abspath(sys.argv[3]) if len(sys.argv) > 3 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
sys.path.insert(0, F2); sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forge2 import hand as H
from md3io import read_md3

q = H._Iqm(H.SKELETON)
d = open(H.SKELETON, 'rb').read(); h = struct.unpack_from('<27I', d, 16)
for i in range(h[7]):
    t, _, _, _, o = struct.unpack_from('<5I', d, h[9] + 20 * i)
    if t == 1: quv = np.frombuffer(d, '<f4', h[8] * 2, o).reshape(-1, 2)
J = {n: i for i, (n, _, _) in enumerate(q.joints)}
hand = H.Hand(H.SKELETON)
Wo = q.world(1)                                             # the open hand (the frame Forge2's Hand opens on)
k = H.LENGTH / np.linalg.norm(Wo[J['MIDDLE_F_UP_TOP_joint']][:3, 3] - Wo[J['Root_joint']][:3, 3])
basis, home = hand.basis, Wo[J['MIDDLE_F_BASE_joint']][:3, 3] * k
open_cm = q.skinned(1) * k                                   # every point of the open hand, cm, in the file's own axes
w = q.bw / np.maximum(q.bw.sum(1, keepdims=True), 1e-9)
WB = np.zeros((len(q.pos), len(q.joints)))
for c in range(4): np.add.at(WB, (np.arange(len(q.pos)), q.bi[:, c]), w[:, c])
ROOT, PALM = J['Root_joint'], J['HANDPALM_joint']          # the cuff and the palm: the wrist bends between them
CH = [[J['%s_%s_joint' % (fb, s)] for s in H.SEGS] + [J['%s_UP_TOP_joint' % fb]] for _, fb in H.FINGERS]
for c in CH: WB[:, c[2]] += WB[:, c[3]]; WB[:, c[3]] = 0   # a fingertip rides its last bone
BONES = [ROOT, PALM] + [c[j] for c in CH for j in range(3)]
PIV = {b: Wo[b][:3, 3] * k for b in range(len(q.joints))}
SURE = np.ones(len(q.pos), bool)

def kabsch(A, B, wt, scale=False):
    wt = wt / wt.sum(); ca, cb = wt @ A, wt @ B
    Hm = ((A - ca) * wt[:, None]).T @ (B - cb)
    U, S, Vt = np.linalg.svd(Hm); dd = np.sign(np.linalg.det(Vt.T @ U.T))
    R = Vt.T @ np.diag([1, 1, dd]) @ U.T
    s = (S * [1, 1, dd]).sum() / (wt @ ((A - ca) ** 2).sum(1)) if scale else 1.0
    return R, s, cb - s * R @ ca

def quat(m):
    return np.array(H._mat_quat(m), float)

def rebuild(A, Tr):
    """The open hand with its finger joints turned by A (each bone's whole turn from the open hand, about its own pivot:
    the bones do not stretch), as the baker will pose a hand. The cuff keeps the fit it was given."""
    out = np.zeros_like(open_cm); pos = {}
    out += WB[:, PALM:PALM + 1] * open_cm + WB[:, ROOT:ROOT + 1] * (open_cm @ Tr[0].T + Tr[1])
    for c in CH:
        for j in range(3):
            b = c[j]
            pos[b] = PIV[b] if j == 0 else pos[c[j - 1]] + A[c[j - 1]] @ (PIV[b] - PIV[c[j - 1]])
            out += WB[:, b:b + 1] * ((open_cm - PIV[b]) @ A[b].T + pos[b])
    return out

def solve(P):
    """One frame (a RIGHT hand's points, the model's own units) -> M, rot, err."""
    m = (WB[:, PALM] > 0.9) & SURE
    Rp, s, t = kabsch(open_cm[m], P[m], np.ones(m.sum()), True)
    Q = (P - t) @ Rp / s                                     # the frame, in the open hand's own place and size
    T = {b: (np.eye(3), np.zeros(3)) for b in BONES}
    for it in range(8):                                      # each bone in turn, against what the others leave over
        for b in BONES:
            if b == PALM: continue
            rest = Q - sum(WB[:, c:c + 1] * (open_cm @ T[c][0].T + T[c][1]) for c in BONES if c != b)
            ok = (WB[:, b] > 0.15) & SURE
            Rb, _, tb = kabsch(open_cm[ok], rest[ok] / WB[ok, b:b + 1], WB[ok, b] ** 2)
            T[b] = (Rb, tb)
    A = {b: T[b][0] for b in BONES}
    rot = []
    for c, (fn, _) in zip(CH, H.FINGERS):
        prev = np.eye(3)
        for j in range(3):
            Tj = basis @ (prev.T @ A[c[j]]) @ basis.T       # this joint's own turn, in hand space with the hand open
            F = hand.frame[(fn, j)]
            rot.append(quat(F.T @ Tj @ F)); prev = A[c[j]]
    err = np.linalg.norm(rebuild(A, T[ROOT]) - Q, axis=1)[SURE].max() * 10
    slack = max(np.linalg.norm(T[c[j]][0] @ PIV[c[j]] + T[c[j]][1] - (T[c[j - 1] if j else PALM][0] @ PIV[c[j]] + T[c[j - 1] if j else PALM][1])) for c in CH for j in range(3)) * 10
    M = np.c_[s * Rp @ basis.T, s * Rp @ home + t]
    wrist = (T[ROOT][0] @ PIV[ROOT] + T[ROOT][1])
    return M, rot, err, s, slack, (basis @ (wrist - home)), (basis @ T[ROOT][0] @ basis.T)

mdir = os.path.join(BD, 'src/models/rsq/fbx')
res, scales, worst, worst_slack = {}, [], (0, ''), 0.0
for f in sorted(glob.glob(mdir + '/fbx_*.md3')):
    name = os.path.basename(f)[:-4]; r = read_md3(f)
    assert len(r['uv']) == len(quv), name
    dd, order = cKDTree(r['uv']).query(quv)                               # the model's point for each of the file's points
    assert dd.max() < 1e-5, name
    # a few points share their place on the texture with another point: which is which cannot be told, so they are left out
    cnt = np.array([len(x) for x in cKDTree(quv).query_ball_point(quv, 1e-5)])
    SURE[:] = cnt == 1; twins = int((cnt > 1).sum())
    left = name.endswith('_L'); fr = []
    for n, P in enumerate(r['pos']):
        P = P[order] * ([1, -1, 1] if left else [1, 1, 1])
        M, rot, err, s, slack, wrist, cuff = solve(P)
        worst_slack = max(worst_slack, slack)
        scales.append(s); worst = max(worst, (err, '%s frame %d' % (name, n)))
        fr.append(dict(name=r['frames'][n], M=[[round(float(x), 5) for x in row] for row in M], rot=[[round(float(x), 6) for x in qq] for qq in rot], wrist=[round(float(x), 3) for x in wrist], cuff=[round(float(x), 6) for x in quat(cuff)], err_mm=round(float(err), 2)))
    res[name] = dict(left=left, frames=fr)
    print('%-36s %2d frames  worst %.2f mm  %s' % (name, len(fr), max(x['err_mm'] for x in fr), 'left hand' if left else ''))
os.makedirs(os.path.join(OUT, 'bd22'), exist_ok=True)
ver = open(os.path.join(BD, 'VERSION')).read().strip() if os.path.exists(os.path.join(BD, 'VERSION')) else '?'
json.dump(dict(source='RSQ_BD_VR_Reloaded %s (%s), solved on Forge2 %s' % (ver, os.popen('git -C "%s" rev-parse --short HEAD' % BD).read().strip(), os.popen('git -C "%s" rev-parse --short HEAD' % F2).read().strip()),
               scale=round(float(np.mean(scales)), 5), models=res), open(os.path.join(OUT, 'bd22', 'frames.json'), 'w'), separators=(',', ':'))
print('%d models, %d frames; a centimetre of the hand is %.4f model units (%.4f to %.4f); worst frame %.2f mm (%s); joints come apart by at most %.2f mm; %d twinned points' % (len(res), sum(len(m['frames']) for m in res.values()), np.mean(scales), min(scales), max(scales), worst[0], worst[1], worst_slack, twins))

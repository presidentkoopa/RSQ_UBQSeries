#!/usr/bin/env python3
"""RSQ_Avatar's hands: Forge2's hand, the FBX hand every Forge2 weapon set is held in.

    $F2PY tools/bake_hands.py <Forge2 checkout> [the Avatar folder]        ($F2PY: Blender's Python, from Forge2's setup.sh)

ONE HAND, EVERYWHERE (owner 2026-12-21: "it's the same hand ... the fbx thing"). The body this mod is cut from has
its own gauntlet hands, on its own finger bones, half as long again as the FBX hand's. A grip Forge2 solves would not
fit them. So the Avatar wears Forge2's hand instead: the same skeleton (hand/hand_fbx_A.iqm, out of RS_Avatar), the
same game mesh (hand/game_hand.npz), the same black fingerless glove, posed by the same code (GameHand.pose) and painted
by the same code (forge2/bake.py). Anything Forge2 solves for this hand fits these hands with nothing converted.

SEATED AS FORGE2 SEATS IT. The pieces are written in the CONTROLLER's own frame, in centimetres (x along the aim, y left,
z up), with Forge2's own seat (gun.py HAND, GRIP, HOLD: "the RSQ saber's seat, the same for every weapon"), exactly as
its sets write their free hand. So the handler draws a hand at the controller with the controller's angles and no
offsets, and it is where a Forge2 set would have drawn it.

Writes  models/rsqav/hand_r.md3, hand_l.md3 (five frames: open, relax, grip, fist, point; the left is the right mirrored),
        models/rsqav/rsqav_hand.png (1024), and tools/hands.json (the wrist, the seat, the cull spheres) for tools/bake.py.
The glove's cuff is left out: the body's forearm armour ends over the wrist and covers where it would be.
"""
import json, os, sys
import numpy as np

if len(sys.argv) < 2: sys.exit('usage: bake_hands.py <Forge2 checkout> [the Avatar folder]')
F2 = os.path.abspath(sys.argv[1])
OUT = os.path.abspath(sys.argv[2]) if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
sys.path.insert(0, F2)
from forge2 import hand as H, gamehand, bake as paint, mesh, gun      # noqa: E402

MDIR = os.path.join(OUT, 'models', 'rsqav')
SKIN = 'rsqav_hand.png'
BEND = 24.0            # degrees the forearm stub turns at the wrist, as Forge2's free hands have it
STUB = 2.0             # cm of forearm kept behind the wrist; the rest is inside the body's forearm armour

hand = H.Hand(H.SKELETON)
gh = gamehand.GameHand(hand, style='glove')
TH = lambda c, o: H.THUMB.index((c, o))
# open and grip are Forge2's own free-hand poses (gun.py free_hands), so an empty hand looks the same in its sets and here
POSES = [
    ('open',  dict(thumb=(0, 0, 0, TH(0, 0)), index=(0, 0, 0), middle=(0, 0, 0), ring=(0, 0, 0), pinky=(0, 0, 0))),
    ('relax', dict(thumb=(5, 5, 5, TH(15, 10)), index=(7, 9, 7), middle=(9, 12, 8), ring=(11, 13, 9), pinky=(11, 12, 9))),
    ('grip',  dict(thumb=(18, 20, 16, TH(30, 0)), index=(32, 34, 30), middle=(34, 36, 32), ring=(35, 37, 33), pinky=(35, 37, 33))),
    ('fist',  dict(thumb=(30, 34, 30, TH(45, 0)), index=(41, 41, 41), middle=(41, 41, 41), ring=(41, 41, 41), pinky=(41, 41, 41))),
    ('point', dict(thumb=(30, 34, 30, TH(45, 0)), index=(2, 3, 2), middle=(41, 41, 41), ring=(41, 41, 41), pinky=(41, 41, 41))),
]
HAND, OFF = gun.HAND, gun.GRIP - gun.HAND @ gun.HOLD          # hand space -> the controller's frame, as gun.py free_hands
P = [gh.pose(c, BEND) for _, c in POSES]
name, v0, _, uv, tris = P[0][0]
assert name == 'hand'
# the forearm stub, cut: a triangle wholly behind the wrist line goes
keep = ~(gamehand.bend_wrist(gh.v.astype(float), 0.0)[tris][:, :, 0] < gamehand.WRIST - STUB).all(1)
tris = tris[keep]
used = np.unique(tris); remap = -np.ones(len(v0), int); remap[used] = np.arange(len(used))
tris = remap[tris]
V = np.array([p[0][1][used] @ HAND.T + OFF for p in P])       # [frames, n, 3], cm, the controller's frame
N = np.array([p[0][2][used] @ HAND.T for p in P])
UV = np.asarray(uv)[used]
os.makedirs(MDIR, exist_ok=True)
MIR = gun.MIR
nt = mesh.write_md3_tris(os.path.join(MDIR, 'hand_r.md3'), [('hand', V, N, UV, tris)], SKIN)
mesh.write_md3_tris(os.path.join(MDIR, 'hand_l.md3'), [('hand', V * MIR, N * MIR, UV, tris[:, ::-1])], SKIN)
print('hand: %d verts, %d triangles, %d frames' % (len(used), nt, len(POSES)))

# the wrist: the middle of the hand's own cross-section where Forge2 bends it
rest = gamehand.bend_wrist(gh.v.astype(float), 0.0)
ring = rest[np.abs(rest[:, 0] - gamehand.WRIST) < 0.6]
wrist_hand = np.array([gamehand.WRIST, (ring[:, 1].min() + ring[:, 1].max()) / 2, (ring[:, 2].min() + ring[:, 2].max()) / 2])
wrist = HAND @ wrist_hand + OFF

# the picture: Forge2's own paint, lit once in the relaxed pose with nothing in the hand
tmp = os.path.join(MDIR, SKIN)
paint.run([paint.Job(P[1], [], tuple(HAND.T @ np.array([-.25, 0, 1.0])), tmp)], gh)

# cull spheres (tools/bake.py spheres_of's rule, one sphere): every frame's vertices
allv = V.reshape(-1, 3); mid = (allv.min(0) + allv.max(0)) / 2
json.dump(dict(poses=[n for n, _ in POSES], triangles=int(nt), hand_to_controller=HAND.tolist(), offset=OFF.tolist(),
               wrist_r=wrist.tolist(), wrist_l=(wrist * MIR).tolist(),
               sphere_r=[*mid.tolist(), float(np.linalg.norm(allv - mid, axis=1).max())],
               sphere_l=[*(mid * MIR).tolist(), float(np.linalg.norm(allv - mid, axis=1).max())],
               forge2=os.popen('git -C "%s" rev-parse --short HEAD' % F2).read().strip()),
          open(os.path.join(OUT, 'tools', 'hands.json'), 'w'), indent=1)
print('wrist in the controller frame, cm:', np.round(wrist, 2), ' wrote', SKIN, 'and tools/hands.json')

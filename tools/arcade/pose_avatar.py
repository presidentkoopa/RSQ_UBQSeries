#!/usr/bin/env python3
# RSQ_ArcadeSystems -- THE TITLE SCREEN'S MARINE: RSQ Avatar's own rigid pieces (branch rsq-avatar, Avatar/models/rsqav),
# posed once here and written as one model with the Silvergun in his hand (owner 2026-12-21: "titlemap always shows
# our avatar, no matter what"; 19:56 "pick a body whatever": RSQ Avatar as it is). The title carries its own copy so
# he is there whether or not RSQ Avatar is loaded.
#
#   pose_avatar.py <Avatar folder> <rev_vr.md3> <out folder>
# writes <out>/marine.md3 (one surface a piece, all on rsqav.png) and <out>/gun.md3 (the Silvergun: BD Reloaded's
# Moonlight mesh). 8 frames: a slow breath, the chest, arms and gun riding it.
#
# The pieces' rules (Avatar/README.md): a limb piece's origin is its nearer joint and its bone runs down -Z; a hand's
# origin is the grip, fingers along +X; torso, collar and head share the neck as origin. MD3 axes: X forward, Y left, Z up.
import json, math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bake_marine as bm

def ry(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def rx(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])

def main():
    av, gunfile, out = sys.argv[1:4]
    sys.path.insert(0, os.path.join(av, 'tools'))
    import md3io
    C = json.load(open(os.path.join(av, 'tools', 'consts.json')))
    v = lambda k: np.array(C[k], float)
    HAND = {n: i for i, n in enumerate(C['hand_poses'])}
    neck = np.array([0, 0, -C['foot_rest_r'][2] + C['ankle_r']])
    I = np.eye(3)
    NF = 8
    frames, surfaces, hands = [], [], []
    for f in range(NF):
        b = math.sin(2 * math.pi * f / NF)
        up = np.array([0, 0, 0.22 * b])                         # the breath
        place = []                                              # (piece, frame of the piece, R, T)
        for p in ('torso', 'collar', 'head'):
            place.append((p, 0, I, neck + up))
        for s in ('r', 'l'):
            hip = neck + v('hip_' + s)
            place.append(('thigh_' + s, 0, I, hip))
            place.append(('shin_' + s, 0, I, hip - [0, 0, C['leg_l1_' + s]]))
            place.append(('foot_' + s, 0, I, hip - [0, 0, C['leg_l1_' + s] + C['leg_l2_' + s]]))
        # the gun arm: the Silvergun raised beside his head, muzzle up (owner 2026-12-21 20:24: a close shot of him
        # facing forward, so the gun is held where a front view shows it whole)
        sh = neck + up + v('shoulder_r')
        A = rx(-10) @ ry(-25)
        el = sh + (A @ np.array([0, 0, -1.0])) * C['arm_l1_r']
        A2 = ry(-160 + 1.5 * b)
        wr = el + (A2 @ np.array([0, 0, -1.0])) * C['arm_l2_r']
        H = ry(-70 + 1.5 * b)
        grip = wr - H @ v('wrist_r')
        place += [('uarm_r', 0, A, sh), ('farm_r', 0, A2, el), ('hand_r', HAND['grip'], H, grip)]
        hands.append((grip, H @ np.array([1.0, 0, 0])))
        # the other arm: down at his side, a little out and bent, the hand relaxed
        sh = neck + up + v('shoulder_l')
        A1 = rx(-7); d1 = A1 @ np.array([0, 0, -1.0]); el = sh + d1 * C['arm_l1_l']
        A2 = rx(-7) @ ry(-14); d2 = A2 @ np.array([0, 0, -1.0]); wr = el + d2 * C['arm_l2_l']
        H = A2 @ ry(90)
        place += [('uarm_l', 0, A1, sh), ('farm_l', 0, A2, el), ('hand_l', HAND['relax'], H, wr - H @ v('wrist_l'))]
        P, N, base = [], [], 0
        for name, fr, R, T in place:
            m = md3io.read_md3(os.path.join(av, 'models', 'rsqav', name + '.md3'))
            P.append(m['pos'][fr] @ R.T + T); N.append(m['nrm'][fr] @ R.T)
            if f == 0:
                surfaces.append((name, np.arange(base, base + len(m['uv'])), m['tris'], m['uv']))
            base += len(m['uv'])
        frames.append((np.concatenate(P), np.concatenate(N)))
    os.makedirs(out, exist_ok=True)
    bm.write_md3(os.path.join(out, 'marine.md3'), 'marine', frames, surfaces)
    gf, gs = bm.gun_frames(bm.read_md3(gunfile), hands)
    bm.write_md3(os.path.join(out, 'gun.md3'), 'gun', gf, gs)
    print('marine', len(surfaces), 'pieces', sum(len(s[2]) for s in surfaces), 'tris; gun', sum(len(s[2]) for s in gs), 'tris; height', round(float(frames[0][0][:, 2].max()), 1))

main()

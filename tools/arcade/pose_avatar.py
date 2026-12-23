#!/usr/bin/env python3
# RSQ_ArcadeSystems -- THE TITLE SCREEN'S MARINE: RSQ Avatar's own rigid pieces (branch rsq-avatar, Avatar/models/rsqav),
# posed once here and written as one model (owner 2026-12-21: "titlemap always shows
# our avatar, no matter what"; 19:56 "pick a body whatever": RSQ Avatar as it is). The title carries its own copy so
# he is there whether or not RSQ Avatar is loaded.
#
#   pose_avatar.py <Avatar folder> <out folder> [low]      low: head bowed, arms hanging, as marinelow.md3
# writes <out>/marine.md3 (one surface a piece, all on rsqav.png). 8 frames: a slow breath, the chest and arms riding it.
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

# these limb pieces are cut facing the other way round their bone (seen beside their twins, 2026-12-22): without this his
# right shoulder pad and his left knee face backward
TURN = 'uarm_r farm_r thigh_l shin_l'.split()

def main():
    av, out = sys.argv[1:3]
    dg = len(sys.argv) > 4 and sys.argv[4] == 'dg'          # the other marine, Doomguy (the ghost over the stone, stone.zs)
    low = len(sys.argv) > 3 and sys.argv[3] == 'low'        # GAME OVER's (owner 2026-12-22 09:16: "our Avatar standing looking solemn")
    sys.path.insert(0, os.path.join(av, 'tools'))
    import md3io
    C = json.load(open(os.path.join(av, 'tools', 'consts_doomguy.json' if dg else 'consts.json')))
    v = lambda k: np.array(C[k], float)
    HAND = {n: i for i, n in enumerate(C['hand_poses'])}
    neck = np.array([0, 0, -C['foot_rest_r'][2] + C['ankle_r']])
    I = np.eye(3)
    NF = 6 if low else 8
    frames, surfaces = [], []
    for f in range(NF):
        b = math.sin(2 * math.pi * f / NF)
        up = np.array([0, 0, 0.22 * b])                         # the breath
        place = []                                              # (piece, frame of the piece, R, T)
        for p in ('torso', 'collar', 'head'):
            bow = {'torso': 0, 'collar': 5, 'head': 27}[p] if low else 0     # the head goes down, the shoulders with it
            drop = np.array([1.1, 0, -0.9]) if low and p == 'head' else 0
            place.append((p, 0, ry(bow), neck + up + drop))
        for s in ('r', 'l'):
            hip = neck + v('hip_' + s)
            place.append(('thigh_' + s, 0, I, hip))
            place.append(('shin_' + s, 0, I, hip - [0, 0, C['leg_l1_' + s]]))
            place.append(('foot_' + s, 0, I, hip - [0, 0, C['leg_l1_' + s] + C['leg_l2_' + s]]))
        # no gun (owner 2026-12-21 20:31: "drop the gun, just make him look dignified"): both arms down at his sides,
        # a little bent, hands relaxed; he stands straight and square to the camera
        sh = neck + up + v('shoulder_r')
        if low: sh = sh + [0.8, 0, -1.0]
        out_, bend = (5, -7) if low else (9, -14)
        A1 = rx(-out_); el = sh + (A1 @ np.array([0, 0, -1.0])) * C['arm_l1_r']
        A2 = rx(-out_) @ ry(bend); wr = el + (A2 @ np.array([0, 0, -1.0])) * C['arm_l2_r']
        H = A2 @ ry(90)
        place += [('uarm_r', 0, A1, sh), ('farm_r', 0, A2, el), ('hand_r', HAND['relax'], H, wr - H @ v('wrist_r'))]
        # the other arm: down at his side, a little out and bent, the hand relaxed
        sh = neck + up + v('shoulder_l')
        if low: sh = sh + [0.8, 0, -1.0]
        A1 = rx(out_); d1 = A1 @ np.array([0, 0, -1.0]); el = sh + d1 * C['arm_l1_l']
        A2 = rx(out_) @ ry(bend); d2 = A2 @ np.array([0, 0, -1.0]); wr = el + d2 * C['arm_l2_l']
        H = A2 @ ry(90)
        place += [('uarm_l', 0, A1, sh), ('farm_l', 0, A2, el), ('hand_l', HAND['relax'], H, wr - H @ v('wrist_l'))]
        P, N, base = [], [], 0
        for name, fr, R, T in place:
            if name in TURN: R = R @ rz(180)
            m = md3io.read_md3(os.path.join(av, 'models', 'rsqavdg' if dg else 'rsqav', name + '.md3'))
            P.append(m['pos'][fr] @ R.T + T); N.append(m['nrm'][fr] @ R.T)
            if f == 0:
                surfaces.append((name, np.arange(base, base + len(m['uv'])), m['tris'], m['uv']))
            base += len(m['uv'])
        frames.append((np.concatenate(P), np.concatenate(N)))
    os.makedirs(out, exist_ok=True)
    bm.write_md3(os.path.join(out, 'marinelowdg.md3' if low and dg else 'marinelow.md3' if low else 'marine.md3'), 'marine', frames, surfaces)
    print('marine', len(surfaces), 'pieces', sum(len(x[2]) for x in surfaces), 'tris; height', round(float(frames[0][0][:, 2].max()), 1))

main()

#!/usr/bin/env python3
"""How much the view cull gives away. For the standing body it finds, piece by piece, the head pitch at which any real
vertex first comes inside a view cone, and the pitch at which the handler's sphere test (zscript/rsqav/consts.zs SPH,
the same numbers in tools/consts.json) starts drawing the piece. The sphere test must never start later than the mesh
does (that would hide something in view); how much earlier it starts is what the spheres cost.

    python3 tools/cull_check.py          prints the table; exits 1 if any piece would be hidden while in view
"""
import json, math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import md3io
C = json.load(open(os.path.join(HERE, 'consts.json')))
BACK = 2.46                                      # rsqav_torso_back's default, 6 cm, in model units
eye = np.array(C['eye']) + (BACK, 0, 0)          # the eye, in the torso's space (origin the neck)
def verts(pn): return md3io.read_md3(os.path.join(HERE, '..', 'models', 'rsqav', pn + '.md3'))['pos']
def first(pts, rad, H, turn=180):
    """the lowest head pitch (degrees down) at which a point of pts (each with its radius) is inside the cone, over head yaws up to `turn` off the body"""
    d = pts - eye; l = np.linalg.norm(d, axis=1)
    best = 999
    for yaw in range(-turn, turn + 1, 5):
        for pitch in range(-60, 91):
            a = np.array([math.cos(math.radians(pitch)) * math.cos(math.radians(yaw)), math.cos(math.radians(pitch)) * math.sin(math.radians(yaw)), -math.sin(math.radians(pitch))])
            ang = np.degrees(np.arccos(np.clip(d @ a / l, -1, 1))) - np.degrees(np.arcsin(np.minimum(1, rad / l)))
            if (ang < H).any():
                best = min(best, pitch); break
    return best
bad = 0
place = {'torso': np.zeros(3)}
for s in 'rl':
    hip = np.array(C['hip_' + s]); knee = hip + (0, 0, -C['leg_l1_' + s]); ankle = knee + (0, 0, -C['leg_l2_' + s])
    place['thigh_' + s], place['shin_' + s], place['foot_' + s] = hip, knee, ankle
print('standing straight, arms left out. pitch is degrees the head looks DOWN. Two cases: the head within 20 degrees of the body\'s heading, and turned any way')
for H in (48, 56, 62):
    print('view cone %d degrees either side of where you look:' % H)
    for pn in ('torso', 'thigh_r', 'shin_r', 'foot_r'):
        frames = verts(pn)
        pts = np.concatenate(list(frames), 0) + place[pn]
        sp = np.array(C['spheres'][pn]); cen = sp[:, :3] + place[pn]
        for turn in (20, 180):
            t = first(pts, np.zeros(len(pts)), H, turn); q = first(cen, sp[:, 3], H, turn)
            flag = ''
            if q > t: flag = '   <-- HIDDEN WHILE IN VIEW'; bad += 1
            print('  %-8s %2d spheres, head %s: mesh in view from pitch %3d, drawn from pitch %3d (given away: %d degrees)%s' % (pn, len(sp), 'ahead   ' if turn == 20 else 'any turn', t, q, t - q, flag))
sys.exit(1 if bad else 0)

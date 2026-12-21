#!/usr/bin/env python3
"""RSQ_Avatar baker: cuts a Valve Source body into rigid pieces and writes them as MD3, with the numbers the script needs.

No Blender. Reads .mdl/.vvd/.vtx/.vtf directly.

WHY RIGID PIECES AND MD3 (2026-12-21). The first build posed skinned IQM limbs by keyframe. On the series' test rig
(tools/rig, QuestZDoom 17.3's own Android code path) an IQM's bones are never applied: every keyframe draws the
stored pose. Mesa reports why: the renderer maps the bone buffer around the model pass (hw_drawinfo.cpp:948, :1104)
and UploadBones maps it again (hw_bonebuffer.cpp:78), which fails with "buffer already mapped", so no bones are
uploaded. Whether a headset's driver lets that through is unknown, so nothing here depends on bones. MD3 is what the
series' own hands and torso already ship as.

EVERY PIECE'S OWN SPACE (MD3 axes: +X forward, +Y left, +Z up; the engine draws them in exactly these axes at
angle 0, models_md3.cpp:286 and models.cpp RenderModel):
    limb segments   origin at the joint nearer the body, the bone straight down -Z, the limb's hinge along X
    hands           origin at the grip point in the palm, fingers along +X, the index side up; the body's own, their
                    finger bones bent by the FBX hand's pose data (tools/handposes.txt), one frame a pose
    torso, collar, head   origin at the neck joint, +X forward
    feet            origin at the ankle, +X forward
"""
import sys, os, json, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from srcmdl import read_mdl, read_vvd, read_vtx, read_vtf, read_bones
from md3io import write_md3

if len(sys.argv) < 2: sys.exit('usage: bake.py <RS_Avatar checkout> [the Avatar folder]   (the body is read from RS_Avatar, never copied here)')
SRC = sys.argv[1]
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
MODEL = os.path.join(SRC, 'models/avatars/pechenko_doomslayer/doomslayer')
TEX = os.path.join(SRC, 'materials/models/pechenko_121/doomslayer/slayer.vtf')
MDIR = os.path.join(OUT, 'models/rsqav')
SKIN = 'rsqav.png'
EYE_CUT = 8.5      # torso triangles this close to the eye (model units, about 22 cm) go to the mirror-only collar piece

P = 'ValveBiped.Bip01_'
def norm(v): return v / np.linalg.norm(v)
def axis_rot(axis, deg):
    a = math.radians(deg); x, y, z = norm(axis); c, s = math.cos(a), math.sin(a); C = 1 - c
    return np.array([[c + x*x*C, x*y*C - z*s, x*z*C + y*s], [y*x*C + z*s, c + y*y*C, y*z*C - x*s], [z*x*C - y*s, z*y*C + x*s, c + z*z*C]])
def frame_map(a0, b0, a1, b1):
    """Proper rotation taking unit a0 -> a1 and b0 -> b1 (each pair orthogonal)."""
    A = np.stack([a0, b0, np.cross(a0, b0)], 1); B = np.stack([a1, b1, np.cross(a1, b1)], 1)
    return B @ A.T
def orth(v, against): return norm(v - against * (v @ against))

# ---------------------------------------------------------------- read the body
mdl = read_mdl(MODEL + '.mdl'); vv = read_vvd(MODEL + '.vvd'); bones = read_bones(MODEL + '.mdl')
tris = np.concatenate([t for _, t in read_vtx(MODEL + '.dx90.vtx', mdl)])
pos = vv['pos'].astype(float); nrm = vv['nrm'].astype(float); uv = vv['uv'].astype(float)
NB = len(bones); bname = [b['name'] for b in bones]
bid = {n: i for i, n in enumerate(bname)}
bpos = lambda n: bones[bid[P + n] if (P + n) in bid else bid[n]]['world'][:3, 3].copy()
W = np.zeros((len(pos), NB))
for k in range(3):
    m = vv['nb'] > k
    W[np.where(m)[0], vv['b'][m, k]] += vv['w'][m, k]
W /= W.sum(1, keepdims=True)

def bset(*names): return [bid[P + n] for n in names if (P + n) in bid]
def side_fingers(s): return [i for i, n in enumerate(bname) if n.startswith(P + s + '_Finger')]
PARTS = {
    'torso': bset('Pelvis', 'Spine', 'Spine1', 'Spine2', 'Spine4', 'Neck1', 'L_Clavicle', 'R_Clavicle'),
    'head': bset('Head1') + [bid['ValveBiped.forward']],
}
for s in 'RL':
    sl = s.lower()
    PARTS['uarm_' + sl] = bset(s + '_UpperArm', s + '_Bicep')
    PARTS['farm_' + sl] = bset(s + '_Forearm', s + '_Ulna')
    PARTS['hand_' + sl] = bset(s + '_Hand') + side_fingers(s) + [bid['ValveBiped.Anim_Attachment_%sH' % s]]
    PARTS['thigh_' + sl] = bset(s + '_Thigh')
    PARTS['shin_' + sl] = bset(s + '_Calf')
    PARTS['foot_' + sl] = bset(s + '_Foot', s + '_Toe0')
pnames = list(PARTS)
vpart = np.argmax(np.stack([W[:, PARTS[pn]].sum(1) for pn in pnames], 1), 1)
tpart = vpart[tris]                                    # the piece of each corner

def part_mesh(pn):
    """Every triangle with at least one corner in the piece: neighbours share a ring of triangles, which hides the seams."""
    pi = pnames.index(pn)
    t = tris[(tpart == pi).any(1)]
    used = np.unique(t)
    remap = -np.ones(len(pos), int); remap[used] = np.arange(len(used))
    return used, remap[t]

# THE CULL SPHERES. The handler keeps a piece out of the first-person view while none of it can be in the view (it is
# still drawn in mirrors), which on a level gaze is the torso and both legs: most of the body's triangles. To do that
# it needs to know where each piece's mesh is, so each piece is wrapped here in a few spheres, in the
# piece's own space, over every frame it has (spheres_of).
SPHERES = {}
EYE_C = None
SPHERE_N = {'torso': 40, 'uarm': 3, 'farm': 3, 'thigh': 3, 'shin': 3, 'hand': 1, 'foot': 2, 'head': 1, 'collar': 1}
def spheres_of(pn, frames_pos, seen_from=None):
    """k-centre cover: start at the vertex farthest from the middle, keep adding the vertex farthest from every centre so
    far; each vertex then belongs to its nearest centre, and a centre's radius reaches its farthest vertex. Small
    spheres matter most where the mesh is close to the eye (the chest), because what the handler tests is the angle."""
    pts = np.unique(np.round(np.concatenate(frames_pos, 0), 2), axis=0)
    k = SPHERE_N[pn.split('_')[0]]
    # THE TORSO HANGS FROM THE EYE, a hand's width under it, so there a sphere's size in units says little: a 5 unit
    # ball at 9 units covers 34 degrees of view. Its vertices are grouped by where they are SEEN from the eye instead
    # (direction, and the log of the distance), so every sphere covers about the same angle of view.
    feat = pts
    if seen_from is not None:
        dv = pts - seen_from; dl = np.linalg.norm(dv, axis=1, keepdims=True)
        feat = np.concatenate([dv / dl, np.log(dl)], 1)
    cen = [int(np.argmax(np.linalg.norm(feat - feat.mean(0), axis=1)))]
    d = np.linalg.norm(feat - feat[cen[0]], axis=1)
    while len(cen) < k:
        cen.append(int(np.argmax(d))); d = np.minimum(d, np.linalg.norm(feat - feat[cen[-1]], axis=1))
    own = np.argmin(np.stack([np.linalg.norm(feat - feat[c], axis=1) for c in cen], 1), 1)
    out = []
    for i in range(k):
        sel = pts[own == i]; mid = (sel.min(0) + sel.max(0)) / 2          # the box's middle: a tighter ball than the seed's
        out.append((float(mid[0]), float(mid[1]), float(mid[2]), float(np.linalg.norm(sel - mid, axis=1).max())))
    return out

def save(pn, frames_pos, frames_nrm, used, t, names=None):
    write_md3(os.path.join(MDIR, pn + '.md3'), frames_pos, frames_nrm, uv[used], t, SKIN, names, pn)
    SPHERES[pn] = spheres_of(pn, frames_pos, EYE_C if pn == 'torso' else None)
    print('%-8s verts %5d tris %5d frames %d' % (pn, len(used), len(t), len(frames_pos)))

Rb = np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1]], float)      # body (forward -Y, left +X) -> piece (+X forward, +Y left)
os.makedirs(MDIR, exist_ok=True)
for f in os.listdir(MDIR):
    if f.endswith(('.iqm', '.md3')): os.remove(os.path.join(MDIR, f))

# ---------------------------------------------------------------- limb segments
DOWN = np.array([0.0, 0, -1]); NEGX = np.array([-1.0, 0, 0])
def bake_limb(sl, s, kind, b_root, b_mid, b_end, hinge_hint):
    S0, M0, E0 = bpos(b_root), bpos(b_mid), bpos(b_end)
    L1, L2 = np.linalg.norm(M0 - S0), np.linalg.norm(E0 - M0)
    u0, f0 = norm(M0 - S0), norm(E0 - M0)
    if hinge_hint is None: h = norm(np.cross(u0, f0))            # arms: the bind pose's own 33 degrees of bend is the hinge
    else: h = norm(np.cross(hinge_hint, norm(E0 - S0)))          # legs: the knee goes toward the hint (forward)
    hu, hf = orth(h, u0), orth(h, f0)
    for pn, origin, A in ((kind[0] + '_' + sl, S0, frame_map(u0, hu, DOWN, NEGX)), (kind[1] + '_' + sl, M0, frame_map(f0, hf, DOWN, NEGX))):
        used, t = part_mesh(pn)
        save(pn, [(pos[used] - origin) @ A.T], [nrm[used] @ A.T], used, t)
    return dict(L1=L1, L2=L2, S0=S0, M0=M0, E0=E0, f0=f0, hf=hf)

limb = {}
for s in 'RL':
    sl = s.lower()
    limb['arm_' + sl] = bake_limb(sl, s, ('uarm', 'farm'), s + '_UpperArm', s + '_Forearm', s + '_Hand', None)
    limb['leg_' + sl] = bake_limb(sl, s, ('thigh', 'shin'), s + '_Thigh', s + '_Calf', s + '_Foot', np.array([0.0, -1, 0]))

# ---------------------------------------------------------------- rigid pieces: torso, collar, head, feet
neck0 = bpos('Neck1')
eye0 = np.array([0.0, bpos('ValveBiped.forward')[1], 65.022727])            # .avatar eyeheight, at the model's own eye marker
eye_c = Rb @ (eye0 - neck0)
EYE_C = eye_c + (2.46, 0, 0)       # where the eye is from the neck with rsqav_torso_back at its default (6 cm), for the torso's cull spheres
def bake_rigid(pn, origin, src=None, pick=None):
    used, t = part_mesh(src or pn)
    p = (pos[used] - origin) @ Rb.T
    if pick is not None:
        t = t[pick(p[t])]
        keep = np.unique(t); remap = -np.ones(len(used), int); remap[keep] = np.arange(len(keep))
        used, p, t = used[keep], p[keep], remap[t]
    save(pn, [p], [nrm[used] @ Rb.T], used, t)
near_eye = lambda tp: (np.linalg.norm(tp - eye_c, axis=2) < EYE_CUT).all(1)
bake_rigid('torso', neck0, pick=lambda tp: ~near_eye(tp))
bake_rigid('collar', neck0, src='torso', pick=near_eye)
bake_rigid('head', neck0)
for s in 'RL':
    bake_rigid('foot_' + s.lower(), bpos(s + '_Foot'))

# ---------------------------------------------------------------- the hands: one MD3 frame per finger pose
# THE FBX HAND IS THE DATA, THE BODY KEEPS ITS OWN HANDS (RS_Avatar: "No mesh surgery: each body keeps its own hands,
# and the poses bend its own finger bones"). tools/handposes.txt holds each pose as fifteen turns, one a finger joint,
# from the open hand, in that joint's own frame: the form Forge2 writes for a grip it solves and RS_Avatar's
# VRHANDPOSE.rsq holds for every BD22 gun. Here they bend this body's own finger bones, and each pose is written as one
# frame of the hand model, because stock QuestZDoom cannot bend a bone while it runs.
FINGER = dict(thumb=0, index=1, middle=2, ring=3, pinky=4)
def read_poses(paths):
    names, rot = [], {}
    for path in paths:
        for l in open(path):
            w = l.split('//')[0].split()
            if len(w) < 9 or w[0] != 'rot' or w[2] != 'R': continue
            if w[1] not in rot: names.append(w[1]); rot[w[1]] = {}
            rot[w[1]][(FINGER[w[3]], int(w[4]) - 1)] = np.array([float(x) for x in w[5:9]])
    for n in names: assert len(rot[n]) == 15, 'pose %s has %d of 15 joints' % (n, len(rot[n]))
    return names, rot
# the standing poses first (the handler knows them by number: open, relax, grip, fist, point), then every gun's own:
# each .vrhandpose file in poses/, as Forge2 wrote it for the gun (docs/FOR_WEAPON_SETS.md)
import glob
POSE_FILES = [os.path.join(OUT, 'tools', 'handposes.txt')] + sorted(glob.glob(os.path.join(OUT, 'poses', '*.vrhandpose')))
HAND_POSES, HAND_ROT = read_poses(POSE_FILES)
assert HAND_POSES[:5] == ['open', 'relax', 'grip', 'fist', 'point'], HAND_POSES[:5]
if len(HAND_POSES) > 26: sys.exit('%d hand poses: a sprite name holds 26 frames (A to Z). More needs a second sprite name a page of poses; not built yet.' % len(HAND_POSES))
def quat_mat(q):
    x, y, z, w = q / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])

def bake_hand(s):
    sl = s.lower(); pn = 'hand_' + sl
    H0 = bpos(s + '_Hand')
    base = {i: bpos('%s_Finger%d' % (s, i)) for i in range(5)}
    Fa = norm(np.mean([base[i] for i in (1, 2, 3, 4)], 0) - H0)             # wrist -> knuckles
    up = orth(base[1] - base[4], Fa)                                         # pinky -> index: "up" when holding a grip
    Rg = frame_map(Fa, up, np.array([1.0, 0, 0]), np.array([0, 0, 1.0]))    # fingers forward, index side up
    chains = {i: ['%s_Finger%d' % (s, i), '%s_Finger%d1' % (s, i), '%s_Finger%d2' % (s, i)] for i in range(5)}
    curl_dir = np.zeros(3)                                                   # palm side: where the bind pose's finger curl goes
    for i in (1, 2, 3, 4):
        p = [bpos(n) for n in chains[i]]
        curl_dir += orth(p[2] - p[0], Fa)
    palm = norm(Rg @ curl_dir); palm = np.array([0, np.sign(palm[1]), 0.0])  # +Y for a right hand, -Y for a left
    knuckle_mid = np.mean([base[i] for i in (1, 2, 3, 4)], 0)
    P0 = H0 + (knuckle_mid - H0) * 0.62 + (Rg.T @ palm) * 1.15               # grip point: in the palm, a grip's radius off the skin
    used, t = part_mesh(pn)
    pivots = [Rg @ (H0 - P0)]; parents = [-1]; jmap = np.zeros(NB, int)
    for i in range(5):
        for k, n in enumerate(chains[i]):
            parents.append(0 if k == 0 else len(pivots) - 1); pivots.append(Rg @ (bpos(n) - P0)); jmap[bid[P + n]] = len(pivots) - 1
    wj = np.zeros((len(used), len(pivots)))
    for b in range(NB): wj[:, jmap[b]] += W[used, b]                         # anything outside the hand rides the palm
    v0 = (pos[used] - P0) @ Rg.T; n0 = nrm[used] @ Rg.T
    # EACH JOINT'S OWN FRAME, as the pose lines mean it (Forge2 hand.py _bones): x along the bone to the next joint, z the
    # fold axis (x cross the way out of the palm), y the third. A left hand is done as its mirror image, a right hand,
    # and mirrored back: the lines are a right hand's.
    MIRROR = np.diag([1.0, -1.0 if s == 'L' else 1.0, 1.0])
    piv = [q @ MIRROR for q in pivots]; out_of_palm = np.array([0.0, 1.0, 0.0])
    own = np.argmax(wj, 1)
    frames = {}
    for i in range(5):
        for k in range(3):
            j = 1 + 3 * i + k
            if k < 2: nxt = piv[j + 1]
            else:                                                            # no tip bone on this body: the fingertip is the far end of what the last bone carries
                vv = v0[own == j] @ MIRROR; d = np.linalg.norm(vv - piv[j], axis=1)
                nxt = vv[d >= np.percentile(d, 90)].mean(0)
            X = norm(nxt - piv[j]); Z = norm(np.cross(X, out_of_palm))
            frames[(i, k)] = np.array([X, np.cross(Z, X), Z]).T
    fp, fn = [], []
    for name in HAND_POSES:
        wf = [(np.eye(3), pivots[0])]
        for i in range(5):
            R = np.eye(3)
            for k in range(3):
                j = 1 + 3 * i + k
                c = pivots[j] if k == 0 else wf[j - 1][1] + R @ (pivots[j] - pivots[j - 1])
                Fm = frames[(i, k)]
                R = R @ (MIRROR @ Fm @ quat_mat(HAND_ROT[name][(i, k)]) @ Fm.T @ MIRROR)
                wf.append((R, c))
        p = np.zeros_like(v0); n = np.zeros_like(n0)                         # skin it here, once, instead of in the engine
        for j, (R, c) in enumerate(wf):
            w = wj[:, j:j + 1]
            p += w * ((v0 - pivots[j]) @ R.T + c); n += w * (n0 @ R.T)
        fp.append(p); fn.append(n)
    save(pn, fp, fn, used, t, HAND_POSES)
    A = limb['arm_' + sl]
    return dict(wrist=Rg @ (H0 - P0), hinge=Rg @ A['hf'])
hands = {s.lower(): bake_hand(s) for s in 'RL'}

# ---------------------------------------------------------------- texture, constants, the placeholder sprite
img, _ = read_vtf(TEX)
img.convert('RGB').save(os.path.join(MDIR, SKIN), optimize=False)
# BLUE ARMOUR. Tactical Rig's torso turns blue with blue armour (RS_VRBody's rule); this suit does the same with a
# second skin made here: the green plates' hue is moved onto blue, each pixel keeping its own brightness and
# saturation, and the brown undersuit, the orange and the visor are left alone. The edge of the green band is
# feathered so no single pixel flips colour.
SKIN_BLUE = 'rsqav_blue.png'
def blue_skin(im):
    hsv = np.asarray(im.convert('HSV')).astype(float)
    h = hsv[..., 0] * 360 / 255; sat = hsv[..., 1] / 255
    LO, HI, FEATHER, TO = 66.0, 160.0, 8.0, 218.0
    w = np.clip((h - (LO - FEATHER)) / (2 * FEATHER), 0, 1) * np.clip(((HI + FEATHER) - h) / (2 * FEATHER), 0, 1) * np.clip((sat - 0.10) / 0.08, 0, 1)
    to = TO + (h - (LO + HI) / 2) * 0.5                       # the band keeps half its own spread of hues
    out = hsv.copy(); out[..., 0] = (h + w * (to - h)) * 255 / 360
    return _PI.fromarray(out.clip(0, 255).astype('uint8'), 'HSV').convert('RGB')
from PIL import Image as _PI
blue_skin(img.convert('RGB')).save(os.path.join(MDIR, SKIN_BLUE), optimize=False)
sole = float(pos[:, 2].min())
C = dict(eye=eye_c.tolist(), eyeheight=float(eye0[2] - sole), hand_poses=HAND_POSES)
for s in 'rl':
    A, L = limb['arm_' + s], limb['leg_' + s]
    C['shoulder_' + s] = (Rb @ (A['S0'] - neck0)).tolist(); C['hip_' + s] = (Rb @ (L['S0'] - neck0)).tolist()
    C['arm_l1_' + s], C['arm_l2_' + s] = float(A['L1']), float(A['L2']); C['leg_l1_' + s], C['leg_l2_' + s] = float(L['L1']), float(L['L2'])
    C['ankle_' + s] = float(L['E0'][2] - sole)
    C['wrist_' + s] = hands[s]['wrist'].tolist(); C['hand_hinge_' + s] = hands[s]['hinge'].tolist()
    C['foot_rest_' + s] = (Rb @ (L['E0'] - neck0)).tolist()

def v3(k): return '(%.6f, %.6f, %.6f)' % tuple(C[k])
def pair(typ, nm, key):
    return '\tstatic clearscope %s %s(int side)\n\t{\n\t\tif (side == 0) return %s;\n\t\treturn %s;\n\t}\n' % (typ, nm, key('r'), key('l'))
Z = ['// GENERATED BY tools/bake.py -- DO NOT EDIT BY HAND.',
     '//',
     '// Every number here was measured from the body the models were cut from. Model units; the script',
     '// multiplies by the body scale. Positions are in the torso piece\'s own space: origin at the neck joint,',
     '// +X forward, +Y left, +Z up. side 0 is the right limb, side 1 the left.',
     '', 'class RSQAV_C', '{',
     '\tconst EYEHEIGHT = %.6f;      // sole to eye' % C['eyeheight'],
     '\tconst ARM_TH_MIN = 22.0;     // the tightest an elbow closes, degrees between the bones',
     '\tconst LEG_TH_MIN = 30.0;     // and a knee', '',
     '\tstatic clearscope Vector3 Eye() { return %s; }' % v3('eye'), '']
Z.append(pair('Vector3', 'Shoulder', lambda s: v3('shoulder_' + s)))
Z.append(pair('Vector3', 'Hip', lambda s: v3('hip_' + s)))
Z.append(pair('Vector3', 'FootRest', lambda s: v3('foot_rest_' + s)))
Z.append('\t// in the hand piece\'s own space: where the wrist joint is, and the elbow\'s hinge axis as the bind pose has it\n')
Z.append(pair('Vector3', 'Wrist', lambda s: v3('wrist_' + s)))
Z.append(pair('Vector3', 'HandHinge', lambda s: v3('hand_hinge_' + s)))
Z.append('\t// THE HAND\'S POSES, in the order they are frames of the hand model (tools/handposes.txt): a pose\'s name -> its frame, or -1')
Z.append('\tstatic clearscope int HandPose(String n)\n\t{\n\t\tstatic const String NAMES[] = { %s };\n\t\tfor (int i = 0; i < NAMES.Size(); i++)\n\t\t{\n\t\t\tif (NAMES[i] ~== n) return i;\n\t\t}\n\t\treturn -1;\n\t}\n' % ', '.join('"%s"' % n for n in HAND_POSES))
for nm, key in (('ArmL1', 'arm_l1_'), ('ArmL2', 'arm_l2_'), ('LegL1', 'leg_l1_'), ('LegL2', 'leg_l2_'), ('Ankle', 'ankle_')):
    Z.append(pair('double', nm, lambda s, key=key: '%.6f' % C[key + s]))
# the handler's piece order (RSQAV_Handler.EPart)
ORDER = ['torso', 'collar', 'head', 'uarm_r', 'uarm_l', 'farm_r', 'farm_l', 'hand_r', 'hand_l', 'thigh_r', 'thigh_l', 'shin_r', 'shin_l', 'foot_r', 'foot_l']
flat, at = [], [0]
for pn in ORDER:
    for sp in SPHERES[pn]: flat += ['%.3f' % v for v in sp]
    at.append(len(flat) // 4)
C['spheres'] = {pn: SPHERES[pn] for pn in ORDER}
json.dump(C, open(os.path.join(OUT, 'tools', 'consts.json'), 'w'), indent=1)
Z.append('\t// THE CULL SPHERES (tools/bake.py): each piece\'s mesh wrapped in spheres, in the piece\'s own space: x, y, z, radius.')
Z.append('\t// Piece i (RSQAV_Handler.EPart) owns spheres SPH_AT[i] up to, not including, SPH_AT[i + 1].')
Z.append('\tstatic const double SPH[] = {\n\t\t' + ',\n\t\t'.join(', '.join(flat[i:i + 4]) for i in range(0, len(flat), 4)) + '\n\t};')
Z.append('\tstatic const int SPH_AT[] = { ' + ', '.join(str(x) for x in at) + ' };')
Z.append('}')
open(os.path.join(OUT, 'zscript', 'rsqav', 'consts.zs'), 'w').write('\n'.join(Z) + '\n')

# ---------------------------------------------------------------- MODELDEF: two blocks a piece
CLASS = dict(torso='Torso', collar='Collar', head='Head', uarm_r='UArmR', uarm_l='UArmL', farm_r='FArmR', farm_l='FArmL', hand_r='HandR', hand_l='HandL',
             thigh_r='ThighR', thigh_l='ThighL', shin_r='ShinR', shin_l='ShinL', foot_r='FootR', foot_l='FootL')
M = ['// RSQ_Avatar -- the pieces\' models. GENERATED by tools/bake.py -- DO NOT EDIT BY HAND.',
     '//',
     '// USEACTORPITCH and USEACTORROLL: the script aims every piece with all three angles.',
     '// CORRECTPIXELSTRETCH: squash the model for Doom\'s tall pixels AFTER rotating it, not before',
     '//   (models.cpp:154-158). Without it a pitched limb is sheared and changes length as it swings.',
     '// The hands carry one frame a finger pose, in tools/handposes.txt\'s order: %s.' % ', '.join(HAND_POSES),
     '//',
     '// FOUR BLOCKS A PIECE, one per sprite name, and the handler picks the sprite:',
     '//   RQAV  NOPERPIXELLIGHTING: dynamic lights tint the whole piece one colour, as they tint a sprite. No per-pixel',
     '//         light loop in the shader and no light list built per piece per eye (hw_sprites.cpp:567): the cheap one,',
     '//         and the default, for the Quest.',
     '//   RQAP  lit pixel by pixel, as the engine lights models by default. Better looking, dearer (rsqav_lit).',
     '//   RQBV, RQBP  the same two in the blue skin: blue armour worn (rsqav_armor).', '']
for pn in ORDER:
    nf = len(HAND_POSES) if pn.startswith('hand') else 1
    for spr, cheap, skin in (('RQAV', True, SKIN), ('RQAP', False, SKIN), ('RQBV', True, SKIN_BLUE), ('RQBP', False, SKIN_BLUE)):
        M += ['Model RSQAV_%s' % CLASS[pn], '{', '\tPath "models/rsqav"', '\tModel 0 "%s.md3"' % pn, '\tSkin 0 "%s"' % skin, '\tScale 1.0 1.0 1.0',
              '\tUSEACTORPITCH', '\tUSEACTORROLL', '\tCORRECTPIXELSTRETCH']
        if cheap: M.append('\tNOPERPIXELLIGHTING')
        M += ['\tFrameIndex %s %s 0 %d' % (spr, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'[f], f) for f in range(nf)]
        M += ['}', '']
open(os.path.join(OUT, 'MODELDEF.txt'), 'w').write('\n'.join(M))
from PIL import Image as _I
os.makedirs(os.path.join(OUT, 'sprites'), exist_ok=True)
for spr in ('RQAVA0', 'RQAPA0', 'RQBVA0', 'RQBPA0'): _I.new('RGBA', (1, 1), (0, 0, 0, 0)).save(os.path.join(OUT, 'sprites', spr + '.png'))

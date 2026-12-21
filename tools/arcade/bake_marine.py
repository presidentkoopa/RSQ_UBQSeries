# TOOL ONLY, never ships. RSQ Arcade Systems' title marine: poses RS_Avatar's c_doom_marine (a Source model, which
# QuestZDoom 17.3 cannot load) and writes it as an MD3 with a short breathing loop, one surface per material.
#   python3 bake_marine.py <RS_Avatar checkout> <out dir> [frames]
# Writes <out>/marine.md3, <out>/marine_hand.txt (the gun hand's place and aim, in MD3 units) and preview PNGs.
# MD3 axes are the engine's: x forward, y left, z up. The body faces -y in its own file, so md3 = (-y, x, z).
import math
import os
import struct
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import srcmdl  # noqa: E402

SKIP = ('_ggx', '_c_a')      # second passes of the helmet and visor (the same triangles again) and an unused one


def rot(axis, deg):
    a = np.asarray(axis, float)
    a = a / np.linalg.norm(a)
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    x, y, z = a
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
                     [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
                     [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


def align(a, b):
    """The smallest rotation that turns direction a onto direction b."""
    a = a / np.linalg.norm(a)
    b = b / np.linalg.norm(b)
    ax = np.cross(a, b)
    n = np.linalg.norm(ax)
    if n < 1e-9:
        return np.eye(3)
    return rot(ax, math.degrees(math.atan2(n, float(a @ b))))


class Pose:
    def __init__(self, m):
        self.m = m
        self.local = [L.copy() for L in m.local]
        self.ix = {n.split('Bip01_')[-1]: i for i, n in enumerate(m.bone_names)}

    def world(self):
        return srcmdl.world_of(self.m.parent, self.local)

    def at(self, name):
        return self.world()[self.ix[name]][:3, 3].copy()

    def turn(self, name, R):
        """Rotate a bone, and all it carries, by R (a world rotation) about the bone's own joint."""
        i = self.ix[name]
        W = self.world()
        new = W[i].copy()
        new[:3, :3] = R @ W[i][:3, :3]
        p = self.m.parent[i]
        self.local[i] = new if p < 0 else np.linalg.inv(W[p]) @ new

    def aim(self, name, tip, direction):
        """Turn a bone so the line from its joint to the joint `tip` points along `direction`."""
        self.turn(name, align(self.at(tip) - self.at(name), np.asarray(direction, float)))


def title_pose(m, breath=0.0):
    """The title screen's stance: gun arm level and straight ahead, the other arm down, a slow breath (-1..1)."""
    p = Pose(m)
    fwd = np.array([0.0, -1.0, 0.0])
    # the breath: the chest leans a touch and the gun rides with it
    p.turn('Spine2', rot([1, 0, 0], 0.7 * breath))
    # gun arm: shoulder to hand level, a slightly bent elbow, the wrist in line with the forearm
    p.aim('R_UpperArm', 'R_Forearm', fwd + np.array([0.10, 0, -0.06]))
    p.aim('R_Forearm', 'R_Hand', fwd + np.array([-0.06, 0, 0.03 + 0.004 * breath]))
    # roll the forearm so the palm faces the body's left (a pistol grip, thumb up)
    W = p.world()
    palm = W[p.ix['R_Hand']][:3, :3] @ PALM_R
    axis = p.at('R_Hand') - p.at('R_Forearm')
    axis /= np.linalg.norm(axis)
    want = np.array([1.0, 0, 0])
    a = palm - axis * (palm @ axis)
    b = want - axis * (want @ axis)
    ang = math.degrees(math.atan2(float(np.cross(a, b) @ axis), float(a @ b)))
    p.turn('R_Forearm', rot(axis, ang))
    # close the hand: every finger joint curls toward the palm, the index less (it rests on the trigger)
    for f, curl in (('1', 38), ('2', 62), ('3', 66), ('4', 70)):
        for j, k in (('', 1.0), ('1', 1.1), ('2', 0.7)):
            name = 'R_Finger' + f + j
            W = p.world()
            hand = W[p.ix['R_Hand']][:3, :3]
            d = W[p.ix[name]][:3, 3]
            nxt = 'R_Finger' + f + {'': '1', '1': '2', '2': '2'}[j]
            along = (p.at(nxt) - d) if j != '2' else (d - p.at('R_Finger' + f + '1'))
            ax = np.cross(along, hand @ PALM_R)
            p.turn(name, rot(ax, -curl * k))
    for j, c in (('', 20), ('1', 30), ('2', 25)):
        name = 'R_Finger0' + j
        W = p.world()
        ax = W[p.ix['R_Hand']][:3, :3] @ KNUCKLE_R
        p.turn(name, rot(ax, c))
    # the other arm hangs by the side
    p.aim('L_UpperArm', 'L_Forearm', [0.18, 0.05, -1.0])
    p.aim('L_Forearm', 'L_Hand', [0.10, -0.22, -1.0])
    return p


PALM_R = np.array([0.81644814, -0.13469222, -0.56148948])       # c_doom_marine.avatar, side R: palmnormal (hand bone space)
KNUCKLE_R = np.array([0.32984317, -0.68934990, 0.64498077])     # knuckleaxis


def to_md3(v):
    return np.stack([-v[:, 1], v[:, 0], v[:, 2]], 1)


def write_md3(path, name, frames, surfaces):
    """frames: list of (positions, normals), already in MD3 axes. surfaces: list of (name, vertex ids, triangles, uv)."""
    nf = len(frames)
    surf_blobs = []
    for sname, ids, tris, uv in surfaces:
        nv, nt = len(ids), len(tris)
        tri_b = np.asarray(tris, '<i4').tobytes()
        sh_b = struct.pack('<64si', sname.encode(), 0)
        st_b = np.asarray(uv, '<f4').tobytes()
        xyz = bytearray()
        for P, N in frames:
            p = np.clip(np.round(P[ids] * 64), -32767, 32767).astype('<i2')
            n = N[ids]
            lat = (np.arctan2(n[:, 1], n[:, 0]) * 255 / (2 * math.pi)).astype(np.int64) & 255
            lng = (np.arccos(np.clip(n[:, 2], -1, 1)) * 255 / (2 * math.pi)).astype(np.int64) & 255
            rec = np.zeros(nv, np.dtype([('p', '<i2', 3), ('n', '<u2')]))
            rec['p'] = p
            rec['n'] = (lat << 8) | lng
            xyz += rec.tobytes()
        o_sh = 108
        o_tri = o_sh + len(sh_b)
        o_st = o_tri + len(tri_b)
        o_xyz = o_st + len(st_b)
        o_end = o_xyz + len(xyz)
        head = struct.pack('<4s64s10i', b'IDP3', sname.encode(), 0, nf, 1, nv, nt, o_tri, o_sh, o_st, o_xyz, o_end)
        surf_blobs.append(head + sh_b + tri_b + st_b + bytes(xyz))
    fr_b = b''
    for P, _ in frames:
        mn, mx = P.min(0), P.max(0)
        fr_b += struct.pack('<3f3f3ff16s', *mn, *mx, 0, 0, 0, float(np.linalg.norm(np.maximum(-mn, mx))), b'title')
    o_fr = 108
    o_tag = o_fr + len(fr_b)
    o_surf = o_tag
    o_eof = o_surf + sum(len(b) for b in surf_blobs)
    head = struct.pack('<4si64s9i', b'IDP3', 15, name.encode(), 0, nf, 0, len(surf_blobs), 0, o_fr, o_tag, o_surf, o_eof)
    with open(path, 'wb') as f:
        f.write(head + fr_b + b''.join(surf_blobs))


def preview(path, P, view='side', size=480):
    """A quick dot picture of the posed body, for the tool's own check (not what the engine draws)."""
    from PIL import Image
    if view == 'side':
        x, y, d = -P[:, 0], P[:, 2], P[:, 1]       # from the body's right: forward to the right of the picture
    else:
        x, y, d = P[:, 1], P[:, 2], P[:, 0]        # from the front
    s = size / 100.0
    px = np.clip((x * s + size / 2).astype(int), 0, size - 1)
    py = np.clip((size - 10 - y * s).astype(int), 0, size - 1)
    img = np.zeros((size, size), np.float32)
    order = np.argsort(d)
    img[py[order], px[order]] = 0.35 + 0.65 * (d[order] - d.min()) / (np.ptp(d) + 1e-6)
    Image.fromarray((img * 255).astype(np.uint8)).save(path)


def main():
    src, out = sys.argv[1], sys.argv[2]
    nfr = int(sys.argv[3]) if len(sys.argv) > 3 else 8
    os.makedirs(out, exist_ok=True)
    D = os.path.join(src, 'models/avatars/c_doom_marine/c_doom_marine')
    m = srcmdl.load(D + '.mdl', D + '.vvd', D + '.dx90.vtx')
    frames, hand = [], None
    for f in range(nfr):
        p = title_pose(m, math.sin(2 * math.pi * f / nfr))
        P, N = srcmdl.skin(m, p.local)
        frames.append((to_md3(P), to_md3(N)))
        if f == 0:
            W = p.world()
            hw = W[p.ix['R_Hand']]
            grip = hw[:3, 3] + hw[:3, :3] @ np.array([4.20055830, -1.57841937, 0.96766187])     # .avatar gripsocket
            fore = p.at('R_Hand') - p.at('R_Forearm')
            hand = (to_md3(grip[None])[0], to_md3(fore[None])[0] / np.linalg.norm(fore))
            preview(os.path.join(out, 'marine_side.png'), frames[0][0], 'side')
            preview(os.path.join(out, 'marine_front.png'), frames[0][0], 'front')
    surfaces, names = [], []
    for mat in sorted(m.tris):
        mname = m.materials[mat]
        if mname.endswith(SKIP):
            continue
        tris = np.asarray(m.tris[mat], np.int64)
        ids, inv = np.unique(tris, return_inverse=True)
        t = inv.reshape(-1, 3)[:, ::-1]         # the engine's MD3 winding is the other way round from Source's
        surfaces.append((mname[:63], ids, t, m.verts['uv'][ids]))
        names.append(mname)
    write_md3(os.path.join(out, 'marine.md3'), 'marine', frames, surfaces)
    with open(os.path.join(out, 'marine_hand.txt'), 'w') as f:
        f.write('grip %.3f %.3f %.3f\naim %.4f %.4f %.4f\n' % (*hand[0], *hand[1]))
        for i, n in enumerate(names):
            f.write('surface %d %s\n' % (i, n))
    print('frames', nfr, 'surfaces', len(surfaces), 'verts', sum(len(s[1]) for s in surfaces),
          'tris', sum(len(s[2]) for s in surfaces), 'grip', np.round(hand[0], 2), 'aim', np.round(hand[1], 3))


if __name__ == '__main__':
    main()


# ---- the gun in the hand: the Silvergun's own mesh (BD Reloaded's Moonlight, rev_vr.md3), baked into the body's space
def read_md3(path, frame=0):
    d = open(path, 'rb').read()
    nsurf = struct.unpack_from('<i', d, 84)[0]
    o = struct.unpack_from('<i', d, 100)[0]
    out = []
    for _ in range(nsurf):
        nfr, nsh, nv, nt, otri, osh, ost, oxyz, oend = struct.unpack_from('<9i', d, o + 72)
        tris = np.frombuffer(d, '<i4', nt * 3, o + otri).reshape(-1, 3)
        uv = np.frombuffer(d, '<f4', nv * 2, o + ost).reshape(-1, 2)
        xyz = np.frombuffer(d, '<i2', nv * 4, o + oxyz + frame * nv * 8).reshape(-1, 4)[:, :3] / 64.0
        out.append((d[o + 4:o + 68].split(b'\0')[0].decode(), xyz, tris, uv))
        o += oend
    return out


def gun_fit(surfs, length=13.0):
    """The gun's own frame from its mesh: surface 3 is the barrel, 0 the frame and grip (reference/moonlight/README.md).
    Returns (origin at the grip, 3x3 whose columns are forward, left, up in mesh space, scale to `length` units)."""
    barrel, body = surfs[3][1], surfs[0][1]
    c = barrel.mean(0)
    w, V = np.linalg.eigh(np.cov((barrel - c).T))
    fwd = V[:, 2]
    if (c - body.mean(0)) @ fwd < 0:
        fwd = -fwd
    off = body - c
    side = off - np.outer(off @ fwd, fwd)
    far = side[np.argsort(np.linalg.norm(side, axis=1))[-len(side) // 6:]]      # the grip: the body's far end from the bore
    down = far.mean(0)
    down /= np.linalg.norm(down)
    up = -down
    left = np.cross(up, fwd)
    allv = np.concatenate([s[1] for s in surfs[:4]])
    ext = np.ptp(allv @ fwd)
    grip = c + far.mean(0) * 0.55
    return grip, np.stack([fwd, left, up], 1), length / ext


def gun_frames(surfs, hands):
    """hands: per frame (grip point, aim) in MD3 axes. The gun is upright: its up is the world's, squared to the aim."""
    grip, B, s = gun_fit(surfs)
    keep = surfs[:4]
    ids = np.cumsum([0] + [len(k[1]) for k in keep])
    allv = np.concatenate([k[1] for k in keep])
    frames = []
    for g, aim in hands:
        f = aim / np.linalg.norm(aim)
        l = np.cross([0, 0, 1.0], f)
        l /= np.linalg.norm(l)
        u = np.cross(f, l)
        T = np.stack([f, l, u], 1) @ B.T
        P = (allv - grip) @ T.T * s + g
        frames.append((P, np.tile([0, 0, 1.0], (len(P), 1))))
    out = []
    for i, k in enumerate(keep):
        out.append((k[0], np.arange(ids[i], ids[i + 1]), k[2], k[3]))
    return frames, out


def main_gun():
    src, out, gun = sys.argv[1], sys.argv[2], sys.argv[4]
    nfr = int(sys.argv[3])
    D = os.path.join(src, 'models/avatars/c_doom_marine/c_doom_marine')
    m = srcmdl.load(D + '.mdl', D + '.vvd', D + '.dx90.vtx')
    hands = []
    for f in range(nfr):
        p = title_pose(m, math.sin(2 * math.pi * f / nfr))
        W = p.world()
        hw = W[p.ix['R_Hand']]
        grip = hw[:3, 3] + hw[:3, :3] @ np.array([4.20055830, -1.57841937, 0.96766187])
        fore = p.at('R_Hand') - p.at('R_Forearm')
        hands.append((to_md3(grip[None])[0], to_md3(fore[None])[0]))
    frames, surfaces = gun_frames(read_md3(gun), hands)
    write_md3(os.path.join(out, 'gun.md3'), 'gun', frames, surfaces)
    print('gun frames', len(frames), 'verts', len(frames[0][0]), 'at', np.round(hands[0][0], 2))


if __name__ == '__main__' and len(sys.argv) > 4:
    main_gun()

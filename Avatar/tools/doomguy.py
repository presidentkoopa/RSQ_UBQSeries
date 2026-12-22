"""THE SECOND BODY: lillwasa's classic Doomguy (RS_Avatar models/avatars/lillwasa_doomguy), as bake.py wants a body.

    sh Avatar/tools/build_doomguy.sh <RS_Avatar checkout>         bakes and finishes him; the Slayer is not touched

  body()    his bones under the Valve biped's names, the joints he has none of added (neck, eye), his three pictures and the glove's as one:
            body and glove side by side (1024 each), helmet and visor under them
  cuffs()   the flared fins of his gauntlets stood up in front of whatever he held: the last third of each forearm is drawn in to a sleeve
  gloves()  his own hands are eighty triangles each, so he wears Forge2's glove (doomguy_glove.npz, .jpg: Forge2 examples/vanilla/glove_for_avatar.py).
            It has a cuff of its own that runs up inside his sleeve: there is no ball in his wrist, and no hole
"""
import os, re, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from srcmdl import read_mdl, read_vvd, read_vtx, read_vtf, read_bones
HERE = os.path.dirname(os.path.abspath(__file__)); P = 'ValveBiped.Bip01_'
EYE = 68.2                            # the middle of his visor, model units
NAME = {'pelvis': 'Pelvis', 'chest': 'Spine4', 'head': 'Head1', 'Bone08': 'R_Clavicle', 'rarm1': 'R_UpperArm', 'rarm2': 'R_Forearm', 'Bone04': 'L_Clavicle', 'larm1': 'L_UpperArm', 'larm2': 'L_Forearm',
        'rleg1': 'R_Thigh', 'rleg2': 'R_Calf', 'rfoot': 'R_Foot', 'lleg1': 'L_Thigh', 'lleg2': 'L_Calf', 'lfoot': 'L_Foot'}
MADE = {P + 'Neck1': (0, 1.8, 64.0), 'ValveBiped.forward': (0, -3.4, EYE), 'ValveBiped.Anim_Attachment_RH': (-26, 2, 46), 'ValveBiped.Anim_Attachment_LH': (26, 2, 46)}
SIZE = (2048, 1536); AT = {0: (0, 0, 1024), 1: (0, 1024, 512), 2: (512, 1024, 256)}; GLOVE = (1024, 0, 1024)
GLOVE_TRIS = 2600; IN = -2.0          # his sleeve begins this many cm behind the glove's open end, as it is drawn (seen in the game)


def body(src):
    M = os.path.join(src, 'models/avatars/lillwasa_doomguy/doomguy'); T = os.path.join(src, 'materials/models/Doomguy/LiandriTrooper%s.vtf')
    mdl, vv, bones = read_mdl(M + '.mdl'), read_vvd(M + '.vvd'), read_bones(M + '.mdl')
    for b in bones: b['name'] = P + NAME[b['name']] if b['name'] in NAME else b['name']
    for n, at in MADE.items(): w = np.eye(4); w[:3, 3] = at; bones.append(dict(name=n, world=w, parent=0))
    A = Image.new('RGB', SIZE, (22, 23, 29)); A.paste(Image.open(os.path.join(HERE, 'doomguy_glove.jpg')).convert('RGB').resize(GLOVE[2:] * 2), GLOVE[:2])
    for k, n in enumerate(('BodyGreen', 'Head', 'Visor')): A.paste(read_vtf(T % n)[0].convert('RGB'), AT[k][:2])
    uv = vv['uv'].astype(float).copy(); tr = []
    for m, t in read_vtx(M + '.dx90.vtx', mdl): x, y, z = AT[m]; u = np.unique(t); uv[u] = (uv[u] * z + (x, y)) / SIZE; tr.append(t)
    return vv['pos'].astype(float), vv['nrm'].astype(float), uv, np.concatenate(tr), bones, vv, A


def gloves(mdir, skin, U, hands, poses, spheres, spheres_of):
    import mesh
    d = dict(np.load(os.path.join(HERE, 'doomguy_glove.npz'))); have = list(d['names']); assert have == poses[:5], poses
    i = [have.index(n) if n in have else have.index('grip') for n in poses]; d['pos'], d['nrm'] = d['pos'][i], d['nrm'][i]          # a gun's own pose (poses/*.vrhandpose) is the Slayer's fingers: a grip here
    uv = (d['uv'].astype(float) * GLOVE[2] + GLOVE[:2]) / SIZE
    s = mesh.thin(dict(name='hand_r', pos=d['pos'].astype(float), nrm=d['nrm'].astype(float), uv=uv, tris=d['tris'].astype(int), skin=skin), GLOVE_TRIS, prune=False, uv=.6, nrm=.3)
    for side, m in (('r', 1.0), ('l', -1.0)):
        k = np.array([1, m, 1]); q = dict(s, name='hand_' + side, pos=s['pos'] * k * U, nrm=s['nrm'] * k, tris=s['tris'] if m > 0 else s['tris'][:, ::-1]); mesh.write(os.path.join(mdir, 'hand_%s.md3' % side), [q])
        spheres['hand_' + side] = spheres_of('hand_' + side, [np.asarray(f) for f in q['pos']]); hands[side]['wrist'] = np.array(end(d['pos'][2].astype(float))) * k * U
    print('gloves: %d triangles each' % len(s['tris']))


def end(v, palm=(-1.5, 0, -4.2)):
    """the middle of the glove's open end, and IN from it (Forge2 examples/vanilla/glove_wrists.py has the same)"""
    r = np.linalg.norm(v - palm, axis=1); far = v[r > r.max() - 2.0].mean(0); ax = (far - palm) / np.linalg.norm(far - palm); k = (v - palm) @ ax; ring = v[k > k.max() - 1.2]
    return (ring.min(0) + ring.max(0)) / 2 - ax * IN


def cuffs(av):
    import mesh
    t = open(av + '/zscript/rsqav/consts_doomguy.zs').read(); L = [float(x) for x in re.findall(r'return ([\d.]+);', t[t.index('double ArmL2('):])[:2]]; U = float(re.search(r'EYEHEIGHT = ([\d.]+)', t)[1]) / 165.0
    END, FROM, WIDE = -.6 * U, 8.0 * U, 4.0 * U                      # it ends .6 cm past the joint, starts drawing in 8 cm before it, and is this wide there: the glove's own cuff
    for side, l in zip('rl', L):
        p = av + '/models/rsqavdg/farm_%s.md3' % side; s = mesh.join(mesh.read(p), 'farm_' + side); V = s['pos'][0].copy(); d = -V[:, 2]; r = np.linalg.norm(V[:, :2], axis=1)
        k = np.clip((d - (l - FROM)) / FROM, 0, 1); near = r[(d > l - FROM * 1.8) & (d <= l - FROM)]; big = max(float(np.percentile(near, 80)) if len(near) else WIDE * 1.5, WIDE)
        lim = np.minimum((1 - k) * np.maximum(r, WIDE) + k * WIDE, (1 - k) * big + k * WIDE); f = np.where(d > l - FROM * 1.4, np.minimum(1, lim / np.maximum(r, 1e-6)), 1); V[:, :2] *= f[:, None]; V[:, 2] = -np.minimum(d, l - END)
        a, b, c = (V[s['tris'][:, i]] for i in range(3)); n = np.cross(b - a, c - a); old = s['nrm'][0]; w = np.sign((n * old[s['tris'][:, 0]]).sum()); keep = np.linalg.norm(n, axis=1) > 1e-4
        keep &= V[s['tris']][:, :, 2].max(1) < 1.9                   # the skin over the elbow is the upper arm's alone: here it stood up in a spike when the arm bent
        N = np.zeros_like(V); [np.add.at(N, s['tris'][:, i], n * w) for i in range(3)]
        q = np.unique(np.round(V * 64).astype(int), axis=0, return_inverse=True)[1].ravel(); G = np.zeros((q.max() + 1, 3)); np.add.at(G, q, N); N = G[q]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        s.update(pos=V[None], nrm=np.where((f < 1)[:, None], N, old)[None], tris=s['tris'][keep]); mesh.write(p, [s])


if __name__ == '__main__': cuffs(os.path.dirname(HERE))

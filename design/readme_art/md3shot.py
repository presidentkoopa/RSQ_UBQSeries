#!/usr/bin/env python3
# md3shot.py: a side view of a weapon set's gun, drawn from the set's own meshes. Used by make_weaponset_art.py; not a
# game tool.
#   - MODELDEF is read for the gun's class: the block that has a FrameIndex for the gun's ready frame (the sprite and
#     frame its Ready state shows), its Path, Model, Skin and SurfaceSkin lines, and the MD3 frame that ready frame uses.
#   - The MD3 is read (Quake 3 format: surfaces, triangles, UVs, int16 vertices / 64) at that frame.
#   - Flat-shaded triangles, back to front, each coloured from its skin at the triangle's UV centre. A surface skinned
#     rsr_clear.png (the set's "hidden" skin) is left out, as the engine leaves it out.
# Seen from the side: MD3 x is the barrel, z is up, y is depth. Nothing is lit by the engine: this is a drawing.
import os, re, struct
import numpy as np
from PIL import Image, ImageDraw

def read_md3(path):
    d = open(path, 'rb').read()
    if d[:4] != b'IDP3': raise ValueError('not an MD3: ' + path)
    nframes, ntags, nsurf = struct.unpack_from('<3i', d, 76)
    ofs_surf = struct.unpack_from('<i', d, 100)[0]
    out, p = [], ofs_surf
    for _ in range(nsurf):
        name = d[p + 4:p + 68].split(b'\0')[0].decode('latin-1')
        _, sf, nsh, nv, nt, o_tri, o_sh, o_st, o_xyz, o_end = struct.unpack_from('<10i', d, p + 68)
        tri = np.frombuffer(d, '<i4', nt * 3, p + o_tri).reshape(nt, 3)
        st = np.frombuffer(d, '<f4', nv * 2, p + o_st).reshape(nv, 2)
        xyz = np.frombuffer(d, '<i2', sf * nv * 4, p + o_xyz).reshape(sf, nv, 4)[:, :, :3] / 64.0
        out.append({'name': name, 'tri': tri, 'st': st, 'xyz': xyz})
        p += o_end
    return out

def modeldef_blocks(files):
    """Every 'Model <Class> { ... }' block of the given MODELDEF files, in order."""
    blocks = []
    for f in files:
        txt = re.sub(r'//[^\n]*', '', open(f, encoding='latin-1').read())
        for m in re.finditer(r'Model\s+"?(\w+)"?\s*\{(.*?)\}', txt, re.S):
            b = {'cls': m.group(1), 'path': '', 'model': {}, 'skin': {}, 'surf': {}, 'frames': {}, 'scale': (1, 1, 1)}
            for line in m.group(2).splitlines():
                t = line.split()
                if not t: continue
                k = t[0].lower()
                if k == 'path': b['path'] = t[1].strip('"')
                elif k == 'model': b['model'][int(t[1])] = t[2].strip('"')
                elif k == 'skin': b['skin'][int(t[1])] = t[2].strip('"')
                elif k == 'surfaceskin': b['surf'][(int(t[1]), int(t[2]))] = t[3].strip('"')
                elif k == 'scale': b['scale'] = tuple(float(x) for x in t[1:4])
                elif k == 'frameindex': b['frames'].setdefault((t[1].upper(), t[2].upper()), []).append((int(t[3]), int(t[4])))
            blocks.append(b)
    return blocks

_tex = {}
def texture(path):
    if path not in _tex:
        _tex[path] = np.asarray(Image.open(path).convert('RGB')) if os.path.isfile(path) else np.array([[[120, 120, 120]]], np.uint8)
    return _tex[path]

def gun_tris(root, blocks, cls, spr, frm):
    """The triangles of `cls` at sprite frame spr/frm: (a, b, c, colour) with a, b, c as (barrel, up, depth)."""
    tris = []
    for b in blocks:
        if b['cls'] != cls or (spr, frm) not in b['frames']: continue
        for idx, fno in b['frames'][(spr, frm)]:
            if idx not in b['model']: continue
            mdir = os.path.join(root, b['path'])
            for si, s in enumerate(read_md3(os.path.join(mdir, b['model'][idx]))):
                skin = b['surf'].get((idx, si)) or b['skin'].get(idx)
                if not skin or 'rsr_clear' in skin.lower(): continue
                t = texture(os.path.join(mdir, skin)); h, w = t.shape[:2]
                V = s['xyz'][min(fno, len(s['xyz']) - 1)] * np.array(b['scale'])
                for tri in s['tri']:
                    uv = s['st'][tri].mean(0)
                    col = t[int((uv[1] % 1) * (h - 1)), int((uv[0] % 1) * (w - 1))]
                    a, bb, c = (V[i][[0, 2, 1]] for i in tri)
                    tris.append((a, bb, c, col))
        break       # the first block that draws this frame is the gun; later ones are its add-ons in other states
    return tris

def shot(tris, W=300, H=150, ss=3, flip=False):
    """Draw the triangles, fitted to W x H with an 8 px margin. flip: the barrel points left in the mesh."""
    img = Image.new('RGBA', (W * ss, H * ss), (0, 0, 0, 0))
    if not tris: return img.resize((W, H))
    P = np.array([[t[0], t[1], t[2]] for t in tris])
    if flip: P[:, :, 0] *= -1
    xs, ys = P[:, :, 0], P[:, :, 1]
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    k = min((W - 16) / max(1e-6, x1 - x0), (H - 16) / max(1e-6, y1 - y0)) * ss
    ox = (W * ss - (x1 - x0) * k) / 2 - x0 * k; oy = (H * ss + (y1 - y0) * k) / 2 + y0 * k
    dr = ImageDraw.Draw(img)
    L = np.array([0.3, 0.75, 0.6]); L /= np.linalg.norm(L)
    a, b, c = P[:, 0], P[:, 1], P[:, 2]
    n = np.cross(b - a, c - a); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
    for i in np.argsort(P[:, :, 2].mean(1)):       # far (low depth) first
        s = 0.4 + 0.6 * abs(float(n[i] @ L))
        rgb = tuple(int(min(255, v * s * 1.2)) for v in tris[i][3])
        dr.polygon([(ox + q[0] * k, oy - q[1] * k) for q in P[i]], fill=rgb + (255,))
    return img.resize((W, H), Image.LANCZOS)

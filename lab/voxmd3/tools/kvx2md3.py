#!/usr/bin/env python3
"""kvx2md3.py: KVX voxel models -> MD3 + atlas skin, and the MODELDEF that swaps them in.

Built for BD22 VR Reloaded's voxel MODELDEF (MODELDEF.rsqvox / .rsqvox2: holder classes RSV_*, each frame a KVX from the
BD voxel pack). Stdlib + numpy + PIL only.

  python3 -I kvx2md3.py one  FILE.kvx OUT.md3 OUT.png [--skin PALETTE16x16.png] [--tpv 1] [--stretch 1.2]
  python3 -I kvx2md3.py check --pk3 A.pk3 ... --out DIR   (re-reads every MD3 + atlas: face set, colours, winding, edges)
  python3 -I kvx2md3.py pack --pk3 A.pk3 --pk3 B.pk3 ... --out DIR [--zip OUT.pk3] [--table OUT.md]
          (every MODELDEF lump in the pk3s whose Model is a .kvx is converted and re-emitted, holder and frames kept)

How each part follows QZD 17.3 (GZDoom 4.14.2) so the MD3 sits exactly where the voxel did:
- Read: R_LoadKVX (common/models/voxels.cpp): mip 0 only, pivot = 8.8 fixed / 256, palette = last 768 bytes (6 bit,
  expanded (c << 2) | (c >> 4), FVoxelTexture::CopyPixels).
- Faces: FVoxelModel::MakeSlabPolys (common/models/models_voxel.cpp:250-291) draws a face only where the slab's own
  cull bits say (1 -x, 2 +x, 4 -y, 8 +y, 16 top = -z, 32 bottom = +z). The same bits are used here, so the face SET is
  the engine's; only the tessellation differs (greedy merged rectangles, any colours, one atlas rectangle each).
  Faces sealed inside (no path from outside the model reaches either side without crossing a drawn face) are
  dropped, as nothing can see them in an opaque draw; merged rectangles may still run over them. --keep-sealed keeps them.
- Place: AddFace (models_voxel.cpp:203-241) puts voxel point (x,y,z) at model (x-Px, -z+Pz, -y+Py) (model y is up).
  The MD3 loader swaps file y/z (models_md3.cpp:282-283: Set(x, z, y)), so the MD3 file gets
  (x-Px, -(y-Py), -(z-Pz)) with z up.
- Stretch: RenderModel (r_data/models.cpp:195-199) scales every model's height by getAspectFactor/pixelstretch.
  A voxel's factor is the stretch itself (models_voxel.cpp:392, net 1.0); an MD3's is 1 (net 1/1.2). So the MD3's
  height is written x1.2 (MAPINFO pixelratio default, g_mapinfo.cpp:314) and the MODELDEF Scale stays the voxel's.
- Winding: with that y/z mirror the engine's front face is clockwise seen from outside in the z-up file (the riglab
  README section a lesson). The voxel's own triangles are wound the same way (AddFace index order), so culled styles
  (translucent, ForceCullBackFaces) cull the same faces.
- Normals: flat, one per face, outward, MD3 lat/lng packing as UnpackVector (models_md3.cpp:42-52) reads it.
- UV: each merged rectangle gets its own w*tpv x h*tpv texels in the atlas plus a 1 texel copy of its edge all
  round (--pad), UV corners on texel edges, so nearest filtering is exact and linear / mip 1 never bleeds a
  neighbour in. Colours: the MODELDEF's 16x16 skin (what the engine draws today; BD22 VR's rsqvox/*.png), else the
  KVX palette. Unused atlas texels are grown from their neighbours so mipmaps do not darken.
- One surface per model (one draw call, as the voxel). --split 4096 keeps the MD3 format's 4096 vertex limit
  for other tools (QZD does not enforce it; each extra surface is one more draw call).
"""
import argparse, io, os, re, struct, sys, zipfile
import numpy as np
from PIL import Image

PIXELSTRETCH = 1.2


# ---------------------------------------------------------------------------------------------------- KVX read
class KVX:
    def __init__(self, data, name='?'):
        self.name = name
        nb, X, Y, Z, px, py, pz = struct.unpack_from('<7i', data, 0)
        self.size = (X, Y, Z)
        self.pivot = (px / 256.0, py / 256.0, pz / 256.0)
        o = 28
        xoff = np.frombuffer(data, '<i4', X + 1, o).astype(np.int64); o += 4 * (X + 1)
        xyoff = np.frombuffer(data, '<u2', X * (Y + 1), o).reshape(X, Y + 1).astype(np.int64); o += 2 * X * (Y + 1)
        base = o
        self.palette = np.frombuffer(data[-768:], np.uint8).reshape(256, 3).astype(np.int32)
        self.slabs = []				# (x, y, ztop, zleng, cull, colours)
        for x in range(X):
            for y in range(Y):
                p = base + xoff[x] - xoff[0] + xyoff[x, y]
                e = base + xoff[x] - xoff[0] + xyoff[x, y + 1]
                while p < e:
                    zt, zl, cull = data[p], data[p + 1], data[p + 2]
                    self.slabs.append((x, y, zt, zl, cull, data[p + 3:p + 3 + zl]))
                    p += 3 + zl

    def palette_rgb(self):
        p = self.palette
        return ((p << 2) | (p >> 4)).astype(np.uint8)

    def engine_triangles(self):
        """What MakeSlabPolys builds: one quad per top/bottom per slab, one per open side per same-colour run."""
        q = 0
        for x, y, zt, zl, cull, cs in self.slabs:
            q += bool(cull & 16) + bool(cull & 32)
            sides = bin(cull & 15).count('1')
            if sides:
                runs = 1 + sum(1 for k in range(1, zl) if cs[k] != cs[k - 1])
                q += runs * sides
        return 2 * q

    def face_masks(self):
        """Six (X,Y,Z) int16 arrays of face colours (-1 = no face), one per direction, from the slab cull bits.
        Order: -x, +x, -y, +y, -z (top), +z (bottom)."""
        X, Y, Z = self.size
        m = -np.ones((6, X, Y, Z), np.int16)
        for x, y, zt, zl, cull, cs in self.slabs:
            if zl == 0:
                continue
            c = np.frombuffer(cs, np.uint8)
            for bit, d in ((1, 0), (2, 1), (4, 2), (8, 3)):
                if cull & bit:
                    m[d, x, y, zt:zt + zl] = c
            if cull & 16:
                m[4, x, y, zt] = c[0]
            if cull & 32:
                m[5, x, y, zt + zl - 1] = c[-1]
        return m

def visible_faces(masks):
    """Drops the engine faces nobody can see: a face stays if the cell on either side of it can be reached from outside
    the model without passing through any face the engine draws. Walls are the engine's own faces (not the voxels), so
    a hole in the engine's shell keeps what shows through it. Exact for opaque drawing; faces sealed inside (hollow
    interiors, back-to-back faces between slabs) are what goes."""
    D, X, Y, Z = masks.shape
    on = masks >= 0
    # wall[a][i,j,k]: a face on the boundary plane before cell (i,j,k) along axis a, in a grid padded by 1 cell all round
    shp = (X + 2, Y + 2, Z + 2)
    walls = []
    for a in range(3):
        w = np.zeros(tuple(n + (1 if k == a else 0) for k, n in enumerate(shp)), bool)
        lo = on[2 * a]; hi = on[2 * a + 1]
        # -a face of voxel c lies on plane c (padded c+1); +a face on plane c+1 (padded c+2)
        idx = [slice(1, 1 + X), slice(1, 1 + Y), slice(1, 1 + Z)]
        i1 = list(idx); i1[a] = slice(1, 1 + shp[a] - 2)
        i2 = list(idx); i2[a] = slice(2, 2 + shp[a] - 2)
        w[tuple(i1)] |= lo
        w[tuple(i2)] |= hi
        walls.append(w)
    reach = np.zeros(shp, bool)
    reach[0, :, :] = reach[-1, :, :] = True
    reach[:, 0, :] = reach[:, -1, :] = True
    reach[:, :, 0] = reach[:, :, -1] = True
    while True:
        old = reach.sum()
        for a in range(3):
            w = walls[a]
            n = shp[a]
            # move +a: from cell i to i+1 across plane i+1
            src = [slice(None)] * 3; dst = [slice(None)] * 3; pl = [slice(None)] * 3
            src[a] = slice(0, n - 1); dst[a] = slice(1, n); pl[a] = slice(1, n)
            reach[tuple(dst)] |= reach[tuple(src)] & ~w[tuple(pl)]
            reach[tuple(src)] |= reach[tuple(dst)] & ~w[tuple(pl)]
        if reach.sum() == old:
            break
    inner = reach[1:-1, 1:-1, 1:-1]
    keep = masks.copy()
    for d in range(6):
        a = d // 2
        front = np.zeros((X, Y, Z), bool)
        r = [slice(None)] * 3
        sl_src = [slice(1, 1 + X), slice(1, 1 + Y), slice(1, 1 + Z)]
        sl_src[a] = slice(0, shp[a] - 2) if d % 2 == 0 else slice(2, shp[a])
        front = reach[tuple(sl_src)]
        vis = front | inner
        keep[d][~vis] = -1
    return keep


# ---------------------------------------------------------------------------------------------------- greedy merge
def greedy2d(need, may=None):
    """need: 2D bool cells that must be covered; may: cells that may also be covered (sealed faces, never seen).
    Returns rectangles (r, c, h, w), rows first; no needed cell twice. Any colours merge (atlas)."""
    if may is None:
        may = need
    todo = need.copy()
    free = may | need			# coverable and not yet covered as needed
    H, W = need.shape
    out = []
    for r in np.nonzero(todo.any(1))[0]:
        c = 0
        while True:
            nz = np.nonzero(todo[r, c:])[0]
            if len(nz) == 0:
                break
            c += nz[0]
            w = 1
            while c + w < W and free[r, c + w]:
                w += 1
            h = 1
            while r + h < H and free[r + h, c:c + w].all():
                h += 1
            todo[r:r + h, c:c + w] = False
            free[r:r + h, c:c + w] &= ~need[r:r + h, c:c + w]
            out.append((r, c, h, w))
            c += w
    return out


def merge_faces(masks, allowed=None):
    """Returns quads: (d, layer, a1_0, a2_0, n1, n2) per direction d; a1/a2 = the two other axes in ascending order.
    masks: faces to draw; allowed: faces a quad may also cover (same planes, sealed so never seen)."""
    if allowed is None:
        allowed = masks
    quads = []
    for d in range(6):
        axis = d // 2
        md = np.moveaxis(masks[d], axis, 0) >= 0
        ma = np.moveaxis(allowed[d], axis, 0) >= 0
        if not md.any():
            continue
        for layer in np.nonzero(md.any((1, 2)))[0]:
            sl, al = md[layer], ma[layer]
            r1 = greedy2d(sl, al)
            r2 = greedy2d(sl.T, al.T)
            if len(r2) < len(r1):
                rects = [(c, r, w, h) for r, c, h, w in r2]
            else:
                rects = r1
            for r, c, h, w in rects:
                quads.append((d, int(layer), int(r), int(c), int(h), int(w)))
    return quads


# ---------------------------------------------------------------------------------------------------- atlas
def pack_rects(sizes):
    """Shelf packing with every rectangle laid flat (wider than tall), tallest first. sizes: list of (w, h).
    Returns (W, H, positions, turned): W and H powers of two, turned[i] = rectangle i is stored rotated 90 degrees."""
    turned = [h > w for w, h in sizes]
    flat = [(h, w) if t else (w, h) for (w, h), t in zip(sizes, turned)]
    area = sum(w * h for w, h in flat)
    maxw = max(w for w, h in flat)
    order = sorted(range(len(flat)), key=lambda i: (-flat[i][1], -flat[i][0]))
    best = None
    W = 1
    while W < maxw:
        W *= 2
    while W <= 8192:
        pos = [None] * len(flat)
        x = y = shelf = 0
        for i in order:
            w, h = flat[i]
            if x + w > W:
                y += shelf; x = 0; shelf = 0
            pos[i] = (x, y)
            x += w
            shelf = max(shelf, h)
        used = y + shelf
        H = 1
        while H < used:
            H *= 2
        if best is None or W * H < best[0] * best[1] or (W * H == best[0] * best[1] and abs(W - H) < abs(best[0] - best[1])):
            best = (W, H, pos)
        if W * W > 4 * area and W >= 2 * maxw:
            break
        W *= 2
    return best + (turned,)


# ---------------------------------------------------------------------------------------------------- build
NORMALS = {	# direction -> outward normal in MD3 file space (x, -y, -z of the voxel)
    0: (-1, 0, 0), 1: (1, 0, 0), 2: (0, 1, 0), 3: (0, -1, 0), 4: (0, 0, 1), 5: (0, 0, -1)}


def pack_normal(n):
    """MD3 lat/lng as models_md3.cpp UnpackVector reads it: nx = cos(lat) sin(lng), ny = sin(lat) sin(lng), nz = cos(lng)."""
    return {(1, 0, 0): (0 << 8) | 64, (-1, 0, 0): (128 << 8) | 64, (0, 1, 0): (64 << 8) | 64,
            (0, -1, 0): (192 << 8) | 64, (0, 0, 1): 0, (0, 0, -1): 128}[n]


class Mesh:
    pass


def build_mesh(kvx, tpv=1, pad=1, stretch=PIXELSTRETCH, sealed=False):
    full = kvx.face_masks()
    masks = full if sealed else visible_faces(full)
    quads = merge_faces(masks, full)
    sizes = [(w2 * tpv + 2 * pad, h1 * tpv + 2 * pad) for (d, L, a1, a2, h1, w2) in quads]
    W, H, pos, turned = pack_rects(sizes)
    idx = -np.ones((H, W), np.int16)		# palette index per atlas texel (-1 = unused)
    px, py, pz = kvx.pivot
    verts, uvs, norms, tris = [], [], [], []
    for qi, (d, L, a1, a2, n1, n2) in enumerate(quads):
        axis = d // 2
        others = [a for a in range(3) if a != axis]
        # colours of the rectangle: n1 along others[0], n2 along others[1]
        cols = np.moveaxis(full[d], axis, 0)[L][a1:a1 + n1, a2:a2 + n2]	# (n1, n2) colours, sealed cells too
        # atlas rect: texel u along others[1] (n2), v along others[0] (n1)
        rx, ry = pos[qi]
        block = np.repeat(np.repeat(cols, tpv, 0), tpv, 1)
        if turned[qi]:
            block = block.T		# stored rotated: texel u along others[0], v along others[1]
        block = np.pad(block, pad, mode='edge')
        idx[ry:ry + block.shape[0], rx:rx + block.shape[1]] = block
        plane = L + (1 if d % 2 == 1 else 0)
        corners = []
        for s1, s2 in ((0, 0), (1, 0), (1, 1), (0, 1)):
            p = [0, 0, 0]
            p[axis] = plane
            p[others[0]] = a1 + s1 * n1
            p[others[1]] = a2 + s2 * n2
            du, dv = (s1 * n1 * tpv, s2 * n2 * tpv) if turned[qi] else (s2 * n2 * tpv, s1 * n1 * tpv)
            u = (rx + pad + du) / W
            v = (ry + pad + dv) / H
            corners.append(((p[0] - px, -(p[1] - py), -(p[2] - pz) * stretch), (u, v)))
        nrm = NORMALS[d]
        p0, p1, p2 = (np.array(c[0]) for c in corners[:3])
        if np.dot(np.cross(p1 - p0, p2 - p0), nrm) > 0:	# engine front = clockwise from outside (cross points in)
            corners = corners[::-1]
        b = len(verts)
        for pt, uv in corners:
            verts.append(pt); uvs.append(uv); norms.append(nrm)
        tris.append((b, b + 1, b + 2)); tris.append((b, b + 2, b + 3))
    m = Mesh()
    m.verts = np.array(verts, np.float64); m.uvs = np.array(uvs, np.float32)
    m.norms = norms; m.tris = tris; m.atlas_idx = idx; m.W = W; m.H = H; m.quads = len(quads)
    return m


def atlas_image(mesh, rgb256):
    """rgb256: (256,3) uint8. Unused texels take the colour of the nearest rectangle (16 steps of growth, then the
    mean), so mipmapped filter modes average real colours at a distance instead of black."""
    img = np.zeros((mesh.H, mesh.W, 3), np.uint8)
    used = mesh.atlas_idx >= 0
    img[used] = rgb256[mesh.atlas_idx[used]]
    have = used.copy()
    for _ in range(16):
        if have.all():
            break
        grow = np.zeros_like(have)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            src = np.roll(have, (dy, dx), (0, 1))
            col = np.roll(img, (dy, dx), (0, 1))
            take = src & ~have & ~grow
            img[take] = col[take]
            grow |= take
        have |= grow
    if not have.all():
        img[~have] = img[used].mean(0).astype(np.uint8)
    return Image.fromarray(img, 'RGB')


# ---------------------------------------------------------------------------------------------------- MD3 write
def s64(x, n=64):
    return x.encode()[:n - 1].ljust(n, b'\0')


def md3_bytes(mesh, name, shader, split=0):
    q = np.round(mesh.verts * 64).astype(np.int64)
    if np.abs(q).max() > 32767:
        raise ValueError('%s: model too large for MD3 shorts' % name)
    packed_n = [pack_normal(n) for n in mesh.norms]
    nv = len(mesh.verts)
    step = nv if (not split or nv <= split) else split // 4 * 4
    surfs = []
    tris = np.array(mesh.tris, np.int64).reshape(-1, 3)
    for k in range(0, max(nv, 1), max(step, 4)):
        e = min(k + step, nv)
        t = tris[(tris[:, 0] >= k) & (tris[:, 0] < e)] - k
        sv = e - k; st = len(t)
        hdr = 108
        o_tri = hdr; o_sh = o_tri + st * 12; o_st = o_sh + 68; o_xyz = o_st + sv * 8; o_end = o_xyz + sv * 8
        s = b'IDP3' + s64('vox%d' % len(surfs)) + struct.pack('<10i', 0, 1, 1, sv, st, o_tri, o_sh, o_st, o_xyz, o_end)
        s += t.astype('<i4').tobytes()
        s += s64(shader) + struct.pack('<i', 0)
        s += mesh.uvs[k:e].astype('<f4').tobytes()
        xyzn = np.zeros((sv, 4), '<i2')
        xyzn[:, :3] = q[k:e]
        xyzn[:, 3] = np.array(packed_n[k:e], np.uint16).view(np.int16)
        s += xyzn.tobytes()
        surfs.append(s)
    mn = mesh.verts.min(0); mx = mesh.verts.max(0)
    radius = float(np.sqrt((np.maximum(np.abs(mn), np.abs(mx)) ** 2).sum()))
    frame = struct.pack('<3f3f3ff', *mn, *mx, 0, 0, 0, radius) + s64('frame0', 16)
    o_fr = 108; o_tags = o_fr + len(frame); o_surf = o_tags; o_end = o_surf + sum(map(len, surfs))
    head = b'IDP3' + struct.pack('<i', 15) + s64(name) + struct.pack('<9i', 0, 1, 0, len(surfs), 0, o_fr, o_tags, o_surf, o_end)
    return head + frame + b''.join(surfs), len(surfs)


def png_bytes(img):
    b = io.BytesIO(); img.save(b, 'PNG', optimize=True); return b.getvalue()


# ---------------------------------------------------------------------------------------------------- MODELDEF
BLOCK = re.compile(r'(?is)^[ \t]*Model[ \t]+([A-Za-z0-9_]+)[ \t]*\r?\n?[ \t]*\{(.*?)\}', re.M)


def strip_comments(text):
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)
    return re.sub(r'//[^\n]*', '', text)


def parse_blocks(text):
    """Yields (holder, body lines, model0 path, skin0 path) for MODELDEF blocks whose model 0 is a .kvx."""
    for m in BLOCK.finditer(strip_comments(text)):
        holder, body = m.group(1), m.group(2)
        lines = [l.strip() for l in body.splitlines() if l.strip()]
        path = ''; model = skin = None; other = []
        for l in lines:
            tok = re.findall(r'"[^"]*"|\S+', l)
            key = tok[0].lower()
            if key == 'path':
                path = tok[1].strip('"')
            elif key == 'model' and tok[1] == '0':
                model = tok[2].strip('"')
            elif key == 'skin' and tok[1] == '0':
                skin = tok[2].strip('"')
            else:
                other.append(l)
        if model and model.lower().endswith('.kvx'):
            full = (path.rstrip('/') + '/' + model) if path else model
            yield holder, other, full, skin, lines


class PK3Set:
    """Later pk3s win, as in the engine. Names are matched case-insensitively."""
    def __init__(self, paths):
        self.files = {}
        self.order = []
        for p in paths:
            z = zipfile.ZipFile(p)
            for n in z.namelist():
                if n.endswith('/'):
                    continue
                self.files[n.lower()] = (z, n)
                self.order.append((p, n))

    def read(self, name):
        z, n = self.files[name.lower()]
        return z.read(n)

    def has(self, name):
        return name.lower() in self.files

    def modeldefs(self):
        out = []
        seen = set()
        for p, n in self.order:
            base = n.split('/')[-1]
            if '/' not in n and base.lower().split('.')[0] == 'modeldef' and (p, n) not in seen:
                seen.add((p, n))
                out.append((os.path.basename(p), n, zipfile.ZipFile(p).read(n).decode('latin-1')))
        return out


def out_paths(kvxpath, skinpath):
    rel = kvxpath[len('models/'):] if kvxpath.lower().startswith('models/') else kvxpath
    stem = rel[:-4]
    md3 = 'models/rsqvoxmd3/' + stem + '.md3'
    kstem = os.path.basename(stem).lower()
    sstem = os.path.splitext(os.path.basename(skinpath))[0].lower() if skinpath else kstem
    png = 'models/rsqvoxmd3/' + stem + ('.png' if sstem == kstem else '__' + sstem + '.png')
    return md3, png


def cmd_pack(a):
    pk = PK3Set(a.pk3)
    os.makedirs(a.out, exist_ok=True)
    blocks = []
    for pkname, lump, text in pk.modeldefs():
        for holder, other, model, skin, lines in parse_blocks(text):
            blocks.append((pkname, lump, holder, other, model, skin))
    print('kvx blocks:', len(blocks), 'from', sorted(set((b[0], b[1]) for b in blocks)), file=sys.stderr)
    meshes = {}; written = {}; rows = []; notes = []; emit = []
    for pkname, lump, holder, other, model, skin in blocks:
        key = model.lower()
        if key not in meshes:
            kvx = KVX(pk.read(model), model)
            mesh = build_mesh(kvx, a.tpv, a.pad, a.stretch, a.keep_sealed)
            md3path, _ = out_paths(model, None)
            data, nsurf = md3_bytes(mesh, os.path.basename(md3path)[:-4], out_paths(model, skin)[1], a.split)
            written[md3path] = data
            meshes[key] = (kvx, mesh, md3path)
            rows.append((model, kvx.size, kvx.engine_triangles(), len(mesh.tris), mesh.W, mesh.H, nsurf, len(data)))
        kvx, mesh, md3path = meshes[key]
        _, pngpath = out_paths(model, skin)
        if pngpath not in written:
            own = kvx.palette_rgb()
            if skin and pk.has(skin):
                sk = np.array(Image.open(io.BytesIO(pk.read(skin))).convert('RGB'))
                if sk.shape[:2] != (16, 16):
                    raise ValueError('%s: skin %s is not 16x16' % (model, skin))
                rgb = sk.reshape(256, 3)
                used = np.unique(mesh.atlas_idx[mesh.atlas_idx >= 0])
                if not (rgb[used] == own[used]).all():
                    notes.append('%s: skin %s differs from the KVX palette (skin used, as the engine draws it)' % (model, skin))
            else:
                if skin:
                    notes.append('%s: skin %s not found, KVX palette used' % (model, skin))
                rgb = own
            written[pngpath] = png_bytes(atlas_image(mesh, rgb))
        emit.append((holder, other, md3path, pngpath))
    # MODELDEF: the same holders and frame lines, Model/Skin pointed at the MD3 + atlas. Later lump = wins.
    md = ['// GENERATED by tools/kvx2md3.py from %s. Do not edit; re-run the tool when BD22 VR Reloaded changes.' %
          ', '.join(sorted(set('%s:%s' % (b[0], b[1]) for b in blocks))),
          '// Each block repeats a voxel block of BD22 VR Reloaded (same holder class, frames, Scale, AngleOffset,',
          '// Rotating). Loaded after it, these win (r_data/models.cpp: the last FrameIndex for a class/sprite/frame is found',
          '// first). Model 0 is the KVX converted to an MD3 with the same pivot and axes; Skin 0 its atlas.', '']
    for holder, other, md3path, pngpath in emit:
        md.append('Model %s\n{\n\tModel 0 "%s"\n\tSkin 0 "%s"\n%s\n}\n' % (
            holder, md3path, pngpath, '\n'.join('\t' + l for l in other)))
    written['MODELDEF.rsqvoxmd3'] = '\n'.join(md).encode()
    for n, d in written.items():
        p = os.path.join(a.out, n); os.makedirs(os.path.dirname(p) or '.', exist_ok=True)
        open(p, 'wb').write(d)
    if a.zip:
        with zipfile.ZipFile(a.zip, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
            for n in sorted(written):
                z.writestr(n, written[n])
    te = sum(r[2] for r in rows); tm = sum(r[3] for r in rows)
    lines = ['| KVX | voxels (x y z) | engine tris | MD3 tris | cut | atlas | MD3 bytes |', '|---|---|---|---|---|---|---|']
    for r in sorted(rows, key=lambda r: -r[2]):
        lines.append('| %s | %dx%dx%d | %d | %d | %.1fx | %dx%d | %d |' % (
            r[0].split('/')[-1], *r[1], r[2], r[3], r[2] / max(r[3], 1), r[4], r[5], r[7]))
    lines.append('| **all %d** | | **%d** | **%d** | **%.1fx** | | %d |' % (len(rows), te, tm, te / max(tm, 1), sum(r[7] for r in rows)))
    if a.table:
        open(a.table, 'w').write('\n'.join(lines) + '\n')
    print('models %d  blocks %d  engine tris %d  md3 tris %d  (%.2fx)  files %d' % (len(rows), len(emit), te, tm, te / max(tm, 1), len(written)))
    for n in notes:
        print('NOTE', n)


def cmd_one(a):
    kvx = KVX(open(a.kvx, 'rb').read(), a.kvx)
    mesh = build_mesh(kvx, a.tpv, a.pad, a.stretch, a.keep_sealed)
    rgb = kvx.palette_rgb()
    if a.skin:
        rgb = np.array(Image.open(a.skin).convert('RGB')).reshape(256, 3)
    data, ns = md3_bytes(mesh, os.path.basename(a.md3)[:-4], os.path.basename(a.png), a.split)
    open(a.md3, 'wb').write(data)
    atlas_image(mesh, rgb).save(a.png, optimize=True)
    print('%s: %dx%dx%d engine %d tris -> %d tris, atlas %dx%d, %d surface(s)' % (
        a.kvx, *kvx.size, kvx.engine_triangles(), len(mesh.tris), mesh.W, mesh.H, ns))


# ---------------------------------------------------------------------------------------------------- check
def read_md3(data):
    """-> verts (n,3) float, uvs (n,2), packed normals (n,), tris (m,3), per surface concatenated."""
    nsurf, = struct.unpack_from('<i', data, 84); osurf, = struct.unpack_from('<i', data, 100)
    V, U, N, T = [], [], [], []
    base = 0
    for _ in range(nsurf):
        nv, nt, otri, osh, ost, oxyz, oend = struct.unpack_from('<7i', data, osurf + 80)
        t = np.frombuffer(data, '<i4', nt * 3, osurf + otri).reshape(-1, 3) + base
        uv = np.frombuffer(data, '<f4', nv * 2, osurf + ost).reshape(-1, 2)
        x = np.frombuffer(data, '<i2', nv * 4, osurf + oxyz).reshape(-1, 4)
        V.append(x[:, :3] / 64.0); U.append(uv); N.append(x[:, 3].view(np.uint16)); T.append(t)
        base += nv; osurf += oend
    return np.concatenate(V), np.concatenate(U), np.concatenate(N), np.concatenate(T)


def unpack_normal(p):
    lat = ((p >> 8) & 255) * np.pi / 128; lng = (p & 255) * np.pi / 128
    return np.array([np.cos(lat) * np.sin(lng), np.sin(lat) * np.sin(lng), np.cos(lng)])


def check_model(kvx, md3data, atlas, rgb256, stretch=PIXELSTRETCH, pad=1):
    """Every engine face (MakeSlabPolys' set, from the cull bits) must be covered once by the MD3, in its colour, on the
    outside, wound as the engine winds; nothing else may be drawn. Only sealed faces (visible_faces) may be left out. Returns a list of problems (empty = exact)."""
    errs = []
    masks = kvx.face_masks()
    seen = visible_faces(masks)
    V, U, N, T = read_md3(md3data)
    px, py, pz = kvx.pivot
    vox = np.stack([V[:, 0] + px, -V[:, 1] + py, -V[:, 2] / stretch + pz], 1)	# back to voxel space
    got = -np.ones_like(masks)
    hits = np.zeros(masks.shape, np.int16)
    A = np.array(atlas.convert('RGB')); H, W = A.shape[:2]
    occ = np.zeros((H, W), np.int16)
    if len(T) % 2:
        errs.append('odd triangle count')
    for qi in range(0, len(T), 2):
        t0, t1 = T[qi], T[qi + 1]
        ids = sorted(set(t0) | set(t1))
        if len(ids) != 4:
            errs.append('quad %d is not 4 vertices' % qi); continue
        n = unpack_normal(int(N[ids[0]]))
        axis = int(np.argmax(np.abs(n))); d = axis * 2 + (1 if n[axis] > 0 else 0)
        nv = np.array(n)
        if d // 2 == 1 or d // 2 == 2:	# file normal -> voxel direction: y and z flip
            d = axis * 2 + (0 if n[axis] > 0 else 1)
        for t in (t0, t1):
            p = V[t]
            if np.dot(np.cross(p[1] - p[0], p[2] - p[0]), nv) >= 0:
                errs.append('quad %d wound the wrong way' % qi); break
        P = vox[ids]
        if np.abs(P - np.round(P)).max() > 0.02:
            errs.append('quad %d off the voxel grid by %.3f' % (qi, np.abs(P - np.round(P)).max())); continue
        P = np.round(P).astype(int)
        lo = P.min(0); hi = P.max(0)
        if lo[axis] != hi[axis]:
            errs.append('quad %d not flat' % qi); continue
        layer = lo[axis] - (1 if d % 2 else 0)
        o = [a for a in range(3) if a != axis]
        uvs = U[ids]
        # affine map voxel (a, b) -> uv from three corners
        M = np.c_[P[:, o], np.ones(4)]
        coef, *_ = np.linalg.lstsq(M, uvs, rcond=None)
        for a in range(lo[o[0]], hi[o[0]]):
            for b in range(lo[o[1]], hi[o[1]]):
                u, v = np.array([a + 0.5, b + 0.5, 1.0]) @ coef
                tx, ty = int(u * W), int(v * H)
                cell = [0, 0, 0]; cell[axis] = layer; cell[o[0]] = a; cell[o[1]] = b
                cell = tuple(cell)
                if not all(0 <= cell[k] < kvx.size[k] for k in range(3)):
                    errs.append('quad %d outside the model' % qi); continue
                hits[(d,) + cell] += 1
                got[(d,) + cell] = 0
                want = masks[(d,) + cell]
                if want < 0:
                    continue
                if tuple(A[ty, tx]) != tuple(rgb256[want]):
                    errs.append('colour at %s dir %d: %s != %s' % (cell, d, tuple(A[ty, tx]), tuple(rgb256[want])))
        ux = np.round(uvs[:, 0] * W).astype(int); vy = np.round(uvs[:, 1] * H).astype(int)
        if np.abs(uvs[:, 0] * W - ux).max() > 1e-3 or np.abs(uvs[:, 1] * H - vy).max() > 1e-3:
            errs.append('quad %d UV not on texel edges' % qi)
        x0, y0 = ux.min() - pad, vy.min() - pad; x1, y1 = ux.max() - 1 + pad, vy.max() - 1 + pad	# rect + edge copy
        if pad == 0:
            occ[y0:y1 + 1, x0:x1 + 1] += 1
        elif x0 < 0 or y0 < 0 or x1 >= W or y1 >= H:
            errs.append('quad %d padding off the atlas' % qi)
        else:
            occ[y0:y1 + 1, x0:x1 + 1] += 1
            inner = A[y0 + pad:y1 - pad + 1, x0 + pad:x1 - pad + 1]
            ring = np.pad(inner, ((pad, pad), (pad, pad), (0, 0)), mode='edge')
            if not (A[y0:y1 + 1, x0:x1 + 1] == ring).all():
                errs.append('quad %d edge copy differs' % qi)
    extra = int(((hits > 0) & (masks < 0)).sum()); missing = int(((hits == 0) & (seen >= 0)).sum())
    double = int(((hits > 1) & (seen >= 0)).sum())
    if extra: errs.append('%d faces the engine does not draw' % extra)
    if missing: errs.append('%d visible engine faces missing' % missing)
    if double: errs.append('%d faces drawn twice' % double)
    if (occ > 1).any(): errs.append('atlas rectangles overlap (%d texels)' % int((occ > 1).sum()))
    return errs


def cmd_check(a):
    pk = PK3Set(a.pk3)
    pairs = {}
    for pkname, lump, text in pk.modeldefs():
        for holder, other, model, skin, lines in parse_blocks(text):
            md3p, pngp = out_paths(model, skin)
            pairs[(md3p, pngp)] = (model, skin)
    bad = 0
    for (md3p, pngp), (model, skin) in sorted(pairs.items()):
        kvx = KVX(pk.read(model), model)
        rgb = kvx.palette_rgb()
        if skin and pk.has(skin):
            rgb = np.array(Image.open(io.BytesIO(pk.read(skin))).convert('RGB')).reshape(256, 3)
        errs = check_model(kvx, open(os.path.join(a.out, md3p), 'rb').read(), Image.open(os.path.join(a.out, pngp)), rgb, a.stretch, a.pad)
        if errs:
            bad += 1
            print('FAIL', md3p, pngp, '; '.join(errs[:5]), '(%d)' % len(errs))
    print('checked %d model/skin pairs: %d exact, %d failed' % (len(pairs), len(pairs) - bad, bad))
    sys.exit(1 if bad else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest='cmd', required=True)
    for p in (sub.add_parser('one'), sub.add_parser('pack'), sub.add_parser('check')):
        p.add_argument('--tpv', type=int, default=1, help='atlas texels per voxel edge (default 1)')
        p.add_argument('--stretch', type=float, default=PIXELSTRETCH, help='height factor, the map pixelratio (1.2)')
        p.add_argument('--split', type=int, default=0, help='max vertices per MD3 surface (0 = one surface)')
        p.add_argument('--pad', type=int, default=1, help='atlas texels of edge copy round each rectangle (default 1; 0 = nearest filtering only)')
        p.add_argument('--keep-sealed', action='store_true', help='keep faces sealed inside the model (the engine draws them)')
    o = sub.choices['one']; o.add_argument('kvx'); o.add_argument('md3'); o.add_argument('png'); o.add_argument('--skin')
    p = sub.choices['pack']; p.add_argument('--pk3', action='append', required=True)
    p.add_argument('--out', required=True); p.add_argument('--zip'); p.add_argument('--table')
    c = sub.choices['check']; c.add_argument('--pk3', action='append', required=True); c.add_argument('--out', required=True)
    a = ap.parse_args()
    {'one': cmd_one, 'pack': cmd_pack, 'check': cmd_check}[a.cmd](a)


if __name__ == '__main__':
    main()

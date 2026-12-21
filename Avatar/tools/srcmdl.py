# Minimal Valve Source model reader: MDL (structure, materials) + VVD (vertices) + VTX (triangles) + VTF (textures).
import struct, numpy as np, io
from PIL import Image

def read_vvd(path):
    d = open(path, 'rb').read()
    idn, ver, chk, nlod = struct.unpack_from('<4i', d, 0)
    lodverts = struct.unpack_from('<8i', d, 16)
    nfix, fixstart, vstart, tstart = struct.unpack_from('<4i', d, 48)
    dt = np.dtype([('w', '<f4', 3), ('b', 'u1', 3), ('nb', 'u1'), ('pos', '<f4', 3), ('nrm', '<f4', 3), ('uv', '<f4', 2)])
    allv = np.frombuffer(d, dt, count=(tstart - vstart) // 48, offset=vstart)
    if nfix:
        parts = []
        for i in range(nfix):
            lod, src, n = struct.unpack_from('<3i', d, fixstart + 12 * i)
            parts.append(allv[src:src + n])          # lod 0 wants every fixup
        allv = np.concatenate(parts)
    else:
        allv = allv[:lodverts[0]]
    return allv

def cstr(d, o):
    e = d.index(b'\0', o); return d[o:e].decode('latin1')

def read_mdl(path):
    d = open(path, 'rb').read()
    ver = struct.unpack_from('<i', d, 4)[0]
    numbones = struct.unpack_from('<i', d, 156)[0]
    ntex, texidx, ncd, cdidx = struct.unpack_from('<4i', d, 204)
    nskinref, nskinfam, skinidx, nbp, bpidx = struct.unpack_from('<5i', d, 220)
    tex = [cstr(d, texidx + 64 * i + struct.unpack_from('<i', d, texidx + 64 * i)[0]) for i in range(ntex)]
    cds = [cstr(d, struct.unpack_from('<i', d, cdidx + 4 * i)[0]) for i in range(ncd)]
    skin0 = struct.unpack_from('<%dh' % nskinref, d, skinidx) if nskinref else ()
    bodyparts = []
    for b in range(nbp):
        bo = bpidx + 16 * b
        nameo, nmodels, base, modelidx = struct.unpack_from('<4i', d, bo)
        models = []
        for m in range(nmodels):
            mo = bo + modelidx + 148 * m
            nmesh, meshidx, nverts, vertidx = struct.unpack_from('<4i', d, mo + 72)
            meshes = []
            for k in range(nmesh):
                me = mo + meshidx + 116 * k
                material, _, mverts, voff = struct.unpack_from('<4i', d, me)
                meshes.append(dict(material=material, numverts=mverts, vertexoffset=voff))
            models.append(dict(name=cstr(d, mo), numverts=nverts, vertexindex=vertidx // 48, meshes=meshes))
        bodyparts.append(dict(name=cstr(d, bo + nameo), models=models))
    return dict(version=ver, numbones=numbones, textures=tex, cdtextures=cds, skin0=skin0, bodyparts=bodyparts)

def read_vtx(path, mdl):
    """Triangles of LOD 0, first model of every body part. Returns list of (material, Nx3 global vertex indices)."""
    d = open(path, 'rb').read()
    ver = struct.unpack_from('<i', d, 0)[0]
    nbp, bpo = struct.unpack_from('<2i', d, 28)
    sg_size = 33 if mdl['version'] >= 49 else 25
    out = []
    for b in range(nbp):
        bo = bpo + 8 * b
        nmodels, mo_rel = struct.unpack_from('<2i', d, bo)
        for m in range(min(nmodels, 1)):                       # body group choice 0
            mo = bo + mo_rel + 8 * m
            nlods, lod_rel = struct.unpack_from('<2i', d, mo)
            lo = mo + lod_rel                                  # LOD 0
            nmesh, mesh_rel = struct.unpack_from('<2i', d, lo)
            mm = mdl['bodyparts'][b]['models'][m]
            for k in range(nmesh):
                me = lo + mesh_rel + 9 * k
                nsg, sg_rel = struct.unpack_from('<2i', d, me)
                mesh = mm['meshes'][k]
                base = mm['vertexindex'] + mesh['vertexoffset']
                for s in range(nsg):
                    so = me + sg_rel + sg_size * s
                    nv, vo, ni, io_, ns, sto = struct.unpack_from('<6i', d, so)
                    vt = np.frombuffer(d, np.dtype([('bw', 'u1', 3), ('nb', 'u1'), ('orig', '<u2'), ('bid', 'u1', 3)]), nv, so + vo)
                    idx = np.frombuffer(d, '<u2', ni, so + io_)
                    tri = (vt['orig'][idx].astype(np.int64) + base).reshape(-1, 3)
                    out.append((mesh['material'], tri))
    return out

def read_vtf(path):
    d = open(path, 'rb').read()
    assert d[:4] == b'VTF\0'
    vmaj, vmin, hsize = struct.unpack_from('<3I', d, 4)
    w, h, flags, frames, first = struct.unpack_from('<HHIHH', d, 16)
    fmt, mips = struct.unpack_from('<IB', d, 52)
    bpp = {0: 4, 1: 4, 2: 3, 3: 3, 11: 4, 12: 4, 16: 4}
    if fmt in (13, 14, 15):
        blk = 8 if fmt == 13 else 16
        size = max(1, (w + 3) // 4) * max(1, (h + 3) // 4) * blk
        raw = d[len(d) - size * frames: len(d) - size * (frames - 1)] if frames > 1 else d[-size:]
        four = {13: b'DXT1', 14: b'DXT3', 15: b'DXT5'}[fmt]
        hdr = struct.pack('<4s7I44x', b'DDS ', 124, 0x81007, h, w, size, 0, 1)
        hdr += struct.pack('<2I4s5I', 32, 4, four, 0, 0, 0, 0, 0) + struct.pack('<5I', 0x1000, 0, 0, 0, 0)
        return Image.open(io.BytesIO(hdr + raw)).convert('RGBA'), fmt
    size = w * h * bpp[fmt]
    raw = np.frombuffer(d[-size:], 'u1').reshape(h, w, bpp[fmt])
    order = {0: [0, 1, 2, 3], 1: [3, 2, 1, 0], 2: [0, 1, 2], 3: [2, 1, 0], 11: [1, 2, 3, 0], 12: [2, 1, 0, 3], 16: [2, 1, 0]}[fmt]
    img = raw[..., order]
    if img.shape[2] == 3: img = np.dstack([img, np.full((h, w), 255, 'u1')])
    if fmt == 16: img[..., 3] = 255
    return Image.fromarray(np.ascontiguousarray(img), 'RGBA'), fmt

def read_bones(path):
    """Bones with their bind-pose world matrices (4x4, bone->world), from poseToBone."""
    d = open(path, 'rb').read()
    nb, bi = struct.unpack_from('<2i', d, 156)
    bones = []
    for i in range(nb):
        o = bi + 216 * i
        nameo, parent = struct.unpack_from('<2i', d, o)
        p2b = np.array(struct.unpack_from('<12f', d, o + 96), dtype=np.float64).reshape(3, 4)
        m = np.eye(4); m[:3, :] = p2b
        bones.append(dict(name=cstr(d, o + nameo), parent=parent, world=np.linalg.inv(m)))
    return bones

# TOOL ONLY, never ships. Reads a Valve Source model (.mdl + .vvd + .dx90.vtx) as RS_Avatar keeps its bodies:
# bones (bind pose), vertices with bone weights, triangles by material. For RSQ Arcade Systems' title marine:
# QuestZDoom 17.3 does not load Source models, so tools/arcade/bake_marine.py poses the body here and writes MD3.
import struct
import numpy as np


def cstr(d, o):
    e = d.index(b'\0', o)
    return d[o:e].decode('latin1')


def quat_mat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


class Model:
    pass


def load(mdl_path, vvd_path, vtx_path):
    m = Model()
    d = open(mdl_path, 'rb').read()
    assert d[:4] == b'IDST', d[:4]
    m.version = struct.unpack_from('<i', d, 4)[0]
    nb, bi = struct.unpack_from('<ii', d, 156)
    ntex, texi, ncd, cdi = struct.unpack_from('<iiii', d, 204)
    nbp, bpi = struct.unpack_from('<ii', d, 232)
    # bones
    m.bone_names, m.parent, local = [], [], []
    for i in range(nb):
        o = bi + i * 216
        ni, par = struct.unpack_from('<ii', d, o)
        pos = struct.unpack_from('<3f', d, o + 32)
        quat = struct.unpack_from('<4f', d, o + 44)
        m.bone_names.append(cstr(d, o + ni))
        m.parent.append(par)
        M = np.eye(4)
        M[:3, :3] = quat_mat(quat)
        M[:3, 3] = pos
        local.append(M)
    m.local = local
    m.world = world_of(m.parent, local)
    # materials
    m.materials = [cstr(d, texi + i * 64 + struct.unpack_from('<i', d, texi + i * 64)[0]) for i in range(ntex)]
    m.cdpaths = [cstr(d, struct.unpack_from('<i', d, cdi + i * 4)[0]) for i in range(ncd)]
    # body parts -> models -> meshes (material, first vertex)
    meshes = []     # per bodypart, per model: list of (material, global first vertex)
    for b in range(nbp):
        o = bpi + b * 16
        _, nmod, _, modi = struct.unpack_from('<iiii', d, o)
        mods = []
        for k in range(nmod):
            mo = o + modi + k * 148
            nmesh, meshi, nverts, verti = struct.unpack_from('<iiii', d, mo + 72)
            ms = []
            for j in range(nmesh):
                me = mo + meshi + j * 116
                mat, _, nv, voff = struct.unpack_from('<iiii', d, me)
                ms.append((mat, verti // 48 + voff, nv))
            mods.append(ms)
        meshes.append(mods)
    # vertices (LOD 0, fixups applied)
    v = open(vvd_path, 'rb').read()
    assert v[:4] == b'IDSV'
    nlod = struct.unpack_from('<i', v, 12)[0]
    lodverts = struct.unpack_from('<8i', v, 16)
    nfix, fixo, vo, _ = struct.unpack_from('<iiii', v, 48)
    dt = np.dtype([('w', '<f4', 3), ('b', 'u1', 3), ('n', 'u1'), ('pos', '<f4', 3), ('nrm', '<f4', 3), ('uv', '<f4', 2)])
    raw = np.frombuffer(v, dt, count=(len(v) - vo) // 48 if nfix else lodverts[0], offset=vo)
    if nfix:
        parts = []
        for i in range(nfix):
            lod, src, n = struct.unpack_from('<iii', v, fixo + i * 12)
            if lod >= 0:
                parts.append(raw[src:src + n])
        raw = np.concatenate(parts)
    m.verts = raw
    # triangles (LOD 0)
    t = open(vtx_path, 'rb').read()
    nbp2, bpo = struct.unpack_from('<ii', t, 28)
    m.tris = {}     # material index -> list of (a, b, c) global vertex indices
    SG, ST = (33, 35) if m.version >= 49 else (25, 27)   # v49 adds two topology fields to both headers
    for b in range(nbp2):
        bo = bpo + b * 8
        nmod, modo = struct.unpack_from('<ii', t, bo)
        for k in range(nmod):
            mo = bo + modo + k * 8
            nl, lo = struct.unpack_from('<ii', t, mo)
            lod0 = mo + lo
            nmesh, mesho = struct.unpack_from('<ii', t, lod0)
            for j in range(nmesh):
                me = lod0 + mesho + j * 9
                nsg, sgo = struct.unpack_from('<ii', t, me)
                mat, first, _ = meshes[b][k][j]
                for g in range(nsg):
                    sg = me + sgo + g * SG
                    nv, vo2, ni, io, ns, so = struct.unpack_from('<6i', t, sg)
                    vid = np.frombuffer(t, np.dtype([('p', 'u1', 4), ('id', '<u2'), ('q', 'u1', 3)]), nv, sg + vo2)['id'].astype(np.int64) + first
                    idx = np.frombuffer(t, '<u2', ni, sg + io)
                    for s in range(ns):
                        st = sg + so + s * ST
                        sni, sio, snv, svo = struct.unpack_from('<4i', t, st)
                        flags = t[st + 18]
                        ii = idx[sio:sio + sni]
                        if flags & 2:   # a strip
                            for q in range(len(ii) - 2):
                                a, bb, c = ii[q], ii[q + 1], ii[q + 2]
                                tri = (a, bb, c) if q % 2 == 0 else (bb, a, c)
                                m.tris.setdefault(mat, []).append(tuple(vid[list(tri)]))
                        else:           # a triangle list
                            for q in range(0, len(ii) - 2, 3):
                                m.tris.setdefault(mat, []).append(tuple(vid[ii[q:q + 3]]))
    return m


def world_of(parent, local):
    W = []
    for i, L in enumerate(local):
        W.append(L if parent[i] < 0 else W[parent[i]] @ L)
    return W


def skin(m, local):
    """Vertex positions and normals for a set of local bone matrices (linear blend skinning)."""
    W = world_of(m.parent, local)
    S = np.stack([W[i] @ np.linalg.inv(m.world[i]) for i in range(len(W))])
    v = m.verts
    P = np.concatenate([v['pos'], np.ones((len(v), 1), np.float32)], 1)
    out = np.zeros((len(v), 3))
    nrm = np.zeros((len(v), 3))
    for k in range(3):
        on = (v['n'] > k)
        w = np.where(on, v['w'][:, k], 0.0)[:, None]
        Sk = S[v['b'][:, k]]
        out += w * np.einsum('nij,nj->ni', Sk, P)[:, :3]
        nrm += w * np.einsum('nij,nj->ni', Sk[:, :3, :3], v['nrm'])
    ln = np.linalg.norm(nrm, axis=1, keepdims=True)
    return out, nrm / np.where(ln > 0, ln, 1)

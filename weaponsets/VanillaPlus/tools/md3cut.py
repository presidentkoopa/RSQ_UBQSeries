"""md3cut: read an md3 (every surface, one frame), take some surfaces, move their vertices, write a one-frame md3.
read(path) -> list of surfaces {name, shader, tris (n,3), st (n,2), xyz (frames,n,3) md3 units, nrm (frames,n) packed}
write(path, surfs, frame=0) -- each surf's xyz[frame] (or 'v' if given) and its packed normals (or 'n' if given)."""
import struct, math, numpy as np

def read(path):
    d = open(path, 'rb').read()
    nf, ntag, ns = struct.unpack('<iii', d[76:88]); osurf = struct.unpack('<i', d[100:104])[0]
    out = []; o = osurf
    for s in range(ns):
        name = d[o + 4:o + 68].split(b'\0')[0].decode(errors='replace')
        fl, snf, nsh, nv, ntri, otri, osh, ost, oxyz, send = struct.unpack('<10i', d[o + 68:o + 108])
        shader = d[o + osh:o + osh + 64].split(b'\0')[0].decode(errors='replace') if nsh else ''
        tris = np.frombuffer(d, '<i4', ntri * 3, o + otri).reshape(ntri, 3).copy()
        st = np.frombuffer(d, '<f4', nv * 2, o + ost).reshape(nv, 2).copy()
        raw = np.frombuffer(d, '<i2', snf * nv * 4, o + oxyz).reshape(snf, nv, 4)
        xyz = raw[:, :, :3].astype(float) / 64.0
        nrm = raw[:, :, 3].view('<u2').copy()
        out.append(dict(name=name, shader=shader, tris=tris, st=st, xyz=xyz, nrm=nrm))
        o += send
    return out

def unpack_n(n):
    lat = (n >> 8 & 255) * 2 * math.pi / 255; lng = (n & 255) * 2 * math.pi / 255
    return np.stack([np.cos(lat) * np.sin(lng), np.sin(lat) * np.sin(lng), np.cos(lng)], -1)

def pack_n(v):
    v = v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
    lat = np.arctan2(v[..., 1], v[..., 0]) * 255 / (2 * math.pi); lng = np.arccos(np.clip(v[..., 2], -1, 1)) * 255 / (2 * math.pi)
    return ((np.round(lat).astype(int) & 255) << 8 | (np.round(lng).astype(int) & 255)).astype('<u2')

def write(path, surfs, frame=0):
    body = b''; allv = []
    sb = []
    for s in surfs:
        v = np.asarray(s.get('v', s['xyz'][frame]), float); allv.append(v)
        n = s.get('n', s['nrm'][frame])
        q = np.round(v * 64).astype(int)
        if np.abs(q).max() > 32767: raise SystemExit('md3cut: %s out of int16 range' % path)
        nv, ntri = len(v), len(s['tris'])
        hdr_len = 108; sh = struct.pack('<64si', s['shader'].encode()[:63], 0)
        otri = hdr_len + len(sh); ost = otri + ntri * 12; oxyz = ost + nv * 8; oend = oxyz + nv * 8
        xyzn = np.zeros((nv, 4), '<i2'); xyzn[:, :3] = q; xyzn[:, 3] = np.asarray(n).astype('<u2').view('<i2')
        sb.append(struct.pack('<4s64s10i', b'IDP3', s['name'].encode()[:63], 0, 1, 1, nv, ntri, otri, hdr_len, ost, oxyz, oend)
                  + sh + s['tris'].astype('<i4').tobytes() + s['st'].astype('<f4').tobytes() + xyzn.tobytes())
    V = np.vstack(allv); mn, mx = V.min(0), V.max(0); c = (mn + mx) / 2; r = float(np.linalg.norm(V - c, axis=1).max())
    frm = struct.pack('<10f16s', *mn, *mx, *c, r, b'frame0')
    ofr = 108; otag = ofr + len(frm); osurf = otag; surf_bytes = b''.join(sb); oeof = osurf + len(surf_bytes)
    hdr = struct.pack('<4si64si4i4i', b'IDP3', 15, b'rsvp', 0, 1, 0, len(surfs), 0, ofr, otag, osurf, oeof)
    open(path, 'wb').write(hdr + frm + surf_bytes)

def transformed(s, frame, M, t):
    """a copy of surface s at frame with vertices M v + t and normals turned by M (inverse transpose)"""
    v = s['xyz'][frame] @ np.asarray(M).T + t
    nn = unpack_n(s['nrm'][frame].astype(int)) @ np.linalg.inv(np.asarray(M)).T
    c = dict(s); c['v'] = v; c['n'] = pack_n(nn); return c

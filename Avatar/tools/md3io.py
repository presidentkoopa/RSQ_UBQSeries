# MD3 writer and reader, matching the engine's loader (models_md3.cpp): x forward, y left, z up, 1/64 unit, lat/long normals.
import struct, math, numpy as np
def _name(s, n=64): b = s.encode()[:n - 1]; return b + b'\0' * (n - len(b))
def pack_normal(n):
    n = n / max(np.linalg.norm(n), 1e-9)
    lng = int(round(math.acos(max(-1.0, min(1.0, n[2]))) * 128 / math.pi)) & 0xff
    lat = int(round(math.atan2(n[1], n[0]) * 128 / math.pi)) & 0xff
    return (lat << 8) | lng
def write_md3(path, frames_pos, frames_nrm, uv, tris, skin, frame_names=None, name='rsqav'):
    """frames_pos, frames_nrm: [nframes][nverts,3]; one surface."""
    nf = len(frames_pos); nv = len(uv); nt = len(tris)
    assert nv <= 4096 and nt <= 8192, (nv, nt)
    fr = b''
    for i, p in enumerate(frames_pos):
        assert np.abs(p).max() < 511.9, 'vertex out of the MD3 range'
        mn, mx = p.min(0), p.max(0)
        fr += struct.pack('<10f', *mn, *mx, 0, 0, 0, float(np.linalg.norm(p, axis=1).max())) + _name(frame_names[i] if frame_names else 'f%d' % i, 16)
    tri_b = np.asarray(tris, '<i4').tobytes()
    sh_b = _name(skin) + struct.pack('<i', 0)
    st_b = np.asarray(uv, '<f4').tobytes()
    vb = bytearray()
    for p, n in zip(frames_pos, frames_nrm):
        q = np.clip(np.round(p * 64), -32767, 32767).astype('<i2')
        pk = np.array([pack_normal(x) for x in n], '<u2')
        a = np.zeros(nv, dtype=[('x', '<i2'), ('y', '<i2'), ('z', '<i2'), ('n', '<u2')])
        a['x'], a['y'], a['z'], a['n'] = q[:, 0], q[:, 1], q[:, 2], pk
        vb += a.tobytes()
    o_tri = 108; o_sh = o_tri + len(tri_b); o_st = o_sh + len(sh_b); o_xyz = o_st + len(st_b); o_end = o_xyz + len(vb)
    surf = struct.pack('<4s', b'IDP3') + _name(name) + struct.pack('<10i', 0, nf, 1, nv, nt, o_tri, o_sh, o_st, o_xyz, o_end) + tri_b + sh_b + st_b + bytes(vb)
    o_frames = 108; o_tags = o_frames + len(fr); o_surf = o_tags
    hdr = struct.pack('<4si', b'IDP3', 15) + _name(name) + struct.pack('<9i', 0, nf, 0, 1, 0, o_frames, o_tags, o_surf, o_surf + len(surf))
    open(path, 'wb').write(hdr + fr + surf)
def read_md3(path):
    d = open(path, 'rb').read()
    magic, ver = struct.unpack_from('<4si', d, 0); assert magic == b'IDP3' and ver == 15
    fl, nf, ntag, nsurf, nskin, of, ot, osf, oe = struct.unpack_from('<9i', d, 72)
    s = osf
    sfl, snf, nsh, nv, nt, otri, osh, ost, oxyz, oend = struct.unpack_from('<10i', d, s + 68)
    tris = np.frombuffer(d, '<i4', nt * 3, s + otri).reshape(-1, 3).astype(np.int64)
    uv = np.frombuffer(d, '<f4', nv * 2, s + ost).reshape(-1, 2)
    a = np.frombuffer(d, dtype=[('x', '<i2'), ('y', '<i2'), ('z', '<i2'), ('n', '<u2')], count=nv * nf, offset=s + oxyz).reshape(nf, nv)
    pos = np.stack([a['x'], a['y'], a['z']], 2) / 64.0
    lat = ((a['n'] >> 8) & 0xff) * math.pi / 128; lng = (a['n'] & 0xff) * math.pi / 128
    nrm = np.stack([np.cos(lat) * np.sin(lng), np.sin(lat) * np.sin(lng), np.cos(lng)], 2)
    names = [d[of + 56 * i + 40: of + 56 * i + 56].split(b'\0')[0].decode() for i in range(nf)]
    return dict(pos=pos, nrm=nrm, uv=uv, tris=tris, frames=names)

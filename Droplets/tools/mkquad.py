"""Write a one-frame MD3: a flat, double-sided unit quad in the XY plane (-1..1), z = 0.
u runs with +x, v runs with +y.  usage: mkquad.py out.md3"""
import struct, sys
def md3_quad(path, name=b'quad'):
    verts = [(-1,-1,0),(1,-1,0),(1,1,0),(-1,1,0)]
    st    = [(0,0),(1,0),(1,1),(0,1)]
    tris  = [(0,1,2),(0,2,3),(0,2,1),(0,3,2)]      # both windings
    nframes, nverts, ntris = 1, len(verts), len(tris)
    frame = struct.pack('<3f3f3ff16s', -1,-1,0, 1,1,0, 0,0,0, 1.5, b'f0')
    shader = struct.pack('<64si', b'', 0)
    tri_b = b''.join(struct.pack('<3i', *t) for t in tris)
    st_b = b''.join(struct.pack('<2f', *s) for s in st)
    xyz_b = b''.join(struct.pack('<3hH', int(x*64), int(y*64), int(z*64), 0) for x,y,z in verts)  # normal 0 = +z
    ofs_tri = 108; ofs_sh = ofs_tri + len(tri_b); ofs_st = ofs_sh + len(shader)
    ofs_xyz = ofs_st + len(st_b); ofs_end = ofs_xyz + len(xyz_b)
    surf = struct.pack('<4s64s10i', b'IDP3', name, 0, nframes, 1, nverts, ntris, ofs_tri, ofs_sh, ofs_st, ofs_xyz, ofs_end)
    surf += tri_b + shader + st_b + xyz_b
    ofs_frames = 108; ofs_surf = ofs_frames + len(frame)
    hdr = struct.pack('<4si64s9i', b'IDP3', 15, name, 0, nframes, 0, 1, 0, ofs_frames, ofs_surf, ofs_surf, ofs_surf + len(surf))
    open(path, 'wb').write(hdr + frame + surf)
if __name__ == '__main__':
    md3_quad(sys.argv[1])

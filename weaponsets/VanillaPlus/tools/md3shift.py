"""Re-origin an md3: add (dx, dy, dz) md3 units to every vertex of every frame (and the frame bounds and tags).
md3shift.py in.md3 out.md3 dx dy dz. Vertices are int16 in 1/64 units, so the shift is rounded to 1/64."""
import struct, sys
def shift(src, dst, dx, dy, dz):
    d = bytearray(open(src, 'rb').read())
    q = [round(v * 64) for v in (dx, dy, dz)]
    f = [v / 64 for v in q]
    nf, ntag, ns = struct.unpack('<iii', d[76:88])
    ofr, otag, osurf = struct.unpack('<iii', d[92:104])
    for i in range(nf):                                   # frame: min3 max3 origin3 radius name16
        b = ofr + i * 56
        v = list(struct.unpack('<9f', d[b:b + 36]))
        for k in range(3):
            v[k] += f[k]; v[3 + k] += f[k]; v[6 + k] += f[k]
        d[b:b + 36] = struct.pack('<9f', *v)
    for i in range(nf * ntag):                            # tag: name64 origin3 axis9
        b = otag + i * 112 + 64
        o = list(struct.unpack('<3f', d[b:b + 12]))
        d[b:b + 12] = struct.pack('<3f', *[o[k] + f[k] for k in range(3)])
    o = osurf
    for s in range(ns):
        fl, snf, nsh, nv, ntri, otri, osh, ost, oxyz, send = struct.unpack('<iiiiiiiiii', d[o + 68:o + 108])
        for i in range(snf * nv):
            b = o + oxyz + i * 8
            x, y, z = struct.unpack('<hhh', d[b:b + 6])
            n = [x + q[0], y + q[1], z + q[2]]
            if any(abs(c) > 32767 for c in n): raise SystemExit('md3shift: %s leaves int16 range' % src)
            d[b:b + 6] = struct.pack('<hhh', *n)
        o += send
    open(dst, 'wb').write(bytes(d))
    return f
if __name__ == '__main__':
    print(shift(sys.argv[1], sys.argv[2], *map(float, sys.argv[3:6])))

# Structure lane: names and places of the functions ntdll, kernelbase, kernel32, win32u and the graphics driver export, to read a sample file by. Reads only.
import struct, sys, os, json, gzip
def exports(p):
    d = open(p, 'rb').read(); pe = struct.unpack_from('<I', d, 0x3C)[0]; ns, = struct.unpack_from('<H', d, pe + 6); os_, = struct.unpack_from('<H', d, pe + 20); opt = pe + 24
    erva, esz = struct.unpack_from('<II', d, opt + 112); secs = [struct.unpack_from('<8sIIII', d, opt + os_ + 40 * i) for i in range(ns)]
    def o(r):
        for n, vs, va, rs, ra in secs:
            if va <= r < va + max(vs, rs): return r - va + ra
    e = o(erva); nn, = struct.unpack_from('<I', d, e + 24); af, an, ao = struct.unpack_from('<III', d, e + 28); out = []
    for i in range(nn):
        nr, = struct.unpack_from('<I', d, o(an) + 4 * i); q = o(nr); name = d[q:d.index(b'\0', q)].decode(); od, = struct.unpack_from('<H', d, o(ao) + 2 * i); r, = struct.unpack_from('<I', d, o(af) + 4 * od); out.append((r, name))
    return sorted(out)
SL = os.path.dirname(os.path.abspath(__file__)); s = json.load(gzip.open(os.path.join(SL, sys.argv[1]), 'rt')); R = {}
for b, n, p in s['mods']:
    k = os.path.basename(p).lower()
    if k in ('ntdll.dll', 'kernelbase.dll', 'kernel32.dll', 'win32u.dll', 'nvoglv64.dll', 'ucrtbase.dll', 'opengl32.dll'):
        try: R[k] = exports(p); print(k, p, len(R[k]))
        except Exception as x: print(k, x)
json.dump(R, gzip.open(os.path.join(SL, 'exports.json.gz'), 'wt'))

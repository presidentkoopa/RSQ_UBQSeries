import struct, sys
# corridor along y; sectors (y0, y1, floor). argv: out.wad stairs|flat [step]
mode = sys.argv[2]; step = int(sys.argv[3]) if len(sys.argv) > 3 else 16
W = 1200
secs = [(-1200, 0, 0)]
y = 0
if mode == 'stairs':
    for k in range(10): secs.append((y, y + 48, step * (k + 1))); y += 48
    secs.append((y, y + 600, step * 10)); y += 600
    for k in range(10): secs.append((y, y + 48, step * (9 - k))); y += 48
secs.append((y, y + 4000, 0)); y += 4000
V = []; L = []; S = []; SEC = []
def vid(p):
    if p not in V: V.append(p)
    return V.index(p)
for i, (y0, y1, f) in enumerate(secs):
    SEC.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "FLOOR4_8"; textureceiling = "F_SKY1"; lightlevel = 220; }' % (f, 1024))
def side(sec): S.append('sidedef { sector = %d; texturemiddle = "STARTAN2"; texturebottom = "STARTAN2"; }' % sec); return len(S) - 1
for i, (y0, y1, f) in enumerate(secs):
    L.append('linedef { v1 = %d; v2 = %d; sidefront = %d; blocking = true; }' % (vid((-W, y0)), vid((-W, y1)), side(i)))
    L.append('linedef { v1 = %d; v2 = %d; sidefront = %d; blocking = true; }' % (vid((W, y1)), vid((W, y0)), side(i)))
    if i == 0: L.append('linedef { v1 = %d; v2 = %d; sidefront = %d; blocking = true; }' % (vid((W, y0)), vid((-W, y0)), side(i)))
    if i == len(secs) - 1: L.append('linedef { v1 = %d; v2 = %d; sidefront = %d; blocking = true; }' % (vid((-W, y1)), vid((W, y1)), side(i)))
    else: L.append('linedef { v1 = %d; v2 = %d; sidefront = %d; sideback = %d; twosided = true; }' % (vid((-W, y1)), vid((W, y1)), side(i), side(i + 1)))
out = ['namespace = "zdoom";', 'thing { x = 0.0; y = -1100.0; type = 1; angle = 90; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }']
out += ['vertex { x = %d.0; y = %d.0; }' % v for v in V] + L + S + SEC
tm = '\n'.join(out).encode()
lumps = [('MAP01', b''), ('TEXTMAP', tm), ('ENDMAP', b'')]
data = b''; dirs = []; off = 12
for n, d in lumps: dirs.append((off, len(d), n)); data += d; off += len(d)
open(sys.argv[1], 'wb').write(b'PWAD' + struct.pack('<ii', len(lumps), off) + data + b''.join(struct.pack('<ii8s', o, s, n.encode()) for o, s, n in dirs))

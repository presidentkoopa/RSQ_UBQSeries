"""TEST ONLY: gparena.wad GPARENA -- a 4096 x 4096 room for the RSQ Optimization stress fight (never shipped); a
1024 x 512 lift (sector tag 5, floor 0) under the fight, at x -512..512, y -900..-388."""
import struct, sys
LIFT = len(sys.argv) > 2 and sys.argv[2] == 'lift'
W = 2048
t = ['namespace = "zdoom";']
V = [(-W, -W), (W, -W), (W, W), (-W, W), (-512, -900), (512, -900), (512, -388), (-512, -388)]
for x, y in V: t.append('vertex { x = %d; y = %d; }' % (x, y))
for v1, v2 in ((0, 3), (3, 2), (2, 1), (1, 0)):
    t.append('linedef { v1 = %d; v2 = %d; sidefront = 0; blocking = true; }' % (v1, v2))
# inner square, front = lift (sector 1), back = room (sector 0); clockwise around the lift
for v1, v2 in (((4, 7), (7, 6), (6, 5), (5, 4)) if LIFT else ()):
    t.append('linedef { v1 = %d; v2 = %d; sidefront = 1; sideback = 2; twosided = true; }' % (v1, v2))
t.append('sidedef { sector = 0; texturemiddle = "STARTAN2"; }')
t.append('sidedef { sector = 1; texturebottom = "STARTAN2"; }')
t.append('sidedef { sector = 0; texturebottom = "STARTAN2"; }')
t.append('sector { heightfloor = 0; heightceiling = 512; texturefloor = "FLOOR0_1"; textureceiling = "CEIL1_1"; lightlevel = 192; }')
t.append('sector { heightfloor = 0; heightceiling = 512; texturefloor = "FLAT14"; textureceiling = "CEIL1_1"; lightlevel = 192; id = 5; }')
t.append('thing { x = 0; y = -1200; angle = 90; type = 1; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }')
lumps = [('GPARENA', b''), ('TEXTMAP', '\n'.join(t).encode() + b'\n'), ('ENDMAP', b'')]
data = b''; ents = []; off = 12
for n, b in lumps: ents.append((off, len(b), n)); data += b; off += len(b)
open(sys.argv[1], 'wb').write(b'PWAD' + struct.pack('<ii', len(lumps), 12 + len(data)) + data +
    b''.join(struct.pack('<ii', o, n) + nm.encode().ljust(8, b'\0') for o, n, nm in ents))

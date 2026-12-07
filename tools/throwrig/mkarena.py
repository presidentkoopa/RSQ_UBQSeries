#!/usr/bin/env python3
"""mkarena.py OUT.wad -- TEST ONLY: the throw rig's field. One flat open sector, 8192 x 8192 map units (241 m at
34 units a metre), ceiling 2048 (60 m) so no throw meets a wall or the ceiling before it lands. The player starts at the
south end (0, -3600) facing north (angle 90). Map MAP01 (UDMF; the engine builds its own nodes)."""
import struct, sys
H = 4096
V = [(-H, -H), (-H, H), (H, H), (H, -H)]
out = ['namespace = "zdoom";',
       'thing { x = 0.0; y = -3600.0; type = 1; angle = 90; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }']
out += ['vertex { x = %d.0; y = %d.0; }' % v for v in V]
for i in range(4):
    out.append('linedef { v1 = %d; v2 = %d; sidefront = %d; blocking = true; }' % (i, (i + 1) % 4, i))
for i in range(4):
    out.append('sidedef { sector = 0; texturemiddle = "STARTAN2"; }')
out.append('sector { heightfloor = 0; heightceiling = 2048; texturefloor = "FLOOR4_8"; textureceiling = "F_SKY1"; lightlevel = 220; }')
tm = '\n'.join(out).encode()
lumps = [('MAP01', b''), ('TEXTMAP', tm), ('ENDMAP', b'')]
data = b''; dirs = []; off = 12
for n, d in lumps: dirs.append((off, len(d), n)); data += d; off += len(d)
w = b'PWAD' + struct.pack('<ii', len(lumps), off) + data + b''.join(struct.pack('<ii8s', o, s, n.encode()) for o, s, n in dirs)
open(sys.argv[1], 'wb').write(w)

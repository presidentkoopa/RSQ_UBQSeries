#!/usr/bin/env python3
"""arena.py OUT.wad -- TEST ONLY: one closed room, 768 square, 128 high, the player at its south side facing north."""
import struct, sys
H = 384; V = [(-H, -H), (-H, H), (H, H), (H, -H)]
o = ['namespace = "zdoom";', 'thing { x = 0.0; y = -300.0; type = 1; angle = 90; ' + ' '.join('%s = true;' % k for k in ('skill1', 'skill2', 'skill3', 'skill4', 'skill5', 'single', 'coop', 'dm')) + ' }']
o += ['vertex { x = %d.0; y = %d.0; }' % v for v in V] + ['linedef { v1 = %d; v2 = %d; sidefront = %d; blocking = true; }' % (i, (i + 1) % 4, i) for i in range(4)]
o += ['sidedef { sector = 0; texturemiddle = "STARTAN2"; }'] * 4 + ['sector { heightfloor = 0; heightceiling = 128; texturefloor = "FLOOR4_8"; textureceiling = "CEIL3_5"; lightlevel = 176; }']
L = [('MAP01', b''), ('TEXTMAP', '\n'.join(o).encode()), ('ENDMAP', b'')]; data = b''; d = []; off = 12
for n, q in L: d.append(struct.pack('<ii8s', off, len(q), n.encode())); data += q; off += len(q)
open(sys.argv[1], 'wb').write(b'PWAD' + struct.pack('<ii', len(L), off) + data + b''.join(d))

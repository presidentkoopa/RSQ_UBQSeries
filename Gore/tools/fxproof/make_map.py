"""TEST ONLY: rigfx.wad MAP01 -- a 4096 x 4096 room (floor 0, ceiling 1024, light 192) for the RSQ FX phase 3 proof.
The player starts in the south-west corner facing south (the effects are behind him: rendering stays cheap)."""
import struct
W = 2048
verts = [(-W, -W), (W, -W), (W, W), (-W, W)]
t = ['namespace = "zdoom";']
for x, y in verts: t.append('vertex { x = %d; y = %d; }' % (x, y))
# clockwise boundary: room on the right
for v1, v2 in ((0, 3), (3, 2), (2, 1), (1, 0)):
    t.append('linedef { v1 = %d; v2 = %d; sidefront = 0; blocking = true; }' % (v1, v2))
t.append('sidedef { sector = 0; texturemiddle = "STARTAN2"; }')
t.append('sector { heightfloor = 0; heightceiling = 1024; texturefloor = "FLOOR0_1"; textureceiling = "CEIL1_1"; lightlevel = 192; }')
t.append('thing { x = -1900; y = -1900; angle = 270; type = 1; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }')
lumps = [('MAP01', b''), ('TEXTMAP', '\n'.join(t).encode() + b'\n'), ('ENDMAP', b'')]
data = b''; ents = []; off = 12
for n, b in lumps: ents.append((off, len(b), n)); data += b; off += len(b)
open('/home/claude/tests/fxproof/rigfx.wad', 'wb').write(b'PWAD' + struct.pack('<ii', len(lumps), 12 + len(data)) + data +
    b''.join(struct.pack('<ii', o, n) + nm.encode().ljust(8, b'\0') for o, n, nm in ents))

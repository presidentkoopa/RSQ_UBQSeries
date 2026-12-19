#!/usr/bin/env python3
"""make_rig06.py -- writes TestRig/maps/rig06.wad: THE OTEX ROOM, for RSQ Texture Lights' texture pack add-ons
(TextureLights/tools/learn_pack.py). rig04's room dressed in OTEX 1.1's own textures: load OTEX with it. UDMF. Test only.

    python3 TestRig/maps/make_rig06.py

MAP01: one dim room (x -512..512, y -384..384, floor 0, ceiling 192, light 96) with four things that should each throw
a shadow from a light at the middle (0, 0):
  a PILLAR      solid, x -32..32, y 128..192
  a BOX         its floor 48 up, x 128..256, y -64..64 (a desk: light goes over it)
  a HANGING BLOCK  its ceiling down to 96, x -288..-160, y -64..64 (light goes under it)
  a THIN WALL   solid, 8 thick, x 96..104, y -288..-128 (thinner than the height pictures' 16-unit texel)
The player starts at (-200, -340) facing north-east.
"""
import os, struct
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'rig06.wad')
verts, lines, sides, sectors = [], [], [], []
def V(x, y): verts.append((x, y)); return len(verts) - 1
def S(sector, mid='OBRCKE11', top='-', bot='-'): sides.append((sector, mid, top, bot)); return len(sides) - 1
def L(v1, v2, front, back=None): lines.append((v1, v2, front, back))
sectors.append((0, 192, '0CONCB15', '0LGHTF06', 96))      # 0 the room
sectors.append((48, 192, '0LGHTK02', '0LGHTF06', 96))      # 1 the box
sectors.append((0, 96, '0CONCB15', '0LGHTK02', 96))       # 2 the hanging block
def ring(pts, front_sector, back_sector=None, mid='OBRCKE11', cw=True):
    """a closed loop of lines. cw: the loop's right-hand side (its inside when clockwise) is the front."""
    vs = [V(x, y) for (x, y) in pts]
    for i in range(len(vs)):
        a, b = vs[i], vs[(i + 1) % len(vs)]
        if back_sector is None: L(a, b, S(front_sector, mid))
        else: L(a, b, S(front_sector, '-', 'OCOMPA35', 'OCOMPA35'), S(back_sector, '-', 'OCOMPA35', 'OCOMPA35'))
# the room: clockwise, so the inside is on the right
ring([(-512, -384), (-512, 384), (512, 384), (512, -384)], 0)
# solids: counter-clockwise, so the room (outside the loop) is on the right
ring([(-32, 128), (32, 128), (32, 192), (-32, 192)], 0, mid='OLGHTA01')
ring([(96, -288), (104, -288), (104, -128), (96, -128)], 0, mid='OLGHTA01')
# the box and the hanging block: clockwise, their own sector on the right (front), the room behind
ring([(128, -64), (128, 64), (256, 64), (256, -64)], 1, 0)
ring([(-288, -64), (-288, 64), (-160, 64), (-160, -64)], 2, 0)
t = ['namespace = "zdoom";']
for (x, y) in verts: t.append('vertex { x = %d; y = %d; }' % (x, y))
for (v1, v2, fr, bk) in lines:
    s = 'linedef { v1 = %d; v2 = %d; sidefront = %d;' % (v1, v2, fr)
    s += (' sideback = %d; twosided = true;' % bk) if bk is not None else ' blocking = true;'
    t.append(s + ' }')
for (sec, mid, top, bot) in sides:
    t.append('sidedef { sector = %d; texturemiddle = "%s"; texturetop = "%s"; texturebottom = "%s"; }' % (sec, mid, top, bot))
for (fl, ce, tf, tc, li) in sectors:
    t.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d; }' % (fl, ce, tf, tc, li))
t.append('thing { x = -200; y = -340; angle = 45; type = 1; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; class1 = true; class2 = true; class3 = true; }')
textmap = '\n'.join(t) + '\n'
lumps = [('MAP01', b''), ('TEXTMAP', textmap.encode('ascii')), ('ENDMAP', b'')]
data = b''; dirents = []; off = 12
for name, body in lumps:
    dirents.append((off, len(body), name)); data += body; off += len(body)
hdr = b'PWAD' + struct.pack('<ii', len(lumps), 12 + len(data))
dirbytes = b''.join(struct.pack('<ii', o, n) + name.encode('ascii').ljust(8, b'\0') for (o, n, name) in dirents)
open(OUT, 'wb').write(hdr + data + dirbytes)
print('wrote', OUT, len(hdr + data + dirbytes), 'bytes')

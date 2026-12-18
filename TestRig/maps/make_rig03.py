#!/usr/bin/env python3
"""make_rig03.py -- writes TestRig/maps/rig03.wad: rig02's window room with a DOOR in the doorway, for light that follows
a door as it opens and closes (owner 2026-12-18: "the light coming in only appears once the door is fully open").
The window room, for light through windows (RSQ Texture Lights with RSQ
Environment's weather) and the day's light on open rooms (UDMF, Doom 2 textures). Test only, never ships.

    python3 TestRig/maps/make_rig03.py

MAP01: a dark room (x -512..0, y -256..256, floor 0, ceiling 160, light 96) beside a sunny courtyard under open sky
(x 16..528, floor 0, sky at 384, light 224). The wall between (x 0..16) has a WINDOW (y 64..192, sill 48, lintel 128)
and a DOOR (y -192..-96, 16 thick, shut at the start: sector tag 7, opens to 124;
Door_Open / Door_Close on tag 7 move it, tools/rigtest/at does it from cvars). The player starts in the dark room at (-300, 0) facing east, at the
window and the doorway, with the floor their light falls on in front.
"""
import os, struct

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'rig03.wad')

verts = []
def V(x, y):
    verts.append((x, y)); return len(verts) - 1
lines, sides, sectors = [], [], []
def S(sector, mid='STARTAN2', top='-', bot='-'):
    sides.append((sector, mid, top, bot)); return len(sides) - 1
def L(v1, v2, front, back=None):
    lines.append((v1, v2, front, back))

# sectors: 0 the room, 1 the courtyard, 2 the window, 3 the doorway
sectors.append((0, 160, 'FLOOR0_1', 'CEIL1_1', 96))
sectors.append((0, 384, 'FLAT5_4', 'F_SKY1', 224))
sectors.append((48, 128, 'FLOOR0_1', 'CEIL1_1', 160))
sectors.append((0, 0, 'FLOOR0_1', 'CEIL1_1', 160, 7))        # the door: shut, tag 7

# A line's FRONT is its right-hand side, looking from v1 to v2.
r0 = V(-512, -256); r1 = V(-512, 256); r2 = V(0, 256); r3 = V(0, 192); r4 = V(0, 64); r5 = V(0, -96); r6 = V(0, -192); r7 = V(0, -256)
o0 = V(16, -256); o1 = V(16, -192); o2 = V(16, -96); o3 = V(16, 64); o4 = V(16, 192); o5 = V(16, 256); o6 = V(528, 256); o7 = V(528, -256)
# the room, clockwise
L(r0, r1, S(0)); L(r1, r2, S(0)); L(r2, r3, S(0))
L(r3, r4, S(0, '-', 'STARTAN2', 'STARTAN2'), S(2, '-'))            # the window, from inside
L(r4, r5, S(0))
L(r5, r6, S(0, '-', 'BIGDOOR2', '-'), S(3, '-'))                     # the doorway, from inside
L(r6, r7, S(0)); L(r7, r0, S(0))
# the window and the doorway's own sides (the wall's thickness)
L(r3, o4, S(2)); L(o3, r4, S(2))
L(r5, o2, S(3)); L(o1, r6, S(3))
# the courtyard, clockwise
L(o0, o1, S(1))
L(o1, o2, S(1, '-', 'BIGDOOR2', '-'), S(3, '-'))                     # the doorway, from outside
L(o2, o3, S(1))
L(o3, o4, S(1, '-', 'STARTAN2', 'STARTAN2'), S(2, '-'))            # the window, from outside
L(o4, o5, S(1)); L(o5, o6, S(1)); L(o6, o7, S(1)); L(o7, o0, S(1))

t = ['namespace = "zdoom";']
for (x, y) in verts: t.append('vertex { x = %d; y = %d; }' % (x, y))
for (v1, v2, fr, bk) in lines:
    s = 'linedef { v1 = %d; v2 = %d; sidefront = %d;' % (v1, v2, fr)
    s += (' sideback = %d; twosided = true;' % bk) if bk is not None else ' blocking = true;'
    if bk is not None and (sides[fr][0] == 3 or sides[bk][0] == 3) and (sides[fr][0] in (0, 1) or sides[bk][0] in (0, 1)):
        s += ' special = 12; arg0 = 7; arg1 = 16; arg2 = 150; playeruse = true; repeatspecial = true;'       # Door_Raise on the door's two faces
    t.append(s + ' }')
for (sec, mid, top, bot) in sides:
    t.append('sidedef { sector = %d; texturemiddle = "%s"; texturetop = "%s"; texturebottom = "%s"; }' % (sec, mid, top, bot))
for sec in sectors:
    (fl, ce, tf, tc, li) = sec[:5]
    t.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d;%s }' % (fl, ce, tf, tc, li, (' id = %d;' % sec[5]) if len(sec) > 5 else ''))
t.append('thing { x = -300; y = 0; angle = 0; type = 1; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }')
textmap = '\n'.join(t) + '\n'

lumps = [('MAP01', b''), ('TEXTMAP', textmap.encode('ascii')), ('ENDMAP', b'')]
data = b''; dirents = []; off = 12
for name, body in lumps:
    dirents.append((off, len(body), name)); data += body; off += len(body)
hdr = b'PWAD' + struct.pack('<ii', len(lumps), 12 + len(data))
dirbytes = b''.join(struct.pack('<ii', o, n) + name.encode('ascii').ljust(8, b'\0') for (o, n, name) in dirents)
open(OUT, 'wb').write(hdr + data + dirbytes)
print('wrote', OUT, len(hdr + data + dirbytes), 'bytes')

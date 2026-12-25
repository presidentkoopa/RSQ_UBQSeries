"""TEST ONLY, never ships. testsquad/make_room.py: tools/testroom's room with two walls (WALL1, WALL2, x 236 to 300 either side, y -420 to -140, 160 high) that a man going
round the monsters has to go round himself. The rest is that room: THE ROOM (owner 2026-12-24 04:58: "a room
of your design built to test what you need, where you have total control and can spawn in and out what you need").
A text map; the engine builds its nodes (as Gore/tools/fxproof/make_map.py does). Doom II's own textures.

  y  1024 +--------------------------------------+
          |                              LEDGE   |   LEDGE  256 x 256, floor 48: a climb (he takes up to 1.2 x his height)
          |                             (floor 48)|
   SIDE   |                                      |
   ROOM --+ doorway 128 wide (a corridor)        |   SIDE ROOM 512 x 512 behind a 128 x 128 corridor: out of the player's
  512x512 |                                      |             sight from the stage, and a line of fire through a doorway
          |          THE STAGE                   |   THE STAGE  the flat middle: the player stands at (0, -600) facing
          |     a (-150,-460)   b (150,-460)     |             north, the marine's scenes run 140 in front of him
          |          eye (0,-600)         PIT    |   PIT  256 x 256, floor -96: he cannot walk or climb out (the hook)
  -1024   +--------------------------------------+
        -1024                                  1024      floor 0, ceiling 384, light 208. Every wall bounces a rocket.
Nothing is in it but the player's start. Both maps are the same room (map02 is for the change of map)."""
import struct, os
HERE = os.path.dirname(os.path.abspath(__file__))
M, LEDGE, PIT, COR, SIDE, WALL1, WALL2 = 0, 1, 2, 3, 4, 5, 6
SECT = [(0, 384), (48, 384), (-96, 384), (0, 128), (0, 256), (160, 384), (160, 384)]          # floor, ceiling
# clockwise loops (the sector is on the right of each edge)
LOOPS = {
    M:     [(-1024, -1024), (-1024, -64), (-1024, 64), (-1024, 1024), (1024, 1024), (1024, -1024)],
    COR:   [(-1152, -64), (-1152, 64), (-1024, 64), (-1024, -64)],
    SIDE:  [(-1664, -256), (-1664, 256), (-1152, 256), (-1152, 64), (-1152, -64), (-1152, -256)],
}
HOLES = {                                                              # inside the main room: its other side is M
    LEDGE: [(768, 768), (768, 1024 - 0), (1024 - 0, 1024 - 0), (1024 - 0, 768)],
    PIT:   [(640, -896), (640, -640), (896, -640), (896, -896)],
    WALL1: [(-300, -420), (-300, -140), (-236, -140), (-236, -420)],
    WALL2: [(236, -420), (236, -140), (300, -140), (300, -420)],
}
# the ledge is set in from the walls so that every edge of it has the main room behind it
HOLES[LEDGE] = [(704, 704), (704, 960), (960, 960), (960, 704)]

def build(name):
    verts, vi = [], {}
    def v(p):
        if p not in vi: vi[p] = len(verts); verts.append(p)
        return vi[p]
    edges = {}                                                         # (a, b) -> sector on its right
    for s, loop in list(LOOPS.items()) + list(HOLES.items()):
        for i in range(len(loop)):
            edges[(v(loop[i]), v(loop[(i + 1) % len(loop)]))] = s
    hole_of = {s for s in HOLES}
    t = ['namespace = "zdoom";']
    for x, y in verts: t.append('vertex { x = %d; y = %d; }' % (x, y))
    sides, lines, done = [], [], set()
    def side(sec):
        sides.append(sec); return len(sides) - 1
    for (a, b), s in edges.items():
        if (a, b) in done: continue
        back = edges.get((b, a))
        if back is None and s in hole_of: back = M
        if back is None:
            lines.append('linedef { v1 = %d; v2 = %d; sidefront = %d; blocking = true; }' % (a, b, side(s)))
        else:
            lines.append('linedef { v1 = %d; v2 = %d; sidefront = %d; sideback = %d; twosided = true; }' % (a, b, side(s), side(back)))
            done.add((b, a))
        done.add((a, b))
    t += lines
    for sec in sides:
        t.append('sidedef { sector = %d; texturemiddle = "%s"; texturetop = "STARTAN2"; texturebottom = "STARTAN2"; }' % (sec, 'STARTAN2'))
    # a two-sided line must not have a middle texture: clear it on those sides
    fixed, k = [], 0
    two = set()
    for ln in lines:
        if 'twosided' in ln:
            f = int(ln.split('sidefront = ')[1].split(';')[0]); b = int(ln.split('sideback = ')[1].split(';')[0]); two |= {f, b}
    out = []
    for ln in t:
        if ln.startswith('sidedef'):
            if k in two: ln = ln.replace('texturemiddle = "STARTAN2"; ', '')
            k += 1
        out.append(ln)
    t = out
    for fl, ce in SECT:
        t.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "FLOOR0_1"; textureceiling = "CEIL1_1"; lightlevel = 208; }' % (fl, ce))
    t.append('thing { x = 0; y = -600; angle = 90; type = 1; skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }')
    lumps = [(name, b''), ('TEXTMAP', '\n'.join(t).encode() + b'\n'), ('ENDMAP', b'')]
    data = b''; ents = []; off = 12
    for n, b in lumps: ents.append((off, len(b), n)); data += b; off += len(b)
    os.makedirs(os.path.join(HERE, 'maps'), exist_ok=True)
    open(os.path.join(HERE, 'maps', name.lower() + '.wad'), 'wb').write(b'PWAD' + struct.pack('<ii', len(lumps), 12 + len(data)) + data +
        b''.join(struct.pack('<ii', o, n) + nm.encode().ljust(8, b'\0') for o, n, nm in ents))
    return len(verts), len(lines), len(sides)

for nm in ('MAP01',): print(nm, build(nm))

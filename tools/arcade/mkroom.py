# TOOL ONLY. Writes RSQ Arcade Systems' route room, ArcadeSystems/maps/RSQAR00.wad to RSQAR12.wad: one copy per
# cluster number (the handoff's trap 1: a room in the leaving map's own cluster shows no story text).
# STAGE 1, BARE: one room 512 square, and in its north wall two alcoves 192 wide, the left floored blue and the right
# red. The player starts at the south end facing them. Standing in an alcove picks it (zscript/rsqas/handler.zs reads
# the player's place; the map has no specials). The engine builds the nodes on load.
#   python3 tools/arcade/mkroom.py
import os
import struct

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'ArcadeSystems', 'maps')
COPIES = 13

V = [(-256, -256), (-256, 256), (-224, 256), (-32, 256), (32, 256), (224, 256), (256, 256), (256, -256),
     (-224, 448), (-32, 448), (32, 448), (224, 448)]
# sectors: 0 the room, 1 the left alcove, 2 the right alcove
SECT = [(0, 160, 'FLOOR4_8', 'CEIL3_5', 128), (0, 160, 'FLAT14', 'CEIL3_5', 255), (0, 160, 'FLOOR1_6', 'CEIL3_5', 255)]
# lines: (v1, v2, front sector, back sector or None, wall texture). The front is on the right of v1 -> v2.
LINES = [(0, 1, 0, None, 'METAL2'), (1, 2, 0, None, 'METAL2'), (2, 3, 0, 1, None), (3, 4, 0, None, 'METAL2'),
         (4, 5, 0, 2, None), (5, 6, 0, None, 'METAL2'), (6, 7, 0, None, 'METAL2'), (7, 0, 0, None, 'METAL2'),
         (2, 8, 1, None, 'COMPBLUE'), (8, 9, 1, None, 'COMPBLUE'), (9, 3, 1, None, 'COMPBLUE'),
         (4, 10, 2, None, 'REDWALL'), (10, 11, 2, None, 'REDWALL'), (11, 5, 2, None, 'REDWALL')]


def n8(s):
    return s.encode().ljust(8, b'\0')


def wad(name):
    ver = b''.join(struct.pack('<hh', *v) for v in V)
    side, line = b'', b''
    ns = 0
    for a, b, f, bk, tex in LINES:
        if bk is None:
            side += struct.pack('<hh8s8s8sh', 0, 0, n8('-'), n8('-'), n8(tex), f)
            line += struct.pack('<HHHHHHH', a, b, 1, 0, 0, ns, 0xFFFF)
            ns += 1
        else:
            side += struct.pack('<hh8s8s8sh', 0, 0, n8('-'), n8('-'), n8('-'), f)
            side += struct.pack('<hh8s8s8sh', 0, 0, n8('-'), n8('-'), n8('-'), bk)
            line += struct.pack('<HHHHHHH', a, b, 4, 0, 0, ns, ns + 1)
            ns += 2
    sec = b''.join(struct.pack('<hh8s8shhh', fl, ce, n8(ft), n8(ct), li, 0, 0) for fl, ce, ft, ct, li in SECT)
    things = struct.pack('<hhhhh', 0, -192, 90, 1, 7)
    for k in range(2, 5):       # the other players' starts, behind the first
        things += struct.pack('<hhhhh', -96 + 48 * k, -224, 90, k, 7)
    lumps = [(name, b''), ('THINGS', things), ('LINEDEFS', line), ('SIDEDEFS', side), ('VERTEXES', ver), ('SEGS', b''),
             ('SSECTORS', b''), ('NODES', b''), ('SECTORS', sec), ('REJECT', b''), ('BLOCKMAP', b'')]
    data, d = b'', b''
    for n, x in lumps:
        d += struct.pack('<II8s', 12 + len(data), len(x), n8(n))
        data += x
    return struct.pack('<4sII', b'PWAD', len(lumps), 12 + len(data)) + data + d


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for c in range(COPIES):
        n = 'RSQAR%02d' % c
        open(os.path.join(OUT, n + '.wad'), 'wb').write(wad(n))
    print('wrote', COPIES, 'rooms to', os.path.normpath(OUT))

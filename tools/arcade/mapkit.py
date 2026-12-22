# TOOL ONLY. A small map builder for RSQ Arcade Systems' own maps (the route room, the title map): a map is a grid of
# square cells, each cell belongs to a sector (or to nothing, which is solid), and the builder writes a Doom-format
# WAD with the right one- and two-sided lines between them. Square and blocky on purpose: every line is certainly
# right, and the engine builds the nodes on load.
import struct


def n8(s):
    return s.encode().ljust(8, b'\0')


class Map:
    def __init__(self, cell=64):
        self.cell = cell
        self.sectors = {}       # key -> dict(floor, ceil, ftex, ctex, light, tag, wall, special)
        self.order = []
        self.cells = {}         # (i, j) -> key
        self.things = []

    def sector(self, key, floor=0, ceil=128, ftex='FLOOR4_8', ctex='CEIL3_5', light=160, tag=0, wall='METAL2', special=0):
        self.sectors[key] = dict(floor=floor, ceil=ceil, ftex=ftex, ctex=ctex, light=light, tag=tag, wall=wall, special=special)
        self.order.append(key)

    def fill(self, key, x0, y0, x1, y1):
        """Give every cell of the box (map units, on the grid) to a sector; None makes it solid again."""
        c = self.cell
        for i in range(x0 // c, x1 // c):
            for j in range(y0 // c, y1 // c):
                if key is None:
                    self.cells.pop((i, j), None)
                else:
                    self.cells[(i, j)] = key

    def thing(self, x, y, angle, kind, flags=7):
        self.things.append((x, y, angle, kind, flags))

    def wad(self, name):
        c = self.cell
        idx = {k: n for n, k in enumerate(self.order)}
        verts, vid = [], {}

        def v(x, y):
            if (x, y) not in vid:
                vid[(x, y)] = len(verts)
                verts.append((x, y))
            return vid[(x, y)]

        sides, lines = b'', b''
        ns = 0

        def one(a, b, key):
            nonlocal sides, lines, ns
            s = self.sectors[key]
            sides += struct.pack('<hh8s8s8sh', 0, 0, n8('-'), n8('-'), n8(s['wall']), idx[key])
            lines += struct.pack('<HHHHHHH', v(*a), v(*b), 1, 0, 0, ns, 0xFFFF)
            ns += 1

        def two(a, b, front, back):
            nonlocal sides, lines, ns
            f, k = self.sectors[front], self.sectors[back]
            sides += struct.pack('<hh8s8s8sh', 0, 0, n8(k['wall']), n8(k['wall']), n8('-'), idx[front])
            sides += struct.pack('<hh8s8s8sh', 0, 0, n8(f['wall']), n8(f['wall']), n8('-'), idx[back])
            lines += struct.pack('<HHHHHHH', v(*a), v(*b), 4, 0, 0, ns, ns + 1)
            ns += 2

        keys = list(self.cells)
        imin = min(i for i, j in keys) - 1
        imax = max(i for i, j in keys) + 1
        jmin = min(j for i, j in keys) - 1
        jmax = max(j for i, j in keys) + 1
        for i in range(imin, imax + 1):
            for j in range(jmin, jmax + 1):
                a = self.cells.get((i, j))
                x0, y0, x1, y1 = i * c, j * c, (i + 1) * c, (j + 1) * c
                # the cell's north edge, against the cell above
                b = self.cells.get((i, j + 1))
                if a != b:
                    if a is not None and b is None:
                        one((x0, y1), (x1, y1), a)
                    elif a is None:
                        one((x1, y1), (x0, y1), b)
                    else:
                        two((x0, y1), (x1, y1), a, b)
                # its east edge, against the cell to the right
                b = self.cells.get((i + 1, j))
                if a != b:
                    if a is not None and b is None:
                        one((x1, y1), (x1, y0), a)
                    elif a is None:
                        one((x1, y0), (x1, y1), b)
                    else:
                        two((x1, y1), (x1, y0), a, b)
        sec = b''
        for k in self.order:
            s = self.sectors[k]
            sec += struct.pack('<hh8s8shhh', s['floor'], s['ceil'], n8(s['ftex']), n8(s['ctex']), s['light'], s['special'], s['tag'])
        th = b''.join(struct.pack('<hhhhh', *t) for t in self.things)
        ver = b''.join(struct.pack('<hh', *p) for p in verts)
        lumps = [(name, b''), ('THINGS', th), ('LINEDEFS', lines), ('SIDEDEFS', sides), ('VERTEXES', ver), ('SEGS', b''),
                 ('SSECTORS', b''), ('NODES', b''), ('SECTORS', sec), ('REJECT', b''), ('BLOCKMAP', b'')]
        data, d = b'', b''
        for n, x in lumps:
            d += struct.pack('<II8s', 12 + len(data), len(x), n8(n))
            data += x
        return struct.pack('<4sII', b'PWAD', len(lumps), 12 + len(data)) + data + d

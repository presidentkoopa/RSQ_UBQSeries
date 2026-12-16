"""Read lumps and Doom-format pictures from an IWAD (the player's own doom2.wad)."""
import struct
from PIL import Image

class Wad:
    def __init__(self, path):
        self.data = open(path, 'rb').read()
        kind, n, off = struct.unpack_from('<4sii', self.data, 0)
        self.dir = {}
        for i in range(n):
            o, s, name = struct.unpack_from('<ii8s', self.data, off + 16 * i)
            self.dir[name.rstrip(b'\0').decode('latin-1').upper()] = (o, s)
    def lump(self, name):
        o, s = self.dir[name]
        return self.data[o:o + s]
    def palette(self):
        p = self.lump('PLAYPAL')[:768]
        return [tuple(p[i * 3:i * 3 + 3]) for i in range(256)]
    def picture(self, name):
        """A Doom picture as (indices[h][w] with -1 for transparent, w, h)."""
        d = self.lump(name)
        w, h, lo, to = struct.unpack_from('<hhhh', d, 0)
        px = [[-1] * w for _ in range(h)]
        for x in range(w):
            p = struct.unpack_from('<i', d, 8 + 4 * x)[0]
            while d[p] != 0xFF:
                top, n = d[p], d[p + 1]
                for k in range(n): px[top + k][x] = d[p + 3 + k]
                p += n + 4
        return px, w, h

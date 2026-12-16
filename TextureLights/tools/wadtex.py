"""wadtex.py -- read wall textures and flats out of a Doom IWAD (PLAYPAL, PNAMES, TEXTURE1/2, patches, flats)."""
import struct
import numpy as np

class Wad:
    def __init__(self, path):
        self.d = open(path, 'rb').read()
        sig, n, off = struct.unpack('<4sii', self.d[:12])
        self.lumps = []
        for i in range(n):
            o, s, nm = struct.unpack('<ii8s', self.d[off + i * 16: off + i * 16 + 16])
            self.lumps.append((nm.rstrip(b'\0').decode('latin1').upper(), o, s))
        self.idx = {}
        for i, (nm, o, s) in enumerate(self.lumps): self.idx[nm] = i       # the last one wins, as in the engine
        pal = self.lump('PLAYPAL')[:768]
        self.pal = np.frombuffer(pal, np.uint8).reshape(256, 3)
    def lump(self, name):
        i = self.idx.get(name.upper())
        if i is None: return None
        nm, o, s = self.lumps[i]
        return self.d[o:o + s]
    def patch(self, name):
        """-> (indices HxW uint8, mask HxW bool, left, top) or None"""
        b = self.lump(name)
        if b is None or len(b) < 8: return None
        w, h, lo, to = struct.unpack('<hhhh', b[:8])
        if w <= 0 or h <= 0 or w > 4096 or h > 4096: return None
        img = np.zeros((h, w), np.uint8); mask = np.zeros((h, w), bool)
        cols = struct.unpack('<%di' % w, b[8:8 + 4 * w])
        for x, c in enumerate(cols):
            p = c
            while p < len(b) and b[p] != 255:
                top = b[p]; n = b[p + 1]
                data = b[p + 3:p + 3 + n]
                y0 = max(0, top); y1 = min(h, top + n)
                if y1 > y0:
                    img[y0:y1, x] = np.frombuffer(data[y0 - top:y1 - top], np.uint8); mask[y0:y1, x] = True
                p += n + 4
        return img, mask, lo, to
    def textures(self):
        """-> {name: (rgb HxWx3 uint8, mask)} for every wall texture"""
        pn = self.lump('PNAMES'); n = struct.unpack('<i', pn[:4])[0]
        pnames = [pn[4 + i * 8: 12 + i * 8].rstrip(b'\0').decode('latin1').upper() for i in range(n)]
        out = {}; cache = {}
        for tl in ('TEXTURE1', 'TEXTURE2'):
            b = self.lump(tl)
            if not b: continue
            cnt = struct.unpack('<i', b[:4])[0]
            offs = struct.unpack('<%di' % cnt, b[4:4 + 4 * cnt])
            for o in offs:
                name = b[o:o + 8].rstrip(b'\0').decode('latin1').upper()
                w, h = struct.unpack('<hh', b[o + 12:o + 16]); np_ = struct.unpack('<h', b[o + 20:o + 22])[0]
                img = np.zeros((h, w), np.uint8); mask = np.zeros((h, w), bool)
                for i in range(np_):
                    ox, oy, pi = struct.unpack('<hhh', b[o + 22 + i * 10: o + 28 + i * 10])
                    if pi >= len(pnames): continue
                    if pnames[pi] not in cache: cache[pnames[pi]] = self.patch(pnames[pi])
                    p = cache[pnames[pi]]
                    if p is None: continue
                    pimg, pmask, _, _ = p
                    ph, pw = pimg.shape
                    x0 = max(0, ox); y0 = max(0, oy); x1 = min(w, ox + pw); y1 = min(h, oy + ph)
                    if x1 <= x0 or y1 <= y0: continue
                    sub = pmask[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
                    img[y0:y1, x0:x1][sub] = pimg[y0 - oy:y1 - oy, x0 - ox:x1 - ox][sub]
                    mask[y0:y1, x0:x1] |= sub
                out[name] = (self.pal[img], mask)
        return out
    def flats(self):
        out = {}; inside = False
        for nm, o, s in self.lumps:
            if nm in ('F_START', 'FF_START'): inside = True; continue
            if nm in ('F_END', 'FF_END'): inside = False; continue
            if inside and s == 4096:
                out[nm] = (self.pal[np.frombuffer(self.d[o:o + s], np.uint8).reshape(64, 64)], np.ones((64, 64), bool))
        return out

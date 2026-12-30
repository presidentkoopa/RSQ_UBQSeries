"""Hideous Destructor's own gun pictures, put together as the game does it: its TEXTURES (patches over patches), its files, its filter for the id games, and doom2.wad for what it leaves to Doom."""
import io, re, struct, zipfile
from PIL import Image

class Pics:
    def __init__(self, hd, iwad, *more):
        self.files, self.tex = {}, {}
        z = zipfile.ZipFile(hd)
        names = [n for n in z.namelist() if n.lower().endswith('.png')]
        names.sort(key=lambda n: n.lower().startswith('filter/doom.id/'))              # (the filter's come last: they win)
        for n in names:
            if n.lower().startswith('filter/') and not n.lower().startswith('filter/doom.id/'): continue
            self.files[n.split('/')[-1][:-4].upper()] = z.read(n)
        for n in z.namelist():
            if '/' in n or not n.lower().startswith('textures'): continue
            t = re.sub(r'//[^\n]*', '', z.read(n).decode('latin1'))
            for m in re.finditer(r'(?is)\b(?:sprite|graphic|texture)\s+"?(\w+)"?\s*,\s*(\d+)\s*,\s*(\d+)\s*\{(.*?)\n\}', t):
                pts = [(a.upper(), int(x), int(y)) for a, x, y in re.findall(r'(?i)patch\s+"?(\w+)"?\s*,\s*(-?\d+)\s*,\s*(-?\d+)', m[4])]
                self.tex[m[1].upper()] = (int(m[2]), int(m[3]), pts)
        for f in more: self.files.setdefault(f.replace('\\', '/').split('/')[-1][:-4].upper(), open(f, 'rb').read())      # (what the engine itself brings: the pistol on the floor)
        self.wad = open(iwad, 'rb').read()
        _, n, at = struct.unpack('<4sii', self.wad[:12])
        self.lumps = {}
        for i in range(n):
            o, s, nm = struct.unpack('<ii8s', self.wad[at + i * 16:at + i * 16 + 16]); self.lumps[nm.split(b'\0')[0].decode('latin1').upper()] = (o, s)
        o, _ = self.lumps['PLAYPAL']; self.pal = self.wad[o:o + 768]
    def doom(self, name):
        o, s = self.lumps[name]; d = self.wad[o:o + s]
        w, h, _, _ = struct.unpack('<hhhh', d[:8]); im = Image.new('RGBA', (w, h)); px = im.load()
        for x in range(w):
            p, = struct.unpack('<i', d[8 + 4 * x:12 + 4 * x])
            while d[p] != 255:
                for k in range(d[p + 1]): c = d[p + 3 + k] * 3; px[x, d[p] + k] = (*self.pal[c:c + 3], 255)
                p += d[p + 1] + 4
        return im
    def get(self, name, without=()):
        name = name.upper()
        if name in self.tex:
            w, h, pts = self.tex[name]; im = Image.new('RGBA', (w, h))
            for a, x, y in pts:
                if a in without: continue
                p = self.get(a, without) if a != name else self.raw(a)
                full = Image.new('RGBA', (w, h)); full.paste(p, (x, y)); im = Image.alpha_composite(im, full)
            return im
        return self.raw(name)
    def raw(self, name):
        if name in self.files: return Image.open(io.BytesIO(self.files[name])).convert('RGBA')
        return self.doom(name)

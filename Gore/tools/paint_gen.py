#!/usr/bin/env python3
"""paint_gen.py -- writes what RSQ Gore's painted floor blood needs (zscript/rsqgo/paint.zs paints it).

When the floor ring is full its oldest spot used to be destroyed. Now it is painted onto the floor first: the same
picture BD's model shows (its skin, at its size, in its colour), as a few rectangles in a canvas texture that one flat
model shows for a whole 512-unit stretch of floor. This reads BD's skins and our own generated lumps and writes:

  zscript/rsqgo/paint_data.zs   each skin as rectangles at 16, 32 and 64 cells a side; each floor class's frames
                                (which skin, how big BD's MODELDEF draws it)
  ANIMDEFS.paint                one canvas a tile
  TEXTURES.paint                one skin name a tile (a clear picture)
  GLDEFS.paint                  one material a skin: the tile shader with that tile's canvas
  MODELDEF.paint                the tile class, one frame a tile
  models/rsqgo/ptile.md3, graphics/rsqgo/RSQGPSKN.png, graphics/rsqgo/RSQGPWHT.png

  usage: python3 tools/paint_gen.py <brutal doom pk3>
"""
import sys, os, re, struct, zlib, zipfile
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, '..')
TMAX = 16; SIZE = 512
LODS = (16, 32, 64)
MAXRECT = 150           # rectangles a picture may cost at one size (each is a draw call into the canvas)

def png(b):
    """BD's skins are 8-bit PNGs (indexed with their own PLTE and tRNS, or RGBA). -> (opaque mask, brightness 0..255)"""
    p = 8; idat = b''; trns = None; plte = None
    while p < len(b):
        n, t = struct.unpack('>I4s', b[p:p + 8]); d = b[p + 8:p + 8 + n]; p += 12 + n
        if t == b'IHDR': w, h, bd, ct, _, _, il = struct.unpack('>IIBBBBB', d)
        elif t == b'IDAT': idat += d
        elif t == b'tRNS': trns = d
        elif t == b'PLTE': plte = d
    if bd != 8 or il != 0 or ct not in (3, 6): raise SystemExit('unexpected PNG kind %d/%d/%d' % (bd, ct, il))
    ch = 1 if ct == 3 else 4
    raw = zlib.decompress(idat); st = w * ch; out = np.zeros((h, st), np.uint8); prev = np.zeros(st, np.int32)
    for y in range(h):
        f = raw[y * (st + 1)]; line = np.frombuffer(raw[y * (st + 1) + 1:(y + 1) * (st + 1)], np.uint8).astype(np.int32)
        cur = np.zeros(st, np.int32)
        if f == 0: cur = line
        elif f == 2: cur = (line + prev) & 255
        else:
            for i in range(st):
                a = cur[i - ch] if i >= ch else 0; bb = prev[i]; c = prev[i - ch] if i >= ch else 0
                if f == 1: v = a
                elif f == 3: v = (a + bb) >> 1
                else:
                    pa = abs(bb - c); pb = abs(a - c); pc = abs(a + bb - 2 * c)
                    v = a if pa <= pb and pa <= pc else (bb if pb <= pc else c)
                cur[i] = (line[i] + v) & 255
        out[y] = cur; prev = cur
    if ct == 3:
        P = np.frombuffer(plte, np.uint8).reshape(-1, 3).astype(float)
        al = np.full(256, 255); al[:len(trns or b'')] = np.frombuffer(trns or b'', np.uint8)
        return al[out] > 128, P[out].max(-1)
    a = out.reshape(h, w, 4)
    return a[..., 3] > 128, a[..., :3].astype(float).max(2)

def rects(mask):
    """greedy rectangles covering a boolean grid -> [(x, y, w, h)]"""
    m = mask.copy(); h, w = m.shape; out = []
    for y in range(h):
        x = 0
        while x < w:
            if not m[y, x]: x += 1; continue
            x1 = x
            while x1 < w and m[y, x1]: x1 += 1
            y1 = y + 1
            while y1 < h and m[y1, x:x1].all(): y1 += 1
            m[y:y1, x:x1] = False
            out.append((x, y, x1 - x, y1 - y)); x = x1
    return out

def shape(mask, lum, n):
    """the picture at n cells a side: two tones (1 body, 0 the darker rim), simplified until it costs MAXRECT at most"""
    h, w = mask.shape
    ys = (np.arange(h) * n // h); xs = (np.arange(w) * n // w)
    cov = np.zeros((n, n)); cnt = np.zeros((n, n)); ls = np.zeros((n, n))
    np.add.at(cnt, (ys[:, None], xs[None, :]), 1.0)
    np.add.at(cov, (ys[:, None], xs[None, :]), mask.astype(float))
    np.add.at(ls, (ys[:, None], xs[None, :]), np.where(mask, lum, 0.0))
    frac = cov / np.maximum(cnt, 1); mean = ls / np.maximum(cov, 1)
    med = np.median(lum[mask])
    thr = 0.34
    while True:
        on = frac >= thr
        # a lone cell with no neighbour goes first when the picture is too dear
        if thr > 0.34:
            p = np.pad(on, 1)
            nb = sum(p[1 + dy:1 + dy + n, 1 + dx:1 + dx + n] for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - on
            on &= nb >= (1 if thr < 0.5 else 2)
        body = on & (mean >= med * 0.93)
        r = [(x, y, w_, h_, 1) for x, y, w_, h_ in rects(body)] + [(x, y, w_, h_, 0) for x, y, w_, h_ in rects(on & ~body)]
        if len(r) <= MAXRECT: return r, on.mean()
        if thr > 0.6:        # still too dear: one tone
            r = [(x, y, w_, h_, 1) for x, y, w_, h_ in rects(on)]
            if len(r) <= MAXRECT or thr > 0.9: return r, on.mean()
        thr += 0.04

def main():
    if len(sys.argv) < 2: raise SystemExit(__doc__)
    z = zipfile.ZipFile(sys.argv[1]); names = {n.lower(): n for n in z.namelist()}
    # our floor classes: frames (V label order) from residue_cards.zs, skins and scales from MODELDEF.residue
    cards = open(os.path.join(ROOT, 'zscript', 'rsqgo', 'residue_cards.zs')).read()
    frames = {}
    for m in re.finditer(r'class RSQGO_R_(\w+) : RSQGO_ResFloor\s*\{(.*?)\n\}', cards, re.S):
        vs = re.findall(r'\bV(\d+):\s*\n\s*(\w{4}) (\w) ', m.group(2))
        if vs: frames[m.group(1)] = [(s, l) for _, s, l in sorted(vs, key=lambda v: int(v[0]))]
    md = open(os.path.join(ROOT, 'MODELDEF.residue')).read()
    model = {}
    for m in re.finditer(r'Model RSQGO_R_(\w+)\s*\{(.*?)\}', md, re.S):
        b = m.group(2)
        if 'bloodspot.md3' not in b.lower(): continue
        path = re.search(r'Path "([^"]+)"', b).group(1); skin = re.search(r'Skin 0 "([^"]+)"', b).group(1)
        sc = float(re.search(r'Scale ([\d.]+)', b).group(1)); fi = re.search(r'FrameIndex (\w{4}) (\w)', b)
        model[(m.group(1), fi.group(1), fi.group(2))] = (path + '/' + skin, sc)
    skins = []; rows = []
    for cls in sorted(frames):
        fr = []
        for spr, let in frames[cls]:
            if (cls, spr, let) not in model: fr = None; break
            sk, sc = model[(cls, spr, let)]
            if sk not in skins: skins.append(sk)
            fr.append((skins.index(sk), sc))
        if fr: rows.append((cls, fr))
    # the quad BD's model draws: bloodspot.md3's corners, a unit plane a little short of 1
    half = 0.945
    rect = []; first = []; count = []; cover = []
    for sk in skins:
        mask, lum = png(z.read(names[sk.lower()]))
        for n in LODS:
            r, c = shape(mask, lum, n)
            first.append(len(rect)); count.append(len(r)); cover.append(c)
            rect += [x | (y << 6) | ((w - 1) << 12) | ((h - 1) << 18) | (t << 24) for x, y, w, h, t in r]
    def arr(kind, name, vals, per=16):
        s = '\tstatic const %s %s[] = {\n' % (kind, name)
        for i in range(0, len(vals), per): s += '\t\t' + ', '.join(str(v) for v in vals[i:i + per]) + (',\n' if i + per < len(vals) else '\n')
        return s + '\t};\n'
    o = ['// RSQ Gore painted floor blood: the data. GENERATED by Gore/tools/paint_gen.py from %s. Never hand-edit.' % os.path.basename(sys.argv[1]),
         '// %d skins x %d sizes (%s cells a side), %d rectangles. A rectangle: x | y << 6 | (w - 1) << 12 | (h - 1) << 18 | tone << 24' % (len(skins), len(LODS), ', '.join(str(n) for n in LODS), len(rect)),
         '// (tone 1 the blood, 0 its darker parts). Skins: ' + ', '.join('%d %s' % (i, s.split('/')[-1]) for i, s in enumerate(skins)), '',
         'class RSQGO_PaintData', '{', '\tconst NSKIN = %d;' % len(skins), '\tconst NLOD = %d;' % len(LODS), '\tconst HALF = %.3f;      // BD\'s quad: half a side, before MODELDEF\'s Scale and the actor\'s' % half]
    o.append(arr('int', 'lodN', list(LODS)).rstrip())
    o.append(arr('int', 'first', first).rstrip()); o.append(arr('int', 'count', count).rstrip()); o.append(arr('int', 'rect', rect, 12).rstrip())
    o.append('\t// our floor classes (BD\'s names), each one\'s frames in V-label order: the skin and MODELDEF\'s Scale')
    o.append(arr('String', 'clsName', ['"%s"' % c for c, _ in rows], 6).rstrip())
    f0 = []; fn = []; fs = []; fc = []
    for c, fr in rows:
        f0.append(len(fs)); fn.append(len(fr))
        for sk, sc in fr: fs.append(sk); fc.append(sc)
    o.append(arr('int', 'clsFirst', f0).rstrip()); o.append(arr('int', 'clsCount', fn).rstrip())
    o.append(arr('int', 'frSkin', fs).rstrip()); o.append(arr('double', 'frScale', fc).rstrip()); o.append('}')
    open(os.path.join(ROOT, 'zscript', 'rsqgo', 'paint_data.zs'), 'w', newline='\n').write('\n'.join(o) + '\n')

    def w(name, text): open(os.path.join(ROOT, name), 'w', newline='\n').write(text)
    w('ANIMDEFS.paint', '\n'.join(['// RSQ Gore painted floor blood -- GENERATED by Gore/tools/paint_gen.py. Never hand-edit.',
        '// A tile\'s blood: %d x %d texels, one a map unit, painted by zscript/rsqgo/paint.zs.' % (SIZE, SIZE)]
        + ['canvastexture RSQGPC%02d %d %d' % (k, SIZE, SIZE) for k in range(TMAX)]
        + ['// the looks: Droplets\' settings for the shared blood shader (paint.zs Looks; red Wet, green Neon, blue Living Pools)',
           'canvastexture RSQGFLG 4 4']) + '\n')
    w('TEXTURES.paint', '\n'.join(['// RSQ Gore painted floor blood -- GENERATED by Gore/tools/paint_gen.py. Never hand-edit.',
        '// A tile\'s skin is a clear picture: its material (GLDEFS.paint) draws the blood.']
        + ['Texture "RSQGPS%02d", 8, 8 { Patch "graphics/rsqgo/RSQGPSKN.png", 0, 0 }' % k for k in range(TMAX)]) + '\n')
    w('GLDEFS.paint', '\n'.join(['// RSQ Gore painted floor blood -- GENERATED by Gore/tools/paint_gen.py. Never hand-edit.',
        '// The tile shader reads the tile\'s canvas: black is no blood, anything else is blood of that colour. The skin is an',
        '// ordinary texture, so the model is drawn solid, in the opaque pass, with depth: it never sorts against sprites.']
        + ['HardwareShader Texture "RSQGPS%02d" { Shader "shaders/rsqgo/paint.fp" Texture "bloodtex" "RSQGPC%02d" Texture "rsdrflags" "RSQGFLG" }' % (k, k) for k in range(TMAX)]) + '\n')
    # the shader itself is RSQ Droplets' (owner 2026-12-17 00:55: one look for all painted blood)
    import subprocess; subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'paint_shader.py')], check=True)
    m = ['// RSQ Gore painted floor blood -- GENERATED by Gore/tools/paint_gen.py. Never hand-edit.',
         '// One flat quad, %d units a side, under BD\'s own spots (their ZOffset is 0.6 and up); frame = tile.' % SIZE]
    for k in range(TMAX):
        m.append('Model RSQGO_PaintTile\n{\n   Path "models/rsqgo"\n   Model 0 "ptile.md3"\n   Skin 0 "RSQGPS%02d"\n   Scale %d %d 1\n   ZOffset 0.3\n   FrameIndex RGPT %s 0 0\n}' % (k, SIZE // 2, SIZE // 2, chr(65 + k)))
    w('MODELDEF.paint', '\n'.join(m) + '\n')
    # the quad: flat, double-sided, -1..1; u with +x, v with +y
    verts = [(-1, -1, 0), (1, -1, 0), (1, 1, 0), (-1, 1, 0)]; st = [(0, 0), (1, 0), (1, 1), (0, 1)]
    tris = [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)]
    frame = struct.pack('<3f3f3ff16s', -1, -1, 0, 1, 1, 0, 0, 0, 0, 1.5, b'f0'); shader = struct.pack('<64si', b'', 0)
    tri_b = b''.join(struct.pack('<3i', *t) for t in tris); st_b = b''.join(struct.pack('<2f', *s) for s in st)
    xyz_b = b''.join(struct.pack('<3hH', x * 64, y * 64, zz * 64, 0) for x, y, zz in verts)
    ot = 108; osh = ot + len(tri_b); ost = osh + len(shader); ox = ost + len(st_b); oe = ox + len(xyz_b)
    surf = struct.pack('<4s64s10i', b'IDP3', b'quad', 0, 1, 1, 4, 4, ot, osh, ost, ox, oe) + tri_b + shader + st_b + xyz_b
    hdr = struct.pack('<4si64s9i', b'IDP3', 15, b'quad', 0, 1, 0, 1, 0, 108, 108 + len(frame), 108 + len(frame), 108 + len(frame) + len(surf))
    os.makedirs(os.path.join(ROOT, 'models', 'rsqgo'), exist_ok=True)
    open(os.path.join(ROOT, 'models', 'rsqgo', 'ptile.md3'), 'wb').write(hdr + frame + surf)
    def solid(path, rgba):
        raw = b''.join(b'\0' + bytes(rgba) * 8 for _ in range(8))
        def ch(t, d): return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
        open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', 8, 8, 8, 6, 0, 0, 0)) + ch(b'IDAT', zlib.compress(raw)) + ch(b'IEND', b''))
    solid(os.path.join(ROOT, 'graphics', 'rsqgo', 'RSQGPSKN.png'), (0, 0, 0, 0))
    solid(os.path.join(ROOT, 'graphics', 'rsqgo', 'RSQGPWHT.png'), (255, 255, 255, 255))
    print('%d floor classes, %d skins, %d rectangles (%s); %d tiles' % (len(rows), len(skins), len(rect),
          ' '.join('%s:%s' % (skins[i // len(LODS)].split('/')[-1].split('.')[0], count[i]) for i in range(len(count))), TMAX))
    missing = sorted(set(frames) - set(c for c, _ in rows))
    if missing: print('no model block for: ' + ' '.join(missing))

if __name__ == '__main__':
    main()

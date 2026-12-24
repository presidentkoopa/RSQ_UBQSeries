"""TOOL ONLY. For room.py's views: every machine of the lanes that were built beside it, where its own script puts it, by its own MODELDEF block; and people, if a wad is given
(pictures of the game's own monsters are read out of the owner's wad for a drawing, never kept)."""
import glob, os, re, struct
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); A = os.path.abspath(os.path.join(HERE, '..', '..', '..')) + '/ArcadeSystems/'
BL = {}
for f in sorted(glob.glob(A + 'MODELDEF.*')):
    for m in re.finditer(r'(?ms)^Model\s+(\w+)\s*\{(.*?)^\}', open(f).read()):
        b = m[2]; g = re.search(r'Model\s+0\s+"([^"]+)"', b); s = re.search(r'(?:Skin|SurfaceSkin)\s+0\s+(?:0\s+)?"([^"]+)"', b); p = re.search(r'Path\s+"models/rsqas/?([^"]*)"', b); k = re.search(r'(?m)^\s*Scale\s+([\d.]+)', b)
        if g and s: d = (p[1] + '/') if p and p[1] else ''; BL.setdefault(m[1], (d + g[1], d + s[1], float(k[1]) if k else 1.))
P = [('RSQAS_PropVendor', 162, -242, 0, 0), ('RSQAS_PropVendorSign', 162, -242, 0, 0), ('RSQAS_PropGunKiosk', 447.6, -106, 0, 90), ('RSQAS_PropSwitch', -447.6, 204, 0, 270), ('RSQAS_PropThrow', -445, 204, 42, 0), ('RSQAS_StonePic', 402, 204, 0, 225, 1.35, 'tomblit.png'), ('RSQAS_PropPoker', 472, 166, 0, 0),
     ('RSQAS_PropCrane', -424, 150, 0, 0), ('RSQAS_PropHockey', -380, -125, 0, 0), ('RSQAS_PropBench', 330, -240, 0, 0), ('RSQAS_PropCab', -152, -242, 0, 0), ('RSQAS_PropPoolLamp', 880, 152, 0, 0), ('RSQAS_PropCueRack', 880, 246, 0, 180),
     ('RSQAS_BowlHouse', 978, 774, 0, 0), ('RSQAS_BowlReturn', 978, 449, 0, 0), ('RSQAS_LaneArtLeft', 846, 745, 51.7, 0), ('RSQAS_LaneArtRight', 1112, 745, 51.7, 0), ('RSQAS_LaneArtOver', 978, 1020.6, 33.3, 0)]
for i in range(8): P.append(('RSQAS_PropCoil', 162 + 14.4 - (i % 4) * 9.6, -242, (48.5 if i < 4 else 36.5) + 1.6, 90))
for i in range(13): P.append(('RSQAS_PropTierLamp', -446.65, 189, 14 + 5 * i, 270))
for n, x in enumerate((884, 936, 1020, 1072)):
    P += [(c, x, 774, 0, 0) for c in ('RSQAS_BowlBed', 'RSQAS_BowlPit')] + [('RSQAS_BowlTubes', x, 774, 0, 0, 1, ('ltube_vio.jpg', 'ltube_cya.jpg', 'ltube_pnk.jpg', 'ltube_amb.jpg')[n])] + [('RSQAS_BowlBoard', x, 634, 80 / 1.2, 0), ('RSQAS_BowlSetter', x, 1030, 40, 0)]
    P += [('RSQAS_BowlPin', x + dx * 6 * 1.0, 1030 + r * 5.2 * 2, 2, 0) for r in range(4) for dx in [k - r / 2 for k in range(r + 1)] if not (n == 2 and (r, dx) in ((2, -1), (3, .5)))]
for k in range(5): P.append(('RSQAS_BowlBall', 978 + (-3.7 if k % 2 else 3.7), 426.4 + k * 6.6, 22.5 / 1.2, 0))
for x, hu in ((1200, 0), (1240, 1), (1280, 1), (1320, 2)): P += [('RSQAS_SkiBed', x, 432, 0, 0, 1, 'ski%d.jpg' % hu), ('RSQAS_SkiTubes', x, 432, 0, 0, 1, 'ltube_%s.jpg' % ('cya', 'pnk', 'amb')[hu]), ('RSQAS_SkiRings', x, 432, 0, 0)] + [('RSQAS_SkiButton', x + 15, 435, 27.3 / 1.2, 0)] + [('RSQAS_SkiBall', x - 12.2 + k * 3.05, 435.1, 17.05 / 1.2, 0) for k in range(9)]
fan = lambda n: [float(v) for v in re.search(r'static const double ' + n + r'\[\] = \{([^}]*)\}', re.sub(r'//.*', '', open(A + 'zscript/rsqas/fan.zs').read()))[1].split(',')]
for x, y, z, a, w in zip(*(fan(n) for n in ('FX', 'FY', 'FZ', 'FA', 'FW'))): P += [(c, x, y, z, a, w / 60) for c in ('RSQAS_PropFan', 'RSQAS_PropFanBlades')]
sm = lambda n: [float(v) for v in re.search(r'static const double ' + n + r'\[\] = \{([^}]*)\}', re.sub(r'//.*', '', open(A + 'zscript/rsqas/smoke.zs').read()))[1].split(',')]
for x, y, z in zip(sm('TX'), sm('TY'), sm('TZ')): P.append(('RSQAS_PropAshtray', x, y, z, 0))

for k in (0, 1):                                                 # the bathrooms (zscript/rsqas/bath.zs)
    sx = lambda x: -744 - x if k else x
    P += [('RSQAS_Bath' + c, sx(x), -298, 30, 180) for x in (-251, -203) for c in ('Basin',)] + [('RSQAS_BathToilet' + 'V' * k, sx(-281 + 53 * i), -490, 0, 0) for i in range(3)] + [('RSQAS_BathDoor' + 'V' * k, sx(-301 + 53 * i), -424, 0, (180 if k else 0) + (1 - 2 * k) * a) for i, a in enumerate((-70, 0, 8))]
    P += [('RSQAS_BathFrame', sx(-224), -282.2, 73, 180), ('RSQAS_BathSign', sx(-307.7), -332, 95, 90 if k else -90), ('RSQAS_BathSignLit', sx(-307.7), -332, 95, 90 if k else -90)] + [(c, sx(x), -282.1, 76, 180) for x in (-291, -161) for c in ('RSQAS_BathSconce', 'RSQAS_BathSconceLit')]
    P += [('RSQAS_Bath%s%s%d' % (h, 'EV'[k], c), sx(-227), -387, 0, 0) for h in ('Neon', 'Halo') for c in range(3)]
    P += [('RSQAS_BathRoll', sx(-256 + 53 * i), -464, 27, 90 if not k else -90) for i in range(3)] + [('RSQAS_BathSeat', sx(-165), -356, 0, 90 if not k else -90)]
P += [('RSQAS_Bath%sW2' % h, -372, -340, 0, 0) for h in ('Neon', 'Halo')] + [('RSQAS_BathTowels', x, -388, 31, 0) for x in (-402, -342)] + [(c, x, -421.9, 76, 0) for x in (-408, -336) for c in ('RSQAS_BathSconce', 'RSQAS_BathSconceLit')]


# who, where, how he looks: (sprite and frame, x, y, floor height, way he faces)
PEOPLE = [('BOS2A', -372, -409, 0, 90), ('TROOA', 561, 128, 14, 90), ('SPOSA', 597, 128, 14, 90), ('SKELA', 669, 128, 14, 60), ('TROOF', 1020, 476, 0, 90), ('SPOSA', 936, 440, 0, 60), ('BOSSA', 870, 92, 0, 80), ('BOS2A', 925, 205, 0, 230), ('TROOA', 1376, 180, 0, 40),
          ('CPOSA', 1240, 398, 0, 95), ('HEADA', 1515, 250, 44, 0), ('SKELA', 1500, 116, 0, 40), ('BSPIA', 760, 430, 0, 300)]
def people(wad, cam):
    b = open(wad, 'rb').read(); n, d = struct.unpack('<ii', b[4:12]); L = {}
    for i in range(n): p, l, nm = struct.unpack('<ii8s', b[d + 16 * i:d + 16 * i + 16]); L.setdefault(nm.rstrip(b'\0').decode('latin1'), (p, l))
    pal = np.frombuffer(b, np.uint8, 768, L['PLAYPAL'][0]).reshape(256, 3)
    import math
    for s, x, y, z, a in PEOPLE:
        rot = int(((math.degrees(math.atan2(cam[1] - y, cam[0] - x)) - a + 22.5) % 360) // 45) + 1; flip = False
        k = next((q for q in L if q.startswith(s) and len(q) >= 6 and (q[5] == '0' or q[5] == str(rot))), None)
        if not k: k = next((q for q in L if q.startswith(s[:4]) and len(q) == 8 and q[6] == s[4] and q[7] == str(rot)), None); flip = True
        if not k: continue
        p = L[k][0]; w, h, ox, oy = struct.unpack_from('<4h', b, p); im = np.zeros((h, w, 4), np.uint8)
        for c in range(w):
            o = p + struct.unpack_from('<i', b, p + 8 + 4 * c)[0]
            while b[o] != 255: t, m = b[o], b[o + 1]; im[t:t + m, c, :3] = pal[np.frombuffer(b, np.uint8, m, o + 3)]; im[t:t + m, c, 3] = 255; o += m + 4
        if flip: im = im[:, ::-1]; ox = w - ox
        yield k, Image.fromarray(im), x, y, z, w, h, ox, oy


def lit():
    a = A + 'models/rsqas/'; g = lambda n: np.asarray(Image.open(a + n).convert('RGB'), float); return Image.fromarray(np.clip(g('tombstone.png') * .8 + g('tombvein.png') * .6 + g('tombrose.png') * .4, 0, 255).astype(np.uint8))
def skin(f):
    if f == 'tomblit.png': return lit()             # (the stone with its breath on it, for a picture)
    return skin1(f)
def skin1(f):
    """what its own neon throws on it, as shaders/rsqas/neon.fp adds it"""
    q = A + 'models/rsqas/' + f; sp = os.path.splitext(q)[0] + '_spill.jpg'; im = Image.open(q).convert('RGB')
    if os.path.exists(sp): im = Image.fromarray(np.clip(np.asarray(im, float) + 1.0 * np.asarray(Image.open(sp).convert('RGB').resize(im.size), float), 0, 255).astype(np.uint8))
    return im

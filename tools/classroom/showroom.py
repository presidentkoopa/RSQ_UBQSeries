#!/usr/bin/env python3
"""TOOL ONLY. The training hall's things to look at: the series' own models, set up in the room that teaches them (owner 2026-12-24 17:35: "no invented art or sound, take from the repo").
A model is asked for by the class it has in its own mod's MODELDEF; its pieces, skins and surfaces are read from that block, the files are copied into Controls/models/rsqct/show, and the
size is measured from the mesh: h is how long its longest side shall be, whatever scale its maker used. Written by gen_classroom.py: Controls/MODELDEF.txt, Controls/zscript/rsqct/show_data.zs."""
import glob, os, re, shutil, struct
from PIL import Image
HUB = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); OUT = os.path.join(HUB, 'Controls', 'models', 'rsqct', 'show')
ITEMS, KINDS, COPIED = [], {}, {}

def bounds(path):
    if path.lower().endswith('.obj'):
        v = [[float(q) for q in l.split()[1:4]] for l in open(path, errors='replace') if l.startswith('v ')]; v = [(p[0], p[2], p[1]) for p in v]
        return [min(p[i] for p in v) for i in range(3)], [max(p[i] for p in v) for i in range(3)]
    b = open(path, 'rb').read(); ns, of = struct.unpack_from('<i', b, 84)[0], struct.unpack_from('<i', b, 100)[0]; lo, hi = [9e9] * 3, [-9e9] * 3
    for _ in range(ns):
        nf, nsh, nv = struct.unpack_from('<iii', b, of + 72); ov, oe = struct.unpack_from('<i', b, of + 100)[0], struct.unpack_from('<i', b, of + 104)[0]
        for i in range(nv):
            p = struct.unpack_from('<hhh', b, of + ov + 8 * i)
            for a in range(3): lo[a] = min(lo[a], p[a] / 64.); hi[a] = max(hi[a], p[a] / 64.)
        of += oe
    return lo, hi
def find(folder, d, name):
    p = os.path.join(HUB, folder, d, name)
    if os.path.exists(p): return p
    for q in glob.glob(os.path.join(HUB, folder, '**', name), recursive=True): return q
    want = name.lower()
    for r, _, fs in os.walk(os.path.join(HUB, folder)):
        for f in fs:
            if f.lower() == want: return os.path.join(r, f)
    raise SystemExit('showroom: no %s in %s/%s' % (name, folder, d))
def block(folder, cls):
    for f in sorted(glob.glob(os.path.join(HUB, folder, 'MODELDEF*')) + glob.glob(os.path.join(HUB, folder, 'modeldef*'))):
        t = '\n'.join(l.split('//')[0] for l in open(f, errors='replace').read().splitlines()); m = re.search(r'(?is)^\s*model\s+"?%s"?\s*\{(.*?)\}' % re.escape(cls), t, re.M)
        if m: return m.group(1)
    raise SystemExit('showroom: no Model %s in %s' % (cls, folder))
def take(src, size=1024):
    if src in COPIED: return COPIED[src]
    n = 'm%03d' % len(COPIED) + os.path.splitext(src)[1].lower(); dst = os.path.join(OUT, n); COPIED[src] = n
    if n.endswith(('.png', '.jpg', '.jpeg')):
        im = Image.open(src)
        if max(im.size) > size: im.thumbnail((size, size), Image.LANCZOS)
        im.save(dst, **({'quality': 88} if n.endswith('g') and not n.endswith('png') else {}))
    else: shutil.copyfile(src, dst)
    return n
def show(room, folder, cls, x, y, h, z=0., angle=0., pitch=0., roll=0., spin=0., skin=None, add=False, bob=0., only=None):
    """stand one in a room: middle at x, y; its foot z over the floor (or its middle there, when it spins or is tipped: it hangs); h its longest side. skin: another picture for surface 0. only: these Model numbers"""
    ITEMS.append((room, kind(folder, cls, h, skin, add, only), x, y, z, angle, pitch, roll, spin, bob))
def kind(folder, cls, h, skin=None, add=False, only=None):
    key = (folder, cls, h, skin, add, only)
    if key in KINDS: return KINDS[key][0]
    t = block(folder, cls); d = (re.findall(r'(?im)^\s*path\s+"([^"]+)"', t) or [''])[0]; rows = []; lo, hi = [9e9] * 3, [-9e9] * 3
    first = re.search(r'(?im)^\s*(?:frameindex|frame)\s+"?\S+"?\s+\S+\s+(\d+)', t); drawn = set(re.findall(r'(?im)^\s*(?:frameindex|frame)\s+"?\S+"?\s+\S+\s+(\d+)', t))
    for n, f in re.findall(r'(?im)^\s*model\s+(\d+)\s+"([^"]+)"', t):
        if (only is not None and int(n) not in only) or (drawn and n not in drawn): continue
        p = find(folder, d, f); a, b = bounds(p); lo = [min(q) for q in zip(lo, a)]; hi = [max(q) for q in zip(hi, b)]; k = len(set(r[0] for r in rows)); rows.append((k, 'Model %d "%s"' % (k, take(p))))
        for sn, sf in re.findall(r'(?im)^\s*skin\s+(\d+)\s+"([^"]+)"', t):
            if sn == n: rows.append((k, 'Skin %d "%s"' % (k, take(find(folder, d, skin if skin and k == 0 else sf)))))
        for sn, su, sf in re.findall(r'(?im)^\s*surfaceskin\s+(\d+)\s+(\d+)\s+"([^"]+)"', t):
            if sn == n: rows.append((k, 'SurfaceSkin %d %s "%s"' % (k, su, take(find(folder, d, sf)))))
    if not rows: raise SystemExit('showroom: nothing drawn in %s %s' % (folder, cls))
    s = h / max(hi[i] - lo[i] for i in range(3)); name = 'RSQCT_Show%02d' % len(KINDS); mid = [(lo[i] + hi[i]) / 2 for i in range(3)]
    n = 1 + max(r[0] for r in rows)
    KINDS[key] = (name, 'Model %s\n{\n\tPath "models/rsqct/show"\n%s\n\tScale %.4f %.4f %.4f\n\tCORRECTPIXELSTRETCH\n\tUSEACTORPITCH\n\tUSEACTORROLL\n\tDONTCULLBACKFACES\n\tOffset %.3f %.3f %.3f\n%s\n}\n' % (
        name, '\n'.join('\t' + r[1] for r in rows), s, s, s, -mid[0] * s, -mid[1] * s, -mid[2] * s, '\n'.join('\tFrameIndex BAL1 A %d 0' % i for i in range(n))), (hi[2] - lo[2]) * s / 2, add, '%s %s' % (folder, cls))
    return name
def write():
    os.makedirs(OUT, exist_ok=True)
    head = '// Written by tools/classroom/showroom.py (gen_classroom.py runs it): the things that stand in the training hall, each a model of the series\' own.\n'
    open(os.path.join(HUB, 'Controls', 'MODELDEF.txt'), 'w').write(head + ''.join('// %s\n%s' % (k[4], k[1]) for k in KINDS.values()))
    bits = ''
    for i, (f, sc) in enumerate((('shard1', 5), ('shard4', 5), ('sliver1', 5))):
        d = 'Ballistics/models/rsqbl/debris/'; m, t = take(os.path.join(HUB, d + 'glass/%s.md3' % f)), take(os.path.join(HUB, d + 'skin_glass.png'))
        bits += 'Model RSQCT_GlassBit%d { Path "models/rsqct/show" Model 0 "%s" Skin 0 "%s" Scale %d %d %d USEACTORPITCH USEACTORROLL DONTCULLBACKFACES FrameIndex BAL1 A 0 0 }\n' % (i, m, t, sc, sc, sc)
    open(os.path.join(HUB, 'Controls', 'MODELDEF.txt'), 'a').write('// the pieces of broken glass: RSQ Ballistics\' own\n' + bits)
    z = head + ''.join('class %s : RSQCT_Show { Default { %s } }\n' % (k[0], 'RenderStyle "Add"; +BRIGHT' if k[3] else '') for k in KINDS.values())
    half = {k[0]: k[2] for k in KINDS.values()}
    z += 'class RSQCT_ShowData play\n{\n\tconst N = %d;\n' % len(ITEMS)
    col = lambda ty, nm, f: '\tstatic const %s %s[] = { %s };\n' % (ty, nm, ', '.join(f(i) for i in ITEMS))
    z += col('String', 'CLS', lambda i: '"%s"' % i[1]) + col('double', 'X', lambda i: '%.1f' % i[2]) + col('double', 'Y', lambda i: '%.1f' % i[3])
    z += col('double', 'Z', lambda i: '%.1f' % (i[4] + (0 if i[8] or i[6] or i[7] else half[i[1]]))) + col('double', 'A', lambda i: '%.1f' % i[5]) + col('double', 'P', lambda i: '%.1f' % i[6]) + col('double', 'R', lambda i: '%.1f' % i[7])
    z += col('double', 'SPIN', lambda i: '%.2f' % i[8]) + col('double', 'BOB', lambda i: '%.1f' % i[9]) + '}\n'
    open(os.path.join(HUB, 'Controls', 'zscript', 'rsqct', 'show_data.zs'), 'w').write(z)
    print('showroom: %d things of %d kinds, %d files, %d KB' % (len(ITEMS), len(KINDS), len(COPIED), sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) >> 10))
def clear():
    del ITEMS[:]; KINDS.clear(); COPIED.clear(); shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)

#!/usr/bin/env python3
"""TOOL ONLY. zscript/rsqas/boardcheck.zs worked out here, to see the page and check its numbers without the game.
    python3 boardcheck_view.py out.png|out.gif <maps read, or -1 for all> <wad> [wad ...]"""
import math, os, re, struct, sys, glob, collections
from PIL import Image, ImageDraw
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'ArcadeSystems'); Z = open(A + '/zscript/rsqas/boardcheck.zs').read()
HP = {3004: 20, 9: 30, 65: 70, 3001: 60, 3002: 150, 58: 150, 3006: 100, 3005: 400, 69: 500, 3003: 1000, 68: 500, 71: 400, 66: 300, 67: 600, 64: 700, 16: 4000, 7: 3000, 84: 50}
KIN = re.findall(r'"([^"]*)"', re.search(r'KIN\[\] = \{(.*?)\};', Z, re.S)[1]); SO = ['TECH', 'HELL', 'WORKS', 'WILD', 'KEEP']; OF = [(int(c, 16) >> 16, int(c, 16) >> 8 & 255, int(c, 16) & 255) for c in re.findall(r'0x(\w{6})', re.search(r'Color Of\(int k\).*', Z)[0])]
def kin(t):
    t = t.lower(); k = 0
    for a in KIN:
        if a == '/': k += 1
        elif (t == 'metal') if a == 'metal|' else t.startswith(a): return (0, 1, 4, 3, 2)[k]
    return -1
ALL = []; USUAL = [float(v) for v in re.search(r'USUAL\[\] = \{ ([^}]*) \}', Z)[1].split(',')]
u16 = lambda d, i: struct.unpack_from('<H', d, i)[0]; s16 = lambda d, i: struct.unpack_from('<h', d, i)[0]; name = lambda d, i: d[i:i + 8].split(b'\0')[0].decode('latin1')
def title(f): s = re.sub(r'[_\-+]+', ' ', os.path.splitext(os.path.basename(f))[0]); return re.sub(r'(?<=[a-z])(?=[A-Z])', ' ', s).upper().lstrip()[:31]
files, maps = [], []
for fi, f in enumerate(sys.argv[3:]):
    d = open(f, 'rb').read(); n, o = struct.unpack_from('<ii', d, 4); L = [(name(d, o + 16 * i + 8), *struct.unpack_from('<ii', d, o + 16 * i)) for i in range(n)]; files.append(dict(n=title(f), l=n, m=0, r=0, s=5381))
    for i, (nm, p, s) in enumerate(L):
        if i + 1 < n and L[i + 1][0] == 'THINGS': maps.append((fi, nm, {a: d[q:q + z] for a, q, z in L[i + 1:i + 12] if a in ('THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SECTORS')})); files[fi]['m'] += 1
N = len(maps); upto = N if int(sys.argv[2]) < 0 else int(sys.argv[2]); sort = [0] * 5; T = collections.Counter(); plans = []
tile = 74.
while tile > 6 and int(740 / tile) * int(482 / tile) < N: tile -= .5
cols = int(740 / tile); D = 34 if N <= 60 else 22 if N <= 320 else 16 if N <= 800 else 11
def read(i):
    fi, nm, l = maps[i]; th, ld, sd, vt, sc = (l.get(k, b'') for k in ('THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SECTORS')); got = [0] * 5; X = []
    for k in range(0, len(th) - 9, 10):
        fl, t = u16(th, k + 8), u16(th, k + 6)
        if fl & 4 and not fl & 16 and t in HP: T['foes'] += 1; T['hp'] += HP[t]; T['heavy'] += t in (16, 7, 64)
    nv = len(vt) // 4; out = 0
    for k in range(0, len(ld) - 13, 14):
        a, b = u16(ld, k), u16(ld, k + 2); out |= u16(ld, k + 6) in (51, 124, 198)
        if a < nv and b < nv: X.append((s16(vt, a * 4), s16(vt, a * 4 + 2), s16(vt, b * 4), s16(vt, b * 4 + 2)))
    T['secret'] += out; ns = len(sd) // 30
    for k in range(0, ns, max(1, ns // 220)):
        for p in (4, 12, 20):
            q = kin(name(sd, k * 30 + p)) if name(sd, k * 30 + p) not in ('', '-') else -1
            if q >= 0: got[q] += 1
    ns = len(sc) // 26
    for k in range(0, ns, max(1, ns // 120)):
        for p in (4, 12):
            q = kin(name(sc, k * 26 + p))
            if q >= 0: got[q] += 3
    ALL.append(got); s = max(range(5), key=lambda q: ((got[q] / sum(got) + .02) / (USUAL[q] + .05), -q)) if max(got) else 3; sort[s] += 1; h = files[fi]['s']
    for v in (len(th), len(ld), len(vt), len(sc)): h = h * 33 + v & 0xFFFFFFFF
    for k in range(0, len(ld), 97): h = h * 33 + ld[k] & 0xFFFFFFFF
    files[fi]['s'] = h; files[fi]['r'] += 1
    ax, ay, bx, by = min(min(q[0], q[2]) for q in X), min(min(q[1], q[3]) for q in X), max(max(q[0], q[2]) for q in X), max(max(q[1], q[3]) for q in X); z = (D - .01) / max(1, bx - ax, by - ay); ox, oy = (D - (bx - ax) * z) / 2, (D - (by - ay) * z) / 2; on = set()
    for a, b, c, e in X[::max(1, len(X) // 3000)]:
        px, py, qx, qy = ox + (a - ax) * z, oy + (by - b) * z, ox + (c - ax) * z, oy + (by - e) * z; st = int(max(abs(qx - px), abs(qy - py))) + 1
        for j in range(st + 1): on.add((min(D - 1, max(0, int(px + (qx - px) * j / st))), min(D - 1, max(0, int(py + (qy - py) * j / st)))))
    plans.append((s, on))
G = {}
def draw(at, full=False):
    K = 1.6; im = Image.new('RGB', (int(800 * K), int(900 * K))); dr = ImageDraw.Draw(im)
    def say(s, x, y, c, k=10):
        for i, ch in enumerate(str(s)):
            p = A + '/graphics/rsqas/RQCW%03d.png' % ord(ch)
            if ch == ' ' or not os.path.exists(p): continue
            if (ch, k, c) not in G: g = Image.open(p).convert('RGBA').resize((int(k * K),) * 2, Image.LANCZOS); r, q, b, a = g.split(); G[ch, k, c] = Image.merge('RGBA', [v.point(lambda t, m=m: t * m // 255) for v, m in zip((r, q, b), c)] + [a])
            im.paste(G[ch, k, c], (int((x + i * k) * K), int(y * K)), G[ch, k, c])
    right = lambda s, x, y, c: say(s, x - len(str(s)) * 10, y, c); bar = lambda x, y, w, h, c: w > 0 and dr.rectangle((x * K, y * K, (x + w) * K - 1, max(y * K, (y + h) * K - 1)), fill=c); g, w, dk, pink = (72, 255, 112), (232, 255, 232), (28, 120, 56), (255, 88, 216)
    say('RSQ DOOM ARCADE SYSTEM', 30, 26, w, 20); right('BOARD CHECK', 770, 34, g); bar(30, 56, 740, 1.5, dk)
    for i, (a, b) in enumerate((('MAIN BOARD', 'QUESTZDOOM 17.3'), ('ROUTE UNIT', 'READY'), ('HAND UNITS', '2 OF 2'))): say(a, 30, 70 + i * 17, g); say(b, 250, 70 + i * 17, w)
    say('ROM', 30, 132, dk); say('FILE', 80, 132, dk); right('LUMPS', 462, 132, dk); right('MAPS', 526, 132, dk); right('CHECKSUM', 650, 132, dk); now = maps[at][0] if at < N else len(files) - 1; fr = max(0, min(now - 5, len(files) - 6))
    for i in range(fr, min(len(files), fr + 6, now + 1)):
        y, f = 149 + (i - fr) * 17, files[i]; al = f['r'] >= f['m']; right(i + 1, 60, y, g); say(f['n'], 80, y, w); right(f['l'], 462, y, g); right(f['r'], 526, y, g); right('%08X' % f['s'], 650, y, g if al else dk)
        if al: right('OK', 770, y, w)
    bar(30, 258, 740, 1.5, dk); top = max(8., N * .34, *sort)
    for i, (a, b) in enumerate((('MAPS', at), ('HOSTILES', T['foes']), ('TOTAL HP', T['hp']), ('HEAVY UNITS', T['heavy']), ('SECRET EXITS', T['secret']))):
        y = 270 + i * 18; say(a, 30, y, g); right(format(b, ','), 320, y, w); wd = 290 * sort[i] / top; say(SO[i], 370, y, OF[i]); bar(430, y - 1, wd, 11, OF[i]); bar(430, y - 1, wd, 2, tuple(int(v * .75 + 64) for v in OF[i])); say(sort[i], 436 + wd, y, w)
    c = tile * .9 / D
    for i, (s, on) in enumerate(plans):
        for u, v in on: x, y = 30 + i % cols * tile + u * c, 372 + i // cols * tile + v * c; dr.rectangle((x * K, y * K, (x + c) * K - .5, (y + c) * K - .5), fill=OF[s])
    if at >= N: say('ALL ROMS OK.', 30, 866, w); say('BUILDING ROUTES', 170, 866, pink); bar(324, 865, 10, 11, pink)
    else: bar(30 + at % cols * tile + tile * .32, 372 + at // cols * tile + tile * .32, tile * .26, tile * .26, (40, 140, 62))
    right('SEED 1221', 770, 866, g); return im
if sys.argv[1].endswith('.gif'):
    F = []
    for i in range(N + 1):
        if i % 4 == 0 or i == N: F.append(draw(i).resize((640, 720), Image.LANCZOS))
        if i < N: read(i)
    F[0].save(sys.argv[1], save_all=True, append_images=F[1:] + [F[-1]] * 14, duration=130, loop=0, optimize=True)
else:
    for i in range(upto): read(i)
    draw(upto).save(sys.argv[1])
m_ = [sum(g[k] / max(1, sum(g)) for g in ALL) / max(1, len(ALL)) for k in range(5)]; print('usual shares here', ['%.3f' % v for v in m_])
print(N, 'maps', dict(T), dict(zip(SO, sort)), 'tile', tile)

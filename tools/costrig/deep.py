#!/usr/bin/env python3
"""deep.py <deep_X.json.gz> <qzdoom.exe> [phase] [min %] : the game's call tree from sl_deep.py's samples, main loop down.
No symbols: every function is named by where it starts (and by the names in deep_names.txt beside this file). The chain is checked frame by
frame with the program's own unwind table: a return address counts only where the frame below it ends exactly there."""
import sys, json, gzip, struct, bisect, collections, os
S = json.load(gzip.open(sys.argv[1])); d = open(sys.argv[2], 'rb').read(); ph = sys.argv[3] if len(sys.argv) > 3 else 'cpu_fight'; mn = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
pe = struct.unpack_from('<I', d, 0x3C)[0]; ns, = struct.unpack_from('<H', d, pe + 6); os_, = struct.unpack_from('<H', d, pe + 20); opt = pe + 24
secs = [struct.unpack_from('<8sIIII', d, opt + os_ + 40 * i) for i in range(ns)]
def fo(r):
    for n, vs, va, rs, ra in secs:
        if va <= r < va + max(vs, rs): return r - va + ra
erva, esz = struct.unpack_from('<II', d, opt + 112 + 8 * 3); o = fo(erva); RF = [struct.unpack_from('<III', d, o + 12 * i) for i in range(esz // 12)]; RF = [r for r in RF if r[0]]; B = [r[0] for r in RF]
def frame(rf, depth=0):      # bytes between the return address and rsp in the body
    p = fo(rf[2]); v = d[p]; n = d[p + 2]; c = 0; sz = 0; codes = struct.unpack_from('<%dH' % n, d, p + 4)
    while c < n:
        op = (codes[c] >> 8) & 15; inf = codes[c] >> 12
        if op == 0: sz += 8; c += 1
        elif op == 1:
            if inf == 0: sz += codes[c + 1] * 8; c += 2
            else: sz += codes[c + 1] | codes[c + 2] << 16; c += 3
        elif op == 2: sz += inf * 8 + 8; c += 1
        elif op in (4, 8): c += 2
        elif op in (5, 9): c += 3
        elif op == 3: c += 1
        else: c += 1
    if (v >> 3) & 4 and depth < 8:      # chained: the first part of the function has its own
        q = p + 4 + ((n + 1) & ~1) * 2; sz += frame(struct.unpack_from('<III', d, q), depth + 1)
    return sz
FC = {}
def fn(off):
    i = bisect.bisect_right(B, off) - 1
    if i < 0 or not (RF[i][0] <= off < RF[i][1]): return None
    if i not in FC:
        rf = RF[i]; r2 = rf; g = 0
        while True:      # the function a chained piece belongs to
            p = fo(r2[2]); v = d[p]
            if not (v >> 3) & 4 or g > 8: break
            n = d[p + 2]; r2 = struct.unpack_from('<III', d, p + 4 + ((n + 1) & ~1) * 2); g += 1
        FC[i] = (r2[0], frame(rf))
    return FC[i]
NM = {}
nf = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'deep_names.txt')
if os.path.exists(nf):
    for l in open(nf):
        if l.strip() and l[0] != '#': a, b = l.split(None, 1); NM[int(a, 16)] = b.strip()
nm = lambda f: NM.get(f, 'f_%x' % f)
def chain(st):      # st: (bytes below the stack's top, offset), any order
    st = sorted((a, o) for a, o in st); best = []
    val = dict(st)
    # from the top down: a slot whose own frame ends at a known slot follows it
    # own frame of the function holding return address o at slot a: its caller's return address sits at a - frame - 8 bytes nearer the top
    up = {}
    for a, o in st:
        f = fn(o)
        if f and d[fo(o) - 5:fo(o) - 4] in (b'\\xe8',) or f: up[a] = a - f[1] - 8
    L = {}
    for a, o in st:
        if a in up: L[a] = (L[up[a]][0] + 1, up[a]) if up[a] in L else (1, None)
    if not L: return []
    a = max(L, key=lambda x: (L[x][0], x)); c = []
    while a is not None: c.append(val[a]); a = L[a][1]
    return c[::-1]
T = collections.Counter(); self = collections.Counter(); n = 0; bad = 0
for t, p, m, off, st in S['samples']:
    if p != ph: continue
    n += 1; c = chain(st); k = tuple(nm(fn(o)[0]) for o in c)
    if m == 'qzdoom.exe' and fn(off): k += (nm(fn(off)[0]),)
    else: k += ('[%s]' % (m or 'script').replace('.dll', ''),)
    for i in range(1, len(k) + 1): T[k[:i]] += 1
kids = collections.defaultdict(list)
for k in T: kids[k[:-1]].append(k)
def show(k, dep):
    for q in sorted(kids[k], key=lambda x: -T[x]):
        if 100. * T[q] / n >= mn: print('%s%5.1f%% %s' % ('  ' * dep, 100. * T[q] / n, q[-1])); show(q, dep + 1)
print(ph, n, 'samples'); show((), 0)

"""spot.py <doom2.wad>: where on MAP01 there is room to act it all out, facing north as he starts (the engine keeps his facing). Prints the best places."""
import struct, math, sys
d = open(sys.argv[1], 'rb').read(); n, o = struct.unpack('<2i', d[4:12]); L = [(struct.unpack('<2i', d[o+i*16:o+i*16+8]), d[o+i*16+8:o+i*16+16].rstrip(b'\0').decode()) for i in range(n)]
k = next(i for i, l in enumerate(L) if l[1] == 'MAP01'); g = lambda nm: next(d[p:p+s] for (p, s), q in L[k+1:k+11] if q == nm); cut = lambda b, z, f, a=0: [struct.unpack(f, b[i+a:i+a+struct.calcsize(f)]) for i in range(0, len(b), z)]
V, S, D, W = cut(g('VERTEXES'), 4, '<2h'), cut(g('SECTORS'), 26, '<2h'), [x[0] for x in cut(g('SIDEDEFS'), 30, '<h', 28)], cut(g('LINEDEFS'), 14, '<7H')
def ray(x, y, a):
    dx, dy = math.cos(a), math.sin(a); r = []
    for i, w in enumerate(W):
        (x1, y1), (x2, y2) = V[w[0]], V[w[1]]; ex, ey = x2-x1, y2-y1; de = dx*ey-dy*ex
        if abs(de) < 1e-9: continue
        t, u = ((x1-x)*ey-(y1-y)*ex)/de, ((x1-x)*dy-(y1-y)*dx)/de
        if 0 <= u <= 1 and t > 0: r.append((t, i))
    return sorted(r)
def sec(x, y):
    r = ray(x+.13, y+.07, 1.234)
    if not r: return None
    w = W[r[0][1]]; (x1, y1), (x2, y2) = V[w[0]], V[w[1]]; sd = w[5] if (x-x1)*(y2-y1)-(y-y1)*(x2-x1) > 0 else w[6]
    return None if sd == 65535 else D[sd]
def clear(x, y, a, s0):
    s = s0
    for t, i in ray(x, y, a):
        w = W[i]
        if w[6] == 65535: return t
        p = (D[w[5]], D[w[6]]); nx = p[0] if p[1] == s else p[1]
        if abs(S[nx][0]-S[s0][0]) > 1 or S[nx][1]-S[nx][0] < 115: return t
        s = nx
    return 0
if __name__ == '__main__':
    best = []
    for x in range(-500, 1700, 32):
        for y in range(300, 2700, 32):
            s = sec(x, y)
            if s is None or S[s][1]-S[s][0] < 115: continue
            f = min(clear(x, y, math.radians(90+q), s) for q in (-12, -6, 0, 6, 12))
            if f < 300: continue
            r = min(clear(x, y, math.radians(q), s) for q in range(0, 360, 15))
            if r >= 60: best.append((round(r), round(f), x, y, S[s]))
    best.sort(reverse=True); print(len(best), best[:6]); a, b = sec(192, 1760), sec(992, 1188); print('door', S[a], 'exit', S[b], round(clear(992, 1188, math.radians(270), b)))

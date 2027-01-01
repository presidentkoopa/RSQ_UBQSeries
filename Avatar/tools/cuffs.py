"""THE END OF A GAUNTLET IS THE INSIDE OF A CUFF, NOT A FLAT OLIVE LID. The owner, 2027-01-01 12:20, of hands that are not to have it: "the chunk olive void that is the avatar hands / back of their wrists".

    python cuffs.py <file.md3|file.iqm|pack.pk3> ...        each is changed where it lies; one that is done already is left as it is

Every gauntlet was shut with a flat lid in the glove's own colour (fingers.py, closed), wider than the arm that goes into it. The lid goes: the rim runs back into the cuff, in the glove's colour, and ends in the dark that is in
there, so that the arm comes out of something. No point of the hand itself is moved, on no frame: every hold is as it was. The same file is RSQ_UBQSeries Avatar/tools/cuffs.py."""
import io, math, os, re, struct, sys, zipfile
import numpy as np

DARK = (.0317, .0044)                                            # a black spot that is in every picture a gauntlet wears (models/rsqav/rsqav*.png)
LEAST = 25.0                                                     # cm2 (or the same share of a body's units): smaller flat spots are fingertips


def lids(P, uv, t):
    """the lid's triangles, and its rim as loops of corners in order"""
    a = uv[t]; flat = np.where((a.max(1) - a.min(1)).max(1) < 1e-4)[0]
    if not len(flat): return []
    W = np.unique(np.round(P * 64).astype(int), axis=0, return_inverse=True)[1].ravel()
    near = {}; out = []
    for k in flat:
        for x in t[k]: near.setdefault(W[x], []).append(k)
    left = set(flat.tolist())
    while left:
        st = [left.pop()]; grp = [st[0]]
        while st:
            for x in t[st.pop()]:
                for k in near[W[x]]:
                    if k in left: left.discard(k); st.append(k); grp.append(k)
        area = np.linalg.norm(np.cross(P[t[grp][:, 1]] - P[t[grp][:, 0]], P[t[grp][:, 2]] - P[t[grp][:, 0]]), axis=1).sum() / 2
        edge = {}
        for k in grp:
            for i in range(3):
                p, q = t[k][i], t[k][(i + 1) % 3]; edge[W[p], W[q]] = (p, q)
        rim = {e[0]: (e[1], v[0]) for e, v in edge.items() if (e[1], e[0]) not in edge}
        loop = []
        if rim:
            s = c = next(iter(rim))
            while c in rim:
                loop.append(rim[c][1]); c = rim[c][0]
                if c == s or len(loop) > len(rim): break
            if c != s or len(loop) != len(rim): loop = []
        out.append((area, grp, loop))
    return out


def deepen(frames, norms, uv, t, scale=1.0):
    """frames, norms: [f][v, 3]. -> the same with the lid turned in, the source corner of every new one, or None"""
    if (np.abs(uv - DARK).max(1) < 1e-4).any(): return None       # done already
    L = [l for l in lids(frames[0], uv, t) if l[0] > LEAST * scale * scale and len(l[2]) >= 6]
    if not L: return None
    area, grp, loop = max(L, key=lambda l: l[0]); loop = np.array(loop); n = len(loop); v0 = len(uv); dead = np.zeros(len(t), bool); dead[grp] = True
    col = uv[loop].mean(0); F, N = [], []
    for P, Q in zip(frames, norms):
        R = P[loop]; c = R.mean(0); ax = np.cross(R - c, np.roll(R, -1, 0) - c).sum(0); ax /= np.linalg.norm(ax); ax = ax if ax @ (c - P[:v0].mean(0)) > 0 else -ax      # out of the lid, away from the hand
        deep = .34 * math.sqrt(area)
        A = R; B = c + (R - c) * .90 - ax * deep * .22; C = c + (R - c) * .80 - ax * deep
        inw = (c - R) - ax * ((c - R) @ ax)[:, None]; inw /= np.maximum(np.linalg.norm(inw, axis=1, keepdims=True), 1e-9); lip = inw * .5 + ax * .8; lip /= np.linalg.norm(lip, axis=1, keepdims=True)
        F.append(np.vstack([P, A, B, B, C, (c - ax * deep)[None]])); N.append(np.vstack([Q, lip, lip, inw, inw, ax[None]]))
    a, b, b2, c2, m = v0, v0 + n, v0 + 2 * n, v0 + 3 * n, v0 + 4 * n
    T = []
    for i in range(n):
        j = (i + 1) % n
        T += [(a + i, a + j, b + j), (a + i, b + j, b + i), (b2 + i, b2 + j, c2 + j), (b2 + i, c2 + j, c2 + i), (c2 + i, c2 + j, m)]
    U = np.vstack([uv, np.repeat(col[None], 2 * n, 0), np.repeat([DARK], 2 * n + 1, 0)])
    return F, N, U, np.vstack([t[~dead], np.array(T)]), np.r_[np.arange(v0), loop, loop, loop, loop, loop[:1]]


def _pack(n):
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    lng = np.round(np.arccos(np.clip(n[:, 2], -1, 1)) * 128 / np.pi).astype(int) & 255; lat = np.round(np.arctan2(n[:, 1], n[:, 0]) * 128 / np.pi).astype(int) & 255
    return (lat << 8 | lng).astype('<u2')


def md3(d, scale=1.0):
    h = struct.unpack_from('<9i', d, 72); nf, ns, of, ot, os_ = h[1], h[3], h[5], h[6], h[7]
    if ns != 1: return None
    sn, (sf, snf, nsh, nv, nt, otri, osh, ost, oxyz, oend) = d[os_ + 4:os_ + 68], struct.unpack_from('<10i', d, os_ + 68)
    t = np.frombuffer(d, '<i4', nt * 3, os_ + otri).reshape(-1, 3).astype(int); uv = np.frombuffer(d, '<f4', nv * 2, os_ + ost).reshape(-1, 2).astype(float)
    a = np.frombuffer(d, '<i2', nv * nf * 4, os_ + oxyz).reshape(nf, nv, 4); P = a[..., :3] / 64.0; q = a[..., 3].astype(int) & 0xffff; la, ln = (q >> 8) * np.pi / 128, (q & 255) * np.pi / 128
    Q = np.stack([np.cos(la) * np.sin(ln), np.sin(la) * np.sin(ln), np.cos(ln)], 2); r = deepen(P, Q, uv, t, scale)
    if not r: return None
    F, N, U, T, src = r; xyz = b''
    for p, n in zip(F, N):
        z = np.zeros((len(p), 4), '<i2'); z[:, :3] = np.clip(np.round(p * 64), -32768, 32767); z[:, 3] = _pack(n).view('<i2'); xyz += z.tobytes()
    tb, sb, ub = T.astype('<i4').tobytes(), d[os_ + osh:os_ + osh + 68 * nsh], U.astype('<f4').tobytes(); o1 = 108; o2 = o1 + len(tb); o3 = o2 + len(sb); o4 = o3 + len(ub); o5 = o4 + len(xyz)
    s = b'IDP3' + sn + struct.pack('<10i', sf, snf, nsh, len(U), len(T), o1, o2, o3, o4, o5) + tb + sb + ub + xyz; b = bytearray(d[:os_] + s); struct.pack_into('<i', b, 104, os_ + len(s))
    return bytes(b)


def iqm(d):
    d = bytearray(d); h = list(struct.unpack_from('<27I', d, 16)); A = {}
    for i in range(h[7]):
        ty, fl, fm, sz, o = struct.unpack_from('<5I', d, h[9] + 20 * i); dt = {7: '<f4', 1: 'u1', 4: '<u2'}.get(fm)
        if not dt: return None
        A[ty] = (i, np.frombuffer(bytes(d), dt, h[8] * sz, o).reshape(-1, sz))
    if h[5] != 1: return None
    t = np.frombuffer(bytes(d), '<u4', h[10] * 3, h[11]).reshape(-1, 3).astype(int); r = deepen([A[0][1].astype(float)], [A[2][1].astype(float)], A[1][1].astype(float), t)
    if not r: return None
    F, N, U, T, src = r; new = {0: F[0], 1: U, 2: N[0]}
    def put(x):
        while len(d) % 4: d.append(0)
        at = len(d); d.extend(x); return at
    for ty, (i, a) in A.items(): struct.pack_into('<I', d, h[9] + 20 * i + 16, put((new[ty] if ty in new else a[src]).astype(a.dtype).tobytes()))
    h[11] = put(T.astype('<u4').tobytes()); h[12] = put(np.full(len(T) * 3, 0xffffffff, '<u4').tobytes()) if h[12] else 0
    struct.pack_into('<4I', d, h[6] + 8, 0, len(U), 0, len(T)); h[8], h[10] = len(U), len(T); struct.pack_into('<27I', d, 16, *h)
    struct.pack_into('<I', d, 20, len(d))                         # the file says how long it is
    return bytes(d)


def one(n, d): return iqm(d) if n.endswith('.iqm') else md3(d, 1 / 2.4696 if re.search(r'rsqav/(hand|setfree|held)_?\w*\.md3$', n.replace('\\', '/')) and re.search(r'hand_[rl]\.md3$', n) else 1.0)


def main(*files):
    for f in files:
        if f.endswith('.pk3'):
            from .patch import into
            with zipfile.ZipFile(f) as z: new = {n: b for n in z.namelist() if re.match(r'models/rsqav/\w+\.(md3|iqm)$', n) for b in [one(n, z.read(n))] if b}
            if new: into(f, new)
            print('cuffs: %d hands in %s' % (len(new), os.path.basename(f)))
        else:
            b = one(f, open(f, 'rb').read())
            if b: open(f, 'wb').write(b)
            print('cuffs: %s %s' % (f, 'turned in' if b else 'left as it is'))


if __name__ == '__main__': main(*sys.argv[1:])

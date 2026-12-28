"""The shield as it is now, drawn from both sides and the edge: what the forged one is measured against."""
import struct, sys, numpy as np, cv2
M = '../../models/shieldsaw/'
def md3(p, frame):
    d = open(p, 'rb').read(); ns = struct.unpack_from('<i', d, 84)[0]; o = struct.unpack_from('<i', d, 100)[0]; out = []
    for _ in range(ns):
        h = struct.unpack_from('<10i', d, o + 68); nv, nt = h[3], h[4]; T = np.frombuffer(d, '<i4', nt * 3, o + h[5]).reshape(-1, 3); UV = np.frombuffer(d, '<f4', nv * 2, o + h[7]).reshape(-1, 2)
        V = np.frombuffer(d, '<i2', nv * 4, o + h[8] + frame * nv * 8).reshape(-1, 4)[:, :3] / 64.; out.append((V, T, UV, d[o + 4:o + 68].split(b'\0')[0].decode())); o += h[9]
    return out
def draw(parts, ax, S=700, k=9.5, c=None):
    R, U, F = ax; im = np.full((S, S, 3), 60, np.uint8); zb = np.full((S, S), -1e9)
    for V, T, UV, tex in parts:
        h, w = tex.shape[:2]; X = (V - c) @ R * k + S / 2; Y = S / 2 - (V - c) @ U * k; Z = V @ F
        for t in T:
            x, y, z, uv = X[t], Y[t], Z[t], UV[t]; a = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
            if abs(a) < 1e-6: continue
            x0, x1, y0, y1 = max(int(x.min()), 0), min(int(x.max()) + 1, S - 1), max(int(y.min()), 0), min(int(y.max()) + 1, S - 1)
            if x1 < x0 or y1 < y0: continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); b1 = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / a; b2 = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / a; b0 = 1 - b1 - b2
            ok = (b0 >= -1e-3) & (b1 >= -1e-3) & (b2 >= -1e-3); zz = b0 * z[0] + b1 * z[1] + b2 * z[2]; ok &= zz > zb[gy, gx]
            u = ((b0 * uv[0, 0] + b1 * uv[1, 0] + b2 * uv[2, 0]) % 1 * w).astype(int).clip(0, w - 1); v = ((b0 * uv[0, 1] + b1 * uv[1, 1] + b2 * uv[2, 1]) % 1 * h).astype(int).clip(0, h - 1)
            n = np.cross(V[t[1]] - V[t[0]], V[t[2]] - V[t[0]]); n = abs(n @ F) / max(np.linalg.norm(n), 1e-9)
            zb[gy[ok], gx[ok]] = zz[ok]; im[gy[ok], gx[ok]] = np.clip(tex[v[ok], u[ok]] * (.7 + 1.1 * n), 0, 255)
    return im
if __name__ == '__main__':
    A, B = cv2.imread('old_pictures/shieldsaw_HD.png'), cv2.imread('old_pictures/shieldsaw_b_HD.png'); X, Y, Z = np.eye(3); rows = []
    for fs, fa in ((0, 0), (3, 5)):
        P = [(V, T, U, B) for V, T, U, n in md3(M + 'shield.md3', fs)] + [(V, T, U, A) for V, T, U, n in md3(M + 'shieldsaw.md3', fa)]; allv = np.vstack([p[0] for p in P]); c = (allv.min(0) + allv.max(0)) / 2
        print(fs, fa, 'box', allv.min(0).round(1), allv.max(0).round(1)); s = np.array([.35, .8, .35]); s /= np.linalg.norm(s); r = np.cross(Z, s); r /= np.linalg.norm(r)
        rows.append(np.hstack([draw(P, (-X, Z, Y), c=c), draw(P, (X, Z, -Y), c=c), draw(P, (Y, Z, X), c=c), draw(P, (r, np.cross(s, r), s), c=c)]))
    cv2.imwrite('now.jpg', np.vstack(rows))

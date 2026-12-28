"""low.npz + calm.npy  ->  the ShieldSaw's models and picture, in ../../models/shieldsaw. Same files, same frames, same places as the old ones, so the scripts and MODELDEF stay as they are but for the skins.
shield*.md3     the back half, 4 frames (all one: nothing in it moves). shieldsaw*.md3  the front half and the saw: 0 teeth in, 1 to 4 coming out, 5 to 7 turning. s2..s5 are 1.125 to 1.5 times, about the grip.
shield_weapon.md3  the disc in flight, 16 frames, its front to +y and its middle at 0."""
import math, os, struct, sys; import cv2, numpy as np
sys.path.insert(0, 'shield'); L = np.load('shield/low.npz'); OUT = '../../models/shieldsaw/'; TAU = 2 * math.pi; PIVOT = 27.8
names = [k[:-2] for k in L.files if k.endswith('_v')]; base = lambda n: n.rstrip('0123456789')
FRONT = {'dish', 'ring', 'rim', 'claw', 'eye', 'bolt', 'race', 'tooth'}; HANDLE = {'post', 'grip'}
def Ry(a): c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])       # +: from up toward +x, the way the saw turns
def corners(n):
    v, f, u, m = (L[n + '_' + k] for k in ('v', 'f', 'uv', 'n')); p = v[f].astype(float); m = m.reshape(-1, 3, 3).astype(float); u = u.reshape(-1, 3, 2).astype(float)
    if n == 'grip':                                                                                            # THE OLD BAR'S PLACE AND THICKNESS (x 4.70, y 2.14, .78 from its middle): the marine's fist and the glove are posed on that. Sculpted 1.19 thick at y 2.9: too fat, too high
        p[..., 0] = 14.1 + (p[..., 0] - 14.1) * .655; p[..., 1] = 2.14 + (p[..., 1] - 2.9) * .655
    bad = np.einsum('ij,ij->i', np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), m.sum(1)) < 0                  # the lower post and tab are mirrored: their faces look inward till they are turned round
    for q in (p, m, u): q[bad] = q[bad][:, ::-1]
    return p.reshape(-1, 3), m.reshape(-1, 3), u.reshape(-1, 2)
def teeth(n, fold, spin):
    """A tooth folded back by `fold` about its own pin, then the whole ring turned by `spin`."""
    p, m, u = corners(n); a = TAU * (int(n[5:] or 0)) / 16; R0 = Ry(a); q, k = p @ R0, m @ R0                # back to the top
    pin = np.array([0, 0, PIVOT]); F = Ry(fold); sink = np.array([0, 0, -.55 * min(1, fold / math.radians(100))]); q = (q - pin) @ F.T + pin + sink; R = Ry(a + spin); return q @ R.T, k @ F.T @ R.T, u
def half(which, fold=0., spin=0.):
    P = [teeth(n, fold, spin) if base(n) == 'tooth' else corners(n) for n in names if which(base(n))]; return [np.concatenate(x) for x in zip(*P)]
def weld(frames):
    """One corner for all that agree in every frame."""
    key = np.hstack([np.round(np.hstack([p, n * 40]), 3) for p, n, _ in frames] + [np.round(frames[0][2] * 8192)]); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); T = inv.reshape(-1, 3)
    return [(p[first], n[first]) for p, n, _ in frames], frames[0][2][first], T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 2] != T[:, 0])]
def md3(path, F, uv, T, name, skin, scale=1.):
    # a surface may hold 65535 corners in this engine; the old teeth had 6,184
    nf = len(F); nv = len(uv); s = b''; T = T[:, ::-1]                                                          # MD3 winds the other way
    sh = skin.encode().ljust(64, b'\0') + struct.pack('<i', 0); tri = T.astype('<i4').tobytes(); st = uv.astype('<f4').tobytes(); xyz = b''; fr = b''
    for p, n in F:
        q = p * scale; n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); la, lo = np.arctan2(n[:, 1], n[:, 0]) % TAU, np.arccos(n[:, 2].clip(-1, 1))
        e = ((np.round(la * 255 / TAU).astype(int) & 255) << 8 | (np.round(lo * 255 / TAU).astype(int) & 255)).astype('<u2'); a = np.zeros((nv, 4), '<i2'); r = np.round(q * 64); assert np.abs(r).max() < 32767; a[:, :3] = r; a[:, 3] = e.view('<i2'); xyz += a.tobytes()
        fr += struct.pack('<10f', *q.min(0), *q.max(0), 0, 0, 0, float(np.linalg.norm(q, axis=1).max())) + b'forged'.ljust(16, b'\0')
    ot = 108 + len(sh); os_, ox = ot + len(tri), ot + len(tri) + len(st); oe = ox + len(xyz); s = b'IDP3' + name.encode().ljust(64, b'\0') + struct.pack('<10i', 0, nf, 1, nv, len(T), ot, 108, os_, ox, oe) + sh + tri + st + xyz
    of = 108; osf = of + len(fr); open(path, 'wb').write(b'IDP3' + struct.pack('<i', 15) + name.encode().ljust(64, b'\0') + struct.pack('<9i', 0, nf, 0, 1, 0, of, osf, osf, osf + len(s)) + fr + s); return nv, len(T), osf + len(s)
if __name__ == '__main__':
    at = np.array([-9.4, 0, 0]); SK = 'shieldsaw_forged.png'
    back = half(lambda b: b not in FRONT); B = weld([back]); B = ([(B[0][0][0] + at, B[0][0][1])] * 4, *B[1:])
    folds = [100, 78, 48, 18, 0, 0, 0, 0]; S = weld([half(lambda b: b in FRONT, math.radians(f), math.radians(sp)) for f, sp in zip(folds, (0, 0, 0, 0, 0, 7.5, 15, 22.5))]); S = ([(p + at, n) for p, n in S[0]], *S[1:])
    for i, k in enumerate((1, 1.125, 1.25, 1.375, 1.5)):
        x = '' if not i else '_s%d' % (i + 1); a = md3(OUT + 'shield%s.md3' % x, *B, 'shield_holder', SK, k); b = md3(OUT + 'shieldsaw%s.md3' % x, *S, 'shield_front', SK, k)
    print('back', a, 'front', b)
    turn = np.diag([-1., -1., 1.]); mid = np.array([0, -8.6, 0]); fl = []                                      # in flight: the whole of it but the handle, once round in 16 frames; the teeth run ahead
    for j in range(16):
        R = Ry(TAU * j / 16); body = half(lambda b: b != 'tooth' and b not in HANDLE); t = half(lambda b: b == 'tooth', 0, math.radians(22.5 * 5 * j / 16)); p = np.concatenate([(body[0] - mid) @ R.T, t[0] - mid]) @ turn; n = np.concatenate([body[1] @ R.T, t[1]]) @ turn; fl.append((p, n, np.concatenate([body[2], t[2]])))
    print('disc', md3(OUT + 'shield_weapon.md3', *weld(fl), 'shield_weapon', SK))
    if os.path.exists('shield/calm.npy'):
        c = np.load('shield/calm.npy').astype(np.float32); w = np.float32([.2126, .7152, .0722])                   # the game lights it once more: darker, deeper, its colours kept (kit/surface.py develop)
        BRIGHT, COLOUR, DEPTH = .50, 1.12, 1.22; g = (c @ w)[..., None]; c = np.clip(g + (c - g) * COLOUR, 0, None) * BRIGHT; c *= (np.maximum(c @ w, 1e-5)[..., None] / .18) ** (DEPTH - 1); grey = (1 - (c.max(-1) - c.min(-1)) / np.maximum(c.max(-1), 1e-4) * 3).clip(0, 1); c *= (1 - .42 * grey * ((c @ w - .06) / .16).clip(0, 1))[..., None]                          # bare steel most of all
        c = (c / (1 + np.maximum(c - .6, 0) * .7)).clip(0, 1); c = np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055); im = (c[..., ::-1] * 255 + .5).astype(np.uint8); cv2.imwrite(OUT + SK, im, [cv2.IMWRITE_PNG_COMPRESSION, 9]); print('picture', im.shape, os.path.getsize(OUT + SK) // 1024, 'KB')

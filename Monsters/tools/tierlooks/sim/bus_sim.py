#!/usr/bin/env python3
# TEST ONLY. The tier shader's lean decode (shaders_src/common.glsl RS_BusDecode) run on the CPU, pixel by pixel, on a
# leaned camera-facing sprite, with the eye's picture shaped as asked: square pixels (the Linux rig), or a headset eye
# (unequal field of view left/right/up/down on a not-square target), where a pixel is not as wide as it is tall in the
# eye's tangent plane. pixelpos is carried in float32 as the GPU carries it. Prints, for each lean code 0..14, how many
# of the sprite's pixels read the right code / a wrong code / no clean read.
#   python3 bus_sim.py            every decode variant, both picture shapes
import numpy as np, sys
STEP = 0.15
def rot(ax, deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg)); m = np.eye(4)
    i, j = [(1, 2), (0, 2), (0, 1)][ax]
    m[i, i] = c; m[j, j] = c; m[i, j] = -s; m[j, i] = s
    return m
def view(eye, yaw, pitch, roll):
    t = np.eye(4); t[:3, 3] = -np.array(eye)
    s = np.diag([1.0, 1.2, 1.0, 1.0])           # the view stretches world y by 1.2 (hw_drawinfo.cpp)
    return rot(2, roll) @ rot(0, pitch) @ rot(1, yaw) @ s @ t
def decode(du, dv, dPx, dPy, E, V, mode, J, r=1.0):
    # returns code n (1..15), 0 (plain) or -1, exactly as the GLSL
    qn = np.cross(dPx, dPy); ql = np.linalg.norm(qn)
    if ql < 1e-12 or abs(qn[1]) > 0.17 * ql: return 0
    if E[2] > -1.0: return 0
    At = V[:3, :3].T
    def eyedir(s):
        if mode == 'old': return np.array([s[0], s[1], 0.0])
        if mode == 'proj':
            t = np.array([s[0], s[1] * r]); l = np.linalg.norm(t)
            return np.array([t[0] / l, t[1] / l, 0.0]) if l > 0 else np.array([s[0], s[1], 0.0])
        if mode == 'full': t = np.array([J[0] * s[0] + J[1] * s[1], J[2] * s[0] + J[3] * s[1]])
        else: t = np.array([J[0] * s[0], J[3] * s[1]])          # 'diag'
        l = np.linalg.norm(t)
        return np.array([t[0] / l, t[1] / l, 0.0]) if l > 0 else np.array([s[0], s[1], 0.0])
    Nv = At @ np.cross(E, eyedir((-du[1], du[0])))
    Nu = At @ np.cross(E, eyedir((-dv[1], dv[0])))
    lv, lu = np.linalg.norm(Nv), np.linalg.norm(Nu)
    if lv < 1e-12 or lu < 1e-12: return 0
    det = du[0] * dv[1] - du[1] * dv[0]
    Ju = (dPx * dv[1] - dPy * dv[0]) / det if abs(det) > 1e-20 else np.zeros(3)
    hd = np.array([Ju[0], Ju[2]]); hp = np.array([Nu[2], -Nu[0]])
    cp = np.linalg.norm(hp) / lu; ld, lp = np.linalg.norm(hd), np.linalg.norm(hp)
    if ld < 1e-9 and lp < 1e-9: return 0
    ud = hd / ld if ld > 1e-9 else np.zeros(2)
    up2 = hp / lp if lp > 1e-9 else ud
    if up2 @ ud < 0: up2 = -up2
    def sstep(a, b, x):
        t = min(1.0, max(0.0, (x - a) / (b - a))); return t * t * (3 - 2 * t)
    wp = sstep(0.03, 0.2, cp) if ld > 1e-9 else 1.0
    hh = ud * (1 - wp) + up2 * wp; hh /= np.linalg.norm(hh)
    uh = np.array([hh[0], 0.0, hh[1]])
    den = Nv @ uh
    if abs(den) < 1e-4 * lv: return 0
    tn = -Nv[1] / (1.2 * den)
    if wp > 0:
        nh = np.array([-uh[2], 0.0, uh[0]]); dn = Nu @ nh
        if abs(dn) > 1e-4 * lu:
            uh2 = uh + (wp * (tn / 1.2) * Nu[1] / dn) * nh; uh2 /= np.linalg.norm(uh2)
            den2 = Nv @ uh2
            if abs(den2) > 1e-4 * lv: tn = -Nv[1] / (1.2 * den2)
    k = np.degrees(np.arctan(abs(tn))) / STEP
    if abs((k % 1.0) - 0.5) < 0.2: return 0
    n = np.floor(k + 0.5)
    if n < 0.5: return 0
    if n > 15.5: return -1
    return int(n)
def run(shape, mode, rng, samples=400, off=(0, 0)):
    # shape: (tanL, tanR, tanU, tanD, W, H)
    tl, tr, tu, td, W, H = shape
    good = np.zeros(15, int); bad = np.zeros(15, int); none = np.zeros(15, int)
    for code in range(15):
        lean = np.radians((1 + code) * STEP) * (1 if rng.random() < 0.5 else -1)
        for _ in range(samples):
            eye = rng.uniform(-12000, 12000, 3); eye[1] = rng.uniform(-200, 1200)
            yaw, pitch, roll = rng.uniform(0, 360), rng.uniform(-25, 25), rng.uniform(-8, 8)
            V = view(eye, yaw, pitch, roll); Vi = np.linalg.inv(V)
            dist = np.exp(rng.uniform(np.log(48), np.log(2500)))
            # a pixel somewhere in the picture, the sprite's point on its ray
            i, j = rng.integers(8, W - 8), rng.integers(8, H - 8)
            def ray(i, j):
                tx = -tl + (i + 0.5) / W * (tl + tr); ty = -td + (j + 0.5) / H * (td + tu)
                return np.array([tx, ty, -1.0])
            r0 = ray(i, j); P0 = (Vi @ np.append(r0 * dist, 1.0))[:3]
            fw = P0 - eye; fw[1] = 0; fw /= np.linalg.norm(fw)
            uh = np.array([fw[2], 0.0, -fw[0]]); up = np.array([0.0, 1.0, 0.0])
            vax = up + 1.2 * np.tan(lean) * uh
            nrm = np.cross(uh, vax)
            def hit(i, j):
                d = Vi[:3, :3] @ ray(i, j)                         # world direction of the pixel's ray (V is affine)
                o = (Vi @ np.array([0, 0, 0, 1.0]))[:3]
                t = ((P0 - o) @ nrm) / (d @ nrm); P = o + t * d
                rel = P - P0
                # sprite coordinates: rel = a*uh + b*vax
                b = rel[1]; a = (rel - b * vax) @ uh
                return P, a / 64.0, -b / 64.0
            q = [hit(i + dx, j + dy) for dy in (0, 1) for dx in (0, 1)]
            P = [np.float32(x[0]).astype(np.float64) for x in q]     # pixelpos as float32
            du = np.array([q[1][1] - q[0][1], q[2][1] - q[0][1]]); dv = np.array([q[1][2] - q[0][2], q[2][2] - q[0][2]])
            dPx, dPy = P[1] - P[0], P[2] - P[0]
            V32 = V.astype(np.float32)
            Ee = [(V32 @ np.append(p, 1.0).astype(np.float32)).astype(np.float32) for p in P]
            tn = [np.array([e[0], e[1]], np.float32) / max(-e[2], np.float32(0.001)) for e in Ee]
            J = np.array([tn[1][0] - tn[0][0], tn[2][0] - tn[0][0], tn[1][1] - tn[0][1], tn[2][1] - tn[0][1]], np.float64)
            r = 1.0
            if mode == 'proj':
                # the picture's shape from the projection and this pixel's own place in it (float32, as the shader)
                Pm = np.zeros((4, 4), np.float32)
                Pm[0, 0] = 2 / (tl + tr); Pm[0, 2] = (tr - tl) / (tl + tr); Pm[1, 1] = 2 / (tu + td); Pm[1, 2] = (tu - td) / (tu + td)
                Pm[2, 2] = -1.0; Pm[2, 3] = -10.0; Pm[3, 2] = -1.0
                c = (Pm @ np.append(Ee[0][:3], np.float32(1.0)).astype(np.float32)).astype(np.float32)
                nd = c[:2] / c[3]
                fx, fy = np.float32(i + 0.5 + off[0]), np.float32(j + 0.5 + off[1])
                Wc = np.float32(2) * fx / (np.float32(1) + nd[0]); Hc = np.float32(2) * fy / (np.float32(1) + nd[1])
                r = float((Wc * abs(Pm[0, 0])) / (Hc * abs(Pm[1, 1])))
                rd = abs(J[3]) / abs(J[0]) if J[0] != 0 else 0.0
                if not (0.5 < r < 2.0) or abs(r - rd) > 0.08 * rd: r = 1.0
            n = decode(du, dv, dPx, dPy, Ee[0].astype(np.float64)[:3], V, mode, J, r)
            if n == code + 1: good[code] += 1
            elif n == 0: none[code] += 1
            else: bad[code] += 1
    return good, bad, none
if __name__ == '__main__':
    t = lambda d: float(np.tan(np.radians(d)))
    shapes = {'square pixels (the rig)': (1.0, 1.0, 1.0, 1.0, 1024, 1024),
              'pixels 1% off square': (1.0, 1.0, 1.0, 1.0, 1010, 1000),
              'pixels 3% off square': (1.0, 1.0, 1.0, 1.0, 1030, 1000),
              'headset eye (52/42/48/53 deg on 1832 x 1920)': (t(52), t(42), t(48), t(53), 1832, 1920)}
    for name, sh in shapes.items():
        print(name, ' pixel shape %.3f' % (((sh[0] + sh[1]) / sh[4]) / ((sh[2] + sh[3]) / sh[5])))
        for mode in ('old', 'full', 'diag', 'proj'):
            g, b, z = run(sh, mode, np.random.default_rng(7))
            tot = g + b + z
            print('  %-5s living 0-7: right %5.1f%% wrong %5.1f%% none %5.1f%% | flash and wipe 8-14: right %5.1f%% wrong %5.1f%% none %5.1f%%' % (
                mode, 100 * g[:8].sum() / tot[:8].sum(), 100 * b[:8].sum() / tot[:8].sum(), 100 * z[:8].sum() / tot[:8].sum(),
                100 * g[8:].sum() / tot[8:].sum(), 100 * b[8:].sum() / tot[8:].sum(), 100 * z[8:].sum() / tot[8:].sum()))

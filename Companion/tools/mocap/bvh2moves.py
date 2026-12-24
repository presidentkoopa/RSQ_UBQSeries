#!/usr/bin/env python3
"""bvh2moves.py: motion capture (BVH) in, the companion's table of moves out.

    python3 -I bvh2moves.py <folder of .bvh> clips.txt <out RQCMOVES.txt>      build the table
    python3 -I bvh2moves.py <folder of .bvh> --stats                          what each clip holds
    python3 -I bvh2moves.py --sheet RQCMOVES.txt out.png [clip ...]           draw the table as stick men

The companion's body is fifteen rigid pieces and a two-bone solver for each arm and leg (zscript/rsqco/body.zs), so
a move is not bones: it is, for every tic, WHERE THE HIPS ARE, HOW THE CHEST AND HEAD ARE TURNED, AND WHERE EACH
ANKLE AND WRIST GOES. This tool measures exactly those in a captured clip and writes them at 35 a second.

Everything is written in the body's own axes (x forward, y left, z up) round a point on the floor under the hips,
and in LEG LENGTHS (hips, ankles) or ARM LENGTHS (wrists), so it fits a body of any size: the game multiplies by
the body's own leg and arm. One line of the table is one tic, W numbers:

   0  hips x y z          z is height over where the ankles stand
   3  chest forward x y z  (a unit vector)        6  chest up x y z
   9  head forward x y z
  12  right ankle x y z, 15 foot yaw, 16 foot pitch (degrees; pitch + is toes down, 0 is flat)
  17  left ankle ...  20, 21
  22  right wrist from its shoulder x y z, 25 forearm's way x y z
  28  left wrist ...  31
  34  the root's own step this tic, x y (leg lengths)
  36  right foot is planted (1 or 0), 37 left foot. A foot is planted while its toe moves slower than 0.15 m/s, with a
      majority vote over a tenth of a second: Daniel Holden's rule (github orangeduck/Motion-Matching, MIT,
      resources/generate_database.py: contact_velocity_threshold = 0.15, median filter 6 frames of 60).

Source: the Carnegie Mellon University Graphics Lab Motion Capture Database (mocap.cs.cmu.edu), in B. Hahne's BVH
conversion (cgspeed.com). See ../../CREDITS.txt.
"""
import math, os, sys
import numpy as np

W = 38
FPS = 35.0


# ---------------------------------------------------------------- reading a BVH
class Joint:
    def __init__(s, name, parent):
        s.name, s.parent, s.offset, s.chan, s.at = name, parent, np.zeros(3), [], 0


def read_bvh(path):
    tok = open(path, errors="replace").read().split()
    joints, stack, i, nchan = [], [], 0, 0
    while tok[i] != "MOTION":
        t = tok[i]
        if t in ("ROOT", "JOINT"):
            j = Joint(tok[i + 1], stack[-1] if stack else None)
            joints.append(j); stack.append(j); i += 2
        elif t == "End":
            j = Joint((stack[-1].name if stack else "") + "_End", stack[-1])
            joints.append(j); stack.append(j); i += 2
        elif t == "OFFSET":
            stack[-1].offset = np.array([float(tok[i + 1]), float(tok[i + 2]), float(tok[i + 3])]); i += 4
        elif t == "CHANNELS":
            n = int(tok[i + 1]); stack[-1].chan = tok[i + 2:i + 2 + n]; stack[-1].at = nchan; nchan += n; i += 2 + n
        elif t == "}":
            stack.pop(); i += 1
        else:
            i += 1
    assert tok[i + 1] == "Frames:"
    frames = int(tok[i + 2]); dt = float(tok[i + 5])
    data = np.array(tok[i + 6:i + 6 + frames * nchan], dtype=float).reshape(frames, nchan)
    return joints, data, dt


def rot(axis, deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a); n = len(a)
    m = np.zeros((n, 3, 3)); m[:, 0, 0] = m[:, 1, 1] = m[:, 2, 2] = 1
    if axis == "X": m[:, 1, 1], m[:, 1, 2], m[:, 2, 1], m[:, 2, 2] = c, -s, s, c
    if axis == "Y": m[:, 0, 0], m[:, 0, 2], m[:, 2, 0], m[:, 2, 2] = c, s, -s, c
    if axis == "Z": m[:, 0, 0], m[:, 0, 1], m[:, 1, 0], m[:, 1, 1] = c, -s, s, c
    return m


def fk(joints, data):
    """every joint's place and turn in every frame, in the BVH's own axes"""
    n = len(data); pos, R = {}, {}
    for j in joints:
        local = np.tile(np.eye(3), (n, 1, 1)); tr = np.tile(j.offset, (n, 1))
        for k, c in enumerate(j.chan):
            v = data[:, j.at + k]
            if c.endswith("position"): tr[:, "XYZ".index(c[0])] = v if j.parent is None else tr[:, "XYZ".index(c[0])] + v
            else: local = local @ rot(c[0], v)
        if j.parent is None: pos[j.name], R[j.name] = tr, local
        else:
            p = j.parent.name
            pos[j.name] = pos[p] + np.einsum("nij,nj->ni", R[p], tr); R[j.name] = R[p] @ local
    return pos, R


def game(v):
    """BVH axes (x left, y up, z forward) to the body's (x forward, y left, z up)"""
    return np.stack([v[:, 2], v[:, 0], v[:, 1]], axis=1)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9)


def smooth(v, sigma):
    if sigma <= 0: return v
    r = int(sigma * 3) + 1; k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2); k /= k.sum()
    pad = np.concatenate([np.repeat(v[:1], r, 0), v, np.repeat(v[-1:], r, 0)])
    return np.stack([np.convolve(pad[:, c], k, "valid") for c in range(v.shape[1])], axis=1)


# ---------------------------------------------------------------- measuring a clip
class Clip:
    pass


def measure(path):
    joints, data, dt = read_bvh(path)
    by = {j.name: j for j in joints}
    pos, R = fk(joints, data)
    c = Clip(); c.dt = dt; c.n = len(data)
    g = lambda name: game(pos[name])
    c.hipL, c.hipR = g("LeftUpLeg"), g("RightUpLeg")
    c.pel = (c.hipL + c.hipR) * 0.5
    c.neck = g("Neck")
    c.shL, c.shR = g("LeftArm"), g("RightArm")
    c.elL, c.elR = g("LeftForeArm"), g("RightForeArm")
    c.wrL, c.wrR = g("LeftHand"), g("RightHand")
    c.anL, c.anR = g("LeftFoot"), g("RightFoot")
    c.toL, c.toR = g("LeftToeBase"), g("RightToeBase")
    c.headF = game(R["Head"][:, :, 2])                     # the head's own forward
    L = lambda name: float(np.linalg.norm(by[name].offset))
    c.leg = L("LeftLeg") + L("LeftFoot")                   # thigh and shin
    c.arm = L("LeftForeArm") + L("LeftHand")               # upper arm and forearm
    c.floor = float(np.percentile(np.concatenate([c.anL[:, 2], c.anR[:, 2]]), 5))     # where an ankle stands
    # planted feet, by Holden's rule. ASSUMED: the filmed man's thigh and shin together are 0.84 m (the files give no unit)
    metre = c.leg / 0.84
    win = max(int(round(0.1 / dt)) | 1, 3)
    def planted(toe):
        sp = np.linalg.norm(np.gradient(toe, axis=0), axis=1) / dt / metre
        on = (sp < 0.15).astype(float); r = win // 2
        pad = np.concatenate([np.repeat(on[:1], r), on, np.repeat(on[-1:], r)])
        return (np.convolve(pad, np.ones(win) / win, "valid") > 0.5).astype(float)
    c.conR, c.conL = planted(c.toR), planted(c.toL)
    return c


def facing(c, i):
    """which way the hips face in frame i: a unit vector on the floor"""
    left = c.hipL[i] - c.hipR[i]; f = np.array([left[1], -left[0], 0.0])
    return f / max(np.linalg.norm(f), 1e-9)


def table(c, i0, i1, head, root):
    """frames i0..i1 of a clip as table lines, round the root (n x 2, on the floor), facing head (a unit vector)"""
    sl = slice(i0, i1); n = i1 - i0
    fw = np.array([head[0], head[1], 0.0]); lf = np.array([-head[1], head[0], 0.0]); up = np.array([0, 0, 1.0])
    M = np.stack([fw, lf, up])                              # world to root

    def loc(p, rel=None, scale=1.0, floor=0.0):
        q = p[sl].copy()
        if rel is None: q[:, 0] -= root[:, 0]; q[:, 1] -= root[:, 1]; q[:, 2] -= floor
        else: q = q - rel[sl]
        return (q @ M.T) / scale

    out = np.zeros((n, W))
    out[:, 0:3] = loc(c.pel, None, c.leg, c.floor)
    tz = unit(c.neck[sl] - c.pel[sl])
    side = unit(c.shL[sl] - c.shR[sl]) * 0.6 + unit(c.hipL[sl] - c.hipR[sl]) * 0.4
    ty = unit(side - tz * np.sum(side * tz, axis=1, keepdims=True))
    tx = np.cross(ty, tz)
    out[:, 3:6] = tx @ M.T
    out[:, 6:9] = tz @ M.T
    out[:, 9:12] = unit(c.headF[sl]) @ M.T
    for k, (an, to) in enumerate(((c.anR, c.toR), (c.anL, c.toL))):
        b = 12 + k * 5
        out[:, b:b + 3] = loc(an, None, c.leg, c.floor)
        d = unit(to[sl] - an[sl]) @ M.T
        out[:, b + 3] = np.degrees(np.arctan2(d[:, 1], d[:, 0]))
        out[:, b + 4] = np.degrees(-np.arcsin(np.clip(d[:, 2], -1, 1)))
    for k, (sh, el, wr) in enumerate(((c.shR, c.elR, c.wrR), (c.shL, c.elL, c.wrL))):
        b = 22 + k * 6
        out[:, b:b + 3] = loc(wr, sh, c.arm)
        out[:, b + 3:b + 6] = unit(wr[sl] - el[sl]) @ M.T
    step = np.diff(root, axis=0, prepend=root[:1]) @ M[:2, :2].T / c.leg
    out[:, 34:36] = step
    out[:, 36] = c.conR[sl]; out[:, 37] = c.conL[sl]
    return out


def flat_foot(c):
    """how far a foot's toes point down when it is flat on the floor, degrees: taken off every foot pitch"""
    v = []
    for an, to in ((c.anR, c.toR), (c.anL, c.toL)):
        d = unit(to - an); on = an[:, 2] < c.floor + 0.02 * c.leg
        if on.any(): v.append(np.degrees(-np.arcsin(np.clip(d[on, 2], -1, 1))))
    return float(np.median(np.concatenate(v))) if v else 0.0


def resample(a, n):
    x = np.linspace(0, len(a) - 1, n)
    i = np.floor(x).astype(int); j = np.minimum(i + 1, len(a) - 1); f = (x - i)[:, None]
    return a[i] * (1 - f) + a[j] * f


def fix_units(t, bias):
    for b in (3, 6, 9, 25, 31): t[:, b:b + 3] = unit(t[:, b:b + 3])
    for b in (16, 21): t[:, b] = np.clip(t[:, b] - bias, -70, 70)
    for b in (15, 20): t[:, b] = (t[:, b] + 180) % 360 - 180
    for b in (36, 37): t[:, b] = (t[:, b] > 0.5).astype(float)
    return t


def cycle(c, lo, hi):
    """the cleanest whole stride (left heel to left heel) between seconds lo and hi. Returns the table, and how far he went, in leg lengths"""
    i0, i1 = int(lo / c.dt), min(int(hi / c.dt), c.n - 1)
    go = c.pel[i1, :2] - c.pel[i0, :2]; head = go / max(np.linalg.norm(go), 1e-9)
    ahead = smooth(((c.anL[:, :2] - c.pel[:, :2]) @ head)[:, None], 0.03 / c.dt)[:, 0]
    peaks = [i for i in range(max(i0, 2), i1 - 1) if ahead[i] >= ahead[i - 1] and ahead[i] > ahead[i + 1] and ahead[i] > 0.1 * c.leg]
    keep = []
    for p in peaks:                                          # one peak a stride
        if keep and p - keep[-1] < 0.35 / c.dt:
            if ahead[p] > ahead[keep[-1]]: keep[-1] = p
        else: keep.append(p)
    if len(keep) < 2: raise SystemExit("no whole stride found between %.1f and %.1f s" % (lo, hi))
    best = None
    for a, b in zip(keep, keep[1:]):
        if (b - a) * c.dt > 2.0: continue
        v = (c.pel[b, :2] - c.pel[a, :2]) / (b - a)
        root = c.pel[a, :2] + np.outer(np.arange(b - a + 1), v)
        h = v / max(np.linalg.norm(v), 1e-9)
        t = table(c, a, b + 1, h, root)
        miss = float(np.abs(t[-1, POS] - t[0, POS]).mean())
        if best is None or miss < best[0]: best = (miss, t, float(np.linalg.norm(c.pel[b, :2] - c.pel[a, :2]) / c.leg), (b - a) * c.dt, a)
    miss, t, dist, secs, a = best
    n = max(int(round(secs * FPS)), 8)
    t = resample(t, n + 1)
    gap = t[-1] - t[0]
    t = t[:-1] - np.outer(np.arange(n) / n, gap)             # the misfit, spread over the loop
    t[:, 34] = dist / n; t[:, 35] = 0
    return t, dist, secs, a * c.dt, miss


POS = [i for i in range(34) if i not in (15, 16, 20, 21)]       # the columns that are places and unit vectors, not degrees


def mirror(t):
    """the same move the other way round: left and right change places"""
    m = t.copy()
    m[:, 12:17], m[:, 17:22] = t[:, 17:22], t[:, 12:17]
    m[:, 22:28], m[:, 28:34] = t[:, 28:34], t[:, 22:28]
    m[:, 36], m[:, 37] = t[:, 37], t[:, 36]
    for k in (1, 4, 7, 10, 13, 15, 18, 20, 23, 26, 29, 32, 35): m[:, k] = -m[:, k]
    return m


def side_cycle(c, lo, hi):
    """the cleanest whole sideways stride between seconds lo and hi, AS A STEP TO HIS LEFT (one to his right is mirrored).
    He must be going across the way he faces, and facing the same way at both ends. Root: facing as he faces."""
    i0, i1 = int(lo / c.dt), min(int(hi / c.dt), c.n - 1)
    vel = smooth(np.gradient(c.pel[:, :2], axis=0) / c.dt, 0.4 / c.dt)
    sp = np.linalg.norm(vel, axis=1) / c.leg
    u = vel / np.maximum(np.linalg.norm(vel, axis=1, keepdims=True), 1e-9)
    left = unit(np.stack([(c.hipL - c.hipR)[:, 0], (c.hipL - c.hipR)[:, 1]], axis=1))
    face = np.stack([left[:, 1], -left[:, 0]], axis=1)
    across = np.sum(u * left, axis=1)
    best = None
    for sign in (1.0, -1.0):
        lead = c.anL if sign > 0 else c.anR
        sig = smooth((np.sum((lead[:, :2] - c.pel[:, :2]) * left, axis=1) * sign)[:, None], 0.03 / c.dt)[:, 0]
        ok = (sp > 0.3) & (across * sign > 0.8)
        peaks = [i for i in range(max(i0, 2), i1 - 1) if sig[i] >= sig[i - 1] and sig[i] > sig[i + 1] and ok[i]]
        keep = []
        for p in peaks:
            if keep and p - keep[-1] < 0.35 / c.dt:
                if sig[p] > sig[keep[-1]]: keep[-1] = p
            else: keep.append(p)
        for a, b in zip(keep, keep[1:]):
            secs = (b - a) * c.dt
            if secs < 0.5 or secs > 2.2 or not ok[a:b].all() or np.dot(face[a], face[b]) < math.cos(math.radians(12)): continue
            head = face[a:b + 1].mean(axis=0); head /= np.linalg.norm(head)
            v = (c.pel[b, :2] - c.pel[a, :2]) / (b - a)
            t = table(c, a, b + 1, head, c.pel[a, :2] + np.outer(np.arange(b - a + 1), v))
            miss = float(np.abs(t[-1, POS] - t[0, POS]).mean())
            if best is None or miss < best[0]: best = (miss, t, float(np.linalg.norm(c.pel[b, :2] - c.pel[a, :2]) / c.leg), secs, a, sign)
    if best is None: raise SystemExit("no whole sideways stride found between %.1f and %.1f s" % (lo, hi))
    miss, t, dist, secs, a, sign = best
    n = max(int(round(secs * FPS)), 8)
    t = resample(t, n + 1)
    t = t[:-1] - np.outer(np.arange(n) / n, t[-1] - t[0])
    t[:, 34] = 0; t[:, 35] = sign * dist / n
    if sign < 0: t = mirror(t)
    return t, dist, secs, a * c.dt, miss


def still(c, lo, hi, loop, turn=0.0):
    """a move on the spot or a one-off: seconds lo to hi, facing the way he faces at its start; or that many degrees to the
    left of it (turn), so that a kick filmed going out to his side goes straight ahead in the table"""
    i0, i1 = int(lo / c.dt), min(int(hi / c.dt), c.n - 1)
    head = facing(c, i0)[:2]
    if turn: a = math.radians(turn); head = np.array([head[0] * math.cos(a) - head[1] * math.sin(a), head[0] * math.sin(a) + head[1] * math.cos(a)])
    root = smooth(c.pel[:, :2], 0.25 / c.dt)[i0:i1 + 1]
    t = table(c, i0, i1 + 1, head, root)
    n = max(int(round((i1 - i0) * c.dt * FPS)), 2)
    if loop:
        t = resample(t, n + 1); gap = t[-1] - t[0]
        t = t[:-1] - np.outer(np.arange(n) / n, gap)
        t[:, 34:36] = 0
    else:
        t = resample(t, n)
        t[:, 34:36] *= (i1 - i0 + 1) / float(n)
    dist = float(np.linalg.norm(c.pel[i1, :2] - c.pel[i0, :2]) / c.leg)
    return t, dist


# ---------------------------------------------------------------- the jobs
def find(folder, clip):
    for d, _, fs in os.walk(folder):
        if clip + ".bvh" in fs: return os.path.join(d, clip + ".bvh")
    raise SystemExit("clip %s is not in %s" % (clip, folder))


def build(folder, spec, out):
    READY = None
    lines = ["# RSQ Companion: his captured moves. WRITTEN BY tools/mocap/bvh2moves.py from tools/mocap/clips.txt: do not edit by hand.",
             "# Motion: Carnegie Mellon University Graphics Lab Motion Capture Database (mocap.cs.cmu.edu), B. Hahne's BVH conversion.",
             "# clip <name> <tics> <loops> <leg lengths he travels in it> <its source>    then one line a tic, %d numbers (see the tool)" % W]
    for ln in open(spec):
        ln = ln.split("#")[0].split()
        if not ln: continue
        name, kind, clip, lo, hi = ln[0], ln[1], ln[2], float(ln[3]), float(ln[4])
        turn = float(ln[5]) if len(ln) > 5 else 0.0
        c = measure(find(folder, clip)); bias = flat_foot(c)
        if kind == "side":
            t, dist, secs, at, miss = side_cycle(c, lo, hi)
            print("%-10s %s  sideways stride %.2f s from %.2f s, %d tics, %.2f legs, misfit %.3f" % (name, clip, secs, at, len(t), dist, miss))
            for nm, tt in ((name + "l", t), (name + "r", mirror(t))):
                tt = fix_units(tt.copy(), bias)
                lines.append("clip %s %d 1 %.4f %s" % (nm, len(tt), dist, clip))
                for row in tt: lines.append(" ".join(("%.3f" % v).rstrip("0").rstrip(".") if abs(v) >= 0.0005 else "0" for v in row))
            continue
        if kind == "cycle":
            t, dist, secs, at, miss = cycle(c, lo, hi)
            print("%-10s %s  stride %.2f s from %.2f s, %d tics, %.2f legs, misfit %.3f" % (name, clip, secs, at, len(t), dist, miss))
            loop = 1
        else:
            loop = 1 if kind == "loop" else 0
            t, dist = still(c, lo, hi, loop, turn)
            if kind in ("oncem", "oncemu"): t = mirror(t)              # the same one-off the other way round: his left arm does what the filmed man's right did
            if kind == "oncemu":                                       # ...and only from the hips up: filmed walking, played standing. His legs and hips are those of "ready"
                base = np.array(READY); keep = list(range(3)) + list(range(12, 22)) + [34, 35, 36, 37]
                t = fix_units(t, bias); t[:, keep] = base[keep]; bias = 0.0
            print("%-10s %s  %.2f to %.2f s, %d tics, %.2f legs%s" % (name, clip, lo, hi, len(t), dist, " (mirrored)" if kind == "oncem" else ""))
        t = fix_units(t, bias)
        if name == "ready": READY = t[0].copy()
        lines.append("clip %s %d %d %.4f %s" % (name, len(t), loop, dist, clip))
        for row in t: lines.append(" ".join(("%.3f" % v).rstrip("0").rstrip(".") if abs(v) >= 0.0005 else "0" for v in row))
    open(out, "w").write("\n".join(lines) + "\n")
    print("wrote", out, os.path.getsize(out), "bytes")


def stats(folder):
    for d, _, fs in sorted(os.walk(folder)):
        for f in sorted(fs):
            if not f.endswith(".bvh"): continue
            c = measure(os.path.join(d, f))
            h = (c.pel[:, 2] - c.floor) / c.leg
            sp = np.linalg.norm(np.diff(smooth(c.pel[:, :2], 12), axis=0), axis=1) / c.dt / c.leg
            marks = []
            for s in range(0, int(c.n * c.dt) + 1):
                i = min(int(s / c.dt), c.n - 1); marks.append("%.1f/%.1f" % (h[i], sp[min(i, len(sp) - 1)]))
            print("%-8s %5.1f s  hips %.2f..%.2f  went %.1f legs  | each second hips/speed: %s" % (
                f[:-4], c.n * c.dt, h.min(), h.max(), np.linalg.norm(c.pel[-1, :2] - c.pel[0, :2]) / c.leg, " ".join(marks)))


def read_table(path):
    clips, cur = {}, None
    for ln in open(path):
        if ln.startswith("#") or not ln.strip(): continue
        p = ln.split()
        if p[0] == "clip": cur = []; clips[p[1]] = (cur, int(p[3]), float(p[4]))
        else: cur.append([float(v) for v in p])
    return {k: (np.array(v[0]), v[1], v[2]) for k, v in clips.items()}


def sheet(path, out, want):
    """every clip as a strip of stick men seen from his right side and from the front: is the table a man moving?"""
    from PIL import Image, ImageDraw
    clips = read_table(path); names = want or list(clips)
    cell, per = 110, 14
    img = Image.new("RGB", (cell * per + 90, cell * 2 * len(names)), (18, 18, 22)); dr = ImageDraw.Draw(img)
    ARM = 0.72                                               # an arm in leg lengths, for the drawing only
    for r, name in enumerate(names):
        t, loop, dist = clips[name]; y0 = r * cell * 2
        dr.text((4, y0 + 4), "%s\n%d tics\n%s" % (name, len(t), "loop" if loop else "once"), fill=(230, 230, 120))
        for k in range(per):
            f = t[min(int(k * len(t) / per), len(t) - 1)]
            pel = f[0:3]; tx, tz = f[3:6], f[6:9]; ty = np.cross(tz, tx)
            neck = pel + tz * 0.62; head = neck + tz * 0.18 + f[9:12] * 0.10
            hips = [pel - ty * 0.11, pel + ty * 0.11]; sh = [neck - ty * 0.22 - tz * 0.05, neck + ty * 0.22 - tz * 0.05]
            an = [f[12:15], f[17:20]]; wr = [sh[0] + f[22:25] * ARM, sh[1] + f[28:31] * ARM]
            for view in range(2):
                ox = 90 + k * cell + cell // 2; oy = y0 + view * cell + cell - 12; s = 62
                P = (lambda p: (ox + p[0] * s, oy - p[2] * s)) if view == 0 else (lambda p: (ox - p[1] * s, oy - p[2] * s))
                dr.line([ox - 40, oy + 5, ox + 40, oy + 5], fill=(60, 60, 70))
                for side, col in ((0, (255, 110, 90)), (1, (110, 170, 255))):       # right red, left blue
                    hip, ank = hips[side], an[side] + np.array([0, 0, 0.06])
                    d = ank - hip; L = np.linalg.norm(d); a = min(L, 0.999) / 2
                    kn = hip + d / max(L, 1e-6) * a + (tx if view == 0 else tx) * math.sqrt(max(0.25 - a * a, 0))
                    dr.line([P(hip), P(kn), P(ank)], fill=col, width=3)
                    yaw = math.radians(f[15 + side * 5]); toe = ank + np.array([math.cos(yaw), math.sin(yaw), -math.sin(math.radians(f[16 + side * 5]))]) * 0.14
                    dr.line([P(ank), P(toe)], fill=col, width=3)
                    if f[36 + side] > 0.5: ax, ay = P(ank); dr.ellipse([ax - 4, ay + 6, ax + 4, ay + 14], fill=col)      # planted
                    el = wr[side] - f[25 + side * 6:28 + side * 6] * ARM * 0.48
                    dr.line([P(sh[side]), P(el), P(wr[side])], fill=col, width=2)
                dr.line([P(pel), P(neck)], fill=(235, 235, 235), width=4)
                dr.line([P(hips[0]), P(hips[1])], fill=(235, 235, 235), width=3)
                dr.line([P(sh[0]), P(sh[1])], fill=(235, 235, 235), width=3)
                hx, hy = P(head); dr.ellipse([hx - 6, hy - 6, hx + 6, hy + 6], outline=(235, 235, 235), width=2)
                nx = P(head + f[9:12] * 0.16); dr.line([hx, hy, nx[0], nx[1]], fill=(255, 220, 60), width=2)
    img.save(out); print("wrote", out)


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) >= 3 and a[0] == "--sheet": sheet(a[1], a[2], a[3:])
    elif len(a) == 2 and a[1] == "--stats": stats(a[0])
    elif len(a) == 3: build(a[0], a[1], a[2])
    else: print(__doc__)

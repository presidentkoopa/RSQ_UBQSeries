#!/usr/bin/env python3
"""ballsim.py -- TEST ONLY (never ships): an offline replay of ONE STANDARD THROW against baseball-style hand paths.

Feeds hand paths at 35 Hz tics (each tic's pose drawn by the newest 72 Hz frame before it, 3 mm pose jitter, the
HandSync offsets' quarter-unit packing, now and then a late pose: no new sample that tic) through a Python port of the
throw reader and the grenade's launch, and compares where the grenade lands with where a real ball would land from the
same release (real gravity 9.81 m/s^2; the game's falling things fall at FALL_GRAVITY x Doom's 1 unit a tic a tic, a
vertical map unit being pixelstretch / vr_vunits_per_meter metres).

    python3 tools/throwrig/ballsim.py            both readers, every throw, 200 seeds each
    python3 tools/throwrig/ballsim.py --old      the reader before 2026-12-14 evening only
    python3 tools/throwrig/ballsim.py --new      the baseball reader only
"""
import math, random, sys

TIC = 35.0
VU = 34.0
PS = 1.2
G_REAL = 9.81
FALL_GRAVITY = 0.35
G_GAME = FALL_GRAVITY * 1.0 * PS / VU * TIC * TIC      # 15.13 m/s^2 with the defaults
NADE_KG = 0.4
KG_ARM = 30.0


def v3add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def v3sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def v3mul(a, k): return (a[0] * k, a[1] * k, a[2] * k)
def v3len(a): return math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])
def v3unit(a):
    l = v3len(a)
    return v3mul(a, 1.0 / l) if l > 1e-9 else (0.0, 0.0, 0.0)
def v3dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def ang(a, b):
    la, lb = v3len(a), v3len(b)
    if la < 1e-9 or lb < 1e-9: return 180.0
    return math.degrees(math.acos(max(-1.0, min(1.0, v3dot(a, b) / la / lb))))
def dirv(pitch, head=0.0):
    p, h = math.radians(pitch), math.radians(head)
    return (math.cos(p) * math.cos(h), math.cos(p) * math.sin(h), math.sin(p))


# ---------------------------------------------------------------------------------------------------------------------
# THE HAND PATHS (body frame: x ahead, y left, z up; metres; t = 0 is the release the player meant). A path is an arc:
# the velocity's direction turns in a plane (basis e1 = the release direction, e2 = the way it turns) at curvature kappa
# per metre travelled; the speed along it is a wind-up (backwards) bell then the throw's bell (peak vpk at tpk, width sig).
class Throw:
    def __init__(self, name, vpk, pitch, head, h, kappa, e2, sig, tpk=0.010, wind=1.2, aimRot=45.0, rel=0):
        self.name, self.vpk, self.pitch, self.head, self.h = name, vpk, pitch, head, h
        self.kappa, self.sig, self.tpk, self.wind = kappa, sig, tpk, wind
        self.e1 = dirv(pitch, head)
        e2 = v3sub(e2, v3mul(self.e1, v3dot(e2, self.e1)))
        self.e2 = v3unit(e2)
        self.aimRot = aimRot    # where the controller points at the release: the motion turned this far toward e2's opposite
        self.rel = rel          # the button let go this many tics after the release meant (late +, early -)
        self.p0 = (0.30, -0.20, h)

    def speed(self, t):
        s = self.vpk * math.exp(-((t - self.tpk) / self.sig) ** 2)
        s -= self.wind * math.exp(-((t - self.tpk + 4.5 * self.sig + 0.12) / 0.09) ** 2)
        return s

    def build(self, t0=-0.9, t1=0.4, dt=0.0005):
        # integrate the path from the release meant (t = 0, at p0) both ways
        self.dt, self.t0 = dt, t0
        n0 = int(round(-t0 / dt)); n1 = int(round(t1 / dt))
        pos = {0: self.p0}
        # arc length from the release meant
        def vel_at(t, s):
            a = -self.kappa * s     # the direction's turn (radians) at arc length s
            d = v3add(v3mul(self.e1, math.cos(a)), v3mul(self.e2, -math.sin(a)))
            return v3mul(d, self.speed(t))
        s, p = 0.0, self.p0
        for i in range(1, n1 + 1):
            t = i * dt
            v = vel_at(t - dt / 2, s)
            p = v3add(p, v3mul(v, dt)); s += self.speed(t - dt / 2) * dt
            pos[i] = p
        s, p = 0.0, self.p0
        for i in range(1, n0 + 1):
            t = -i * dt
            v = vel_at(t + dt / 2, s)
            p = v3sub(p, v3mul(v, dt)); s -= self.speed(t + dt / 2) * dt
            pos[-i] = p
        self.pos = pos
        self.vel_at = vel_at
        self.arc_at = {}

    def at(self, t):
        i = t / self.dt
        a = int(math.floor(i)); f = i - a
        pa, pb = self.pos[a], self.pos[a + 1]
        return v3add(pa, v3mul(v3sub(pb, pa), f))

    def true_vel(self, t):
        e = 0.0005
        return v3mul(v3sub(self.at(t + e), self.at(t - e)), 1.0 / (2 * e))

    def aim(self, t):
        # where the controller points: the motion's direction turned aimRot degrees away from the way the path turns
        # (overhand: the forearm stands up while the hand drives forward, so the controller points up of the motion)
        v = v3unit(self.true_vel(t))
        r = math.radians(self.aimRot)
        return v3unit(v3add(v3mul(v, math.cos(r)), v3mul(self.e2, -math.sin(r))))


UP, DOWN, LEFT, RIGHT = (0, 0, 1), (0, 0, -1), (0, 1, 0), (0, -1, 0)
# e2 is the way the velocity TURNS as the hand moves on: overhand turns down (over the top), underhand turns up (the
# pendulum's bottom), sidearm turns left (round the body)
THROWS = [
    Throw('fastball 10 m/s, -8 deg', 10.0, -8, 0, 1.80, 1 / 0.80, DOWN, 0.075),
    Throw('fastball 12 m/s, -4 deg', 12.0, -4, 0, 1.75, 1 / 0.80, DOWN, 0.070),
    Throw('fastball 8 m/s, -12 deg', 8.0, -12, 0, 1.85, 1 / 0.80, DOWN, 0.080),
    Throw('overhand lob 4 m/s, +30', 4.0, 30, 0, 1.85, 1 / 0.80, DOWN, 0.120, aimRot=40),
    Throw('overhand lob 3 m/s, +40', 3.0, 40, 0, 1.80, 1 / 0.80, DOWN, 0.130, aimRot=40),
    Throw('long toss 9 m/s, +25', 9.0, 25, 0, 1.85, 1 / 0.80, DOWN, 0.080),
    Throw('sidearm 7 m/s, +3', 7.0, 3, 0, 1.20, 1 / 0.70, LEFT, 0.090, aimRot=50),
    Throw('sidearm 5 m/s, +10 hd+10', 5.0, 10, 10, 1.25, 1 / 0.70, LEFT, 0.100, aimRot=50),
    Throw('underhand 4 m/s, +35', 4.0, 35, 0, 1.00, 1 / 0.65, UP, 0.130, aimRot=-55),
    Throw('underhand 3 m/s, +55', 3.0, 55, 0, 1.05, 1 / 0.65, UP, 0.140, aimRot=-55),
    Throw('underhand 6 m/s, +25', 6.0, 25, 0, 1.00, 1 / 0.65, UP, 0.110, aimRot=-55),
    Throw('flick 2.5 m/s, +10', 2.5, 10, 0, 1.45, 1 / 0.25, DOWN, 0.055, wind=0.6, aimRot=30),
    Throw('flick 2.0 m/s, +5', 2.0, 5, 0, 1.45, 1 / 0.25, DOWN, 0.055, wind=0.5, aimRot=30),
    Throw('gentle lob 1.6 m/s, +35', 1.6, 35, 0, 1.30, 1 / 0.40, DOWN, 0.120, wind=0.4, aimRot=30),
    Throw('fastball 10, let go 1 late', 10.0, -8, 0, 1.80, 1 / 0.80, DOWN, 0.075, rel=1),
    Throw('fastball 10, let go 2 late', 10.0, -8, 0, 1.80, 1 / 0.80, DOWN, 0.075, rel=2),
    Throw('fastball 10, let go 1 early', 10.0, -8, 0, 1.80, 1 / 0.80, DOWN, 0.075, rel=-1),
    Throw('fastball 10, let go 2 early', 10.0, -8, 0, 1.80, 1 / 0.80, DOWN, 0.075, rel=-2),
    Throw('lob 4 m/s, let go 1 late', 4.0, 30, 0, 1.85, 1 / 0.80, DOWN, 0.120, aimRot=40, rel=1),
    Throw('lob 4 m/s, let go 2 late', 4.0, 30, 0, 1.85, 1 / 0.80, DOWN, 0.120, aimRot=40, rel=2),
]


# ---------------------------------------------------------------------------------------------------------------------
# THE SAMPLES the sampler keeps: (tic, body-frame position in map units with the vertical at real scale), as Look stores
# them (b = ahead, left, up x ps; everything here is real metres x VU)
def samples(th, rnd, relTic, frameHz=72.0, jitter=0.003, lateP=0.10, first=-30):
    out = []
    fr = 1.0 / frameHz
    phase = rnd.random() * fr
    for n in range(first, relTic + 1):
        t = n / TIC
        if n > first and rnd.random() < lateP:
            continue        # a late pose: no new sample this tic
        # the newest frame drawn before this tic
        k = math.floor((t - phase) / fr)
        tf = phase + k * fr
        p = th.at(tf)
        p = tuple(c + rnd.gauss(0, jitter) for c in p)
        b = tuple(round(c * VU * 4) / 4.0 for c in p)      # PackOff: quarter map units
        out.append((n, b))
    return out


def throwing_old(b):
    fl = math.hypot(b[0], b[1]); l = v3len(b)
    return fl > 1e-6 and b[0] >= 0.5 * fl and b[0] >= 0.5 * l


# ---- the reader as it stood (RELEASE_TICS 4 averages, PEAK_LAG 2, held to the fastest 2-tic burst of the last 8 tics)
def scan_any(S, now, window=8, burst=2, burst_max=4):
    # S: newest last. bursts newest first: each b against the newest older sample >= BURST tics before it
    bm, bv, bg = [], [], []
    n = len(S)
    for ib in range(n - 1, -1, -1):
        tb, pb = S[ib]
        if now - tb > window: break
        for ia in range(ib - 1, -1, -1):
            ta, pa = S[ia]
            if now - ta > window: break
            dt = tb - ta
            if dt < burst: continue
            if dt > burst_max: break
            tp = S[ia - 1][0] if ia - 1 >= 0 else 0
            gap = tp > 0 and tp < ta and ta - tp > 1
            v = v3mul(v3sub(pb, pa), 1.0 / dt)
            bm.append(v3len(v) / VU * TIC); bv.append(v); bg.append(gap)
            break
    anyM, anyV = 0.0, (0, 0, 0)
    for k in range(len(bm)):
        m = bm[k]
        if bg[k] and len(bm) > 1:
            nb = 0.0
            if k > 0: nb = bm[k - 1]
            if k + 1 < len(bm): nb = max(nb, bm[k + 1])
            m = min(m, nb * 1.05)
        if m > anyM: anyM, anyV = m, bv[k]
    return anyM, anyV


def avg(S, now, j, tics):
    n = len(S)
    if j >= n: return None
    tb, pb = S[n - 1 - j]
    if now - tb > tics: return None
    ka = None; prev = tb
    for na in range(j + 1, n):
        t, p = S[n - 1 - na]
        if t >= prev or tb - t > tics: break
        ka = (t, p); prev = t
    if not ka or tb - ka[0] < 2: return None
    v = v3mul(v3sub(pb, ka[1]), 1.0 / (tb - ka[0]))
    return v3len(v) / VU * TIC, v


def read_old(S, now):
    pk, _ = scan_any(S, now)
    best, bv = 0.0, (0, 0, 0)
    for j in range(0, 3):
        r = avg(S, now, j, 4)
        if not r: break
        m, v = r
        if m > pk:
            if m > 0: v = v3mul(v, pk / m)
            m = pk
        if m > best and throwing_old(v): best, bv = m, v
    return best, bv


def launch_old(th, m, v, aim):
    """the grenade's launch before: line 70% arm + 30% aim, x GAIN 3 x weight, cap 30, laid down to 40 deg"""
    if m <= 0: return None
    arm = v3unit(v)
    line = arm if v3len(arm) < 0.5 else v3unit(v3add(v3mul(arm, 0.7), v3mul(aim, 0.3)))
    lm = min(m * 3.0 * (KG_ARM + 1) / (KG_ARM + NADE_KG), 30.0)
    fl = math.hypot(line[0], line[1])
    if line[2] > fl * math.tan(math.radians(40)):
        h = (line[0] / fl, line[1] / fl) if fl > 1e-6 else (1, 0)
        c, s = math.cos(math.radians(40)), math.sin(math.radians(40))
        line = (h[0] * c, h[1] * c, s)
    return v3mul(line, lm), G_GAME


# ---- THE BASEBALL READER (the template since 2026-12-14 evening), ported exactly: read FOLLOW (1) tic after the let-go
# (one more when that pose came late), the fastest throwing burst (each sample against the newest older one at least
# BURST (2) tics before it, at most BURST_MAX (4)) whose newer sample is within LOOK_TICS (4) tics, a burst starting on a
# pose after a gap held to its neighbours x 1.05; a throw when ahead is at least FWD_MIN (0.26) of the whole, in 3D
FWD_MIN = 0.26
BALL_BOOST = 1.05
BALL_CAP = 40.0
BALL_MAX_UP = 75.0
LOB_MPS = 1.2


def throwing_new(b):
    l = v3len(b)
    return l > 1e-6 and b[0] >= FWD_MIN * l


def scan(S, now, look, prefer_ahead=True, window=8, burst=2, burst_max=4):
    bm, bv, ba, bg = [], [], [], []
    for ib in range(len(S) - 1, -1, -1):
        tb, pb = S[ib]
        if now - tb > look: break
        for ia in range(ib - 1, -1, -1):
            ta, pa = S[ia]
            if now - ta > window: break
            dt = tb - ta
            if dt < burst: continue
            if dt > burst_max: break
            tp = S[ia - 1][0] if ia - 1 >= 0 else 0
            gap = tp > 0 and tp < ta and ta - tp > 1
            v = v3mul(v3sub(pb, pa), 1.0 / dt)
            bm.append(v3len(v) / VU * TIC); bv.append(v); ba.append(throwing_new(v)); bg.append(gap)
            break
    best, bestV, anyM, anyV = 0.0, (0, 0, 0), 0.0, (0, 0, 0)
    n = len(bm)
    for k in range(n):
        m = bm[k]
        if bg[k] and n > 1:
            nb = 0.0
            if k > 0: nb = bm[k - 1]
            if k + 1 < n: nb = max(nb, bm[k + 1])
            m = min(m, nb * 1.05)
        v = bv[k]
        l = v3len(v)
        if l > 1e-9: v = v3mul(v, m * VU / TIC / l)
        if m > anyM: anyM, anyV = m, v
        if m > best and ba[k]: best, bestV = m, v
    return (best, bestV) if prefer_ahead else (anyM, anyV)


def read_new(S, now):
    return scan(S, now, 4)


def ballistic():
    return math.sqrt(G_GAME / G_REAL) * BALL_BOOST


def launch_new(th, m, v, aim):
    """the grenade's launch now: the arm's own line (ARM_SHARE 1), the ball rule, up to BALL_MAX_UP"""
    if m <= 0: return None
    line = v3unit(v)
    lm = min(m * ballistic() * (KG_ARM + 1) / (KG_ARM + NADE_KG), BALL_CAP)
    fl = math.hypot(line[0], line[1])
    if line[2] > fl * math.tan(math.radians(BALL_MAX_UP)):
        h = (line[0] / fl, line[1] / fl)
        c, s_ = math.cos(math.radians(BALL_MAX_UP)), math.sin(math.radians(BALL_MAX_UP))
        line = (h[0] * c, h[1] * c, s_)
    return v3mul(line, lm), G_GAME


def land(p, v, g):
    # ground distance from the release spot where it reaches the floor (z = 0); p metres, v m/s
    a, b, c = 0.5 * g, v[2], p[2]
    t = (b + math.sqrt(b * b + 4 * a * c)) / (2 * a)
    return math.hypot(p[0] + v[0] * t, p[1] + v[1] * t), (p[0] + v[0] * t, p[1] + v[1] * t), t


def run(reader, launcher, seeds=200, show=True, label=''):
    rows = []
    for th in THROWS:
        th.build()
        # the release meant is t = 0; the button comes up th.rel tics later (or earlier); the reader reads on that tic
        relTic = th.rel
        tgtT = 0.0 if th.rel >= 0 else th.rel / TIC     # late: the swing meant; early: what the hand really did then
        tv = th.true_vel(tgtT - 0.5 / 72)
        tp = th.at(tgtT)
        rd, rland = land(tp, tv, G_REAL)[0], land(tp, tv, G_REAL)[1]
        acc = dict(read=[], derr=[], lerr=[], leave=[], dist=[], none=0, cook=0)
        for sd in range(seeds):
            rnd = random.Random(sd * 7919 + sum(map(ord, th.name)) % 1000)
            S = samples(th, rnd, relTic + 3)
            now = relTic + FOLLOW[label]
            Sn = [x for x in S if x[0] <= now]
            if not Sn or Sn[-1][0] != now:      # this tic's pose came late: wait a tic for it (LATE_WAIT)
                now += 1
                Sn = [x for x in S if x[0] <= now]
            m, v = reader(Sn, now)
            aim = th.aim(now / TIC)
            if m < MIN_FOR[label]:
                acc['cook'] += 1
                continue
            r = launcher(th, m, v, aim)
            gv, g = r
            acc['read'].append(m)
            acc['derr'].append(ang(gv, tv))
            acc['leave'].append(v3len(gv))
            d, lp, _ = land(th.at(now / TIC), gv, g)
            acc['dist'].append(d)
            acc['lerr'].append(math.hypot(lp[0] - rland[0], lp[1] - rland[1]))
        k = len(acc['read'])
        mean = lambda a: sum(a) / len(a) if a else float('nan')
        rows.append((th.name, v3len(tv), mean(acc['read']), mean(acc['leave']), mean(acc['derr']), rd, mean(acc['dist']), mean(acc['lerr']), acc['cook'] / seeds))
    if show:
        print('== %s' % label)
        print('%-28s %6s %6s %6s %6s | %6s %6s %6s | %5s' % ('throw', 'true', 'read', 'leave', 'dirErr', 'ball', 'nade', 'miss', 'kept'))
        for r in rows:
            print('%-28s %6.2f %6.2f %6.2f %6.1f | %6.2f %6.2f %6.2f | %4.0f%%' % (r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8] * 100))
    return rows


MIN_FOR = {}
FOLLOW = {}


def main():
    a = sys.argv[1:]
    print('falling things fall at %.2f m/s^2 (%.2fx real): a real ball path at %.3fx its speed; x BALL_BOOST %.2f = %.3f'
          % (G_GAME, G_GAME / G_REAL, math.sqrt(G_GAME / G_REAL), BALL_BOOST, ballistic()))
    print('true: the hand speed at the release; read: the reader; leave: what the grenade leaves at (m/s); dirErr: degrees')
    print('between the leave and the true release; ball / nade: metres across the ground to where a real ball / the grenade')
    print('lands (from the hand height to the floor); miss: metres between the two spots; kept: share of seeds not thrown')
    if '--new' not in a:
        MIN_FOR['old'] = 2.2; FOLLOW['old'] = 0
        run(read_old, launch_old, label='old')
    if '--old' not in a:
        MIN_FOR['new'] = LOB_MPS; FOLLOW['new'] = 1
        run(read_new, launch_new, label='new')


if __name__ == '__main__':
    main()

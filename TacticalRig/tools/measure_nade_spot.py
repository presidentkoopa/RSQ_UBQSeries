#!/usr/bin/env python3
"""THE GRENADE SPOT, MOVED OFF THE BUCKLE (2026-12-14, owner's note 32: "the grenade's place on the rig makes it look like a
penis (belt/groin area, pointing out) ... e.g. to a side pouch on the hip ... not at the groin, not pointing forward").

    python3 tools/measure_nade_spot.py            the old and the new spot, every clearance
    python3 tools/measure_nade_spot.py --search   also the 1 cm grid search the 07:12 hip spot came from
    python3 tools/measure_nade_spot.py --beside   also the 1 cm grid around the ammo pouch the 17:22 spot came from, with
                                                  the volume of its sphere the main hand owns (numpy)

BESIDE THE AMMO POUCH (2026-12-14 17:22, owner: "lets move the grenade next to the ammopouch, vertical, very close to it,
and prevnt it from being grabbed by offhand"): the grenade's "left" is toward the OFF hand again (as the pouch's).

PARSED, NOT COPIED: every place (RSQTR_Region DF / DL / DU / DR, the seated SDF / SDL / SDU, NADE_OLD_*) and the flashlight
clip's offset from the flare place (TORCH_* / STORCH_*) from zscript/rsqtr/rig.zs; Rig Length's line (STRETCH_FROM) too; the
cigarette pocket (POCKET_F / L / U / R) from zscript/rsqtr/cig.zs. Right-handed layout (RSQTR_Rig.Settings' "toward a
hand" flips: the whip's left toward the main hand, the body's right; keyring, flare, pouch and, since 12-14 17:22, the
grenade spot toward the off hand, the body's left. From 07:12 to 15:13 that day the grenade spot was behind the off hip,
from 15:13 to 17:22 the same numbers toward the main hand, behind the main hip: HIP below). The rig's own placement math (RSQTR_Rig.BodyPoint): an offset under
STRETCH_FROM is moved away from that line by Rig Length (rsqtr_rig_stretch, 0.8 / 1.0 / 1.2: "heights"), then everything,
radii too, by Body Scale (Measure Height: eye / 1.62, 0.7 .. 1.3), so a clearance at Body Scale k is k times the one at 1.

Arithmetic on the code's own numbers only: it says whether the grab spheres overlap, not how a hand finds them. Code only,
not shown.
"""
import os, re, math, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..'))
RIG = os.path.join(ROOT, 'zscript', 'rsqtr', 'rig.zs')
CIG = os.path.join(ROOT, 'zscript', 'rsqtr', 'cig.zs')
NAMES = ["Left hip", "Right hip", "", "Grenades", "Left shoulder", "Right shoulder", "Left chest", "Right chest",
         "Keyring", "Left saber", "Right saber", "Whip", "Flare", "Ammo pouch"]
GRENADES, WHIP, FLARE = 3, 11, 12
STRETCHES = (0.8, 1.0, 1.2)
SCALES = (0.7, 1.0, 1.3)


def table(src, name):
    m = re.search(r'static const double %s\[\]\s*=\s*\{([^}]*)\}' % name, src)
    return [float(x) for x in m.group(1).split(',')]


def const(src, name):
    m = re.search(r'const\s+%s\s*=\s*([-0-9.]+)' % name, src)
    return float(m.group(1))


def places(rig, cig, seated):
    df, dl, du, dr = table(rig, 'DF'), table(rig, 'DL'), table(rig, 'DU'), table(rig, 'DR')
    if seated:
        sf, sl, su = table(rig, 'SDF'), table(rig, 'SDL'), table(rig, 'SDU')
        for r in range(len(df)):
            if r in (0, 1, 3) or r >= 8:
                df[r], dl[r], du[r] = sf[r], sl[r], su[r]
    out = {}
    for r in range(len(df)):
        if r == 2:
            continue
        l = -dl[r] if r == WHIP else dl[r]     # right-handed: the whip toward the main hand (the body's right); the grenade spot toward the off hand since 12-14 17:22
        out[NAMES[r]] = ((df[r], l, du[r]), dr[r])
    t = tuple(const(rig, ('STORCH_' if seated else 'TORCH_') + a) for a in 'FLU')
    fl = out['Flare'][0]
    out['Flashlight clip (FnF)'] = ((fl[0] + t[0], fl[1] + t[1], fl[2] + t[2]), 0.08)
    out['Cigarette pocket'] = ((const(cig, 'POCKET_F'), const(cig, 'POCKET_L'), const(cig, 'POCKET_U')), const(cig, 'POCKET_R'))
    return out


def stretch(p, s, line):
    f, l, u = p
    if u < line:
        u = line + (u - line) * s
    return (f, l, u)


def clear(a, ra, b, rb, s, line):
    return math.dist(stretch(a, s, line), stretch(b, s, line)) - ra - rb


def report(title, spot, rad, pl, line):
    print('%s: (%.2f, %.2f, %.2f) radius %.2f' % (title, spot[0], spot[1], spot[2], rad))
    print('  clearance in metres at Body Scale 1 (x0.7 / x1.3 at the other ends), Rig Length %s:' % ' / '.join('%.1f' % s for s in STRETCHES))
    rows = []
    for n, (q, r) in pl.items():
        if n == 'Grenades':
            continue
        c = [clear(spot, rad, q, r, s, line) for s in STRETCHES]
        rows.append((min(c), n, c))
    rows.sort()
    for w, n, c in rows[:8]:
        print('    %-22s %s%s' % (n, '  '.join('%+.3f' % x for x in c), '   OVERLAP' if w < 0 else ''))
    w = rows[0]
    print('  worst: %s %+.3f (x0.7 %+.3f, x1.3 %+.3f)' % (w[1], w[0], w[0] * 0.7, w[0] * 1.3))


def search(pl, rad, line, frange, lrange, urange):
    best = None
    for f in frange:
        for l in lrange:
            for u in urange:
                c = min(clear((f, l, u), rad, q, r, s, line) for n, (q, r) in pl.items() if n != 'Grenades' for s in STRETCHES)
                if best is None or c > best[0]:
                    best = (c, (f, l, u))
    return best


GUN = ('Left hip', 'Right hip', 'Left shoulder', 'Right shoulder', 'Left chest', 'Right chest')


def owned(q, rad, pl, line, s, gun_hand):
    """litres of the grenade sphere the MAIN hand owns at Rig Length s (Body Scale 1): the hover loop's rule (rig.zs
    WorldTick): nearest centre among the places the hand is in, and for a hand holding a gun every gun holster first
    (OVERLAP PRIORITY). The keyring is no place outside edit mode; the cigarette pocket and FnF's clip are other mods'."""
    import numpy as np
    rng = np.random.default_rng(1)
    v = rng.uniform(-1, 1, (60000, 3))
    v = v[(v ** 2).sum(1) <= 1][:20000]
    c0 = np.array(stretch(q, s, line))
    P = c0 + rad * v
    dg = np.linalg.norm(P - c0, axis=1)
    ok = np.ones(len(P), bool)
    for n, (c, r) in pl.items():
        if n in ('Grenades', 'Keyring', 'Cigarette pocket', 'Flashlight clip (FnF)'):
            continue
        d = np.linalg.norm(P - np.array(stretch(c, s, line)), axis=1)
        inside = d <= r
        ok &= ~(inside & ((d < dg) | (gun_hand and n in GUN)))
    return ok.mean() * 4 / 3 * math.pi * rad ** 3 * 1000


def beside(pl, rad, line):
    """the 1 cm grid around the ammo pouch: no more than 0.095 m from its centre and 0.06 to 0.09 to one side; best by
    the room left to every place but the pouch (the pouch overlaps on purpose: the off hand never takes the grenade)"""
    p = pl['Ammo pouch'][0]
    res = []
    for df in range(-3, 5):
        for dl in list(range(-9, -5)) + list(range(6, 10)):
            for du in range(-3, 7):
                q = (round(p[0] + df / 100, 2), round(p[1] + dl / 100, 2), round(p[2] + du / 100, 2))
                if math.dist(q, p) > 0.095:
                    continue
                c = min(clear(q, rad, c2, r, s, line) for n, (c2, r) in pl.items() if n not in ('Grenades', 'Ammo pouch', 'Keyring') for s in STRETCHES)
                res.append((c, q))
    res.sort(reverse=True)
    for side, name in ((-1, "the pouch's main hand side (toward the buckle)"), (1, "the pouch's off hand side (away from the buckle)")):
        best = [x for x in res if (x[1][1] - p[1]) * side > 0][:3]
        print('  beside the pouch, %s: best %s' % (name, ', '.join('%+.3f at (%.2f, %.2f, %.2f)' % (c, *q) for c, q in best)))


def main():
    rig, cig = open(RIG).read(), open(CIG).read()
    line = const(rig, 'STRETCH_FROM')
    old = (const(rig, 'NADE_OLD_F'), const(rig, 'NADE_OLD_L'), const(rig, 'NADE_OLD_U'))
    rad = table(rig, 'DR')[GRENADES]
    for seated in (False, True):
        pl = places(rig, cig, seated)
        print('\n==== %s ====' % ('SEATED (profiles 3 / 4)' if seated else 'STANDING'))
        report('OLD (the buckle)', (0.13, 0.0, -0.59) if seated else old, rad, pl, line)
        hip = (const(rig, 'NADE_HIP_F'), -const(rig, 'NADE_HIP_L'), const(rig, 'NADE_HIP_U'))
        report('HIP (12-14 15:13 to 17:22, behind the main hip)', (-0.05, -0.28, -0.56) if seated else hip, rad, pl, line)
        report('NEW (beside the ammo pouch)', pl['Grenades'][0], rad, pl, line)
        if '--beside' in sys.argv:
            q = pl['Grenades'][0]
            print('  the main hand owns of its %.2f L, Rig Length %s: empty %s; holding a gun %s' % (4 / 3 * math.pi * rad ** 3 * 1000,
                ' / '.join('%.1f' % s for s in STRETCHES), ' / '.join('%.2f' % owned(q, rad, pl, line, s, False) for s in STRETCHES),
                ' / '.join('%.2f' % owned(q, rad, pl, line, s, True) for s in STRETCHES)))
            beside(pl, rad, line)
        if '--search' in sys.argv:
            cm = lambda a, b: [x / 100 for x in range(a, b + 1)]
            if seated:
                b = search(pl, rad, line, cm(-10, 5), [-x for x in cm(20, 32)], [-x for x in cm(50, 62)])
                print('  search (main hand side, beside the waist: f -0.10..0.05, 0.20..0.32 out, 0.50..0.62 down): best %+.3f at (%.2f, %.2f, %.2f)' % (b[0], *b[1]))
            else:
                b = search(pl, rad, line, [-x for x in cm(16, 24)], [-x for x in cm(18, 28)], [-x for x in cm(56, 66)])
                print('  search (main hand side, behind the hip at belt height: f -0.24..-0.16, 0.18..0.28 out, 0.56..0.66 down): best %+.3f at (%.2f, %.2f, %.2f)' % (b[0], *b[1]))


if __name__ == '__main__':
    main()

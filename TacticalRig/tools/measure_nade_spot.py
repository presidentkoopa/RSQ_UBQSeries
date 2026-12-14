#!/usr/bin/env python3
"""THE GRENADE SPOT, MOVED OFF THE BUCKLE (2026-12-14, owner's note 32: "the grenade's place on the rig makes it look like a
penis (belt/groin area, pointing out) ... e.g. to a side pouch on the hip ... not at the groin, not pointing forward").

    python3 tools/measure_nade_spot.py            the old and the new spot, every clearance
    python3 tools/measure_nade_spot.py --search   also the 1 cm grid search the new spot came from

PARSED, NOT COPIED: every place (RSQTR_Region DF / DL / DU / DR, the seated SDF / SDL / SDU, NADE_OLD_*) and the flashlight
clip's offset from the flare place (TORCH_* / STORCH_*) from zscript/rsqtr/rig.zs; Rig Length's line (STRETCH_FROM) too; the
cigarette pocket (POCKET_F / L / U / R) from zscript/rsqtr/cig.zs. Right-handed layout (RSQTR_Rig.Settings' "toward a
hand" flips: the whip's and, since 12-14 15:13, the grenade spot's left toward the main hand, the body's right; keyring,
flare and pouch toward the off hand, the body's left. From 07:12 to 15:13 that day the grenade spot was behind the off hip:
the same numbers, toward the off hand). The rig's own placement math (RSQTR_Rig.BodyPoint): an offset under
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
        l = -dl[r] if r in (WHIP, GRENADES) else dl[r]     # right-handed: the whip and (since 12-14 15:13) the grenade spot toward the main hand (the body's right)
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


def main():
    rig, cig = open(RIG).read(), open(CIG).read()
    line = const(rig, 'STRETCH_FROM')
    old = (const(rig, 'NADE_OLD_F'), const(rig, 'NADE_OLD_L'), const(rig, 'NADE_OLD_U'))
    rad = table(rig, 'DR')[GRENADES]
    for seated in (False, True):
        pl = places(rig, cig, seated)
        print('\n==== %s ====' % ('SEATED (profiles 3 / 4)' if seated else 'STANDING'))
        report('OLD (the buckle)', (0.13, 0.0, -0.59) if seated else old, rad, pl, line)
        report('NEW', pl['Grenades'][0], rad, pl, line)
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

#!/usr/bin/env python3
"""add_offcopies.py -- RSQ LaserSight: beam rows for BD22 VR Reloaded's off-hand copies (RSQ_Off_<Gun>) that gen_beams.py
has not measured yet (owner 2026-12-19: "generate the fuckin beams"). A copy is its gun renamed with its gun's own model
blocks (BD22 VR's DECORATE.rsqdual / rsqxdual, MODELDEF.rsqoff / rsqxdual), so gen_beams.py measures it exactly as its
gun: the same placements and ready frames. This adds each listed copy's rows as its gun's rows, in muzzles.zs CLASSES,
once. Then: python3 -I LaserSight/tools/gen_offrods.py --bd22vr <BD22 VR repo>, and rebuild both packs.

    python3 -I LaserSight/tools/add_offcopies.py MG42 Machinegun Sniper Rocket_Launcher GrenadeLauncher"""
import os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
p = os.path.join(ROOT, 'zscript', 'rsqls', 'muzzles.zs')
t = open(p).read()
a = t.index('static const String CLASSES[] = {'); b = t.index('};', a)
body = t[a:b]
rows = re.findall(r'\t\t"[^"]*", "\d+", "\d+", "[^"]*"', body)
add = []
for g in sys.argv[1:]:
    if any(r.startswith('\t\t"RSQ_Off_%s",' % g) for r in rows):
        print('%s: already there' % g); continue
    mine = [r for r in rows if r.startswith('\t\t"%s",' % g)]
    if not mine: raise SystemExit('%s: no rows in the beam table' % g)
    add += [r.replace('\t\t"%s",' % g, '\t\t"RSQ_Off_%s",' % g, 1) for r in mine]
    print('%s: %d rows' % (g, len(mine)))
if add:
    body = body.rstrip() + ',\n' + ',\n'.join(add) + '\n\t'
    t = t[:a] + body + t[b:]
    open(p, 'w').write(t)

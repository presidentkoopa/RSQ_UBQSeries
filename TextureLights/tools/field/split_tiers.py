#!/usr/bin/env python3
"""split_tiers.py <RSQ_TierLights_FIELD pack> <out: BDXM tiers' pack> <out: Babel tiers' pack> <BDXM tier pk3...> -- <Babel tier pk3...>

ONE LIST A TIER SET (owner 2026-12-22: "i'll have babel and bdxmve tier lights"). build_tiers.py / merge_tiers.py write one
GLDEFS.rstltiers for BOTH sets of tier packs (RSQ_BDXMTiers_* and RSQ_BabelTiers_*). A player loads one set, and the engine
prints "Material definition refers nonexistent texture" for every line of the other: 4,956 lines with the BDXM tiers loaded,
62,568 with the Babel tiers. This writes the same pack twice, each with only the lines whose picture is in that set's packs.
Nothing else changes: every line is kept word for word, in its order, and the shader is the same file in both.
A line whose picture is in both sets is in both packs. A line in neither stops the tool (the list and the packs are not of one build).
Run it after merge_tiers.py."""
import sys, re, zipfile
a = sys.argv[1:]; cut = a.index('--'); src, outs, packs = a[0], (a[1], a[2]), (a[3:cut], a[cut + 1:])
if not packs[0] or not packs[1]: raise SystemExit('split_tiers: name the tier packs of both sets')
have = []
for ps in packs:
    s = set()
    for p in ps: s.update(n.lower() for n in zipfile.ZipFile(p).namelist())
    have.append(s)
zi = zipfile.ZipFile(src); lines = zi.read('GLDEFS.rstltiers').decode('latin-1').split('\n')
NAME = re.compile(r'^material texture "([^"]+)"')
keep = ([], []); n = [0, 0, 0]
for l in lines:
    m = NAME.match(l)
    if not m:
        keep[0].append(l); keep[1].append(l); continue      # the header's comment lines, the last empty line
    k = m.group(1).lower(); hit = (k in have[0], k in have[1])
    if not (hit[0] or hit[1]): raise SystemExit('split_tiers: %s is in neither set' % m.group(1))
    for i in (0, 1):
        if hit[i]: keep[i].append(l); n[i] += 1
    n[2] += 1
for i in (0, 1):
    zo = zipfile.ZipFile(outs[i], 'w', zipfile.ZIP_DEFLATED, compresslevel=9)
    for it in zi.infolist():
        zo.writestr(it.filename, '\n'.join(keep[i]).encode('latin-1') if it.filename == 'GLDEFS.rstltiers' else zi.read(it.filename))
    zo.close()
print('split_tiers: %d lines; %d for the first set, %d for the second' % (n[2], n[0], n[1]))

#!/usr/bin/env python3
"""The FULL break room's download, from the source, which holds the small room (SIDE_ROOMS = 0).

    python tools/arcade/full_room/build.py <the last full RSQ_ArcadeSystems.pk3> <the new one>

It takes the last full pk3 for everything the source does not hold, puts the source's scripts, lists, lockers and neon over it, and the thirteen
full maps of maps/ (made by mkroom_full.py, 29 December 2026). The parts bench stands in the gun bench's place. Load the result in the engine before it goes anywhere."""
import os, re, sys, zipfile
H = os.path.dirname(os.path.abspath(__file__)); A = os.path.normpath(os.path.join(H, '..', '..', '..', 'ArcadeSystems'))
last, out = sys.argv[1:3]
if os.path.abspath(last) == os.path.abspath(out): sys.exit('the new one must be another file')
new = {}
for d in ('zscript', 'models/rsqas', 'graphics/rsqas/lockers'):
    for r, _, fs in os.walk(os.path.join(A, d)):
        for f in fs:
            if d.startswith('models') and not (f.startswith('locker') or f in ('neon_e1.md3', 'neon_v1.md3', 'halo_e1.md3', 'halo_v1.md3')): continue
            p = os.path.join(r, f); new[os.path.relpath(p, A).replace('\\', '/')] = open(p, 'rb').read()
for f in os.listdir(A):
    if re.match(r'(zscript\.txt|MODELDEF\.|GLDEFS\.|CVARINFO\.|MENUDEF\.)', f): new[f] = open(os.path.join(A, f), 'rb').read()
for i in range(13): new['maps/RSQAR%02d.wad' % i] = open(os.path.join(H, 'maps', 'RSQAR%02d.wad' % i), 'rb').read()


def sub(n, a, b):
    t = new[n].decode('utf8')
    if t.count(a) != 1: sys.exit('%s has changed: "%s" is there %d times. Look at it before building.' % (n, a, t.count(a)))
    new[n] = t.replace(a, b).encode('utf8')


sub('zscript/rsqas/parts.zs', '\t\tif (RSQAS_Toys.SIDE_ROOMS) return;', "\t\t// (in the gun bench's place)")
sub('zscript/rsqas/toys.zs', 'const SIDE_ROOMS = 0;', 'const SIDE_ROOMS = 1;')
sub('zscript/rsqas/toys.zs', '{ "RSQAS_BenchToy", ', '{ ')
src = zipfile.ZipFile(last)
if b'const SIDE_ROOMS = 1;' not in src.read('zscript/rsqas/toys.zs'): sys.exit('%s is not a full room' % last)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for i in src.infolist():
        n = i.filename
        if n in ('graphics/rsqas/lockers/grid.png', 'graphics/rsqas/lockers/tray.png'): continue
        z.writestr(n if n in new else i, new.pop(n) if n in new else src.read(n), compress_type=i.compress_type)
    for n, b in sorted(new.items()): z.writestr(n, b)
z = zipfile.ZipFile(out); assert z.testzip() is None; print('built', out, len(z.namelist()), 'files; new in it:', sorted(new))

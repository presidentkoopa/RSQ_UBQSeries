#!/usr/bin/env python3
"""RSQ DISTANCE GRAB, BAKED IN beside the avatar, as Melee and the ShieldSaw are (the owner, 2026-12-29: "distance grab needs merged into RSQ Avatar").

    python3 Avatar/tools/grab_in.py <pack with the avatar in it> <out.pk3>        after into_pack.py, melee_in.py and shield_in.py

Every file of ../DistanceGrab as it is, its root lumps under names of their own (an engine reads every one it finds). Its classes keep their names, because other mods look for them by name: SO A PACK WITH IT IN IS NOT
LOADED BESIDE RSQ_DistanceGrab.pk3 (the game stops at the second one)."""
import os, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); DG = os.path.join(HERE, '..', '..', 'DistanceGrab')
ROOT = {'zscript.txt': 'zscript.rsqdg', 'CVARINFO.txt': 'CVARINFO.rsqdg', 'MAPINFO.txt': 'MAPINFO.rsqdg', 'MENUDEF.txt': 'MENUDEF.rsqdg', 'MODELDEF.txt': 'MODELDEF.rsqdg', 'SNDINFO.txt': 'SNDINFO.rsqdg', 'TRNSLATE.txt': 'TRNSLATE.rsqdg',
        'MASSDEF.txt': 'MASSDEF.txt', 'language.rstips': 'language.rsqdgtips', 'CREDITS.txt': 'credits/RSQ_DistanceGrab_CREDITS.txt', 'README.md': None, 'build.ps1': None}
def files():
    out = {}
    for d, ds, fs in os.walk(DG):
        ds[:] = sorted(x for x in ds if x not in ('tools', 'docs', '__pycache__'))
        for f in sorted(fs):
            n = os.path.relpath(os.path.join(d, f), DG).replace(os.sep, '/')
            if f.startswith('.'): continue
            if '/' not in n:
                assert n in ROOT, 'a root file of Distance Grab this does not know: ' + n
                if not ROOT[n]: continue
            b = open(os.path.join(d, f), 'rb').read()
            out[ROOT.get(n, n)] = b if f.lower().endswith(('.png', '.md3', '.ogg', '.wav', '.jpg', '.lmp')) else b.replace(b'\r\n', b'\n')
    return out
def main(src, dst):
    z = zipfile.ZipFile(src); have = {i.filename.lower(): i.filename for i in z.infolist()}; assert 'zscript/rsqav/signs.zs' in have, 'no avatar in this pack'; new = files()
    twice = [n for n in new if n.lower() in have and z.read(have[n.lower()]) != new[n]]; assert not twice or 'zscript.rsqdg' in have, 'would be put over: %s' % twice[:5]
    with zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as o:
        for i in z.infolist():
            if not i.is_dir() and i.filename not in new:
                q = zipfile.ZipInfo(i.filename, i.date_time); q.external_attr, q.compress_type = i.external_attr, i.compress_type; o.writestr(q, z.read(i), compresslevel=9 if i.compress_type == 8 else None)
        for n, d in new.items(): o.writestr(n, d)
    print(dst, len(new), 'files of RSQ Distance Grab')
if __name__ == '__main__': main(*sys.argv[1:3])

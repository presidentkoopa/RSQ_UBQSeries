#!/usr/bin/env python3
"""RSQ MELEE, BAKED IN beside the avatar (2026-12-24, the owner: "melee all six", of "bake melee into the avatar, which we are baking into weapon kits").

    python3 Avatar/tools/melee_in.py <pack with the avatar in it> <out.pk3>

Every file of ../Melee as it is, its root lumps under names of their own (zscript.rsqml and so on: an engine reads every one it finds). Its classes keep their names, because
other mods look for them by name: so A PACK WITH MELEE IN IT IS NOT LOADED BESIDE RSQ_Melee.pk3 (the game stops at the second one). No boxing gloves come with it: what punches
is the hand the marine has (signs.zs RSQAV_RSQ_BareHands). Run after into_pack.py; the weapon set's own swing stands down (RSQ_VanillaDoomGuns avatar/free/hold.py)."""
import os, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); ML = os.path.join(HERE, '..', '..', 'Melee')
ROOT = {'zscript.txt': 'zscript.rsqml', 'CVARINFO.txt': 'CVARINFO.rsqml', 'LANGUAGE.txt': 'LANGUAGE.rsqml', 'MAPINFO.txt': 'MAPINFO.rsqml', 'MENUDEF.txt': 'MENUDEF.rsqml', 'MODELDEF.txt': 'MODELDEF.rsqml',
        'SNDINFO.txt': 'SNDINFO.rsqml', 'language.rstips': 'language.rsqmltips', 'RSQMLBTN.txt': 'RSQMLBTN.txt', 'CREDITS.txt': 'credits/RSQ_Melee_CREDITS.txt', 'KEYCONF.txt': None, 'README.md': None}
def files():
    out = {}
    for d, ds, fs in os.walk(ML):
        ds[:] = sorted(x for x in ds if x not in ('tools', 'docs', '__pycache__'))
        for f in sorted(fs):
            n = os.path.relpath(os.path.join(d, f), ML).replace(os.sep, '/')
            if '/' not in n:
                assert n in ROOT, 'a root file of Melee this does not know: ' + n
                if not ROOT[n]: continue
            out[ROOT.get(n, n)] = open(os.path.join(d, f), 'rb').read()
    return out
def main(src, dst):
    z = zipfile.ZipFile(src); have = {i.filename.lower() for i in z.infolist()}; new = files()
    assert 'zscript/rsqav/signs.zs' in have, 'this pack has no avatar that can tell Melee what a hand is'
    old = {n for n in new if n.lower() in have}; assert not old or 'zscript.rsqml' in have, 'would be put over: %s' % sorted(old)[:5]
    with zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as o:
        for i in z.infolist():
            if not i.is_dir() and i.filename not in new: o.writestr(i.filename, z.read(i))
        for n, d in new.items(): o.writestr(n, d)
    print(dst, len(new), 'files of RSQ Melee')
if __name__ == '__main__': main(*sys.argv[1:3])

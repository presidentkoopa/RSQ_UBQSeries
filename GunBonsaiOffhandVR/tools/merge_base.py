#!/usr/bin/env python3
"""ONE PACK: Gun Bonsai itself with RSQ Gun Bonsai VR laid over it (the owner, 2026-12-22: "merge this and GBOVR together,
I'm tired of keeping this separate").

    python3 GunBonsaiOffhandVR/tools/merge_base.py <Gun Bonsai pk3> <the VR pack as built> <out pk3>

tools/build_all.py runs it after it has built the VR pack, whenever GunBonsaiOffhandVR/base/GunBonsai-0.10.6.pk3 is there
(the owner's own copy of ToxicFrog's Gun Bonsai 0.10.6, byte for byte; MIT licence, kept in the pack as
COPYING.GunBonsai.md). What comes out loads ALONE: never together with a Gun Bonsai pk3.

How the two become one, with nothing of either changed:
  - a file both have under a folder (the VR pack's copies of Gun Bonsai's scripts): the VR pack's, as load order gave;
  - Gun Bonsai's ZSCRIPT stays `zscript.txt` (version 2.5); the VR pack's becomes `zscript.zz-rsq`, a second ZSCRIPT lump
    that sorts and is written after it, so it is compiled after it, as when it was a second pk3;
  - Gun Bonsai's README, COPYING and CHANGELOG get `.GunBonsai` in their names; the VR pack's keep theirs;
  - every other root lump of the two has a name of its own already (MAPINFO and mapinfo.rsq, CVARINFO and cvarinfo.txt ...):
    both stay, Gun Bonsai's first.
Any other file that both packs have stops the tool: one silently replacing the other would be a fault nobody sees.
"""
import sys, zipfile

BASE_RENAME = {'readme.md': 'README.GunBonsai.md', 'copying.md': 'COPYING.GunBonsai.md', 'changelog.md': 'CHANGELOG.GunBonsai.md'}
OWN_RENAME = {'zscript.txt': 'zscript.zz-rsq'}


def main():
    base_p, own_p, out_p = sys.argv[1:4]
    base, own = zipfile.ZipFile(base_p), zipfile.ZipFile(own_p)
    out = {}        # lower-case path -> (path, bytes)
    for it in base.infolist():
        if it.filename.endswith('/'):
            continue
        name = BASE_RENAME.get(it.filename.lower(), it.filename)
        out[name.lower()] = (name, base.read(it.filename))
    replaced, odd = 0, []
    for it in own.infolist():
        if it.filename.endswith('/'):
            continue
        name = OWN_RENAME.get(it.filename.lower(), it.filename)
        key = name.lower()
        if key in out:
            if '/' in name and key.startswith('ca.ancilla.bonsai/'):
                replaced += 1
            else:
                odd.append(name)
        out[key] = (name, own.read(it.filename))
    if odd:
        sys.exit('merge_base: both packs have these files, and no rule says which wins: %s' % ', '.join(odd))
    keys = sorted(out)
    if 'zscript.txt' not in out or 'zscript.zz-rsq' not in out or keys.index('zscript.txt') > keys.index('zscript.zz-rsq'):
        sys.exit('merge_base: the two ZSCRIPT lumps are not there in the right order')
    data = [(out[k][0], out[k][1]) for k in keys]
    base.close(); own.close()
    with zipfile.ZipFile(out_p, 'w', zipfile.ZIP_DEFLATED) as z:
        for name, b in data:
            z.writestr(zipfile.ZipInfo(name, (2026, 12, 22, 0, 0, 0)), b, zipfile.ZIP_DEFLATED)
    print('merged: %d files (%d of Gun Bonsai\'s scripts are the VR pack\'s copies)' % (len(data), replaced))


if __name__ == '__main__':
    main()

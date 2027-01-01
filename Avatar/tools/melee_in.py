#!/usr/bin/env python3
"""RSQ MELEE, BAKED IN beside the avatar (2026-12-24, the owner: "melee all six", of "bake melee into the avatar, which we are baking into weapon kits").

    python3 Avatar/tools/melee_in.py <pack with the avatar in it> <out.pk3>

Every file of ../Melee as it is, its root lumps under names of their own (zscript.rsqml and so on: an engine reads every one it finds). Its classes keep their names, because
other mods look for them by name: so A PACK WITH MELEE IN IT IS NOT LOADED BESIDE RSQ_Melee.pk3 (the game stops at the second one). No boxing gloves come with it: what punches
is the hand the marine has (signs.zs RSQAV_RSQ_BareHands). Run after into_pack.py; the weapon set's own swing stands down (RSQ_VanillaDoomGuns avatar/free/hold.py).

LEFT OUT, because nothing in such a pack can use it (his yes, 12-24): the butt strike, pistol whip and punch of BD22 VR's guns (club.zs, 1,300 lines), Slappers Only and the
boxing gloves (slappers.zs, the glove models). Small stand-ins answer what the rest of Melee asks of them."""
import os, re, sys, zipfile
HERE = os.path.dirname(os.path.abspath(__file__)); ML = os.path.join(HERE, '..', '..', 'Melee')
ROOT = {'zscript.txt': 'zscript.rsqml', 'CVARINFO.txt': 'CVARINFO.rsqml', 'LANGUAGE.txt': 'LANGUAGE.rsqml', 'MAPINFO.txt': 'MAPINFO.rsqml', 'MENUDEF.txt': 'MENUDEF.rsqml', 'MODELDEF.txt': 'MODELDEF.rsqml',
        'SNDINFO.txt': 'SNDINFO.rsqml', 'language.rstips': 'language.rsqmltips', 'RSQMLBTN.txt': 'RSQMLBTN.txt', 'CREDITS.txt': 'credits/RSQ_Melee_CREDITS.txt', 'KEYCONF.txt': None, 'README.md': None}
CLUB = """// (baked in with an avatar: the clubs of BD22 VR's guns are left out, melee_in.py. What the rest of Melee asks of them:)
@SYNC@
class RSQML_ClubVR play
{
@VR@
}
class RSQML_Club play
{
	static clearscope bool On() { return false; }
@CLUB@
}
"""
SLAP = """// (baked in with an avatar: Slappers Only and its gloves are left out, melee_in.py)
class RSQML_Slappers : StaticEventHandler { static bool On() { return false; } void Spawned(Actor thing) {} }
"""
def func(t, head):
    i = t.index(head); j = t.index('{', i); n = 0
    for k in range(j, len(t)):
        n += {'{': 1, '}': -1}.get(t[k], 0)
        if n == 0: return t[i:k + 1]
def lean(out):
    c = out['zscript/rsqml/club.zs'].decode(); s = 'class RSQML_ClubSync play\n{\n' + func(c, '	static clearscope Vector3 Flat(') + '\n}'
    vr = '\n'.join(func(c, h) for h in ('	static bool InVR(', '	static Vector3 HandDir(', '	static Vector3 OffDir('))
    cl = '\n'.join(func(c, h) for h in ('	static clearscope int UserI(', '	static String CopyI(', '	static String CopyF('))
    out['zscript/rsqml/club.zs'] = CLUB.replace('@SYNC@', s).replace('@VR@', vr).replace('@CLUB@', cl).encode(); out['zscript/rsqml/slappers.zs'] = SLAP.encode()
    m = out['MAPINFO.rsqml'].decode()
    for h in ('RSQML_ClubSync', 'RSQML_Slappers', 'RSQML_Club', 'RSQML_ClubMute'): assert m.count('"%s", ' % h) == 1, h; m = m.replace('"%s", ' % h, '')
    out['MAPINFO.rsqml'] = m.encode(); u = out['MENUDEF.rsqml'].decode()
    for v in ('slappers', 'bd_punch', 'butt', 'butt_speed', 'butt_fwd', 'pistol_whip', 'whip_speed', 'whip_down', 'club_swing'):
        u, n = re.subn(r'(?m)^\t// tip: [^\n]*\n\t\w+ "[^"]*", "rsqml_%s"[^\n]*\n' % v, '', u); assert n == 1, (v, n)
    out['MENUDEF.rsqml'] = u.encode(); d = re.sub(r'Model RSQ_Glove(Off)?\s*\{[^}]*\}\s*', lambda m: m[0] if 'RMHF A' in m[0] else '', out['MODELDEF.rsqml'].decode()); assert d.count('fbx_hand_hero.md3') == 2 and '"fbx_hand.md3"' not in d;      # (with the body off: the Marine's fist, 2027-01-01)
    out['MODELDEF.rsqml'] = d.encode()
    for n in list(out):
        if re.match(r'models/rsqml/(hand/|fbx/|glove\.)', n) and not n.endswith(('fbx_hand_hero.md3', 'rsq_marine.png')): del out[n]
    return out
def files():
    out = {}
    for d, ds, fs in os.walk(ML):
        ds[:] = sorted(x for x in ds if x not in ('tools', 'docs', '__pycache__'))
        for f in sorted(fs):
            n = os.path.relpath(os.path.join(d, f), ML).replace(os.sep, '/')
            if f.startswith('.'): continue
            if '/' not in n:
                assert n in ROOT, 'a root file of Melee this does not know: ' + n
                if not ROOT[n]: continue
            out[ROOT.get(n, n)] = open(os.path.join(d, f), 'rb').read()
    return lean(out)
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

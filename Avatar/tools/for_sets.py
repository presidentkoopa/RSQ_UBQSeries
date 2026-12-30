#!/usr/bin/env python3
"""RSQ_Avatar.pk3 IS THE BODY WITH RSQ MELEE AND RSQ SHIELDSAW IN IT (the owner, 2026-12-24: "i thought we baked all that into avatar? skins can stay separate"; 15:04, handed the body alone: "give me the
fucking avatar", 15:05: "this is what i expect now", "RSQ avatar has mele and shields"). There is no pack of the body alone any more.

    python3 Avatar/tools/for_sets.py          writes pk3/RSQ_Avatar.pk3, and the same file as RSQ_Avatar_For_Sets.pk3, the name the weapon sets' packer asks for (RSQ_VanillaDoomGuns
                                              guns/with_avatar.py). build_all.py does it by itself after Avatar, Melee or ShieldSaw. RSQ_OUT: written there instead.

The body is packed afresh each time into a scratch folder, then Melee (melee_in.py), ShieldSaw (shield_in.py) and, since 2026-12-29, Distance Grab (grab_in.py) go in. Beside RSQ_Melee.pk3, RSQ_ShieldSaw.pk3, RSQ_DistanceGrab.pk3, RSQ_TacticalRig.pk3 or a weapon set that has
the Avatar in it, the game stops at the second copy. The painted outfits stay a file of their own: RSQ_Avatar_Skins.pk3."""
import os, sys, tempfile, importlib.util
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import melee_in, shield_in, grab_in
HUB = os.path.normpath(os.path.join(HERE, '..', '..')); PK3 = os.environ.get('RSQ_OUT') or os.path.join(HUB, 'pk3')
def main():
    sp = importlib.util.spec_from_file_location('build_all_', os.path.join(HUB, 'tools', 'build_all.py')); b = importlib.util.module_from_spec(sp); sp.loader.exec_module(b)
    with tempfile.TemporaryDirectory() as d:
        b.OUT = d; b.build('Avatar')
        m, s, g = (os.path.join(d, x + '.pk3') for x in 'msg'); melee_in.main(os.path.join(d, 'RSQ_Avatar.pk3'), m); shield_in.main(m, s); grab_in.main(s, g); data = open(g, 'rb').read()
    for n in ('RSQ_Avatar.pk3', 'RSQ_Avatar_For_Sets.pk3'):
        open(os.path.join(PK3, n), 'wb').write(data); print('built', os.path.join(PK3, n), '%.1f MB, Melee, ShieldSaw and Distance Grab in it' % (len(data) / 1e6))
if __name__ == '__main__': main()

#!/usr/bin/env python3
"""RSQ_Avatar_For_Sets.pk3: THE AVATAR AS A WEAPON SET WANTS IT (2026-12-24, the owner: "i thought we baked all that into avatar? skins can stay separate").

    python3 Avatar/tools/for_sets.py          writes pk3/RSQ_Avatar_For_Sets.pk3 (build_all.py does it by itself after Avatar, Melee or ShieldSaw)

RSQ Avatar, with RSQ Melee (melee_in.py) and RSQ ShieldSaw (shield_in.py) baked in, in one file. A weapon set is packed with THIS one: RSQ_VanillaDoomGuns
guns/with_avatar.py takes it and nothing else. It is not for a load order: beside RSQ_Melee.pk3 or RSQ_ShieldSaw.pk3 the game stops at the second one.
The painted outfits are not in it: RSQ_Avatar_Skins.pk3, loaded beside the set."""
import os, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import melee_in, shield_in
PK3 = os.path.join(HERE, '..', '..', 'pk3')
def main():
    out = os.path.normpath(os.path.join(PK3, 'RSQ_Avatar_For_Sets.pk3'))
    with tempfile.TemporaryDirectory() as d:
        a, b = os.path.join(d, 'a.pk3'), os.path.join(d, 'b.pk3')
        melee_in.main(os.path.join(PK3, 'RSQ_Avatar.pk3'), a); shield_in.main(a, b)
        if os.path.exists(out): os.remove(out)
        open(out, 'wb').write(open(b, 'rb').read())
    print('built', out, '%.1f MB' % (os.path.getsize(out) / 1e6))
if __name__ == '__main__': main()

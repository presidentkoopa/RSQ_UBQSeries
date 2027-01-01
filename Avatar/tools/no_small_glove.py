#!/usr/bin/env python3
"""THE SMALL GLOVE IS GONE (2027-01-01, the owner: "there is some kind of tiny tiny hand that shows up on things"; "it should not be there at all, it was a small vestigial thing held over from way back in the day, this tiny ass
glvoed ahnd").   python3 Avatar/tools/no_small_glove.py [check]

Doomguy's own hand (tools/doomguy_glove.npz, Forge 2's first glove) is a black fingerless glove half as high as every other hand here. Copies of it, closed round the thing, were on the sabers, the flare gun, the flashlight,
the whip and all the gadgets, and the body itself drew it. He wears the first body's gauntlets in his own colours everywhere (models/rsqav/rsqav_dgh.png), as he does on the guns. `check` stops when one has come back: the forge's
tools (Gadgets/tools/forge) still make both; run this after them. tools/build_all.py asks it."""
import glob, os, re, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
MODS = ('Avatar', 'Whip', 'FlashFlare', 'QuestSaber', 'Gadgets', 'PortalGun', 'ShieldSaw', 'Grenade', 'Melee')
GONE = ['Gadgets/models/rsqga/fg_hand_dg_two.md3', 'Gadgets/models/rsqga/fg_hand_dg.md3', 'Whip/models/rsqwp/rsqwp_hand_dg.md3', 'QuestSaber/models/ubqs/ubqs_hilthand_dg.md3', 'FlashFlare/models/rsqff/torch_hand_dg.md3',
        'FlashFlare/models/rsqff/flaregun/hand_dg.md3', 'Avatar/models/rsqavdg/hand_r.md3', 'Avatar/models/rsqavdg/hand_l.md3']
def main(check=False):
    bad = []
    for m in MODS:
        for f in glob.glob(os.path.join(R, m, 'MODELDEF*')):
            t = was = open(f, encoding='utf-8', errors='surrogateescape').read()
            t = re.sub(r'(Model (\d+) "\w*hand)_dg((?:_two)?\.md3"\s*\n\s*Path ")models/rsqavdg("\s*\n\s*Skin \2 ")doomguy(_blue)?(\.png")', lambda q: q[1] + '_sl' + q[3] + 'models/rsqav' + q[4] + 'rsqav_dgh' + (q[5] or '') + q[6], t)
            t = re.sub(r'Path "models/rsqavdg"(\s*\n\s*Model \d+ "hand_[rl]\.md3"\s*\n\s*Skin \d+ ")doomguy(_blue)?(\.png")', lambda q: 'Path "models/rsqav"' + q[1] + 'rsqav_dgh' + (q[2] or '') + q[3], t)
            if t != was:
                bad.append(os.path.relpath(f, R))
                if not check: open(f, 'w', encoding='utf-8', errors='surrogateescape', newline='').write(t)
            left = re.findall(r'\w*hand_dg\w*\.md3', t)
            if left: raise SystemExit('THE SMALL GLOVE: %s still names %s' % (f, sorted(set(left))))
        f = os.path.join(R, m, 'RSQAVHND.txt')
        if os.path.exists(f):                                       # his arm goes to the same wrist
            L = open(f).read().split('\n'); at = {tuple(l.split()[:2]): l.split()[2:] for l in L if len(l.split()) >= 5 and not l.startswith('//')}; n = []
            for l in L:
                q = l.split()
                if len(q) >= 5 and q[1] in ('mainglove', 'offglove') and (q[0], q[1][:-5]) in at: l = ' '.join(q[:2] + at[q[0], q[1][:-5]])
                n.append(l)
            if n != L:
                bad.append(os.path.relpath(f, R))
                if not check: open(f, 'w', newline='').write('\n'.join(n))
    for f in GONE:
        if os.path.exists(os.path.join(R, f)):
            bad.append(f)
            if not check: os.remove(os.path.join(R, f))
    if check and bad: raise SystemExit('THE SMALL GLOVE IS BACK in ' + ', '.join(bad) + '. Run Avatar/tools/no_small_glove.py')
    print('small glove:', 'nowhere' if not bad else 'taken out of ' + ', '.join(bad))
if __name__ == '__main__': main(sys.argv[1:] == ['check'])

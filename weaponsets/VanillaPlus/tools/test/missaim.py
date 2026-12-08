"""RIG: where the player's missiles start and fly, against a monster on the floor ahead. missaim.py <pk3> [tag]"""
import sys, os
sys.path.insert(0, '/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
import zipfile
H = os.path.dirname(os.path.abspath(__file__))
def probe_pk3():
    p = '/home/claude/vp_tests/robot.pk3'; R = os.path.join(H, 'robot')
    with zipfile.ZipFile(p, 'w') as z:
        for dp, dn, fn in os.walk(R):
            for f in fn: z.write(os.path.join(dp, f), os.path.relpath(os.path.join(dp, f), R))
    return p
s = 'set rsr_reload 0; god; notarget; qz_rhand "0.25 1.3 -0.3 0 0 0"; wait 40; netevent vp_spawn:BaronOfHell:160; wait 20; netevent vpfix_mons; wait 2; '
for g in ('RSVP_PlasmaPlus', 'RSVP_Bolter', 'RSVP_Pistolet'):
    s += 'echo SEC_%s; give %s; use %s; wait 60; give ammo; wait 2; netevent vpfix_miss; wait 1; +attack; wait 2; -attack; wait 40; ' % (g, g, g)
s += 'quit'
tag = sys.argv[2] if len(sys.argv) > 2 else 'new'
rig.run('vp_miss_' + tag, [sys.argv[1], probe_pk3()], s, 500)
for l in open(os.path.join(rig.RUNS, 'vp_miss_%s.log' % tag), errors='replace'):
    if l.startswith(('SEC_', 'VPMISS', 'VPHIT', 'VPMON')): print(l.rstrip()[:200])

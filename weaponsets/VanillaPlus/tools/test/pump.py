"""RIG: the pump worked by hand after a shot (rsr_pump.zs), then a second shot. pump.py <pk3> [gun ...]"""
import sys, os
sys.path.insert(0, '/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import importlib.util
spec = importlib.util.spec_from_file_location('rl', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'reload.py'))
pk3 = sys.argv[1]; guns = sys.argv[2:] or ['RSVP_ShotgunPlus', 'RSVP_QuadSuper']
import zipfile
def probe_pk3():
    p = '/home/claude/vp_tests/robot.pk3'; H = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'robot')
    with zipfile.ZipFile(p, 'w') as z:
        for dp, dn, fn in os.walk(H):
            for f in fn: z.write(os.path.join(dp, f), os.path.relpath(os.path.join(dp, f), H))
    return p
s = 'set rsr_debug 1; set rsr_reload 1; god; notarget; qz_rhand "0.25 1.3 -0.3 0 0 0"; wait 40; '
for c in guns:
    s += 'echo GUN_%s; give %s; wait 2; use %s; wait 50; give ammo; wait 2; netevent probe_ammo; wait 2; ' % (c, c, c)
    s += 'set rsprobe_shells 0; set rsprobe_robot 3; wait 5; +attack; wait 3; -attack; wait 150; netevent probe_ammo; wait 2; +attack; wait 3; -attack; wait 150; set rsprobe_robot 0; wait 20; netevent probe_ammo; wait 2; '
s += 'wait 10; quit'
rig.run('vp_pump', [pk3, probe_pk3()], s, 60 + 30 * len(guns))
for l in open(os.path.join(rig.RUNS, 'vp_pump.log'), errors='replace'):
    if l.startswith(('GUN_', 'AMMO t', 'rsp', 'STATE')) and ' off ' not in l: print(l.rstrip()[:160])

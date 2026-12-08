"""RIG: the owner's 2026-12-08 list, one pass. fixcheck.py <pk3> -> the lines that show each item."""
import sys, os, re, zipfile
sys.path.insert(0, '/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
H = os.path.dirname(os.path.abspath(__file__))
def probe_pk3():
    p = '/home/claude/vp_tests/robot.pk3'; R = os.path.join(H, 'robot')
    with zipfile.ZipFile(p, 'w') as z:
        for dp, dn, fn in os.walk(R):
            for f in fn: z.write(os.path.join(dp, f), os.path.relpath(os.path.join(dp, f), R))
    return p
M = lambda k: 'echo SEC_%s; ' % k
FIRE = '+attack; wait 2; -attack; wait 25; '
s = 'set rsr_debug 1; set rsr_reload 1; god; notarget; qz_rhand "0.25 1.3 -0.3 0 0 0"; wait 40; netevent probe_spawn:Cacodemon 128; wait 5; '
s += M('SLIDE') + 'use RSVP_Pistolet; wait 50; give ammo; wait 2; netevent vpfix_psp:200; wait 2; ' + FIRE + FIRE + 'netevent probe_empty 1; wait 2; ' + FIRE + 'wait 20; '
s += M('CHAMBER') + 'give ammo; netevent probe_empty 5; wait 2; +reload; wait 4; -reload; wait 30; netevent vpfix_gun; wait 2; ' + FIRE + 'netevent vpfix_gun; wait 2; ' \
     'set rsprobe_robot 2; +reload; wait 4; -reload; wait 700; set rsprobe_robot 0; wait 20; netevent vpfix_gun; wait 2; '
s += M('RPG') + 'give RSVP_RPG; use RSVP_RPG; wait 60; give ammo; netevent vpfix_psp:200; wait 2; ' + FIRE + FIRE + 'wait 20; '
s += M('UNMAKER') + 'give RSVP_Unmaker; use RSVP_Unmaker; wait 60; give ammo; +attack; wait 20; netevent vpfix_gun; wait 1; -attack; wait 10; netevent vpfix_gun; wait 30; '
s += M('FLAMER') + 'give RSVP_Flamer; use RSVP_Flamer; wait 60; give ammo; +attack; wait 30; netevent vpfix_count:RSVP_FlameShot; netevent vpfix_count:RSVP_FlameGlow; ' \
     'netevent vpfix_gun; wait 1; -attack; wait 8; netevent vpfix_count:RSVP_FlameBurn; netevent vpfix_count:RSVP_FlameSmoke; netevent vpfix_gun; wait 80; netevent vpfix_count:RSVP_FlameBurn; wait 2; '
s += M('RAIL') + 'give RSVP_Railgun; use RSVP_Railgun; wait 60; netevent vpfix_gun; wait 2; +altattack; wait 2; -altattack; wait 10; netevent vpfix_gun; wait 2; ' \
     '+altattack; wait 2; -altattack; wait 10; netevent vpfix_gun; wait 2; '
s += M('UBL') + 'give RSVP_MachineGun; use RSVP_MachineGun; wait 60; give ammo; take RFGLoaded 9; netevent vpfix_gun; wait 2; +altattack; wait 3; -altattack; wait 30; ' \
     'set rsprobe_robot 4; wait 1400; set rsprobe_robot 0; wait 20; netevent vpfix_gun; wait 2; +altattack; wait 3; -altattack; wait 40; netevent vpfix_gun; wait 2; ' + FIRE
s += M('PUMP') + 'give RSVP_ShotgunPlus; use RSVP_ShotgunPlus; wait 60; give ammo; set rsprobe_shells 0; set rsprobe_robot 3; wait 5; ' + FIRE + 'wait 150; set rsprobe_robot 0; ' \
     'netevent vpfix_count:RSVP_SpentShell; wait 2; '
s += M('BFG') + 'give RSVP_BFG10K; use RSVP_BFG10K; wait 60; give ammo; netevent probe_ammo; wait 2; +attack; wait 50; -attack; wait 60; netevent probe_ammo; wait 2; '
s += M('END') + 'wait 10; quit'
rig.run('vp_fix', [sys.argv[1], probe_pk3()], s, 900)
L = open(os.path.join(rig.RUNS, 'vp_fix.log'), errors='replace').read().splitlines()
keep = ('SEC_', 'VPPSP', 'VPGUN', 'VPSCOPE', 'VPCOUNT', 'AMMO t', 'rsm ', 'Scope', 'missile RSVP', 'missile Rocket')
for l in L:
    if l.startswith(keep) or ('rsr t' in l and '->' in l) or 'rror' in l or 'abort' in l.lower():
        print(l[:170])

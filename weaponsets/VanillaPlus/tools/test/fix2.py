"""RIG: the owner's 2026-12-08 02:08-02:14 list. fix2.py <pk3> -> the lines that show each item.
  CHAMBER_<gun>  the magazine out by hand (robot idle), the trigger pulled: the reload must stay on (phase > 0); a
                 chambered round fires and the slide locks; then the robot's hand puts a magazine in and racks
  RATE_*         ten pulls at about six a second: how many fired
  AIM_*          one accurate shot at the wall ahead: how far left of the player's facing the puff landed"""
import sys, os, zipfile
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
PULLS = ''.join('+attack; wait 2; -attack; wait 4; ' for _ in range(10))
which = sys.argv[2].split(',') if len(sys.argv) > 2 else ['chamber', 'rate', 'aim']
ONLY = sys.argv[3].split(',') if len(sys.argv) > 3 else None
s = 'set rsr_debug 1; set rsr_reload 1; god; notarget; qz_rhand "0.25 1.3 -0.3 0 0 0"; wait 40; '
if 'chamber' in which:
    for g in ('RSVP_Pistolet', 'RSVP_M16', 'RSVP_Tec9', 'RSVP_RPG', 'RSVP_ChaingunPlus', 'RSVP_MachineGun', 'RSVP_PlasmaPlus', 'RSVP_Railgun', 'RSVP_Bolter', 'RSVP_Flamer', 'RSVP_Unmaker'):
        if ONLY and g not in ONLY: continue
        spend = '+attack; wait 40; -attack; wait 20; ' if g == 'RSVP_ChaingunPlus' else FIRE + FIRE + FIRE
        s += M('CHAMBER_' + g) + 'give %s; use %s; wait 60; give ammo; wait 2; ' % (g, g) + spend + 'netevent vpfix_rsr; wait 2; ' \
             '+reload; wait 4; -reload; wait 40; netevent vpfix_rsr; wait 2; ' + FIRE + 'netevent vpfix_rsr; wait 2; ' + FIRE + 'netevent vpfix_rsr; wait 2; ' \
             'set rsprobe_robot 2; wait 700; set rsprobe_robot 0; wait 20; netevent vpfix_rsr; wait 2; ' + FIRE + 'netevent vpfix_rsr; wait 2; '
if 'rate' in which:
    s += 'set rsr_reload 0; '
    for g, pre in (('RSVP_Pistolet', ''), ('RSVP_Bolter', ''), ('RSVP_Railgun', ''), ('RSVP_SSGPlus', ''), ('RSVP_ColaRevolver', ''), ('RSVP_M16', ''), ('RSVP_BFGRifle', ''), ('RSVP_ShotgunPlus', ''), ('RSVP_Pistol', 'set rsvp_vanilla_unlock 0; '), ('RSVP_Pistol', 'set rsvp_vanilla_unlock 1; '),
                   ('RSVP_Shotgun', 'set rsvp_vanilla_unlock 0; '), ('RSVP_Shotgun', 'set rsvp_vanilla_unlock 1; ')):
        s += M('RATE_%s_%s' % (g, pre[-3:-2] or 'p')) + pre + 'give %s; use %s; wait 60; give ammo; wait 30; netevent vpfix_ammo; wait 1; ' % (g, g) + PULLS + 'wait 30; netevent vpfix_ammo; wait 2; '
    s += 'set rsvp_vanilla_unlock 0; set rsr_reload 1; '
if 'aim' in which:
    for g in ('RSVP_Pistolet', 'RSVP_Pistol', 'RSVP_Railgun'):
        s += M('AIM_' + g) + 'give %s; use %s; wait 60; give ammo; wait 40; netevent vpfix_puffs; wait 2; +attack; wait 2; -attack; wait 5; netevent vpfix_puffs; wait 30; ' % (g, g)
s += M('END') + 'wait 10; quit'
rig.run('vp_fix2', [sys.argv[1], probe_pk3()], s, 1200)
L = open(os.path.join(rig.RUNS, 'vp_fix2.log'), errors='replace').read().splitlines()
keep = ('SEC_', 'VPRSR', 'VPAMMO', 'VPPUFF')
for l in L:
    if l.startswith(keep) or 'left the reload' in l or 'rror' in l or 'abort' in l.lower():
        print(l[:170])

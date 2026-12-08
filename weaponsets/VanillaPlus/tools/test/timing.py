"""fire one shot of each gun (and Doom's own) and measure the ticks from trigger to Ready: Doom-exact check"""
import sys, re; sys.path.insert(0,'/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
VP='/home/claude/repos/RSQ_UBQSeries/weaponsets/VanillaPlus/out/VanillaPlus_0.1.pk3'
pairs=[('Pistol','RSVP_Pistol'),('Shotgun','RSVP_Shotgun'),('SuperShotgun','RSVP_SuperShotgun'),('Chaingun','RSVP_Chaingun'),('RocketLauncher','RSVP_RocketLauncher'),('PlasmaRifle','RSVP_PlasmaRifle'),('BFG9000','RSVP_BFG9000'),('Fist','RSVP_Fist'),('Chainsaw','RSVP_Chainsaw')]
def measure(pk3s, gun, tag):
    s='wait 60; god; notarget; give ammo; give %s; wait 2; use %s; wait 70; netevent vp_fire:1; +attack; wait 1; -attack; wait 130; quit' % (gun, gun)
    t=rig.run('tm_'+tag, pk3s, s, 200)
    tics=[(int(m.group(1)),int(m.group(2)),int(m.group(3))) for m in re.finditer(r'VPTIC (-?\d+) ready=(\d) ammo=(-?\d+)', t)]
    fire=[x for x in tics if x[0]>=0]
    first_ammo=fire[0][2] if fire else None
    shot=next((x[0] for x in fire if x[2]!=first_ammo), None)
    left=next((x[0] for x in fire if x[1]==0), None)
    back=next((x[0] for x in fire if left is not None and x[0]>left and x[1]==1), None)
    return shot, left, back
only=[a for a in __import__('sys').argv[1:]]
for doom, ours in pairs:
    if only and doom not in only: continue
    a=measure(['/home/claude/vp_tests/probe.pk3'], doom, 'doom_'+doom)
    b=measure([VP,'/home/claude/vp_tests/probe.pk3'], ours, 'vp_'+ours)
    print('%-16s Doom shot@%s left@%s ready@%s | Vanilla+ shot@%s left@%s ready@%s  %s' % ((doom,)+a+b+('SAME' if a==b else 'DIFFERENT',)), flush=True)

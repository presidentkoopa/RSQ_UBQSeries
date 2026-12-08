import sys, re; sys.path.insert(0,'/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
VP='/home/claude/repos/RSQ_UBQSeries/weaponsets/VanillaPlus/out/VanillaPlus_0.1.pk3'
s='wait 60; ' + ''.join('netevent vp_give:%s; wait 3; ' % g for g in ['Shotgun','Shotgun','SuperShotgun','Chaingun','RocketLauncher','PlasmaRifle','BFG9000','Chainsaw','Pistol']) + 'wait 5; quit'
t=rig.run('vp_pick', [VP,'/home/claude/vp_tests/probe.pk3'], s, 200)
print('\n'.join(l for l in t.splitlines() if 'VPPROBE' in l or 'You got' in l or 'Picked' in l))

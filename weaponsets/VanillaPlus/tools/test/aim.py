import sys; sys.path.insert(0,'/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
VP='/home/claude/repos/RSQ_UBQSeries/weaponsets/VanillaPlus/out/VanillaPlus_0.1.pk3'
s=('wait 60; god; notarget; netevent vp_spawn:Cacodemon:128; wait 2; netevent vp_w:start; give RSVP_Pistol; wait 2; use RSVP_Pistol; wait 40; +attack; wait 60; -attack; wait 5; netevent vp_w:doompistol; '
   'give RSVP_M4A3; give ammo; wait 2; use RSVP_M4A3; wait 40; +attack; wait 3; -attack; wait 10; +attack; wait 3; -attack; wait 10;+attack; wait 3; -attack; wait 10; netevent vp_w:m4a3; '
   'give RSVP_PlasmaPlus; wait 2; use RSVP_PlasmaPlus; wait 40; +attack; wait 30; -attack; wait 30; netevent vp_w:plasma; quit')
t=rig.run('aim', [VP,'/home/claude/vp_tests/probe.pk3'], s, 400)
print('\n'.join(sorted(set(l for l in t.splitlines() if l.startswith('VPW') or l.startswith('VPDMG')))))

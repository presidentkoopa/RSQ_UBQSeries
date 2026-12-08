import sys; sys.path.insert(0,'/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
VP='/home/claude/repos/RSQ_UBQSeries/weaponsets/VanillaPlus/out/VanillaPlus_0.1.pk3'
s=('wait 60; god; notarget; netevent vp_spawn:Cacodemon:128; wait 2; give RSVP_LauncherPlus; give ammo; wait 2; use RSVP_LauncherPlus; wait 60; netevent vp_w:a; +attack; wait 2; -attack; wait 60; netevent vp_w:b; '
   'give RSVP_RotaryGun; wait 2; use RSVP_RotaryGun; wait 60; +attack; wait 30; -attack; wait 40; netevent vp_w:c; quit')
t=rig.run('rl', [VP,'/home/claude/vp_tests/probe.pk3'], s, 400)
for l in t.splitlines():
    if l.startswith(('VPW','VPMIS','VPDMG')) or 'rror' in l: print(l[:200])

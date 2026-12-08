import sys; sys.path.insert(0,'/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
VP='/home/claude/repos/RSQ_UBQSeries/weaponsets/VanillaPlus/out/VanillaPlus_0.1.pk3'
s=('wait 60; god; notarget; netevent vp_spawn:Cacodemon:128; wait 2; netevent vp_inv; netevent vp_off:start; '
   'netevent rsq_dual; wait 80; netevent vp_off:dual; qz_ltrigger 1; wait 3; qz_ltrigger 0; wait 20; netevent vp_off:fired; '
   'qz_ltrigger 1; wait 3; qz_ltrigger 0; wait 20; netevent vp_off:fired2; '
   'give RSVP_Pistolet; give ammo; wait 2; use RSVP_Pistolet; wait 60; netevent rsq_dual; wait 80; netevent vp_off:smgdual; netevent vp_w:smgmain; '
   'netevent rsvpb_gn_quick; wait 150; netevent vp_inv; netevent vp_w:afternade; quit')
t=rig.run('dual', [VP,'/home/claude/vp_tests/probe.pk3'], s, 600)
for l in t.splitlines():
    if l.startswith(('VPOFF','VPW','VPPROBE','VPDMG')) or 'rror' in l or 'xception' in l or 'abort' in l: print(l[:300])

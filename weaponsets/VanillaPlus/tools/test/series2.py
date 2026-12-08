import sys, re; sys.path.insert(0,'/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
VP='/home/claude/repos/RSQ_UBQSeries/weaponsets/VanillaPlus/out/VanillaPlus_0.1.pk3'
P='/home/claude/repos/RSQ_UBQSeries/pk3/'
mods=[m for m in sys.argv[1].split(',') if m and m != 'none']
pk=[VP]+[P+'RSQ_%s.pk3'%m for m in mods]+['/home/claude/vp_tests/probe.pk3']
s='wait 80; god; give RSVP_SMG; wait 5; netevent vp_inv; echo T0; use RSVP_SMG; wait 20; echo T20; wait 20; echo T40; wait 40; echo T80; netevent vp_w:after; wait 5; quit'
t=rig.run('ser2', pk, s, 300)
for l in t.splitlines():
    if l.startswith(('VPW','VPPROBE','T')) or re.search('rror|abort',l): print(l[:400])

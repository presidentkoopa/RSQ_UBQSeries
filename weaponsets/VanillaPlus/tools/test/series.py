"""Vanilla+ with RSQ series pk3s: compile + a short play (guns, dual, grenade). series.py <tag> <pk3 names comma or ALL>"""
import sys, os, re; sys.path.insert(0,'/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
VP='/home/claude/repos/RSQ_UBQSeries/weaponsets/VanillaPlus/out/VanillaPlus_0.1.pk3'
P='/home/claude/repos/RSQ_UBQSeries/pk3/'
ALL=['DistanceGrab','FnF','GlowInTheDark','Grapple','Graveyard','Grenade','GunCards','LaserSight','Melee','Miniboss','Monsters','Optimization','PlayLog','Saber','Score','ShieldSaw','SlowMo','TacticalRig','VisualRewards','Wheel','Whip']
tag, which = sys.argv[1], sys.argv[2]
mods = ALL if which == 'ALL' else which.split(',')
pk = [VP] + [P + 'RSQ_%s.pk3' % m for m in mods] + ['/home/claude/vp_tests/probe.pk3']
s = ('wait 80; god; notarget; netevent vp_spawn:Cacodemon:128; wait 2; give RSVP_Pistolet; give RSVP_ShotgunPlus; give RSVP_PlasmaPlus; give ammo; wait 2; use RSVP_Pistolet; wait 60; '
     '+attack; wait 20; -attack; wait 20; netevent rsq_dual; wait 60; qz_ltrigger 1; wait 10; qz_ltrigger 0; wait 20; netevent vp_off:x; netevent vp_w:smg; '
     '+reload; wait 3; -reload; wait 80; use RSVP_ShotgunPlus; wait 60; +attack; wait 3; -attack; wait 50; +altattack; wait 3; -altattack; wait 50; '
     'use RSVP_PlasmaPlus; wait 60; +attack; wait 30; -attack; wait 40; netevent vp_w:plasma; netevent rsvpb_gn_quick; wait 120; netevent vp_inv; wait 5; quit')
t = rig.run('series_' + tag, pk, s, 900)
bad = [l for l in t.splitlines() if re.search(r'Script error|VM execution aborted|FATAL|Unknown class|Called from|exception', l, re.I)]
seen=set()
for l in bad + [l for l in t.splitlines() if l.startswith(('VPW', 'VPOFF'))]:
    if l not in seen: seen.add(l); print(l[:250])
print('DMG lines', sum(1 for l in t.splitlines() if l.startswith('VPDMG')))

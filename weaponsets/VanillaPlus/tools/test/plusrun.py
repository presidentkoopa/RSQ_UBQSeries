"""each Vanilla+ gun: fire, alt fire, reload; the target's health shows the hits. plusrun.py <tag> <gun,...>"""
import sys, re, os; sys.path.insert(0,'/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
VP='/home/claude/repos/RSQ_UBQSeries/weaponsets/VanillaPlus/out/VanillaPlus_0.1.pk3'
tag, guns = sys.argv[1], sys.argv[2].split(',')
s='wait 60; set rsr_reload 0; god; notarget; netevent vp_spawn:Cacodemon:128; wait 2; '
for g in guns:
    s += ('give %s; give ammo; wait 2; use %s; wait 60; netevent vp_w:%s:0; +attack; wait 25; -attack; wait 50; netevent vp_w:%s:1; '
          '+altattack; wait 25; -altattack; wait 70; netevent vp_w:%s:2; take %sMag 999; wait 2; netevent vp_w:%s:3; +reload; wait 3; -reload; wait 150; netevent vp_w:%s:4; ') % ((g,)*8)
s += 'quit'
t = rig.run('plus_'+tag, [VP, '/home/claude/vp_tests/probe.pk3'], s, 2400)
seen=set()
for l in t.splitlines():
    if (l.startswith('VPW') or 'rror' in l or 'Unknown' in l or 'VM abort' in l or 'xception' in l) and l not in seen: seen.add(l); print(l, flush=True)

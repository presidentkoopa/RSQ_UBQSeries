"""RIG: the VR hand reload on every Vanilla+ magazine gun. The robot off hand (WoS Reloaded's suite probe, renamed RSVPB_)
takes a new magazine, lines it up under the well, pushes it home, and racks the handle when the gun ran dry.
reload.py <pk3> [gun ...]: per gun, emptied: AMMO before / after, the reload's own phase log (rsr_debug)."""
import sys, os, re, zipfile
sys.path.insert(0, '/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
HERE = os.path.dirname(os.path.abspath(__file__))
def probe_pk3():
    p = '/home/claude/vp_tests/robot.pk3'
    with zipfile.ZipFile(p, 'w') as z:
        for dp, dn, fn in os.walk(os.path.join(HERE, 'robot')):
            for f in fn: z.write(os.path.join(dp, f), os.path.relpath(os.path.join(dp, f), os.path.join(HERE, 'robot')))
    return p
sys.path.insert(0, os.path.join(HERE, '..', 'lib')); import plus
pk3 = sys.argv[1]
guns = sys.argv[2:] or [c for c, g in plus.G.items() if g['kind'] != 'none' and g['cap'] > 0]
ROBOT = {'mag': 2, 'cell': 2, 'shell': 3, 'break': 1, 'cylinder': 1}
FLICK = 'qz_rhand "0.25 1.3 -0.3 40 0 0"; wait 8; qz_rhand "0.25 1.3 -0.3 -70 0 0"; wait 3; qz_rhand "0.25 1.3 -0.3 0 0 0"; wait 8; qz_rhand "0.25 1.3 -0.3 0 0 -80"; wait 3; qz_rhand "0.25 1.3 -0.3 0 0 0"; wait 3; qz_rhand "0.25 1.3 -0.3 0 0 80"; wait 3; qz_rhand "0.25 1.3 -0.3 0 0 0"; wait 20; '
RH = 'qz_rhand "0.25 1.3 -0.3 0 0 0"'
s = 'set rsr_debug 1; set rsr_reload 1; god; notarget; %s; wait 40; ' % RH
for c in guns:
    s += 'echo GUN_%s; give %s; wait 2; use %s; wait 50; give ammo; wait 2; netevent probe_empty 0; wait 2; netevent probe_ammo; wait 2; ' % (c, c, c)
    k = plus.G[c]['kind']
    s += 'set rsprobe_robot %d; +reload; wait 4; -reload; wait %d; set rsprobe_robot 0; wait 30; %snetevent probe_ammo; wait 2; echo END_%s; ' % (ROBOT[k], 2400 if k == 'shell' else 900, FLICK if k in ('break', 'cylinder') else '', c)
s += 'wait 10; quit'
rig.run('vp_reload', [pk3, probe_pk3()], s, 80 + sum(70 if plus.G[c]['kind'] == 'shell' else 28 for c in guns))
t = open(os.path.join(rig.RUNS, 'vp_reload.log'), errors='replace').read()
cur = None; out = {}
for l in t.splitlines():
    m = re.match(r'GUN_(\w+)', l)
    if m: cur = m.group(1); out[cur] = []; continue
    if cur and (l.startswith('AMMO') or l.startswith('rsr ') or l.startswith('rsb ') or l.startswith('rsp') or l.startswith('BOT') or 'rror' in l): out[cur].append(l)
for c in guns:
    L = out.get(c, [])
    am = [l for l in L if l.startswith('AMMO t') and ' main ' in l]
    ph = [re.search(r'-> (\w+)', l).group(1) for l in L if re.search(r'gun \d+: \w+ -> (\w+)', l)]
    print('==', c, '|', ' / '.join(a.split(' ', 3)[3] for a in am[:1] + am[-1:]))
    print('   phases:', ' '.join(ph))
    for l in L:
        if l.startswith('rsb ') or l.startswith('rsp'): print('  ', l[:150])
        if 'rror' in l or 'no magazine' in l or 'refus' in l or 'hand turn' in l: print('  ', l)

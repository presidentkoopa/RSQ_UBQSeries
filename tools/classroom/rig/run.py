"""TEST ONLY: the classes map on the rig. python3 run.py alone|series [shots]"""
import os, sys, re, glob
REPO = '/home/claude/presidentkoopa/rsq_ubqseries'
os.environ['WS_IWAD'] = '/home/claude/rigdata/freedoom2.wad'
os.environ['WS_RUNS'] = '/home/claude/rigdata/runs'
os.environ['WS_RIGBIN'] = '/tmp/rigbin_class'
os.environ['WS_PRESET'] = 'rsqct_layout_asked=490588885,rsqct_train_asked=1,rsqct_offer_gen=2'
mode = sys.argv[1]; shots = len(sys.argv) > 2
os.environ['QZ_RES'] = '480' if shots else '80'
if shots:
    d = '/home/claude/rigdata/shots/' + mode; os.makedirs(d, exist_ok=True)
    for f in glob.glob(d + '/*'): os.remove(f)
    os.environ['QZ_DUMP_EVERY'] = sys.argv[2]; os.environ['QZ_DUMP_DIR'] = d
sys.path.insert(0, REPO + '/weaponsets/rigws')
import rig
CTL = REPO + '/pk3/RSQ_Controls.pk3'
names = ['VisualRewards', 'GlowInTheDark', 'Monsters', 'Score', 'Melee', 'DistanceGrab', 'Grenade', 'Grapple', 'SlowMo', 'TacticalRig', 'ShieldSaw', 'Saber', 'GunCards', 'Miniboss']
files = ([REPO + '/pk3/RSQ_%s.pk3' % n for n in names] if mode != 'alone' else []) + [CTL]
L = [384, 448, 448, 640, 512, 512, 640, 576, 512, 512, 576, 640, 512, 512, 640, 512]
Y = [sum(L[:i]) + 16 * i for i in range(len(L))]
S = ['wait 30', 'vr_control_scheme 0', 'set rsqct_training_debug 1', 'set rsqmb_debug 1', 'qz_hmd "0 1.6 0 0 0 0"', 'qz_rhand "0.25 1.3 -0.3 0 0 0"', 'qz_lhand "-0.25 1.3 -0.3 30 0 0"',
     'echo MARK map', 'map RSQCLASS', 'wait 80']
if mode == 'moves':
    # locks opened by what the player does: Use on the first door, eight shots at GUNS' lock, a different gun at each of
    # TWO HANDS' locks, Use on HANDS' switch, the plate and the fight in THE BOSS
    def shots(n, gap=22): return sum([['+attack', 'wait 3', '-attack', 'wait %d' % gap] for i in range(n)], [])
    # (the rig's flat shots pass under a lock's plate, 88 up: rockets at the wall under it, their blast reaches it)
    S += ['echo MARK door', 'warp 0 360', 'wait 20', '+use', 'wait 4', '-use', 'wait 60',
          'echo MARK guns', 'warp 40 %d' % (Y[3] + 400), 'wait 40', 'give RocketLauncher', 'give RocketAmmo', 'give RocketAmmo', 'slot 5', 'wait 60'] + shots(9, 40)
    S += ['wait 40', 'echo MARK two hands', 'warp 0 %d' % (Y[4] + 300), 'wait 40'] + shots(1, 50) + [
          'warp 52 %d' % (Y[4] + 300), 'wait 20'] + shots(1, 50) + ['wait 40',
          
          'echo MARK down', 'warp 0 %d' % (Y[13] + 100), 'wait 500', 'kill ZombieMan', 'wait 120', 'echo MARK tiers', 'warp 0 %d' % (Y[14] + 100), 'wait 80', 'kill ZombieMan', 'kill DoomImp', 'wait 120', 'kill ZombieMan', 'kill DoomImp', 'wait 120', 'kill ZombieMan', 'kill DoomImp', 'wait 60', 'rsq_mon_worldtier',
          'echo MARK boss', 'warp 0 %d' % (Y[15] + 100), 'wait 240', 'netevent rsqmb_callin 1', 'wait 80',
          'echo MARK after', 'wait 10', 'quit']
elif mode == 'door':
    # THE DOOR: the button punched by the rig's right hand (RSQ Melee's Melee Opens Switches), then Use on the door
    P = ['qz_rhand "0.1 1.0 -0.1 30 0 0"', 'wait 14']
    for j in range(1, 6): P += ['qz_rhand "0.1 1.0 %.3f 30 0 0"' % (-0.1 - 0.7 * j / 5), 'wait 1']
    S += ['echo MARK button', 'set rsqml_debug 1', 'warp 52 %s' % os.environ.get('BY', '350'), 'wait 40'] + P + ['wait 40', 'echo MARK use button', '+use', 'wait 4', '-use', 'wait 30',
          'echo MARK door', 'warp 176 360', 'wait 20', '+use', 'wait 4', '-use', 'wait 80', 'echo MARK after', 'wait 10', 'quit']
elif mode == 'hands':
    # HANDS by real punches: the rig's right hand driven out and back at the teacher, as a headset's would be
    def punch(): return ['qz_rhand "0.2 1.3 -0.1 30 0 0"', 'wait 12'] + ['qz_rhand "0.2 1.3 %.3f 30 0 0"' % (-0.1 - 0.7 * i / 5) for i in range(1, 6) for _ in (0,)] 
    P = []
    for i in range(4):
        P += ['qz_rhand "0.2 1.3 -0.1 30 0 0"', 'wait 14']
        for j in range(1, 6): P += ['qz_rhand "0.2 1.3 %.3f 30 0 0"' % (-0.1 - 0.7 * j / 5), 'wait 1']
        P += ['wait 12']
    def both(y, z, pit): return ['qz_rhand "0.2 %.3f %.3f %s 0 0"' % (y, z, pit), 'qz_lhand "-0.2 %.3f %.3f %s 0 0"' % (y, z, pit)]
    Q = ['echo MARK pound'] + both(1.5, -0.3, 30) + ['wait 30']
    for j in range(1, 6): Q += both(1.5 - 0.9 * j / 5, -0.3, 30) + ['wait 1']
    Q += ['wait 40']
    for pit in os.environ.get('PITS', '-20 80').split():
        Q += ['echo MARK thrust ' + pit] + both(1.3, -0.15, pit) + ['wait 30']
        for j in range(1, 6): Q += both(1.3, -0.15 - 0.5 * j / 5, pit) + ['wait 1']
        Q += ['wait 40']
    S += ['echo MARK hands', 'warp 0 %d' % (Y[5] + 70), 'wait 100', 'set rsqml_debug 1', 'warp 0 %s' % os.environ.get('HY', '2762'), 'wait 40'] + P + Q + ['wait 60', 'echo MARK after', 'wait 10', 'quit']
else:
    for k, y in enumerate(Y):
        S += ['echo MARK room %d' % k, 'warp %d %d' % (100, y + 70), 'wait 120']
        S += ['netevent rsqct_class_open %d' % k, 'wait 90']
    S += ['echo MARK exit', 'warp 0 %d' % (Y[15] + 512 + 16 + 100), 'wait 60', 'echo MARK after', 'wait 10', 'quit']
t = rig.run('class_' + mode, files, '; '.join(S), secs=600)
bad = [l for l in t.splitlines() if re.search(r'Script error|VM execution aborted|address zero|exception|Unknown (class|identifier|function|texture|flat)|Call to unknown|error:|could not continue|Fatal|warning', l, re.I)]
print('problems:', len(bad))
for l in bad[:40]: print('  ', l[:230])
for l in t.splitlines():
    if l.startswith('MARK') or 'RSQCT CLASS' in l: print(l[:200])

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
if os.environ.get('WITH'): names = os.environ['WITH'].split(',') + names
files = ([REPO + '/pk3/RSQ_%s.pk3' % n for n in names] if mode != 'alone' else []) + [CTL]
import json
RJ = json.load(open(REPO + '/tools/classroom/rooms.json'))
NRM = len(RJ)
Y = [RJ[str(k)][0] for k in range(NRM)]          # each room's south wall, by room number
ZB = [RJ[str(k)][2] for k in range(NRM)]
ORDER = sorted(range(NRM), key=lambda k: Y[k])   # the rooms as you walk them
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
elif mode == 'guns':
    # GUNS' extras: both hands on the gun, then the gun butt shove into the teacher (pad at -170, y0 + 200)
    y3 = Y[3]
    S += ['echo MARK guns', 'set rsqml_debug 1', 'warp 0 %d' % (y3 + 70), 'wait 100', 'slot 2', 'wait 40',
          'echo MARK two hands on the gun', 'qz_rhand "0.2 1.3 -0.3 30 0 0"', 'qz_lhand "0.2 1.3 -0.6 30 0 0"', 'wait 40', 'qz_lhand "-0.25 1.3 -0.3 30 0 0"',
          'echo MARK shove', 'warp -170 %d' % (y3 + 200 - 50), 'wait 30']
    for rep in range(2):
        S += ['qz_rhand "0.2 1.3 -0.1 30 0 0"', 'wait 14'] + ['qz_rhand "0.2 1.3 %.3f 30 0 0"' % (-0.1 - 0.6 * j / 5) for j in range(1, 6)]
        S = S[:-5] + sum([[x, 'wait 1'] for x in S[-5:]], []) + ['wait 30']
    S += ['echo MARK after', 'wait 10', 'quit']
elif mode == 'chest':
    # HOLSTERS' recenter: both hands flat on the chest for half a second
    S += ['echo MARK holsters', 'warp 0 %d' % (Y[2] + 70), 'wait 100', 'echo MARK chest', 'qz_rhand "0.07 1.3 -0.12 30 0 0"', 'qz_lhand "-0.07 1.3 -0.12 30 0 0"', 'wait 40',
          'echo MARK after', 'wait 10', 'quit']
elif mode == 'headlock':
    # HEADLOCK: the off hand on the teacher (pad at 0, y0 + 280) with the off grip (key 443) held; three punches; the throw
    y16 = Y[16]
    def rsweep(a, b, n=5):
        out = ['qz_rhand "%.3f %.3f %.3f 30 0 0"' % a, 'wait 14']
        for j in range(1, n + 1): out += ['qz_rhand "%.3f %.3f %.3f 30 0 0"' % (a[0] + (b[0] - a[0]) * j / n, a[1] + (b[1] - a[1]) * j / n, a[2] + (b[2] - a[2]) * j / n), 'wait 1']
        return out + ['wait 10']
    S += ['echo MARK headlock', 'set rsqml_debug 1', 'warp 0 %d' % (y16 + 70), 'wait 100', 'warp 0 %d' % (y16 + 280 - 46), 'wait 30',
          'echo MARK grab', 'qz_lhand "-0.1 1.2 -0.55 30 0 0"', 'wait 10', 'rig_key #443 down', 'wait 20', 'qz_lhand "-0.3 1.2 -0.5 30 0 0"', 'wait 10']
    for i in range(3): S += ['echo MARK punch %d' % i] + rsweep((0.25, 1.3, -0.1), (-0.2, 1.25, -0.6))
    S += ['wait 60', 'rig_key #443 up', 'wait 60', 'echo MARK grab again', 'qz_lhand "-0.1 1.2 -0.55 30 0 0"', 'wait 10', 'rig_key #443 down', 'wait 20', 'echo MARK throw']
    for j in range(1, 5): S += ['qz_lhand "%.3f 1.3 %.3f 30 0 0"' % (-0.1 + 0.1 * j, -0.3 - 0.12 * j), 'wait 1']
    S += ['rig_key #443 up'] + ['qz_lhand "0.4 1.3 -0.9 30 0 0"', 'wait 90',
          'echo MARK shield', 'qz_lhand "-0.1 1.2 -0.55 30 0 0"', 'wait 10', 'rig_key #443 down', 'wait 170', 'rig_key #443 up', 'wait 60', 'qz_lhand "-0.3 1.2 -0.2 30 0 0"',
          'echo MARK wall splat', 'warp %d %d' % (-196 + 46, y16 + 250), 'wait 30']
    for r in range(3):
        S += ['qz_rhand "0.3 1.2 -0.05 30 0 0"', 'wait 14'] + sum([['qz_rhand "%.3f 1.2 -0.05 30 0 0"' % (0.3 - 1.0 * j / 5), 'wait 1'] for j in range(1, 6)], []) + ['wait 60']
    S += ['echo MARK after', 'wait 10', 'quit']
elif mode == 'rest':
    # one run, four rooms: SHIELDSAW's block and bash, FIRE AND LIGHT's next type, OFF THE FLOOR's hook on the monster,
    # REACH's punched barrel
    def lsweep(a, b, n=5, hand='qz_lhand'):
        out = ['%s "%.3f %.3f %.3f 30 0 0"' % ((hand,) + a), 'wait 14']
        for j in range(1, n + 1): out += ['%s "%.3f %.3f %.3f 30 0 0"' % (hand, a[0] + (b[0] - a[0]) * j / n, a[1] + (b[1] - a[1]) * j / n, a[2] + (b[2] - a[2]) * j / n), 'wait 1']
        return out + ['wait 14']
    y7, y10, y11, y9 = Y[7], Y[10], Y[11], Y[9]
    S += ['set rsqml_debug 1', 'echo MARK shield', 'warp -150 %d' % (y7 + 70), 'wait 60', 'set ssq_debug 1', 'warp -150 %d' % (y7 + 150), 'wait 100', 'qz_lhand "0 1.3 -0.4 30 -90 0"', 'wait 300',
          'echo MARK bash', 'warp -150 %d' % (y7 + 260 - 50), 'wait 20'] + ['qz_lhand "0 1.2 -0.1 30 -90 0"', 'wait 14'] + sum([['qz_lhand "0 1.2 %.3f 30 -90 0"' % (-0.1 - 0.65 * j / 5), 'wait 1'] for j in range(1, 6)], []) + ['wait 20']
    S += ['qz_lhand "-0.25 1.3 -0.3 30 0 0"', 'echo MARK fire', 'warp 0 %d' % (y10 + 70), 'wait 80', 'slot 9', 'wait 50', '+altattack', 'wait 4', '-altattack', 'wait 30']
    S += ['echo MARK floor', 'warp -90 %d' % (y11 + 70), 'wait 80', 'set rsqgr_debug 1', 'qz_rhand "0.2 1.3 -0.3 %s 0 0"' % os.environ.get('HP', '48'), 'wait 10', 'netevent rsqgr_fire', 'wait 160', 'qz_rhand "0.2 1.3 -0.3 30 0 0"']
    S += ['echo MARK reach', 'warp 0 %d' % (y9 + 70), 'wait 80', 'warp -200 %d' % (y9 + 140 - 44), 'wait 30'] + lsweep((0.2, 0.7, -0.1), (0.2, 0.7, -0.8), hand='qz_rhand') + ['wait 120']
    S += ['echo MARK after', 'wait 10', 'quit']
elif mode == 'shield':
    y7 = Y[7]
    S += ['set ssq_debug 1', 'echo MARK shield', 'warp -150 %d' % (y7 + 70), 'wait 60', 'warp -150 %d' % (y7 + 150), 'wait 100', 'qz_lhand "0 1.3 -0.4 30 -90 0"', 'wait 400',
          'echo MARK bash', 'warp -150 %d' % (y7 + 260 - 50), 'wait 20']
    for r in range(2):
        S += ['qz_lhand "0 1.2 -0.1 30 -90 0"', 'wait 14'] + sum([['qz_lhand "0 1.2 %.3f 30 -90 0"' % (-0.1 - 0.65 * j / 5), 'wait 1'] for j in range(1, 6)], []) + ['wait 20']
    S += ['echo MARK after', 'wait 10', 'quit']
elif mode == 'floor':
    y11 = Y[11]
    S += ['echo MARK floor', 'warp -90 %d' % (y11 + 70), 'wait 80', 'set rsqgr_debug 1']
    for hp in os.environ.get('HP', '39').split():
        S += ['echo MARK aim ' + hp, 'warp -90 %d' % (y11 + 70), 'wait 20', 'qz_rhand "0.2 1.3 -0.3 %s 0 0"' % hp, 'wait 10', 'netevent rsqgr_fire', 'wait 130']
    S += ['echo MARK after', 'wait 10', 'quit']
elif mode == 'swat':
    # SWAT A BULLET (RSQ Melee gloves.zs WorldHitscanPreFired): MONSTER TIERS' zombiemen shoot at you while the rig's
    # empty right hand sweeps across your chest, back and forth, at swat speed
    y14 = Y[14]
    S += ['echo MARK swat', 'set rsqml_debug 1', 'warp 0 %d' % (y14 + 70), 'wait 60', 'warp 0 %d' % (y14 + int(os.environ.get('SY', '250'))), 'wait 20']
    n = int(os.environ.get('SN', '6'))
    for r in range(int(os.environ.get('SR', '50'))):
        for j in list(range(n + 1)) + list(range(n - 1, 0, -1)):
            S += ['qz_rhand "%.3f 1.2 -0.45 30 0 0"' % (0.4 - 0.8 * j / n), 'wait 1']
    S += ['echo MARK after', 'wait 10', 'quit']
elif mode == 'back':
    # SWAT's bullets: the lock skipped by console, then the rig's fist sweeps across the chest through the count
    y6 = Y[6]
    S += ['echo MARK back', 'set rsqml_debug 1', 'warp 40 %d' % (y6 + 70), 'wait 60', 'warp 40 %d' % (y6 + 200), 'wait 20', 'netevent rsqct_class_core 6', 'wait 10']
    for r in range(28):
        for j in list(range(7)) + list(range(5, 0, -1)):
            S += ['qz_rhand "%.3f 1.2 -0.45 30 0 0"' % ((0.4 - 0.8 * j / 6) if not os.environ.get('STILL') else 0.4), 'wait 1']
    S += ['echo MARK after', 'wait 10', 'quit']
elif mode == 'dive':
    S += ['echo MARK slow', 'warp 0 %d' % (Y[12] + 70), 'wait 120', 'rsqsm_dodge', 'wait 60', 'echo MARK after', 'wait 10', 'quit']
elif mode == 'smoke':
    # SMOKE BREAK: Use at the chest pocket, Use at the lips, the off trigger with the Zippo at the tip, then the smoke
    y17 = Y[17]
    S += ['echo MARK smoke', 'set rsqtr_debug 1', 'warp 0 %d' % (y17 + 70), 'wait 120',
          'echo MARK pocket', 'qz_rhand "-0.21 1.27 0.05 30 0 0"', 'wait 15', '+use', 'wait 4', '-use', 'wait 40',
          'echo MARK lips', 'qz_rhand "0 1.47 -0.09 30 0 0"', 'wait 15', '+use', 'wait 4', '-use', 'wait 40']
    for q in os.environ.get('ZP', '0 1.50 -0.20;0 1.52 -0.14;0 1.48 -0.25;0.03 1.53 -0.18').split(';'):
        S += ['echo MARK zippo ' + q, 'qz_lhand "%s 30 0 0"' % q, 'wait 15', 'rig_key Shift down', 'wait 4', 'rig_key Shift up', 'wait 30']
    S += ['wait 260', 'echo MARK after', 'wait 10', 'quit']
elif mode == 'force':
    # THE FORCE: push (main alt fire), pull (off alt fire held, the off hand yanked back), grip (held still on it), jump
    y18 = Y[18]
    S += ['echo MARK force', 'set ubqs_debug 1', 'warp 0 %d' % (y18 + 70), 'wait 100', 'warp 0 %d' % (y18 + 190), 'wait 30', 'qz_rhand "0.2 1.3 -0.3 42 0 0"', 'qz_lhand "-0.2 1.3 -0.5 42 0 0"', 'wait 20',
          'echo MARK push', '+altattack', 'wait 6', '-altattack', 'wait 90',
          'echo MARK pull', 'rig_key Alt down', 'wait 6'] + sum([['qz_lhand "-0.2 1.3 %.3f 42 0 0"' % (-0.5 + 0.1 * j), 'wait 1'] for j in range(1, 5)], []) + ['wait 4', 'rig_key Alt up', 'wait 90',
          ] + sum([['echo MARK grip ' + q, 'qz_lhand "0 1.3 -0.5 %s 0 0"' % q, 'wait 20', 'rig_key Alt down', 'wait 40', 'rig_key Alt up', 'wait 90'] for q in os.environ.get('GP', '38 34 30 26').split()], []) + [
          'echo MARK jump', '+jump', 'wait 30', '-jump', 'wait 60', 'echo MARK after', 'wait 10', 'quit']
elif mode == 'saber':
    y8 = Y[8]
    S += ['echo MARK saber', 'warp -150 %d' % (y8 + 70), 'wait 100', 'warp -150 %d' % (y8 + 120), 'wait 20']
    for q in os.environ.get('BP', '0 1.2 -0.45 120 0 0;0 1.0 -0.45 120 0 0;0 1.2 -0.45 30 90 0;0.3 1.2 -0.45 30 90 0').split(';'):
        S += ['echo MARK blade ' + q, 'qz_rhand "%s"' % q, 'wait 190']
    S += ['echo MARK throw', 'qz_rhand "0.2 1.3 -0.2 42 0 0"', 'wait 10', '+attack', 'wait 10'] + sum([['qz_rhand "0.2 1.3 %.3f 42 0 0"' % (-0.2 - 0.12 * j), 'wait 1'] for j in range(1, 5)], []) + ['-attack', 'wait 100', 'echo MARK after', 'wait 10', 'quit']
elif mode == 'hands':
    # HANDS by real punches: the rig's right hand driven out and back at the teacher, as a headset's would be
    def punch(): return ['qz_rhand "0.2 1.3 -0.1 30 0 0"', 'wait 12'] + ['qz_rhand "0.2 1.3 %.3f 30 0 0"' % (-0.1 - 0.7 * i / 5) for i in range(1, 6) for _ in (0,)] 
    def sweep(a, b, n=5, hand='qz_rhand'):
        out = ['%s "%.3f %.3f %.3f 30 0 0"' % ((hand,) + a), 'wait 14']
        for j in range(1, n + 1): out += ['%s "%.3f %.3f %.3f 30 0 0"' % (hand, a[0] + (b[0] - a[0]) * j / n, a[1] + (b[1] - a[1]) * j / n, a[2] + (b[2] - a[2]) * j / n), 'wait 1']
        return out + ['wait 14']
    P = ['echo MARK jab'] + sweep((0.2, 1.3, -0.1), (0.2, 1.3, -0.8))
    P += ['echo MARK hook'] + sweep((0.6, 1.3, -0.35), (-0.1, 1.3, -0.8))
    P += ['echo MARK uppercut'] + sweep((0.15, 0.8, -0.35), (0.15, 1.5, -0.8))
    def both(y, z, pit): return ['qz_rhand "0.2 %.3f %.3f %s 0 0"' % (y, z, pit), 'qz_lhand "-0.2 %.3f %.3f %s 0 0"' % (y, z, pit)]
    Q = ['echo MARK pound'] + both(1.5, -0.3, 30) + ['wait 30']
    for j in range(1, 6): Q += both(1.5 - 0.9 * j / 5, -0.3, 30) + ['wait 1']
    Q += ['wait 40']
    for pit in os.environ.get('PITS', '-20 80').split():
        Q += ['echo MARK thrust ' + pit] + both(1.3, -0.15, pit) + ['wait 30']
        for j in range(1, 6): Q += both(1.3, -0.15 - 0.5 * j / 5, pit) + ['wait 1']
        Q += ['wait 40']
    S += ['echo MARK hands', 'warp 0 %d' % (Y[5] + 70), 'wait 100', 'set rsqml_debug 1', 'warp 0 %d' % (Y[5] + 250), 'wait 40'] + P + Q + ['wait 60', 'echo MARK after', 'wait 10', 'quit']
else:
    for k in ORDER:
        y = Y[k]
        S += ['echo MARK room %d' % k, 'warp %d %d' % (100, y + 70), 'wait 120']
        S += ['netevent rsqct_class_open %d' % k, 'wait 90']
    S += ['echo MARK exit', 'warp 0 %d' % (max(RJ[str(k)][0] + RJ[str(k)][1] for k in range(NRM)) + 16 + 100), 'wait 60', 'echo MARK after', 'wait 10', 'quit']
t = rig.run('class_' + mode, files, '; '.join(S), secs=600)
bad = [l for l in t.splitlines() if re.search(r'Script error|VM execution aborted|address zero|exception|Unknown (class|identifier|function|texture|flat)|Call to unknown|error:|could not continue|Fatal|warning', l, re.I)]
print('problems:', len(bad))
for l in bad[:40]: print('  ', l[:230])
for l in t.splitlines():
    if l.startswith('MARK') or 'RSQCT CLASS' in l: print(l[:200])

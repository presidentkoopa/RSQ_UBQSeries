"""TEST ONLY: the classes map on the rig. python3 run.py alone|series [shots]"""
import os, sys, re, glob
REPO = '/home/claude/presidentkoopa/rsq_ubqseries'
os.environ['WS_IWAD'] = '/home/claude/rigdata/freedoom2.wad'
os.environ['WS_RUNS'] = '/home/claude/rigdata/runs'
os.environ['WS_RIGBIN'] = '/tmp/rigbin_class'
os.environ['WS_PRESET'] = 'rsqct_layout_asked=490588885,rsqct_train_asked=1'
mode = sys.argv[1]; shots = len(sys.argv) > 2
os.environ['QZ_RES'] = '480' if shots else '80'
if shots:
    d = '/home/claude/rigdata/shots/' + mode; os.makedirs(d, exist_ok=True)
    for f in glob.glob(d + '/*'): os.remove(f)
    os.environ['QZ_DUMP_EVERY'] = sys.argv[2]; os.environ['QZ_DUMP_DIR'] = d
sys.path.insert(0, REPO + '/weaponsets/rigws')
import rig
CTL = '/home/claude/rigdata/RSQ_Controls.pk3'
names = ['VisualRewards', 'GlowInTheDark', 'Monsters', 'Score', 'Melee', 'DistanceGrab', 'Grenade', 'Grapple', 'SlowMo', 'TacticalRig']
files = ([REPO + '/pk3/RSQ_%s.pk3' % n for n in names] if mode == 'series' else []) + [CTL]
Y = [0, 400, 928, 1584, 2112, 2704, 3360]
S = ['wait 30', 'vr_control_scheme 0', 'set rsqct_training_debug 1', 'qz_hmd "0 1.6 0 0 0 0"', 'qz_rhand "0.25 1.3 -0.3 30 0 0"', 'qz_lhand "-0.25 1.3 -0.3 30 0 0"',
     'echo MARK map', 'map RSQCLASS', 'wait 80']
for k, y in enumerate(Y):
    S += ['echo MARK room %d' % k, 'warp %d %d' % (0 if k != 3 else -120, y + 70), 'wait 120']
    if k == 3: S += ['give YellowCard', 'wait 40']
    S += ['netevent rsqct_class_open %d' % k, 'wait 90']
S += ['echo MARK exit', 'warp 0 3990', 'wait 60', 'echo MARK after', 'wait 10', 'quit']
t = rig.run('class_' + mode, files, '; '.join(S), secs=600)
bad = [l for l in t.splitlines() if re.search(r'Script error|VM execution aborted|address zero|exception|Unknown (class|identifier|function|texture|flat)|Call to unknown|error:|could not continue|Fatal|warning', l, re.I)]
print('problems:', len(bad))
for l in bad[:40]: print('  ', l[:230])
for l in t.splitlines():
    if l.startswith('MARK') or 'RSQCT CLASS' in l: print(l[:200])

"""TEST ONLY: the Training Room on the rig.  python3 run.py alone|full [tag]"""
import os, sys, re, glob
os.environ.setdefault('WS_IWAD', '/mnt/user-data/uploads/DOOMWork/doom2.wad')
os.environ['WS_RUNS'] = '/home/claude/proof/training/runs'
os.environ.setdefault('QZ_RES', '80')
os.environ['WS_RIGBIN'] = '/tmp/rigbin_training'
sys.path.insert(0, '/home/claude/rsq_training/weaponsets/rigws')
import rig
HERE = '/home/claude/proof/training'
CTL = HERE + '/pk3/RSQ_Controls.pk3'
RH = 'qz_rhand "0.25 1.3 -0.3 30 0 0"'; LH = 'qz_lhand "-0.25 1.3 -0.3 30 0 0"'
SH = 'qz_rhand "0.18 1.50 0.08 30 0 0"'
def grip(): return [SH, 'wait 14', 'qz_rgrip 1', 'wait 6', 'qz_rgrip 0', 'wait 8', RH, 'wait 40']
os.environ['WS_PRESET'] = 'rsqct_layout_asked=1129514440'   # the first-launch question's menu would pause the game
mode = sys.argv[1]; tag = sys.argv[2] if len(sys.argv) > 2 else ''
SETUP = ['wait 30', 'vr_control_scheme 0', 'vr_secondary_button_mappings 0', 'set rsqct_training_debug 1', 'set rsqtr_messages 1',
         'qz_hmd "0 1.6 0 0 0 0"', RH, LH, 'echo MARK map', 'map RSQTRAIN', 'wait 60']
if mode == 'alone':
    files = [CTL]
    S = SETUP + ['echo MARK walk', 'qz_lstick "0 1"', 'wait 1400', 'qz_lstick "0 0"', 'wait 20', 'echo MARK end', 'quit']
else:
    os.environ['WS_PRESET'] = 'rsq_dual_start=0,rsqct_layout_asked=1129514440'
    files = ['/mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3', '/home/claude/proof/BD22_VoxelPack.pk3', '/home/claude/proof/new/BD22VR.pk3']
    files += [f for f in sorted(glob.glob('/home/claude/proof/new/RSQ_*.pk3')) if not f.endswith('RSQ_Controls.pk3') and 'GunBonsaiVR' not in f] + [CTL, HERE + '/pk3/trn_probe.pk3']
    S = SETUP[:-2] + ['set rsr_debug 1', 'set rsr_rig_pouch 0', 'set wr_debug 1', 'map RSQTRAIN', 'wait 60',
         'echo MARK b1', 'warp 0 784', 'wait 110'] + grip() + grip() + ['wait 30',
         'echo MARK walk1', 'qz_lstick "0 1"', 'wait 120', 'qz_lstick "0 0"',
         'echo MARK b2', 'warp 0 1168', 'qz_rhand "0.25 1.3 -0.3 0 0 0"', 'wait 100', 'set rsprobe_robot 2', 'set rsprobe_aim 1', 'wait 700',
         '+reload', 'wait 3', '-reload', 'wait 900', '+reload', 'wait 3', '-reload', 'wait 900', 'set rsprobe_aim 0', 'set rsprobe_robot 0', 'qzt_rhand ""', 'qzt_rtrigger -1', RH, 'wait 20',
         'echo MARK walk2', 'qz_lstick "0 1"', 'wait 150', 'qz_lstick "0 0"',
         'echo MARK b3', 'warp 224 1808', 'wait 15', 'warp 224 1872', 'wait 15', 'warp 0 1776', 'wait 110'] + grip() + grip() + ['wait 30',
         'echo MARK walk3', 'qz_lstick "0 1"', 'wait 120', 'qz_lstick "0 0"',
         'echo MARK b4', 'warp 0 2304', 'set wr_time 0', 'wait 110', 'set rsprobe_wheel 1', 'wait 2400', 'set rsprobe_wheel 0', 'qzt_rhand ""', RH, 'wait 20',
         'echo MARK walk4', 'warp 0 2500', 'qz_lstick "0 1"', 'wait 250', 'qz_lstick "0 0"', 'echo MARK end', 'wait 10', 'quit']
t = rig.run('trn_%s%s' % (mode, tag), files, '; '.join(S), secs=int(os.environ.get('SECS', '1200')))
bad = [l for l in t.splitlines() if re.search(r'Script error|VM execution aborted|Tried to read from address zero|exception|Unknown (class|identifier|function)|Call to unknown|error:|Execution could not continue|Fatal', l, re.I)]
print('problems:', len(bad))
for l in bad[:40]: print('  ', l[:240])
for l in t.splitlines():
    if l.startswith('MARK') or 'RSQCT TRAIN' in l: print(l[:220])

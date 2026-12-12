# proof/body: one engine run per build (Tactical Rig height + FnF flashlight lag). argv: old|new [name]
import os, sys
sys.path.insert(0, '/home/claude/rsq_ubqseries/weaponsets/rigws')
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ['WS_IWAD'] = '/mnt/user-data/uploads/DOOMWork/doom2.wad'
os.environ.setdefault('QZ_RES', '80')
os.environ['WS_RUNS'] = os.path.join(HERE, 'runs')
os.environ['WS_RIGBIN'] = '/tmp/rigbin_body'
os.environ['WS_PRESET'] = 'qz_hz=72'
import rig
build = sys.argv[1]; name = sys.argv[2] if len(sys.argv) > 2 else build
P = '/home/claude/proof/%s/' % build
files = [os.path.join(HERE, 'wide.wad'), P + 'RSQ_TacticalRig.pk3', P + 'RSQ_FnF.pk3', os.path.join(HERE, 'bp_probe.pk3')]
IDLE = ['qz_rhand "0.22 1.30 -0.35 30 0 0"', 'qz_lhand "-0.22 1.30 -0.35 30 0 0"']
S = ['wait 20', 'god', 'notarget', 'vr_control_scheme 0', 'crosshair 0', 'qz_hmd "0 1.62 0 0 0 0"'] + IDLE + \
    ['set rsqff_debug 1', 'wait 110', 'echo BPM auto162', 'netevent bp_tr', 'wait 2']
for e in ('1.62', '1.75', '1.85'):
    E = float(e)
    S += ['qz_hmd "0 %s 0 0 0 0"' % e, 'set rsqtr_eye_m 0', 'wait 45', 'echo BPM eye%s unmeasured' % e, 'netevent bp_tr', 'wait 2',
          'set rsqtr_eye_m %s' % e, 'wait 3', 'echo BPM eye%s measured' % e, 'netevent bp_tr', 'wait 2', 'set rsqtr_eye_m 0',
          'qz_rhand "0.18 %.3f 0.08 30 0 0"' % (E - 0.10), 'qz_lhand "-0.18 %.3f 0.08 30 0 0"' % (E - 0.10), 'wait 15',
          'echo BPM eye%s hands_at_readme_shoulders' % e, 'netevent bp_tr', 'wait 2'] + IDLE + ['wait 3']
# Rig Height / Rig Length at 1.75 (unmeasured)
S += ['qz_hmd "0 1.75 0 0 0 0"', 'wait 3']
for cv, v in (('rsqtr_rig_u', '0.30'), ('rsqtr_rig_u', '-0.30'), ('rsqtr_rig_u', '0'), ('rsqtr_rig_stretch', '1.2'), ('rsqtr_rig_stretch', '0.8'), ('rsqtr_rig_stretch', '1.0')):
    S += ['set %s %s' % (cv, v), 'wait 3', 'echo BPM eye1.75 %s=%s' % (cv, v), 'netevent bp_tr', 'wait 2']
# migration: cfgver 11 untouched (keeps Your Eyes), then cfgver 11 with the left shoulder's Up moved by hand (keeps Game View)
S += ['qz_hmd "0 1.62 0 0 0 0"', 'set rsqtr_cfgver 11', 'set rsqtr_anchor 1', 'map map01', 'wait 40', 'echo BPM mig_untouched', 'netevent bp_tr', 'wait 2',
      'set rsqtr_r4_u -0.15', 'set rsqtr_cfgver 11', 'set rsqtr_anchor 1', 'map map01', 'wait 40', 'echo BPM mig_placed', 'netevent bp_tr', 'wait 2',
      'set rsqtr_r4_u -0.10', 'set rsqtr_anchor 1', 'map map01', 'wait 30'] + IDLE + ['god', 'notarget', 'wait 5']
# FnF: stowed walk, then in hand and on: rest, walk, stop, strafe, stop, a fast pull, stop
for hz in ('72', '30'):
    S += ['qz_hz %s' % hz, 'wait 35', 'echo BPM ff%s stowed' % hz, 'netevent bp_log 1', 'wait 35', 'qz_lstick "0 1"', 'wait 70', 'qz_lstick "0 0"', 'wait 35', 'netevent bp_log 0', 'wait 2',
          'netevent rsqff_fl_take', 'wait 30', 'echo BPM ff%s held' % hz, 'netevent bp_log 1', 'wait 35', 'qz_lstick "0 1"', 'wait 70', 'qz_lstick "0 0"', 'wait 35',
          'qz_lstick "1 0"', 'wait 35', 'qz_lstick "0 0"', 'wait 35', 'netevent bp_push 25', 'wait 60', 'netevent bp_log 0', 'wait 2',
          'echo BPM ff%s end' % hz, 'netevent rsqff_fl_back', 'wait 20', 'map map01', 'wait 30'] + IDLE + ['god', 'notarget', 'wait 5']
S += ['echo BPM done', 'wait 5', 'quit']
t = rig.run(name, files, '; '.join(S), secs=int(os.environ.get('SECS', '900')))
print(name, 'BPM marks', t.count('BPM '), 'BP_TR', t.count('BP_TR'), 'BP_F', t.count('BP_F'))
import re
for l in t.splitlines():
    if re.search(r'Script error|VM execution aborted|exception|Unknown (class|identifier|function)|error:|Fatal|Rig Anchor|kept your', l, re.I): print('  ', l[:240])

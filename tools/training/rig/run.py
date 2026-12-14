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
mode = sys.argv[1]; tag = sys.argv[2] if len(sys.argv) > 2 else ''
# 2026-12-14: every booth (and the entrance) asks first; the console answers it: netevent rsqct_answer 1 YES, 2 NO, 3 REPEAT,
# 4 SKIP. Y: wait for the row to arm (35 tics), answer YES
Y = ['wait 40', 'netevent rsqct_answer 1', 'wait 5']
SETUP = ['wait 30', 'vr_control_scheme 0', 'vr_secondary_button_mappings 0', 'set rsqct_training_debug 1', 'set rsqtr_messages 1',
         'qz_hmd "0 1.6 0 0 0 0"', RH, LH, 'echo MARK map', 'map RSQTRAIN', 'wait 60']
if mode == 'alone':
    # Doom 2 + RSQ Controls only: booths 1-8 dark with their doors open; the first-load question asked once (not preset:
    # rsqct_train_asked is printed before and after); the side rooms visited; booths 9 and 10 (they need nothing) SKIPPED
    # on their plates, 10 after its coin called the Boss; the exit takes the player to MAP01
    os.environ['WS_PRESET'] = 'rsqct_layout_asked=1129514440,rsqct_train_asked=0'
    files = [CTL]
    S = ['wait 90', 'echo MARK asked', 'rsqct_train_asked', 'closemenu'] + SETUP[1:] + ['echo MARK repeat', 'wait 40', 'netevent rsqct_answer 3'] + Y + ['echo MARK walk', 'qz_lstick "0 1"', 'wait 900', 'qz_lstick "0 0"',
         'echo MARK hall', 'warp 0 2800', 'wait 20'] + sum([['warp %d 2900' % (368 + 192 * i), 'wait 30'] for i in range(7)], []) + [
         'warp -800 2800', 'wait 40',
         'echo MARK b9', 'warp 0 5472', 'wait 140', 'warp 224 5312', 'wait 60', 'warp 0 5472', 'wait 20',
         'echo MARK b10', 'warp 0 5968'] + Y + ['wait 180', 'warp 128 6064', 'wait 60', 'warp 0 5968', 'wait 20', 'netevent rsqct_answer 4', 'wait 60',
         'echo MARK exit', 'warp 0 6450', 'wait 80', 'echo MARK after', 'rsqct_train_asked', 'rsqct_train_best', 'wait 10', 'quit']
else:
    os.environ['WS_PRESET'] = 'rsq_dual_start=0,rsqct_layout_asked=1129514440,rsqct_train_asked=1'
    files = ['/mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3', '/home/claude/proof/BD22_VoxelPack.pk3', '/home/claude/proof/new/BD22VR.pk3']
    files += [f for f in sorted(glob.glob('/home/claude/proof/new/RSQ_*.pk3')) if not f.endswith('RSQ_Controls.pk3') and 'GunBonsaiVR' not in f] + [CTL, HERE + '/pk3/trn_probe.pk3']
    P1 = ['echo MARK b1', 'warp 0 784'] + Y + ['wait 160'] + grip() + grip() + ['wait 30', 'netevent rsqct_answer 2', 'wait 10',
         'echo MARK walk1', 'qz_lstick "0 1"', 'wait 120', 'qz_lstick "0 0"',
         'echo MARK b2', 'warp 0 1168', 'qz_rhand "0.25 1.3 -0.3 0 0 0"'] + Y + ['wait 60', 'set rsprobe_robot 2', 'set rsprobe_aim 1', 'wait 700',
         '+reload', 'wait 3', '-reload', 'wait 900', '+reload', 'wait 3', '-reload', 'wait 900', 'set rsprobe_aim 0', 'set rsprobe_robot 0', 'qzt_rhand ""', 'qzt_rtrigger -1', RH, 'wait 20',
         'echo MARK walk2', 'qz_lstick "0 1"', 'wait 150', 'qz_lstick "0 0"',
         'echo MARK b3', 'warp 0 1776'] + Y + ['wait 200', 'warp 224 1808', 'wait 15', 'warp 224 1872', 'wait 15', 'warp 0 1776', 'wait 20'] + grip() + grip() + ['wait 30',
         'echo MARK walk3', 'qz_lstick "0 1"', 'wait 120', 'qz_lstick "0 0"',
         'echo MARK b4', 'warp 0 2304', 'set wr_time 0'] + Y + ['wait 60', 'set rsprobe_wheel 1', 'wait 2400', 'set rsprobe_wheel 0', 'qzt_rhand ""', RH, 'wait 20']
    if 'p2only' in tag: P1 = sum([['warp 0 %d' % (528 + 528 * (k - 1) + 200), 'wait 40', 'netevent rsqct_answer 2', 'wait 30'] for k in range(1, 5)], [])
    sk = lambda k: ['warp 224 %d' % (3168 + 528 * (k - 5) + 32), 'wait 60', 'netevent rsqct_answer 2', 'wait 10']      # booth k's SKIP plate (passed: nothing); NO to its AGAIN?
    P2 = ['echo MARK hall', 'warp 0 2800', 'wait 20'] + sum([['warp %d 2900' % (368 + 192 * i), 'wait 40'] for i in range(7)], []) + [
         'warp -800 2800', 'wait 60',
         'echo MARK b5', 'warp 0 3360'] + Y + ['wait 60', 'warp -40 3474', 'wait 10', 'set rsprobe_btn 0']
    for kind in (0, 2, 3, 0, 2, 3):
        P2 += ['netevent trnp_swing 1 %d 550' % kind, 'wait 80']
    P2 += ['warp 0 3360', 'wait 10', 'set rsprobe_swat 1', 'wait 1200', 'set rsprobe_swat 0'] + sk(5) + [
         'echo MARK b6', 'warp 0 3888'] + Y + ['wait 60', 'set rsprobe_pull 1', 'wait 500', 'set rsprobe_pull 0', 'set qzt_lhand ""',
         'warp 96 3900', 'wait 10', 'set rsprobe_btn 3', 'netevent trnp_swing 1 0 450', 'wait 90', 'set rsprobe_btn 0', 'wait 120',
         # the walk-up grab: the off palm on a shelf barrel, the grip, then a throw north (the blast reaches the dummy)
         'warp 231 3895', 'wait 15', 'set qzt_lhand "-0.22 1.00 -0.45 0 0 0"', 'wait 5', 'set qzt_lgrip 1', 'wait 15',
         'set rsprobe_btn 2', 'netevent trnp_swing 1 1 500', 'wait 90', 'set rsprobe_btn 0', 'set qzt_lgrip -1', 'wait 150'] + sk(6) + [
         'echo MARK b7', 'warp 0 4416'] + Y + ['wait 200', 'use RSQGN_Grenade', 'wait 70']
    for i in range(2):
        P2 += ['netevent trnp_send:rsqgn_pin 0', 'wait 8', 'set rsprobe_btn 1', 'netevent trnp_swing 0 1 300', 'wait 200']
    P2 += ['set rsprobe_btn 0'] + sk(7) + ['use Rifle', 'wait 40',
         'echo MARK b8', 'warp 0 4944'] + Y + ['wait 200', 'set rsprobe_watch 1', 'wait 800', 'set rsprobe_watch 0', 'set qzt_lhand ""'] + sk(8) + [
         'echo MARK b9', 'warp 0 5472', 'use Rifle'] + Y + ['wait 60', 'set rsprobe_robot 2', 'set rsprobe_aim 1', 'wait 3000'] + sk(9) + [
         'echo MARK b10', 'warp 0 5968'] + Y + ['wait 300', 'warp 128 6064', 'wait 40', 'warp 0 5968', 'wait 2000'] + sk(10) + [
         'set rsprobe_aim 0', 'set rsprobe_robot 0', 'set qzt_rhand ""',
         'echo MARK exit', 'warp 0 6450', 'wait 80', 'echo MARK after', 'rsqct_train_best', 'wait 10', 'quit']
    if 'b56' in tag:
        # booths 5 and 6 only (2026-12-12): the rest SKIPPED on their plates. The punches until all three kinds are in,
        # then the swat from straight south of the turret (the off fist on its line); then the pull and the walk-up throw
        P1 = sum([['warp 0 %d' % (528 + 528 * (k - 1) + 200), 'wait 40', 'netevent rsqct_answer 2', 'wait 30'] for k in range(1, 5)], [])
        P2 = ['echo MARK b5', 'warp 0 3360'] + Y + ['wait 60', 'warp -40 3474', 'wait 10', 'set rsprobe_btn 0', 'set rsprobe_punch 1',
              'wait 1300', 'set rsprobe_punch 0', 'echo MARK swat', 'warp 103 3360', 'wait 10', 'set rsprobe_swat 1', 'wait 1500',
              'set rsprobe_swat 0'] + sk(5) + [
              'echo MARK b6', 'warp 0 3888'] + Y + ['wait 60', 'set rsprobe_pull 1', 'wait 500', 'set rsprobe_pull 0', 'set qzt_lhand ""',
              'warp 231 3895', 'wait 15', 'set qzt_lhand "-0.22 1.00 -0.45 0 0 0"', 'wait 5', 'set qzt_lgrip 1', 'wait 15',
              'set rsprobe_btn 2', 'netevent trnp_swing 1 1 500', 'wait 90', 'set rsprobe_btn 0', 'set qzt_lgrip -1', 'wait 150',
              'warp 231 3960', 'wait 15', 'set qzt_lhand "-0.22 1.00 -0.45 0 0 0"', 'wait 5', 'set qzt_lgrip 1', 'wait 15',
              'set rsprobe_btn 2', 'netevent trnp_swing 1 1 500', 'wait 90', 'set rsprobe_btn 0', 'set qzt_lgrip -1', 'wait 150'] + sk(6) + [
              'echo MARK end', 'rsqct_train_best', 'wait 10', 'quit']
    S = SETUP[:-2] + ['set rsr_debug 1', 'set rsr_rig_pouch 0', 'set wr_debug 1', 'set rsq_mon_bdtier_debug 1', 'map RSQTRAIN', 'wait 60'] + Y + P1 + P2
t = rig.run('trn_%s%s' % (mode, tag), files, '; '.join(S), secs=int(os.environ.get('SECS', '1800')))
bad = [l for l in t.splitlines() if re.search(r'Script error|VM execution aborted|Tried to read from address zero|exception|Unknown (class|identifier|function)|Call to unknown|error:|Execution could not continue|Fatal', l, re.I)]
print('problems:', len(bad))
for l in bad[:40]: print('  ', l[:240])
for l in t.splitlines():
    if l.startswith('MARK') or 'RSQCT TRAIN' in l or l.startswith('TRNP t') and ('swing' in l or 'pull' in l or 'swat' in l or 'watch' in l or 'missile' in l) or 'rsqct_train' in l: print(l[:220])

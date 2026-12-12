# TEST ONLY (proof/stairs): one engine launch per build. Stairs of 16 (MAP01) and 8 (MAP02), walked up and down with
# both hands still, at qz_hz 72 then 30, once per thrower: disc, saber, grenade, flare, dgrab (Body Shield past posts).
# usage: flock -x /home/claude/rig.lock python3 stairs_session.py OLD|NEW
import os, sys, re
B = sys.argv[1]
H = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, '/home/claude/rsq_ubqseries/weaponsets/rigws')
os.environ['WS_IWAD'] = '/mnt/user-data/uploads/DOOMWork/doom2.wad'
os.environ['WS_RUNS'] = os.path.join(H, 'runs'); os.environ['QZ_RES'] = '80'
os.environ['WS_RIGBIN'] = '/tmp/rigbin_stairs'; os.environ['WS_PRESET'] = 'qz_hz=72'
import rig
PK = '/home/claude/proof/%s/' % B.lower()
files = [PK + p for p in ('RSQ_ShieldSaw.pk3', 'RSQ_Saber.pk3', 'RSQ_Grenade.pk3', 'RSQ_FnF.pk3', 'RSQ_DistanceGrab.pk3')] + \
        [H + '/build/stp_stairs.wad', H + '/build/tpr_probe.pk3', H + '/build/stp_probe.pk3']
READY_R = 'qz_rhand "0.22 1.30 -0.25 30 0 0"'; READY_L = 'qz_lhand "-0.22 1.30 -0.25 30 0 0"'
AWAY_R = 'qz_rhand "0.40 1.00 0.05 0 0 0"'; AWAY_L = 'qz_lhand "-0.40 1.00 0.05 0 0 0"'
WALK = 460
def walk(pulse=None, n=WALK):
    s = ['qz_lstick "0 1"']
    if pulse == 'dgrel': s += (['netevent stp_barrel 18 12', 'wait 2', 'qz_lgrip 1', 'wait 11', 'qz_lgrip 0', 'wait 2'] * (n // 15))
    elif pulse: s += ([pulse + ' 1', 'wait 8', pulse + ' 0', 'wait 2'] * (n // 10))
    else: s += ['wait %d' % n]
    return s + ['qz_lstick "0 0"']
CLEAN = ['take UBQS_Saber 999', 'take SSQ_ShieldSaw 999', 'take RSQGN_Grenade 999', 'take RSQGN_Ammo 999', 'take RSQFF_Ammo 999', 'give Pistol', 'use Pistol', 'wait 10']
def seg(name, mp, setup, pulse=None, after=(), n=WALK):
    s = ['echo SEG %s' % name, 'map %s' % mp, 'wait 30', 'god', 'notarget', 'vr_control_scheme 0', 'crosshair 0', 'qz_hmd "0 1.6 0 20 0 0"',
         READY_R, READY_L, 'qz_lstick "0 0"', 'qz_rstick "0 0"', 'qz_rtrigger 0', 'qz_ltrigger 0', 'qz_rgrip 0', 'qz_lgrip 0', 'wait 5'] + CLEAN
    s += setup + ['netevent stp_begin:%s' % name] + walk(pulse, n) + ['netevent stp_end', 'wait 3'] + list(after) + ['qz_rtrigger 0', 'qz_ltrigger 0', 'qz_lgrip 0', 'wait 5']
    return s
S = ['wait 20', 'set ssq_debug 1', 'set ubqs_diag 1', 'set rsqgn_debug 1', 'set rsqff_debug 1', 'set rsqdg_debug 1']
for hz in (72, 30):
    S += ['qz_hz %d' % hz, 'wait 5']
    for mp, st in (('map01', 16), ('map02', 8)):
        t = '%d_s%d' % (hz, st)
        S += seg('dgrab_' + t, mp, [AWAY_R, 'qz_lhand "-0.45 1.30 -0.25 30 0 0"', 'wait 3', 'netevent stp_dummies', 'netevent stp_barrel 18 12', 'wait 6',
                                     'qz_lgrip 1', 'wait 40'], n=900)
        S += seg('dgrel_' + t, mp, [AWAY_R, 'qz_lhand "-0.45 1.30 -0.25 30 0 0"', 'wait 10'], pulse='dgrel')
        S += seg('disc_' + t, mp, ['give SSQ_ShieldSaw', 'wait 5', 'netevent tpr_ensure:ssq-draw:SSQ_ShieldSaw 1', 'wait 40'])
        S += seg('saber_' + t, mp, [AWAY_L, 'give UBQS_Saber', 'wait 2', 'use UBQS_Saber', 'wait 70'], pulse='qz_rtrigger')
        S += seg('grenade_' + t, mp, [AWAY_L, 'give RSQGN_Grenade', 'give RSQGN_Ammo 8', 'wait 2', 'use RSQGN_Grenade', 'wait 70',
                                       'netevent tpr_send:rsqgn_pin 0', 'wait 6', 'qz_rtrigger 1', 'wait 6'])
        S += seg('flare_' + t, mp, [AWAY_R, 'give RSQFF_Ammo 30', 'wait 5', 'netevent tpr_send:rsqff_take', 'wait 12',
                                     'netevent tpr_send:rsqff_light 0', 'wait 12'], pulse='qz_ltrigger')
S += ['echo STP_END', 'wait 5', 'quit']
t = rig.run('stairs_' + B, files, '; '.join(S), secs=int(os.environ.get('SECS', '1800')))
print('ok' if 'STP_END' in t else 'NO END')
import subprocess; subprocess.run([sys.executable, os.path.join(H, 'parse.py'), os.path.join(H, 'runs', 'stairs_' + B + '.log')])

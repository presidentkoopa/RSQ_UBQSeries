# proof/combat: one engine run. argv: name old|new A|C
#   A: BD + Optimization + ShieldSaw + Melee + Score: S2 swat, S1 shield (Optimization on), S3 FindTargets, S4a grind, S5 crit
#   C: BD + ShieldSaw + DistanceGrab + Score (no Optimization, no Melee): S6 DG throw, S7 shield control
import os, sys, re
sys.path.insert(0, '/home/claude/rsq_ubqseries/weaponsets/rigws')
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ['WS_IWAD'] = '/mnt/user-data/uploads/DOOMWork/doom2.wad'
os.environ.setdefault('QZ_RES', '80')
os.environ['WS_RUNS'] = os.path.join(HERE, 'runs')
os.environ.setdefault('WS_RIGBIN', '/tmp/rigbin_combat')
os.environ['WS_PRESET'] = 'qz_hz=60,rs_score_crit_random_chance=1.0'
import rig
name, build, kind = sys.argv[1], sys.argv[2], sys.argv[3]
D = '/home/claude/proof/%s/' % build
BD = '/mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3'
B = os.path.join(HERE, 'build')
if kind == 'A': mods = ['RSQ_Optimization.pk3', 'RSQ_ShieldSaw.pk3', 'RSQ_Melee.pk3', 'RSQ_Score.pk3']
elif kind == 'D': mods = ['RSQ_ShieldSaw.pk3', 'RSQ_Score.pk3']
else: mods = ['RSQ_ShieldSaw.pk3', 'RSQ_DistanceGrab.pk3', 'RSQ_Score.pk3']
files = [BD, B + '/arena.wad'] + [D + m for m in mods] + [B + '/tpr_probe.pk3', B + '/prbc_probe.pk3']

PRE = ['wait 30', 'god', 'vr_control_scheme 0', 'crosshair 0', 'qz_hmd "0 1.6 0 0 0 0"',
       'qz_rhand "0.22 1.30 -0.25 30 0 0"', 'qz_lhand "-0.22 1.30 -0.25 30 0 0"', 'qz_lstick "0 0"', 'qz_rstick "0 0"',
       'set ssq_debug 1', 'netevent tpr_home 0 0', 'wait 5']
SHOOTERS = lambda d: ['netevent prbc_spawn:VanillaZombieMan %d 0 0' % d, 'netevent prbc_spawn:VanillaZombieMan %d 40 0' % d,
                      'netevent prbc_spawn:VanillaShotgunguy %d -40 0' % d]
DRAW = ['netevent prbc_hand 1 28 30', 'wait 10', 'give SSQ_ShieldSaw', 'wait 5', 'netevent tpr_ensure:ssq-draw:SSQ_ShieldSaw 1', 'wait 100']
SHIELD = lambda tag: DRAW + ['echo MARK %s' % tag, 'netevent prbc_phase 1'] + SHOOTERS(128) + ['wait 1050', 'netevent prbc_phase 0', 'netevent prbc_clear', 'wait 10']
if kind == 'A':
    S = PRE + [
        # S2 the swat: the right hand a fist, held at the shots' line, moving only after an original is fired
        'give Melee_Attacks', 'wait 2', 'use Melee_Attacks', 'wait 40', 'netevent prbc_hand 2 20 30', 'wait 40',
        'set rsqml_debug 1', 'echo MARK S2', 'netevent prbc_phase 2'] + SHOOTERS(320) + ['wait 1050', 'netevent prbc_phase 0', 'set rsqml_debug 0', 'netevent prbc_clear', 'netevent prbc_hand 0', 'wait 10'] \
        + SHIELD('S1') + [
        # S3 FindTargets: a crowd behind, nothing in the off hand's cone; 10 s idle, 10 s with the off trigger held
        'netevent prbc_crowd 300', 'wait 20', 'echo MARK S3BASE', 'netevent prbc_phase 3', 'wait 350', 'netevent prbc_phase 0',
        'qz_ltrigger 1', 'wait 10', 'echo MARK S3REV', 'netevent prbc_phase 3', 'wait 350', 'netevent prbc_phase 0', 'qz_ltrigger 0',
        'netevent prbc_clear', 'wait 10',
        # S4a the grind and the bash: a FRIENDLY and a hostile zombie standing on the plate
        'echo MARK S4A', 'netevent prbc_spawn:ZombieMan 50 -14 2', 'netevent prbc_spawn:ZombieMan 50 14 1', 'wait 5', 'netevent prbc_phase 4',
        'qz_ltrigger 1', 'wait 140', 'qz_ltrigger 0', 'wait 20', 'netevent prbc_shove', 'wait 40', 'netevent prbc_shove', 'wait 40', 'netevent prbc_shove', 'wait 40',
        'netevent prbc_phase 0', 'netevent prbc_clear', 'netevent prbc_hand 0', 'wait 10',
        # S5 crit stun: crits at 100 %, 10 s of minigun into a pinned Cyberdemon
        'give MiniGun', 'give ammo', 'wait 2', 'use MiniGun', 'wait 70', 'netevent prbc_cyber:Cyberdemon 512', 'wait 20', 'set rs_score_debug 1',
        'echo MARK S5', 'netevent prbc_phase 5', '+attack', 'wait 350', '-attack', 'netevent prbc_phase 0', 'set rs_score_debug 0', 'netevent prbc_clear',
        'echo MARK END', 'wait 5', 'quit']
elif kind == 'D':
    # D (follow-up): shoves with the plate face-first at a FRIENDLY / a hostile / nobody; then the crit stun timeline
    REDRAW = ['netevent tpr_ensure:ssq-draw:SSQ_ShieldSaw 1', 'wait 60']
    SHOVES = (REDRAW + ['netevent prbc_shove', 'wait 50']) * 3
    S = PRE + ['netevent prbc_hand 3 28 30', 'wait 10', 'give SSQ_ShieldSaw', 'wait 5', 'netevent tpr_ensure:ssq-draw:SSQ_ShieldSaw 1', 'wait 120'] + [
        'echo MARK D_ALLY', 'netevent prbc_spawn:ZombieMan 50 0 2', 'wait 5', 'netevent prbc_phase 4'] + SHOVES + ['netevent prbc_phase 0', 'netevent prbc_clear', 'wait 10',
        'echo MARK D_HOSTILE', 'netevent prbc_spawn:ZombieMan 50 0 1', 'wait 5', 'netevent prbc_phase 4'] + SHOVES + ['netevent prbc_phase 0', 'netevent prbc_clear', 'wait 10',
        'echo MARK D_NOBODY', 'netevent prbc_phase 4'] + SHOVES + ['netevent prbc_phase 0', 'echo MARK D_ENDSHOVE'] + REDRAW + ['netevent prbc_hand 0', 'wait 10',
        'give MiniGun', 'give ammo', 'wait 2', 'use MiniGun', 'wait 70', 'netevent prbc_cyber:Cyberdemon 512', 'wait 20', 'set rs_score_debug 1',
        'echo MARK S5', 'netevent prbc_phase 5', '+attack', 'wait 350', '-attack', 'netevent prbc_phase 0', 'set rs_score_debug 0', 'netevent prbc_clear',
        'echo MARK END', 'wait 5', 'quit']
else:
    THROW = ['netevent tpr_spawn 18 7', 'wait 6', 'netevent tpr_go 550 0 0', 'wait 150']
    S = PRE + ['set rsqdg_debug 1', 'set rsqdg_throw_explode 0', 'set rsqdg_throw_min 1', 'set tpr_hand 1', 'set tpr_btn 2', 'set tpr_cls "barrel"',
               'set tpr_spawncls ExplosiveBarrel', 'wait 5',
               'echo MARK S6F', 'netevent prbc_spawn:ZombieMan 70 8 2', 'wait 3', 'netevent prbc_phase 6'] + THROW + ['netevent prbc_phase 0', 'netevent prbc_clear', 'netevent tpr_clear', 'wait 5',
               'echo MARK S6H', 'netevent prbc_spawn:ZombieMan 70 8 1', 'wait 3', 'netevent prbc_phase 6'] + THROW + ['netevent prbc_phase 0', 'netevent prbc_clear', 'netevent tpr_clear', 'wait 5'] \
        + SHIELD('S7') + ['echo MARK END', 'wait 5', 'quit']
t = rig.run(name, files, '; '.join(S), secs=int(os.environ.get('SECS', '1500')))
bad = [l for l in t.splitlines() if re.search(r'Script error|VM execution aborted|Tried to read from address zero|exception|Unknown (class|identifier|function)|Call to unknown|Execution could not continue|Fatal', l, re.I)]
print(name, 'marks:', re.findall(r'^MARK (\S+)', t, re.M)); print('problems:', len(bad))
for l in bad[:30]: print('  ', l[:220])
for l in t.splitlines():
    if l.startswith('PRB SUM') or l.startswith('PRB CYBER') or l.startswith('PRB HAND'): print(l)

# Perf proof: one launch per build, all scenarios between echo marks. argv: old|new runname
import os, sys, re, glob
sys.path.insert(0, '/home/claude/rsq_ubqseries/weaponsets/rigws')
os.environ.update(WS_IWAD='/mnt/user-data/uploads/DOOMWork/doom2.wad', WS_RUNS='/home/claude/proof/perf/runs', QZ_RES='80',
                  WS_RIGBIN='/tmp/rigbin_perf', WS_PRESET='qz_hz=60,rsqsm_adrenaline=0,rsqct_layout_asked=1129514440')
import rig
build, name = sys.argv[1], sys.argv[2]
pk3s = sorted(p for p in glob.glob('/home/claude/proof/%s/RSQ_*.pk3' % build) if 'GunBonsaiVR' not in p)
files = ['/mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3'] + pk3s + ['/home/claude/proof/perf/perf_probe3.pk3']
S = ['wait 60', 'closemenu', 'wait 5', 'god', 'vr_control_scheme 0', 'qz_hmd "0 1.6 0 0 0 0"', 'qz_rhand "0.22 1.30 -0.25 30 0 0"', 'qz_lhand "-0.22 1.30 -0.25 30 0 0"',
     'give all', 'wait 20',
     'echo MARK idle', 'netevent perf_seg:0_idle_map01', 'wait 175',
     # 1. big fight: 80 BD monsters in a ring, god, fire 20 s while turning
     'echo MARK fight', 'netevent perf_spawn 80 1', 'wait 35', 'netevent perf_seg:1_fight', '+attack', 'qz_rstick "0.35 0"', 'wait 700', 'qz_rstick "0 0"', '-attack',
     # 2. World Tier change in that fight (the hitch = max), then back down, then a no-change control
     'echo MARK tier', 'netevent perf_end', 'netevent perf_spawn 120 6', 'wait 70', 'netevent perf_who', 'netevent perf_seg:2a_tier_1to3', 'rsq_mon_worldtier 3', 'wait 140',
     'netevent perf_seg:2b_tier_3to1', 'rsq_mon_worldtier 1', 'wait 140',
     'netevent perf_seg:2c_no_change_control', 'wait 140',
     # 3. long slow motion (held, endless: rsm_on with Adrenaline off), walking and new waves coming into range
     'echo MARK slowmo', 'netevent perf_end', 'netevent rsm_on', 'wait 20', 'netevent rsm_state', 'netevent perf_seg:3_slowmo', '+attack', 'qz_lstick "0 1"', 'wait 300',
     'netevent perf_spawn 20 2', 'wait 300', 'netevent perf_spawn 20 3', 'qz_lstick "0 -1"', 'wait 300', 'netevent perf_spawn 20 4', 'qz_lstick "0 0"', 'wait 300', '-attack',
     'netevent perf_end', 'netevent rsm_state', 'netevent rsm_off', 'wait 70',
     # 4. ShieldSaw drawn, off trigger held (rev) near a fresh crowd
     'echo MARK saw', 'notarget', 'kill monsters', 'wait 70', 'netevent perf_spawn 40 5', 'give SSQ_ShieldSaw', 'wait 5', 'netevent ssq-draw', 'wait 70', 'netevent perf_who',
     'netevent perf_seg:4a_saw_drawn_idle', 'wait 280', 'netevent perf_seg:4b_saw_rev', 'qz_ltrigger 1', 'wait 350', 'netevent perf_who', 'wait 350', 'qz_ltrigger 0', 'netevent perf_end', 'wait 10',
     # 5. Glow In The Dark on MAP02 (nukage) + 60 Graveyard stones
     'echo MARK map02', 'map map02', 'wait 70', 'kill monsters', 'wait 70', 'netevent perf_seg:5a_map02_gitd', 'wait 350', 'netevent perf_stones 60', 'wait 70',
     'netevent perf_seg:5b_map02_gitd_stones', 'wait 350', 'qz_lstick "0 1"', 'wait 175', 'qz_lstick "0 0"', 'qz_rstick "0.5 0"', 'wait 175', 'qz_rstick "0 0"',
     'netevent perf_end', 'wait 10', 'echo MARK end', 'wait 5', 'quit']
t = rig.run(name, files, '; '.join(S), secs=int(os.environ.get('SECS', '2400')))
L = t.splitlines()
for l in L:
    if l.startswith('PERF') and not l.startswith('PERFTIC') and not l.startswith('PERFSPIKE') or l.startswith('MARK') or l.startswith('slow motion'): print(l)
bad = [l for l in L if re.search(r'Script error|VM execution aborted|Tried to read from address zero|exception|Unknown (class|identifier|function)|Call to unknown|error:|Execution could not continue|Fatal', l, re.I)]
print('problems:', len(bad)); [print('  ', l[:220]) for l in bad[:30]]

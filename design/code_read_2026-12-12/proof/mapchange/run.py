# Map-change proofs: one batched rig run per build. run.py <old|new> [name]
import os, sys, re
sys.path.insert(0, '/home/claude/rsq_ubqseries/weaponsets/rigws')
os.environ['WS_IWAD'] = '/mnt/user-data/uploads/DOOMWork/doom2.wad'
os.environ.setdefault('QZ_RES', '80')
os.environ['WS_RUNS'] = '/home/claude/proof/mapchange/runs'
os.environ['WS_RIGBIN'] = '/tmp/rigbin_mapchange'
os.environ['WS_PRESET'] = 'qz_hz=60,sv_cheats=1'
os.environ['QZ_SNDLOG'] = '1'
import rig
build = sys.argv[1]; name = sys.argv[2] if len(sys.argv) > 2 else 'mc_' + build
D = '/home/claude/proof/' + build
pk3s = ['/mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3'] + [D + '/RSQ_' + m + '.pk3' for m in ('Melee', 'Saber', 'Miniboss', 'Monsters')] \
     + ['/home/claude/proof/mapchange/mcp_probe.pk3']
REST = 'qz_rhand "0.10 1.30 -0.15 30 0 0"'
def punch():
    s = [REST, 'wait 8']
    for k in range(1, 6):
        s += ['qz_rhand "0.10 1.30 %.3f 30 0 0"' % (-0.15 - 0.1 * k), 'wait 1']
    s += ['wait 6', REST, 'wait 10']
    return s
def punch_noret():
    s = []
    for k in range(1, 6):
        s += ['qz_rhand "0.10 1.30 %.3f 30 0 0"' % (-0.15 - 0.1 * k), 'wait 1']
    return s
def push():
    return ['+altattack', 'wait 4', '-altattack', 'wait 10']
WAIT = int(os.environ.get('MC_WAIT', '2000'))
S = ['wait 20', 'sv_cheats 1', 'vr_control_scheme 0', 'qz_hmd "0 1.6 0 0 0 0"', REST, 'qz_lhand "-0.22 1.30 -0.25 30 0 0"',
     'kill monsters', 'rsqml_debug 1', 'rsqmb_debug 1', 'ubqs_diag 0', 'echo MARK start', 'netevent mcp_status',
     'wait %d' % WAIT, 'kill monsters', 'echo MARK map01_late',
     # saber Force Push late on MAP01
     'give UBQS_Saber', 'use UBQS_Saber', 'wait 45', 'netevent mcp_status', 'echo MARK push1'] + push() + ['netevent mcp_status',
     # glove up, comeback, target, ignite, then a punch that lands and the exit at once (the hand still disarmed)
     'netevent mcp_glove', 'wait 45', REST, 'wait 8',
     'echo MARK comeback', 'netevent rsqmb_comeback', 'wait 1', 'netevent mcp_status',
     'netevent mcp_target 40', 'wait 3', 'echo MARK ignite', 'netevent mcp_ignite', 'wait 2', 'echo MARK punch1'] + punch_noret() + [
     'netevent mcp_status', 'echo MARK exit', 'netevent mcp_exit', 'wait 3', REST,
     # MAP02, first ~100 tics
     'kill monsters', 'echo MARK map02', 'netevent mcp_target 40', 'wait 3', 'echo MARK punch2'] + punch() + ['netevent mcp_status', 'netevent mcp_untarget',
     'use UBQS_Saber', 'wait 45', 'netevent mcp_status', 'echo MARK push2', 'netevent mcp_target 120', 'wait 2'] + push() + ['netevent mcp_status', 'netevent mcp_untarget',
     'wait 120', 'netevent mcp_status', 'echo MARK end', 'wait 5', 'quit']
t = rig.run(name, pk3s, '; '.join(S), secs=int(os.environ.get('SECS', '1200')))
bad = [l for l in t.splitlines() if re.search(r'Script error|VM execution aborted|Tried to read from address zero|exception|Unknown (class|identifier|function)|Call to unknown|error:|Execution could not continue|Fatal', l, re.I)]
print(name, 'marks:', [l.split()[1] for l in t.splitlines() if l.startswith('MARK')]); print('problems:', len(bad))
for l in bad[:40]: print('  ', l[:220])

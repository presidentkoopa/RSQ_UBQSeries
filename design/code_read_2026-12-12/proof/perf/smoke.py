import os, sys
sys.path.insert(0, '/home/claude/rsq_ubqseries/weaponsets/rigws')
os.environ.update(WS_IWAD='/mnt/user-data/uploads/DOOMWork/doom2.wad', WS_RUNS='/home/claude/proof/perf/runs', QZ_RES='80', WS_RIGBIN='/tmp/rigbin_perf', WS_PRESET='qz_hz=60')
import rig
S = ['wait 30', 'god', 'netevent perf_seg:idle', 'wait 70', 'netevent perf_spawn 10 1', 'netevent perf_seg:ten', 'wait 70', 'netevent perf_end', 'quit']
t = rig.run('smoke', ['/mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3', '/home/claude/proof/perf/perf_probe.pk3'], '; '.join(S), secs=300)
print('\n'.join(l for l in t.splitlines() if 'PERF' in l or 'rror' in l or 'Script' in l)[:4000])

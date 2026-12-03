#!/bin/bash
# TEST ONLY: the lifetimes of BD's TinyBurningPiece family vs ours, 2000 each per side
cd /home/claude/tests/fxproof
for v in 0 1; do
python3 - "$v" <<'PY'
import os, sys
sys.path.insert(0, '/home/claude/presidentkoopa/rsq_ubqseries/tools/rig')
os.environ.update(dict(RSQ_GAMEDATA='/home/claude/gamedata', B22_NOPROBE='1', B22_PK3='/home/claude/tests/bd_new2.pk3', QZ_RES='120'))
import rig
v = sys.argv[1]
s = 'r_maxparticles 65535; rsqgo_fx_combat %s; god; notarget; wait 20; netevent pf_go; wait 2500; quit' % v
rc, t = rig.run('pf_life_%s' % v, s, 3000, ('/home/claude/tests/p3/all.pk3', '/home/claude/tests/fxproof/rigfx.wad', '/home/claude/tests/fxproof/fxproof_life.pk3'))
os.replace(os.path.join(rig.OUT, 'pf_life_%s.log' % v), '/home/claude/tests/fxproof/work/pf_life_%s.log' % v)
print('rc', rc, 'PF END' in t)
PY
done

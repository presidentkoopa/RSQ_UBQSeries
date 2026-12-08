"""RIG: frames of the hand reload, desktop (rsr_test_offdraw draws the off hand's layers where the scripted off hand is).
handview.py <gun> [robot kind] -> /home/claude/vp_tests/hand/<gun>/*.png"""
import sys, os, glob, shutil
sys.path.insert(0, '/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
from PIL import Image
c = sys.argv[1]; robot = sys.argv[2] if len(sys.argv) > 2 else '2'
d = '/home/claude/vp_tests/hand/%s' % c
shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
os.environ.update(QZ_RES='480', QZ_DUMP_EVERY='4', QZ_DUMP_DIR=d)
s = ('set rsr_debug 1; set rsr_reload 1; set rsr_test_offdraw 1; god; notarget; qz_rhand "0.25 1.3 -0.3 0 0 0"; wait 40; give %s; wait 2; use %s; '
     'wait 50; give ammo; netevent probe_empty 0; wait 2; set rsprobe_robot %s; +reload; wait 4; -reload; wait 260; quit') % (c, c, robot)
rig.run('vp_hand', ['/home/claude/repos/RSQ_UBQSeries/weaponsets/VanillaPlus/out/VanillaPlus_0.1.pk3', '/home/claude/vp_tests/robot.pk3'], s, 200)
for f in sorted(glob.glob(d + '/*.ppm')): Image.open(f).save(f[:-4] + '.png'); os.remove(f)
print(len(glob.glob(d + '/*.png')), 'frames in', d)

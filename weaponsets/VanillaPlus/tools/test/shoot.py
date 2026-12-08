"""render held guns on the QZD rig: shoot.py <tag> <pk3,...> <class,...>  -> /home/claude/vp_tests/shots/<tag>/<class>.png"""
import sys, os, glob, shutil
sys.path.insert(0, '/home/claude/repos/RSQ_UBQSeries/weaponsets/rigws'); import rig
from PIL import Image
tag, pk3s, classes = sys.argv[1], sys.argv[2].split(','), sys.argv[3].split(',')
pose = os.environ.get('POSE', '0.0 1.68 -0.40 20 -70 0')
out = '/home/claude/vp_tests/shots/' + tag; shutil.rmtree(out, ignore_errors=True); os.makedirs(out)
for c in classes:
    d = out + '/raw_' + c; os.makedirs(d)
    os.environ.update(QZ_RES='480', QZ_DUMP_EVERY='30', QZ_DUMP_DIR=d)
    t = rig.run('shot_%s_%s' % (tag, c), pk3s, 'wait 100; god; notarget; screenblocks 12; crosshair 0; qz_rhand "%s"; give ammo; give %s; wait 2; use %s; wait 170; quit' % (pose, c, c), 400)
    fr = sorted(glob.glob(d + '/*.ppm'))
    if fr: Image.open(fr[-1]).save('%s/%s.png' % (out, c))
    for f_ in fr: os.remove(f_)
    errs = [l[:160] for l in t.splitlines() if not l.startswith('GL_') and ('rror' in l or 'Unknown' in l or 'not found' in l.lower())]
    print(c, len(fr), 'frames', errs[:8])

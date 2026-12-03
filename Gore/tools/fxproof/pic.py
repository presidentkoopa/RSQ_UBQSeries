"""TEST ONLY: one picture of pfpic lines (argv[2] file) with rsqgo_fx_combat 0 and 1, side by side -> shots/<tag>.png
usage: pic.py <tag> <picfile> [wait tics]"""
import os, sys, glob, shutil, zipfile
sys.path.insert(0, '/home/claude/presidentkoopa/rsq_ubqseries/tools/rig')
from PIL import Image
tag, pf = sys.argv[1], sys.argv[2]
wt = int(sys.argv[3]) if len(sys.argv) > 3 else 10
HERE = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(HERE, 'shots'); os.makedirs(out, exist_ok=True)
pk = os.path.join(HERE, 'fxpic.pk3')
with zipfile.ZipFile(pk, 'w') as z:
    z.write(os.path.join(HERE, 'zscript.txt'), 'zscript.txt')
    z.write(os.path.join(HERE, 'MAPINFO.txt'), 'MAPINFO.txt')
    z.write(pf, 'pfpic.txt')
imgs = []
for v in os.environ.get('PICV', '0,1').split(','):
    d = '/tmp/pfpic_%s_%s' % (tag, v)
    shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    os.environ.update(dict(QZ_RES='480', QZ_DUMP_EVERY='4', QZ_DUMP_DIR=d, B22_NOPROBE='1',
                           RSQ_GAMEDATA='/home/claude/gamedata', B22_PK3='/home/claude/tests/bd_new2.pk3'))
    import rig
    want = wt - 1                       # the tic the pause should land on (the console's wait drifts a tic sometimes)
    for attempt in range(5):
        shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
        s = 'rsqgo_fx_combat %s; god; notarget; wait 30; netevent pf_pic; wait %d; pause; wait 30; quit' % (v, wt)
        rc, t = rig.run('pfpic_%s_%s' % (tag, v), s, 300, ('/home/claude/tests/p3/all.pk3', os.path.join(HERE, 'rigfx.wad'), pk))
        fr = sorted(glob.glob(d + '/*.ppm'))
        pt = [l for l in t.split('\n') if l.startswith('PF PICT')]
        if pt and pt[-1].split()[-1] == str(want):
            break
    print(v, len(fr), 'last tic seen before the pause:', pt[-1:] )
    imgs.append(Image.open(fr[-2]).convert('RGB'))
    shutil.rmtree(d, ignore_errors=True)
w, h = imgs[0].size
sheet = Image.new('RGB', (w * 2 + 8, h), (255, 255, 255))
sheet.paste(imgs[0], (0, 0)); sheet.paste(imgs[1], (w + 8, 0))
p = os.path.join(out, '%s.png' % tag); sheet.save(p)
from PIL import ImageChops
diff = ImageChops.difference(imgs[0], imgs[1]); bb = diff.getbbox()
print(p, 'diff bbox', bb, 'max', max(diff.getextrema(), key=lambda e: e[1]))

# TEST ONLY: build RSQ_Controls.pk3 from the worktree into ./pk3 (never into a repo's pk3/), and the probe.
import sys, os, zipfile, shutil
sys.path.insert(0, '/home/claude/rsq_training/tools')
import build_all
out = '/home/claude/proof/training/pk3'; os.makedirs(out, exist_ok=True)
build_all.OUT = out
build_all.build('Controls')
z = zipfile.ZipFile(out + '/trn_probe.pk3', 'w')
for d, _, fs in os.walk('probe'):
    for f in fs:
        full = os.path.join(d, f); z.write(full, os.path.relpath(full, 'probe'))
z.close(); print('probe built')

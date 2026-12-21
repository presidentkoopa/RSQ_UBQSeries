# packdiff.py <old pk3 or folder of pk3s> <new pk3 or folder>: what differs between two packs, by file and CRC (rebuild lane, 2026-12-21;
# the structure lane's own packdiff.py never reached GitHub). Prints only, and returns 1 when anything differs.
import sys, zipfile, os
def crcs(p): return {i.filename: i.CRC for i in zipfile.ZipFile(p).infolist() if not i.is_dir()}
def one(a, b):
    x, y = crcs(a), crcs(b); gone = sorted(set(x) - set(y)); new = sorted(set(y) - set(x)); ch = sorted(k for k in x if k in y and x[k] != y[k])
    print('%-46s %6d files  changed %d  new %d  gone %d' % (os.path.basename(b), len(y), len(ch), len(new), len(gone)))
    for t, l in (('changed', ch), ('new', new), ('gone', gone)):
        for k in l[:int(os.environ.get('MAX', 40))]: print('   %s %s' % (t, k))
        if len(l) > int(os.environ.get('MAX', 40)): print('   ... %d more %s' % (len(l) - int(os.environ.get('MAX', 40)), t))
    return bool(gone or new or ch)
a, b = sys.argv[1:3]; bad = False
if os.path.isdir(b):
    for f in sorted(os.listdir(b)):
        if f.lower().endswith(('.pk3', '.zip')):
            if os.path.exists(os.path.join(a, f)): bad |= one(os.path.join(a, f), os.path.join(b, f))
            else: print('only in new:', f); bad = True
else: bad = one(a, b)
sys.exit(1 if bad else 0)

# into_pack.py <pack with the avatar in it> <out.pk3> <avatar file>...
# Puts this folder's version of the named avatar files into a weapons pack that already carries the avatar (RSQ_VanillaDoomGuns
# guns/with_avatar.py made it), so a body change can be worn without building the weapons again. Root .txt lumps are named .rsqav in
# such a pack; the marine the pack starts as (rsqav_body in CVARINFO) is kept. Every other file is copied as it is.
import os, sys, re, zipfile
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
def inside(n): return n[:-4] + '.rsqav' if '/' not in n and n.lower().endswith('.txt') else n
def main(src, out, names):
    z = zipfile.ZipFile(src); have = {i.filename for i in z.infolist()}; new = {}
    for n in names:
        d = open(os.path.join(HERE, n), 'rb').read(); m = inside(n)
        assert m in have or '--new' in sys.argv, '%s is not in this pack (a file that is new in the avatar: say --new)' % m
        assert 'zscript/rsqav/handler.zs' in have, 'this is not a pack with the avatar in it'
        if n == 'CVARINFO.txt':
            was = re.search(rb'rsqav_body\s*=\s*(\d+);', z.read(m)); now = re.search(rb'rsqav_body\s*=\s*(\d+);', d); assert was and now
            d = d[:now.start(1)] + was.group(1) + d[now.end(1):]
        new[m] = d
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as o:
        for i in z.infolist():
            if i.is_dir(): continue
            d = new.pop(i.filename, None)
            if d is None: d = z.read(i)
            o.writestr(i.filename, d, zipfile.ZIP_STORED if i.compress_type == zipfile.ZIP_STORED else zipfile.ZIP_DEFLATED)
        for m, d in new.items(): o.writestr(m, d)
    # (what the pack did not have)
    print(out, 'changed:', ', '.join(inside(n) for n in names))
if __name__ == '__main__': main(sys.argv[1], sys.argv[2], [a for a in sys.argv[3:] if a != '--new'])

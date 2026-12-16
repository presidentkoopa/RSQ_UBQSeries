"""A set folder's PACK_FILES.txt as a pk3 (.md3 in LZMA, the rest deflated, as the sets' build.py pack()).
usage: python3 pack.py <set folder> <out.pk3>"""
import os, sys, zipfile
root, out = sys.argv[1], sys.argv[2]
L = [x for x in open(os.path.join(root, 'PACK_FILES.txt')).read().split('\n') if x]
miss = [x for x in L if not os.path.isfile(os.path.join(root, x))]
assert not miss, miss[:5]
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for rel in sorted(L):
        z.write(os.path.join(root, rel), rel, compress_type=zipfile.ZIP_LZMA if rel.lower().endswith('.md3') else zipfile.ZIP_DEFLATED)
print(out, len(L), 'files', os.path.getsize(out) // 1024, 'KB')

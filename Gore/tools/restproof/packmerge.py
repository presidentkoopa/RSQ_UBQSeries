import zipfile,sys
# later packs win by path, as the engine's file system does
out=sys.argv[1]; S={}
for p in sys.argv[2:]:
    z=zipfile.ZipFile(p)
    for i in z.infolist():
        if not i.is_dir(): S[i.filename.replace('\\','/').lower()]=(z,i)
with zipfile.ZipFile(out,'w',zipfile.ZIP_STORED) as o:
    for k,(z,i) in S.items(): o.writestr(i.filename.replace('\\','/'),z.read(i))
print(len(S))

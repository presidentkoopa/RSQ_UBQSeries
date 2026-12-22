import zipfile,sys
# a zip whose files all sit in one folder, without that folder, as the engine reads it
z=zipfile.ZipFile(sys.argv[1]); N=[i for i in z.infolist() if not i.is_dir()]
t={i.filename.split('/')[0] for i in N}; assert len(t)==1
with zipfile.ZipFile(sys.argv[2],'w',zipfile.ZIP_STORED) as o:
    for i in N: o.writestr(i.filename.split('/',1)[1],z.read(i))

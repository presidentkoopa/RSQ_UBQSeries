import zipfile,oxipng,sys,os,io,time
from PIL import Image, ImageChops
Image.MAX_IMAGE_PIXELS=None
s=zipfile.ZipFile(sys.argv[1]); o=zipfile.ZipFile(sys.argv[2],'w',zipfile.ZIP_DEFLATED,compresslevel=9); g=0; t=time.time()
for i in sorted(s.infolist(),key=lambda i:-i.file_size if i.filename.endswith('.png') else 0):
    if i.is_dir(): continue
    d=s.read(i)
    if i.filename.endswith('.png') and len(d)>1500000 and g<18e6 and time.time()-t<480:
        e=oxipng.optimize_from_memory(d,level=2,strip=oxipng.StripChunks.none())
        if len(e)<len(d):
            a,b=Image.open(io.BytesIO(d)),Image.open(io.BytesIO(e)); assert a.convert('RGBA').tobytes()==b.convert('RGBA').tobytes(); g+=len(d)-len(e); d=e
    o.writestr(i.filename,d)
o.close(); print('saved MB',g/1048576,'size MiB',os.path.getsize(sys.argv[2])/1048576,'n',len(zipfile.ZipFile(sys.argv[2]).namelist()))

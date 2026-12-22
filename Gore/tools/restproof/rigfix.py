"""rigfix.py <pack> <out.pk3> <path>=<from>=><to> ...: a small pk3 of the pack's own files with lines changed, for the rig only"""
import zipfile,sys
z=zipfile.ZipFile(sys.argv[1]); names={i.replace('\\','/').lower():i for i in z.namelist()}
ch={}
for a in sys.argv[3:]:
    p,r=a.split('=',1); f,t=r.split('=>',1); n=names[p.lower()]
    b=ch.get(n) or z.read(n).decode('latin-1'); assert f in b,(p,f); ch[n]=b.replace(f,t)
with zipfile.ZipFile(sys.argv[2],'w',zipfile.ZIP_DEFLATED) as o:
    for n,b in ch.items(): o.writestr(n.replace('\\','/'),b.encode('latin-1'))

"""Every model and skin file a MODELDEF lump names exists in the pack.
usage: python3 -I models.py <unpacked pk3 or set folder>"""
import re,sys,os,glob
root=sys.argv[1]
have=set()
for dp,dn,fn in os.walk(root):
    for f in fn: have.add(os.path.relpath(os.path.join(dp,f),root).replace('\\','/').lower())
miss={}
for lump in sorted(glob.glob(root+'/MODELDEF*')):
    path='';cls=''
    for i,l in enumerate(open(lump,errors='replace'),1):
        l=l.split('//')[0]
        m=re.match(r'\s*Model\s+(\S+)\s*$',l)
        if m: cls=m.group(1)
        m=re.search(r'Path\s+"([^"]+)"',l)
        if m: path=m.group(1).strip('/')
        m=re.search(r'^\s*(Model|Skin|SurfaceSkin)\s+[\d\s]+"([^"]+)"',l)
        if m:
            f=(path+'/'+m.group(2)).lower()
            if f not in have and m.group(2).lower() not in have:
                miss.setdefault((os.path.basename(lump),cls,f),[]).append(i)
for k,v in sorted(miss.items()): print(k,v[:3])
print("missing",len(miss))

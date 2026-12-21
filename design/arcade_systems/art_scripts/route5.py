import sys,re,zipfile,json,struct
sys.path.insert(0,'/home/claude/presidentkoopa/rsq_ubqseries/tools/mapview');import mapview as mv
U='/mnt/user-data/uploads/'
F={'COMPENDIUM':'Compendium_MegaWAD_SuperMix_MAINFILE-v1.pk3','RAMP 2022':'RAMP2022-BUILD-737.pk3','VALIANT':'Valiant_VaccinatedEdition.wad','UNFAMILIAR':'Unfamiliar_Ultimate_Edition.pk3','EDAY':'EDAY_VANILLA_.pk3'}
T={}
for s,f in F.items():
    txt=''
    if f.endswith('wad'):
        d=open(U+f,'rb').read();n,o=struct.unpack_from('<II',d,4)
        for i in range(n):
            p,z=struct.unpack_from('<II',d,o+16*i);nm=d[o+16*i+8:o+16*i+16].split(b'\0')[0]
            if nm in(b'MAPINFO',b'UMAPINFO',b'ZMAPINFO',b'DEHACKED'): txt+=d[p:p+z].decode('latin1')
        for a,b in re.findall(r'HUSTR_(\d+)\s*=\s*(.*)',txt): T[s,'MAP%02d'%int(a)]=re.sub(r'(?i)^(level|map)\s*\d+\s*:\s*','',b).strip()
    else:
        z=zipfile.ZipFile(U+f);la=''
        for i in z.namelist():
            b=i.split('/')[-1].lower()
            if 'mapinfo' in b: txt+=z.read(i).decode('latin1')
            if b.startswith('language'): la+=z.read(i).decode('latin1')
        if s=='EDAY':
            import io
            for w in ('edaymaps.wad',):
                try:
                    d=z.read(w)
                    n,o=struct.unpack_from('<II',d,4)
                except Exception: pass
        L=dict((a.upper(),b) for a,b in re.findall(r'(?im)^\s*(\w+)\s*=\s*"([^"]*)"',la))
        for m,k in re.findall(r'(?im)^\s*map\s+(\w+)\s+lookup\s+"?\$?(\w+)"?',txt): T[s,m.upper()]=L.get(k.upper(),'')
        for m,k in re.findall(r'(?im)^\s*map\s+(\w+)\s+lookup\s+"([^"$]* [^"]*)"',txt): T[s,m.upper()]=k
    for m,k in re.findall(r'(?im)^\s*map\s+(\w+)\s+"([^"]+)"',txt): T.setdefault((s,m.upper()),k)
    for m,k in re.findall(r'(?is)\bmap\s+(\w+)\s*\{[^}]*?levelname\s*=\s*"([^"]+)"',txt): T.setdefault((s,m.upper()),k)
    print(s,sum(k[0]==s for k in T),[v for k,v in T.items() if k[0]==s][:4])
lib=json.load(open('/tmp/ca/lib.json'))
for m in lib: m['title']=re.sub(r'\\c(\[[^\]]*\]|.)','',T.get((m['set'],m['map'].upper()),'')).upper()
C=[m for m in lib if m['title'] and m['k'] and not any('jump' in k for k in m['k']) and 18<=m['mon'] and 200<m['nl']<16000 and len(m['title'])<=24 and not m['title'].startswith('$')]
import collections;print(collections.Counter(m['set'] for m in C));import random;r=random.Random(21);sets=list(F);out=[];used=set()
T5=[(60,900)]
want=[[5],[6,11],[7,13,22],[8,17,30,44],[10,20,36,60,110]]
order=['VALIANT','COMPENDIUM','UNFAMILIAR','RAMP 2022','EDAY','COMPENDIUM','EDAY','VALIANT','RAMP 2022','COMPENDIUM','UNFAMILIAR','COMPENDIUM','RAMP 2022','EDAY','VALIANT']
i=0
for st in want:
    row=[]
    for h in st:
        s=order[i];i+=1;c=[m for m in C if m['set']==s and (s,m['map']) not in used];c.sort(key=lambda m:abs(m['hp']-h*1000));m=c[0];used.add((s,m['map']));row.append(dict(m))
    row.sort(key=lambda m:m['hp']);out.append(row)
need={(m['set'],m['map']) for r_ in out for m in r_};geo={}
for s,f in F.items():
    for n,l in mv.load_source(U+f):
        if (s,n) in need:
            m=mv.parse_map(l);V=m.verts
            geo[s,n]=[[V[x['v1']],V[x['v2']],x['back'] in(65535,-1)] for x in m.lines if x['v1']<len(V) and x['v2']<len(V)]
for r_ in out:
    for m in r_: m['lines']=geo[m['set'],m['map']]
json.dump(out,open('/tmp/ca/route5.json','w'))
for r_ in out: print([(m['set'],m['map'],m['title'],m['mon'],m['hp']) for m in r_])
json.dump(lib,open('/tmp/ca/lib.json','w'));print('titled',sum(bool(m['title']) for m in lib))

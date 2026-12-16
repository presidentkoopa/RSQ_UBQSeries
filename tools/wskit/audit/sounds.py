"""Every sound a pack names, through its SNDINFO lumps (alphabetical, later wins), to a file in the pack.
usage: python3 -I sounds.py <unpacked pk3 or set folder>
Prints: definitions whose file is missing, $random members nobody defines, names the code plays that no SNDINFO defines.
Block comments in SNDINFO are not understood: a commented-out block shows up as missing. A base mod's own SNDINFO is not read:
names it defines show as undefined (run it on the base mod's lumps and the pack's together for a pack with a parent)."""
import re,sys,os,glob
root=sys.argv[1]
files={}
for dp,dn,fn in os.walk(root):
    if any(x in dp for x in ('/tools','/src','/out','/.git','rigtest')): continue
    for f in fn:
        p=os.path.relpath(os.path.join(dp,f),root).replace('\\','/')
        files[p.lower()]=os.path.join(dp,f)
noext={}
base8={}
for p in files:
    noext.setdefault(os.path.splitext(p)[0],[]).append(p)
    if p.startswith('sounds/'):
        base8.setdefault(os.path.splitext(os.path.basename(p))[0][:8],[]).append(p)
defs={}  # name->(target,lump,line)
rand={}
alias={}
order=sorted(glob.glob(root+'/SNDINFO*'),key=lambda s:s.lower())
dups=[]
for lump in order:
    for i,l in enumerate(open(lump,errors='replace'),1):
        l=l.split('//')[0].strip()
        if not l: continue
        t=l.replace('"',' ').split() if False else re.findall(r'"[^"]*"|\S+',l)
        t=[x.strip('"') for x in t]
        if t[0].lower()=='$random':
            m=re.search(r'\{(.*)\}',l); rand[t[1].lower()]=([x.strip('"').lower() for x in re.findall(r'"[^"]*"|\S+',m.group(1))] if m else [],os.path.basename(lump),i)
        elif t[0].lower()=='$alias': alias[t[1].lower()]=(t[2].lower(),os.path.basename(lump),i)
        elif t[0].startswith('$'): continue
        elif len(t)>=2:
            n=t[0].lower()
            if n in defs and defs[n][0].lower()!=t[1].lower(): dups.append((n,defs[n],(t[1],os.path.basename(lump),i)))
            defs[n]=(t[1],os.path.basename(lump),i)
def resolve(t):
    t=t.lower().lstrip('/')
    if t in files: return files[t]
    if t in noext: return files[noext[t][0]]
    if '/' not in t and t[:8] in base8 and len(t)<=8: return files[base8[t][0]]
    return None
print("lumps",[os.path.basename(x) for x in order])
print("defs",len(defs),"random",len(rand),"alias",len(alias))
bad=[]
for n,(t,l,i) in sorted(defs.items()):
    r=resolve(t)
    if not r: bad.append((n,t,l,i,'NOFILE'))
    else:
        sz=os.path.getsize(r)
        if sz<300: bad.append((n,t,l,i,'TINY %d'%sz))
print("== defined but file missing/tiny:",len(bad))
for b in bad: print("  ",b)
known=set(defs)|set(rand)|set(alias)
print("== random members undefined")
for n,(m,l,i) in rand.items():
    for x in m:
        if x not in known: print("  ",n,'->',x,l,i)
for n,(m,l,i) in alias.items():
    if m not in known: print("  alias",n,'->',m,l,i)
print("== dup redefinitions",len(dups))
for d in dups: print("  ",d)
# references
refs={}
pat=re.compile(r'"([A-Za-z0-9_\-]+(?:/[A-Za-z0-9_\-\.]+)+)"')
kw=re.compile(r'(A_StartSound|A_PlaySound|S_StartSound|S_Sound|A_StopSound|StartSound|Sound\s*\(|AttackSound|SeeSound|DeathSound|PainSound|ActiveSound|BounceSound|UseSound|PickupSound|UpSound|ReadySound|CrushPainSound|WallBounceSound|Sound\b|snd|Snd)')
for p,full in files.items():
    if not (p.endswith('.zs') or p.split('.')[0] in ('decaldef','surfaces','animdefs','rsqgcoff','rsqtrfit','mapinfo','modeldef')): continue
    for i,l in enumerate(open(full,errors='replace'),1):
        c=l.split('//')[0]
        for m in pat.finditer(c):
            s=m.group(1).lower()
            if s.endswith(('.zs','.png','.md3','.ogg','.wav','.txt','.kvx','.lmp')) or s.startswith(('zscript/','models/','graphics/','sprites/','sounds/','voxels/','textures/')): continue
            refs.setdefault(s,[]).append((p,i,bool(kw.search(c))))
        for m in re.finditer(r'(?:A_StartSound|A_PlaySound|S_StartSound|S_Sound|AttackSound|SeeSound|DeathSound|PainSound|ActiveSound|BounceSound|UseSound|PickupSound|UpSound|ReadySound)\s*\(?\s*"([^"/]+)"',c):
            refs.setdefault(m.group(1).lower(),[]).append((p,i,True))
und={s:v for s,v in refs.items() if s not in known}
print("refs",len(refs),"undefined",len(und))
for s,v in sorted(und.items()):
    k=[x for x in v if x[2]]
    print("  %-40s %s %d refs  e.g. %s:%d"%(s,'SND' if k else 'str',len(v),v[0][0],v[0][1]))

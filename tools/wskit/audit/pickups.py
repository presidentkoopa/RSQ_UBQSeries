"""How each pickup is drawn: sprite, voxel (and its VOXELDEF scale) or a 3D model (and its MODELDEF scale).
usage: python3 -I pickups.py <unpacked pk3>
A first pass: it reads ZScript classes only, takes each class's first Spawn frame, and does not see pickups a handler
draws itself (Vanilla+'s RSVP_FloorGun)."""
import os,re,sys,glob,struct
root=sys.argv[1]
zs=''
for dp,dn,fn in os.walk(root):
    for f in fn:
        if f.lower().endswith(('.zs','.txt','.dec')) and 'zscript' in dp.lower(): zs+='\n'+open(os.path.join(dp,f),errors='replace').read()
# classes with parent and Spawn sprite
cls={}
for m in re.finditer(r'(?m)^class\s+(\w+)\s*:\s*(\w+)[^\n{]*\n?\{',zs):
    name,par=m.group(1),m.group(2); nx=re.search(r'(?m)^(class|mixin|struct|extend)\s',zs[m.end():]); body=zs[m.end():m.end()+(nx.start() if nx else 20000)]
    sp=re.search(r'Spawn:\s*(?://[^\n]*)?\n?\s*"?([\w#]{4})"?\s+"?(\w)',body)
    cls[name]=(par,sp.group(1).upper()+sp.group(2).upper() if sp else None)
def isa(c,base,depth=0):
    while c in cls and depth<12:
        if cls[c][0] in base: return cls[c][0]
        c=cls[c][0]; depth+=1
    return None
vox={}
for vf in glob.glob(root+'/[Vv][Oo][Xx][Ee][Ll][Dd][Ee][Ff]*'):
    t=open(vf,errors='replace').read()
    for m in re.finditer(r'((?:\w{4,6}\s*,\s*)*\w{4,6})\s*=\s*"([^"]+)"\s*\{([^}]*)\}',t):
        sc=re.search(r'scale\s*=\s*([\d.]+)',m.group(3),re.I)
        for s in re.split(r'\s*,\s*',m.group(1)): vox[s.upper()[:5]]=(m.group(2),float(sc.group(1)) if sc else 1.0)
kv={os.path.splitext(f)[0].upper()[:5] for dp,dn,fn in os.walk(root) for f in fn if f.lower().endswith('.kvx')}
mdl={}
for mf in glob.glob(root+'/MODELDEF*'):
    t=open(mf,errors='replace').read()
    for m in re.finditer(r'(?im)^Model\s+(\w+)\s*\{(.*?)^\}',t,re.S):
        b=m.group(2); sc=re.search(r'Scale\s+([-\d.]+)',b); fr=set(x.upper() for x in re.findall(r'FrameIndex\s+"?(\w{4})"?\s+"?(\w)"?',b) and [a+c for a,c in re.findall(r'FrameIndex\s+"?(\w{4})"?\s+"?(\w)"?',b)])
        mdl.setdefault(m.group(1),[]).append((fr,sc.group(1) if sc else '1', re.search(r'Model\s+0\s+"([^"]+)"',b).group(1) if re.search(r'Model\s+0\s+"([^"]+)"',b) else '?'))
rows=[]
for c,(par,sp) in sorted(cls.items()):
    kind=isa(c,{'Weapon','Ammo','BasicArmorPickup','BasicArmorBonus','Health','CustomInventory','Inventory','PowerupGiver','BackpackItem','Backpack'}) or (par if par in ('Weapon','Ammo') else None)
    if not kind or not sp or sp.startswith('TNT1'): continue
    how='sprite'; extra=''
    if sp in vox or sp in kv: how='voxel'; extra='%s x%.2f'%vox[sp] if sp in vox else 'kvx by name'
    for fr,sc,m0 in mdl.get(c,[]):
        if sp in fr: how='3D model'; extra='%s scale %s'%(m0,sc)
    rows.append((kind,c,sp,how,extra))
import collections
print(os.path.basename(root), collections.Counter(r[3] for r in rows))
for r in rows:
    if r[0] in ('Weapon','Ammo','BasicArmorPickup','BasicArmorBonus','Health','BackpackItem','Backpack') or r[3]!='sprite': print('  %-16s %-34s %-6s %-9s %s'%r)

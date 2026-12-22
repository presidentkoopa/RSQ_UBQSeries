import sys,struct,collections,json,re,zipfile,math
sys.path.insert(0,'/home/claude/presidentkoopa/rsq_ubqseries/tools/mapview');import mapview as mv
U='/mnt/user-data/uploads/';HP={3004:20,9:30,65:70,3001:60,3002:150,58:150,3006:100,3005:400,71:400,69:500,3003:1000,66:300,67:600,68:500,64:700,16:4000,7:3000,84:50}
F=[('COMPENDIUM','Compendium_MegaWAD_SuperMix_MAINFILE-v1.pk3'),('RAMP 2022','RAMP2022-BUILD-737.pk3'),('VALIANT','Valiant_VaccinatedEdition.wad'),('UNFAMILIAR','Unfamiliar_Ultimate_Edition.pk3'),('EDAY','EDAY_VANILLA_.pk3')]
out=[];bad=[]
def script(b,src):
    k=set()
    if src and re.search(rb'(?i)\b(Exit_Normal|Exit_Secret|Teleport_EndGame)\b',src):k.add('acs-exit')
    if src and re.search(rb'(?i)\b(Teleport_NewMap|ChangeLevel)\b',src):k.add('acs-jump')
    if b[:4] in(b'ACSe',b'ACS\0') and not src:
        c=b[:4]==b'ACSe'
        for sp,n in((243,'acs-exit'),(244,'acs-exit'),(75,'acs-exit'),(74,'acs-jump')):
            for op in range(4,14):
                p=bytes([op,sp]) if c else struct.pack('<ii',op,sp)
                if p in b:k.add(n+'?')
    return k
for sn,f in F:
    for name,l in mv.load_source(U+f):
        try: m=mv.parse_map(l)
        except Exception as e: bad.append((sn,name,repr(e)[:80]));continue
        fm=m.fmt;num=fm=='doom'
        E={11,51,52,124,197,198} if num else {243,244,75};J=set() if num else {74}
        S={11,51};Wk={52,124}
        k=set();ex=[]
        for x in m.lines:
            if x['special'] in E or x['special'] in J:
                t=('S' if x['special'] in S else 'W' if x['special'] in Wk else 'G') if num else x['trig'][0]
                k.add({'S':'switch','W':'walk','G':'gun'}.get(t,'other')+('-jump' if x['special'] in J else ''));ex.append(x)
        A=collections.Counter();ns=len(m.sectors);sides=m.sides
        def sec(i): return sides[i] if 0<=i<len(sides) else -1
        for x in m.lines:
            if x['v1']>=len(m.verts) or x['v2']>=len(m.verts): continue
            a,b=m.verts[x['v1']],m.verts[x['v2']]
            for sd,sg in((x['front'],1),(x['back'],-1)):
                s=sec(sd)
                if s>=0:A[s]+=-sg*(a[0]*b[1]-b[0]*a[1])/2
        cl=[]
        for x in ex:
            if x['special'] in(51,124,198,244): continue
            a,b=m.verts[x['v1']],m.verts[x['v2']];p=((a[0]+b[0])/2,(a[1]+b[1])/2)
            for c in cl:
                if any((p[0]-q[0])**2+(p[1]-q[1])**2<256**2 for q in c): c.append(p);break
            else: cl.append([p])
        size=[abs(A[sec(x['front'])])**.5 for x in ex if sec(x['front'])>=0]
        sc=script(l.get('BEHAVIOR',b''),l.get('SCRIPTS',b''))
        th=[t for t in m.things if (4 in t['skills']) and not t['mp_only'] and t['type'] in HP]
        boss={t['type'] for t in m.things}
        out.append(dict(set=sn,map=name,fmt=fm,k=sorted(k),acs=sorted(sc),spots=len(cl),room=min(size) if size else None,kill=any(s.get('special')==11 for s in m.sectors) if num else False,brain=88 in boss,big=bool(boss&{7,16,3003}),secret=any(x['special'] in(51,124,198,244) for x in m.lines),mon=len(th),hp=sum(HP[t['type']] for t in th),nl=len(m.lines)))
json.dump(out,open('/tmp/ca/lib.json','w'));print(len(out),'bad',bad[:8],len(bad))

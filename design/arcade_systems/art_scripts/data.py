import sys,struct,re,json,collections
sys.path.insert(0,'/home/claude/presidentkoopa/rsq_ubqseries/tools/mapview')
import mapview as mv
W='/home/claude/presidentkoopa/rsq_ubqseries/WADs/'
HP={3004:20,9:30,65:70,3001:60,3002:150,58:150,3006:100,3005:400,71:400,69:500,3003:1000,66:300,67:600,68:500,64:700,16:4000,7:3000,84:50}
SETS=[('NO END IN SIGHT','TUD_NoEndInSight_'),('THE WAY ID DID','TUD_TheWay_id_DoIt_Episode_123'),('THE WAY ID DID E4','TUD_TheWay_id_DoIt_Episode4'),('THE WAY ID DID II','TheWay_id_DoIt_DOOM2'),('MAPS OF CHAOS','MapsOfChaos_OVERKILL')]
def motif(tx):
    k=collections.Counter()
    for t,n in tx.items():
        t=t.upper()
        if re.match(r'(COMP|TEK|STAR|SUPPORT|SILVER|LITE|SPACE|FLOOR|SHAWN|BIGDOOR|PIPE|CEIL|METAL$|STEP|DOOR|GRAY|CEMENT|TLITE)',t):k['TECH']+=n
        elif re.match(r'(FIRE|SKIN|SP_|MARBLE|MARB|GST|SKS|SKU|LAVA|RROCK|SFLR|FLAT5_[2-8]|DEM|BLOOD|GSTONE|HOT|REDWALL|SLOPPY|SKY3|DEM1|MARBF)',t):k['HELL']+=n
        elif re.match(r'(STONE|STON|WOOD|PANEL|BSTONE|MFLR|SLAD|FLAT5_[19]|CEIL1_1|WOODG|WOODV|WOODM|SLADW|ICKWALL|SHAWN)',t):k['KEEP']+=n
        elif re.match(r'(ASH|ROCK|GRASS|ZIM|TANR|BFALL|SFALL|GRNROCK|SP_ROCK|FWATER|RROCK1|MFLR8_[234]|SLIME|NUKAGE|FLAT10)',t):k['WILD']+=n
        elif re.match(r'(BRICK|BRONZE|BROWN|BRWINDOW|BLAK|CRATE|BUILD|MODWALL|CITY|ICK)',t):k['WORKS']+=n
    return k
out=[]
for sname,f in SETS:
    d=open(W+f+'.wad','rb').read();n,o=struct.unpack_from('<ii',d,4);titles={}
    for i in range(n):
        p,s=struct.unpack_from('<ii',d,o+16*i);nm=d[o+16*i+8:o+16*i+16].split(b'\0')[0]
        if nm==b'DEHACKED':
            for a,b in re.findall(r'HUSTR_(\S+)\s*=\s*(.*)',d[p:p+s].decode('latin1')):
                key='MAP%02d'%int(a) if a.isdigit() else a
                if 'level 33' in b: key='MAP33'
                titles.setdefault(key,b.split(':',1)[-1].strip())
        if nm==b'MAPINFO':
            for a,b in re.findall(r'map (\S+) "([^"]+)"',d[p:p+s].decode('latin1')): titles.setdefault(a,b)
    for name,l in mv.load_source(W+f+'.wad'):
        if 'LINEDEFS' not in l: continue
        m=mv.parse_doom(l,False)
        th=[t for t in m.things if 4 in t['skills'] and not t['mp_only'] and t['type'] in HP]
        tx=collections.Counter()
        sd=l['SIDEDEFS']
        for i in range(0,len(sd)-29,30):
            for a in(4,12,20):
                t=sd[i+a:i+a+8].split(b'\0')[0].decode('latin1')
                if t and t!='-':tx[t]+=1
        se=l['SECTORS'];area=0
        for i in range(0,len(se)-25,26):
            for a in(4,12):tx[se[i+a:i+a+8].split(b'\0')[0].decode('latin1')]+=3
        k=motif(tx);sp=[x['special'] for x in m.lines]
        out.append(dict(set=sname,map=name,title=titles.get(name,''),mon=len(th),hp=sum(HP[t['type']] for t in th),
          boss=sum(t['type'] in(16,7,64) for t in th),secrets=sum(s['secret'] for s in m.sectors),
          sexit=any(s in(51,124,198) for s in sp),exit=any(s in(11,52,197) for s in sp),
          motif=k.most_common(1)[0][0] if k else 'UNKNOWN',mot=dict(k),
          lines=[(m.verts[x['v1']],m.verts[x['v2']],x['back']==65535,x['special']) for x in m.lines if x['v1']<len(m.verts) and x['v2']<len(m.verts)],
          start=[(t['x'],t['y']) for t in m.things if t['type']==1][:1],
          mons=[(t['x'],t['y'],t['type']) for t in th],
          exits=[m.verts[x['v1']] for x in m.lines if x['special'] in(11,52)][:1]))
json.dump(out,open('maps.json','w'))
print(len(out),sum(m['mon'] for m in out),sum(m['hp'] for m in out),sum(m['sexit'] for m in out),collections.Counter(m['motif'] for m in out))
for m in out: print(m['set'][:16],m['map'],m['title'],m['mon'],m['hp'],m['boss'],m['secrets'],'S' if m['sexit'] else '',m['motif'],len(m['lines']))

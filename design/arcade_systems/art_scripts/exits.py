import sys,struct,collections,json
sys.path.insert(0,'/home/claude/presidentkoopa/rsq_ubqseries/tools/mapview');import mapview as mv
W='/home/claude/presidentkoopa/rsq_ubqseries/WADs/'
SW={11,51};WK={52,124};GUN={197,198}
F=['TUD_NoEndInSight_','TUD_TheWay_id_DoIt_Episode_123','TUD_TheWay_id_DoIt_Episode4','TheWay_id_DoIt_DOOM2','MapsOfChaos_OVERKILL']
kinds=collections.Counter();areas=[];n=0;multi=0;none=[];both=0;names=collections.defaultdict(list);noex_boss=[];lastw=[]
for f in F:
    for name,l in mv.load_source(W+f+'.wad'):
        if 'LINEDEFS' not in l: continue
        n+=1;names[name].append(f)
        m=mv.parse_doom(l,False);sd=l['SIDEDEFS'];ns=len(sd)//30
        sec=lambda s: struct.unpack_from('<h',sd,s*30+28)[0] if 0<=s<ns else -1
        ex=[x for x in m.lines if x['special'] in SW|WK|GUN]
        dmg=[i for i,s in enumerate(m.sectors) if s.get('special')==11]
        A=collections.Counter()
        for x in m.lines:
            a,b=m.verts[x['v1']],m.verts[x['v2']]
            for side,sg in((x['front'],1),(x['back'],-1)):
                s=sec(side) if side!=65535 else -1
                if s>=0:A[s]+=sg*(a[0]*b[1]-b[0]*a[1])/2
        ks=set()
        for x in ex:
            ks.add('switch' if x['special'] in SW else 'walk' if x['special'] in WK else 'gun')
        # distinct exit spots: cluster line middles 128 apart
        mids=[((m.verts[x['v1']][0]+m.verts[x['v2']][0])/2,(m.verts[x['v1']][1]+m.verts[x['v2']][1])/2) for x in ex if x['special'] in(11,52,197)]
        cl=[]
        for p in mids:
            for c in cl:
                if any((p[0]-q[0])**2+(p[1]-q[1])**2<256**2 for q in c): c.append(p);break
            else: cl.append([p])
        if len(cl)>1: multi+=1
        if not ks:
            (none).append((f[:14],name,'sector11' if dmg else '',sorted({t['type'] for t in m.things if t['type'] in(7,16,88,89,3003,68,67)})))
        kinds['+'.join(sorted(ks)) or 'none']+=1
        for x in ex:
            if x['special'] in(11,52,197):
                s=sec(x['front']);
                if s>=0: areas.append((abs(A[s]),f[:10],name,'sw' if x['special']==11 else 'walk'))
                break
print(n,kinds,'maps with 2+ separate normal exit spots',multi);print(none)
v=sorted(a[0]**.5 for a in areas);q=lambda p:round(v[int(p*(len(v)-1))])
print('room side (sqrt area) n',len(v),'min',q(0),'10%',q(.1),'25%',q(.25),'median',q(.5),'75%',q(.75),'90%',q(.9),'max',q(1))
print('under 128:',sum(x<128 for x in v),'128-256',sum(128<=x<256 for x in v),'256-512',sum(256<=x<512 for x in v),'512+',sum(x>=512 for x in v))
print('distinct names',len(names),'maps lost if all loaded',n-len(names),{k:len(v) for k,v in list(names.items())[:3]})

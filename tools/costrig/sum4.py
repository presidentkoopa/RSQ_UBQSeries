import re,sys,json,collections
log,idf=sys.argv[1:3]; top=int(sys.argv[3]) if len(sys.argv)>3 else 25; ids=json.load(open(idf)); ph='pre'
A=collections.defaultdict(lambda:collections.defaultdict(float)); N=collections.Counter(); T=collections.defaultdict(float); C=collections.defaultdict(float); cur=None
for l in open(log,encoding='latin-1'):
    m=re.search(r'OPTB PHASE (\S+)',l)
    if m: ph=m[1]; continue
    m=re.search(r'OPTB PROF (UI|PLAY) t\d+ total ([\d.]+)',l)
    if m: cur=(ph,m[1]); N[cur]+=1; T[cur]+=float(m[2]); continue
    m=re.match(r'OPTB ([UP]) (\d+) ([\d.]+) ([\d.]+)',l)
    if m: A[(ph,'UI' if m[1]=='U' else 'PLAY')][int(m[2])]+=float(m[3]); continue
    m=re.match(r'OPTB COUNT (\d+) ([\d.]+)',l)
    if m: C[ph,m[1]]+=float(m[2])
for k in N:
    print(f'-- {k[0]} {k[1]}: {N[k]} reports, mean {T[k]/N[k]:.4f} ms per '+('frame' if k[1]=='UI' else 'tic'))
    for i,v in sorted(A[k].items(),key=lambda x:-x[1])[:top]: print(f'   {v/N[k]:.4f}  {ids[i]}')
for (p,i),v in C.items(): print('COUNT',p,i,round(v/N[p,'UI'],2),'a frame')

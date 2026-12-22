import json,re,sys
log,pd=sys.argv[1:3]; N=int(sys.argv[3]) if len(sys.argv)>3 else 55
ids=json.load(open(pd+'/ids.json')); ph='pre'; d={}; n={}
for l in open(log,encoding='latin-1'):
    m=re.search(r'OPTB PHASE (\S+)',l)
    if m: ph=m[1]; continue
    if 'PROF PLAY' in l: n[ph]=n.get(ph,0)+1
    m=re.search(r'OPTB P (\d+) ([\d.]+) ([\d.]+)',l)
    if m:
        e=d.setdefault(ph,{}).setdefault(int(m[1]),[0,0]); e[0]+=float(m[2]); e[1]+=float(m[3])
for ph in ('idle','swing'):
    r=sorted(((v[0]/n[ph],v[1]/n[ph],ids[k]) for k,v in d[ph].items()),reverse=True)
    print('==',ph,round(sum(x[0] for x in r),3))
    for a,b,c in r[:N if ph=='idle' else 20]: print(f'{a:.4f} {b:6.1f}x {c}')

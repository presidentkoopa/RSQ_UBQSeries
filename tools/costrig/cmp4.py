import sys,re
sys.argv; import json,collections
def load(log,idf,ph):
    ids=json.load(open(idf)); A=collections.defaultdict(float); N=collections.Counter(); p='pre'; cur=None
    for l in open(log,encoding='latin-1'):
        m=re.search(r'OPTB PHASE (\S+)',l)
        if m: p=m[1]; continue
        m=re.search(r'OPTB PROF (UI|PLAY) t',l)
        if m: N[p,m[1]]+=1; continue
        m=re.match(r'OPTB ([UP]) (\d+) ([\d.]+)',l)
        if m and p==ph: A[('UI' if m[1]=='U' else 'PLAY'),ids[int(m[2])]]+=float(m[3])
    return {k:v/N[ph,k[0]] for k,v in A.items()}
a=load(sys.argv[1],sys.argv[2],sys.argv[5]); b=load(sys.argv[3],sys.argv[4],sys.argv[5]); n=int(sys.argv[6])
for k in ('PLAY','UI'):
    ks=[x for x in set(a)|set(b) if x[0]==k]; print(k,'sum of listed: %.3f -> %.3f'%(sum(a.get(x,0) for x in ks),sum(b.get(x,0) for x in ks)))
    for x in sorted(ks,key=lambda x:-max(a.get(x,0),b.get(x,0)))[:n]: print('  %7.4f -> %7.4f  %s'%(a.get(x,0),b.get(x,0),x[1]))

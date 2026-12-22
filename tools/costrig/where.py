# where.py samp.json.gz : which system calls the main thread sits in, by phase, and which engine call led there
import json,gzip,bisect,collections,sys
U='/mnt/user-data/uploads/DOOMWork/_tools/claude_bridge_UZDXREMA/work/structlane/'
s=json.load(gzip.open(sys.argv[1])); X=json.load(gzip.open(U+'exports.json.gz')); K={k:[a for a,_ in v] for k,v in X.items()}
def nm(m,o): i=bisect.bisect_right(K[m],o)-1; return '%s!%s'%(m[:-4],X[m][i][1])
for ph in sys.argv[2:] or ('cpu_fight','vr_fight'):
    c=collections.Counter(); n=0; q=collections.Counter()
    for t,p,m,o,fr in s['samples']:
        if p!=ph: continue
        n+=1; f=nm(m,o) if m in X else (m or 'script'); c[f]+=1
        if m=='ntdll.dll': q[f+' <- '+'%x'%next((x for x in fr if x<0x7cc000 and x>0x1000 and x not in(0x74df67,)),0)]+=1
        if m=='qzdoom.exe': q['engine %x'%(o&~0xff)]+=1
    print(ph,n); print('  '+', '.join('%s %.1f%%'%(a,100*b/n) for a,b in c.most_common(9))); print('  '+', '.join('%s %.1f%%'%(a,100*b/n) for a,b in q.most_common(26)))

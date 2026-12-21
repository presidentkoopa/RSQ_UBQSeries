import json,gzip,sys,collections,bisect
U='/mnt/user-data/uploads/DOOMWork/_tools/claude_bridge_UZDXREMA/work/structlane/'
X=json.load(gzip.open(U+'exports.json.gz')); K={k:[a for a,_ in v] for k,v in X.items()}
nm=lambda m,o:'%s!%s'%(m[:-4],X[m][bisect.bisect_right(K[m],o)-1][1]) if m in X else (m or 'script')
for f in sys.argv[1:]:
    s=json.load(gzip.open(f)); S=s['samples']; L=s['lines']; end=S[-1][0]
    print(f.split('/')[-1],'%.0f s, %d samples'%(end,len(S)),'read MB',s['io'][-1][1],'cpu',s['io'][-1][2])
    c=collections.Counter(x[2] or 'script' for x in S); print(' modules',[(a,'%.0f%%'%(100*b/len(S))) for a,b in c.most_common(6)])
    # by 10 s slices: module mix, MB read, last line
    for t in range(0,int(end)+1,10):
        q=[x for x in S if t<=x[0]<t+10]; 
        if not q: continue
        c=collections.Counter(nm(x[2],x[3]) if x[2] in X else (x[2] or 'script') for x in q); io=[i for i in s['io'] if t<=i[0]<t+10]; ln=[l for l in L if t<=l[0]<t+10]
        print('%4d s %3.0f MB  %s | %d lines, last "%s"'%(t,io[-1][1]-io[0][1] if io else 0,', '.join('%s %.0f%%'%(a.replace('qzdoom.exe','ENGINE'),100*b/len(q)) for a,b in c.most_common(4)),len(ln),ln[-1][1][:70] if ln else ''))

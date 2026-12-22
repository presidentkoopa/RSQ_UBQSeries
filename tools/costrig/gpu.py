# gpu.py result_gX.txt... : the frozen scene, what each part switched off saves
import sys,re
for f in sys.argv[1:]:
    seq=[]
    for l in open(f,encoding='latin-1'):
        m=re.match(r'OPTB PHASE (\S+)',l)
        if m: seq.append([m[1],[]]); continue
        m=re.match(r'OPTB t(\d+) fps \S+ avg (\S+) ms med (\d+) p95 (\d+)',l)
        if m and seq: seq[-1][1].append(float(m[2]))
    print(f.split('_')[-1]); full=[(sum(v)/len(v) if v else 0) for n,v in seq if n=='full']; print('  whole picture, each time:',' '.join('%.2f'%x for x in full))
    for i,(n,v) in enumerate(seq):
        if n=='full' or not v: continue
        a=[x for nn,vv in (seq[i-1],seq[i+1] if i+1<len(seq) else seq[i-1]) for x in vv]; b=sum(a)/len(a); w=sum(v)/len(v); print('  %-20s %6.2f ms  (whole beside it %.2f, so %.2f)'%(n,w,b,b-w), ' '.join('%.1f'%x for x in v))

# phase.py result_X.txt... : frame time by phase of timed runs
import sys,re,os
for f in sys.argv[1:]:
    if not os.path.exists(f): print(os.path.basename(f),'-'); continue
    ph='pre'; A={}
    for l in open(f,encoding='latin-1'):
        m=re.match(r'OPTB PHASE (\S+)',l)
        if m: ph=m[1]; continue
        m=re.match(r'OPTB t\d+ fps ([\d.]+) avg ([\d.]+) ms med (\d+) p95 (\d+) worst (\d+)',l)
        if m: A.setdefault(ph,[]).append((float(m[2]),int(m[4]),int(m[5])))
    print(os.path.basename(f)[7:-4], '  '.join('%s %.2f (p95 %.0f, worst %d)'%(p,sum(x[0] for x in v)/len(v),sum(x[1] for x in v)/len(v),max(x[2] for x in v)) for p,v in A.items() if p not in('pre','gap')))

# phasecost.py <result_*.txt>...: each named phase of a sl_job / rb_job run against the "full" phases beside it (ms a frame); one column a file
import re,sys,statistics
T={}
for f in sys.argv[1:]:
    seq=[]
    for l in open(f,encoding='latin-1'):
        m=re.search(r'OPTB PHASE (\S+)',l)
        if m: seq.append([m[1],[]]); continue
        m=re.search(r'OPTB t\d+ fps [\d.]+ avg ([\d.]+) ms',l)
        if m and seq: seq[-1][1].append(float(m[1]))
    s=[(p,statistics.mean(v),len(v)) for p,v in seq if v]
    fu=[x for p,x,_ in s if p=='full']; print(f.split('/')[-1],'full: first %.2f last %.2f mean %.2f, %d phases, neighbour fulls differ by %.2f on average'%(fu[0],fu[-1],statistics.mean(fu),len(s),statistics.mean(abs(a-b) for a,b in zip(fu,fu[1:]))))
    for i,(p,x,n) in enumerate(s):
        if p=='full': continue
        nb=[s[j][1] for j in (i-1,i+1) if 0<=j<len(s) and s[j][0]=='full']
        if nb: T.setdefault(p,{}).setdefault(f,[]).append(x-statistics.mean(nb))
r=[(statistics.mean(sum(d.values(),[])),p,d) for p,d in T.items()]
for a,p,d in sorted(r): print('%+6.2f  %-14s %s'%(a,p,'  |  '.join(' '.join('%+.2f'%x for x in d.get(f,[])) for f in sys.argv[1:])))

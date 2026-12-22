# phasefit.py <map|gate> <result_*.txt>...: what each switched-off shader part costs, from a one-launch toggle run (ms a frame, minus = saved).
# WHY: a report covers the 70 tics before it and often straddles two phases, so averaging "the reports of a phase" smears neighbours together.
# This lays the script's own waits on the tics, gives every report the share of each state it covers, and solves for all states at once
# with a slowly moving baseline (hinges every 420 tics). The reports are of time per frame; shares are weighted by frames (small error).
# map: Pixel Relief = k / 127.5 was printed with 5 decimals and the script cut it down, so 12 of 26 steps switched the part BEFORE the one named:
# the real part is worked out here the way zscript/rstl/field.zs does.
import re,sys,json,struct,os
import numpy as np
kind=sys.argv[1]; files=sys.argv[2:]; here=os.path.dirname(os.path.abspath(__file__))
N=json.load(open(here+'/pc/lv_map_names.json')); f32=lambda x: struct.unpack('f',struct.pack('f',x))[0]
def real(k,exact=False):
    a=k if exact else int(f32(float('%.5f'%(k/127.5)))*127.5); return N[a-1] if a else 'full'
# timeline after the first "full" echo: (state, tics, echo name or None at its START)
L=[('full',140,'full')]
if kind in('map','map2'):
    for k,n in enumerate(N,1): L+=[(real(k,kind=='map2'),15,None),(real(k,kind=='map2'),105,n),('full',15,None),('full',70,'full')]
else:
    for r in range(3):
        for s in ('relief_0','pixglow_0','both_0'): L+=[(s,15,None),(s,105,s),('full',15,None),('full',105,'full')]
R=[]
for f in files:
    seq=[]
    for l in open(f,encoding='latin-1'):
        m=re.search(r'OPTB PHASE (\S+)',l)
        if m: seq.append(('P',m[1])); continue
        m=re.search(r'OPTB t(\d+) fps [\d.]+ avg ([\d.]+) ms',l)
        if m: seq.append(('T',int(m[1]),float(m[2])))
    first=next(i for i,x in enumerate(seq) if x[0]=='P'); rep=[x for x in seq if x[0]=='T']
    lo0=max(x[1] for x in seq[:first] if x[0]=='T'); best=None
    for extra in (0,1):                       # a console wait may take a tic more than it says
        for T0 in range(lo0-2,lo0+75):
            t=T0; ev=[]; seg=[]
            for s,d,e in L:
                if e: ev.append((t,e))
                seg.append((t,t+d+extra,s)); t+=d+extra
            merged=[]; j=0; bad=0                     # does the order of echoes and reports come out as printed?
            pr=[x for x in seq[first:]]; ei=0; lastT=lo0
            for x in pr:
                if x[0]=='P':
                    if ei<len(ev): bad+=max(0,lastT-ev[ei][0]); ei+=1
                else:
                    lastT=x[1]
                    if ei<len(ev): bad+=max(0,x[1]-ev[ei][0]-1)
            if best is None or bad<best[0]: best=(bad,extra,T0,seg)
    bad,extra,T0,seg=best; end=seg[-1][1]; rows=[(t,a) for _,t,a in rep if T0+70<=t<=end]
    st=sorted({s for *_,s in seg if s!='full'}); hin=np.arange(T0,end+420,420.0); A=np.zeros((len(rows),len(st)+len(hin))); y=np.zeros(len(rows))
    for i,(t,a) in enumerate(rows):
        for s0,s1,s in seg:
            o=min(t,s1)-max(t-70,s0)
            if o>0 and s!='full': A[i,st.index(s)]+=o/70
        A[i,len(st):]=np.maximum(0,1-abs((t-35)-hin)/420); y[i]=a
    w=np.ones(len(rows))
    for _ in range(12):                               # one wild report must not decide
        x=np.linalg.lstsq(A*w[:,None],y*w,rcond=None)[0]; e=y-A@x; sc=max(1.4826*np.median(abs(e)),0.05); w=np.sqrt(np.minimum(1,1.5*sc/np.maximum(abs(e),1e-9)))
    C=np.linalg.pinv((A*w[:,None]).T@(A*w[:,None])); se=sc*np.sqrt(np.diag(C))
    print(os.path.basename(f),'order misfit %d tics, wait +%d, %d reports, scatter %.2f ms, base %.1f..%.1f'%(bad,extra,len(rows),sc,x[len(st)],x[-2]))
    R.append({s:(x[i],se[i]) for i,s in enumerate(st)})
for s in sorted(R[0],key=lambda s:np.mean([r[s][0] for r in R])): print('%-14s'%s,'   '.join('%+5.2f +-%.2f'%r[s] for r in R))

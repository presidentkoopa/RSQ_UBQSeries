# step.py <samples> [n] : the game step only: each script function's whole share (inclusive) and own share of the step, interpreter time x0.2
import re,sys,collections
src=open('/home/claude/rig/tools/vsamp.py').read().split("leaf=collections")[0]; f0=sys.argv[1]; n=int(sys.argv[2]) if len(sys.argv)>2 else 60; sys.argv=['x',f0,'/home/claude/rig/r/qzdoom']; exec(src)
inc=collections.Counter(); own=collections.Counter(); tot=0; scr=0; nt=collections.Counter()
for ns,v in R:
    if 'G_Ticker' not in ns and 'P_Ticker' not in ns: continue
    w=0.2 if isvm(ns[0]) else 1; tot+=w
    if not v: continue
    scr+=w; own[v[0]]+=w
    for q in set(v): inc[q]+=w
    j=next((i for i,x in enumerate(ns) if x.startswith('VMExec') or x=='VMCall'),0)
    if j: nt[ns[j-1]]+=w
print('step %.0f, script %.0f%%'%(tot,100*scr/tot)); print('WHOLE SHARE OF THE STEP'); print('\n'.join('%5.1f%%  own %4.1f%%  %s'%(100*b/tot,100*own[a]/tot,a) for a,b in inc.most_common(n))); print('NATIVES',', '.join('%s %.1f%%'%(a,100*b/tot) for a,b in nt.most_common(16)))
